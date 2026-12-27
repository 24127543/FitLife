/* =====================================================================
   05_seed_roles_hr_pt.sql - FitLife Hub / GD2
   Bo sung du lieu cho cac bang con va du lieu V5/KT-06:
   HLV, LeTan, NhanVienBanHang, QuanLyChiNhanh, LichSuCongTac,
   MucHoaHongPT, KyHoaHong, HoaHongPT, LichHenPT, DanhGiaHLV.

   - LichSuCongTac: 120 dong ban dau + 1 dong dieu chuyen HLV 1 (CN1 -> CN2
     hieu luc 16/06/2026) = 121 dong, khop kich ban RB-21/KT-06.
   - KyHoaHong: 12 ky nam 2026 (Chua chot); MucHoaHongPT: 3 muc.
   - LichHenPT: 84.000 dong (bang that, >= 70.000), phan bo theo 60 HLV va
     gan MaCN theo chi nhanh hien tai de tai hien loi RB-21 tren baseline.
   - HoaHongPT: goi sp_TinhHoaHongPT cho ky 6/2026 de sinh 61 dong
     (60 HLV + HLV 1 tach 2 chi nhanh theo ngay day).
   - DanhGiaHLV: 1.000 dong mau tren lich Da hoan thanh.

   Idempotent (kiem tra NOT EXISTS / dem). Chay sau 01-04.
   ===================================================================== */
USE FitLifeHub;
GO
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* 1) Role tables theo ChucVu */
INSERT INTO dbo.HLV (MaNV)
SELECT nv.MaNV FROM dbo.NhanVien nv
WHERE nv.ChucVu = N'HLV'
  AND NOT EXISTS (SELECT 1 FROM dbo.HLV h WHERE h.MaNV = nv.MaNV);
GO

INSERT INTO dbo.LeTan (MaNV)
SELECT nv.MaNV FROM dbo.NhanVien nv
WHERE nv.ChucVu = N'Lễ tân'
  AND NOT EXISTS (SELECT 1 FROM dbo.LeTan l WHERE l.MaNV = nv.MaNV);
GO

INSERT INTO dbo.NhanVienBanHang (MaNV)
SELECT nv.MaNV FROM dbo.NhanVien nv
WHERE nv.ChucVu = N'Nhân viên bán hàng'
  AND NOT EXISTS (SELECT 1 FROM dbo.NhanVienBanHang b WHERE b.MaNV = nv.MaNV);
GO

/* QuanLyChiNhanh: 1 QL / CN (UQ MaCN). Chon NV quan ly co MaNV nho nhat theo CN */
;WITH ql AS (
    SELECT nv.MaNV, ((nv.MaNV - 101) % 12) + 1 AS MaCN,
           ROW_NUMBER() OVER (PARTITION BY ((nv.MaNV - 101) % 12) + 1 ORDER BY nv.MaNV) AS rn
    FROM dbo.NhanVien nv
    WHERE nv.ChucVu = N'Quản lý chi nhánh'
)
INSERT INTO dbo.QuanLyChiNhanh (MaNV, MaCN)
SELECT q.MaNV, q.MaCN
FROM ql q
WHERE q.rn = 1
  AND NOT EXISTS (SELECT 1 FROM dbo.QuanLyChiNhanh x WHERE x.MaNV = q.MaNV OR x.MaCN = q.MaCN);
GO

/* 2) LichSuCongTac: moi NV 1 dong dang mo tai CN phan bo theo MaNV
      (doi voi QuanLyChiNhanh dung dung MaCN da phan o tren) */
INSERT INTO dbo.LichSuCongTac (MaNV, NgayBatDau, MaCN, NgayKetThuc)
SELECT nv.MaNV,
       CAST('2025-01-01' AS DATE),
       COALESCE(
           (SELECT q.MaCN FROM dbo.QuanLyChiNhanh q WHERE q.MaNV = nv.MaNV),
           ((nv.MaNV - 1) % (SELECT COUNT(*) FROM dbo.ChiNhanh)) + (SELECT MIN(MaCN) FROM dbo.ChiNhanh)
       ),
       NULL
FROM dbo.NhanVien nv
WHERE NOT EXISTS (SELECT 1 FROM dbo.LichSuCongTac ls WHERE ls.MaNV = nv.MaNV AND ls.NgayBatDau = '2025-01-01');
GO

/* 2b) Dieu chuyen HLV 1 tu CN1 sang CN2 hieu luc 16/06/2026 (KB-08/KT-06) */
IF NOT EXISTS (
    SELECT 1 FROM dbo.LichSuCongTac
    WHERE MaNV = 1 AND NgayBatDau = '2025-01-01' AND NgayKetThuc = '2026-06-15'
)
BEGIN
    UPDATE dbo.LichSuCongTac
    SET NgayKetThuc = '2026-06-15'
    WHERE MaNV = 1 AND NgayBatDau = '2025-01-01' AND NgayKetThuc IS NULL;
END;
GO

IF NOT EXISTS (
    SELECT 1 FROM dbo.LichSuCongTac
    WHERE MaNV = 1 AND NgayBatDau = '2026-06-16'
)
BEGIN
    INSERT INTO dbo.LichSuCongTac (MaNV, NgayBatDau, MaCN, NgayKetThuc)
    VALUES (1, '2026-06-16', 2, NULL);
END;
GO

/* 3) MucHoaHongPT (append-only): 3 muc, muc 2026-01-01 ap dung cho ky 6/2026 */
INSERT INTO dbo.MucHoaHongPT (NgayApDung, SoTien)
SELECT v.NgayApDung, v.SoTien
FROM (VALUES
    (CAST('2025-01-01' AS DATE), CAST(100000 AS DECIMAL(18,0))),
    (CAST('2026-01-01' AS DATE), CAST(120000 AS DECIMAL(18,0))),
    (CAST('2026-10-01' AS DATE), CAST(140000 AS DECIMAL(18,0)))
) v(NgayApDung, SoTien)
WHERE NOT EXISTS (SELECT 1 FROM dbo.MucHoaHongPT m WHERE m.NgayApDung = v.NgayApDung);
GO

/* 4) KyHoaHong: rate duoc chon theo muc hieu luc dau moi ky */
INSERT INTO dbo.KyHoaHong (Thang, Nam, NgayApDung, TrangThai)
SELECT CAST(v.Thang AS TINYINT), CAST(2026 AS SMALLINT), v.NgayApDung, N'Chưa chốt'
FROM (VALUES
    (1, CAST('2026-01-01' AS DATE)), (2, CAST('2026-01-01' AS DATE)),
    (3, CAST('2026-01-01' AS DATE)), (4, CAST('2026-01-01' AS DATE)),
    (5, CAST('2026-01-01' AS DATE)), (6, CAST('2026-01-01' AS DATE)),
    (7, CAST('2026-01-01' AS DATE)), (8, CAST('2026-01-01' AS DATE)),
    (9, CAST('2026-01-01' AS DATE)), (10, CAST('2026-10-01' AS DATE)),
    (11, CAST('2026-10-01' AS DATE)), (12, CAST('2026-10-01' AS DATE))
) AS v(Thang, NgayApDung)
WHERE NOT EXISTS (SELECT 1 FROM dbo.KyHoaHong k WHERE k.Thang = v.Thang AND k.Nam = 2026);
GO

/* 5) LichHenPT: 84.000 dong, ngan hang 2026, 70% Da hoan thanh;
      MaCN tren LichHenPT gan theo CN hien tai cua HLV (co y tai hien RB-21). */
IF NOT EXISTS (SELECT 1 FROM dbo.LichHenPT)
BEGIN
    DECLARE @SoLichHenPT INT = 84000;
    DECLARE @CntHLV INT = (SELECT COUNT(*) FROM dbo.HLV);

    IF @CntHLV > 0
    BEGIN
        IF OBJECT_ID('tempdb..#PTGoi') IS NOT NULL DROP TABLE #PTGoi;
        CREATE TABLE #PTGoi (rn INT PRIMARY KEY, MaGoiDM INT NOT NULL, MaHV INT NOT NULL);
        INSERT INTO #PTGoi (rn, MaGoiDM, MaHV)
        SELECT ROW_NUMBER() OVER (ORDER BY gdm.MaGoiDM), gdm.MaGoiDM, gdm.MaHV
        FROM dbo.GoiDaMua gdm
        JOIN dbo.GoiDichVu dv ON dv.MaGoi = gdm.MaGoi
        WHERE dv.LoaiGoi = N'PT 1-1';

        DECLARE @CntPT INT = (SELECT COUNT(*) FROM #PTGoi);

        IF @CntPT > 0
        BEGIN
            ;WITH nums AS (
                SELECT TOP (@SoLichHenPT) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
                FROM sys.all_objects a CROSS JOIN sys.all_objects b CROSS JOIN sys.all_objects c
            ),
            hlv AS (
                SELECT h.MaNV,
                       ROW_NUMBER() OVER (ORDER BY h.MaNV) AS rn,
                       ls.MaCN AS MaCNHienTai
                FROM dbo.HLV h
                JOIN dbo.LichSuCongTac ls
                  ON ls.MaNV = h.MaNV AND ls.NgayKetThuc IS NULL
            ),
            src AS (
                SELECT n,
                       ((n - 1) % @CntPT) + 1 AS grn,
                       ((n - 1) % @CntHLV) + 1 AS hrn,
                       CASE WHEN ((n / @CntHLV) % 10) < 7 THEN N'Đã hoàn thành'
                            WHEN ((n / @CntHLV) % 10) < 9 THEN N'Đã đặt'
                            ELSE N'Hủy' END AS TrangThai
                FROM nums
            ),
            booked AS (
                SELECT s.n,
                       ROW_NUMBER() OVER (PARTITION BY h.MaNV ORDER BY s.n) AS Slot
                FROM src AS s
                JOIN hlv AS h ON h.rn = s.hrn
                WHERE s.TrangThai = N'Đã đặt'
            )
            INSERT INTO dbo.LichHenPT (MaHV, MaGoiDM, MaHLV, MaCN, ThoiGianBatDau, TrangThai)
            SELECT p.MaHV, p.MaGoiDM, h.MaNV, h.MaCNHienTai,
                   CASE WHEN s.TrangThai = N'Đã đặt'
                        THEN DATEADD(HOUR, 18,
                             DATEADD(DAY, (b.Slot - 1) % 365,
                                 CAST('2026-01-01T00:00:00' AS DATETIME2(3))))
                        ELSE DATEADD(MINUTE, (s.n % 8) * 60,
                             DATEADD(DAY, (s.n - 1) % 365,
                                 CAST('2026-01-01T08:00:00' AS DATETIME2(3))))
                   END AS ThoiGianBatDau,
                   s.TrangThai
            FROM src s
            JOIN #PTGoi p ON p.rn = s.grn
            JOIN hlv h ON h.rn = s.hrn
            LEFT JOIN booked b ON b.n = s.n;
        END
        ELSE
        BEGIN
            /* Fallback: tao lich tu GoiDaMua bat ky (van thoa FK) */
            ;WITH nums AS (
                SELECT TOP (@SoLichHenPT) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
                FROM sys.all_objects a CROSS JOIN sys.all_objects b CROSS JOIN sys.all_objects c
            ),
            g AS (
                SELECT MaGoiDM, MaHV, ROW_NUMBER() OVER (ORDER BY MaGoiDM) AS rn
                FROM dbo.GoiDaMua
            ),
            hlv AS (
                SELECT h.MaNV, ROW_NUMBER() OVER (ORDER BY h.MaNV) AS rn,
                       ls.MaCN AS MaCNHienTai
                FROM dbo.HLV h
                JOIN dbo.LichSuCongTac ls ON ls.MaNV = h.MaNV AND ls.NgayKetThuc IS NULL
            ),
            src AS (
                SELECT n,
                       ((n - 1) % @CntHLV) + 1 AS hrn,
                       CASE WHEN ((n / @CntHLV) % 10) < 7 THEN N'Đã hoàn thành'
                            WHEN ((n / @CntHLV) % 10) < 9 THEN N'Đã đặt'
                            ELSE N'Hủy' END AS TrangThai
                FROM nums
            ),
            booked AS (
                SELECT s.n,
                       ROW_NUMBER() OVER (PARTITION BY h.MaNV ORDER BY s.n) AS Slot
                FROM src AS s
                JOIN hlv AS h ON h.rn = s.hrn
                WHERE s.TrangThai = N'Đã đặt'
            )
            INSERT INTO dbo.LichHenPT (MaHV, MaGoiDM, MaHLV, MaCN, ThoiGianBatDau, TrangThai)
            SELECT g.MaHV, g.MaGoiDM, h.MaNV, h.MaCNHienTai,
                   CASE WHEN s.TrangThai = N'Đã đặt'
                        THEN DATEADD(HOUR, 18,
                             DATEADD(DAY, (b.Slot - 1) % 365,
                                 CAST('2026-01-01T00:00:00' AS DATETIME2(3))))
                        ELSE DATEADD(MINUTE, (s.n % 8) * 60,
                             DATEADD(DAY, (s.n - 1) % 365,
                                 CAST('2026-01-01T08:00:00' AS DATETIME2(3))))
                   END,
                   s.TrangThai
            FROM src s
            JOIN g ON g.rn = ((s.n - 1) % (SELECT COUNT(*) FROM g)) + 1
            JOIN hlv h ON h.rn = s.hrn
            LEFT JOIN booked b ON b.n = s.n;
        END

        DROP TABLE IF EXISTS #PTGoi;
    END
END
GO

/* 6) HoaHongPT cho ky 6/2026: goi sp_TinhHoaHongPT (khong cong don, tinh CN theo ngay day) */
IF NOT EXISTS (SELECT 1 FROM dbo.HoaHongPT WHERE Thang = 6 AND Nam = 2026)
    EXEC dbo.sp_TinhHoaHongPT @Thang = 6, @Nam = 2026;
GO

/* 7) DanhGiaHLV (1.000 dong mau tren lich Da hoan thanh) */
IF NOT EXISTS (SELECT 1 FROM dbo.DanhGiaHLV)
BEGIN
    INSERT INTO dbo.DanhGiaHLV (MaLichHen, DiemDanhGia, NhanXet, NgayDG)
    SELECT TOP (1000)
        lh.MaLichHen,
        CAST((ABS(CHECKSUM(lh.MaLichHen)) % 5) + 1 AS TINYINT) AS DiemDanhGia,
        N'Đánh giá tự động #' + CAST(lh.MaLichHen AS NVARCHAR(20)) AS NhanXet,
        DATEADD(DAY, 1, lh.ThoiGianBatDau) AS NgayDG
    FROM dbo.LichHenPT lh
    WHERE lh.TrangThai = N'Đã hoàn thành'
    ORDER BY lh.MaLichHen;
END
GO

PRINT N'== [05] SO DONG THUC TE ==';
SELECT N'HLV' AS Bang, COUNT(*) AS SoDong FROM dbo.HLV
UNION ALL SELECT N'LeTan', COUNT(*) FROM dbo.LeTan
UNION ALL SELECT N'NhanVienBanHang', COUNT(*) FROM dbo.NhanVienBanHang
UNION ALL SELECT N'QuanLyChiNhanh', COUNT(*) FROM dbo.QuanLyChiNhanh
UNION ALL SELECT N'LichSuCongTac', COUNT(*) FROM dbo.LichSuCongTac
UNION ALL SELECT N'MucHoaHongPT', COUNT(*) FROM dbo.MucHoaHongPT
UNION ALL SELECT N'KyHoaHong', COUNT(*) FROM dbo.KyHoaHong
UNION ALL SELECT N'HoaHongPT', COUNT(*) FROM dbo.HoaHongPT
UNION ALL SELECT N'LichHenPT', COUNT(*) FROM dbo.LichHenPT
UNION ALL SELECT N'DanhGiaHLV', COUNT(*) FROM dbo.DanhGiaHLV;
GO

PRINT N'== [05] KIEM TRA FK MO COI (tat ca phai = 0) ==';
SELECT N'FK_HLV_NhanVien' AS KiemTra, COUNT(*) AS MoCoi FROM dbo.HLV h LEFT JOIN dbo.NhanVien nv ON nv.MaNV=h.MaNV WHERE nv.MaNV IS NULL
UNION ALL SELECT N'FK_LichSuCongTac_NV', COUNT(*) FROM dbo.LichSuCongTac ls LEFT JOIN dbo.NhanVien nv ON nv.MaNV=ls.MaNV WHERE nv.MaNV IS NULL
UNION ALL SELECT N'FK_LichSuCongTac_CN', COUNT(*) FROM dbo.LichSuCongTac ls LEFT JOIN dbo.ChiNhanh cn ON cn.MaCN=ls.MaCN WHERE cn.MaCN IS NULL
UNION ALL SELECT N'FK_HoaHongPT_HLV', COUNT(*) FROM dbo.HoaHongPT hh LEFT JOIN dbo.HLV h ON h.MaNV=hh.MaNV WHERE h.MaNV IS NULL
UNION ALL SELECT N'FK_HoaHongPT_CN', COUNT(*) FROM dbo.HoaHongPT hh LEFT JOIN dbo.ChiNhanh cn ON cn.MaCN=hh.MaCN WHERE cn.MaCN IS NULL
UNION ALL SELECT N'FK_HoaHongPT_Ky', COUNT(*) FROM dbo.HoaHongPT hh LEFT JOIN dbo.KyHoaHong k ON k.Thang=hh.Thang AND k.Nam=hh.Nam WHERE k.Thang IS NULL
UNION ALL SELECT N'FK_KyHoaHong_MucHoaHong', COUNT(*) FROM dbo.KyHoaHong k LEFT JOIN dbo.MucHoaHongPT m ON m.NgayApDung=k.NgayApDung WHERE m.NgayApDung IS NULL
UNION ALL SELECT N'FK_LichHenPT_GoiDaMua(HV)', COUNT(*) FROM dbo.LichHenPT lh LEFT JOIN dbo.GoiDaMua g ON g.MaGoiDM=lh.MaGoiDM AND g.MaHV=lh.MaHV WHERE g.MaGoiDM IS NULL
UNION ALL SELECT N'FK_LichHenPT_HLV', COUNT(*) FROM dbo.LichHenPT lh LEFT JOIN dbo.HLV h ON h.MaNV=lh.MaHLV WHERE h.MaNV IS NULL
UNION ALL SELECT N'FK_DanhGiaHLV_LichHenPT', COUNT(*) FROM dbo.DanhGiaHLV dg LEFT JOIN dbo.LichHenPT lh ON lh.MaLichHen=dg.MaLichHen WHERE lh.MaLichHen IS NULL;
GO
