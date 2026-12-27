-- OWNER: Tony
/*********************************************************************************
 * File:      40_procs_checkin_report.sql
 * Loại:      Stored Procedure (Module 3 — Check-in & Lịch PT, theo Báo cáo GĐ2)
 * Schema:    dbo
 * Tác dụng:  Cài đặt các thủ tục nghiệp vụ KB-05, KB-06, KB-07 (DM-05..DM-08)
 *            và truy vấn kiểm chứng phân vùng KT-01 / chống trùng lịch KT-05:
 *              - dbo.sp_GhiNhanCheckInOut      (DM-05, KB-05, KT-01)
 *              - dbo.sp_DatLichPT              (DM-06, KB-06, KT-05)
 *              - dbo.sp_HuyDoiLichPT           (DM-07, KB-07, KT-05)
 *              - dbo.sp_HoanThanhDanhGiaPT     (DM-08, KB-07)
 *              - dbo.sp_ThongKeCheckInTheoGio  (Báo cáo/kiểm chứng partition KT-01)
 *********************************************************************************/
USE FitLifeHub;
GO
SET NOCOUNT ON;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* =====================================================================
   1) dbo.sp_GhiNhanCheckInOut (DM-05 / KB-05 / KT-01)
      - Kiểm tra ChiNhanh đang hoạt động & ThietBi đang Hoạt động tại ChiNhanh.
      - Kiểm tra quyền vào cổng qua dbo.fn_CoGoiHieuLuc (IX_GoiDaMua_Cong).
      - Dùng IX_Filtered_CheckIn_MaHV_DangMo (WHERE ThoiGianRa IS NULL) + UPDLOCK, HOLDLOCK:
          + Quét lặp trong 60 giây -> bỏ qua (IGNORED).
          + Đang mở ở chi nhánh khác -> từ chối (50308).
          + Đang mở ở chính chi nhánh này -> Check-out.
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_GhiNhanCheckInOut
    @MaHV        INT,
    @MaCN        INT,
    @ThoiGian    DATETIME2(3) = NULL,
    @MaThietBi   VARCHAR(10)  = NULL,
    @LoaiThaoTac NVARCHAR(10) = N'AUTO',   -- 'AUTO' | 'IN' | 'OUT'
    @MaCheckIn   BIGINT       = NULL OUTPUT,
    @HanhDong    NVARCHAR(10) = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @ThoiGian = ISNULL(@ThoiGian, SYSDATETIME());
    SET @LoaiThaoTac = UPPER(LTRIM(RTRIM(ISNULL(@LoaiThaoTac, N'AUTO'))));

    IF @LoaiThaoTac NOT IN (N'AUTO', N'IN', N'OUT')
        THROW 50300, N'LoaiThaoTac không hợp lệ (chỉ nhận AUTO, IN, OUT).', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.HoiVien WHERE MaHV = @MaHV)
        THROW 50301, N'Không tìm thấy hội viên.', 1;

    DECLARE @TrangThaiCN NVARCHAR(20);
    SELECT @TrangThaiCN = TrangThai FROM dbo.ChiNhanh WHERE MaCN = @MaCN;
    IF @TrangThaiCN IS NULL
        THROW 50302, N'Không tìm thấy chi nhánh.', 1;
    IF @TrangThaiCN <> N'Đang hoạt động'
        THROW 50303, N'Chi nhánh hiện không hoạt động.', 1;

    IF @MaThietBi IS NULL OR LTRIM(RTRIM(@MaThietBi)) = ''
    BEGIN
        SELECT TOP (1) @MaThietBi = MaThietBi
        FROM dbo.ThietBi
        WHERE MaCN = @MaCN AND TrangThai = N'Hoạt động'
        ORDER BY MaThietBi;
    END;

    DECLARE @TrangThaiTB NVARCHAR(20);
    SELECT @TrangThaiTB = TrangThai
    FROM dbo.ThietBi
    WHERE MaThietBi = @MaThietBi AND MaCN = @MaCN;

    IF @TrangThaiTB IS NULL
        THROW 50309, N'Thiết bị không tồn tại hoặc không thuộc chi nhánh này.', 1;
    IF @TrangThaiTB <> N'Hoạt động'
        THROW 50309, N'Thiết bị hiện không ở trạng thái Hoạt động.', 1;

    DECLARE @OpenCheckIn BIGINT = NULL;
    DECLARE @OpenVao DATETIME2(3) = NULL;
    DECLARE @OpenMaCN INT = NULL;
    DECLARE @OpenTB VARCHAR(10) = NULL;

    BEGIN TRY
        BEGIN TRAN;

        SELECT TOP (1)
            @OpenCheckIn = MaCheckIn,
            @OpenVao     = ThoiGianVao,
            @OpenMaCN    = MaCN,
            @OpenTB      = MaThietBi
        FROM dbo.CheckIn WITH (UPDLOCK, HOLDLOCK)
        WHERE MaHV = @MaHV
          AND ThoiGianRa IS NULL
        ORDER BY ThoiGianVao DESC;

        -- KB-05: Quét lặp trong vòng 1 phút thì bỏ qua
        IF @OpenCheckIn IS NOT NULL
           AND @LoaiThaoTac = N'AUTO'
           AND DATEDIFF(SECOND, @OpenVao, @ThoiGian) BETWEEN 0 AND 59
        BEGIN
            SET @MaCheckIn = @OpenCheckIn;
            SET @HanhDong  = N'IGNORED';
            COMMIT TRAN;

            SELECT MaCheckIn, MaHV, MaCN, MaThietBi, ThoiGianVao, ThoiGianRa, @HanhDong AS HanhDong
            FROM dbo.CheckIn
            WHERE MaCheckIn = @OpenCheckIn AND ThoiGianVao = @OpenVao;
            RETURN;
        END;

        IF @LoaiThaoTac = N'AUTO'
            SET @LoaiThaoTac = CASE WHEN @OpenCheckIn IS NOT NULL THEN N'OUT' ELSE N'IN' END;

        IF @LoaiThaoTac = N'IN'
        BEGIN
            IF @OpenCheckIn IS NOT NULL
                THROW 50304, N'Hội viên đang có lượt check-in chưa check-out.', 1;

            IF dbo.fn_CoGoiHieuLuc(@MaHV, CAST(@ThoiGian AS DATE)) = 0
                THROW 50305, N'Hội viên không có gói tập còn hiệu lực để vào cổng.', 1;

            INSERT INTO dbo.CheckIn (MaHV, MaCN, MaThietBi, ThoiGianVao, ThoiGianRa)
            VALUES (@MaHV, @MaCN, @MaThietBi, @ThoiGian, NULL);

            SET @MaCheckIn = SCOPE_IDENTITY();
            SET @HanhDong  = N'CHECKIN';

            COMMIT TRAN;

            SELECT @MaCheckIn AS MaCheckIn, @MaHV AS MaHV, @MaCN AS MaCN,
                   @MaThietBi AS MaThietBi, @ThoiGian AS ThoiGianVao,
                   CAST(NULL AS DATETIME2(3)) AS ThoiGianRa, @HanhDong AS HanhDong;
            RETURN;
        END;

        -- @LoaiThaoTac = 'OUT'
        IF @OpenCheckIn IS NULL
            THROW 50306, N'Không tìm thấy lượt check-in đang mở để check-out.', 1;

        IF @OpenMaCN <> @MaCN
            THROW 50308, N'KB-05: Hội viên đang có lượt check-in mở ở chi nhánh khác, vui lòng liên hệ lễ tân.', 1;

        IF @ThoiGian <= @OpenVao
            THROW 50307, N'Thời gian check-out phải lớn hơn thời gian check-in.', 1;

        UPDATE dbo.CheckIn
        SET ThoiGianRa = @ThoiGian
        WHERE MaCheckIn = @OpenCheckIn
          AND ThoiGianVao = @OpenVao;

        SET @MaCheckIn = @OpenCheckIn;
        SET @HanhDong  = N'CHECKOUT';

        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;

    SELECT MaCheckIn, MaHV, MaCN, MaThietBi, ThoiGianVao, ThoiGianRa, @HanhDong AS HanhDong
    FROM dbo.CheckIn
    WHERE MaCheckIn = @OpenCheckIn AND ThoiGianVao = @OpenVao;
END;
GO

/* =====================================================================
   2) dbo.sp_DatLichPT (DM-06 / KB-06 / KT-05)
      - Chống Overbooking bằng UPDLOCK + HOLDLOCK trên GoiDaMua & LichHenPT
        kết hợp UQ_LichHenPT_HLV_KhungGio và IX_LichHenPT_HLV_Gio / HV_Gio.
      - Kiểm tra HLV thuộc đúng chi nhánh tại ngày đặt (RB-21).
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_DatLichPT
    @MaGoiDM        INT,
    @MaHLV          INT,
    @MaCN           INT,
    @ThoiGianBatDau DATETIME2(3),
    @ThoiLuongPhut  SMALLINT = 60,
    @MaLichHen      BIGINT   = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @ThoiLuongPhut IS NULL OR @ThoiLuongPhut <= 0 OR @ThoiLuongPhut > 240
        THROW 50310, N'Thời lượng buổi PT phải trong khoảng 1..240 phút.', 1;

    DECLARE @ThoiGianKetThuc DATETIME2(3) = DATEADD(MINUTE, @ThoiLuongPhut, @ThoiGianBatDau);
    DECLARE @NgayTap DATE = CAST(@ThoiGianBatDau AS DATE);

    IF NOT EXISTS (SELECT 1 FROM dbo.HLV WHERE MaNV = @MaHLV)
        THROW 50311, N'Nhân viên được chọn không phải là HLV.', 1;

    DECLARE @TrangThaiCN NVARCHAR(20);
    SELECT @TrangThaiCN = TrangThai FROM dbo.ChiNhanh WHERE MaCN = @MaCN;
    IF @TrangThaiCN IS NULL OR @TrangThaiCN <> N'Đang hoạt động'
        THROW 50312, N'Chi nhánh không tồn tại hoặc đã ngừng hoạt động.', 1;

    IF dbo.fn_XacDinhChiNhanhTaiNgay(@MaHLV, @NgayTap) <> @MaCN
        THROW 50313, N'RB-21: HLV không công tác tại chi nhánh này vào ngày đặt lịch.', 1;

    BEGIN TRY
        BEGIN TRAN;

        DECLARE @MaHV INT, @MaGoi INT, @TrangThaiGoi NVARCHAR(12), @NgayHetHan DATE, @LoaiGoi NVARCHAR(10);
        SELECT @MaHV = dm.MaHV, @MaGoi = dm.MaGoi, @TrangThaiGoi = dm.TrangThai,
               @NgayHetHan = dm.NgayHetHan, @LoaiGoi = g.LoaiGoi
        FROM dbo.GoiDaMua AS dm WITH (UPDLOCK, HOLDLOCK)
        JOIN dbo.GoiDichVu AS g ON g.MaGoi = dm.MaGoi
        WHERE dm.MaGoiDM = @MaGoiDM;

        IF @MaGoi IS NULL
            THROW 50314, N'Không tìm thấy gói đã mua.', 1;
        IF @LoaiGoi <> N'PT 1-1'
            THROW 50315, N'Chỉ gói PT 1-1 mới được đặt lịch huấn luyện viên.', 1;
        IF @TrangThaiGoi <> N'Còn hiệu lực' OR @NgayHetHan < @NgayTap
            THROW 50316, N'Gói PT đã hết hạn hoặc không còn hiệu lực tại ngày đặt.', 1;

        DECLARE @SoBuoiCoTheDat INT = 0;
        SELECT @SoBuoiCoTheDat = SoBuoiCoTheDat FROM dbo.fn_SoBuoiPTConLai(@MaGoiDM);
        IF ISNULL(@SoBuoiCoTheDat, 0) <= 0
            THROW 50317, N'Gói PT đã hết số buổi có thể đặt.', 1;

        -- KT-05: Chống trùng lịch HLV (UPDLOCK, HOLDLOCK)
        IF EXISTS (
            SELECT 1
            FROM dbo.LichHenPT WITH (UPDLOCK, HOLDLOCK)
            WHERE MaHLV = @MaHLV
              AND TrangThai = N'Đã đặt'
              AND ThoiGianBatDau < @ThoiGianKetThuc
              AND ISNULL(ThoiGianKetThuc, DATEADD(MINUTE, 60, ThoiGianBatDau)) > @ThoiGianBatDau
        )
            THROW 50318, N'KT-05: HLV đã có lịch đặt trùng khung giờ này.', 1;

        -- RB-73: Chống trùng lịch cho chính hội viên
        IF EXISTS (
            SELECT 1
            FROM dbo.LichHenPT WITH (UPDLOCK, HOLDLOCK)
            WHERE MaHV = @MaHV
              AND TrangThai = N'Đã đặt'
              AND ThoiGianBatDau < @ThoiGianKetThuc
              AND ISNULL(ThoiGianKetThuc, DATEADD(MINUTE, 60, ThoiGianBatDau)) > @ThoiGianBatDau
        )
            THROW 50319, N'Hội viên đã có lịch PT khác trùng khung giờ này.', 1;

        INSERT INTO dbo.LichHenPT (MaHV, MaGoiDM, MaHLV, MaCN, ThoiGianBatDau, ThoiGianKetThuc, TrangThai)
        VALUES (@MaHV, @MaGoiDM, @MaHLV, @MaCN, @ThoiGianBatDau, @ThoiGianKetThuc, N'Đã đặt');

        SET @MaLichHen = SCOPE_IDENTITY();
        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;

    SELECT lh.MaLichHen, lh.MaHV, lh.MaGoiDM, lh.MaHLV, nv.HoTen AS TenHLV,
           lh.MaCN, cn.TenCN, lh.ThoiGianBatDau, lh.ThoiGianKetThuc, lh.TrangThai
    FROM dbo.LichHenPT AS lh
    LEFT JOIN dbo.NhanVien AS nv ON nv.MaNV = lh.MaHLV
    LEFT JOIN dbo.ChiNhanh AS cn ON cn.MaCN = lh.MaCN
    WHERE lh.MaLichHen = @MaLichHen;
END;
GO

/* =====================================================================
   3) dbo.sp_HuyDoiLichPT (DM-07 / KB-07 / KT-05)
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HuyDoiLichPT
    @MaLichHen         BIGINT,
    @HanhDong          NVARCHAR(10),          -- 'HUY' | 'DOI'
    @ThoiGianBatDauMoi DATETIME2(3) = NULL,
    @MaHLVMoi          INT          = NULL,
    @MaCNMoi           INT          = NULL,
    @ThoiLuongPhut     SMALLINT     = 60
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @HanhDong = UPPER(LTRIM(RTRIM(ISNULL(@HanhDong, N''))));
    IF @HanhDong NOT IN (N'HUY', N'DOI')
        THROW 50320, N'HanhDong phải là HUY hoặc DOI.', 1;

    BEGIN TRY
        BEGIN TRAN;

        DECLARE @MaHV INT, @MaGoiDM INT, @MaHLVCu INT, @MaCNCu INT, @TrangThaiCu NVARCHAR(20);
        SELECT @MaHV = MaHV, @MaGoiDM = MaGoiDM, @MaHLVCu = MaHLV, @MaCNCu = MaCN, @TrangThaiCu = TrangThai
        FROM dbo.LichHenPT WITH (UPDLOCK, HOLDLOCK)
        WHERE MaLichHen = @MaLichHen;

        IF @MaGoiDM IS NULL
            THROW 50321, N'Không tìm thấy lịch hẹn PT.', 1;
        IF @TrangThaiCu <> N'Đã đặt'
            THROW 50322, N'Chỉ được hủy hoặc đổi lịch đang ở trạng thái Đã đặt.', 1;

        IF @HanhDong = N'HUY'
        BEGIN
            UPDATE dbo.LichHenPT
            SET TrangThai = N'Hủy'
            WHERE MaLichHen = @MaLichHen;

            COMMIT TRAN;

            SELECT MaLichHen, MaHV, MaGoiDM, MaHLV, MaCN, ThoiGianBatDau, ThoiGianKetThuc, TrangThai
            FROM dbo.LichHenPT WHERE MaLichHen = @MaLichHen;
            RETURN;
        END;

        IF @ThoiGianBatDauMoi IS NULL
            THROW 50323, N'Khi đổi lịch cần cung cấp ThoiGianBatDauMoi.', 1;
        IF @ThoiLuongPhut IS NULL OR @ThoiLuongPhut <= 0 OR @ThoiLuongPhut > 240
            THROW 50310, N'Thời lượng buổi PT phải trong khoảng 1..240 phút.', 1;

        DECLARE @HLVDich INT = ISNULL(@MaHLVMoi, @MaHLVCu);
        DECLARE @CNDich  INT = ISNULL(@MaCNMoi, @MaCNCu);
        DECLARE @ThoiGianKetThucMoi DATETIME2(3) = DATEADD(MINUTE, @ThoiLuongPhut, @ThoiGianBatDauMoi);

        IF NOT EXISTS (SELECT 1 FROM dbo.HLV WHERE MaNV = @HLVDich)
            THROW 50311, N'Nhân viên được chọn không phải là HLV.', 1;

        IF dbo.fn_XacDinhChiNhanhTaiNgay(@HLVDich, CAST(@ThoiGianBatDauMoi AS DATE)) <> @CNDich
            THROW 50313, N'RB-21: HLV không công tác tại chi nhánh này vào ngày đổi lịch.', 1;

        IF EXISTS (
            SELECT 1
            FROM dbo.LichHenPT WITH (UPDLOCK, HOLDLOCK)
            WHERE MaHLV = @HLVDich
              AND MaLichHen <> @MaLichHen
              AND TrangThai = N'Đã đặt'
              AND ThoiGianBatDau < @ThoiGianKetThucMoi
              AND ISNULL(ThoiGianKetThuc, DATEADD(MINUTE, 60, ThoiGianBatDau)) > @ThoiGianBatDauMoi
        )
            THROW 50318, N'KT-05: HLV đã có lịch đặt trùng khung giờ mới.', 1;

        IF @MaHV IS NOT NULL AND EXISTS (
            SELECT 1
            FROM dbo.LichHenPT WITH (UPDLOCK, HOLDLOCK)
            WHERE MaHV = @MaHV
              AND MaLichHen <> @MaLichHen
              AND TrangThai = N'Đã đặt'
              AND ThoiGianBatDau < @ThoiGianKetThucMoi
              AND ISNULL(ThoiGianKetThuc, DATEADD(MINUTE, 60, ThoiGianBatDau)) > @ThoiGianBatDauMoi
        )
            THROW 50319, N'Hội viên đã có lịch PT khác trùng khung giờ mới.', 1;

        UPDATE dbo.LichHenPT
        SET MaHLV = @HLVDich,
            MaCN  = @CNDich,
            ThoiGianBatDau  = @ThoiGianBatDauMoi,
            ThoiGianKetThuc = @ThoiGianKetThucMoi
        WHERE MaLichHen = @MaLichHen;

        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;

    SELECT lh.MaLichHen, lh.MaHV, lh.MaGoiDM, lh.MaHLV, nv.HoTen AS TenHLV,
           lh.MaCN, cn.TenCN, lh.ThoiGianBatDau, lh.ThoiGianKetThuc, lh.TrangThai
    FROM dbo.LichHenPT AS lh
    LEFT JOIN dbo.NhanVien AS nv ON nv.MaNV = lh.MaHLV
    LEFT JOIN dbo.ChiNhanh AS cn ON cn.MaCN = lh.MaCN
    WHERE lh.MaLichHen = @MaLichHen;
END;
GO

/* =====================================================================
   4) dbo.sp_HoanThanhDanhGiaPT (DM-08 / KB-07)
      - Xác nhận hoàn thành buổi tập PT và ghi đánh giá vào dbo.DanhGiaHLV
        (RB-59, RB-60, RB-79: mỗi lịch đánh giá tối đa 1 lần).
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HoanThanhDanhGiaPT
    @MaLichHen   BIGINT,
    @DiemDanhGia TINYINT       = NULL,
    @NhanXet     NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @DiemDanhGia IS NOT NULL AND (@DiemDanhGia < 1 OR @DiemDanhGia > 5)
        THROW 50330, N'Điểm đánh giá phải từ 1 đến 5.', 1;

    BEGIN TRY
        BEGIN TRAN;

        DECLARE @TrangThaiCu NVARCHAR(20);
        SELECT @TrangThaiCu = TrangThai
        FROM dbo.LichHenPT WITH (UPDLOCK, HOLDLOCK)
        WHERE MaLichHen = @MaLichHen;

        IF @TrangThaiCu IS NULL
            THROW 50321, N'Không tìm thấy lịch hẹn PT.', 1;
        IF @TrangThaiCu = N'Hủy' OR @TrangThaiCu = N'Đã hủy'
            THROW 50331, N'Không thể hoàn thành hoặc đánh giá lịch hẹn đã hủy.', 1;

        IF @TrangThaiCu = N'Đã đặt'
        BEGIN
            UPDATE dbo.LichHenPT
            SET TrangThai = N'Đã hoàn thành'
            WHERE MaLichHen = @MaLichHen;
        END;

        IF @DiemDanhGia IS NOT NULL
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.DanhGiaHLV WHERE MaLichHen = @MaLichHen)
                THROW 50332, N'RB-79: Lịch hẹn này đã được đánh giá trước đó.', 1;

            INSERT INTO dbo.DanhGiaHLV (MaLichHen, DiemDanhGia, NhanXet)
            VALUES (@MaLichHen, @DiemDanhGia, @NhanXet);
        END;

        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;

    SELECT lh.MaLichHen, lh.MaHV, lh.MaGoiDM, lh.MaHLV, lh.MaCN,
           lh.ThoiGianBatDau, lh.ThoiGianKetThuc, lh.TrangThai,
           dg.MaDG, dg.DiemDanhGia, dg.NhanXet, dg.NgayDG
    FROM dbo.LichHenPT AS lh
    LEFT JOIN dbo.DanhGiaHLV AS dg ON dg.MaLichHen = lh.MaLichHen
    WHERE lh.MaLichHen = @MaLichHen;
END;
GO

/* =====================================================================
   5) dbo.sp_ThongKeCheckInTheoGio (Báo cáo & kiểm chứng partition KT-01)
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_ThongKeCheckInTheoGio
    @TuNgay  DATETIME2(3),
    @DenNgay DATETIME2(3),
    @MaCN    INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        ci.MaCN,
        cn.TenCN,
        DATEPART(HOUR, ci.ThoiGianVao) AS KhungGio,
        COUNT_BIG(*) AS SoLuotCheckIn
    FROM dbo.CheckIn AS ci
    JOIN dbo.ChiNhanh AS cn ON cn.MaCN = ci.MaCN
    WHERE ci.ThoiGianVao >= @TuNgay
      AND ci.ThoiGianVao <  @DenNgay
      AND (@MaCN IS NULL OR ci.MaCN = @MaCN)
    GROUP BY ci.MaCN, cn.TenCN, DATEPART(HOUR, ci.ThoiGianVao)
    ORDER BY ci.MaCN, KhungGio;
END;
GO
