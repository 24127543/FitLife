/* =====================================================================
   scripts/tests/01_constraint_rb38.sql - FitLife Hub / GD2
   [OWNER: THIEN] [DA CHOT] Regression cho RB-38 / corrective fix.

   Kiem tra CK_GoiDichVu_SoBuoiPT sau khi sua loi UNKNOWN cua SQL Server:
     - PT 1-1: bat buoc SoBuoiPT IS NOT NULL AND SoBuoiPT > 0.
     - Gym/Yoga/Spa: bat buoc SoBuoiPT IS NULL.
   Khong doi business rule; chi lam ro dieu kien von co trong de.

   CHAY: sau 00_reset_db.sql -> 01 -> 02 -> 03, tren DB vua reset.
   Lenhtoan bo loi deu RAISERROR severity 16 de sqlcmd -b tra code != 0.
   ===================================================================== */
USE FitLifeHub;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.GoiDichVu', N'U') IS NULL
    RAISERROR(N'FAIL: chua chay 01_setup_and_tables.sql.', 16, 1);
IF OBJECT_ID(N'dbo.sp_GoiDichVu_QuanLy', N'P') IS NULL
    RAISERROR(N'FAIL: chua chay 02_procs_triggers_fns.sql.', 16, 1);

/* 0) Dam bao CHECK da co IS NOT NULL (corrective fix da ap dung). */
IF NOT EXISTS (
    SELECT 1 FROM sys.check_constraints
    WHERE name = N'CK_GoiDichVu_SoBuoiPT'
      AND parent_object_id = OBJECT_ID(N'dbo.GoiDichVu')
      AND definition LIKE N'%IS NOT NULL%'
)
    RAISERROR(N'FAIL: CK_GoiDichVu_SoBuoiPT chua co IS NOT NULL.', 16, 1);

/* 1) Seed phai dung nguyen tac (khong phu thuoc vao cac dong test them vao). */
IF EXISTS (SELECT 1 FROM dbo.GoiDichVu
           WHERE LoaiGoi = N'PT 1-1' AND (SoBuoiPT IS NULL OR SoBuoiPT <= 0))
    RAISERROR(N'FAIL: seed co goi PT thieu SoBuoiPT hoac SoBuoiPT <= 0.', 16, 1);
IF EXISTS (SELECT 1 FROM dbo.GoiDichVu
           WHERE LoaiGoi <> N'PT 1-1' AND SoBuoiPT IS NOT NULL)
    RAISERROR(N'FAIL: seed co goi khong PT mang SoBuoiPT.', 16, 1);

/* Baseline stub can thiet de goi sp_GoiDichVu_QuanLy. */
IF NOT EXISTS (SELECT 1 FROM dbo.ChiNhanh WHERE MaCN = 1)
    INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai)
    VALUES (1, N'CN test RB-38', N'Test', '0900000001', '06:00:00', '22:00:00', 100, N'Đang hoạt động');
IF NOT EXISTS (SELECT 1 FROM dbo.NhanVien WHERE MaNV = 1)
    INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu)
    VALUES (1, N'NV test RB-38', '0900000001', 10000000, N'Đang làm', N'Nhân viên bán hàng');
GO

DECLARE @Ok BIT, @Err INT, @ErrNo INT, @MaGoiMoi INT;

/* Helper khong the viet thanh proc macro: lap lai TRY/CATCH cho ro rang. */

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

-- 7) Goi PT qua SP ma bo qua @SoBuoiPT phai bi CHECK tu choi (547).
/* Khong doi signature/behavior cua sp_GoiDichVu_QuanLy. */
SET @Ok = 0; SET @Err = NULL;
BEGIN TRY
    EXEC dbo.sp_GoiDichVu_QuanLy
        @TenGoi = N'TEST RB-38 QUA SP THIEU BUOI',
        @LoaiGoi = N'PT 1-1',
        @ThoiHan = 3,
        @GiaBan = 1000;   /* co tinh khong truyen @SoBuoiPT */
    SET @Ok = 1;
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
SET @ErrNo = ISNULL(@Err, 0);
IF @Ok = 1 OR @ErrNo <> 547
    RAISERROR(N'FAIL: sp_GoiDichVu_QuanLy tao PT thieu SoBuoiPT phai loi 547, thuc te %d.', 16, 1, @ErrNo);
IF EXISTS (SELECT 1 FROM dbo.GoiDichVu WHERE TenGoi = N'TEST RB-38 QUA SP THIEU BUOI')
    RAISERROR(N'FAIL: SP van chèn duoc dong PT thieu SoBuoiPT.', 16, 1);

/* Khong xoa dong test: RB-31 cam xoa GoiDichVu. Chay lai tren DB da reset. */

SELECT N'PASS: RB-38 - PT bat buoc SoBuoiPT > 0; khac PT bat buoc NULL; SP thieu buoi bi chan 547.' AS KetQua;
GO
