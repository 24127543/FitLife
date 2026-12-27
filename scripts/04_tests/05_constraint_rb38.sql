/* =====================================================================
   05_constraint_rb38.sql - FitLife Hub / GD2
   [OWNER: THIEN] Regression cho RB-38 / CK_GoiDichVu_SoBuoiPT.

   Kiem tra rang buoc CHECK tren dbo.GoiDichVu:
     - PT 1-1: bat buoc SoBuoiPT IS NOT NULL AND SoBuoiPT > 0.
     - Gym/Yoga/Spa: bat buoc SoBuoiPT IS NULL.
   Khong doi business rule; chi xac nhan dieu kien von co trong de.

   CHAY: sau deploy_baseline.sql / deploy_optimized.sql, tren DB vua reset.
   Lenh loi deu RAISERROR severity 16 de sqlcmd -b tra code != 0.
   Script chi INSERT du lieu test (khong xoa/sua GoiDichVu); chay lai tren DB
   sach sau moi lan deploy.
   ===================================================================== */
USE FitLifeHub;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.GoiDichVu', N'U') IS NULL
    RAISERROR(N'FAIL: chua chay 01_schema/01_tables.sql.', 16, 1);

/* 0) Dam bao CHECK CK_GoiDichVu_SoBuoiPT ton tai va co dieu kien PT/khac PT. */
IF NOT EXISTS (
    SELECT 1 FROM sys.check_constraints
    WHERE name = N'CK_GoiDichVu_SoBuoiPT'
      AND parent_object_id = OBJECT_ID(N'dbo.GoiDichVu')
      AND definition LIKE N'%PT 1-1%'
)
    RAISERROR(N'FAIL: CK_GoiDichVu_SoBuoiPT chua ton tai hoac sai dieu kien.', 16, 1);

/* 1) Seed phai dung nguyen tac (khong phu thuoc vao cac dong test them vao). */
IF EXISTS (SELECT 1 FROM dbo.GoiDichVu
           WHERE LoaiGoi = N'PT 1-1' AND (SoBuoiPT IS NULL OR SoBuoiPT <= 0))
    RAISERROR(N'FAIL: seed co goi PT thieu SoBuoiPT hoac SoBuoiPT <= 0.', 16, 1);
IF EXISTS (SELECT 1 FROM dbo.GoiDichVu
           WHERE LoaiGoi <> N'PT 1-1' AND SoBuoiPT IS NOT NULL)
    RAISERROR(N'FAIL: seed co goi khong PT mang SoBuoiPT.', 16, 1);
GO

BEGIN TRANSACTION;

DECLARE @Ok BIT, @Err INT, @ErrNo INT;

-- 2) PT SoBuoiPT = NULL phai bi tu choi 547 (loi UNKNOWN da duoc sua).
SET @Ok = 0; SET @Err = NULL;
BEGIN TRY
    INSERT dbo.GoiDichVu (TenGoi, LoaiGoi, ThoiHan, SoBuoiPT, GiaBan)
    VALUES (N'TEST RB-38 PT NULL', N'PT 1-1', 3, NULL, 1000);
    SET @Ok = 1;
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
SET @ErrNo = ISNULL(@Err, 0);
IF @Ok = 1 OR @ErrNo <> 547
    RAISERROR(N'FAIL: PT SoBuoiPT NULL phai loi 547, thuc te %d.', 16, 1, @ErrNo);

-- 3) PT SoBuoiPT = 0 phai bi tu choi.
SET @Ok = 0; SET @Err = NULL;
BEGIN TRY
    INSERT dbo.GoiDichVu (TenGoi, LoaiGoi, ThoiHan, SoBuoiPT, GiaBan)
    VALUES (N'TEST RB-38 PT 0', N'PT 1-1', 3, 0, 1000);
    SET @Ok = 1;
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
SET @ErrNo = ISNULL(@Err, 0);
IF @Ok = 1 OR @ErrNo <> 547
    RAISERROR(N'FAIL: PT SoBuoiPT = 0 phai loi 547, thuc te %d.', 16, 1, @ErrNo);

-- 4) PT SoBuoiPT < 0 phai bi tu choi.
SET @Ok = 0; SET @Err = NULL;
BEGIN TRY
    INSERT dbo.GoiDichVu (TenGoi, LoaiGoi, ThoiHan, SoBuoiPT, GiaBan)
    VALUES (N'TEST RB-38 PT AM', N'PT 1-1', 3, -1, 1000);
    SET @Ok = 1;
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
SET @ErrNo = ISNULL(@Err, 0);
IF @Ok = 1 OR @ErrNo <> 547
    RAISERROR(N'FAIL: PT SoBuoiPT < 0 phai loi 547, thuc te %d.', 16, 1, @ErrNo);

-- 5) PT SoBuoiPT > 0 duoc chap nhan va luu dung gia tri.
SET @Ok = 0; SET @Err = NULL;
BEGIN TRY
    INSERT dbo.GoiDichVu (TenGoi, LoaiGoi, ThoiHan, SoBuoiPT, GiaBan)
    VALUES (N'TEST RB-38 PT HOP LE', N'PT 1-1', 3, 12, 1000);
    SET @Ok = 1;
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
SET @ErrNo = ISNULL(@Err, 0);
IF @Ok <> 1
    RAISERROR(N'FAIL: PT SoBuoiPT = 12 phai duoc chap nhan (err=%d).', 16, 1, @ErrNo);
IF (SELECT SoBuoiPT FROM dbo.GoiDichVu WHERE TenGoi = N'TEST RB-38 PT HOP LE') <> 12
    RAISERROR(N'FAIL: PT hop le khong luu SoBuoiPT = 12.', 16, 1);

-- 6) Gym/Yoga/Spa SoBuoiPT NULL duoc chap nhan; khac NULL bi tu choi.
DECLARE @Loai TABLE (Loai NVARCHAR(10));
INSERT @Loai (Loai) VALUES (N'Gym'), (N'Yoga'), (N'Spa');
DECLARE @Ten NVARCHAR(40), @TenSai NVARCHAR(40), @LoaiDang NVARCHAR(10);

WHILE EXISTS (SELECT 1 FROM @Loai)
BEGIN
    SELECT TOP (1) @LoaiDang = Loai FROM @Loai;
    SET @Ten = N'TEST RB-38 ' + @LoaiDang + N' NULL';
    SET @TenSai = N'TEST RB-38 ' + @LoaiDang + N' CO SO';

    SET @Ok = 0; SET @Err = NULL;
    BEGIN TRY
        INSERT dbo.GoiDichVu (TenGoi, LoaiGoi, ThoiHan, SoBuoiPT, GiaBan)
        VALUES (@Ten, @LoaiDang, 3, NULL, 1000);
        SET @Ok = 1;
    END TRY
    BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
    SET @ErrNo = ISNULL(@Err, 0);
    IF @Ok <> 1
        RAISERROR(N'FAIL: %s NULL phai duoc chap nhan (err=%d).', 16, 1, @Ten, @ErrNo);

    SET @Ok = 0; SET @Err = NULL;
    BEGIN TRY
        INSERT dbo.GoiDichVu (TenGoi, LoaiGoi, ThoiHan, SoBuoiPT, GiaBan)
        VALUES (@TenSai, @LoaiDang, 3, 1, 1000);
        SET @Ok = 1;
    END TRY
    BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
    SET @ErrNo = ISNULL(@Err, 0);
    IF @Ok = 1 OR @ErrNo <> 547
        RAISERROR(N'FAIL: %s co SoBuoiPT phai loi 547, thuc te %d.', 16, 1, @TenSai, @ErrNo);

    DELETE @Loai WHERE Loai = @LoaiDang;
END

SELECT N'PASS: RB-38 - PT bat buoc SoBuoiPT > 0; khac PT bat buoc NULL.' AS KetQua;
ROLLBACK TRANSACTION;
GO
