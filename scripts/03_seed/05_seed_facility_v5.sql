/* =====================================================================
   05_seed_facility_v5.sql - FitLife Hub / GD2
   [OWNER: TAI] Module 1 [V5]: KB-08, KB-09 (KT-06 / DM-08)

   - Chay sau: 01_tables.sql, 04_facility_v5_tables.sql,
               02_programmability/30_procs_facility.sql.
   - Idempotent: dọn lai 5 bang demo cua rieng Tài; MucHoaHongPT AppendOnly
     nen chi INSERT WHERE NOT EXISTS (RB-24, RB-27). Khong xoa ChiNhanh/NhanVien
     cua nguoi khac, chi bo sung theo khoa.
   - Du lieu can co cho 4.1 / KT-06:
       * 12 ChiNhanh, 120 NhanVien, 60 HLV.
       * LichSuCongTac lien mach (RB-08/09/13), co HLV MaNV = 1 doi CN
         giua ky thang 6/2026 (CN 1 -> CN 2 tu 2026-06-16) de thay sai RB-21.
       * 84.000 dong LichHenPT_V5Bench (mo phong LichHenPT cua Tony, >= 70.000),
         MaCN luon gan = CN hien tai => Baseline (gom theo lh.MaCN) sai,
         Sau (JOIN LichSuCongTac tai ngay day) dung.
       * HoaHongPT thang 6/2026 duoc tinh bang sp_TinhHoaHongPT.
   - Chay bang sqlcmd: them -f 65001 (UTF-8); SET QUOTED_IDENTIFIER ON bat
     buoc vi co filtered index IX_LichSuCongTac_MaNV_DangMo.
   ===================================================================== */
USE FitLifeHub;
GO
SET NOCOUNT ON;
GO
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.check_constraints
    WHERE name = N'CK_LichHenPT_V5Bench_TrangThai'
      AND parent_object_id = OBJECT_ID(N'dbo.LichHenPT_V5Bench')
      AND definition LIKE N'%N''Hủy''%'
)
BEGIN
    RAISERROR(N'Chay lai 01_schema/04_facility_v5_tables.sql de cap nhat mien TrangThai truoc khi seed.', 16, 1);
    RETURN;
END;
GO

/* ---------------------------------------------------------------------
   0) Don lai du lieu demo cua rieng Tài (theo thu tu FK nguoc)
      MucHoaHongPT khong xoa vi TRG_MucHoaHongPT_AppendOnly (RB-24/27).
   --------------------------------------------------------------------- */
DELETE FROM dbo.LichHenPT_V5Bench;
DELETE FROM dbo.HoaHongPT;
DELETE FROM dbo.KyHoaHong;
DELETE FROM dbo.LichSuCongTac;
DELETE FROM dbo.HLV;
GO

/* ---------------------------------------------------------------------
   1) ChiNhanh (12) va NhanVien (120) - bo sung idempotent, chi dung cot stub
      hien co trong 01_tables.sql de tuong thich khi schema owner nang cap sau.
   --------------------------------------------------------------------- */
INSERT INTO dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai)
SELECT v.MaCN, v.TenCN, N'Địa chỉ ' + v.TenCN,
       '090' + RIGHT('0000000' + CAST(v.MaCN AS VARCHAR(7)), 7),
       '06:00:00', '22:00:00', 200, N'Đang hoạt động'
FROM (VALUES
    (1,  N'Chi nhánh 01'), (2,  N'Chi nhánh 02'), (3,  N'Chi nhánh 03'),
    (4,  N'Chi nhánh 04'), (5,  N'Chi nhánh 05'), (6,  N'Chi nhánh 06'),
    (7,  N'Chi nhánh 07'), (8,  N'Chi nhánh 08'), (9,  N'Chi nhánh 09'),
    (10, N'Chi nhánh 10'), (11, N'Chi nhánh 11'), (12, N'Chi nhánh 12')
) AS v(MaCN, TenCN)
WHERE NOT EXISTS (SELECT 1 FROM dbo.ChiNhanh c WHERE c.MaCN = v.MaCN);
GO

;WITH so AS (
    SELECT ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS MaNV
    FROM sys.all_objects
)
INSERT INTO dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu)
SELECT so.MaNV,
       N'NV ' + RIGHT(N'000' + CAST(so.MaNV AS NVARCHAR(3)), 3),
       '091' + RIGHT('0000000' + CAST(so.MaNV AS VARCHAR(7)), 7),
       10000000,
       N'Đang làm',
       CASE WHEN so.MaNV <= 60 THEN N'HLV'
            WHEN so.MaNV <= 80 THEN N'Lễ tân'
            WHEN so.MaNV <= 100 THEN N'Nhân viên bán hàng'
            ELSE N'Quản lý chi nhánh' END
FROM so
WHERE so.MaNV <= 120
  AND NOT EXISTS (SELECT 1 FROM dbo.NhanVien nv WHERE nv.MaNV = so.MaNV);
GO

/* ---------------------------------------------------------------------
   2) HLV (MaNV 1..60) - bang con cua NhanVien (RB-04)
   --------------------------------------------------------------------- */
;WITH so AS (
    SELECT ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS MaNV
    FROM sys.all_objects
)
INSERT INTO dbo.HLV (MaNV)
SELECT so.MaNV
FROM so
WHERE so.MaNV <= 60
  AND NOT EXISTS (SELECT 1 FROM dbo.HLV h WHERE h.MaNV = so.MaNV);
GO

/* ---------------------------------------------------------------------
   3) LichSuCongTac - khoang [NgayBatDau, NgayKetThuc] lien mach,
      HLV 1 doi CN 1 -> 2 dung vao dau ky thang 7/2026 (khong khe ho).
   --------------------------------------------------------------------- */
;WITH so AS (
    SELECT ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS MaNV
    FROM sys.all_objects
)
INSERT INTO dbo.LichSuCongTac (MaNV, NgayBatDau, MaCN, NgayKetThuc)
SELECT so.MaNV,
       CONVERT(DATE, '2025-01-01'),
       ((so.MaNV - 1) % 12) + 1,
       CASE WHEN so.MaNV = 1 THEN CONVERT(DATE, '2026-06-15') ELSE NULL END
FROM so
WHERE so.MaNV <= 120;
GO

INSERT INTO dbo.LichSuCongTac (MaNV, NgayBatDau, MaCN, NgayKetThuc)
VALUES (1, CONVERT(DATE, '2026-06-16'), 2, NULL);
GO

/* ---------------------------------------------------------------------
   4) MucHoaHongPT - chi them moi (append-only, RB-24/25/27)
   --------------------------------------------------------------------- */
INSERT INTO dbo.MucHoaHongPT (NgayApDung, SoTien)
SELECT v.NgayApDung, v.SoTien
FROM (VALUES
    (CONVERT(DATE, '2025-01-01'), CAST(150000 AS DECIMAL(18,0))),
    (CONVERT(DATE, '2026-01-01'), CAST(180000 AS DECIMAL(18,0))),
    (CONVERT(DATE, '2026-07-01'), CAST(200000 AS DECIMAL(18,0)))
) AS v(NgayApDung, SoTien)
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.MucHoaHongPT m WHERE m.NgayApDung = v.NgayApDung
);
GO

/* ---------------------------------------------------------------------
   5) KyHoaHong - 12 ky nam 2026, deu o trang thai Chưa chốt (RB-23/25/28)
   --------------------------------------------------------------------- */
;WITH ky AS (
    SELECT ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS Thang
    FROM sys.all_objects
)
INSERT INTO dbo.KyHoaHong (Thang, Nam, NgayApDung, TrangThai)
SELECT ky.Thang,
       2026,
       m.NgayApDung,
       N'Chưa chốt'
FROM ky
CROSS APPLY (
    SELECT TOP (1) m2.NgayApDung
    FROM dbo.MucHoaHongPT AS m2
    WHERE m2.NgayApDung <= DATEFROMPARTS(2026, ky.Thang, 1)
    ORDER BY m2.NgayApDung DESC
) AS m
WHERE ky.Thang <= 12;
GO

/* ---------------------------------------------------------------------
   6) LichHenPT_V5Bench - 84.000 dong (>= 70.000), rai deu 365 ngay nam 2026.
      MaCN gan = CN hien tai cua HLV (thay vi CN tai ngay day) de mo phong
      sai lam RB-21 cua Baseline; ~70% TrangThai = N'Đã hoàn thành'.
   --------------------------------------------------------------------- */
;WITH nums AS (
    SELECT ROW_NUMBER() OVER (ORDER BY a.object_id, b.object_id) AS n
    FROM sys.all_objects AS a
    CROSS JOIN sys.all_objects AS b
)
INSERT INTO dbo.LichHenPT_V5Bench (MaHLV, MaCN, ThoiGianBatDau, TrangThai)
SELECT ((nums.n - 1) % 60) + 1,
       lst.MaCN,
       DATEADD(HOUR, 8 + (nums.n % 10),
               DATEADD(DAY, (nums.n - 1) % 365,
                       CONVERT(DATETIME2(3), '2026-01-01T00:00:00'))),
       CASE WHEN (nums.n * 7 + nums.n / 60) % 10 < 7 THEN N'Đã hoàn thành'
            WHEN (nums.n * 7 + nums.n / 60) % 10 = 7 THEN N'Hủy'
            ELSE N'Đã đặt'
       END
FROM nums
JOIN dbo.LichSuCongTac AS lst
  ON lst.MaNV = ((nums.n - 1) % 60) + 1
 AND lst.NgayKetThuc IS NULL
WHERE nums.n <= 84000;
GO

/* ---------------------------------------------------------------------
   7) Tinh HoaHongPT ky thang 6/2026 bang sp_TinhHoaHongPT (RB-21,28,30).
      TongHoaHong KHONG luu: tinh SoBuoi * SoTien khi truy van (RB-26).
   --------------------------------------------------------------------- */
EXEC dbo.sp_TinhHoaHongPT @Thang = 6, @Nam = 2026;
GO

/* ---------------------------------------------------------------------
   8) BANG CHUNG CHO MUC 4.1: so dong that te + kiem tra FK mo coi = 0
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
SELECT N'FK_HLV_MaNV -> NhanVien' AS KhoaNgoai,
       COUNT(*) AS SoDongMoCoi
FROM dbo.HLV h LEFT JOIN dbo.NhanVien nv ON nv.MaNV = h.MaNV
WHERE nv.MaNV IS NULL
UNION ALL
SELECT N'FK_LichSuCongTac_MaNV -> NhanVien',
       COUNT(*) FROM dbo.LichSuCongTac l
       LEFT JOIN dbo.NhanVien nv ON nv.MaNV = l.MaNV WHERE nv.MaNV IS NULL
UNION ALL
SELECT N'FK_LichSuCongTac_MaCN -> ChiNhanh',
       COUNT(*) FROM dbo.LichSuCongTac l
       LEFT JOIN dbo.ChiNhanh c ON c.MaCN = l.MaCN WHERE c.MaCN IS NULL
UNION ALL
SELECT N'FK_KyHoaHong_NgayApDung -> MucHoaHongPT',
       COUNT(*) FROM dbo.KyHoaHong k
       LEFT JOIN dbo.MucHoaHongPT m ON m.NgayApDung = k.NgayApDung WHERE m.NgayApDung IS NULL
UNION ALL
SELECT N'FK_HoaHongPT_MaNV -> HLV',
       COUNT(*) FROM dbo.HoaHongPT hh
       LEFT JOIN dbo.HLV h ON h.MaNV = hh.MaNV WHERE h.MaNV IS NULL
UNION ALL
SELECT N'FK_HoaHongPT_MaCN -> ChiNhanh',
       COUNT(*) FROM dbo.HoaHongPT hh
       LEFT JOIN dbo.ChiNhanh c ON c.MaCN = hh.MaCN WHERE c.MaCN IS NULL
UNION ALL
SELECT N'FK_HoaHongPT_Ky -> KyHoaHong',
       COUNT(*) FROM dbo.HoaHongPT hh
       LEFT JOIN dbo.KyHoaHong k ON k.Thang = hh.Thang AND k.Nam = hh.Nam
       WHERE k.Thang IS NULL
UNION ALL
SELECT N'FK_LichHenPT_V5Bench_MaHLV -> HLV',
       COUNT(*) FROM dbo.LichHenPT_V5Bench b
       LEFT JOIN dbo.HLV h ON h.MaNV = b.MaHLV WHERE h.MaNV IS NULL
UNION ALL
SELECT N'FK_LichHenPT_V5Bench_MaCN -> ChiNhanh',
       COUNT(*) FROM dbo.LichHenPT_V5Bench b
       LEFT JOIN dbo.ChiNhanh c ON c.MaCN = b.MaCN WHERE c.MaCN IS NULL;
GO

PRINT N'== [KT-06] HLV DOI CHI NHANH GIUA KY THANG 6/2026 ==';
SELECT MaNV, NgayBatDau, MaCN, NgayKetThuc
FROM dbo.LichSuCongTac
WHERE MaNV = 1
ORDER BY NgayBatDau;
GO

PRINT N'== [RB-26] MAU TINH TongHoaHong = SoBuoi * SoTien (khong luu cot) ==';
SELECT TOP (5) hh.MaNV, hh.MaCN, hh.Thang, hh.Nam, hh.SoBuoi,
       hh.SoBuoi * m.SoTien AS TongHoaHong
FROM dbo.HoaHongPT AS hh
JOIN dbo.KyHoaHong AS k ON k.Thang = hh.Thang AND k.Nam = hh.Nam
JOIN dbo.MucHoaHongPT AS m ON m.NgayApDung = k.NgayApDung
WHERE hh.Thang = 6 AND hh.Nam = 2026
ORDER BY hh.SoBuoi DESC;
GO
