-- OWNER: Tony
/*********************************************************************************
 * File:      03_partition_checkin.sql
 * Mục đích:  Tạo Partition Function/Scheme cho CheckIn và bảng dbo.CheckIn.
 * Ghi chú:   CheckIn là bảng log lớn (300k-500k dòng) nên partition theo ThoiGianVao
 *            (theo tháng, RANGE RIGHT). Partition objects phải tồn tại trước bảng.
 *            Chạy sau 01_tables.sql (cần HoiVien, ChiNhanh, ThietBi) và trước 02_indexes.sql.
 *********************************************************************************/

USE FitLifeHub;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* ---------------------------------------------------------------------
   Partition Function / Scheme cho CheckIn (theo tháng, RANGE RIGHT)
   Biên phải: giá trị >= boundary rơi vào partition bên phải.
   Phạm vi phủ demo: 2025-01-01 .. 2027-12-01 (+ partition đầu/cuối).
   --------------------------------------------------------------------- */
IF NOT EXISTS (SELECT 1 FROM sys.partition_functions WHERE name = N'pf_CheckIn_ThoiGianVao')
BEGIN
    CREATE PARTITION FUNCTION pf_CheckIn_ThoiGianVao (DATETIME2(3))
    AS RANGE RIGHT FOR VALUES (
        '2025-01-01T00:00:00.000',
        '2025-02-01T00:00:00.000',
        '2025-03-01T00:00:00.000',
        '2025-04-01T00:00:00.000',
        '2025-05-01T00:00:00.000',
        '2025-06-01T00:00:00.000',
        '2025-07-01T00:00:00.000',
        '2025-08-01T00:00:00.000',
        '2025-09-01T00:00:00.000',
        '2025-10-01T00:00:00.000',
        '2025-11-01T00:00:00.000',
        '2025-12-01T00:00:00.000',
        '2026-01-01T00:00:00.000',
        '2026-02-01T00:00:00.000',
        '2026-03-01T00:00:00.000',
        '2026-04-01T00:00:00.000',
        '2026-05-01T00:00:00.000',
        '2026-06-01T00:00:00.000',
        '2026-07-01T00:00:00.000',
        '2026-08-01T00:00:00.000',
        '2026-09-01T00:00:00.000',
        '2026-10-01T00:00:00.000',
        '2026-11-01T00:00:00.000',
        '2026-12-01T00:00:00.000',
        '2027-01-01T00:00:00.000',
        '2027-02-01T00:00:00.000',
        '2027-03-01T00:00:00.000',
        '2027-04-01T00:00:00.000',
        '2027-05-01T00:00:00.000',
        '2027-06-01T00:00:00.000',
        '2027-07-01T00:00:00.000',
        '2027-08-01T00:00:00.000',
        '2027-09-01T00:00:00.000',
        '2027-10-01T00:00:00.000',
        '2027-11-01T00:00:00.000',
        '2027-12-01T00:00:00.000'
    );
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.partition_schemes WHERE name = N'ps_CheckIn_ThoiGianVao')
BEGIN
    CREATE PARTITION SCHEME ps_CheckIn_ThoiGianVao
    AS PARTITION pf_CheckIn_ThoiGianVao
    ALL TO ([PRIMARY]); -- demo: tất cả partition map về PRIMARY (có thể tách filegroup sau)
END;
GO

/* ---------------------------------------------------------------------
   LichHenPT - lịch hẹn PT (Chương 2.3 / KB-06) - BẢN TỐI ƯU (partition theo ThoiGianBatDau)
   Lưu ý: SQL Server yêu cầu cột partition nằm trong khóa clustered/unique của bảng partitioned.
   Vì vậy bản tối ưu dùng PK clustered (MaLichHen, ThoiGianBatDau) và UQ (MaLichHen) để giữ tham chiếu.
   --------------------------------------------------------------------- */
IF NOT EXISTS (SELECT 1 FROM sys.partition_functions WHERE name = N'pf_LichHenPT_ThoiGianBatDau')
BEGIN
    CREATE PARTITION FUNCTION pf_LichHenPT_ThoiGianBatDau (DATETIME2(3))
    AS RANGE RIGHT FOR VALUES (
        '2025-01-01T00:00:00.000','2025-02-01T00:00:00.000','2025-03-01T00:00:00.000','2025-04-01T00:00:00.000',
        '2025-05-01T00:00:00.000','2025-06-01T00:00:00.000','2025-07-01T00:00:00.000','2025-08-01T00:00:00.000',
        '2025-09-01T00:00:00.000','2025-10-01T00:00:00.000','2025-11-01T00:00:00.000','2025-12-01T00:00:00.000',
        '2026-01-01T00:00:00.000','2026-02-01T00:00:00.000','2026-03-01T00:00:00.000','2026-04-01T00:00:00.000',
        '2026-05-01T00:00:00.000','2026-06-01T00:00:00.000','2026-07-01T00:00:00.000','2026-08-01T00:00:00.000',
        '2026-09-01T00:00:00.000','2026-10-01T00:00:00.000','2026-11-01T00:00:00.000','2026-12-01T00:00:00.000',
        '2027-01-01T00:00:00.000','2027-02-01T00:00:00.000','2027-03-01T00:00:00.000','2027-04-01T00:00:00.000',
        '2027-05-01T00:00:00.000','2027-06-01T00:00:00.000','2027-07-01T00:00:00.000','2027-08-01T00:00:00.000',
        '2027-09-01T00:00:00.000','2027-10-01T00:00:00.000','2027-11-01T00:00:00.000','2027-12-01T00:00:00.000'
    );
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.partition_schemes WHERE name = N'ps_LichHenPT_ThoiGianBatDau')
BEGIN
    CREATE PARTITION SCHEME ps_LichHenPT_ThoiGianBatDau
    AS PARTITION pf_LichHenPT_ThoiGianBatDau
    ALL TO ([PRIMARY]);
END;
GO

IF OBJECT_ID(N'dbo.LichHenPT', N'U') IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM sys.indexes i
    JOIN sys.partition_schemes ps ON i.data_space_id = ps.data_space_id
    WHERE i.object_id = OBJECT_ID(N'dbo.LichHenPT') AND i.index_id IN (0,1) AND ps.name = N'ps_LichHenPT_ThoiGianBatDau'
)
BEGIN
    IF OBJECT_ID(N'dbo.DanhGiaHLV', N'U') IS NOT NULL
        DROP TABLE dbo.DanhGiaHLV;
    DROP TABLE dbo.LichHenPT;
END;
GO

IF OBJECT_ID(N'dbo.LichHenPT', N'U') IS NULL
CREATE TABLE dbo.LichHenPT
(
    MaLichHen      BIGINT        IDENTITY(1,1) NOT NULL,
    MaHV           INT           NOT NULL,
    MaGoiDM        INT           NOT NULL,
    MaHLV          INT           NOT NULL,
    MaCN           INT           NOT NULL,
    ThoiGianBatDau DATETIME2(3)  NOT NULL,
    TrangThai      NVARCHAR(20)  NOT NULL CONSTRAINT DF_LichHenPT_TrangThai DEFAULT (N'Đã đặt'),
    CONSTRAINT PK_LichHenPT PRIMARY KEY CLUSTERED (MaLichHen, ThoiGianBatDau),
    CONSTRAINT UQ_LichHenPT_MaLichHen UNIQUE (MaLichHen),
    CONSTRAINT FK_LichHenPT_HoiVien  FOREIGN KEY (MaHV)        REFERENCES dbo.HoiVien (MaHV) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_LichHenPT_GoiDaMua FOREIGN KEY (MaGoiDM, MaHV) REFERENCES dbo.GoiDaMua (MaGoiDM, MaHV) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_LichHenPT_HLV      FOREIGN KEY (MaHLV)       REFERENCES dbo.HLV (MaNV) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_LichHenPT_ChiNhanh FOREIGN KEY (MaCN)        REFERENCES dbo.ChiNhanh (MaCN) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_LichHenPT_TrangThai CHECK (TrangThai IN (N'Đã đặt', N'Đã hoàn thành', N'Hủy'))
) ON ps_LichHenPT_ThoiGianBatDau (ThoiGianBatDau);
GO

/* ---------------------------------------------------------------------
   DanhGiaHLV - đánh giá HLV theo lịch hẹn (Chương 2.3 / KB-07)
   (Tạo lại sau khi LichHenPT tối ưu được rebuild partitioned)
   --------------------------------------------------------------------- */
IF OBJECT_ID(N'dbo.DanhGiaHLV', N'U') IS NULL
CREATE TABLE dbo.DanhGiaHLV
(
    MaDG        BIGINT         IDENTITY(1,1) NOT NULL,
    MaLichHen   BIGINT         NOT NULL,
    DiemDanhGia TINYINT        NOT NULL,
    NhanXet     NVARCHAR(500)  NULL,
    NgayDG      DATETIME2(3)   NOT NULL CONSTRAINT DF_DanhGiaHLV_NgayDG DEFAULT (SYSDATETIME()),
    CONSTRAINT PK_DanhGiaHLV PRIMARY KEY CLUSTERED (MaDG),
    CONSTRAINT FK_DanhGiaHLV_LichHenPT FOREIGN KEY (MaLichHen) REFERENCES dbo.LichHenPT (MaLichHen) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_DanhGiaHLV_Diem CHECK (DiemDanhGia BETWEEN 1 AND 5)
);
GO

/* ---------------------------------------------------------------------
   CheckIn - log quét QR vào/ra (Chương 2.3 / KB-05) - BẢN TỐI ƯU (partition theo ThoiGianVao)
   Lưu ý: PK clustered bao gồm cột partition (ThoiGianVao) để căn chỉnh partition.
   File này sẽ DROP + CREATE lại CheckIn nếu bảng đang ở dạng heap/non-partitioned (baseline).
   --------------------------------------------------------------------- */
IF OBJECT_ID(N'dbo.CheckIn', N'U') IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM sys.indexes i
    JOIN sys.partition_schemes ps ON i.data_space_id = ps.data_space_id
    WHERE i.object_id = OBJECT_ID(N'dbo.CheckIn') AND i.index_id IN (0,1) AND ps.name = N'ps_CheckIn_ThoiGianVao'
)
BEGIN
    DROP TABLE dbo.CheckIn;
END;
GO

IF OBJECT_ID(N'dbo.CheckIn', N'U') IS NULL
CREATE TABLE dbo.CheckIn
(
    MaCheckIn   BIGINT        IDENTITY(1,1) NOT NULL,
    MaHV        INT           NOT NULL,
    MaThietBi   VARCHAR(10)   NOT NULL,
    MaCN        INT           NOT NULL,
    ThoiGianVao DATETIME2(3)  NOT NULL CONSTRAINT DF_CheckIn_ThoiGianVao DEFAULT (SYSUTCDATETIME()),
    ThoiGianRa  DATETIME2(3)  NULL,
    CONSTRAINT PK_CheckIn PRIMARY KEY CLUSTERED (MaCheckIn, ThoiGianVao),
    CONSTRAINT FK_CheckIn_HoiVien FOREIGN KEY (MaHV)
        REFERENCES dbo.HoiVien (MaHV) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_CheckIn_ThietBi FOREIGN KEY (MaThietBi, MaCN)
        REFERENCES dbo.ThietBi (MaThietBi, MaCN) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_CheckIn_ThoiGian CHECK (ThoiGianRa IS NULL OR ThoiGianRa > ThoiGianVao)
) ON ps_CheckIn_ThoiGianVao (ThoiGianVao);
GO
