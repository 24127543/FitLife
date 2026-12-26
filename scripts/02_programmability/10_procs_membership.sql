-- OWNER: Thien
/*********************************************************************************
 * File:      10_procs_membership.sql
 * Loại:      Stored Procedure (5 đối tượng: usp_DangKy_HV, usp_Tao_GoiDaMua,
 *            usp_Loyalty_GhiDiem, usp_Job_HetHanGoi, usp_Job_HetHanDiem;
 *            nguồn: docs/FitLife_SQL_M2.md mục 2 và mục 4)
 * Schema:    dbo
 * Tác dụng:  Đăng ký hội viên, sinh gói đã mua, ghi điểm/xét hạng và job hết hạn gói/điểm.
 * Input:     Xem khai báo tham số của từng đối tượng bên dưới
 * Output:    Xem tham số OUTPUT của từng đối tượng bên dưới
 * Ghi chú:   3 procedure con KHÔNG tự BEGIN/COMMIT, ném lỗi 50010 nếu @@TRANCOUNT = 0.
 *            Mã lỗi: 50004, 50010, 50014, 50017, 50019 (trigger liên quan).
 *            Gọi bởi dbo.usp_ThanhToan_HoaDon trong 20_procs_sales.sql.
 *********************************************************************************/

USE FitLifeHub;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================
-- Đối tượng: dbo.usp_DangKy_HV
-- Mục đích: Đăng ký hội viên, kiểm tra trùng SĐT/CCCD, tạo hạng Silver mặc định.
-- Input:     @HoTenHV NVARCHAR(100), @GioiTinh NVARCHAR(4), @NgaySinh DATE,
--            @CCCD VARCHAR(12), @SDTHV VARCHAR(10), @Email VARCHAR(100),
--            @NgayDangKy DATE, @Now DATETIME2(3)
-- Output:    @MaHV INT (mã hội viên), @TaoMoi BIT (1 = mới tạo, 0 = người cũ)
-- Ghi chú:   Procedure con, KHÔNG tự BEGIN/COMMIT. Ném lỗi 50010 nếu @@TRANCOUNT = 0.
--            Khóa UPDLOCK/HOLDLOCK trên HoiVien; lỗi 50014 nếu SĐT/CCCD trùng người khác,
--            50017 nếu chưa cấu hình hạng Silver (DiemToiThieu = 0) trong HangThanhVien.
--            Được gọi bởi dbo.usp_ThanhToan_HoaDon.
-- ============================================
CREATE OR ALTER PROCEDURE dbo.usp_DangKy_HV
    @HoTenHV NVARCHAR(100), @GioiTinh NVARCHAR(4), @NgaySinh DATE,
    @CCCD VARCHAR(12), @SDTHV VARCHAR(10), @Email VARCHAR(100) = NULL,
    @NgayDangKy DATE, @MaHV INT OUTPUT, @TaoMoi BIT OUTPUT, @Now DATETIME2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- Bước 1: Kiểm tra đang chạy trong transaction của SP gọi (không tự BEGIN/COMMIT)
    IF @@TRANCOUNT = 0 THROW 50010, N'Thủ tục này phải chạy trong transaction của SP gọi.', 1;
    SET @Now = ISNULL(@Now, SYSDATETIME());

    -- Bước 2: Khóa và tra cứu hội viên theo SĐT và CCCD (UPDLOCK, HOLDLOCK)
    DECLARE @TheoSDT INT, @TheoCCCD INT;
    SELECT @TheoSDT  = MaHV FROM dbo.HoiVien WITH (UPDLOCK, HOLDLOCK) WHERE SDTHV = @SDTHV;
    SELECT @TheoCCCD = MaHV FROM dbo.HoiVien WITH (UPDLOCK, HOLDLOCK) WHERE CCCD = @CCCD;

    -- Bước 3: Nếu SĐT và CCCD đều trỏ về cùng một hồ sơ → trả mã người cũ, không tạo mới
    IF @TheoSDT = @TheoCCCD
    BEGIN
        SELECT @MaHV = @TheoSDT, @TaoMoi = 0;
        RETURN;
    END;

    -- Bước 4: Validate trùng dữ liệu: SĐT hoặc CCCD thuộc người khác → ném lỗi 50014
    IF @TheoSDT IS NOT NULL OR @TheoCCCD IS NOT NULL
        THROW 50014, N'SĐT hoặc CCCD trùng với hồ sơ của người khác.', 1;

    -- Bước 5: INSERT hồ sơ HoiVien mới với DiemTichLuy = 0, lấy mã vừa tạo
    INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, Email, NgayDangKy, DiemTichLuy)
    VALUES (@HoTenHV, @GioiTinh, @NgaySinh, @CCCD, @SDTHV, @Email, @NgayDangKy, 0);
    SELECT @MaHV = SCOPE_IDENTITY(), @TaoMoi = 1;

    -- Bước 6: INSERT lịch sử hạng Silver (ngưỡng DiemToiThieu = 0); thiếu cấu hình → lỗi 50017
    INSERT dbo.LichSuHang (MaHV, ThoiDiemHieuLuc, MaHang)
    SELECT @MaHV, @Now, MaHang FROM dbo.HangThanhVien WHERE DiemToiThieu = 0;
    IF @@ROWCOUNT = 0 THROW 50017, N'Chưa cấu hình hạng Silver (ngưỡng 0).', 1;
END;
GO

-- ============================================
-- Đối tượng: dbo.usp_Tao_GoiDaMua
-- Mục đích: Kiểm tra điều kiện chi nhánh/tiện ích rồi tạo bản ghi gói đã mua (RB-39, RB-43, RB-45).
-- Input:     @MaHD INT (mã hóa đơn), @STT SMALLINT (số thứ tự dòng gói trong hóa đơn)
-- Output:    @MaGoiDM INT (mã gói đã mua vừa tạo)
-- Ghi chú:   Procedure con, KHÔNG tự BEGIN/COMMIT. Ném lỗi 50010 nếu @@TRANCOUNT = 0.
--            Dùng HOLDLOCK khi đọc GoiDichVu; gọi dbo.fn_TienIchChoLoaiGoi để đối chiếu tiện ích.
--            Lỗi 50017 nếu dòng gói/hóa đơn thiếu hội viên; 50004 nếu chi nhánh không hoạt động
--            hoặc thiếu tiện ích khớp.
-- ============================================
CREATE OR ALTER PROCEDURE dbo.usp_Tao_GoiDaMua
    @MaHD INT, @STT SMALLINT, @MaGoiDM INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    -- Bước 1: Kiểm tra đang chạy trong transaction của SP gọi (không tự BEGIN/COMMIT)
    IF @@TRANCOUNT = 0 THROW 50010, N'Thủ tục này phải chạy trong transaction của SP gọi.', 1;

    DECLARE @MaHV INT, @MaCN INT, @NgayLap DATE, @MaGoi INT,
            @LoaiGoi NVARCHAR(10), @ThoiHan TINYINT;

    -- Bước 2: Đọc hóa đơn, dòng gói và danh mục gói (HOLDLOCK trên GoiDichVu)
    SELECT @MaHV = h.MaHV, @MaCN = h.MaCN, @NgayLap = h.NgayLap, @MaGoi = c.MaGoi,
           @LoaiGoi = g.LoaiGoi, @ThoiHan = g.ThoiHan
    FROM dbo.HoaDon AS h
    JOIN dbo.ChiTietHoaDonGoi AS c ON c.MaHD = h.MaHD
    JOIN dbo.GoiDichVu AS g WITH (HOLDLOCK) ON g.MaGoi = c.MaGoi
    WHERE h.MaHD = @MaHD AND c.STT = @STT;

    -- Bước 3: Validate dòng gói tồn tại và hóa đơn có hội viên (lỗi 50017)
    IF @MaGoi IS NULL OR @MaHV IS NULL
        THROW 50017, N'Dòng gói không tồn tại hoặc hóa đơn thiếu hội viên.', 1;

    -- Bước 4: Gọi Function dbo.fn_TienIchChoLoaiGoi và kiểm tra chi nhánh hoạt động + có tiện ích (lỗi 50004)
    IF NOT EXISTS (
        SELECT 1
        FROM dbo.ChiNhanh AS cn
        JOIN dbo.ChiNhanh_TienIch AS ct ON ct.MaCN = cn.MaCN
        JOIN dbo.TienIch AS t ON t.MaTI = ct.MaTI
        WHERE cn.MaCN = @MaCN AND cn.TrangThai = N'Đang hoạt động'
          AND t.TenTI = dbo.fn_TienIchChoLoaiGoi(@LoaiGoi))
        THROW 50004, N'Chi nhánh không hoạt động hoặc thiếu tiện ích khớp.', 1;

    -- Bước 5: INSERT GoiDaMua với NgayBatDau = NgayLap, NgayHetHan = NgayLap + @ThoiHan tháng
    INSERT dbo.GoiDaMua (NgayBatDau, NgayHetHan, TrangThai, MaHV, MaGoi, MaHD, STT)
    VALUES (@NgayLap, DATEADD(MONTH, @ThoiHan, @NgayLap), N'Còn hiệu lực',
            @MaHV, @MaGoi, @MaHD, @STT);
    SET @MaGoiDM = SCOPE_IDENTITY();
END;
GO

-- ============================================
-- Đối tượng: dbo.usp_Loyalty_GhiDiem
-- Mục đích: Cộng điểm tích lũy theo hóa đơn và ghi lịch sử nâng hạng nếu đạt ngưỡng cao hơn (KB-03).
-- Input:     @MaHD INT (mã hóa đơn), @MaHV INT (mã hội viên),
--            @TongTienHang DECIMAL(18,0) (tổng tiền hàng trước giảm giá),
--            @NgayLap DATE (ngày lập hóa đơn), @Now DATETIME2(3) (thời điểm xét hạng)
-- Output:    @SoDiem INT (số điểm vừa ghi), @HangMoi INT (mã hạng mới, NULL nếu không đổi)
-- Ghi chú:   Procedure con, KHÔNG tự BEGIN/COMMIT. Ném lỗi 50010 nếu @@TRANCOUNT = 0.
--            Khóa HoiVien (UPDLOCK, HOLDLOCK); điểm = FLOOR(TongTienHang / 100000),
--            bằng 0 thì thoát ngay. Chỉ nâng hạng, không hạ hạng; đẩy @Now lên 1 ms nếu
--            trùng ThoiDiemHieuLuc cuối để tránh trùng PK LichSuHang.
--            Phụ thuộc: trg_LichSuDiem_BaoVe, trg_LichSuHang_BaoVe (90_triggers.sql).
--            Cần xác nhận: @Ung INT nhận MaHang CHAR(3) từ HangThanhVien → lỗi chuyển đổi 245
--            khi có nâng hạng; mã gốc giữ nguyên, test ghi nhận ở 04_tests/10_test_membership.sql (P6).
-- ============================================
CREATE OR ALTER PROCEDURE dbo.usp_Loyalty_GhiDiem
    @MaHD INT, @MaHV INT, @TongTienHang DECIMAL(18,0), @NgayLap DATE,
    @SoDiem INT OUTPUT, @HangMoi INT OUTPUT, @Now DATETIME2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- Bước 1: Kiểm tra đang chạy trong transaction của SP gọi (không tự BEGIN/COMMIT)
    IF @@TRANCOUNT = 0 THROW 50010, N'Thủ tục này phải chạy trong transaction của SP gọi.', 1;
    SET @Now = ISNULL(@Now, SYSDATETIME());
    SET @HangMoi = NULL;

    -- Bước 2: Tính điểm = phần nguyên của TongTienHang / 100.000; không đạt 1 điểm thì thoát
    SET @SoDiem = FLOOR(@TongTienHang / 100000);
    IF @SoDiem <= 0 RETURN;

    -- Bước 3: Khóa dòng hội viên (UPDLOCK, HOLDLOCK) để đọc/cập nhật điểm an toàn
    DECLARE @Diem INT;
    SELECT @Diem = DiemTichLuy FROM dbo.HoiVien WITH (UPDLOCK, HOLDLOCK) WHERE MaHV = @MaHV;

    -- Bước 4: INSERT sổ điểm với TrangThaiXet = N'Còn hạn'
    INSERT dbo.LichSuDiem (MaHD, MaHV, ThoiDiem, SoDiem, TrangThaiXet)
    VALUES (@MaHD, @MaHV, @NgayLap, @SoDiem, N'Còn hạn');

    -- Bước 5: UPDATE cộng điểm vào DiemTichLuy và lấy lại giá trị mới
    UPDATE dbo.HoiVien
    SET @Diem = DiemTichLuy = DiemTichLuy + @SoDiem
    WHERE MaHV = @MaHV;

    -- Bước 6: Đọc ngưỡng hạng hiện tại (lịch sử hạng gần nhất) và hạng ứng viên theo @Diem
    DECLARE @NguongCu INT, @LanCuoi DATETIME2(3), @Ung INT, @NguongMoi INT;
    SELECT TOP (1) @NguongCu = h.DiemToiThieu, @LanCuoi = l.ThoiDiemHieuLuc
    FROM dbo.LichSuHang AS l
    JOIN dbo.HangThanhVien AS h ON h.MaHang = l.MaHang
    WHERE l.MaHV = @MaHV
    ORDER BY l.ThoiDiemHieuLuc DESC;

    SELECT TOP (1) @Ung = MaHang, @NguongMoi = DiemToiThieu
    FROM dbo.HangThanhVien
    WHERE DiemToiThieu <= @Diem
    ORDER BY DiemToiThieu DESC;

    -- Bước 7: Nếu ngưỡng mới cao hơn ngưỡng cũ → INSERT LichSuHang (chỉ nâng hạng)
    IF @NguongMoi > @NguongCu
    BEGIN
        -- Tránh trùng PK khi đăng ký và nâng hạng rơi vào cùng 1 ms
        IF @Now <= @LanCuoi SET @Now = DATEADD(MILLISECOND, 1, @LanCuoi);
        INSERT dbo.LichSuHang (MaHV, ThoiDiemHieuLuc, MaHang) VALUES (@MaHV, @Now, @Ung);
        SET @HangMoi = @Ung;
    END;
END;
GO

-- ============================================
-- Đối tượng: dbo.usp_Job_HetHanGoi
-- Mục đích: Cập nhật trạng thái Hết hạn cho gói đã mua có NgayHetHan nhỏ hơn hôm nay (00:00:01).
-- Input:     @Now DATETIME2(3) (thời điểm chạy job, NULL = SYSDATETIME())
-- Output:    Không có
-- Ghi chú:   SET XACT_ABORT ON; không tự BEGIN/COMMIT (một lệnh UPDATE đơn lẻ).
--            Chạy lại nhiều lần vẫn đúng (idempotent).
--            Phụ thuộc: IX_GoiDaMua_Cong, trg_GoiDaMua_BaoVe (chỉ cho phép đổi TrangThai).
-- ============================================
CREATE OR ALTER PROCEDURE dbo.usp_Job_HetHanGoi @Now DATETIME2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;

    -- Bước 1: Xác định ngày hiện tại từ @Now hoặc SYSDATETIME()
    DECLARE @HomNay DATE = CAST(ISNULL(@Now, SYSDATETIME()) AS DATE);

    -- Bước 2: UPDATE trạng thái các gói Còn hiệu lực đã quá NgayHetHan
    UPDATE dbo.GoiDaMua SET TrangThai = N'Hết hạn'
    WHERE TrangThai = N'Còn hiệu lực' AND NgayHetHan < @HomNay;
END;
GO

-- ============================================
-- Đối tượng: dbo.usp_Job_HetHanDiem
-- Mục đích: Chuyển điểm quá 12 tháng sang Hết hạn, cập nhật DiemTichLuy và lịch sử hạng (00:10).
-- Input:     @Now DATETIME2(3) (thời điểm chạy job, NULL = SYSDATETIME())
-- Output:    Không có
-- Ghi chú:   SET XACT_ABORT ON; tự BEGIN TRAN / COMMIT toàn bộ luồng; chạy lại không trừ hai lần.
--            Khóa HoiVien (UPDLOCK, HOLDLOCK) theo cùng thứ tự với luồng thanh toán để tránh deadlock.
--            Phụ thuộc: trg_LichSuDiem_BaoVe (cho phép đổi Còn hạn → Hết hạn),
--            trg_LichSuHang_BaoVe (LichSuHang chỉ thêm).
--            Cần xác nhận: thời điểm @Now dùng cho LichSuHang không được đẩy lên khi trùng
--            ThoiDiemHieuLuc cũ (khác với usp_Loyalty_GhiDiem), mã gốc giữ nguyên.
-- ============================================
CREATE OR ALTER PROCEDURE dbo.usp_Job_HetHanDiem @Now DATETIME2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @Now = ISNULL(@Now, SYSDATETIME());

    -- Bước 1: Tính mốc 12 tháng trước ngày chạy job và khai báo bảng tạm
    DECLARE @Moc DATE = DATEADD(MONTH, -12, CAST(@Now AS DATE));
    DECLARE @HV TABLE (MaHV INT PRIMARY KEY);
    DECLARE @Tru TABLE (MaHV INT, SoDiem INT);
    DECLARE @Khoa INT;

    -- Bước 2: Mở transaction cho toàn bộ luồng hết hạn điểm
    BEGIN TRAN;

    -- Bước 3: Lấy danh sách hội viên có điểm còn hạn cũ hơn mốc 12 tháng
    INSERT @HV SELECT DISTINCT MaHV FROM dbo.LichSuDiem
    WHERE TrangThaiXet = N'Còn hạn' AND ThoiDiem < @Moc;

    -- Bước 4: Khóa hội viên trước, cùng thứ tự với luồng thanh toán (@Khoa chỉ dùng để giữ khóa)
    SELECT @Khoa = COUNT(*) FROM dbo.HoiVien AS h WITH (UPDLOCK, HOLDLOCK)
    WHERE h.MaHV IN (SELECT MaHV FROM @HV);

    -- Bước 5: UPDATE LichSuDiem sang Hết hạn, OUTPUT số điểm bị trừ vào @Tru
    UPDATE d SET TrangThaiXet = N'Hết hạn'
    OUTPUT inserted.MaHV, inserted.SoDiem INTO @Tru
    FROM dbo.LichSuDiem AS d
    WHERE d.TrangThaiXet = N'Còn hạn' AND d.ThoiDiem < @Moc
      AND d.MaHV IN (SELECT MaHV FROM @HV);

    -- Bước 6: UPDATE trừ tổng điểm hết hạn khỏi DiemTichLuy của từng hội viên
    UPDATE h SET DiemTichLuy = h.DiemTichLuy - t.Tong
    FROM dbo.HoiVien AS h
    JOIN (SELECT MaHV, SUM(SoDiem) AS Tong FROM @Tru GROUP BY MaHV) AS t ON t.MaHV = h.MaHV;

    -- Bước 7: INSERT LichSuHang ghi hạ hạng cho hội viên có ngưỡng mới thấp hơn ngưỡng cũ
    INSERT dbo.LichSuHang (MaHV, ThoiDiemHieuLuc, MaHang)
    SELECT h.MaHV, @Now, moi.MaHang
    FROM dbo.HoiVien AS h
    JOIN @HV AS x ON x.MaHV = h.MaHV
    CROSS APPLY (SELECT TOP (1) MaHang, DiemToiThieu FROM dbo.HangThanhVien
                 WHERE DiemToiThieu <= h.DiemTichLuy ORDER BY DiemToiThieu DESC) AS moi
    CROSS APPLY (SELECT TOP (1) v.DiemToiThieu FROM dbo.LichSuHang AS l
                 JOIN dbo.HangThanhVien AS v ON v.MaHang = l.MaHang
                 WHERE l.MaHV = h.MaHV ORDER BY l.ThoiDiemHieuLuc DESC) AS cu
    WHERE moi.DiemToiThieu < cu.DiemToiThieu;

    -- Bước 8: Commit transaction
    COMMIT;
END;
GO
