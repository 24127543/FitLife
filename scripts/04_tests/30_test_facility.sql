/* =====================================================================
   30_test_facility.sql - FitLife Hub / GD2
   [OWNER: TAI] KT-06 (KB-08 + KB-09 [V5], DM-08) - bang chứng Chương 4

   Cach do (đung quy uoc Báo cáo GĐ 2):
     SET STATISTICS IO ON; SET STATISTICS TIME ON + Actual Execution Plan
     + 3 lan chay moi cau hinh (Baseline-1..3, Optim-1..3).
   - Baseline: gom buoi theo lh.MaCN (sai RB-21), KHONG co index phu tro
     tren LichHenPT_V5Bench -> quet bang lon.
   - Optim: gan CN bang dbo.fn_XacDinhChiNhanhTaiNgay tai ngay day
     + filtered index (ThoiGianBatDau, MaHLV) WHERE TrangThai = N'Đã hoàn thành'
     + IX_LichSuCongTac_MaNV_DangMo.
   - Script tu dong DROP index benchmark o dau de moi lan chay deu do duoc
     Baseline that; index duoc tao lai truoc 3 lan Optim.
   - Chay bang sqlcmd: -f 65001; bat buoc SET QUOTED_IDENTIFIER ON
     (do filtered index IX_LichSuCongTac_MaNV_DangMo).
   - Chup 2 anh Actual Plan cho 4.3: trong VS Code bật
     "Enable Actual Plan (MSSQL)" roi chay TOAN BO script mot lan
     (script tu DROP index truoc Baseline va tao lai truoc Optim),
     lay anh plan cua cau Baseline-1 va Optim-1; doc IO/TIME o tab Messages.
     KHONG tu dien so do khi chua chay thuc.
   ===================================================================== */
USE FitLifeHub;
GO
SET NOCOUNT ON;
GO
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

/* ---------------------------------------------------------------------
   0) [4.1] So dong that te + kiem tra FK mo coi (phai = 0)
   --------------------------------------------------------------------- */
PRINT N'== [4.1] SO DONG THUC TE ==';
SELECT N'ChiNhanh' AS Bang, COUNT(*) AS SoDong FROM dbo.ChiNhanh
UNION ALL SELECT N'NhanVien',           COUNT(*) FROM dbo.NhanVien
UNION ALL SELECT N'HLV',                COUNT(*) FROM dbo.HLV
UNION ALL SELECT N'LichSuCongTac',      COUNT(*) FROM dbo.LichSuCongTac
UNION ALL SELECT N'MucHoaHongPT',       COUNT(*) FROM dbo.MucHoaHongPT
UNION ALL SELECT N'KyHoaHong',          COUNT(*) FROM dbo.KyHoaHong
UNION ALL SELECT N'HoaHongPT',          COUNT(*) FROM dbo.HoaHongPT
UNION ALL SELECT N'LichHenPT_V5Bench',  COUNT(*) FROM dbo.LichHenPT_V5Bench;
GO

PRINT N'== [4.1] KIEM TRA FK MO COI (tat ca phai = 0) ==';
SELECT N'FK_HLV_MaNV -> NhanVien' AS KhoaNgoai, COUNT(*) AS SoDongMoCoi
FROM dbo.HLV h LEFT JOIN dbo.NhanVien nv ON nv.MaNV = h.MaNV WHERE nv.MaNV IS NULL
UNION ALL
SELECT N'FK_LichSuCongTac_MaNV -> NhanVien', COUNT(*)
FROM dbo.LichSuCongTac l LEFT JOIN dbo.NhanVien nv ON nv.MaNV = l.MaNV WHERE nv.MaNV IS NULL
UNION ALL
SELECT N'FK_LichSuCongTac_MaCN -> ChiNhanh', COUNT(*)
FROM dbo.LichSuCongTac l LEFT JOIN dbo.ChiNhanh c ON c.MaCN = l.MaCN WHERE c.MaCN IS NULL
UNION ALL
SELECT N'FK_KyHoaHong_NgayApDung -> MucHoaHongPT', COUNT(*)
FROM dbo.KyHoaHong k LEFT JOIN dbo.MucHoaHongPT m ON m.NgayApDung = k.NgayApDung WHERE m.NgayApDung IS NULL
UNION ALL
SELECT N'FK_HoaHongPT_MaNV -> HLV', COUNT(*)
FROM dbo.HoaHongPT hh LEFT JOIN dbo.HLV h ON h.MaNV = hh.MaNV WHERE h.MaNV IS NULL
UNION ALL
SELECT N'FK_HoaHongPT_MaCN -> ChiNhanh', COUNT(*)
FROM dbo.HoaHongPT hh LEFT JOIN dbo.ChiNhanh c ON c.MaCN = hh.MaCN WHERE c.MaCN IS NULL
UNION ALL
SELECT N'FK_HoaHongPT_Ky -> KyHoaHong', COUNT(*)
FROM dbo.HoaHongPT hh LEFT JOIN dbo.KyHoaHong k ON k.Thang = hh.Thang AND k.Nam = hh.Nam WHERE k.Thang IS NULL
UNION ALL
SELECT N'FK_LichHenPT_V5Bench_MaHLV -> HLV', COUNT(*)
FROM dbo.LichHenPT_V5Bench b LEFT JOIN dbo.HLV h ON h.MaNV = b.MaHLV WHERE h.MaNV IS NULL
UNION ALL
SELECT N'FK_LichHenPT_V5Bench_MaCN -> ChiNhanh', COUNT(*)
FROM dbo.LichHenPT_V5Bench b LEFT JOIN dbo.ChiNhanh c ON c.MaCN = b.MaCN WHERE c.MaCN IS NULL;
GO

/* ---------------------------------------------------------------------
   1) Dam bao Baseline khong co index phu tro (de do dung cau hinh truoc)
   --------------------------------------------------------------------- */
IF EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = N'IX_LichHenPT_V5Bench_ThoiGianBatDau_MaHLV'
      AND object_id = OBJECT_ID(N'dbo.LichHenPT_V5Bench')
)
    DROP INDEX IX_LichHenPT_V5Bench_ThoiGianBatDau_MaHLV ON dbo.LichHenPT_V5Bench;
GO

PRINT N'== BAT DAU DO KT-06: ky thang 6/2026 (@Tu = 2026-06-01, @Den = 2026-07-01) ==';
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

/* ---------------------------------------------------------------------
   2) BASELINE x3: lay MaCN tu lich hen (sai RB-21), quet bang lon
   --------------------------------------------------------------------- */
DECLARE @Tu DATE = '2026-06-01', @Den DATE = '2026-07-01';
PRINT N'=== KT-06 Baseline-1 ===';
SELECT lh.MaHLV, lh.MaCN, COUNT(*) AS SoBuoi
FROM dbo.LichHenPT_V5Bench AS lh
WHERE lh.TrangThai = N'Đã hoàn thành'
  AND lh.ThoiGianBatDau >= @Tu
  AND lh.ThoiGianBatDau <  @Den
GROUP BY lh.MaHLV, lh.MaCN
ORDER BY lh.MaHLV, lh.MaCN;
GO

DECLARE @Tu DATE = '2026-06-01', @Den DATE = '2026-07-01';
PRINT N'=== KT-06 Baseline-2 ===';
SELECT lh.MaHLV, lh.MaCN, COUNT(*) AS SoBuoi
FROM dbo.LichHenPT_V5Bench AS lh
WHERE lh.TrangThai = N'Đã hoàn thành'
  AND lh.ThoiGianBatDau >= @Tu
  AND lh.ThoiGianBatDau <  @Den
GROUP BY lh.MaHLV, lh.MaCN
ORDER BY lh.MaHLV, lh.MaCN;
GO

DECLARE @Tu DATE = '2026-06-01', @Den DATE = '2026-07-01';
PRINT N'=== KT-06 Baseline-3 ===';
SELECT lh.MaHLV, lh.MaCN, COUNT(*) AS SoBuoi
FROM dbo.LichHenPT_V5Bench AS lh
WHERE lh.TrangThai = N'Đã hoàn thành'
  AND lh.ThoiGianBatDau >= @Tu
  AND lh.ThoiGianBatDau <  @Den
GROUP BY lh.MaHLV, lh.MaCN
ORDER BY lh.MaHLV, lh.MaCN;
GO

/* ---------------------------------------------------------------------
   3) Tao filtered index cho cau hinh Sau
      (tuong ung IX_LichHenPT_ThoiGianBatDau_MaHLV tren LichHenPT that)
   --------------------------------------------------------------------- */
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = N'IX_LichHenPT_V5Bench_ThoiGianBatDau_MaHLV'
      AND object_id = OBJECT_ID(N'dbo.LichHenPT_V5Bench')
)
CREATE NONCLUSTERED INDEX IX_LichHenPT_V5Bench_ThoiGianBatDau_MaHLV
    ON dbo.LichHenPT_V5Bench (ThoiGianBatDau, MaHLV)
    WHERE TrangThai = N'Đã hoàn thành';
GO

/* ---------------------------------------------------------------------
   4) OPTIM x3: gan CN tai ngay day bang fn_XacDinhChiNhanhTaiNgay (RB-21)
   --------------------------------------------------------------------- */
DECLARE @Tu DATE = '2026-06-01', @Den DATE = '2026-07-01';
PRINT N'=== KT-06 Optim-1 ===';
SELECT lh.MaHLV,
       dbo.fn_XacDinhChiNhanhTaiNgay(lh.MaHLV, CAST(lh.ThoiGianBatDau AS DATE)) AS MaCN,
       COUNT(*) AS SoBuoi
FROM dbo.LichHenPT_V5Bench AS lh
WHERE lh.TrangThai = N'Đã hoàn thành'
  AND lh.ThoiGianBatDau >= @Tu
  AND lh.ThoiGianBatDau <  @Den
GROUP BY lh.MaHLV,
         dbo.fn_XacDinhChiNhanhTaiNgay(lh.MaHLV, CAST(lh.ThoiGianBatDau AS DATE))
ORDER BY lh.MaHLV, MaCN;
GO

DECLARE @Tu DATE = '2026-06-01', @Den DATE = '2026-07-01';
PRINT N'=== KT-06 Optim-2 ===';
SELECT lh.MaHLV,
       dbo.fn_XacDinhChiNhanhTaiNgay(lh.MaHLV, CAST(lh.ThoiGianBatDau AS DATE)) AS MaCN,
       COUNT(*) AS SoBuoi
FROM dbo.LichHenPT_V5Bench AS lh
WHERE lh.TrangThai = N'Đã hoàn thành'
  AND lh.ThoiGianBatDau >= @Tu
  AND lh.ThoiGianBatDau <  @Den
GROUP BY lh.MaHLV,
         dbo.fn_XacDinhChiNhanhTaiNgay(lh.MaHLV, CAST(lh.ThoiGianBatDau AS DATE))
ORDER BY lh.MaHLV, MaCN;
GO

DECLARE @Tu DATE = '2026-06-01', @Den DATE = '2026-07-01';
PRINT N'=== KT-06 Optim-3 ===';
SELECT lh.MaHLV,
       dbo.fn_XacDinhChiNhanhTaiNgay(lh.MaHLV, CAST(lh.ThoiGianBatDau AS DATE)) AS MaCN,
       COUNT(*) AS SoBuoi
FROM dbo.LichHenPT_V5Bench AS lh
WHERE lh.TrangThai = N'Đã hoàn thành'
  AND lh.ThoiGianBatDau >= @Tu
  AND lh.ThoiGianBatDau <  @Den
GROUP BY lh.MaHLV,
         dbo.fn_XacDinhChiNhanhTaiNgay(lh.MaHLV, CAST(lh.ThoiGianBatDau AS DATE))
ORDER BY lh.MaHLV, MaCN;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

/* ---------------------------------------------------------------------
   5) Kiem chung dung sai: lech CN Baseline vs Sau (RB-21)
   --------------------------------------------------------------------- */
PRINT N'== [KT-06] CAC NHOM LECH CHI NHANH GIUA BASELINE VA SAU (RB-21) ==';
;WITH base AS (
    SELECT lh.MaHLV, lh.MaCN, COUNT(*) AS SoBuoi
    FROM dbo.LichHenPT_V5Bench AS lh
    WHERE lh.TrangThai = N'Đã hoàn thành'
      AND lh.ThoiGianBatDau >= '2026-06-01'
      AND lh.ThoiGianBatDau <  '2026-07-01'
    GROUP BY lh.MaHLV, lh.MaCN
), sau AS (
    SELECT lh.MaHLV,
           dbo.fn_XacDinhChiNhanhTaiNgay(lh.MaHLV, CAST(lh.ThoiGianBatDau AS DATE)) AS MaCN,
           COUNT(*) AS SoBuoi
    FROM dbo.LichHenPT_V5Bench AS lh
    WHERE lh.TrangThai = N'Đã hoàn thành'
      AND lh.ThoiGianBatDau >= '2026-06-01'
      AND lh.ThoiGianBatDau <  '2026-07-01'
    GROUP BY lh.MaHLV,
             dbo.fn_XacDinhChiNhanhTaiNgay(lh.MaHLV, CAST(lh.ThoiGianBatDau AS DATE))
)
SELECT b.MaHLV,
       b.MaCN AS MaCN_Baseline, b.SoBuoi AS SoBuoi_Baseline,
       s.MaCN AS MaCN_Dung,     s.SoBuoi AS SoBuoi_Dung
FROM base AS b
JOIN sau AS s ON s.MaHLV = b.MaHLV
WHERE b.MaCN <> s.MaCN
ORDER BY b.MaHLV;
GO

/* ---------------------------------------------------------------------
   6) Doi chieu ket qua Sau voi HoaHongPT (RB-26/28) + mau TongHoaHong
   --------------------------------------------------------------------- */
PRINT N'== [RB-26/28] SO DONG HoaHongPT LECH VOI KET QUA SAU (phai = 0) ==';
;WITH sau AS (
    SELECT lh.MaHLV,
           dbo.fn_XacDinhChiNhanhTaiNgay(lh.MaHLV, CAST(lh.ThoiGianBatDau AS DATE)) AS MaCN,
           COUNT(*) AS SoBuoi
    FROM dbo.LichHenPT_V5Bench AS lh
    WHERE lh.TrangThai = N'Đã hoàn thành'
      AND lh.ThoiGianBatDau >= '2026-06-01'
      AND lh.ThoiGianBatDau <  '2026-07-01'
    GROUP BY lh.MaHLV,
             dbo.fn_XacDinhChiNhanhTaiNgay(lh.MaHLV, CAST(lh.ThoiGianBatDau AS DATE))
)
SELECT COUNT(*) AS SoDongLech
FROM sau AS s
FULL OUTER JOIN dbo.HoaHongPT AS hh
  ON hh.MaNV = s.MaHLV
 AND hh.MaCN = s.MaCN
 AND hh.Thang = 6
 AND hh.Nam   = 2026
WHERE hh.SoBuoi IS NULL
   OR s.SoBuoi IS NULL
   OR hh.SoBuoi <> s.SoBuoi;
GO

PRINT N'== [RB-26] MAU TongHoaHong = SoBuoi * SoTien (tinh khi truy van) ==';
SELECT TOP (5) hh.MaNV, hh.MaCN, hh.Thang, hh.Nam, hh.SoBuoi,
       m.SoTien,
       hh.SoBuoi * m.SoTien AS TongHoaHong
FROM dbo.HoaHongPT AS hh
JOIN dbo.KyHoaHong AS k ON k.Thang = hh.Thang AND k.Nam = hh.Nam
JOIN dbo.MucHoaHongPT AS m ON m.NgayApDung = k.NgayApDung
WHERE hh.Thang = 6 AND hh.Nam = 2026
ORDER BY hh.SoBuoi DESC;
GO

PRINT N'== HUONG DAN: bat Enable Actual Plan (MSSQL), chay toan bo script 1 lan de luu log Messages + 2 anh plan (Baseline-1, Optim-1) cho muc 4.3 ==';
GO
