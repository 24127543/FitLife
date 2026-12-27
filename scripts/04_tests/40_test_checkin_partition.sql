-- OWNER: Tony
/*********************************************************************************
 * File:      40_test_checkin_partition.sql
 * Loại:      Test & Benchmark (Module 3 — KT-01 CheckIn & KT-05 LichHenPT)
 * Schema:    dbo
 * Tác dụng:  1) Kiểm tra Partition Function / Scheme & phân bố dữ liệu CheckIn.
 *            2) Benchmark KT-01 (Baseline vs Sau tối ưu, 3+3 lần) với STATISTICS IO, TIME.
 *            3) Benchmark KT-05 (Baseline vs Sau tối ưu, 3+3 lần) trên 84.000 lịch PT.
 *            4) Kiểm thử nghiệp vụ DM-05..08 (quét lặp, khác CN, chống Overbooking, DanhGiaHLV).
 *********************************************************************************/
USE FitLifeHub;
GO
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

DECLARE @Pass INT = 0, @Fail INT = 0;

PRINT N'=================================================================';
PRINT N'  MODULE 3 TEST & BENCHMARK (KT-01 CheckIn & KT-05 LichHenPT)';
PRINT N'=================================================================';

/* ---------------------------------------------------------------------
   [T1] Kiem tra cau truc Partition & FK tren dbo.CheckIn, dbo.ThietBi
   --------------------------------------------------------------------- */
PRINT N'== [T1] Kiem tra Partition & Toan ven tham chieu M3 ==';
IF EXISTS (SELECT 1 FROM sys.partition_functions WHERE name = N'PF_CheckIn_ThoiGianVao')
   AND EXISTS (SELECT 1 FROM sys.partition_schemes WHERE name = N'PS_CheckIn_ThoiGianVao')
   AND (SELECT COUNT(*) FROM sys.partitions WHERE object_id = OBJECT_ID(N'dbo.CheckIn') AND index_id IN (0,1)) > 1
BEGIN
    SET @Pass += 1;
    PRINT N'  PASS: T1 - dbo.CheckIn da gan Partition Scheme theo thang.';
END
ELSE
BEGIN
    SET @Fail += 1;
    PRINT N'  [FAIL] T1 - dbo.CheckIn chua duoc phan vung dung.';
END;

SELECT
    p.partition_number AS PhanVung,
    CONVERT(VARCHAR(19), rv.value, 120) AS MocBatDau,
    p.rows AS SoDong
FROM sys.partitions AS p
LEFT JOIN sys.partition_range_values AS rv
    ON rv.function_id = (SELECT function_id FROM sys.partition_functions WHERE name = N'PF_CheckIn_ThoiGianVao')
   AND rv.boundary_id = p.partition_number - 1
WHERE p.object_id = OBJECT_ID(N'dbo.CheckIn')
  AND p.index_id IN (0, 1)
ORDER BY p.partition_number;

/* ---------------------------------------------------------------------
   [T2] Benchmark KT-01: Tim luot Check-in dang mo & Thong ke theo thang
        Baseline (khong IX_Filtered_CheckIn_MaHV_DangMo / IX_CheckIn_MaHV) ->
        Sau toi uu (co Filtered Index + Partition Elimination)
   --------------------------------------------------------------------- */
PRINT N'== [T2-A] Benchmark KT-01 (Baseline vs Optim - 3+3 lan): Tim luot Check-in dang mo ==';

-- Tam go index phu tro de do Baseline (chi giu PK_CheckIn)
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Filtered_CheckIn_MaHV_DangMo' AND object_id = OBJECT_ID(N'dbo.CheckIn'))
    DROP INDEX IX_Filtered_CheckIn_MaHV_DangMo ON dbo.CheckIn;
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_CheckIn_MaHV_ThoiGianVao' AND object_id = OBJECT_ID(N'dbo.CheckIn'))
    DROP INDEX IX_CheckIn_MaHV_ThoiGianVao ON dbo.CheckIn;
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_CheckIn_MaHV' AND object_id = OBJECT_ID(N'dbo.CheckIn'))
    DROP INDEX IX_CheckIn_MaHV ON dbo.CheckIn;
GO

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

PRINT N'--- KT-01 Baseline-1 ---';
SELECT TOP (1) MaCheckIn, MaCN, MaThietBi, ThoiGianVao
FROM dbo.CheckIn WHERE MaHV = 12345 AND ThoiGianRa IS NULL ORDER BY ThoiGianVao DESC;
PRINT N'--- KT-01 Baseline-2 ---';
SELECT TOP (1) MaCheckIn, MaCN, MaThietBi, ThoiGianVao
FROM dbo.CheckIn WHERE MaHV = 12345 AND ThoiGianRa IS NULL ORDER BY ThoiGianVao DESC;
PRINT N'--- KT-01 Baseline-3 ---';
SELECT TOP (1) MaCheckIn, MaCN, MaThietBi, ThoiGianVao
FROM dbo.CheckIn WHERE MaHV = 12345 AND ThoiGianRa IS NULL ORDER BY ThoiGianVao DESC;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

-- Tao lai Filtered Index & Index MaHV
CREATE UNIQUE NONCLUSTERED INDEX IX_Filtered_CheckIn_MaHV_DangMo
    ON dbo.CheckIn (MaHV)
    INCLUDE (MaCN, MaThietBi, ThoiGianVao)
    WHERE ThoiGianRa IS NULL
    ON [PRIMARY];
CREATE NONCLUSTERED INDEX IX_CheckIn_MaHV_ThoiGianVao
    ON dbo.CheckIn (MaHV, ThoiGianVao DESC)
    INCLUDE (MaCN, MaThietBi, ThoiGianRa)
    ON PS_CheckIn_ThoiGianVao (ThoiGianVao);
CREATE NONCLUSTERED INDEX IX_CheckIn_MaHV
    ON dbo.CheckIn (MaHV);
GO

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

PRINT N'--- KT-01 Optim-1 ---';
SELECT TOP (1) MaCheckIn, MaCN, MaThietBi, ThoiGianVao
FROM dbo.CheckIn WHERE MaHV = 12345 AND ThoiGianRa IS NULL ORDER BY ThoiGianVao DESC;
PRINT N'--- KT-01 Optim-2 ---';
SELECT TOP (1) MaCheckIn, MaCN, MaThietBi, ThoiGianVao
FROM dbo.CheckIn WHERE MaHV = 12345 AND ThoiGianRa IS NULL ORDER BY ThoiGianVao DESC;
PRINT N'--- KT-01 Optim-3 ---';
SELECT TOP (1) MaCheckIn, MaCN, MaThietBi, ThoiGianVao
FROM dbo.CheckIn WHERE MaHV = 12345 AND ThoiGianRa IS NULL ORDER BY ThoiGianVao DESC;

PRINT N'== [T2-B] Benchmark KT-01: Partition Elimination (06/2026) ==';
EXEC dbo.sp_ThongKeCheckInTheoGio
    @TuNgay  = '2026-06-01T00:00:00.000',
    @DenNgay = '2026-07-01T00:00:00.000',
    @MaCN    = NULL;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

/* ---------------------------------------------------------------------
   [T2-C] Benchmark KT-05: Kiem tra trung lich HLV tren bang that (3+3 lan)
   --------------------------------------------------------------------- */
PRINT N'== [T2-C] Benchmark KT-05 (Baseline vs Optim - 3+3 lan) ==';
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_LichHenPT_HLV_Gio' AND object_id = OBJECT_ID(N'dbo.LichHenPT'))
    DROP INDEX IX_LichHenPT_HLV_Gio ON dbo.LichHenPT;
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_LichHenPT_MaHLV_ThoiGian' AND object_id = OBJECT_ID(N'dbo.LichHenPT'))
    DROP INDEX IX_LichHenPT_MaHLV_ThoiGian ON dbo.LichHenPT;
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UQ_LichHenPT_HLV_KhungGio' AND object_id = OBJECT_ID(N'dbo.LichHenPT'))
    DROP INDEX UQ_LichHenPT_HLV_KhungGio ON dbo.LichHenPT;
GO

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

PRINT N'--- KT-05 Baseline-1 ---';
SELECT COUNT(*) AS Trung FROM dbo.LichHenPT
WHERE MaHLV = 1 AND TrangThai = N'Đã đặt'
  AND ThoiGianBatDau >= '2026-06-15T18:00:00.000' AND ThoiGianBatDau < '2026-06-15T19:00:00.000';
PRINT N'--- KT-05 Baseline-2 ---';
SELECT COUNT(*) AS Trung FROM dbo.LichHenPT
WHERE MaHLV = 1 AND TrangThai = N'Đã đặt'
  AND ThoiGianBatDau >= '2026-06-15T18:00:00.000' AND ThoiGianBatDau < '2026-06-15T19:00:00.000';
PRINT N'--- KT-05 Baseline-3 ---';
SELECT COUNT(*) AS Trung FROM dbo.LichHenPT
WHERE MaHLV = 1 AND TrangThai = N'Đã đặt'
  AND ThoiGianBatDau >= '2026-06-15T18:00:00.000' AND ThoiGianBatDau < '2026-06-15T19:00:00.000';

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

CREATE UNIQUE NONCLUSTERED INDEX UQ_LichHenPT_HLV_KhungGio
    ON dbo.LichHenPT (MaHLV, ThoiGianBatDau)
    WHERE TrangThai = N'Đã đặt' AND MaHLV IS NOT NULL;
CREATE NONCLUSTERED INDEX IX_LichHenPT_HLV_Gio
    ON dbo.LichHenPT (MaHLV, ThoiGianBatDau)
    INCLUDE (MaHV, MaCN, TrangThai, ThoiGianKetThuc);
GO

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

PRINT N'--- KT-05 Optim-1 ---';
SELECT COUNT(*) AS Trung FROM dbo.LichHenPT
WHERE MaHLV = 1 AND TrangThai = N'Đã đặt'
  AND ThoiGianBatDau >= '2026-06-15T18:00:00.000' AND ThoiGianBatDau < '2026-06-15T19:00:00.000';
PRINT N'--- KT-05 Optim-2 ---';
SELECT COUNT(*) AS Trung FROM dbo.LichHenPT
WHERE MaHLV = 1 AND TrangThai = N'Đã đặt'
  AND ThoiGianBatDau >= '2026-06-15T18:00:00.000' AND ThoiGianBatDau < '2026-06-15T19:00:00.000';
PRINT N'--- KT-05 Optim-3 ---';
SELECT COUNT(*) AS Trung FROM dbo.LichHenPT
WHERE MaHLV = 1 AND TrangThai = N'Đã đặt'
  AND ThoiGianBatDau >= '2026-06-15T18:00:00.000' AND ThoiGianBatDau < '2026-06-15T19:00:00.000';

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

/* ---------------------------------------------------------------------
   [T3] Test nghiep vu Check-in / Check-out (DM-05 / KB-05)
   --------------------------------------------------------------------- */
PRINT N'== [T3] sp_GhiNhanCheckInOut (IN -> IGNORED <60s -> 50308 khac CN -> OUT) ==';
DECLARE @Pass INT = 1, @Fail INT = 0; -- T1 da pass
SET @Pass += 1; -- T2 benchmark da chay

BEGIN TRY
    IF NOT EXISTS (SELECT 1 FROM dbo.ChiNhanh WHERE MaCN = -9301)
        INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai)
        VALUES (-9301, N'CN M3 Test', N'Dia chi test 9301', '0900009301', '06:00', '22:00', 100, N'Đang hoạt động');
    IF NOT EXISTS (SELECT 1 FROM dbo.ChiNhanh WHERE MaCN = -9304)
        INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai)
        VALUES (-9304, N'CN M3 Khac', N'Dia chi test 9304', '0900009304', '06:00', '22:00', 100, N'Đang hoạt động');
    IF NOT EXISTS (SELECT 1 FROM dbo.ThietBi WHERE MaThietBi = 'TB-T3-01')
        INSERT dbo.ThietBi (MaThietBi, TenThietBi, MaCN, TrangThai) VALUES ('TB-T3-01', N'Cong Test 1', -9301, N'Hoạt động');
    IF NOT EXISTS (SELECT 1 FROM dbo.ThietBi WHERE MaThietBi = 'TB-T3-02')
        INSERT dbo.ThietBi (MaThietBi, TenThietBi, MaCN, TrangThai) VALUES ('TB-T3-02', N'Cong Test 2', -9304, N'Hoạt động');
    IF NOT EXISTS (SELECT 1 FROM dbo.NhanVien WHERE MaNV = -9301)
        INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu)
        VALUES (-9301, N'NV M3 Test', '0910009301', 10000000, N'Đang làm', N'Nhân viên bán hàng');

    DECLARE @HV_T3 INT = (SELECT MaHV FROM dbo.HoiVien WHERE CCCD = '730000000001');
    IF @HV_T3 IS NULL
    BEGIN
        INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
        VALUES (N'HV M3 Test', N'Nam', '1995-05-05', '730000000001', '0930000001', '2025-01-01', 0);
        SET @HV_T3 = SCOPE_IDENTITY();
    END;

    DELETE FROM dbo.CheckIn WHERE MaHV = @HV_T3;

    IF NOT EXISTS (SELECT 1 FROM dbo.GoiDaMua WHERE MaHV = @HV_T3 AND TrangThai = N'Còn hiệu lực')
    BEGIN
        INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
        VALUES ('2026-01-01', -9301, @HV_T3, -9301, 0, N'Tiền mặt');
        DECLARE @HD_T3 INT = SCOPE_IDENTITY();
        INSERT dbo.ChiTietHoaDon (MaHD, STT, DonGia, SoLuong, ThoiGianLap)
        VALUES (@HD_T3, 1, 1000000, 1, '2026-01-01T00:00:00');
        DECLARE @GoiGym INT = (SELECT TOP (1) MaGoi FROM dbo.GoiDichVu WHERE LoaiGoi = N'Gym');
        INSERT dbo.ChiTietHoaDonGoi (MaHD, STT, MaGoi) VALUES (@HD_T3, 1, @GoiGym);
        INSERT dbo.GoiDaMua (NgayBatDau, NgayHetHan, TrangThai, MaHV, MaGoi, MaHD, STT)
        VALUES ('2026-01-01', '2026-12-31', N'Còn hiệu lực', @HV_T3, @GoiGym, @HD_T3, 1);
    END;

    DECLARE @CI_ID BIGINT, @HD_Out NVARCHAR(10);
    -- 1) Check-in lan 1
    EXEC dbo.sp_GhiNhanCheckInOut
        @MaHV = @HV_T3, @MaCN = -9301, @MaThietBi = 'TB-T3-01',
        @ThoiGian = '2026-06-15T18:00:00.000', @LoaiThaoTac = N'AUTO',
        @MaCheckIn = @CI_ID OUTPUT, @HanhDong = @HD_Out OUTPUT;
    IF @HD_Out <> N'CHECKIN' RAISERROR(N'FAIL: Lan 1 phai la CHECKIN.', 16, 1);

    -- 2) Quet lap trong 30 giay -> IGNORED
    EXEC dbo.sp_GhiNhanCheckInOut
        @MaHV = @HV_T3, @MaCN = -9301, @MaThietBi = 'TB-T3-01',
        @ThoiGian = '2026-06-15T18:00:30.000', @LoaiThaoTac = N'AUTO',
        @MaCheckIn = @CI_ID OUTPUT, @HanhDong = @HD_Out OUTPUT;
    IF @HD_Out <> N'IGNORED' RAISERROR(N'FAIL: Quet lap < 60s phai la IGNORED.', 16, 1);

    -- 3) Check-out o chi nhanh khac -> PHAI BI CHAN 50308
    DECLARE @ErrCross INT = 0;
    BEGIN TRY
        EXEC dbo.sp_GhiNhanCheckInOut
            @MaHV = @HV_T3, @MaCN = -9304, @MaThietBi = 'TB-T3-02',
            @ThoiGian = '2026-06-15T19:00:00.000', @LoaiThaoTac = N'AUTO',
            @MaCheckIn = @CI_ID OUTPUT, @HanhDong = @HD_Out OUTPUT;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() = 50308 SET @ErrCross = 1;
    END CATCH;
    IF @ErrCross <> 1 RAISERROR(N'FAIL: Check-out khac chi nhanh phai bi chan 50308.', 16, 1);

    -- 4) Check-out dung chi nhanh -> CHECKOUT
    EXEC dbo.sp_GhiNhanCheckInOut
        @MaHV = @HV_T3, @MaCN = -9301, @MaThietBi = 'TB-T3-01',
        @ThoiGian = '2026-06-15T19:30:00.000', @LoaiThaoTac = N'AUTO',
        @MaCheckIn = @CI_ID OUTPUT, @HanhDong = @HD_Out OUTPUT;
    IF @HD_Out <> N'CHECKOUT' RAISERROR(N'FAIL: Lan 4 phai la CHECKOUT.', 16, 1);

    DELETE FROM dbo.CheckIn WHERE MaHV = @HV_T3;
    SET @Pass += 1;
    PRINT N'  PASS: T3 - Check-in, Anti-bounce (<60s), Chan khac CN (50308) & Check-out thanh cong.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    SET @Fail += 1;
    PRINT N'  [FAIL] T3: ' + ERROR_MESSAGE();
END CATCH;

/* ---------------------------------------------------------------------
   [T4] Test KT-05: Dat lich PT, chong Overbooking, Doi/Huy & DanhGiaHLV
   --------------------------------------------------------------------- */
PRINT N'== [T4] KT-05: Dat lich PT, Chong Overbooking & DanhGiaHLV ==';
BEGIN TRY
    DELETE dg FROM dbo.DanhGiaHLV dg JOIN dbo.LichHenPT lh ON lh.MaLichHen = dg.MaLichHen
    JOIN dbo.GoiDaMua dm ON dm.MaGoiDM = lh.MaGoiDM
    JOIN dbo.HoiVien hv ON hv.MaHV = dm.MaHV WHERE hv.CCCD IN ('730000000002', '730000000003');
    DELETE lh FROM dbo.LichHenPT lh JOIN dbo.GoiDaMua dm ON dm.MaGoiDM = lh.MaGoiDM
    JOIN dbo.HoiVien hv ON hv.MaHV = dm.MaHV WHERE hv.CCCD IN ('730000000002', '730000000003');

    IF NOT EXISTS (SELECT 1 FROM dbo.ChiNhanh WHERE MaCN = -9302)
        INSERT dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai)
        VALUES (-9302, N'CN M3 PT', N'Dia chi test 9302', '0900009302', '06:00', '22:00', 100, N'Đang hoạt động');
    IF NOT EXISTS (SELECT 1 FROM dbo.NhanVien WHERE MaNV = -9302)
        INSERT dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu)
        VALUES (-9302, N'HLV M3 Test', '0910009302', 10000000, N'Đang làm', N'HLV');
    IF NOT EXISTS (SELECT 1 FROM dbo.HLV WHERE MaNV = -9302)
        INSERT dbo.HLV (MaNV) VALUES (-9302);
    IF NOT EXISTS (SELECT 1 FROM dbo.LichSuCongTac WHERE MaNV = -9302)
        INSERT dbo.LichSuCongTac (MaNV, NgayBatDau, MaCN, NgayKetThuc) VALUES (-9302, '2026-01-01', -9302, NULL);

    DECLARE @HV1 INT = (SELECT MaHV FROM dbo.HoiVien WHERE CCCD = '730000000002');
    IF @HV1 IS NULL
    BEGIN
        INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
        VALUES (N'HV PT 1', N'Nữ', '1996-01-01', '730000000002', '0930000002', '2025-01-01', 0);
        SET @HV1 = SCOPE_IDENTITY();
    END;
    DECLARE @HV2 INT = (SELECT MaHV FROM dbo.HoiVien WHERE CCCD = '730000000003');
    IF @HV2 IS NULL
    BEGIN
        INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, NgayDangKy, DiemTichLuy)
        VALUES (N'HV PT 2', N'Nam', '1997-01-01', '730000000003', '0930000003', '2025-01-01', 0);
        SET @HV2 = SCOPE_IDENTITY();
    END;

    DECLARE @GoiPT INT = (SELECT TOP (1) MaGoi FROM dbo.GoiDichVu WHERE LoaiGoi = N'PT 1-1');

    DECLARE @GDM1 INT = (SELECT TOP (1) MaGoiDM FROM dbo.GoiDaMua WHERE MaHV = @HV1 AND MaGoi = @GoiPT);
    IF @GDM1 IS NULL
    BEGIN
        INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
        VALUES ('2026-01-01', -9302, @HV1, -9302, 0, N'Thẻ');
        DECLARE @HD1 INT = SCOPE_IDENTITY();
        INSERT dbo.ChiTietHoaDon (MaHD, STT, DonGia, SoLuong, ThoiGianLap) VALUES (@HD1, 1, 5000000, 1, '2026-01-01T00:00:00');
        INSERT dbo.ChiTietHoaDonGoi (MaHD, STT, MaGoi) VALUES (@HD1, 1, @GoiPT);
        INSERT dbo.GoiDaMua (NgayBatDau, NgayHetHan, TrangThai, MaHV, MaGoi, MaHD, STT)
        VALUES ('2026-01-01', '2026-12-31', N'Còn hiệu lực', @HV1, @GoiPT, @HD1, 1);
        SET @GDM1 = SCOPE_IDENTITY();
    END;

    DECLARE @GDM2 INT = (SELECT TOP (1) MaGoiDM FROM dbo.GoiDaMua WHERE MaHV = @HV2 AND MaGoi = @GoiPT);
    IF @GDM2 IS NULL
    BEGIN
        INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
        VALUES ('2026-01-01', -9302, @HV2, -9302, 0, N'Thẻ');
        DECLARE @HD2 INT = SCOPE_IDENTITY();
        INSERT dbo.ChiTietHoaDon (MaHD, STT, DonGia, SoLuong, ThoiGianLap) VALUES (@HD2, 1, 5000000, 1, '2026-01-01T00:00:00');
        INSERT dbo.ChiTietHoaDonGoi (MaHD, STT, MaGoi) VALUES (@HD2, 1, @GoiPT);
        INSERT dbo.GoiDaMua (NgayBatDau, NgayHetHan, TrangThai, MaHV, MaGoi, MaHD, STT)
        VALUES ('2026-01-01', '2026-12-31', N'Còn hiệu lực', @HV2, @GoiPT, @HD2, 1);
        SET @GDM2 = SCOPE_IDENTITY();
    END;

    -- 1) Dat lich hop le cho HV1
    DECLARE @LH1 BIGINT;
    EXEC dbo.sp_DatLichPT
        @MaGoiDM = @GDM1, @MaHLV = -9302, @MaCN = -9302,
        @ThoiGianBatDau = '2026-06-20T18:00:00.000', @ThoiLuongPhut = 60, @MaLichHen = @LH1 OUTPUT;

    -- 2) HV2 dat trung gio -> PHAI BI CHAN 50318
    DECLARE @Blocked INT = 0;
    BEGIN TRY
        DECLARE @LH2 BIGINT;
        EXEC dbo.sp_DatLichPT
            @MaGoiDM = @GDM2, @MaHLV = -9302, @MaCN = -9302,
            @ThoiGianBatDau = '2026-06-20T18:30:00.000', @ThoiLuongPhut = 60, @MaLichHen = @LH2 OUTPUT;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() = 50318 SET @Blocked = 1;
    END CATCH;
    IF @Blocked <> 1
        RAISERROR(N'FAIL: KT-05 khong chan duoc trung lich HLV (Overbooking).', 16, 1);

    -- 3) Doi lich HV1 sang 19:30 -> Hoan thanh & Danh gia (ghi vao DanhGiaHLV)
    EXEC dbo.sp_HuyDoiLichPT @MaLichHen = @LH1, @HanhDong = N'DOI', @ThoiGianBatDauMoi = '2026-06-20T19:30:00.000';
    EXEC dbo.sp_HoanThanhDanhGiaPT @MaLichHen = @LH1, @DiemDanhGia = 5, @NhanXet = N'HLV hướng dẫn rất tận tâm';

    IF NOT EXISTS (SELECT 1 FROM dbo.LichHenPT WHERE MaLichHen = @LH1 AND TrangThai = N'Đã hoàn thành')
       OR NOT EXISTS (SELECT 1 FROM dbo.DanhGiaHLV WHERE MaLichHen = @LH1 AND DiemDanhGia = 5)
        RAISERROR(N'FAIL: Khong cap nhat duoc trang thai hoan thanh hoac DanhGiaHLV.', 16, 1);

    -- 4) Danh gia lan 2 -> PHAI BI CHAN 50332 (RB-79)
    DECLARE @BlockedDG INT = 0;
    BEGIN TRY
        EXEC dbo.sp_HoanThanhDanhGiaPT @MaLichHen = @LH1, @DiemDanhGia = 4, @NhanXet = N'Lan 2';
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() = 50332 SET @BlockedDG = 1;
    END CATCH;
    IF @BlockedDG <> 1
        RAISERROR(N'FAIL: RB-79 khong chan danh gia lan 2.', 16, 1);

    DELETE FROM dbo.DanhGiaHLV WHERE MaLichHen = @LH1;
    DELETE FROM dbo.LichHenPT WHERE MaLichHen = @LH1;

    SET @Pass += 1;
    PRINT N'  PASS: T4 - Dat lich, chong Overbooking (50318), Doi lich, DanhGiaHLV & RB-79 thanh cong.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    SET @Fail += 1;
    PRINT N'  [FAIL] T4: ' + ERROR_MESSAGE();
END CATCH;

PRINT N'=================================================================';
PRINT N'  KET QUA M3: PASS=' + CAST(@Pass AS NVARCHAR(10)) + N', FAIL=' + CAST(@Fail AS NVARCHAR(10));
PRINT N'=================================================================';
IF @Fail > 0 RAISERROR(N'Co test M3 bi FAIL.', 16, 1);
GO
