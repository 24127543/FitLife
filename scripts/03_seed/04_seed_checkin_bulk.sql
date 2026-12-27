/* =====================================================================
   04_seed_checkin_bulk.sql - FitLife Hub / GD2
   [OWNER: Tony] Bulk CheckIn 300.000 - 500.000 dong, rai deu 12 thang
   nam 2026 de thuc hien partition elimination va kiem tra index
   IX_CheckIn_MaHV / IX_Filtered_CheckIn_MaHV_DangMo + trigger trg_CheckIn_MotLuotMo.

   Yeu cau:
   - 300.000 - 500.000 dong CheckIn.
   - FK: MaHV -> HoiVien, (MaThietBi, MaCN) -> ThietBi (composite FK).
   - Idempotent: chi insert khi bang CheckIn dang rong (tranh nhan doi).
   - Chay bang sqlcmd (-f 65001 UTF-8).

   Thu tu chay: sau 03_seed_transactions.sql (can co ThietBi va HoiVien).
   ===================================================================== */

USE FitLifeHub;
GO
SET NOCOUNT ON;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

DECLARE @SoCheckIn INT = 400000;  /* 300.000 - 500.000 */
DECLARE @MaxMaHV INT = (SELECT MAX(MaHV) FROM dbo.HoiVien);
DECLARE @CntHV   INT = (SELECT COUNT(*) FROM dbo.HoiVien);

IF @CntHV IS NULL OR @CntHV = 0
BEGIN
    RAISERROR(N'Thieu HoiVien. Chay 02_seed_master.sql truoc.', 16, 1);
    RETURN;
END

IF NOT EXISTS (SELECT 1 FROM dbo.ThietBi)
BEGIN
    RAISERROR(N'Thieu ThietBi. Chay 03_seed_transactions.sql truoc.', 16, 1);
    RETURN;
END

IF EXISTS (SELECT 1 FROM dbo.CheckIn)
BEGIN
    PRINT N'  [SKIP] CheckIn da co du lieu -> bo qua (idempotent). Xoa bang CheckIn neu muon sinh lai.';
END
ELSE
BEGIN
    /* Map ThietBi hop le (dam bao FK composite (MaThietBi,MaCN)) */
    IF OBJECT_ID('tempdb..#TBMap') IS NOT NULL DROP TABLE #TBMap;
    CREATE TABLE #TBMap (rn INT PRIMARY KEY, MaThietBi VARCHAR(10) NOT NULL, MaCN INT NOT NULL);
    INSERT INTO #TBMap (rn, MaThietBi, MaCN)
    SELECT ROW_NUMBER() OVER (ORDER BY MaCN, MaThietBi), MaThietBi, MaCN
    FROM dbo.ThietBi;
    DECLARE @CntTB INT = (SELECT COUNT(*) FROM #TBMap);

    ;WITH nums AS (
        SELECT TOP (@SoCheckIn) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
        FROM sys.all_objects a CROSS JOIN sys.all_objects b CROSS JOIN sys.all_objects c
    ),
    src AS (
        SELECT
            n,
            ((n * 7919 - 1) % @CntHV) + 1 AS HVRow,          -- 1..CntHV
            ((n * 131)  - 1) % @CntTB + 1 AS TBRn,            -- 1..CntTB
            -- Rai deu 12 thang 2026 (partition theo ThoiGianVao)
            DATEADD(MINUTE, (n * 37) % 1440,
                DATEADD(DAY, (n * 13) % 365, CAST('2026-01-01T05:00:00' AS DATETIME2(3)))
            ) AS ThoiGianVao
        FROM nums
    ),
    ranked AS (
        SELECT s.*,
               ROW_NUMBER() OVER (PARTITION BY s.HVRow ORDER BY s.ThoiGianVao DESC, s.n DESC) AS rnMoiNhat
        FROM src s
    ),
    hv AS (
        SELECT MaHV, ROW_NUMBER() OVER (ORDER BY MaHV) AS rn
        FROM dbo.HoiVien
    )
    INSERT INTO dbo.CheckIn (MaHV, MaThietBi, MaCN, ThoiGianVao, ThoiGianRa)
    SELECT
        hv.MaHV,
        tb.MaThietBi,
        tb.MaCN,
        s.ThoiGianVao,
        -- Chi 20% hoi vien co dung 1 luot dang mo (luot moi nhat); con lai da check-out.
        CASE WHEN s.rnMoiNhat = 1 AND (s.HVRow % 5) = 0
             THEN NULL
             ELSE DATEADD(MINUTE, 30 + (s.n % 120), s.ThoiGianVao)
        END
    FROM ranked s
    JOIN hv ON hv.rn = s.HVRow
    JOIN #TBMap tb ON tb.rn = s.TBRn;

    PRINT N'  [SEED] CheckIn them: ' + CAST(@@ROWCOUNT AS NVARCHAR(20));
    DROP TABLE #TBMap;
END
GO

/* ---------------------------------------------------------------------
   BAO CAO + KIEM TRA FK MO COI
   --------------------------------------------------------------------- */
PRINT N'== [04] SO DONG THUC TE ==';
SELECT N'CheckIn' AS Bang, COUNT(*) AS SoDong FROM dbo.CheckIn;
GO

PRINT N'== [04] PHAN BO THEO THANG (2026) ==';
SELECT YEAR(ThoiGianVao) AS Nam, MONTH(ThoiGianVao) AS Thang, COUNT(*) AS SoDong
FROM dbo.CheckIn
GROUP BY YEAR(ThoiGianVao), MONTH(ThoiGianVao)
ORDER BY Nam, Thang;
GO

PRINT N'== [04] KIEM TRA FK MO COI (tat ca phai = 0) ==';
SELECT N'FK_CheckIn_MaHV -> HoiVien' AS KiemTra, COUNT(*) AS MoCoi
FROM dbo.CheckIn c LEFT JOIN dbo.HoiVien hv ON hv.MaHV = c.MaHV
WHERE hv.MaHV IS NULL
UNION ALL
SELECT N'FK_CheckIn_ThietBi(MaThietBi,MaCN) -> ThietBi', COUNT(*)
FROM dbo.CheckIn c
LEFT JOIN dbo.ThietBi t ON t.MaThietBi = c.MaThietBi AND t.MaCN = c.MaCN
WHERE t.MaThietBi IS NULL;
GO
