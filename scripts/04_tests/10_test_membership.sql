-- OWNER: Thien
/* =====================================================================
   10_test_membership.sql - FitLife Hub / GD2
   [OWNER: Thien] Kiem chung Function/Procedure con/Job/Trigger module membership
   (nguon: docs/FitLife_SQL_M2.md, da dat trong 00_functions.sql,
   10_procs_membership.sql va 90_triggers.sql).

   Pham vi:
     - Function: fn_TienIchChoLoaiGoi, fn_TraHang_TyLeGiam, fn_CoGoiHieuLuc, fn_SoBuoiPTConLai
     - Procedure con: usp_DangKy_HV, usp_Tao_GoiDaMua, usp_Loyalty_GhiDiem
     - Procedure job: usp_Job_HetHanGoi, usp_Job_HetHanDiem
     - Trigger: trg_HoiVien_CamXoa, trg_GoiDaMua_BaoVe, trg_LichSuHang_BaoVe,
                trg_LichSuDiem_BaoVe, trg_GoiDichVu_KhoaThongSo

   Cach chay:
     - Chay sau deploy.sql (co seed danh muc HangThanhVien/GoiDichVu).
     - Moi ca test mo mot transaction rieng va ROLLBACK o cuoi -> khong anh huong seed,
       chay lai nhieu lan an toan.
     - Can co cac bang ma FitLife_SQL_M2.md gia dinh: TienIch, ChiNhanh_TienIch,
       LichHenPT; NhanVien co TrangThai/ChucVu. Neu chua co, cac ca lien quan se fail
       va can bo sung schema truoc (xem 01_schema/01_tables.sql).
     - HangThanhVien.MaHang la INT IDENTITY(1,1) (khop @Ung INT va @HangMoi INT OUTPUT
       trong usp_Loyalty_GhiDiem). Ca test tra cuu MaHang theo TenHang.
   ===================================================================== */
USE FitLifeHub;
GO
SET NOCOUNT ON;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

DECLARE @Pass INT = 0, @Fail INT = 0, @Known INT = 0;
DECLARE @Err INT, @Msg NVARCHAR(4000);
DECLARE @HangSIL INT = (SELECT MaHang FROM dbo.HangThanhVien WHERE TenHang = N'Silver');
DECLARE @HangGLD INT = (SELECT MaHang FROM dbo.HangThanhVien WHERE TenHang = N'Gold');

/* ---------------------------------------------------------------------
   F1) fn_TienIchChoLoaiGoi - anh xạ 4 loại gói + loại lạ trả NULL
   --------------------------------------------------------------------- */
PRINT N'== [F1] fn_TienIchChoLoaiGoi ==';
BEGIN TRAN;
BEGIN TRY
    IF dbo.fn_TienIchChoLoaiGoi(N'Gym')    <> N'Gym'               RAISERROR(N'FAIL: Gym', 16, 1);
    IF dbo.fn_TienIchChoLoaiGoi(N'Yoga')   <> N'Yoga'              RAISERROR(N'FAIL: Yoga', 16, 1);
    IF dbo.fn_TienIchChoLoaiGoi(N'PT 1-1') <> N'Personal Training' RAISERROR(N'FAIL: PT 1-1', 16, 1);
    IF dbo.fn_TienIchChoLoaiGoi(N'Spa')    <> N'Spa/Sauna'         RAISERROR(N'FAIL: Spa', 16, 1);
    IF dbo.fn_TienIchChoLoaiGoi(N'Khac')   IS NOT NULL             RAISERROR(N'FAIL: loai la phai NULL', 16, 1);
    SET @Pass += 1; PRINT N'  PASS: F1';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] F1: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

/* ---------------------------------------------------------------------
   F2) fn_TraHang_TyLeGiam - hạng mới nhất quyết định tỷ lệ; @MaHV NULL → 0
   --------------------------------------------------------------------- */
PRINT N'== [F2] fn_TraHang_TyLeGiam ==';
BEGIN TRAN;
BEGIN TRY
    IF (SELECT TyLeGiamGia FROM dbo.fn_TraHang_TyLeGiam(NULL)) <> 0
        RAISERROR(N'FAIL: @MaHV NULL phai tra 0.', 16, 1);

    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV F2', N'Nam', '1990-01-01', '700000000002', '0999000002', '2020-01-01', 200);
    DECLARE @HV_F2 INT = SCOPE_IDENTITY();
    INSERT dbo.LichSuHang (MaHV, ThoiDiemHieuLuc, MaHang)
    VALUES (@HV_F2, '2020-01-01T00:00:00', @HangSIL),
           (@HV_F2, '2026-01-01T00:00:00', @HangGLD);

    IF (SELECT TyLeGiamGia FROM dbo.fn_TraHang_TyLeGiam(@HV_F2)) <>
       (SELECT TyLeGiamGia FROM dbo.HangThanhVien WHERE MaHang = @HangGLD)
        RAISERROR(N'FAIL: phai lay ty le cua hang GLD (moi nhat).', 16, 1);
    SET @Pass += 1; PRINT N'  PASS: F2';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] F2: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

/* ---------------------------------------------------------------------
   F3) fn_CoGoiHieuLuc - kiểm tra NgayHetHan và TrangThai
   --------------------------------------------------------------------- */
PRINT N'== [F3] fn_CoGoiHieuLuc ==';
BEGIN TRAN;
BEGIN TRY
    INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai)
    VALUES (-9001, N'CN F3', N'Test', '0909001001', '06:00:00', '22:00:00', 100, N'Đang hoạt động');
    INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu)
    VALUES (-9001, N'NV F3', '0919001001', 10000000, N'Đang làm', N'Nhân viên bán hàng');
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV F3', N'Nam', '1990-01-01', '700000000003', '0999000003', '2020-01-01', 0);
    DECLARE @HV_F3 INT = SCOPE_IDENTITY();
    INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
    VALUES ('2026-01-01', -9001, @HV_F3, -9001, 0, N'Tiền mặt');
    DECLARE @HD_F3 INT = SCOPE_IDENTITY();
    INSERT dbo.ChiTietHoaDon (MaHD, STT, DonGia, SoLuong, ThoiGianLap)
    VALUES (@HD_F3, 1, 100000, 1, '2026-01-01T00:00:00');
    DECLARE @Goi_F3 INT = (SELECT TOP (1) MaGoi FROM dbo.GoiDichVu WHERE LoaiGoi = N'Gym');
    INSERT dbo.ChiTietHoaDonGoi (MaHD, STT, MaGoi) VALUES (@HD_F3, 1, @Goi_F3);
    INSERT dbo.GoiDaMua (NgayBatDau, NgayHetHan, TrangThai, MaHV, MaGoi, MaHD, STT)
    VALUES ('2026-01-01', '2026-06-30', N'Còn hiệu lực', @HV_F3, @Goi_F3, @HD_F3, 1);

    IF dbo.fn_CoGoiHieuLuc(@HV_F3, '2026-06-30') <> 1 RAISERROR(N'FAIL: dung NgayHetHan phai = 1.', 16, 1);
    IF dbo.fn_CoGoiHieuLuc(@HV_F3, '2026-07-01') <> 0 RAISERROR(N'FAIL: qua NgayHetHan phai = 0.', 16, 1);
    IF dbo.fn_CoGoiHieuLuc(-9999, '2026-01-01') <> 0 RAISERROR(N'FAIL: khong co goi phai = 0.', 16, 1);
    UPDATE dbo.GoiDaMua SET TrangThai = N'Hết hạn' WHERE MaHD = @HD_F3;
    IF dbo.fn_CoGoiHieuLuc(@HV_F3, '2026-01-01') <> 0 RAISERROR(N'FAIL: goi Het han phai = 0.', 16, 1);
    SET @Pass += 1; PRINT N'  PASS: F3';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] F3: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

/* ---------------------------------------------------------------------
   F4) fn_SoBuoiPTConLai - đếm theo trạng thái Đã đặt / Đã hoàn thành
   --------------------------------------------------------------------- */
PRINT N'== [F4] fn_SoBuoiPTConLai ==';
BEGIN TRAN;
BEGIN TRY
    INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai) VALUES (-9001, N'CN F4', N'Test', '0904881431', '06:00:00', '22:00:00', 100, N'Đang hoạt động');
    INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu) VALUES (-9001, N'NV F4', '0917978919', 10000000, N'Đang làm', N'Nhân viên bán hàng');
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV F4', N'Nam', '1990-01-01', '700000000004', '0999000004', '2020-01-01', 0);
    DECLARE @HV_F4 INT = SCOPE_IDENTITY();
    INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
    VALUES ('2026-01-01', -9001, @HV_F4, -9001, 0, N'Tiền mặt');
    DECLARE @HD_F4 INT = SCOPE_IDENTITY();
    INSERT dbo.ChiTietHoaDon (MaHD, STT, DonGia, SoLuong, ThoiGianLap)
    VALUES (@HD_F4, 1, 100000, 1, '2026-01-01T00:00:00');
    DECLARE @Goi_F4 INT = (SELECT TOP (1) MaGoi FROM dbo.GoiDichVu WHERE LoaiGoi = N'PT 1-1');
    DECLARE @SoBuoi_F4 INT = (SELECT SoBuoiPT FROM dbo.GoiDichVu WHERE MaGoi = @Goi_F4);
    INSERT dbo.ChiTietHoaDonGoi (MaHD, STT, MaGoi) VALUES (@HD_F4, 1, @Goi_F4);
    INSERT dbo.GoiDaMua (NgayBatDau, NgayHetHan, TrangThai, MaHV, MaGoi, MaHD, STT)
    VALUES ('2026-01-01', '2026-12-31', N'Còn hiệu lực', @HV_F4, @Goi_F4, @HD_F4, 1);
    DECLARE @GDM_F4 INT = SCOPE_IDENTITY();
    INSERT dbo.HLV (MaNV) VALUES (-9001);
    INSERT dbo.LichHenPT (MaHV, MaGoiDM, MaHLV, MaCN, ThoiGianBatDau, TrangThai)
    VALUES
        (@HV_F4, @GDM_F4, -9001, -9001, '2026-01-02T08:00:00', N'Đã hoàn thành'),
        (@HV_F4, @GDM_F4, -9001, -9001, '2026-01-03T08:00:00', N'Đã đặt'),
        (@HV_F4, @GDM_F4, -9001, -9001, '2026-01-04T08:00:00', N'Hủy');

    DECLARE @ConLai_F4 INT, @CoTheDat_F4 INT;
    SELECT @ConLai_F4 = SoBuoiConLai, @CoTheDat_F4 = SoBuoiCoTheDat
    FROM dbo.fn_SoBuoiPTConLai(@GDM_F4);
    IF @ConLai_F4 <> @SoBuoi_F4 - 1
        RAISERROR(N'FAIL: SoBuoiConLai phai = SoBuoiPT - 1.', 16, 1);
    IF @CoTheDat_F4 <> @SoBuoi_F4 - 2
        RAISERROR(N'FAIL: SoBuoiCoTheDat phai = SoBuoiPT - 2.', 16, 1);
    SET @Pass += 1; PRINT N'  PASS: F4';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] F4: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

/* ---------------------------------------------------------------------
   P1) usp_DangKy_HV - tạo mới (Silver, 0 điểm) và trùng chính người → @TaoMoi = 0
   --------------------------------------------------------------------- */
PRINT N'== [P1] usp_DangKy_HV (moi / trung chinh nguoi) ==';
BEGIN TRAN;
BEGIN TRY
    DECLARE @HV_P1 INT, @TaoMoi_P1 BIT;
    EXEC dbo.usp_DangKy_HV N'HV P1', N'Nam', '1990-01-01', '700000000011', '0999000011',
         NULL, '2026-01-01', @HV_P1 OUTPUT, @TaoMoi_P1 OUTPUT, '2026-01-01T00:00:00';
    IF @HV_P1 IS NULL OR @TaoMoi_P1 <> 1 RAISERROR(N'FAIL: phai tao moi.', 16, 1);
    IF (SELECT DiemTichLuy FROM dbo.HoiVien WHERE MaHV = @HV_P1) <> 0
        RAISERROR(N'FAIL: diem ban dau phai = 0.', 16, 1);
    IF NOT EXISTS (SELECT 1 FROM dbo.LichSuHang
                   WHERE MaHV = @HV_P1 AND MaHang = @HangSIL
                     AND ThoiDiemHieuLuc = '2026-01-01T00:00:00')
        RAISERROR(N'FAIL: phai co 1 dong LichSuHang Silver.', 16, 1);

    DECLARE @HV_P1b INT, @TaoMoi_P1b BIT;
    EXEC dbo.usp_DangKy_HV N'HV P1', N'Nam', '1990-01-01', '700000000011', '0999000011',
         NULL, '2026-01-01', @HV_P1b OUTPUT, @TaoMoi_P1b OUTPUT, '2026-01-01T00:00:00';
    IF @HV_P1b <> @HV_P1 OR @TaoMoi_P1b <> 0
        RAISERROR(N'FAIL: goi lai cung SDT/CCCD phai tra ma cu, @TaoMoi = 0.', 16, 1);
    SET @Pass += 1; PRINT N'  PASS: P1';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] P1: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

/* ---------------------------------------------------------------------
   P2) usp_DangKy_HV - trùng SĐT/CCCD của người khác → lỗi 50014
   --------------------------------------------------------------------- */
PRINT N'== [P2] usp_DangKy_HV (trung nguoi khac -> 50014) ==';
BEGIN TRAN;
BEGIN TRY
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'A', N'Nam', '1990-01-01', '700000000021', '0999000021', '2020-01-01', 0),
           (N'B', N'Nữ',  '1991-01-01', '700000000022', '0999000022', '2020-01-01', 0);
    BEGIN TRY
        EXEC dbo.usp_DangKy_HV N'X', N'Nam', '1990-01-01', '700000000022', '0999000021',
             NULL, '2026-01-01', NULL, NULL, '2026-01-01T00:00:00';
        RAISERROR(N'FAIL: mong doi 50014.', 16, 1);
    END TRY
    BEGIN CATCH
        SET @Err = ERROR_NUMBER();
        IF @Err <> 50014 RAISERROR(N'FAIL: mong 50014, nhan %d.', 16, 1, @Err);
    END CATCH;
    SET @Pass += 1; PRINT N'  PASS: P2';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] P2: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

/* ---------------------------------------------------------------------
   P3) usp_Tao_GoiDaMua - tạo đúng hạn, ngày bắt đầu/kết thúc
   --------------------------------------------------------------------- */
PRINT N'== [P3] usp_Tao_GoiDaMua (thanh cong) ==';
BEGIN TRAN;
BEGIN TRY
    INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai) VALUES (-9001, N'CN P3', N'Test', '0906403438', '06:00:00', '22:00:00', 100, N'Đang hoạt động');
    INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu) VALUES (-9001, N'NV P3', '0918145585', 10000000, N'Đang làm', N'Nhân viên bán hàng');
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV P3', N'Nam', '1990-01-01', '700000000031', '0999000031', '2020-01-01', 0);
    DECLARE @HV_P3 INT = SCOPE_IDENTITY();
    INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
    VALUES ('2026-01-15', -9001, @HV_P3, -9001, 0, N'Tiền mặt');
    DECLARE @HD_P3 INT = SCOPE_IDENTITY();
    INSERT dbo.ChiTietHoaDon (MaHD, STT, DonGia, SoLuong, ThoiGianLap)
    VALUES (@HD_P3, 1, 100000, 1, '2026-01-15T00:00:00');
    DECLARE @Goi_P3 INT = (SELECT TOP (1) MaGoi FROM dbo.GoiDichVu WHERE LoaiGoi = N'Gym');
    DECLARE @ThoiHan_P3 TINYINT = (SELECT ThoiHan FROM dbo.GoiDichVu WHERE MaGoi = @Goi_P3);
    INSERT dbo.ChiTietHoaDonGoi (MaHD, STT, MaGoi) VALUES (@HD_P3, 1, @Goi_P3);
    INSERT dbo.TienIch (TenTI) VALUES (dbo.fn_TienIchChoLoaiGoi(N'Gym'));
    DECLARE @TI_P3 INT = SCOPE_IDENTITY();
    INSERT dbo.ChiNhanh_TienIch (MaCN, MaTI) VALUES (-9001, @TI_P3);

    DECLARE @GDM_P3 INT;
    EXEC dbo.usp_Tao_GoiDaMua @HD_P3, 1, @GDM_P3 OUTPUT;
    IF @GDM_P3 IS NULL RAISERROR(N'FAIL: khong tra @MaGoiDM.', 16, 1);
    IF NOT EXISTS (SELECT 1 FROM dbo.GoiDaMua
                   WHERE MaGoiDM = @GDM_P3 AND MaHV = @HV_P3 AND MaGoi = @Goi_P3
                     AND NgayBatDau = '2026-01-15' AND NgayHetHan = DATEADD(MONTH, @ThoiHan_P3, '2026-01-15')
                     AND TrangThai = N'Còn hiệu lực')
        RAISERROR(N'FAIL: GoiDaMua khong dung ngay/trang thai/hội viên.', 16, 1);
    SET @Pass += 1; PRINT N'  PASS: P3';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] P3: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

/* ---------------------------------------------------------------------
   P4) usp_Tao_GoiDaMua - chi nhánh thiếu tiện ích → lỗi 50004
   --------------------------------------------------------------------- */
PRINT N'== [P4] usp_Tao_GoiDaMua (thieu tien ich -> 50004) ==';
BEGIN TRAN;
BEGIN TRY
    INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai) VALUES (-9001, N'CN P4', N'Test', '0900041798', '06:00:00', '22:00:00', 100, N'Đang hoạt động');
    INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu) VALUES (-9001, N'NV P4', '0917991408', 10000000, N'Đang làm', N'Nhân viên bán hàng');
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV P4', N'Nam', '1990-01-01', '700000000041', '0999000041', '2020-01-01', 0);
    DECLARE @HV_P4 INT = SCOPE_IDENTITY();
    INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
    VALUES ('2026-01-15', -9001, @HV_P4, -9001, 0, N'Tiền mặt');
    DECLARE @HD_P4 INT = SCOPE_IDENTITY();
    INSERT dbo.ChiTietHoaDon (MaHD, STT, DonGia, SoLuong, ThoiGianLap)
    VALUES (@HD_P4, 1, 100000, 1, '2026-01-15T00:00:00');
    DECLARE @Goi_P4 INT = (SELECT TOP (1) MaGoi FROM dbo.GoiDichVu WHERE LoaiGoi = N'Gym');
    INSERT dbo.ChiTietHoaDonGoi (MaHD, STT, MaGoi) VALUES (@HD_P4, 1, @Goi_P4);
    /* ChiNhanh_TienIch coi như rỗng */
    BEGIN TRY
        EXEC dbo.usp_Tao_GoiDaMua @HD_P4, 1, NULL;
        RAISERROR(N'FAIL: mong doi 50004.', 16, 1);
    END TRY
    BEGIN CATCH
        SET @Err = ERROR_NUMBER();
        IF @Err <> 50004 RAISERROR(N'FAIL: mong 50004, nhan %d.', 16, 1, @Err);
    END CATCH;
    SET @Pass += 1; PRINT N'  PASS: P4';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] P4: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

/* ---------------------------------------------------------------------
   P5) usp_Loyalty_GhiDiem - TongTienHang < 100.000 → @SoDiem = 0, không ghi sổ
   --------------------------------------------------------------------- */
PRINT N'== [P5] usp_Loyalty_GhiDiem (duoi 100k -> 0 diem) ==';
BEGIN TRAN;
BEGIN TRY
    INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai) VALUES (-9001, N'CN P5', N'Test', '0907739465', '06:00:00', '22:00:00', 100, N'Đang hoạt động');
    INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu) VALUES (-9001, N'NV P5', '0914520420', 10000000, N'Đang làm', N'Nhân viên bán hàng');
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV P5', N'Nam', '1990-01-01', '700000000051', '0999000051', '2020-01-01', 0);
    DECLARE @HV_P5 INT = SCOPE_IDENTITY();
    INSERT dbo.LichSuHang (MaHV, ThoiDiemHieuLuc, MaHang) VALUES (@HV_P5, '2020-01-01T00:00:00', @HangSIL);
    INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
    VALUES ('2026-01-01', -9001, @HV_P5, -9001, 0, N'Tiền mặt');
    DECLARE @HD_P5 INT = SCOPE_IDENTITY();
    DECLARE @SoDiem_P5 INT, @HangMoi_P5 INT;
    EXEC dbo.usp_Loyalty_GhiDiem @HD_P5, @HV_P5, 99999, '2026-01-01',
         @SoDiem_P5 OUTPUT, @HangMoi_P5 OUTPUT, '2026-01-01T00:00:00';
    IF @SoDiem_P5 <> 0 OR @HangMoi_P5 IS NOT NULL
        RAISERROR(N'FAIL: duoi 100k phai tra 0 diem, HangMoi NULL.', 16, 1);
    IF EXISTS (SELECT 1 FROM dbo.LichSuDiem WHERE MaHD = @HD_P5)
        RAISERROR(N'FAIL: khong duoc ghi LichSuDiem.', 16, 1);
    SET @Pass += 1; PRINT N'  PASS: P5';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] P5: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

/* ---------------------------------------------------------------------
   P6) usp_Loyalty_GhiDiem - 20.000.000 → 200 điểm, cộng cache, nâng hạng Gold
   --------------------------------------------------------------------- */
PRINT N'== [P6] usp_Loyalty_GhiDiem (200 diem + nang hang) ==';
BEGIN TRAN;
BEGIN TRY
    INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai) VALUES (-9001, N'CN P6', N'Test', '0903930473', '06:00:00', '22:00:00', 100, N'Đang hoạt động');
    INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu) VALUES (-9001, N'NV P6', '0916011624', 10000000, N'Đang làm', N'Nhân viên bán hàng');
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV P6', N'Nam', '1990-01-01', '700000000061', '0999000061', '2020-01-01', 0);
    DECLARE @HV_P6 INT = SCOPE_IDENTITY();
    INSERT dbo.LichSuHang (MaHV, ThoiDiemHieuLuc, MaHang) VALUES (@HV_P6, '2020-01-01T00:00:00', @HangSIL);
    INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
    VALUES ('2026-01-01', -9001, @HV_P6, -9001, 0, N'Tiền mặt');
    DECLARE @HD_P6 INT = SCOPE_IDENTITY();
    DECLARE @SoDiem_P6 INT, @HangMoi_P6 INT;
    EXEC dbo.usp_Loyalty_GhiDiem @HD_P6, @HV_P6, 20000000, '2026-01-01',
         @SoDiem_P6 OUTPUT, @HangMoi_P6 OUTPUT, '2026-01-01T00:00:00';
    IF @SoDiem_P6 <> 200 RAISERROR(N'FAIL: SoDiem phai = 200.', 16, 1);
    IF (SELECT DiemTichLuy FROM dbo.HoiVien WHERE MaHV = @HV_P6) <> 200
        RAISERROR(N'FAIL: DiemTichLuy phai = 200.', 16, 1);
    IF (SELECT TrangThaiXet FROM dbo.LichSuDiem WHERE MaHD = @HD_P6) <> N'Còn hạn'
        RAISERROR(N'FAIL: LichSuDiem phai Co han.', 16, 1);
    IF @HangMoi_P6 IS NULL OR @HangMoi_P6 <> @HangGLD
       OR NOT EXISTS (SELECT 1 FROM dbo.LichSuHang WHERE MaHV = @HV_P6 AND MaHang = @HangGLD)
        RAISERROR(N'FAIL: phai ghi nang hang Gold.', 16, 1);
    SET @Pass += 1; PRINT N'  PASS: P6';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] P6: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

/* ---------------------------------------------------------------------
   J1) usp_Job_HetHanGoi - chỉ đổi Còn hiệu lực & quá hạn; chạy lại idempotent
   --------------------------------------------------------------------- */
PRINT N'== [J1] usp_Job_HetHanGoi ==';
BEGIN TRAN;
BEGIN TRY
    INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai) VALUES (-9001, N'CN J1', N'Test', '0909243858', '06:00:00', '22:00:00', 100, N'Đang hoạt động');
    INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu) VALUES (-9001, N'NV J1', '0917178798', 10000000, N'Đang làm', N'Nhân viên bán hàng');
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV J1', N'Nam', '1990-01-01', '700000000071', '0999000071', '2020-01-01', 0);
    DECLARE @HV_J1 INT = SCOPE_IDENTITY();
    INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
    VALUES ('2025-01-01', -9001, @HV_J1, -9001, 0, N'Tiền mặt');
    DECLARE @HD_J1 INT = SCOPE_IDENTITY();
    INSERT dbo.ChiTietHoaDon (MaHD, STT, DonGia, SoLuong, ThoiGianLap)
    VALUES (@HD_J1, 1, 100000, 1, '2025-01-01T00:00:00'),
           (@HD_J1, 2, 100000, 1, '2025-01-01T00:00:00'),
           (@HD_J1, 3, 100000, 1, '2025-01-01T00:00:00');
    DECLARE @Goi_J1 INT = (SELECT TOP (1) MaGoi FROM dbo.GoiDichVu WHERE LoaiGoi = N'Gym');
    INSERT dbo.ChiTietHoaDonGoi (MaHD, STT, MaGoi)
    VALUES (@HD_J1, 1, @Goi_J1), (@HD_J1, 2, @Goi_J1), (@HD_J1, 3, @Goi_J1);
    INSERT dbo.GoiDaMua (NgayBatDau, NgayHetHan, TrangThai, MaHV, MaGoi, MaHD, STT)
    VALUES ('2025-01-01', '2026-01-01', N'Còn hiệu lực', @HV_J1, @Goi_J1, @HD_J1, 1), -- het han
           ('2025-01-01', '2027-01-01', N'Còn hiệu lực', @HV_J1, @Goi_J1, @HD_J1, 2), -- con han
           ('2025-01-01', '2026-01-01', N'Hết hạn',     @HV_J1, @Goi_J1, @HD_J1, 3);  -- da het han

    EXEC dbo.usp_Job_HetHanGoi '2026-06-01T00:00:01';
    EXEC dbo.usp_Job_HetHanGoi '2026-06-01T00:00:01'; /* chay lai */
    IF (SELECT TrangThai FROM dbo.GoiDaMua WHERE MaHD = @HD_J1 AND STT = 1) <> N'Hết hạn'
        RAISERROR(N'FAIL: goi qua han phai chuyen Het han.', 16, 1);
    IF (SELECT TrangThai FROM dbo.GoiDaMua WHERE MaHD = @HD_J1 AND STT = 2) <> N'Còn hiệu lực'
        RAISERROR(N'FAIL: goi chua het han khong duoc doi.', 16, 1);
    IF (SELECT COUNT(*) FROM dbo.GoiDaMua WHERE MaHD = @HD_J1 AND TrangThai = N'Hết hạn') <> 2
        RAISERROR(N'FAIL: so goi Het han phai = 2.', 16, 1);
    SET @Pass += 1; PRINT N'  PASS: J1';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] J1: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

/* ---------------------------------------------------------------------
   J2) usp_Job_HetHanDiem - trừ điểm quá 12 tháng, ghi hạ hạng, idempotent
   --------------------------------------------------------------------- */
PRINT N'== [J2] usp_Job_HetHanDiem ==';
BEGIN TRAN;
BEGIN TRY
    INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai) VALUES (-9001, N'CN J2', N'Test', '0902005027', '06:00:00', '22:00:00', 100, N'Đang hoạt động');
    INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu) VALUES (-9001, N'NV J2', '0914641705', 10000000, N'Đang làm', N'Nhân viên bán hàng');
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV J2', N'Nam', '1990-01-01', '700000000081', '0999000081', '2020-01-01', 300);
    DECLARE @HV_J2 INT = SCOPE_IDENTITY();
    INSERT dbo.LichSuHang (MaHV, ThoiDiemHieuLuc, MaHang) VALUES (@HV_J2, '2020-01-01T00:00:00', @HangGLD);
    INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
    VALUES ('2025-01-01', -9001, @HV_J2, -9001, 0, N'Tiền mặt');
    DECLARE @HD_J2 INT = SCOPE_IDENTITY();
    INSERT dbo.LichSuDiem (MaHD, MaHV, ThoiDiem, SoDiem, TrangThaiXet)
    VALUES (@HD_J2, @HV_J2, '2025-01-01T00:00:00', 200, N'Còn hạn');
    INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
    VALUES ('2026-06-01', -9001, @HV_J2, -9001, 0, N'Tiền mặt');
    DECLARE @HD_J2b INT = SCOPE_IDENTITY();
    INSERT dbo.LichSuDiem (MaHD, MaHV, ThoiDiem, SoDiem, TrangThaiXet)
    VALUES (@HD_J2b, @HV_J2, '2026-06-01T00:00:00', 100, N'Còn hạn');

    /* Cô lập dữ liệu seed: seed không đối soát DiemTichLuy theo LichSuDiem.
       Chuyển sẵn các dòng seed cũ (khác HV test) sang Hết hạn để job chỉ xử lý
       dòng của ca test; cuối ca ROLLBACK nên dữ liệu seed được phục hồi nguyên trạng. */
    UPDATE dbo.LichSuDiem SET TrangThaiXet = N'Hết hạn'
    WHERE TrangThaiXet = N'Còn hạn' AND ThoiDiem < '2025-12-26' AND MaHV <> @HV_J2;

    EXEC dbo.usp_Job_HetHanDiem '2026-12-26T00:10:00';
    EXEC dbo.usp_Job_HetHanDiem '2026-12-26T00:10:00'; /* chay lai */

    IF (SELECT TrangThaiXet FROM dbo.LichSuDiem WHERE MaHD = @HD_J2) <> N'Hết hạn'
        RAISERROR(N'FAIL: diem cu phai Het han.', 16, 1);
    IF (SELECT TrangThaiXet FROM dbo.LichSuDiem WHERE MaHD = @HD_J2b) <> N'Còn hạn'
        RAISERROR(N'FAIL: diem moi phai con han.', 16, 1);
    IF (SELECT DiemTichLuy FROM dbo.HoiVien WHERE MaHV = @HV_J2) <> 100
        RAISERROR(N'FAIL: DiemTichLuy phai = 100 va khong bi tru hai lan.', 16, 1);
    IF (SELECT COUNT(*) FROM dbo.LichSuHang WHERE MaHV = @HV_J2 AND MaHang = @HangSIL) <> 1
        RAISERROR(N'FAIL: phai co dung 1 dong ha hang SIL.', 16, 1);
    SET @Pass += 1; PRINT N'  PASS: J2';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] J2: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

/* ---------------------------------------------------------------------
   T1) trg_HoiVien_CamXoa - DELETE nhiều dòng → 50019
   --------------------------------------------------------------------- */
PRINT N'== [T1] trg_HoiVien_CamXoa (DELETE -> 50019) ==';
BEGIN TRAN;
BEGIN TRY
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'T1a', N'Nam', '1990-01-01', '700000000091', '0999000091', '2020-01-01', 0),
           (N'T1b', N'Nữ',  '1991-01-01', '700000000092', '0999000092', '2020-01-01', 0);
    BEGIN TRY
        DELETE dbo.HoiVien WHERE CCCD IN ('700000000091', '700000000092');
        RAISERROR(N'FAIL: mong doi 50019.', 16, 1);
    END TRY
    BEGIN CATCH
        SET @Err = ERROR_NUMBER();
        IF @Err <> 50019 RAISERROR(N'FAIL: mong 50019, nhan %d.', 16, 1, @Err);
    END CATCH;
    SET @Pass += 1; PRINT N'  PASS: T1';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] T1: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

/* ---------------------------------------------------------------------
   T2a) trg_GoiDaMua_BaoVe - DELETE → 50019
   --------------------------------------------------------------------- */
PRINT N'== [T2a] trg_GoiDaMua_BaoVe (DELETE -> 50019) ==';
BEGIN TRAN;
BEGIN TRY
    INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai) VALUES (-9001, N'CN T2', N'Test', '0907673105', '06:00:00', '22:00:00', 100, N'Đang hoạt động');
    INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu) VALUES (-9001, N'NV T2', '0919272458', 10000000, N'Đang làm', N'Nhân viên bán hàng');
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV T2', N'Nam', '1990-01-01', '000000000101', '0900000101', '2020-01-01', 0);
    DECLARE @HV_T2 INT = SCOPE_IDENTITY();
    INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
    VALUES ('2026-01-01', -9001, @HV_T2, -9001, 0, N'Tiền mặt');
    DECLARE @HD_T2 INT = SCOPE_IDENTITY();
    INSERT dbo.ChiTietHoaDon (MaHD, STT, DonGia, SoLuong, ThoiGianLap)
    VALUES (@HD_T2, 1, 100000, 1, '2026-01-01T00:00:00');
    DECLARE @Goi_T2 INT = (SELECT TOP (1) MaGoi FROM dbo.GoiDichVu WHERE LoaiGoi = N'Gym');
    INSERT dbo.ChiTietHoaDonGoi (MaHD, STT, MaGoi) VALUES (@HD_T2, 1, @Goi_T2);
    INSERT dbo.GoiDaMua (NgayBatDau, NgayHetHan, TrangThai, MaHV, MaGoi, MaHD, STT)
    VALUES ('2026-01-01', '2026-12-31', N'Còn hiệu lực', @HV_T2, @Goi_T2, @HD_T2, 1);
    BEGIN TRY
        DELETE dbo.GoiDaMua WHERE MaHD = @HD_T2;
        RAISERROR(N'FAIL: mong doi 50019.', 16, 1);
    END TRY
    BEGIN CATCH
        SET @Err = ERROR_NUMBER();
        IF @Err <> 50019 RAISERROR(N'FAIL: mong 50019, nhan %d.', 16, 1, @Err);
    END CATCH;
    SET @Pass += 1; PRINT N'  PASS: T2a';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] T2a: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

/* ---------------------------------------------------------------------
   T2b) trg_GoiDaMua_BaoVe - UPDATE cột khác TrangThai → 50019
   --------------------------------------------------------------------- */
PRINT N'== [T2b] trg_GoiDaMua_BaoVe (UPDATE NgayHetHan -> 50019) ==';
BEGIN TRAN;
BEGIN TRY
    INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai) VALUES (-9001, N'CN T2b', N'Test', '0902268256', '06:00:00', '22:00:00', 100, N'Đang hoạt động');
    INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu) VALUES (-9001, N'NV T2b', '0912905546', 10000000, N'Đang làm', N'Nhân viên bán hàng');
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV T2b', N'Nam', '1990-01-01', '000000000102', '0900000102', '2020-01-01', 0);
    DECLARE @HV_T2b INT = SCOPE_IDENTITY();
    INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
    VALUES ('2026-01-01', -9001, @HV_T2b, -9001, 0, N'Tiền mặt');
    DECLARE @HD_T2b INT = SCOPE_IDENTITY();
    INSERT dbo.ChiTietHoaDon (MaHD, STT, DonGia, SoLuong, ThoiGianLap)
    VALUES (@HD_T2b, 1, 100000, 1, '2026-01-01T00:00:00');
    DECLARE @Goi_T2b INT = (SELECT TOP (1) MaGoi FROM dbo.GoiDichVu WHERE LoaiGoi = N'Gym');
    INSERT dbo.ChiTietHoaDonGoi (MaHD, STT, MaGoi) VALUES (@HD_T2b, 1, @Goi_T2b);
    INSERT dbo.GoiDaMua (NgayBatDau, NgayHetHan, TrangThai, MaHV, MaGoi, MaHD, STT)
    VALUES ('2026-01-01', '2026-12-31', N'Còn hiệu lực', @HV_T2b, @Goi_T2b, @HD_T2b, 1);
    BEGIN TRY
        UPDATE dbo.GoiDaMua SET NgayHetHan = '2027-01-01' WHERE MaHD = @HD_T2b;
        RAISERROR(N'FAIL: mong doi 50019.', 16, 1);
    END TRY
    BEGIN CATCH
        SET @Err = ERROR_NUMBER();
        IF @Err <> 50019 RAISERROR(N'FAIL: mong 50019, nhan %d.', 16, 1, @Err);
    END CATCH;
    SET @Pass += 1; PRINT N'  PASS: T2b';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] T2b: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

/* ---------------------------------------------------------------------
   T2c) trg_GoiDaMua_BaoVe - UPDATE riêng TrangThai → được phép
   --------------------------------------------------------------------- */
PRINT N'== [T2c] trg_GoiDaMua_BaoVe (UPDATE TrangThai -> PASS) ==';
BEGIN TRAN;
BEGIN TRY
    INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai) VALUES (-9001, N'CN T2c', N'Test', '0902712907', '06:00:00', '22:00:00', 100, N'Đang hoạt động');
    INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu) VALUES (-9001, N'NV T2c', '0910864909', 10000000, N'Đang làm', N'Nhân viên bán hàng');
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV T2c', N'Nam', '1990-01-01', '000000000103', '0900000103', '2020-01-01', 0);
    DECLARE @HV_T2c INT = SCOPE_IDENTITY();
    INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
    VALUES ('2026-01-01', -9001, @HV_T2c, -9001, 0, N'Tiền mặt');
    DECLARE @HD_T2c INT = SCOPE_IDENTITY();
    INSERT dbo.ChiTietHoaDon (MaHD, STT, DonGia, SoLuong, ThoiGianLap)
    VALUES (@HD_T2c, 1, 100000, 1, '2026-01-01T00:00:00');
    DECLARE @Goi_T2c INT = (SELECT TOP (1) MaGoi FROM dbo.GoiDichVu WHERE LoaiGoi = N'Gym');
    INSERT dbo.ChiTietHoaDonGoi (MaHD, STT, MaGoi) VALUES (@HD_T2c, 1, @Goi_T2c);
    INSERT dbo.GoiDaMua (NgayBatDau, NgayHetHan, TrangThai, MaHV, MaGoi, MaHD, STT)
    VALUES ('2026-01-01', '2026-12-31', N'Còn hiệu lực', @HV_T2c, @Goi_T2c, @HD_T2c, 1);
    UPDATE dbo.GoiDaMua SET TrangThai = N'Hết hạn' WHERE MaHD = @HD_T2c;
    IF @@ROWCOUNT <> 1 RAISERROR(N'FAIL: UPDATE TrangThai bi chan.', 16, 1);
    SET @Pass += 1; PRINT N'  PASS: T2c';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] T2c: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

/* ---------------------------------------------------------------------
   T3a) trg_LichSuHang_BaoVe - UPDATE / DELETE → 50019
   --------------------------------------------------------------------- */
PRINT N'== [T3a] trg_LichSuHang_BaoVe (UPDATE -> 50019) ==';
BEGIN TRAN;
BEGIN TRY
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV T3a', N'Nam', '1990-01-01', '000000000111', '0900000111', '2020-01-01', 0);
    DECLARE @HV_T3a INT = SCOPE_IDENTITY();
    INSERT dbo.LichSuHang (MaHV, ThoiDiemHieuLuc, MaHang) VALUES (@HV_T3a, '2020-01-01T00:00:00', @HangSIL);
    BEGIN TRY
        UPDATE dbo.LichSuHang SET MaHang = @HangGLD WHERE MaHV = @HV_T3a;
        RAISERROR(N'FAIL: mong doi 50019.', 16, 1);
    END TRY
    BEGIN CATCH
        SET @Err = ERROR_NUMBER();
        IF @Err <> 50019 RAISERROR(N'FAIL: UPDATE mong 50019, nhan %d.', 16, 1, @Err);
    END CATCH;
    SET @Pass += 1; PRINT N'  PASS: T3a (UPDATE)';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] T3a: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

BEGIN TRAN;
BEGIN TRY
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV T3b', N'Nam', '1990-01-01', '000000000112', '0900000112', '2020-01-01', 0);
    DECLARE @HV_T3b INT = SCOPE_IDENTITY();
    INSERT dbo.LichSuHang (MaHV, ThoiDiemHieuLuc, MaHang) VALUES (@HV_T3b, '2020-01-01T00:00:00', @HangSIL);
    BEGIN TRY
        DELETE dbo.LichSuHang WHERE MaHV = @HV_T3b;
        RAISERROR(N'FAIL: mong doi 50019.', 16, 1);
    END TRY
    BEGIN CATCH
        SET @Err = ERROR_NUMBER();
        IF @Err <> 50019 RAISERROR(N'FAIL: DELETE mong 50019, nhan %d.', 16, 1, @Err);
    END CATCH;
    SET @Pass += 1; PRINT N'  PASS: T3b (DELETE, INSERT cho phep)';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] T3b: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

/* ---------------------------------------------------------------------
   T4) trg_LichSuDiem_BaoVe - cấm xóa/đổi cột điểm/đổi ngược; cho Còn hạn → Hết hạn
   --------------------------------------------------------------------- */
PRINT N'== [T4a] trg_LichSuDiem_BaoVe (DELETE -> 50019) ==';
BEGIN TRAN;
BEGIN TRY
    INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai) VALUES (-9001, N'CN T4', N'Test', '0902172236', '06:00:00', '22:00:00', 100, N'Đang hoạt động');
    INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu) VALUES (-9001, N'NV T4', '0914928392', 10000000, N'Đang làm', N'Nhân viên bán hàng');
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV T4', N'Nam', '1990-01-01', '000000000121', '0900000121', '2020-01-01', 0);
    DECLARE @HV_T4 INT = SCOPE_IDENTITY();
    INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
    VALUES ('2026-01-01', -9001, @HV_T4, -9001, 0, N'Tiền mặt');
    DECLARE @HD_T4 INT = SCOPE_IDENTITY();
    INSERT dbo.LichSuDiem (MaHD, MaHV, ThoiDiem, SoDiem, TrangThaiXet)
    VALUES (@HD_T4, @HV_T4, '2026-01-01T00:00:00', 10, N'Còn hạn');
    BEGIN TRY
        DELETE dbo.LichSuDiem WHERE MaHD = @HD_T4;
        RAISERROR(N'FAIL: mong doi 50019.', 16, 1);
    END TRY
    BEGIN CATCH
        SET @Err = ERROR_NUMBER();
        IF @Err <> 50019 RAISERROR(N'FAIL: mong 50019, nhan %d.', 16, 1, @Err);
    END CATCH;
    SET @Pass += 1; PRINT N'  PASS: T4a';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] T4a: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

BEGIN TRAN;
BEGIN TRY
    INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai) VALUES (-9001, N'CN T4b', N'Test', '0906825080', '06:00:00', '22:00:00', 100, N'Đang hoạt động');
    INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu) VALUES (-9001, N'NV T4b', '0916258180', 10000000, N'Đang làm', N'Nhân viên bán hàng');
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV T4b', N'Nam', '1990-01-01', '000000000122', '0900000122', '2020-01-01', 0);
    DECLARE @HV_T4b INT = SCOPE_IDENTITY();
    INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
    VALUES ('2026-01-01', -9001, @HV_T4b, -9001, 0, N'Tiền mặt');
    DECLARE @HD_T4b INT = SCOPE_IDENTITY();
    INSERT dbo.LichSuDiem (MaHD, MaHV, ThoiDiem, SoDiem, TrangThaiXet)
    VALUES (@HD_T4b, @HV_T4b, '2026-01-01T00:00:00', 10, N'Còn hạn');
    BEGIN TRY
        UPDATE dbo.LichSuDiem SET SoDiem = 20 WHERE MaHD = @HD_T4b;
        RAISERROR(N'FAIL: mong doi 50019 khi doi SoDiem.', 16, 1);
    END TRY
    BEGIN CATCH
        SET @Err = ERROR_NUMBER();
        IF @Err <> 50019 RAISERROR(N'FAIL: mong 50019, nhan %d.', 16, 1, @Err);
    END CATCH;
    SET @Pass += 1; PRINT N'  PASS: T4b (doi SoDiem)';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] T4b: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

BEGIN TRAN;
BEGIN TRY
    INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai) VALUES (-9001, N'CN T4c', N'Test', '0901974825', '06:00:00', '22:00:00', 100, N'Đang hoạt động');
    INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu) VALUES (-9001, N'NV T4c', '0914508715', 10000000, N'Đang làm', N'Nhân viên bán hàng');
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV T4c', N'Nam', '1990-01-01', '000000000123', '0900000123', '2020-01-01', 0);
    DECLARE @HV_T4c INT = SCOPE_IDENTITY();
    INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
    VALUES ('2026-01-01', -9001, @HV_T4c, -9001, 0, N'Tiền mặt'),
           ('2026-01-02', -9001, @HV_T4c, -9001, 0, N'Tiền mặt');
    DECLARE @HD_T4c2 INT = SCOPE_IDENTITY();
    DECLARE @HD_T4c1 INT = @HD_T4c2 - 1;
    INSERT dbo.LichSuDiem (MaHD, MaHV, ThoiDiem, SoDiem, TrangThaiXet)
    VALUES (@HD_T4c1, @HV_T4c, '2026-01-01T00:00:00', 10, N'Hết hạn'),
           (@HD_T4c2, @HV_T4c, '2026-01-02T00:00:00', 20, N'Còn hạn');
    BEGIN TRY
        UPDATE dbo.LichSuDiem SET TrangThaiXet = N'Còn hạn' WHERE MaHD = @HD_T4c1;
        RAISERROR(N'FAIL: mong doi 50019 khi doi nguoc Het han -> Co han.', 16, 1);
    END TRY
    BEGIN CATCH
        SET @Err = ERROR_NUMBER();
        IF @Err <> 50019 RAISERROR(N'FAIL: mong 50019, nhan %d.', 16, 1, @Err);
    END CATCH;
    SET @Pass += 1; PRINT N'  PASS: T4c (doi nguoc)';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] T4c: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

BEGIN TRAN;
BEGIN TRY
    INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai) VALUES (-9001, N'CN T4d', N'Test', '0905350987', '06:00:00', '22:00:00', 100, N'Đang hoạt động');
    INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu) VALUES (-9001, N'NV T4d', '0919158062', 10000000, N'Đang làm', N'Nhân viên bán hàng');
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV T4d', N'Nam', '1990-01-01', '000000000124', '0900000124', '2020-01-01', 0);
    DECLARE @HV_T4d INT = SCOPE_IDENTITY();
    INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
    VALUES ('2026-01-01', -9001, @HV_T4d, -9001, 0, N'Tiền mặt'),
           ('2026-01-02', -9001, @HV_T4d, -9001, 0, N'Tiền mặt');
    DECLARE @HD_T4d2 INT = SCOPE_IDENTITY();
    DECLARE @HD_T4d1 INT = @HD_T4d2 - 1;
    INSERT dbo.LichSuDiem (MaHD, MaHV, ThoiDiem, SoDiem, TrangThaiXet)
    VALUES (@HD_T4d1, @HV_T4d, '2026-01-01T00:00:00', 10, N'Còn hạn'),
           (@HD_T4d2, @HV_T4d, '2026-01-02T00:00:00', 20, N'Còn hạn');
    UPDATE dbo.LichSuDiem SET TrangThaiXet = N'Hết hạn' WHERE MaHV = @HV_T4d;
    IF (SELECT COUNT(*) FROM dbo.LichSuDiem WHERE MaHV = @HV_T4d AND TrangThaiXet = N'Hết hạn') <> 2
        RAISERROR(N'FAIL: phai cho phep doi Co han -> Het han cho ca 2 dong.', 16, 1);
    SET @Pass += 1; PRINT N'  PASS: T4d (Co han -> Het han nhieu dong)';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] T4d: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

/* ---------------------------------------------------------------------
   T5) trg_GoiDichVu_KhoaThongSo - khóa thông số gói đã bán; gói chưa bán được đổi
   --------------------------------------------------------------------- */
PRINT N'== [T5a] trg_GoiDichVu_KhoaThongSo (doi ThoiHan goi da ban -> 50019) ==';
BEGIN TRAN;
BEGIN TRY
    INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai) VALUES (-9001, N'CN T5', N'Test', '0906180131', '06:00:00', '22:00:00', 100, N'Đang hoạt động');
    INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu) VALUES (-9001, N'NV T5', '0916596900', 10000000, N'Đang làm', N'Nhân viên bán hàng');
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV T5', N'Nam', '1990-01-01', '000000000131', '0900000131', '2020-01-01', 0);
    DECLARE @HV_T5 INT = SCOPE_IDENTITY();
    INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
    VALUES ('2026-01-01', -9001, @HV_T5, -9001, 0, N'Tiền mặt');
    DECLARE @HD_T5 INT = SCOPE_IDENTITY();
    INSERT dbo.ChiTietHoaDon (MaHD, STT, DonGia, SoLuong, ThoiGianLap)
    VALUES (@HD_T5, 1, 100000, 1, '2026-01-01T00:00:00');
    DECLARE @Goi_T5 INT = (SELECT TOP (1) MaGoi FROM dbo.GoiDichVu WHERE LoaiGoi = N'Gym');
    INSERT dbo.ChiTietHoaDonGoi (MaHD, STT, MaGoi) VALUES (@HD_T5, 1, @Goi_T5);
    INSERT dbo.GoiDaMua (NgayBatDau, NgayHetHan, TrangThai, MaHV, MaGoi, MaHD, STT)
    VALUES ('2026-01-01', '2026-12-31', N'Còn hiệu lực', @HV_T5, @Goi_T5, @HD_T5, 1);
    BEGIN TRY
        UPDATE dbo.GoiDichVu
        SET ThoiHan = CASE WHEN ThoiHan = 3 THEN 6 ELSE 3 END
        WHERE MaGoi = @Goi_T5;
        RAISERROR(N'FAIL: mong doi 50019.', 16, 1);
    END TRY
    BEGIN CATCH
        SET @Err = ERROR_NUMBER();
        IF @Err <> 50019 RAISERROR(N'FAIL: mong 50019, nhan %d.', 16, 1, @Err);
    END CATCH;
    SET @Pass += 1; PRINT N'  PASS: T5a';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] T5a: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

BEGIN TRAN;
BEGIN TRY
    INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai) VALUES (-9001, N'CN T5b', N'Test', '0909390513', '06:00:00', '22:00:00', 100, N'Đang hoạt động');
    INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu) VALUES (-9001, N'NV T5b', '0913762980', 10000000, N'Đang làm', N'Nhân viên bán hàng');
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
    VALUES (N'HV T5b', N'Nam', '1990-01-01', '000000000132', '0900000132', '2020-01-01', 0);
    DECLARE @HV_T5b INT = SCOPE_IDENTITY();
    INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
    VALUES ('2026-01-01', -9001, @HV_T5b, -9001, 0, N'Tiền mặt');
    DECLARE @HD_T5b INT = SCOPE_IDENTITY();
    INSERT dbo.ChiTietHoaDon (MaHD, STT, DonGia, SoLuong, ThoiGianLap)
    VALUES (@HD_T5b, 1, 100000, 1, '2026-01-01T00:00:00');
    DECLARE @Goi_T5b INT = (SELECT TOP (1) MaGoi FROM dbo.GoiDichVu WHERE LoaiGoi = N'Gym');
    INSERT dbo.ChiTietHoaDonGoi (MaHD, STT, MaGoi) VALUES (@HD_T5b, 1, @Goi_T5b);
    INSERT dbo.GoiDaMua (NgayBatDau, NgayHetHan, TrangThai, MaHV, MaGoi, MaHD, STT)
    VALUES ('2026-01-01', '2026-12-31', N'Còn hiệu lực', @HV_T5b, @Goi_T5b, @HD_T5b, 1);
    UPDATE dbo.GoiDichVu SET TenGoi = N'TEST_' + TenGoi WHERE MaGoi = @Goi_T5b;
    IF @@ROWCOUNT <> 1 RAISERROR(N'FAIL: doi TenGoi cua goi da ban phai duoc phep.', 16, 1);

    /* Tạo gói mới chưa bán vì seed đã có GoiDaMua cho toàn bộ gói danh mục. */
    INSERT dbo.GoiDichVu (TenGoi, LoaiGoi, ThoiHan, SoBuoiPT, GiaBan)
    VALUES (N'TEST_GOI_T5B', N'Gym', 3, NULL, 500000);
    DECLARE @GoiChuaBan_T5b INT = SCOPE_IDENTITY();
    UPDATE dbo.GoiDichVu
    SET ThoiHan = CASE WHEN ThoiHan = 3 THEN 6 ELSE 3 END
    WHERE MaGoi = @GoiChuaBan_T5b;
    IF @@ROWCOUNT <> 1 RAISERROR(N'FAIL: doi ThoiHan cua goi chua ban phai duoc phep.', 16, 1);
    SET @Pass += 1; PRINT N'  PASS: T5b';
END TRY
BEGIN CATCH
    SET @Fail += 1; PRINT N'  [FAIL] T5b: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK;

PRINT N'== TONG KET MEMBERSHIP: PASS = ' + CAST(@Pass AS NVARCHAR(10))
      + N', FAIL = ' + CAST(@Fail AS NVARCHAR(10))
      + N', CAN XAC NHAN = ' + CAST(@Known AS NVARCHAR(10));
IF @Fail > 0
    RAISERROR(N'FAIL: co %d ca test membership that bai.', 16, 1, @Fail);
GO
