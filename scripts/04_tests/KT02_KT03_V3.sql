/*
===============================================================================
File:      KT02_KT03_V3.sql
Project:   FitLifeHub
Purpose:   Performance verification for KT-02 and KT-03 [V3] / KB-10
Database:  FitLifeHub (SQL Server)
Run with:  SSMS. Enable "Include Actual Execution Plan" (Ctrl+M) before running.
           Keep STATISTICS IO/TIME messages from the Messages tab.
===============================================================================

IMPORTANT
1. Script follows Báo_cáo_GĐ_2.docx:
   - MaCN = 1
   - 01/06/2026 <= date < 01/07/2026
   - One warm-up execution, then 3 measured executions per configuration.
2. It refreshes TongHopDoanhThuNgay and TongHopLapDayGio for June 2026
   BEFORE benchmarking. These procedures rebuild the summaries for ALL branches
   in that date range; they do not create or delete business transactions.
3. Run after deploying the optimized V3 schema, indexes, and procedures.
4. Run when no other test/demo workload is modifying June 2026 data.
5. Baseline deliberately forces a clustered-index scan (INDEX(1), FORCESCAN).
   Optimized queries read the corresponding summary table.
6. The script checks result equality. It does not fabricate performance values:
   record elapsed time, CPU, logical reads, physical reads from SSMS Messages.
===============================================================================
*/

USE FitLifeHub;
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @MaCN INT = 1;
DECLARE @TuNgay DATE = '20260601';
DECLARE @DenNgay DATE = '20260701'; -- exclusive upper bound
DECLARE @SoNgay INT = DATEDIFF(DAY, @TuNgay, @DenNgay);
DECLARE @DenNgayChot DATE = DATEADD(DAY, -1, @DenNgay); -- ngay 30/06/2026, inclusive

IF DB_NAME() <> N'FitLifeHub'
    THROW 51000, N'Hay chay script trong database FitLifeHub.', 1;

IF NOT EXISTS (SELECT 1 FROM dbo.ChiNhanh WHERE MaCN = @MaCN)
    THROW 51001, N'Khong ton tai MaCN = 1 theo dieu kien KT-02/KT-03.', 1;

IF OBJECT_ID(N'dbo.TongHopDoanhThuNgay', N'U') IS NULL
   OR OBJECT_ID(N'dbo.TongHopLapDayGio', N'U') IS NULL
   OR OBJECT_ID(N'dbo.usp_TongHop_DoanhThu', N'P') IS NULL
   OR OBJECT_ID(N'dbo.usp_Job_TongHopLapDay', N'P') IS NULL
    THROW 51002, N'Thieu bang tong hop hoac stored procedure V3. Hay deploy day du truoc khi test.', 1;

PRINT N'==============================================================';
PRINT N'CHUAN BI DU LIEU TONG HOP - THANG 06/2026';
PRINT N'==============================================================';

-- Làm mới dữ liệu tổng hợp để phép so sánh không bị ảnh hưởng bởi summary cũ.
EXEC dbo.usp_TongHop_DoanhThu
    @TuNgay = @TuNgay,
    @DenNgay = @DenNgayChot;

EXEC dbo.usp_Job_TongHopLapDay
    @TuNgay = @TuNgay,
    @DenNgay = @DenNgayChot;

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

-------------------------------------------------------------------------------
-- KT-02: DOANH THU THEO CHI NHÁNH
-- Baseline: HoaDon (clustered scan) JOIN ChiTietHoaDon, trừ GiamGia 1 lần/HD.
-- Optimized: TongHopDoanhThuNgay theo (MaCN, Ngay).
-------------------------------------------------------------------------------

IF OBJECT_ID('tempdb..#KT02_Baseline') IS NOT NULL DROP TABLE #KT02_Baseline;
IF OBJECT_ID('tempdb..#KT02_Optimized') IS NOT NULL DROP TABLE #KT02_Optimized;
IF OBJECT_ID('tempdb..#KT02_Diff') IS NOT NULL DROP TABLE #KT02_Diff;

CREATE TABLE #KT02_Baseline
(
    Ngay DATE NOT NULL PRIMARY KEY,
    SoHoaDon INT NOT NULL,
    TongDoanhThu DECIMAL(38,0) NOT NULL
);

CREATE TABLE #KT02_Optimized
(
    Ngay DATE NOT NULL PRIMARY KEY,
    SoHoaDon INT NOT NULL,
    TongDoanhThu DECIMAL(38,0) NOT NULL
);

PRINT N'KT-02 | Warm-up BASELINE (khong ghi vao bang ket qua do)';
;WITH DoanhThuTungHoaDon AS
(
    SELECT hd.MaHD, hd.MaCN, hd.NgayLap,
           SUM(ct.SoLuong * ct.DonGia) - hd.GiamGia AS DoanhThu
    FROM dbo.HoaDon AS hd WITH (INDEX(1), FORCESCAN)
    INNER JOIN dbo.ChiTietHoaDon AS ct
        ON ct.MaHD = hd.MaHD
    WHERE hd.MaCN = @MaCN
      AND hd.NgayLap >= @TuNgay
      AND hd.NgayLap < @DenNgay
    GROUP BY hd.MaHD, hd.MaCN, hd.NgayLap, hd.GiamGia
)
SELECT NgayLap AS Ngay, COUNT(*) AS SoHoaDon,
       SUM(DoanhThu) AS TongDoanhThu
FROM DoanhThuTungHoaDon
GROUP BY NgayLap
ORDER BY NgayLap
OPTION (RECOMPILE);

PRINT N'KT-02 | Warm-up TOI UU (khong ghi vao bang ket qua do)';
SELECT Ngay, SoHoaDon, TongDoanhThu
FROM dbo.TongHopDoanhThuNgay
WHERE MaCN = @MaCN
  AND Ngay >= @TuNgay
  AND Ngay < @DenNgay
ORDER BY Ngay
OPTION (RECOMPILE);

PRINT N'KT-02 | BASELINE - LAN DO 1/3';
;WITH DoanhThuTungHoaDon AS
(
    SELECT hd.MaHD, hd.MaCN, hd.NgayLap,
           SUM(ct.SoLuong * ct.DonGia) - hd.GiamGia AS DoanhThu
    FROM dbo.HoaDon AS hd WITH (INDEX(1), FORCESCAN)
    INNER JOIN dbo.ChiTietHoaDon AS ct
        ON ct.MaHD = hd.MaHD
    WHERE hd.MaCN = @MaCN
      AND hd.NgayLap >= @TuNgay
      AND hd.NgayLap < @DenNgay
    GROUP BY hd.MaHD, hd.MaCN, hd.NgayLap, hd.GiamGia
)
SELECT NgayLap AS Ngay, COUNT(*) AS SoHoaDon,
       SUM(DoanhThu) AS TongDoanhThu
FROM DoanhThuTungHoaDon
GROUP BY NgayLap
ORDER BY NgayLap
OPTION (RECOMPILE);

PRINT N'KT-02 | BASELINE - LAN DO 2/3';
;WITH DoanhThuTungHoaDon AS
(
    SELECT hd.MaHD, hd.MaCN, hd.NgayLap,
           SUM(ct.SoLuong * ct.DonGia) - hd.GiamGia AS DoanhThu
    FROM dbo.HoaDon AS hd WITH (INDEX(1), FORCESCAN)
    INNER JOIN dbo.ChiTietHoaDon AS ct
        ON ct.MaHD = hd.MaHD
    WHERE hd.MaCN = @MaCN
      AND hd.NgayLap >= @TuNgay
      AND hd.NgayLap < @DenNgay
    GROUP BY hd.MaHD, hd.MaCN, hd.NgayLap, hd.GiamGia
)
SELECT NgayLap AS Ngay, COUNT(*) AS SoHoaDon,
       SUM(DoanhThu) AS TongDoanhThu
FROM DoanhThuTungHoaDon
GROUP BY NgayLap
ORDER BY NgayLap
OPTION (RECOMPILE);

PRINT N'KT-02 | BASELINE - LAN DO 3/3';
;WITH DoanhThuTungHoaDon AS
(
    SELECT hd.MaHD, hd.MaCN, hd.NgayLap,
           SUM(ct.SoLuong * ct.DonGia) - hd.GiamGia AS DoanhThu
    FROM dbo.HoaDon AS hd WITH (INDEX(1), FORCESCAN)
    INNER JOIN dbo.ChiTietHoaDon AS ct
        ON ct.MaHD = hd.MaHD
    WHERE hd.MaCN = @MaCN
      AND hd.NgayLap >= @TuNgay
      AND hd.NgayLap < @DenNgay
    GROUP BY hd.MaHD, hd.MaCN, hd.NgayLap, hd.GiamGia
)
SELECT NgayLap AS Ngay, COUNT(*) AS SoHoaDon,
       SUM(DoanhThu) AS TongDoanhThu
FROM DoanhThuTungHoaDon
GROUP BY NgayLap
ORDER BY NgayLap
OPTION (RECOMPILE);

PRINT N'KT-02 | TOI UU - LAN DO 1/3';
SELECT Ngay, SoHoaDon, TongDoanhThu
FROM dbo.TongHopDoanhThuNgay
WHERE MaCN = @MaCN
  AND Ngay >= @TuNgay
  AND Ngay < @DenNgay
ORDER BY Ngay
OPTION (RECOMPILE);

PRINT N'KT-02 | TOI UU - LAN DO 2/3';
SELECT Ngay, SoHoaDon, TongDoanhThu
FROM dbo.TongHopDoanhThuNgay
WHERE MaCN = @MaCN
  AND Ngay >= @TuNgay
  AND Ngay < @DenNgay
ORDER BY Ngay
OPTION (RECOMPILE);

PRINT N'KT-02 | TOI UU - LAN DO 3/3';
SELECT Ngay, SoHoaDon, TongDoanhThu
FROM dbo.TongHopDoanhThuNgay
WHERE MaCN = @MaCN
  AND Ngay >= @TuNgay
  AND Ngay < @DenNgay
ORDER BY Ngay
OPTION (RECOMPILE);

-- Lưu hai cấu hình để đối soát toàn bộ ngày (không chỉ tổng tháng).
;WITH DoanhThuTungHoaDon AS
(
    SELECT hd.MaHD, hd.MaCN, hd.NgayLap,
           SUM(ct.SoLuong * ct.DonGia) - hd.GiamGia AS DoanhThu
    FROM dbo.HoaDon AS hd WITH (INDEX(1), FORCESCAN)
    INNER JOIN dbo.ChiTietHoaDon AS ct ON ct.MaHD = hd.MaHD
    WHERE hd.MaCN = @MaCN
      AND hd.NgayLap >= @TuNgay AND hd.NgayLap < @DenNgay
    GROUP BY hd.MaHD, hd.MaCN, hd.NgayLap, hd.GiamGia
)
INSERT INTO #KT02_Baseline (Ngay, SoHoaDon, TongDoanhThu)
SELECT NgayLap, COUNT(*), SUM(DoanhThu)
FROM DoanhThuTungHoaDon
GROUP BY NgayLap;

INSERT INTO #KT02_Optimized (Ngay, SoHoaDon, TongDoanhThu)
SELECT Ngay, SoHoaDon, TongDoanhThu
FROM dbo.TongHopDoanhThuNgay
WHERE MaCN = @MaCN
  AND Ngay >= @TuNgay AND Ngay < @DenNgay;

SELECT
    COALESCE(b.Ngay, o.Ngay) AS Ngay,
    b.SoHoaDon AS SoHoaDon_Baseline,
    o.SoHoaDon AS SoHoaDon_ToiUu,
    b.TongDoanhThu AS DoanhThu_Baseline,
    o.TongDoanhThu AS DoanhThu_ToiUu
INTO #KT02_Diff
FROM #KT02_Baseline AS b
FULL OUTER JOIN #KT02_Optimized AS o ON o.Ngay = b.Ngay
WHERE b.Ngay IS NULL OR o.Ngay IS NULL
   OR b.SoHoaDon <> o.SoHoaDon
   OR b.TongDoanhThu <> o.TongDoanhThu;

PRINT N'KT-02 | DOI SOAT: SoDongLech phai bang 0';
SELECT COUNT(*) AS SoDongLech FROM #KT02_Diff;
SELECT * FROM #KT02_Diff ORDER BY Ngay;

-------------------------------------------------------------------------------
-- KT-03: TY LE LAP DAY THEO KHUNG GIO
-- Baseline: quet clustered CheckIn, trai moi luot ra cac gio co mat,
--           COUNT(DISTINCT MaHV) theo ngay/gio.
-- Optimized: TongHopLapDayGio theo (MaCN, Ngay, Gio).
-- Công thức tỷ lệ khớp usp_BaoCao_TyLeLapDay:
-- SUM(SoHoiVien) * 100 / số ngày / SucChua.
-------------------------------------------------------------------------------

IF OBJECT_ID('tempdb..#KT03_Baseline') IS NOT NULL DROP TABLE #KT03_Baseline;
IF OBJECT_ID('tempdb..#KT03_Optimized') IS NOT NULL DROP TABLE #KT03_Optimized;
IF OBJECT_ID('tempdb..#KT03_Diff') IS NOT NULL DROP TABLE #KT03_Diff;

CREATE TABLE #KT03_Baseline
(
    Gio TINYINT NOT NULL PRIMARY KEY,
    SoHoiVienCoMat INT NOT NULL,
    TyLeLapDay DECIMAL(9,2) NOT NULL
);

CREATE TABLE #KT03_Optimized
(
    Gio TINYINT NOT NULL PRIMARY KEY,
    SoHoiVienCoMat INT NOT NULL,
    TyLeLapDay DECIMAL(9,2) NOT NULL
);

DECLARE @SucChua INT;
SELECT @SucChua = SucChua
FROM dbo.ChiNhanh
WHERE MaCN = @MaCN;

IF ISNULL(@SucChua, 0) <= 0
    THROW 51003, N'SucChua cua chi nhanh phai lon hon 0 de tinh ty le lap day.', 1;

PRINT N'KT-03 | Warm-up BASELINE (khong ghi vao bang ket qua do)';
;WITH Gio AS
(
    SELECT n.Gio
    FROM (VALUES
        (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),
        (12),(13),(14),(15),(16),(17),(18),(19),(20),(21),(22),(23)
    ) AS n(Gio)
),
CheckInTheoGio AS
(
    SELECT ci.MaHV,
           CAST(DATEADD(HOUR, DATEDIFF(HOUR, CONVERT(DATETIME2(3), '19000101'),
               ci.ThoiGianVao), CONVERT(DATETIME2(3), '19000101')) AS DATETIME2(3)) AS GioVao,
           ISNULL(ci.ThoiGianRa,
               CASE WHEN CAST(ci.ThoiGianVao AS DATE) = CAST(SYSDATETIME() AS DATE)
                    THEN CAST(SYSDATETIME() AS DATETIME2(3))
                    ELSE ci.ThoiGianVao END) AS GioRa
    FROM dbo.CheckIn AS ci WITH (INDEX(1), FORCESCAN)
    WHERE ci.MaCN = @MaCN
      AND ci.ThoiGianVao >= DATEADD(DAY, -1, CAST(@TuNgay AS DATETIME2(3)))
      AND ci.ThoiGianVao < CAST(@DenNgay AS DATETIME2(3))
),
CoMatTheoNgayGio AS
(
    SELECT CAST(DATEADD(HOUR, n.Gio, c.GioVao) AS DATE) AS Ngay,
           CAST(DATEPART(HOUR, DATEADD(HOUR, n.Gio, c.GioVao)) AS TINYINT) AS Gio,
           COUNT(DISTINCT c.MaHV) AS SoHoiVien
    FROM CheckInTheoGio AS c
    CROSS JOIN (VALUES
        (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),
        (12),(13),(14),(15),(16),(17),(18),(19),(20),(21),(22),(23)
    ) AS n(Gio)
    WHERE (n.Gio = 0 OR DATEADD(HOUR, n.Gio, c.GioVao) < c.GioRa)
      AND DATEADD(HOUR, n.Gio, c.GioVao) >= CAST(@TuNgay AS DATETIME2(3))
      AND DATEADD(HOUR, n.Gio, c.GioVao) < CAST(@DenNgay AS DATETIME2(3))
    GROUP BY CAST(DATEADD(HOUR, n.Gio, c.GioVao) AS DATE),
             CAST(DATEPART(HOUR, DATEADD(HOUR, n.Gio, c.GioVao)) AS TINYINT)
)
SELECT Gio, SUM(SoHoiVien) AS SoHoiVienCoMat,
       CAST(SUM(SoHoiVien) * 100.0 / @SoNgay / @SucChua AS DECIMAL(9,2)) AS TyLeLapDay
FROM CoMatTheoNgayGio
GROUP BY Gio
ORDER BY Gio
OPTION (RECOMPILE);

PRINT N'KT-03 | Warm-up TOI UU (khong ghi vao bang ket qua do)';
SELECT Gio, SUM(SoHoiVien) AS SoHoiVienCoMat,
       CAST(SUM(SoHoiVien) * 100.0 / @SoNgay / @SucChua AS DECIMAL(9,2)) AS TyLeLapDay
FROM dbo.TongHopLapDayGio
WHERE MaCN = @MaCN
  AND Ngay >= @TuNgay AND Ngay < @DenNgay
GROUP BY Gio
ORDER BY Gio
OPTION (RECOMPILE);

-- Ba lần đo baseline.
PRINT N'KT-03 | BASELINE - LAN DO 1/3';
;WITH CheckInTheoGio AS
(
    SELECT ci.MaHV,
           DATEADD(HOUR, DATEDIFF(HOUR, CONVERT(DATETIME2(3), '19000101'),
               ci.ThoiGianVao), CONVERT(DATETIME2(3), '19000101')) AS GioVao,
           ISNULL(ci.ThoiGianRa,
               CASE WHEN CAST(ci.ThoiGianVao AS DATE) = CAST(SYSDATETIME() AS DATE)
                    THEN CAST(SYSDATETIME() AS DATETIME2(3))
                    ELSE ci.ThoiGianVao END) AS GioRa
    FROM dbo.CheckIn AS ci WITH (INDEX(1), FORCESCAN)
    WHERE ci.MaCN = @MaCN
      AND ci.ThoiGianVao >= DATEADD(DAY, -1, CAST(@TuNgay AS DATETIME2(3)))
      AND ci.ThoiGianVao < CAST(@DenNgay AS DATETIME2(3))
),
CoMatTheoNgayGio AS
(
    SELECT CAST(DATEADD(HOUR, n.Gio, c.GioVao) AS DATE) AS Ngay,
           CAST(DATEPART(HOUR, DATEADD(HOUR, n.Gio, c.GioVao)) AS TINYINT) AS Gio,
           COUNT(DISTINCT c.MaHV) AS SoHoiVien
    FROM CheckInTheoGio AS c
    CROSS JOIN (VALUES
        (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),
        (12),(13),(14),(15),(16),(17),(18),(19),(20),(21),(22),(23)
    ) AS n(Gio)
    WHERE (n.Gio = 0 OR DATEADD(HOUR, n.Gio, c.GioVao) < c.GioRa)
      AND DATEADD(HOUR, n.Gio, c.GioVao) >= CAST(@TuNgay AS DATETIME2(3))
      AND DATEADD(HOUR, n.Gio, c.GioVao) < CAST(@DenNgay AS DATETIME2(3))
    GROUP BY CAST(DATEADD(HOUR, n.Gio, c.GioVao) AS DATE),
             CAST(DATEPART(HOUR, DATEADD(HOUR, n.Gio, c.GioVao)) AS TINYINT)
)
SELECT Gio, SUM(SoHoiVien) AS SoHoiVienCoMat,
       CAST(SUM(SoHoiVien) * 100.0 / @SoNgay / @SucChua AS DECIMAL(9,2)) AS TyLeLapDay
FROM CoMatTheoNgayGio
GROUP BY Gio
ORDER BY Gio
OPTION (RECOMPILE);

PRINT N'KT-03 | BASELINE - LAN DO 2/3';
;WITH CheckInTheoGio AS
(
    SELECT ci.MaHV,
           DATEADD(HOUR, DATEDIFF(HOUR, CONVERT(DATETIME2(3), '19000101'),
               ci.ThoiGianVao), CONVERT(DATETIME2(3), '19000101')) AS GioVao,
           ISNULL(ci.ThoiGianRa,
               CASE WHEN CAST(ci.ThoiGianVao AS DATE) = CAST(SYSDATETIME() AS DATE)
                    THEN CAST(SYSDATETIME() AS DATETIME2(3))
                    ELSE ci.ThoiGianVao END) AS GioRa
    FROM dbo.CheckIn AS ci WITH (INDEX(1), FORCESCAN)
    WHERE ci.MaCN = @MaCN
      AND ci.ThoiGianVao >= DATEADD(DAY, -1, CAST(@TuNgay AS DATETIME2(3)))
      AND ci.ThoiGianVao < CAST(@DenNgay AS DATETIME2(3))
),
CoMatTheoNgayGio AS
(
    SELECT CAST(DATEADD(HOUR, n.Gio, c.GioVao) AS DATE) AS Ngay,
           CAST(DATEPART(HOUR, DATEADD(HOUR, n.Gio, c.GioVao)) AS TINYINT) AS Gio,
           COUNT(DISTINCT c.MaHV) AS SoHoiVien
    FROM CheckInTheoGio AS c
    CROSS JOIN (VALUES
        (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),
        (12),(13),(14),(15),(16),(17),(18),(19),(20),(21),(22),(23)
    ) AS n(Gio)
    WHERE (n.Gio = 0 OR DATEADD(HOUR, n.Gio, c.GioVao) < c.GioRa)
      AND DATEADD(HOUR, n.Gio, c.GioVao) >= CAST(@TuNgay AS DATETIME2(3))
      AND DATEADD(HOUR, n.Gio, c.GioVao) < CAST(@DenNgay AS DATETIME2(3))
    GROUP BY CAST(DATEADD(HOUR, n.Gio, c.GioVao) AS DATE),
             CAST(DATEPART(HOUR, DATEADD(HOUR, n.Gio, c.GioVao)) AS TINYINT)
)
SELECT Gio, SUM(SoHoiVien) AS SoHoiVienCoMat,
       CAST(SUM(SoHoiVien) * 100.0 / @SoNgay / @SucChua AS DECIMAL(9,2)) AS TyLeLapDay
FROM CoMatTheoNgayGio
GROUP BY Gio
ORDER BY Gio
OPTION (RECOMPILE);

PRINT N'KT-03 | BASELINE - LAN DO 3/3';
;WITH CheckInTheoGio AS
(
    SELECT ci.MaHV,
           DATEADD(HOUR, DATEDIFF(HOUR, CONVERT(DATETIME2(3), '19000101'),
               ci.ThoiGianVao), CONVERT(DATETIME2(3), '19000101')) AS GioVao,
           ISNULL(ci.ThoiGianRa,
               CASE WHEN CAST(ci.ThoiGianVao AS DATE) = CAST(SYSDATETIME() AS DATE)
                    THEN CAST(SYSDATETIME() AS DATETIME2(3))
                    ELSE ci.ThoiGianVao END) AS GioRa
    FROM dbo.CheckIn AS ci WITH (INDEX(1), FORCESCAN)
    WHERE ci.MaCN = @MaCN
      AND ci.ThoiGianVao >= DATEADD(DAY, -1, CAST(@TuNgay AS DATETIME2(3)))
      AND ci.ThoiGianVao < CAST(@DenNgay AS DATETIME2(3))
),
CoMatTheoNgayGio AS
(
    SELECT CAST(DATEADD(HOUR, n.Gio, c.GioVao) AS DATE) AS Ngay,
           CAST(DATEPART(HOUR, DATEADD(HOUR, n.Gio, c.GioVao)) AS TINYINT) AS Gio,
           COUNT(DISTINCT c.MaHV) AS SoHoiVien
    FROM CheckInTheoGio AS c
    CROSS JOIN (VALUES
        (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),
        (12),(13),(14),(15),(16),(17),(18),(19),(20),(21),(22),(23)
    ) AS n(Gio)
    WHERE (n.Gio = 0 OR DATEADD(HOUR, n.Gio, c.GioVao) < c.GioRa)
      AND DATEADD(HOUR, n.Gio, c.GioVao) >= CAST(@TuNgay AS DATETIME2(3))
      AND DATEADD(HOUR, n.Gio, c.GioVao) < CAST(@DenNgay AS DATETIME2(3))
    GROUP BY CAST(DATEADD(HOUR, n.Gio, c.GioVao) AS DATE),
             CAST(DATEPART(HOUR, DATEADD(HOUR, n.Gio, c.GioVao)) AS TINYINT)
)
SELECT Gio, SUM(SoHoiVien) AS SoHoiVienCoMat,
       CAST(SUM(SoHoiVien) * 100.0 / @SoNgay / @SucChua AS DECIMAL(9,2)) AS TyLeLapDay
FROM CoMatTheoNgayGio
GROUP BY Gio
ORDER BY Gio
OPTION (RECOMPILE);

-- Ba lần đo cấu hình tối ưu.
PRINT N'KT-03 | TOI UU - LAN DO 1/3';
SELECT Gio, SUM(SoHoiVien) AS SoHoiVienCoMat,
       CAST(SUM(SoHoiVien) * 100.0 / @SoNgay / @SucChua AS DECIMAL(9,2)) AS TyLeLapDay
FROM dbo.TongHopLapDayGio
WHERE MaCN = @MaCN
  AND Ngay >= @TuNgay AND Ngay < @DenNgay
GROUP BY Gio
ORDER BY Gio
OPTION (RECOMPILE);

PRINT N'KT-03 | TOI UU - LAN DO 2/3';
SELECT Gio, SUM(SoHoiVien) AS SoHoiVienCoMat,
       CAST(SUM(SoHoiVien) * 100.0 / @SoNgay / @SucChua AS DECIMAL(9,2)) AS TyLeLapDay
FROM dbo.TongHopLapDayGio
WHERE MaCN = @MaCN
  AND Ngay >= @TuNgay AND Ngay < @DenNgay
GROUP BY Gio
ORDER BY Gio
OPTION (RECOMPILE);

PRINT N'KT-03 | TOI UU - LAN DO 3/3';
SELECT Gio, SUM(SoHoiVien) AS SoHoiVienCoMat,
       CAST(SUM(SoHoiVien) * 100.0 / @SoNgay / @SucChua AS DECIMAL(9,2)) AS TyLeLapDay
FROM dbo.TongHopLapDayGio
WHERE MaCN = @MaCN
  AND Ngay >= @TuNgay AND Ngay < @DenNgay
GROUP BY Gio
ORDER BY Gio
OPTION (RECOMPILE);

-- Lưu kết quả baseline và tối ưu để đối soát 24 khung giờ.
;WITH CheckInTheoGio AS
(
    SELECT ci.MaHV,
           DATEADD(HOUR, DATEDIFF(HOUR, CONVERT(DATETIME2(3), '19000101'),
               ci.ThoiGianVao), CONVERT(DATETIME2(3), '19000101')) AS GioVao,
           ISNULL(ci.ThoiGianRa,
               CASE WHEN CAST(ci.ThoiGianVao AS DATE) = CAST(SYSDATETIME() AS DATE)
                    THEN CAST(SYSDATETIME() AS DATETIME2(3))
                    ELSE ci.ThoiGianVao END) AS GioRa
    FROM dbo.CheckIn AS ci WITH (INDEX(1), FORCESCAN)
    WHERE ci.MaCN = @MaCN
      AND ci.ThoiGianVao >= DATEADD(DAY, -1, CAST(@TuNgay AS DATETIME2(3)))
      AND ci.ThoiGianVao < CAST(@DenNgay AS DATETIME2(3))
),
CoMatTheoNgayGio AS
(
    SELECT CAST(DATEADD(HOUR, n.Gio, c.GioVao) AS DATE) AS Ngay,
           CAST(DATEPART(HOUR, DATEADD(HOUR, n.Gio, c.GioVao)) AS TINYINT) AS Gio,
           COUNT(DISTINCT c.MaHV) AS SoHoiVien
    FROM CheckInTheoGio AS c
    CROSS JOIN (VALUES
        (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),
        (12),(13),(14),(15),(16),(17),(18),(19),(20),(21),(22),(23)
    ) AS n(Gio)
    WHERE (n.Gio = 0 OR DATEADD(HOUR, n.Gio, c.GioVao) < c.GioRa)
      AND DATEADD(HOUR, n.Gio, c.GioVao) >= CAST(@TuNgay AS DATETIME2(3))
      AND DATEADD(HOUR, n.Gio, c.GioVao) < CAST(@DenNgay AS DATETIME2(3))
    GROUP BY CAST(DATEADD(HOUR, n.Gio, c.GioVao) AS DATE),
             CAST(DATEPART(HOUR, DATEADD(HOUR, n.Gio, c.GioVao)) AS TINYINT)
)
INSERT INTO #KT03_Baseline (Gio, SoHoiVienCoMat, TyLeLapDay)
SELECT Gio, SUM(SoHoiVien),
       CAST(SUM(SoHoiVien) * 100.0 / @SoNgay / @SucChua AS DECIMAL(9,2))
FROM CoMatTheoNgayGio
GROUP BY Gio;

INSERT INTO #KT03_Optimized (Gio, SoHoiVienCoMat, TyLeLapDay)
SELECT Gio, SUM(SoHoiVien),
       CAST(SUM(SoHoiVien) * 100.0 / @SoNgay / @SucChua AS DECIMAL(9,2))
FROM dbo.TongHopLapDayGio
WHERE MaCN = @MaCN
  AND Ngay >= @TuNgay AND Ngay < @DenNgay
GROUP BY Gio;

SELECT COALESCE(b.Gio, o.Gio) AS Gio,
       b.SoHoiVienCoMat AS SoHoiVien_Baseline,
       o.SoHoiVienCoMat AS SoHoiVien_ToiUu,
       b.TyLeLapDay AS TyLe_Baseline,
       o.TyLeLapDay AS TyLe_ToiUu
INTO #KT03_Diff
FROM #KT03_Baseline AS b
FULL OUTER JOIN #KT03_Optimized AS o ON o.Gio = b.Gio
WHERE b.Gio IS NULL OR o.Gio IS NULL
   OR b.SoHoiVienCoMat <> o.SoHoiVienCoMat
   OR b.TyLeLapDay <> o.TyLeLapDay;

PRINT N'KT-03 | DOI SOAT: SoDongLech phai bang 0';
SELECT COUNT(*) AS SoDongLech FROM #KT03_Diff;
SELECT * FROM #KT03_Diff ORDER BY Gio;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;

PRINT N'==============================================================';
PRINT N'KET THUC KT-02 / KT-03';
PRINT N'Neu SoDongLech = 0 cho ca hai test, ket qua hai cau hinh khop nhau.';
PRINT N'Doi chieu STATISTICS IO/TIME va Actual Execution Plan trong SSMS.';
PRINT N'==============================================================';

