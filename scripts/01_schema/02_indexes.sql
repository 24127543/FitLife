-- OWNER: Integrator
/*********************************************************************************
 * File:      02_indexes.sql
 * Loại:      Thiết lập môi trường (Database Setting, Table Type, Index)
 * Schema:    dbo
 * Tác dụng:  Bật READ_COMMITTED_SNAPSHOT, tạo kiểu bảng tvp_DongHoaDon và các index phục vụ SQL Objects.
 * Input:     Không có
 * Output:    Không có
 * Ghi chú:   Nguồn: docs/FitLife_SQL_M2.md mục 0. Chạy trong deploy_optimized.sql sau
 *            01_tables.sql, 03_partition_checkin.sql; dấu GO tách batch.
 *            ALTER DATABASE ... WITH ROLLBACK IMMEDIATE ngắt mọi phiên đang mở, chỉ chạy lúc cài đặt.
 *            dbo.LichHenPT đã có trong 01_tables.sql nên IX_LichHenPT_GoiDM luôn được tạo.
 *            Baseline (deploy_baseline.sql) bỏ qua file này để đo khác biệt trước/sau tối ưu.
 *********************************************************************************/

-- ============================================
-- Đối tượng: Thiết lập môi trường (mục 0 của FitLife_SQL_M2.md)
-- Mục đích: Cấu hình database, kiểu bảng tham số và index cho Function/Procedure/Trigger.
-- ============================================

-- Bước 0: Chọn đúng database, không phụ thuộc database context của SSMS/sqlcmd.
IF DB_ID(N'FitLifeHub') IS NULL
    THROW 51000, N'Chưa có database FitLifeHub. Hãy chạy 01_schema/01_tables.sql trước.', 1;
GO
USE FitLifeHub;
GO

-- Bước 1: Thiết lập tùy chọn ANSI cho phiên thực thi
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Bước 2: Bật READ_COMMITTED_SNAPSHOT nếu database chưa bật (chỉ lúc cài đặt vì sẽ ngắt phiên)
IF EXISTS (SELECT 1 FROM sys.databases WHERE database_id = DB_ID() AND is_read_committed_snapshot_on = 0)
    ALTER DATABASE FitLifeHub SET READ_COMMITTED_SNAPSHOT ON WITH ROLLBACK IMMEDIATE;
GO

-- Bước 3: Tạo kiểu bảng tvp_DongHoaDon nếu chưa tồn tại (tham số @Dong của usp_ThanhToan_HoaDon)
IF TYPE_ID(N'dbo.tvp_DongHoaDon') IS NULL
    CREATE TYPE dbo.tvp_DongHoaDon AS TABLE (
        STT     SMALLINT    NOT NULL PRIMARY KEY,
        MaSP    INT         NULL,
        MaGoi   INT         NULL,
        SoLuong INT         NOT NULL
    );
GO

-- Bước 4 (TỐI ƯU V1): Filtered index trên GoiDaMua phục vụ fn_CoGoiHieuLuc và job hết hạn gói
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_GoiDaMua_Cong' AND object_id = OBJECT_ID(N'dbo.GoiDaMua'))
    CREATE INDEX IX_GoiDaMua_Cong ON dbo.GoiDaMua (MaHV, NgayHetHan)
    WHERE TrangThai = N'Còn hiệu lực';
GO

-- Bước 4b (TỐI ƯU V5/KB-08): đảm bảo mỗi NV chỉ có 1 bản ghi công tác đang mở
IF OBJECT_ID(N'dbo.LichSuCongTac', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'IX_LichSuCongTac_MaNV_DangMo'
                     AND object_id = OBJECT_ID(N'dbo.LichSuCongTac'))
    CREATE UNIQUE INDEX IX_LichSuCongTac_MaNV_DangMo
        ON dbo.LichSuCongTac (MaNV)
        WHERE NgayKetThuc IS NULL;
GO

-- Bước 5: Tạo index trên LichHenPT phục vụ fn_SoBuoiPTConLai (chỉ khi bảng đã tồn tại)
IF OBJECT_ID(N'dbo.LichHenPT', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'IX_LichHenPT_GoiDM' AND object_id = OBJECT_ID(N'dbo.LichHenPT'))
    CREATE INDEX IX_LichHenPT_GoiDM ON dbo.LichHenPT (MaGoiDM, TrangThai);
GO

-- Bước 6: Index LichHenPT cho kiểm tra trùng lịch KB-06 (theo HLV + thời gian)
IF OBJECT_ID(N'dbo.LichHenPT', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'IX_LichHenPT_MaHLV_ThoiGian' AND object_id = OBJECT_ID(N'dbo.LichHenPT'))
    CREATE INDEX IX_LichHenPT_MaHLV_ThoiGian ON dbo.LichHenPT (MaHLV, ThoiGianBatDau);
GO

-- Bước 6b (Chương 2.3/3.1): index LichHenPT theo (MaHV, ThoiGianBatDau) phục vụ tra cứu lịch theo hội viên
IF OBJECT_ID(N'dbo.LichHenPT', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'IX_LichHenPT_HV_Gio' AND object_id = OBJECT_ID(N'dbo.LichHenPT'))
    CREATE INDEX IX_LichHenPT_HV_Gio ON dbo.LichHenPT (MaHV, ThoiGianBatDau);
GO

-- Bước 6c (Chương 3.1/KB-09): index LichHenPT đã hoàn thành theo thời gian + HLV
IF OBJECT_ID(N'dbo.LichHenPT', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'IX_LichHenPT_ThoiGianBatDau_MaHLV' AND object_id = OBJECT_ID(N'dbo.LichHenPT'))
    CREATE INDEX IX_LichHenPT_ThoiGianBatDau_MaHLV
        ON dbo.LichHenPT (ThoiGianBatDau, MaHLV)
        WHERE TrangThai = N'Đã hoàn thành';
GO

-- Bước 7: Index CheckIn phục vụ tra cứu lượt đang mở / lịch sử check-in theo hội viên (KB-05)
IF OBJECT_ID(N'dbo.CheckIn', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'IX_CheckIn_MaHV' AND object_id = OBJECT_ID(N'dbo.CheckIn'))
    CREATE INDEX IX_CheckIn_MaHV ON dbo.CheckIn (MaHV);
GO

IF OBJECT_ID(N'dbo.CheckIn', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'IX_CheckIn_MaHV_ThoiGianVao' AND object_id = OBJECT_ID(N'dbo.CheckIn'))
    CREATE INDEX IX_CheckIn_MaHV_ThoiGianVao
        ON dbo.CheckIn (MaHV, ThoiGianVao DESC)
        INCLUDE (MaCN, MaThietBi, ThoiGianRa)
        ON ps_CheckIn_ThoiGianVao (ThoiGianVao);
GO

IF OBJECT_ID(N'dbo.CheckIn', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'IX_CheckIn_MaCN_ThoiGianVao' AND object_id = OBJECT_ID(N'dbo.CheckIn'))
    CREATE INDEX IX_CheckIn_MaCN_ThoiGianVao
        ON dbo.CheckIn (MaCN, ThoiGianVao)
        INCLUDE (MaHV, ThoiGianRa)
        ON ps_CheckIn_ThoiGianVao (ThoiGianVao);
GO

-- Bước 8 (Chương 2.3): Filtered index tìm nhanh lượt đang mở của hội viên.
-- CheckIn được partition theo ThoiGianVao; SQL Server không cho tạo UNIQUE index
-- chỉ trên (MaHV) trừ khi cột partition nằm trong key, nên ràng buộc tối đa 1
-- lượt mở/hội viên được bảo đảm bởi trigger trg_CheckIn_MotLuotMo (90_triggers.sql).
IF OBJECT_ID(N'dbo.CheckIn', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'IX_Filtered_CheckIn_MaHV_DangMo' AND object_id = OBJECT_ID(N'dbo.CheckIn'))
    CREATE INDEX IX_Filtered_CheckIn_MaHV_DangMo
        ON dbo.CheckIn (MaHV)
        INCLUDE (MaCN, MaThietBi, ThoiGianVao)
        WHERE ThoiGianRa IS NULL;
GO

IF OBJECT_ID(N'dbo.LichHenPT', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'UQ_LichHenPT_HLV_KhungGio'
                     AND object_id = OBJECT_ID(N'dbo.LichHenPT'))
    CREATE UNIQUE INDEX UQ_LichHenPT_HLV_KhungGio
        ON dbo.LichHenPT (MaHLV, ThoiGianBatDau)
        WHERE TrangThai = N'Đã đặt' AND MaHLV IS NOT NULL;
GO

IF OBJECT_ID(N'dbo.LichHenPT', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'IX_LichHenPT_HLV_Gio'
                     AND object_id = OBJECT_ID(N'dbo.LichHenPT'))
    CREATE INDEX IX_LichHenPT_HLV_Gio
        ON dbo.LichHenPT (MaHLV, ThoiGianBatDau)
        INCLUDE (MaHV, MaCN, TrangThai, ThoiGianKetThuc);
GO


-- Bước 9: UNIQUE index DanhGiaHLV theo MaLichHen (mỗi lịch 1 đánh giá)
IF OBJECT_ID(N'dbo.DanhGiaHLV', N'U') IS NOT NULL
   AND COL_LENGTH(N'dbo.DanhGiaHLV', N'MaLichHen') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.key_constraints
                   WHERE name = N'UQ_DanhGiaHLV_MaLichHen'
                     AND parent_object_id = OBJECT_ID(N'dbo.DanhGiaHLV'))
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'IX_DanhGiaHLV_MaLichHen' AND object_id = OBJECT_ID(N'dbo.DanhGiaHLV'))
    CREATE UNIQUE INDEX IX_DanhGiaHLV_MaLichHen ON dbo.DanhGiaHLV (MaLichHen);
GO

-- Bước 10: Index HoaDon phục vụ báo cáo doanh thu theo chi nhánh + ngày (KB-10)
IF OBJECT_ID(N'dbo.HoaDon', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'IX_HoaDon_MaCN_NgayLap' AND object_id = OBJECT_ID(N'dbo.HoaDon'))
    CREATE INDEX IX_HoaDon_MaCN_NgayLap ON dbo.HoaDon (MaCN, NgayLap);
GO

-- Bước 11: Index ChiTietHoaDonSP phục vụ thống kê doanh thu sản phẩm (KB-10)
IF OBJECT_ID(N'dbo.ChiTietHoaDonSP', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'IX_ChiTietHoaDonSP_MaSP' AND object_id = OBJECT_ID(N'dbo.ChiTietHoaDonSP'))
    CREATE INDEX IX_ChiTietHoaDonSP_MaSP ON dbo.ChiTietHoaDonSP (MaSP);
GO
