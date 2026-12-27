/*
===============================================================================
File:      KT03_V3.sql
Project:   FitLifeHub
Purpose:   Performance verification for KT-03 only (V3) / KB-10
Database:  Database dang duoc chon trong SSMS (SQL Server)

Cach chay:
1. Trong SSMS, chon database FitLife ma ban muon benchmark, sau do mo file nay.
2. Bat Include Actual Execution Plan (Ctrl+M).
3. Execute toan bo file mot lan.
4. Moi cau query benchmark (Baseline va Toi uu) chi chay mot lan.
5. Lay Actual Execution Plan va STATISTICS IO/TIME tu Messages.

Luu y:
- MaCN = 1; tu 01/06/2026 den truoc 01/07/2026.
- Khong warm-up, khong lap 3 lan theo yeu cau tach rieng va do mot lan.
- Baseline doc CheckIn, trai luot tap ra cac khung gio va COUNT(DISTINCT MaHV).
- Luot chua check-out chi duoc tinh tai khung gio vao (voi du lieu lich su).
- Buoc lam moi TongHopLapDayGio la chuan bi du lieu, khong phai query benchmark.
===============================================================================
*/

-- Khong dung USE: script chay tren database dang duoc chon trong SSMS.
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @KT03_MaCN INT = 1;
DECLARE @KT03_TuNgay DATE = '20260601';
DECLARE @KT03_DenNgay DATE = '20260701'; -- exclusive
DECLARE @KT03_SoNgay INT = DATEDIFF(DAY, @KT03_TuNgay, @KT03_DenNgay);
DECLARE @KT03_DenNgayChot DATE = DATEADD(DAY, -1, @KT03_DenNgay);
DECLARE @KT03_SucChua INT;


IF NOT EXISTS (SELECT 1 FROM dbo.ChiNhanh WHERE MaCN = @KT03_MaCN)
    THROW 51001, N'Khong ton tai MaCN = 1.', 1;

IF OBJECT_ID(N'dbo.TongHopLapDayGio', N'U') IS NULL
   OR OBJECT_ID(N'dbo.usp_Job_TongHopLapDay', N'P') IS NULL
    THROW 51002, N'Thieu bang TongHopLapDayGio hoac usp_Job_TongHopLapDay.', 1;

SELECT @KT03_SucChua = SucChua
FROM dbo.ChiNhanh
WHERE MaCN = @KT03_MaCN;

IF ISNULL(@KT03_SucChua, 0) <= 0
    THROW 51003, N'SucChua cua chi nhanh phai lon hon 0.', 1;

PRINT N'CHUAN BI: Lam moi TongHopLapDayGio cho thang 06/2026';
EXEC dbo.usp_Job_TongHopLapDay
    @TuNgay = @KT03_TuNgay,
    @DenNgay = @KT03_DenNgayChot;

DROP TABLE IF EXISTS #KT03_Baseline;
DROP TABLE IF EXISTS #KT03_Optimized;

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

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

-------------------------------------------------------------------------------
-- KT-03 / BASELINE: tinh truc tiep tu CheckIn; clustered index scan.
-- Query benchmark chay dung mot lan, ket qua luu vao #KT03_Baseline.
-------------------------------------------------------------------------------
PRINT N'KT-03 | BASELINE | CHAY 1 LAN';

;WITH CheckInTheoGio AS
(
    SELECT
        ci.MaHV,
        DATEADD(HOUR,
            DATEDIFF(HOUR, CONVERT(DATETIME2(3), '19000101'), ci.ThoiGianVao),
            CONVERT(DATETIME2(3), '19000101')) AS GioVao,
        ISNULL(ci.ThoiGianRa,
            CASE
                WHEN CAST(ci.ThoiGianVao AS DATE) = CAST(SYSDATETIME() AS DATE)
                    THEN CAST(SYSDATETIME() AS DATETIME2(3))
                ELSE ci.ThoiGianVao
            END) AS GioRa
    FROM dbo.CheckIn AS ci WITH (INDEX(1), FORCESCAN)
    WHERE ci.MaCN = @KT03_MaCN
      -- Lay tu ngay truoc de khong bo sot luot qua dem vao ngay 01/06.
      AND ci.ThoiGianVao >= DATEADD(DAY, -1, CAST(@KT03_TuNgay AS DATETIME2(3)))
      AND ci.ThoiGianVao < CAST(@KT03_DenNgay AS DATETIME2(3))
),
CoMatTheoNgayGio AS
(
    SELECT
        CAST(DATEADD(HOUR, n.Gio, c.GioVao) AS DATE) AS Ngay,
        CAST(DATEPART(HOUR, DATEADD(HOUR, n.Gio, c.GioVao)) AS TINYINT) AS Gio,
        COUNT(DISTINCT c.MaHV) AS SoHoiVien
    FROM CheckInTheoGio AS c
    CROSS JOIN (VALUES
        (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),
        (12),(13),(14),(15),(16),(17),(18),(19),(20),(21),(22),(23)
    ) AS n(Gio)
    WHERE (n.Gio = 0 OR DATEADD(HOUR, n.Gio, c.GioVao) < c.GioRa)
      AND DATEADD(HOUR, n.Gio, c.GioVao) >= CAST(@KT03_TuNgay AS DATETIME2(3))
      AND DATEADD(HOUR, n.Gio, c.GioVao) < CAST(@KT03_DenNgay AS DATETIME2(3))
    GROUP BY
        CAST(DATEADD(HOUR, n.Gio, c.GioVao) AS DATE),
        CAST(DATEPART(HOUR, DATEADD(HOUR, n.Gio, c.GioVao)) AS TINYINT)
)
INSERT INTO #KT03_Baseline (Gio, SoHoiVienCoMat, TyLeLapDay)
SELECT
    Gio,
    SUM(SoHoiVien),
    CAST(SUM(SoHoiVien) * 100.0 / @KT03_SoNgay / @KT03_SucChua AS DECIMAL(9,2))
FROM CoMatTheoNgayGio
GROUP BY Gio
OPTION (RECOMPILE);

-------------------------------------------------------------------------------
-- KT-03 / TOI UU: doc TongHopLapDayGio theo (MaCN, Ngay, Gio).
-- Query benchmark chay dung mot lan, ket qua luu vao #KT03_Optimized.
-------------------------------------------------------------------------------
PRINT N'KT-03 | TOI UU | CHAY 1 LAN';

INSERT INTO #KT03_Optimized (Gio, SoHoiVienCoMat, TyLeLapDay)
SELECT
    Gio,
    SUM(SoHoiVien),
    CAST(SUM(SoHoiVien) * 100.0 / @KT03_SoNgay / @KT03_SucChua AS DECIMAL(9,2))
FROM dbo.TongHopLapDayGio
WHERE MaCN = @KT03_MaCN
  AND Ngay >= @KT03_TuNgay
  AND Ngay < @KT03_DenNgay
GROUP BY Gio
OPTION (RECOMPILE);

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;

-------------------------------------------------------------------------------
-- DOI SOAT: dung ket qua da luu, khong chay lai hai query benchmark.
-------------------------------------------------------------------------------
PRINT N'KT-03 | KET QUA BASELINE';
SELECT Gio, SoHoiVienCoMat, TyLeLapDay
FROM #KT03_Baseline
ORDER BY Gio;

PRINT N'KT-03 | KET QUA TOI UU';
SELECT Gio, SoHoiVienCoMat, TyLeLapDay
FROM #KT03_Optimized
ORDER BY Gio;

PRINT N'KT-03 | DOI SOAT: SoDongLech phai bang 0';
SELECT COUNT(*) AS SoDongLech
FROM
(
    SELECT
        COALESCE(b.Gio, o.Gio) AS Gio,
        b.SoHoiVienCoMat AS SoHoiVien_Baseline,
        o.SoHoiVienCoMat AS SoHoiVien_ToiUu,
        b.TyLeLapDay AS TyLe_Baseline,
        o.TyLeLapDay AS TyLe_ToiUu
    FROM #KT03_Baseline AS b
    FULL OUTER JOIN #KT03_Optimized AS o ON o.Gio = b.Gio
    WHERE b.Gio IS NULL OR o.Gio IS NULL
       OR b.SoHoiVienCoMat <> o.SoHoiVienCoMat
       OR b.TyLeLapDay <> o.TyLeLapDay
) AS Diff;

PRINT N'HOAN TAT KT-03. SoDongLech = 0 neu hai cau hinh khop nhau.';
PRINT N'Doi chieu STATISTICS IO/TIME va luu 2 Actual Execution Plans trong SSMS.';
