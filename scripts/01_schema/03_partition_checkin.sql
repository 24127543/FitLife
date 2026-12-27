-- OWNER: Tony
/*********************************************************************************
 * File:      03_partition_checkin.sql
 * Muc dich:  Tao partition CheckIn va LichHenPT tren schema chuan cua main.
 * Ghi chu:   Chay sau 01_tables.sql; cac bang baseline duoc tao lai tren scheme.
 *********************************************************************************/

USE FitLifeHub;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF NOT EXISTS (SELECT 1 FROM sys.partition_functions WHERE name = N'PF_CheckIn_ThoiGianVao')
BEGIN
    CREATE PARTITION FUNCTION PF_CheckIn_ThoiGianVao (DATETIME2(3))
    AS RANGE RIGHT FOR VALUES (
        '2025-01-01T00:00:00.000', '2025-02-01T00:00:00.000', '2025-03-01T00:00:00.000',
        '2025-04-01T00:00:00.000', '2025-05-01T00:00:00.000', '2025-06-01T00:00:00.000',
        '2025-07-01T00:00:00.000', '2025-08-01T00:00:00.000', '2025-09-01T00:00:00.000',
        '2025-10-01T00:00:00.000', '2025-11-01T00:00:00.000', '2025-12-01T00:00:00.000',
        '2026-01-01T00:00:00.000', '2026-02-01T00:00:00.000', '2026-03-01T00:00:00.000',
        '2026-04-01T00:00:00.000', '2026-05-01T00:00:00.000', '2026-06-01T00:00:00.000',
        '2026-07-01T00:00:00.000', '2026-08-01T00:00:00.000', '2026-09-01T00:00:00.000',
        '2026-10-01T00:00:00.000', '2026-11-01T00:00:00.000', '2026-12-01T00:00:00.000',
        '2027-01-01T00:00:00.000', '2027-02-01T00:00:00.000', '2027-03-01T00:00:00.000',
        '2027-04-01T00:00:00.000', '2027-05-01T00:00:00.000', '2027-06-01T00:00:00.000',
        '2027-07-01T00:00:00.000', '2027-08-01T00:00:00.000', '2027-09-01T00:00:00.000',
        '2027-10-01T00:00:00.000', '2027-11-01T00:00:00.000', '2027-12-01T00:00:00.000'
    );
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.partition_schemes WHERE name = N'PS_CheckIn_ThoiGianVao')
BEGIN
    CREATE PARTITION SCHEME PS_CheckIn_ThoiGianVao
    AS PARTITION PF_CheckIn_ThoiGianVao ALL TO ([PRIMARY]);
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.partition_functions WHERE name = N'PF_LichHenPT_ThoiGianBatDau')
BEGIN
    CREATE PARTITION FUNCTION PF_LichHenPT_ThoiGianBatDau (DATETIME2(3))
    AS RANGE RIGHT FOR VALUES (
        '2025-01-01T00:00:00.000', '2025-02-01T00:00:00.000', '2025-03-01T00:00:00.000',
        '2025-04-01T00:00:00.000', '2025-05-01T00:00:00.000', '2025-06-01T00:00:00.000',
        '2025-07-01T00:00:00.000', '2025-08-01T00:00:00.000', '2025-09-01T00:00:00.000',
        '2025-10-01T00:00:00.000', '2025-11-01T00:00:00.000', '2025-12-01T00:00:00.000',
        '2026-01-01T00:00:00.000', '2026-02-01T00:00:00.000', '2026-03-01T00:00:00.000',
        '2026-04-01T00:00:00.000', '2026-05-01T00:00:00.000', '2026-06-01T00:00:00.000',
        '2026-07-01T00:00:00.000', '2026-08-01T00:00:00.000', '2026-09-01T00:00:00.000',
        '2026-10-01T00:00:00.000', '2026-11-01T00:00:00.000', '2026-12-01T00:00:00.000',
        '2027-01-01T00:00:00.000', '2027-02-01T00:00:00.000', '2027-03-01T00:00:00.000',
        '2027-04-01T00:00:00.000', '2027-05-01T00:00:00.000', '2027-06-01T00:00:00.000',
        '2027-07-01T00:00:00.000', '2027-08-01T00:00:00.000', '2027-09-01T00:00:00.000',
        '2027-10-01T00:00:00.000', '2027-11-01T00:00:00.000', '2027-12-01T00:00:00.000'
    );
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.partition_schemes WHERE name = N'PS_LichHenPT_ThoiGianBatDau')
BEGIN
    CREATE PARTITION SCHEME PS_LichHenPT_ThoiGianBatDau
    AS PARTITION PF_LichHenPT_ThoiGianBatDau ALL TO ([PRIMARY]);
END;
GO

IF OBJECT_ID(N'dbo.LichHenPT', N'U') IS NOT NULL
   AND NOT EXISTS (
       SELECT 1
       FROM sys.indexes AS i
       JOIN sys.partition_schemes AS ps ON ps.data_space_id = i.data_space_id
       WHERE i.object_id = OBJECT_ID(N'dbo.LichHenPT')
         AND i.index_id IN (0, 1)
         AND ps.name = N'PS_LichHenPT_ThoiGianBatDau'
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
    MaLichHen        BIGINT       IDENTITY(1,1) NOT NULL,
    MaHV             INT          NOT NULL,
    MaGoiDM          INT          NOT NULL,
    MaHLV            INT          NOT NULL,
    MaCN             INT          NOT NULL,
    ThoiGianBatDau   DATETIME2(3) NOT NULL,
    ThoiGianKetThuc  DATETIME2(3) NULL,
    TrangThai        NVARCHAR(20) NOT NULL CONSTRAINT DF_LichHenPT_TrangThai DEFAULT (N'Đã đặt'),
    CONSTRAINT PK_LichHenPT PRIMARY KEY CLUSTERED (MaLichHen, ThoiGianBatDau),
    CONSTRAINT FK_LichHenPT_HoiVien FOREIGN KEY (MaHV)
        REFERENCES dbo.HoiVien (MaHV),
    CONSTRAINT FK_LichHenPT_GoiDaMua FOREIGN KEY (MaGoiDM, MaHV)
        REFERENCES dbo.GoiDaMua (MaGoiDM, MaHV),
    CONSTRAINT FK_LichHenPT_HLV FOREIGN KEY (MaHLV)
        REFERENCES dbo.HLV (MaNV),
    CONSTRAINT FK_LichHenPT_ChiNhanh FOREIGN KEY (MaCN)
        REFERENCES dbo.ChiNhanh (MaCN),
    CONSTRAINT CK_LichHenPT_TrangThai CHECK (TrangThai IN (N'Đã đặt', N'Đã hoàn thành', N'Hủy')),
    CONSTRAINT CK_LichHenPT_ThoiGian CHECK
        (ThoiGianKetThuc IS NULL OR ThoiGianKetThuc > ThoiGianBatDau)
) ON PS_LichHenPT_ThoiGianBatDau (ThoiGianBatDau);
GO

IF OBJECT_ID(N'dbo.LichHenPT', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes
                   WHERE name = N'UQ_LichHenPT_MaLichHen'
                     AND object_id = OBJECT_ID(N'dbo.LichHenPT'))
    CREATE UNIQUE INDEX UQ_LichHenPT_MaLichHen
        ON dbo.LichHenPT (MaLichHen)
        ON [PRIMARY];
GO

IF OBJECT_ID(N'dbo.DanhGiaHLV', N'U') IS NULL
CREATE TABLE dbo.DanhGiaHLV
(
    MaDG        BIGINT        IDENTITY(1,1) NOT NULL,
    MaLichHen   BIGINT        NOT NULL,
    DiemDanhGia TINYINT       NOT NULL,
    NhanXet     NVARCHAR(500) NULL,
    NgayDG      DATETIME2(3)  NOT NULL CONSTRAINT DF_DanhGiaHLV_NgayDG DEFAULT (SYSDATETIME()),
    CONSTRAINT PK_DanhGiaHLV PRIMARY KEY CLUSTERED (MaDG),
    CONSTRAINT FK_DanhGiaHLV_LichHenPT FOREIGN KEY (MaLichHen)
        REFERENCES dbo.LichHenPT (MaLichHen),
    CONSTRAINT CK_DanhGiaHLV_Diem CHECK (DiemDanhGia BETWEEN 1 AND 5)
);
GO

IF OBJECT_ID(N'dbo.CheckIn', N'U') IS NOT NULL
   AND NOT EXISTS (
       SELECT 1
       FROM sys.indexes AS i
       JOIN sys.partition_schemes AS ps ON ps.data_space_id = i.data_space_id
       WHERE i.object_id = OBJECT_ID(N'dbo.CheckIn')
         AND i.index_id IN (0, 1)
         AND ps.name = N'PS_CheckIn_ThoiGianVao'
   )
    DROP TABLE dbo.CheckIn;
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
        REFERENCES dbo.HoiVien (MaHV),
    CONSTRAINT FK_CheckIn_ThietBi FOREIGN KEY (MaThietBi, MaCN)
        REFERENCES dbo.ThietBi (MaThietBi, MaCN),
    CONSTRAINT CK_CheckIn_ThoiGian CHECK
        (ThoiGianRa IS NULL OR ThoiGianRa > ThoiGianVao)
) ON PS_CheckIn_ThoiGianVao (ThoiGianVao);
GO

IF OBJECT_ID(N'dbo.LichHenPT_V5Bench', N'U') IS NULL
CREATE TABLE dbo.LichHenPT_V5Bench
(
    MaLichHen    BIGINT        IDENTITY(1,1) NOT NULL,
    MaHLV        INT           NOT NULL,
    MaCN         INT           NOT NULL,
    ThoiGianBatDau DATETIME2(3) NOT NULL,
    TrangThai    NVARCHAR(20)  NOT NULL,
    CONSTRAINT PK_LichHenPT_V5Bench PRIMARY KEY CLUSTERED (MaLichHen),
    CONSTRAINT FK_LichHenPT_V5Bench_HLV FOREIGN KEY (MaHLV)
        REFERENCES dbo.HLV (MaNV),
    CONSTRAINT FK_LichHenPT_V5Bench_ChiNhanh FOREIGN KEY (MaCN)
        REFERENCES dbo.ChiNhanh (MaCN),
    CONSTRAINT CK_LichHenPT_V5Bench_TrangThai
        CHECK (TrangThai IN (N'Đã đặt', N'Đã hoàn thành', N'Hủy'))
);
GO
