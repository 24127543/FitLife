-- OWNER: Integrator
/*********************************************************************************
 * File:      02_indexes.sql
 * Loại:      Thiết lập môi trường (Database Setting, Table Type, Index)
 * Schema:    dbo
 * Tác dụng:  Bật READ_COMMITTED_SNAPSHOT, tạo kiểu bảng tvp_DongHoaDon và các index phục vụ SQL Objects.
 * Input:     Không có
 * Output:    Không có
 * Ghi chú:   Nguồn: docs/FitLife_SQL_M2.md mục 0. Chạy trong deploy.sql sau 01_tables.sql,
 *            04_facility_v5_tables.sql và 03_partition_checkin.sql; dấu GO tách batch.
 *            ALTER DATABASE ... WITH ROLLBACK IMMEDIATE ngắt mọi phiên đang mở, chỉ chạy lúc cài đặt.
 *            Cần xác nhận: IX_LichHenPT_GoiDM chỉ được tạo khi dbo.LichHenPT đã tồn tại
 *            (bảng này chưa có trong 01_tables.sql hiện tại; nếu tạo sau, cần chạy lại Bước 5).
 *********************************************************************************/

-- ============================================
-- Đối tượng: Thiết lập môi trường (mục 0 của FitLife_SQL_M2.md)
-- Mục đích: Cấu hình database, kiểu bảng tham số và index cho Function/Procedure/Trigger.
-- ============================================

-- Bước 1: Thiết lập tùy chọn ANSI cho phiên thực thi
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Bước 2: Bật READ_COMMITTED_SNAPSHOT nếu database chưa bật (chỉ lúc cài đặt vì sẽ ngắt phiên)
IF EXISTS (SELECT 1 FROM sys.databases WHERE database_id = DB_ID() AND is_read_committed_snapshot_on = 0)
    ALTER DATABASE CURRENT SET READ_COMMITTED_SNAPSHOT ON WITH ROLLBACK IMMEDIATE;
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

-- Bước 4: Tạo filtered index trên GoiDaMua phục vụ fn_CoGoiHieuLuc và job hết hạn gói
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_GoiDaMua_Cong' AND object_id = OBJECT_ID(N'dbo.GoiDaMua'))
    CREATE INDEX IX_GoiDaMua_Cong ON dbo.GoiDaMua (MaHV, NgayHetHan)
    WHERE TrangThai = N'Còn hiệu lực';
GO

-- Bước 5: Tạo index trên LichHenPT phục vụ fn_SoBuoiPTConLai (chỉ khi bảng đã tồn tại)
IF OBJECT_ID(N'dbo.LichHenPT', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'IX_LichHenPT_GoiDM' AND object_id = OBJECT_ID(N'dbo.LichHenPT'))
    CREATE INDEX IX_LichHenPT_GoiDM ON dbo.LichHenPT (MaGoiDM, TrangThai);
GO

-- Bước 6 (M3 - Tony): Index phân vùng trên CheckIn (aligned trên PS_CheckIn_ThoiGianVao)
IF OBJECT_ID(N'dbo.CheckIn', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'IX_Filtered_CheckIn_MaHV_DangMo' AND object_id = OBJECT_ID(N'dbo.CheckIn'))
    CREATE NONCLUSTERED INDEX IX_Filtered_CheckIn_MaHV_DangMo
        ON dbo.CheckIn (MaHV)
        INCLUDE (MaCN, MaThietBi, ThoiGianVao)
        WHERE ThoiGianRa IS NULL
        ON PS_CheckIn_ThoiGianVao (ThoiGianVao);
GO

IF OBJECT_ID(N'dbo.CheckIn', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'IX_CheckIn_MaHV_ThoiGianVao' AND object_id = OBJECT_ID(N'dbo.CheckIn'))
    CREATE NONCLUSTERED INDEX IX_CheckIn_MaHV_ThoiGianVao
        ON dbo.CheckIn (MaHV, ThoiGianVao DESC)
        INCLUDE (MaCN, MaThietBi, ThoiGianRa)
        ON PS_CheckIn_ThoiGianVao (ThoiGianVao);
GO

IF OBJECT_ID(N'dbo.CheckIn', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'IX_CheckIn_MaCN_ThoiGianVao' AND object_id = OBJECT_ID(N'dbo.CheckIn'))
    CREATE NONCLUSTERED INDEX IX_CheckIn_MaCN_ThoiGianVao
        ON dbo.CheckIn (MaCN, ThoiGianVao)
        INCLUDE (MaHV, ThoiGianRa)
        ON PS_CheckIn_ThoiGianVao (ThoiGianVao);
GO

-- Bước 7 (M3 - Tony): Index chống trùng lịch & tối ưu tra cứu lịch PT (KT-05)
IF OBJECT_ID(N'dbo.LichHenPT', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'UQ_LichHenPT_HLV_KhungGio' AND object_id = OBJECT_ID(N'dbo.LichHenPT'))
    CREATE UNIQUE NONCLUSTERED INDEX UQ_LichHenPT_HLV_KhungGio
        ON dbo.LichHenPT (MaHLV, ThoiGianBatDau)
        WHERE TrangThai = N'Đã đặt' AND MaHLV IS NOT NULL;
GO

IF OBJECT_ID(N'dbo.LichHenPT', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'IX_LichHenPT_HLV_Gio' AND object_id = OBJECT_ID(N'dbo.LichHenPT'))
    CREATE NONCLUSTERED INDEX IX_LichHenPT_HLV_Gio
        ON dbo.LichHenPT (MaHLV, ThoiGianBatDau)
        INCLUDE (MaHV, MaCN, TrangThai, ThoiGianKetThuc);
GO

IF OBJECT_ID(N'dbo.LichHenPT', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'IX_LichHenPT_HV_Gio' AND object_id = OBJECT_ID(N'dbo.LichHenPT'))
    CREATE NONCLUSTERED INDEX IX_LichHenPT_HV_Gio
        ON dbo.LichHenPT (MaHV, ThoiGianBatDau)
        INCLUDE (MaHLV, MaCN, TrangThai, ThoiGianKetThuc);
GO
