-- OWNER: Tony
/*********************************************************************************
 * File:      04_seed_checkin_bulk.sql
 * Loai:      Seed bulk CheckIn (M3 / KB-05 / KT-01)
 * Tac dung:  Tao 360.000 check-in trong nam 2026; toi da mot check-in mo / hoi vien.
 * Ghi chu:   Idempotent: bo qua neu dbo.CheckIn da co it nhat 300.000 dong.
 *********************************************************************************/
USE FitLifeHub;
GO
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.HoiVien)
   OR NOT EXISTS (SELECT 1 FROM dbo.ChiNhanh)
   OR NOT EXISTS (SELECT 1 FROM dbo.ThietBi WHERE TrangThai = N'Hoạt động')
BEGIN
    RAISERROR(N'Thieu HoiVien, ChiNhanh hoac ThietBi hoat dong. Hay chay cac seed 01-03 truoc.', 16, 1);
    RETURN;
END;
GO

DECLARE @Existing BIGINT = (SELECT COUNT_BIG(*) FROM dbo.CheckIn);
IF @Existing >= 300000
BEGIN
    PRINT N'[SKIP] dbo.CheckIn da co ' + CAST(@Existing AS NVARCHAR(20)) + N' dong (>= 300.000).';
    RETURN;
END;

IF @Existing > 0
BEGIN
    RAISERROR(N'dbo.CheckIn dang co duoi 300.000 dong. Hay lam sach bang test rieng truoc khi seed lai.', 16, 1);
    RETURN;
END;

IF OBJECT_ID(N'tempdb..#HVMap') IS NOT NULL DROP TABLE #HVMap;
IF OBJECT_ID(N'tempdb..#TBMap') IS NOT NULL DROP TABLE #TBMap;

SELECT CAST(ROW_NUMBER() OVER (ORDER BY MaHV) AS INT) AS rn, MaHV
INTO #HVMap
FROM dbo.HoiVien;

SELECT CAST(ROW_NUMBER() OVER (ORDER BY MaCN, MaThietBi) AS INT) AS rn, MaCN, MaThietBi
INTO #TBMap
FROM dbo.ThietBi
WHERE TrangThai = N'Hoạt động';

DECLARE @MaxHV INT = (SELECT COUNT(*) FROM #HVMap);
DECLARE @MaxTB INT = (SELECT COUNT(*) FROM #TBMap);
DECLARE @BatchSize INT = 60000;
DECLARE @TotalRows BIGINT = 360000;
DECLARE @OpenRows INT = CASE WHEN @MaxHV < 72000 THEN @MaxHV ELSE 72000 END;
DECLARE @TotalBatches INT = 6;
DECLARE @b INT = 1;

IF @MaxHV = 0 OR @MaxTB = 0
BEGIN
    RAISERROR(N'Khong co HoiVien hoac ThietBi hoat dong de seed CheckIn.', 16, 1);
    RETURN;
END;

WHILE @b <= @TotalBatches
BEGIN
    DECLARE @Offset BIGINT = CAST(@b - 1 AS BIGINT) * @BatchSize;

    ;WITH Tally AS
    (
        SELECT TOP (@BatchSize)
            ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) + @Offset AS n
        FROM sys.all_objects AS a
        CROSS JOIN sys.all_objects AS b
    ),
    Gen AS
    (
        SELECT
            n,
            CASE WHEN n <= @MaxHV THEN CAST(n AS INT)
                 ELSE CAST(((n * 7919) % @MaxHV) + 1 AS INT)
            END AS hvRn,
            CAST(((n * 131) % @MaxTB) + 1 AS INT) AS tbRn,
            DATEADD(MINUTE, (n * 37) % 1440,
                DATEADD(DAY, (n * 13) % 365,
                    CAST('2026-01-01T05:00:00' AS DATETIME2(3)))) AS ThoiGianVao,
            30 + (n % 120) AS PhutTap
        FROM Tally
    )
    INSERT INTO dbo.CheckIn (MaHV, MaThietBi, MaCN, ThoiGianVao, ThoiGianRa)
    SELECT
        hv.MaHV,
        tb.MaThietBi,
        tb.MaCN,
        g.ThoiGianVao,
        CASE WHEN g.n <= @OpenRows THEN NULL
             ELSE DATEADD(MINUTE, g.PhutTap, g.ThoiGianVao)
        END
    FROM Gen AS g
    JOIN #HVMap AS hv ON hv.rn = g.hvRn
    JOIN #TBMap AS tb ON tb.rn = g.tbRn;

    PRINT N'[SEED CheckIn] Batch ' + CAST(@b AS NVARCHAR(5)) + N'/' +
          CAST(@TotalBatches AS NVARCHAR(5)) + N': ' +
          CAST(@@ROWCOUNT AS NVARCHAR(10)) + N' dong.';
    SET @b += 1;
END;

DROP TABLE #HVMap;
DROP TABLE #TBMap;

DECLARE @FinalCnt BIGINT = (SELECT COUNT_BIG(*) FROM dbo.CheckIn);
DECLARE @OpenCnt BIGINT = (SELECT COUNT_BIG(*) FROM dbo.CheckIn WHERE ThoiGianRa IS NULL);
PRINT N'[DONE] CheckIn=' + CAST(@FinalCnt AS NVARCHAR(20)) +
      N'; dang mo=' + CAST(@OpenCnt AS NVARCHAR(20)) + N'.';

IF @FinalCnt <> @TotalRows OR @OpenCnt > @MaxHV
    RAISERROR(N'Kiem tra seed CheckIn that bai: sai so dong hoac qua mot luot mo / hoi vien.', 16, 1);
GO

PRINT N'== [04] PHAN BO CHECK-IN THEO THANG ==';
SELECT YEAR(ThoiGianVao) AS Nam, MONTH(ThoiGianVao) AS Thang, COUNT_BIG(*) AS SoDong
FROM dbo.CheckIn
GROUP BY YEAR(ThoiGianVao), MONTH(ThoiGianVao)
ORDER BY Nam, Thang;
GO
