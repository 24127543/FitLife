/* =====================================================================
   05_seed_roles_hr_pt.sql - FitLife Hub / GD2
   Bo sung du lieu cho cac bang con thieu:
   HLV, LeTan, NhanVienBanHang, QuanLyChiNhanh, LichSuCongTac,
   MucHoaHongPT, KyHoaHong, HoaHongPT, LichHenPT, DanhGiaHLV.

   Idempotent (NOT EXISTS / kiem tra dem). Chay sau 01-04.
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

/* 2) LichSuCongTac: moi NV 1 dong dang mo tai CN phan bo theo MaNV */
INSERT INTO dbo.LichSuCongTac (MaNV, NgayBatDau, MaCN, NgayKetThuc)
SELECT nv.MaNV,
       CAST('2025-01-01' AS DATE),
       ((nv.MaNV - 1) % (SELECT COUNT(*) FROM dbo.ChiNhanh)) + (SELECT MIN(MaCN) FROM dbo.ChiNhanh),
       NULL
FROM dbo.NhanVien nv
WHERE NOT EXISTS (SELECT 1 FROM dbo.LichSuCongTac ls WHERE ls.MaNV = nv.MaNV AND ls.NgayBatDau = '2025-01-01');
GO

/* 3) MucHoaHongPT (append-only) */
INSERT INTO dbo.MucHoaHongPT (NgayApDung, SoTien)
SELECT v.NgayApDung, v.SoTien
FROM (VALUES
    (CAST('2025-01-01' AS DATE), CAST(100000 AS DECIMAL(18,0))),
    (CAST('2026-01-01' AS DATE), CAST(120000 AS DECIMAL(18,0)))
) v(NgayApDung, SoTien)
WHERE NOT EXISTS (SELECT 1 FROM dbo.MucHoaHongPT m WHERE m.NgayApDung = v.NgayApDung);
GO

/* 4) KyHoaHong + HoaHongPT (mau) */
INSERT INTO dbo.KyHoaHong (Thang, Nam, TrangThai, NgayTinh)
SELECT v.Thang, v.Nam, v.TrangThai, v.NgayTinh
FROM (VALUES
    (CAST(12 AS TINYINT), CAST(2025 AS SMALLINT), N'Đã chốt', CAST('2026-01-01T00:00:00' AS DATETIME2(0))),
    (CAST(1 AS TINYINT), CAST(2026 AS SMALLINT), N'Đã chốt', CAST('2026-02-01T00:00:00' AS DATETIME2(0))),
    (CAST(2 AS TINYINT), CAST(2026 AS SMALLINT), N'Chưa chốt', CAST(NULL AS DATETIME2(0)))
) v(Thang, Nam, TrangThai, NgayTinh)
WHERE NOT EXISTS (SELECT 1 FROM dbo.KyHoaHong k WHERE k.Thang = v.Thang AND k.Nam = v.Nam);
GO

/* HoaHongPT: chi insert cho ky CHUA CHOT (trigger chan sua ky da chot) */
INSERT INTO dbo.HoaHongPT (MaHLV, MaCN, Thang, Nam, SoBuoiHoanThanh, MucHoaHongApDung)
SELECT h.MaNV, ls.MaCN, k.Thang, k.Nam,
       (ABS(CHECKSUM(h.MaNV, k.Thang, k.Nam)) % 30) AS SoBuoiHoanThanh,
       CASE WHEN k.Nam >= 2026 THEN 120000 ELSE 100000 END
FROM dbo.HLV h
JOIN dbo.LichSuCongTac ls ON ls.MaNV = h.MaNV AND ls.NgayKetThuc IS NULL
JOIN dbo.KyHoaHong k ON k.TrangThai = N'Chưa chốt'
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.HoaHongPT x
    WHERE x.MaHLV = h.MaNV AND x.MaCN = ls.MaCN AND x.Thang = k.Thang AND x.Nam = k.Nam
);
GO

/* 5) LichHenPT (seed mau >= 1000 dong, dung GoiDaMua PT 1-1 neu co; neu khong tao goi PT gia lap) */
IF NOT EXISTS (SELECT 1 FROM dbo.LichHenPT)
BEGIN
    DECLARE @CntHLV INT = (SELECT COUNT(*) FROM dbo.HLV);
    DECLARE @MinHLV INT = (SELECT MIN(MaNV) FROM dbo.HLV);
    DECLARE @CntCN  INT = (SELECT COUNT(*) FROM dbo.ChiNhanh);
    DECLARE @MinCN  INT = (SELECT MIN(MaCN) FROM dbo.ChiNhanh);

    IF @CntHLV > 0
    BEGIN
        /* Uu tien goi PT 1-1 da mua */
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
                SELECT TOP (5000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
                FROM sys.all_objects a CROSS JOIN sys.all_objects b
            ),
            src AS (
                SELECT n,
                       ((n - 1) % @CntPT) + 1 AS grn,
                       ((n - 1) % @CntHLV) + 1 AS hrn,
                       ((n - 1) % @CntCN) + 1 AS crn
                FROM nums
            )
            INSERT INTO dbo.LichHenPT (MaHV, MaGoiDM, MaHLV, MaCN, ThoiGianBatDau, TrangThai)
            SELECT p.MaHV, p.MaGoiDM,
                   h.MaNV,
                   c.MaCN,
                   DATEADD(MINUTE, (s.n % 8) * 60,
                       DATEADD(DAY, (s.n % 365), CAST('2026-01-01T08:00:00' AS DATETIME2(3)))) AS ThoiGianBatDau,
                   CASE WHEN (s.n % 10) < 7 THEN N'Đã hoàn thành'
                        WHEN (s.n % 10) < 9 THEN N'Đã đặt'
                        ELSE N'Hủy' END
            FROM src s
            JOIN #PTGoi p ON p.rn = s.grn
            JOIN (SELECT MaNV, ROW_NUMBER() OVER (ORDER BY MaNV) rn FROM dbo.HLV) h ON h.rn = s.hrn
            JOIN (SELECT MaCN, ROW_NUMBER() OVER (ORDER BY MaCN) rn FROM dbo.ChiNhanh) c ON c.rn = s.crn;
        END
        ELSE
        BEGIN
            /* Fallback: tao lich tu GoiDaMua bat ky (van thoa FK) */
            ;WITH g AS (
                SELECT TOP (5000) MaGoiDM, MaHV, ROW_NUMBER() OVER (ORDER BY MaGoiDM) AS rn
                FROM dbo.GoiDaMua
            )
            INSERT INTO dbo.LichHenPT (MaHV, MaGoiDM, MaHLV, MaCN, ThoiGianBatDau, TrangThai)
            SELECT g.MaHV, g.MaGoiDM,
                   h.MaNV, c.MaCN,
                   DATEADD(MINUTE, (g.rn % 8) * 60,
                       DATEADD(DAY, (g.rn % 365), CAST('2026-01-01T08:00:00' AS DATETIME2(3)))),
                   CASE WHEN (g.rn % 10) < 7 THEN N'Đã hoàn thành'
                        WHEN (g.rn % 10) < 9 THEN N'Đã đặt'
                        ELSE N'Hủy' END
            FROM g
            JOIN (SELECT MaNV, ROW_NUMBER() OVER (ORDER BY MaNV) rn FROM dbo.HLV) h ON h.rn = ((g.rn - 1) % @CntHLV) + 1
            JOIN (SELECT MaCN, ROW_NUMBER() OVER (ORDER BY MaCN) rn FROM dbo.ChiNhanh) c ON c.rn = ((g.rn - 1) % @CntCN) + 1;
        END

        DROP TABLE IF EXISTS #PTGoi;
    END
END
GO

/* 6) DanhGiaHLV (cho mot phan lich da hoan thanh) */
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

/* 7) Benchmark-only table: 84.000 rows for the KT-05 before/after comparison */
DECLARE @BenchCount BIGINT = (SELECT COUNT_BIG(*) FROM dbo.LichHenPT_V5Bench);
IF @BenchCount >= 84000
BEGIN
    PRINT N'[SKIP] LichHenPT_V5Bench da co ' + CAST(@BenchCount AS NVARCHAR(20)) + N' dong.';
END
ELSE IF @BenchCount > 0
BEGIN
    RAISERROR(N'LichHenPT_V5Bench dang co duoi 84.000 dong; khong tu dong chen lap.', 16, 1);
    RETURN;
END
ELSE
BEGIN
    DECLARE @BenchHLVCount INT = (SELECT COUNT(*) FROM dbo.HLV);
    DECLARE @BenchCNCount INT = (SELECT COUNT(*) FROM dbo.ChiNhanh);

    IF @BenchHLVCount = 0 OR @BenchCNCount = 0
    BEGIN
        RAISERROR(N'Thieu HLV hoac ChiNhanh de tao du lieu benchmark KT-05.', 16, 1);
        RETURN;
    END;

    ;WITH HLVMap AS
    (
        SELECT MaNV, ROW_NUMBER() OVER (ORDER BY MaNV) AS rn
        FROM dbo.HLV
    ),
    CNMap AS
    (
        SELECT MaCN, ROW_NUMBER() OVER (ORDER BY MaCN) AS rn
        FROM dbo.ChiNhanh
    ),
    Tally AS
    (
        SELECT TOP (84000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
        FROM sys.all_objects AS a
        CROSS JOIN sys.all_objects AS b
    )
    INSERT INTO dbo.LichHenPT_V5Bench (MaHLV, MaCN, ThoiGianBatDau, TrangThai)
    SELECT
        h.MaNV,
        c.MaCN,
        DATEADD(MINUTE,
            CASE WHEN t.n = 1 THEN 1080 ELSE (t.n % 24) * 60 END,
            DATEADD(DAY,
                CASE WHEN t.n = 1 THEN 165 ELSE (t.n * 13) % 365 END,
                CAST('2026-01-01T00:00:00' AS DATETIME2(3)))),
        CASE WHEN t.n = 1 THEN N'Đã đặt'
             WHEN t.n % 10 < 7 THEN N'Đã hoàn thành'
             WHEN t.n % 10 < 9 THEN N'Đã đặt'
             ELSE N'Hủy' END
    FROM Tally AS t
    JOIN HLVMap AS h ON h.rn = ((t.n - 1) % @BenchHLVCount) + 1
    JOIN CNMap AS c ON c.rn = ((t.n - 1) % @BenchCNCount) + 1;
END;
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
UNION ALL SELECT N'FK_HoaHongPT_HLV', COUNT(*) FROM dbo.HoaHongPT hh LEFT JOIN dbo.HLV h ON h.MaNV=hh.MaHLV WHERE h.MaNV IS NULL
UNION ALL SELECT N'FK_LichHenPT_GoiDaMua(HV)', COUNT(*) FROM dbo.LichHenPT lh LEFT JOIN dbo.GoiDaMua g ON g.MaGoiDM=lh.MaGoiDM AND g.MaHV=lh.MaHV WHERE g.MaGoiDM IS NULL
UNION ALL SELECT N'FK_LichHenPT_HLV', COUNT(*) FROM dbo.LichHenPT lh LEFT JOIN dbo.HLV h ON h.MaNV=lh.MaHLV WHERE h.MaNV IS NULL
UNION ALL SELECT N'FK_DanhGiaHLV_LichHenPT', COUNT(*) FROM dbo.DanhGiaHLV dg LEFT JOIN dbo.LichHenPT lh ON lh.MaLichHen=dg.MaLichHen WHERE lh.MaLichHen IS NULL;
GO
