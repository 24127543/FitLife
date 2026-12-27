-- OWNER: Tony
/*********************************************************************************
 * File:      04_seed_checkin_bulk.sql
 * Loại:      Seed Bulk Data (Module 3 — ThietBi & CheckIn, theo Báo cáo GĐ2)
 * Schema:    dbo
 * Tác dụng:  1) Seed 24 thiết bị (2 cổng/chi nhánh) vào dbo.ThietBi.
 *            2) Sinh 360.000 dòng dbo.CheckIn rải đều qua 12 tháng năm 2026
 *               (6 batch x 60.000 dòng) để kiểm chứng Partition Elimination (KT-01).
 * Ghi chú:   Idempotent: bỏ qua nếu CheckIn đã >= 300.000 dòng.
 *********************************************************************************/
USE FitLifeHub;
GO
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.HoiVien) OR NOT EXISTS (SELECT 1 FROM dbo.ChiNhanh)
BEGIN
    RAISERROR(N'Thieu du lieu HoiVien hoac ChiNhanh. Hay chay 02_seed_master.sql va 05_seed_facility_v5.sql truoc.', 16, 1);
    RETURN;
END;

/* 1) Seed 2 ThietBi cho moi ChiNhanh dang hoat dong (24 thiet bi cho 12 CN) */
;WITH Gates AS (
    SELECT 1 AS g UNION ALL SELECT 2
)
INSERT INTO dbo.ThietBi (MaThietBi, TenThietBi, MaCN, TrangThai)
SELECT
    'TB-' + RIGHT('00' + CAST(cn.MaCN AS VARCHAR(10)), 2) + '-0' + CAST(gt.g AS VARCHAR(1)) AS MaThietBi,
    N'Cổng QR-0' + CAST(gt.g AS NVARCHAR(1)) + N' (' + cn.TenCN + N')' AS TenThietBi,
    cn.MaCN,
    N'Hoạt động'
FROM dbo.ChiNhanh AS cn
CROSS JOIN Gates AS gt
WHERE cn.MaCN > 0
  AND cn.TrangThai = N'Đang hoạt động'
  AND NOT EXISTS (
      SELECT 1 FROM dbo.ThietBi AS tb
      WHERE tb.MaThietBi = 'TB-' + RIGHT('00' + CAST(cn.MaCN AS VARCHAR(10)), 2) + '-0' + CAST(gt.g AS VARCHAR(1))
  );

DECLARE @SoTB INT = (SELECT COUNT(*) FROM dbo.ThietBi);
PRINT N'[SEED ThietBi] Tong so thiet bi hien tai: ' + CAST(@SoTB AS NVARCHAR(10));

/* 2) Seed 360.000 dong CheckIn */
DECLARE @Existing BIGINT = (SELECT COUNT_BIG(*) FROM dbo.CheckIn);
IF @Existing >= 300000
BEGIN
    PRINT N'[SKIP] dbo.CheckIn da co ' + CAST(@Existing AS NVARCHAR(20)) + N' dong (>= 300.000).';
    RETURN;
END;

IF OBJECT_ID(N'tempdb..#HVMap') IS NOT NULL DROP TABLE #HVMap;
IF OBJECT_ID(N'tempdb..#TBMap') IS NOT NULL DROP TABLE #TBMap;

SELECT ROW_NUMBER() OVER (ORDER BY MaHV) AS rn, MaHV
INTO #HVMap
FROM dbo.HoiVien;

SELECT ROW_NUMBER() OVER (ORDER BY MaCN, MaThietBi) AS rn, MaCN, MaThietBi
INTO #TBMap
FROM dbo.ThietBi
WHERE TrangThai = N'Hoạt động';

DECLARE @MaxHV INT = (SELECT COUNT(*) FROM #HVMap);
DECLARE @MaxTB INT = (SELECT COUNT(*) FROM #TBMap);

IF @MaxTB = 0
BEGIN
    RAISERROR(N'Khong co ThietBi nao Hoat dong.', 16, 1);
    RETURN;
END;

DECLARE @BatchSize INT = 60000;
DECLARE @TotalBatches INT = 6;   -- 6 * 60.000 = 360.000 dong
DECLARE @b INT = 1;

WHILE @b <= @TotalBatches
BEGIN
    DECLARE @Offset BIGINT = CAST(@b - 1 AS BIGINT) * @BatchSize;

    ;WITH Tally AS (
        SELECT TOP (@BatchSize)
            ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) + @Offset AS n
        FROM sys.all_objects AS a
        CROSS JOIN sys.all_objects AS b
    ),
    Gen AS (
        SELECT
            n,
            ((n * 7919) % @MaxHV) + 1 AS hvRn,
            ((n * 31)   % @MaxTB) + 1 AS tbRn,
            DATEADD(
                MINUTE,
                ((n * 13) % 60),
                DATEADD(
                    HOUR,
                    CASE WHEN n % 10 < 5 THEN 17 + (n % 4)
                         ELSE 6 + (n % 15)
                    END,
                    CAST(DATEADD(DAY, (n % 365), '2026-01-01') AS DATETIME2(3))
                )
            ) AS ThoiGianVao,
            45 + (n % 75) AS PhutTap
        FROM Tally
    )
    INSERT INTO dbo.CheckIn (MaHV, MaCN, MaThietBi, ThoiGianVao, ThoiGianRa)
    SELECT
        hv.MaHV,
        tb.MaCN,
        tb.MaThietBi,
        g.ThoiGianVao,
        DATEADD(MINUTE, g.PhutTap, g.ThoiGianVao)
    FROM Gen AS g
    JOIN #HVMap AS hv ON hv.rn = g.hvRn
    JOIN #TBMap AS tb ON tb.rn = g.tbRn;

    PRINT N'  [SEED CheckIn] Batch ' + CAST(@b AS NVARCHAR(5)) + N'/' + CAST(@TotalBatches AS NVARCHAR(5))
        + N' xong (' + CAST(@@ROWCOUNT AS NVARCHAR(10)) + N' dong).';

    SET @b += 1;
END;

DROP TABLE #HVMap;
DROP TABLE #TBMap;

DECLARE @FinalCnt BIGINT = (SELECT COUNT_BIG(*) FROM dbo.CheckIn);
PRINT N'[DONE] Tong so dong dbo.CheckIn hien tai: ' + CAST(@FinalCnt AS NVARCHAR(20));
GO
