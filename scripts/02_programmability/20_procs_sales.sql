-- OWNER: Thao
/*********************************************************************************
 * File:      20_procs_sales.sql
 * Loại:      Stored Procedure (1 đối tượng: usp_ThanhToan_HoaDon; nguồn: docs/FitLife_SQL_M2.md mục 3)
 * Schema:    dbo
 * Tác dụng:  Lập hóa đơn bán lẻ / bán gói / hỗn hợp, trừ tồn kho, tạo gói đã mua và ghi điểm trong cùng transaction (KB-02).
 * Input:     @MaNVLap INT, @MaCN INT, @Dong dbo.tvp_DongHoaDon READONLY,
 *            @HinhThucThanhToan NVARCHAR(20), @ThanhToanThanhCong BIT, @MaHV INT,
 *            thông tin khách mới (@HoTenHV, @GioiTinh, @NgaySinh, @CCCD, @SDTHV, @Email), @Now DATETIME2(3)
 * Output:    @MaHD INT, @TongTienHang DECIMAL(18,0), @GiamGia DECIMAL(18,0), @SoTienThanhToan DECIMAL(18,0)
 * Ghi chú:   Procedure gốc; SET XACT_ABORT ON; tự BEGIN TRAN / COMMIT / ROLLBACK.
 *            Thứ tự khóa: HoiVien → hóa đơn → TonKho theo MaSP tăng dần → gói, điểm.
 *            Deadlock (1205) thử lại tối đa 3 lần; lỗi 50004, 50006, 50010, 50014, 50017, 50018.
 *            Gọi fn_TraHang_TyLeGiam (00_functions.sql) và 3 proc con (10_procs_membership.sql).
 *********************************************************************************/

USE FitLifeHub;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================
-- Đối tượng: dbo.usp_ThanhToan_HoaDon
-- Mục đích: Thanh toán hóa đơn nguyên tử: hội viên, giá/giảm giá, tồn kho, gói đã mua, điểm tích lũy.
-- Input:     @MaNVLap INT (mã nhân viên lập hóa đơn), @MaCN INT (mã chi nhánh),
--            @Dong dbo.tvp_DongHoaDon READONLY (bảng dòng hóa đơn: STT, MaSP, MaGoi, SoLuong),
--            @HinhThucThanhToan NVARCHAR(20) (Tiền mặt / VNPay / Thẻ),
--            @ThanhToanThanhCong BIT (0 = không ghi gì),
--            @MaHV INT (mã hội viên, NULL nếu khách mới/mua lẻ),
--            @HoTenHV NVARCHAR(100), @GioiTinh NVARCHAR(4), @NgaySinh DATE,
--            @CCCD VARCHAR(12), @SDTHV VARCHAR(10), @Email VARCHAR(100) (thông tin khách mới),
--            @Now DATETIME2(3) (thời điểm lập hóa đơn, NULL = SYSDATETIME())
-- Output:    @MaHD INT (mã hóa đơn), @TongTienHang DECIMAL(18,0) (tổng trước giảm giá),
--            @GiamGia DECIMAL(18,0) (tiền giảm theo hạng), @SoTienThanhToan DECIMAL(18,0) (tổng sau giảm)
-- Ghi chú:   Thử lại tối đa 3 lần khi deadlock (1205), chờ 50 ms/lần; @HV được đặt lại từ @MaHV
--            vì hồ sơ mới đã bị rollback. Cần xác nhận: khi @ThanhToanThanhCong = 0, procedure
--            RETURN 0 mà không gán các tham số OUTPUT (giữ NULL mặc định) – mã gốc giữ nguyên.
-- ============================================
CREATE OR ALTER PROCEDURE dbo.usp_ThanhToan_HoaDon
    @MaNVLap INT, @MaCN INT,
    @Dong dbo.tvp_DongHoaDon READONLY,
    @HinhThucThanhToan NVARCHAR(20), @ThanhToanThanhCong BIT,
    @MaHV INT = NULL,
    @HoTenHV NVARCHAR(100) = NULL, @GioiTinh NVARCHAR(4) = NULL, @NgaySinh DATE = NULL,
    @CCCD VARCHAR(12) = NULL, @SDTHV VARCHAR(10) = NULL, @Email VARCHAR(100) = NULL,
    @Now DATETIME2(3) = NULL,
    @MaHD INT = NULL OUTPUT, @TongTienHang DECIMAL(18,0) = NULL OUTPUT,
    @GiamGia DECIMAL(18,0) = NULL OUTPUT, @SoTienThanhToan DECIMAL(18,0) = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @Now = ISNULL(@Now, SYSDATETIME());
    DECLARE @HomNay DATE = CAST(@Now AS DATE);

    -- Bước 1: Validate thanh toán thất bại → thoát ngay, không ghi dữ liệu
    IF ISNULL(@ThanhToanThanhCong, 0) = 0 RETURN 0;

    -- Bước 2: Validate bảng dòng, số lượng, loại dòng và hình thức thanh toán (lỗi 50017)
    IF NOT EXISTS (SELECT 1 FROM @Dong)
       OR EXISTS (SELECT 1 FROM @Dong
                  WHERE SoLuong <= 0
                     OR (MaSP IS NULL AND MaGoi IS NULL)
                     OR (MaSP IS NOT NULL AND MaGoi IS NOT NULL)
                     OR (MaGoi IS NOT NULL AND SoLuong <> 1))
       OR @HinhThucThanhToan NOT IN (N'Tiền mặt', N'VNPay', N'Thẻ')
        THROW 50017, N'Hóa đơn không hợp lệ.', 1;

    -- Bước 3: Validate mua gói bắt buộc phải có hội viên (lỗi 50017)
    IF EXISTS (SELECT 1 FROM @Dong WHERE MaGoi IS NOT NULL)
       AND @MaHV IS NULL AND (@CCCD IS NULL OR @SDTHV IS NULL)
        THROW 50017, N'Mua gói bắt buộc có hội viên.', 1;

    -- Bước 4: Validate không có hai gói cùng LoaiGoi trong một hóa đơn (lỗi 50017)
    IF EXISTS (SELECT g.LoaiGoi FROM @Dong AS d
               JOIN dbo.GoiDichVu AS g ON g.MaGoi = d.MaGoi
               GROUP BY g.LoaiGoi HAVING COUNT(*) > 1)
        THROW 50017, N'Hóa đơn có hai gói cùng loại.', 1;

    -- Bước 5: Validate nhân viên lập hóa đơn đang làm đúng chức vụ tại chi nhánh hoạt động (lỗi 50018)
    IF NOT EXISTS (
        SELECT 1
        FROM dbo.NhanVien AS nv
        JOIN dbo.LichSuCongTac AS ls ON ls.MaNV = nv.MaNV
        JOIN dbo.ChiNhanh AS cn ON cn.MaCN = ls.MaCN
        WHERE nv.MaNV = @MaNVLap AND nv.TrangThai = N'Đang làm'
          AND nv.ChucVu IN (N'Nhân viên bán hàng', N'Lễ tân')
          AND ls.MaCN = @MaCN AND ls.NgayBatDau <= @HomNay
          AND (ls.NgayKetThuc IS NULL OR ls.NgayKetThuc >= @HomNay)
          AND cn.TrangThai = N'Đang hoạt động')
        THROW 50018, N'Nhân viên lập hóa đơn không hợp lệ.', 1;

    -- Bước 6: Khai báo bảng giá tạm và các biến điều khiển vòng lặp thử lại
    DECLARE @Gia TABLE (STT SMALLINT PRIMARY KEY, MaSP INT, MaGoi INT,
                        SoLuong INT, DonGia DECIMAL(18,0));
    DECLARE @Thu INT = 0, @HV INT, @TaoMoi BIT, @TyLe DECIMAL(4,3),
            @MaSP INT, @SL INT, @STT SMALLINT, @MaGoiDM INT,
            @SoDiem INT, @HangMoi INT;

    -- Bước 7: Vòng lặp thử lại tối đa 3 lần khi gặp deadlock
    WHILE @Thu < 3
    BEGIN
        BEGIN TRY
            -- Bước 7.1: Đặt lại biến trạng thái từ tham số đầu vào (hồ sơ mới đã rollback nếu thử lại)
            SELECT @HV = @MaHV, @MaHD = NULL, @MaSP = NULL, @STT = NULL;
            DELETE @Gia;

            -- Bước 7.2: Mở transaction cho toàn bộ luồng thanh toán
            BEGIN TRAN;

            -- Bước 7.3: Khóa HoiVien (UPDLOCK, HOLDLOCK) hoặc gọi usp_DangKy_HV đăng ký khách mua gói
            IF @HV IS NOT NULL
            BEGIN
                IF NOT EXISTS (SELECT 1 FROM dbo.HoiVien WITH (UPDLOCK, HOLDLOCK) WHERE MaHV = @HV)
                    THROW 50017, N'Hội viên không tồn tại.', 1;
            END
            ELSE IF @CCCD IS NOT NULL AND @SDTHV IS NOT NULL
                 AND EXISTS (SELECT 1 FROM @Dong WHERE MaGoi IS NOT NULL)
                EXEC dbo.usp_DangKy_HV @HoTenHV, @GioiTinh, @NgaySinh, @CCCD, @SDTHV, @Email,
                     @HomNay, @HV OUTPUT, @TaoMoi OUTPUT, @Now;

            -- Bước 7.4: Lấy đơn giá từ SanPham / GoiDichVu vào bảng @Gia
            INSERT @Gia (STT, MaSP, MaGoi, SoLuong, DonGia)
            SELECT d.STT, d.MaSP, d.MaGoi, d.SoLuong, ISNULL(s.GiaBan, g.GiaBan)
            FROM @Dong AS d
            LEFT JOIN dbo.SanPham AS s ON s.MaSP = d.MaSP
            LEFT JOIN dbo.GoiDichVu AS g ON g.MaGoi = d.MaGoi
            WHERE ISNULL(s.GiaBan, g.GiaBan) IS NOT NULL;

            -- Bước 7.5: Validate tất cả dòng đều tìm thấy sản phẩm/gói (lỗi 50017)
            IF @@ROWCOUNT <> (SELECT COUNT(*) FROM @Dong)
                THROW 50017, N'Sản phẩm hoặc gói không tồn tại.', 1;

            -- Bước 7.6: Gọi Function dbo.fn_TraHang_TyLeGiam và tính tiền hàng, giảm giá, thành tiền
            SELECT @TyLe = TyLeGiamGia FROM dbo.fn_TraHang_TyLeGiam(@HV);
            SELECT @TongTienHang = SUM(SoLuong * DonGia) FROM @Gia;
            SET @GiamGia = ROUND(@TongTienHang * @TyLe, 0);
            SET @SoTienThanhToan = @TongTienHang - @GiamGia;

            -- Bước 7.7: INSERT HoaDon và các bảng chi tiết (ChiTietHoaDon, ChiTietHoaDonSP, ChiTietHoaDonGoi)
            INSERT dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
            VALUES (@HomNay, @MaNVLap, @HV, @MaCN, @GiamGia, @HinhThucThanhToan);
            SET @MaHD = SCOPE_IDENTITY();

            INSERT dbo.ChiTietHoaDon (MaHD, STT, DonGia, SoLuong, ThoiGianLap)
            SELECT @MaHD, STT, DonGia, SoLuong, @Now FROM @Gia;
            INSERT dbo.ChiTietHoaDonSP (MaHD, STT, MaSP)
            SELECT @MaHD, STT, MaSP FROM @Gia WHERE MaSP IS NOT NULL;
            INSERT dbo.ChiTietHoaDonGoi (MaHD, STT, MaGoi)
            SELECT @MaHD, STT, MaGoi FROM @Gia WHERE MaGoi IS NOT NULL;

            -- Bước 7.8: Vòng lặp trừ TonKho theo MaSP tăng dần (thứ tự khóa cố định; thiếu tồn → lỗi 50006)
            WHILE 1 = 1
            BEGIN
                SELECT TOP (1) @MaSP = MaSP, @SL = SUM(SoLuong)
                FROM @Gia
                WHERE MaSP IS NOT NULL AND (@MaSP IS NULL OR MaSP > @MaSP)
                GROUP BY MaSP ORDER BY MaSP;
                IF @@ROWCOUNT = 0 BREAK;

                UPDATE dbo.TonKho SET SoLuongTon = SoLuongTon - @SL
                WHERE MaSP = @MaSP AND MaCN = @MaCN AND SoLuongTon >= @SL;
                IF @@ROWCOUNT = 0 THROW 50006, N'Tồn kho không đủ.', 1;
            END;

            -- Bước 7.9: Vòng lặp gọi usp_Tao_GoiDaMua cho từng dòng gói theo STT tăng dần
            WHILE 1 = 1
            BEGIN
                SELECT TOP (1) @STT = STT FROM @Gia
                WHERE MaGoi IS NOT NULL AND (@STT IS NULL OR STT > @STT)
                ORDER BY STT;
                IF @@ROWCOUNT = 0 BREAK;
                EXEC dbo.usp_Tao_GoiDaMua @MaHD, @STT, @MaGoiDM OUTPUT;
            END;

            -- Bước 7.10: Gọi usp_Loyalty_GhiDiem nếu hóa đơn có hội viên
            IF @HV IS NOT NULL
                EXEC dbo.usp_Loyalty_GhiDiem @MaHD, @HV, @TongTienHang, @HomNay,
                     @SoDiem OUTPUT, @HangMoi OUTPUT, @Now;

            -- Bước 7.11: Commit transaction và thoát thành công
            COMMIT;
            RETURN 0;
        END TRY
        BEGIN CATCH
            -- Bước 7.12: Rollback transaction khi có lỗi
            IF @@TRANCOUNT > 0 ROLLBACK;

            -- Bước 7.13: Xử lý deadlock (1205): thử lại tối đa 3 lần, chờ 50 ms; lỗi khác ném lại
            IF ERROR_NUMBER() = 1205 AND @Thu < 2
            BEGIN
                SET @Thu += 1;
                WAITFOR DELAY '00:00:00.050';
                CONTINUE;
            END;
            THROW;
        END CATCH;
    END;
END;
GO
