-- OWNER: Tony
/*********************************************************************************
 * File:      03_partition_checkin.sql
 * Loại:      Schema + Partition (Module 3 — Check-in & Lịch PT, theo Báo cáo GĐ2 2.3)
 * Schema:    dbo
 * Tác dụng:  Tạo Partition Function / Partition Scheme theo tháng cho dbo.CheckIn
 *            và các bảng M3: dbo.ThietBi, dbo.CheckIn, dbo.LichHenPT, dbo.DanhGiaHLV.
 * Ghi chú:   - CheckIn gắn PS_CheckIn_ThoiGianVao(ThoiGianVao) ngay từ lúc tạo bảng.
 *            - LichHenPT hỗ trợ FK04 (MaGoiDM, MaHV) -> GoiDaMua(MaGoiDM, MaHV) và
 *              tương thích unit test F4 trong 10_test_membership.sql.
 *********************************************************************************/
USE FitLifeHub;
GO
SET NOCOUNT ON;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* =====================================================================
   1) Partition Function & Partition Scheme theo tháng (2025-07 .. 2027-06)
   ===================================================================== */
IF NOT EXISTS (SELECT 1 FROM sys.partition_functions WHERE name = N'PF_CheckIn_ThoiGianVao')
BEGIN
    CREATE PARTITION FUNCTION PF_CheckIn_ThoiGianVao (DATETIME2(3))
    AS RANGE RIGHT FOR VALUES (
        '2025-07-01T00:00:00.000', '2025-08-01T00:00:00.000', '2025-09-01T00:00:00.000',
        '2025-10-01T00:00:00.000', '2025-11-01T00:00:00.000', '2025-12-01T00:00:00.000',
        '2026-01-01T00:00:00.000', '2026-02-01T00:00:00.000', '2026-03-01T00:00:00.000',
        '2026-04-01T00:00:00.000', '2026-05-01T00:00:00.000', '2026-06-01T00:00:00.000',
        '2026-07-01T00:00:00.000', '2026-08-01T00:00:00.000', '2026-09-01T00:00:00.000',
        '2026-10-01T00:00:00.000', '2026-11-01T00:00:00.000', '2026-12-01T00:00:00.000',
        '2027-01-01T00:00:00.000', '2027-02-01T00:00:00.000', '2027-03-01T00:00:00.000',
        '2027-04-01T00:00:00.000', '2027-05-01T00:00:00.000', '2027-06-01T00:00:00.000'
    );
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.partition_schemes WHERE name = N'PS_CheckIn_ThoiGianVao')
BEGIN
    CREATE PARTITION SCHEME PS_CheckIn_ThoiGianVao
    AS PARTITION PF_CheckIn_ThoiGianVao
    ALL TO ([PRIMARY]);
END;
GO

/* =====================================================================
   2) Bảng dbo.ThietBi (RB-54, RB-55, RB-56, RB-66)
   ===================================================================== */
IF OBJECT_ID(N'dbo.ThietBi', N'U') IS NULL
CREATE TABLE dbo.ThietBi
(
    MaThietBi   VARCHAR(10)    NOT NULL,
    TenThietBi  NVARCHAR(100)  NOT NULL,
    MaCN        INT            NOT NULL,
    TrangThai   NVARCHAR(20)   NOT NULL CONSTRAINT DF_ThietBi_TrangThai DEFAULT (N'Hoạt động'),
    CONSTRAINT PK_ThietBi PRIMARY KEY CLUSTERED (MaThietBi),
    CONSTRAINT UQ_ThietBi_MaThietBi_MaCN UNIQUE (MaThietBi, MaCN),
    CONSTRAINT UQ_ThietBi_MaCN_TenThietBi UNIQUE (MaCN, TenThietBi),
    CONSTRAINT FK_ThietBi_MaCN FOREIGN KEY (MaCN) REFERENCES dbo.ChiNhanh (MaCN)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_ThietBi_TrangThai
        CHECK (TrangThai IN (N'Hoạt động', N'Bảo trì', N'Ngừng hoạt động'))
);
GO

/* =====================================================================
   3) Bảng dbo.CheckIn (KB-05, KT-01) — phân vùng theo ThoiGianVao
   ===================================================================== */
IF OBJECT_ID(N'dbo.CheckIn', N'U') IS NULL
CREATE TABLE dbo.CheckIn
(
    MaCheckIn    BIGINT        IDENTITY(1,1) NOT NULL,
    MaHV         INT           NOT NULL,
    MaCN         INT           NOT NULL,
    MaThietBi    VARCHAR(10)   NOT NULL,
    ThoiGianVao  DATETIME2(3)  NOT NULL CONSTRAINT DF_CheckIn_ThoiGianVao DEFAULT (SYSDATETIME()),
    ThoiGianRa   DATETIME2(3)  NULL,
    CONSTRAINT PK_CheckIn PRIMARY KEY CLUSTERED (MaCheckIn, ThoiGianVao)
        ON PS_CheckIn_ThoiGianVao (ThoiGianVao),
    CONSTRAINT FK_CheckIn_MaHV FOREIGN KEY (MaHV) REFERENCES dbo.HoiVien (MaHV)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_CheckIn_ThietBi_CN FOREIGN KEY (MaThietBi, MaCN)
        REFERENCES dbo.ThietBi (MaThietBi, MaCN)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_CheckIn_ThoiGian CHECK (ThoiGianRa IS NULL OR ThoiGianRa > ThoiGianVao)
) ON PS_CheckIn_ThoiGianVao (ThoiGianVao);
GO

/* =====================================================================
   4) Bảng dbo.LichHenPT (KB-06, KB-07, KT-05)
      - MaHV, MaHLV, MaCN cho phép NULL ở mức DDL để tương thích unit test F4
        của M2 (INSERT dbo.LichHenPT (MaGoiDM, TrangThai)); các SP M3 bắt buộc NOT NULL.
      - FK04: (MaGoiDM, MaHV) -> GoiDaMua(MaGoiDM, MaHV) khi MaHV IS NOT NULL.
   ===================================================================== */
IF OBJECT_ID(N'dbo.LichHenPT', N'U') IS NULL
CREATE TABLE dbo.LichHenPT
(
    MaLichHen        BIGINT        IDENTITY(1,1) NOT NULL,
    MaHV             INT           NULL,
    MaGoiDM          INT           NOT NULL,
    MaHLV            INT           NULL,
    MaCN             INT           NULL,
    ThoiGianBatDau   DATETIME2(3)  NOT NULL CONSTRAINT DF_LichHenPT_BatDau DEFAULT (SYSDATETIME()),
    ThoiGianKetThuc  DATETIME2(3)  NULL,
    TrangThai        NVARCHAR(20)  NOT NULL CONSTRAINT DF_LichHenPT_TrangThai DEFAULT (N'Đã đặt'),
    NgayTao          DATETIME2(3)  NOT NULL CONSTRAINT DF_LichHenPT_NgayTao DEFAULT (SYSDATETIME()),
    CONSTRAINT PK_LichHenPT PRIMARY KEY CLUSTERED (MaLichHen),
    CONSTRAINT FK_LichHenPT_GoiDaMua FOREIGN KEY (MaGoiDM) REFERENCES dbo.GoiDaMua (MaGoiDM),
    CONSTRAINT FK_LichHenPT_GoiDaMua_HV FOREIGN KEY (MaGoiDM, MaHV)
        REFERENCES dbo.GoiDaMua (MaGoiDM, MaHV),
    CONSTRAINT FK_LichHenPT_HLV      FOREIGN KEY (MaHLV) REFERENCES dbo.HLV (MaNV),
    CONSTRAINT FK_LichHenPT_ChiNhanh FOREIGN KEY (MaCN)  REFERENCES dbo.ChiNhanh (MaCN),
    CONSTRAINT CK_LichHenPT_TrangThai
        CHECK (TrangThai IN (N'Đã đặt', N'Đã hoàn thành', N'Hủy', N'Đã hủy')),
    CONSTRAINT CK_LichHenPT_ThoiGian
        CHECK (ThoiGianKetThuc IS NULL OR ThoiGianKetThuc > ThoiGianBatDau)
);
GO

/* =====================================================================
   5) Bảng dbo.DanhGiaHLV (KB-07, RB-59, RB-60, RB-78, RB-79)
   ===================================================================== */
IF OBJECT_ID(N'dbo.DanhGiaHLV', N'U') IS NULL
CREATE TABLE dbo.DanhGiaHLV
(
    MaDG         BIGINT         IDENTITY(1,1) NOT NULL,
    MaLichHen    BIGINT         NOT NULL,
    DiemDanhGia  TINYINT        NOT NULL,
    NhanXet      NVARCHAR(500)  NULL,
    NgayDG       DATETIME2(3)   NOT NULL CONSTRAINT DF_DanhGiaHLV_NgayDG DEFAULT (SYSDATETIME()),
    CONSTRAINT PK_DanhGiaHLV PRIMARY KEY CLUSTERED (MaDG),
    CONSTRAINT UQ_DanhGiaHLV_MaLichHen UNIQUE (MaLichHen),
    CONSTRAINT FK_DanhGiaHLV_MaLichHen FOREIGN KEY (MaLichHen)
        REFERENCES dbo.LichHenPT (MaLichHen) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_DanhGiaHLV_Diem CHECK (DiemDanhGia BETWEEN 1 AND 5)
);
GO
