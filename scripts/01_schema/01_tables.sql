IF DB_ID(N'FitLifeHub') IS NULL
    CREATE DATABASE FitLifeHub COLLATE Vietnamese_100_CI_AS;
GO

USE FitLifeHub;
GO
SET NOCOUNT ON;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO


/* ---------------------------------------------------------------------
   HangThanhVien
   --------------------------------------------------------------------- */
IF OBJECT_ID(N'dbo.HangThanhVien', N'U') IS NULL
CREATE TABLE dbo.HangThanhVien
(
    MaHang        INT           IDENTITY(1,1) NOT NULL,           -- 1=Silver, 2=Gold, 3=Platinum
    TenHang       NVARCHAR(20)  NOT NULL,
    DiemToiThieu  INT           NOT NULL,                       -- Silver = 0
    TyLeGiamGia   DECIMAL(4,3)  NOT NULL,                       -- 0.050 = 5%
    CONSTRAINT PK_HangThanhVien PRIMARY KEY CLUSTERED (MaHang),
    CONSTRAINT UQ_HangThanhVien_TenHang  UNIQUE (TenHang),      -- RB-33
    CONSTRAINT UQ_HangThanhVien_DiemToiThieu UNIQUE (DiemToiThieu), -- RB-33
    CONSTRAINT CK_HangThanhVien_Diem CHECK (DiemToiThieu >= 0), -- RB-40
    CONSTRAINT CK_HangThanhVien_TyLe CHECK (TyLeGiamGia >= 0 AND TyLeGiamGia < 1) -- RB-40
);
GO

/* ---------------------------------------------------------------------
   HoiVien  (RB-31, RB-32, RB-36, RB-47, RB-50)
   --------------------------------------------------------------------- */
IF OBJECT_ID(N'dbo.HoiVien', N'U') IS NULL
CREATE TABLE dbo.HoiVien
(
    MaHV         INT           IDENTITY(1,1) NOT NULL,
    HoTenHV      NVARCHAR(100) NOT NULL,
    GioiTinh     NVARCHAR(4)   NOT NULL,
    NgaySinh     DATE          NOT NULL,
    CCCD         VARCHAR(12)   NOT NULL,   -- 12 chu so
    SDTHV        VARCHAR(10)   NOT NULL,
    Email        VARCHAR(100)  NULL,
    NgayDangKy   DATE          NOT NULL,
    DiemTichLuy  INT           NOT NULL CONSTRAINT DF_HoiVien_DiemTichLuy DEFAULT (0),
    CONSTRAINT PK_HoiVien PRIMARY KEY CLUSTERED (MaHV),
    CONSTRAINT UQ_HoiVien_CCCD  UNIQUE (CCCD),                  -- RB-32
    CONSTRAINT UQ_HoiVien_SDTHV UNIQUE (SDTHV),                 -- RB-32
    CONSTRAINT CK_HoiVien_HoTen CHECK (LEN(LTRIM(RTRIM(HoTenHV))) > 0),
    CONSTRAINT CK_HoiVien_GioiTinh CHECK (GioiTinh IN (N'Nam', N'Nữ', N'Khác')),   -- RB-36
    CONSTRAINT CK_HoiVien_NgaySinh CHECK (NgaySinh <= CAST(GETDATE() AS DATE)),    -- RB-36
    CONSTRAINT CK_HoiVien_CCCD CHECK (LEN(CCCD) = 12 AND CCCD NOT LIKE '%[^0-9]%'),
    CONSTRAINT CK_HoiVien_SDT  CHECK (LEN(SDTHV) = 10 AND SDTHV NOT LIKE '%[^0-9]%' AND LEFT(SDTHV, 1) = '0'),
    CONSTRAINT CK_HoiVien_Email CHECK (Email IS NULL OR Email LIKE '%_@_%._%'),
    CONSTRAINT CK_HoiVien_NgayDK CHECK (NgayDangKy >= NgaySinh),
    CONSTRAINT CK_HoiVien_Diem CHECK (DiemTichLuy >= 0)         -- RB-47
);
GO

/* ---------------------------------------------------------------------
   LichSuHang  (RB-34, RB-46, RB-50)
   --------------------------------------------------------------------- */
IF OBJECT_ID(N'dbo.LichSuHang', N'U') IS NULL
CREATE TABLE dbo.LichSuHang
(
    MaHV             INT          NOT NULL,
    ThoiDiemHieuLuc  DATETIME2(3) NOT NULL,
    MaHang           INT          NOT NULL,
    CONSTRAINT PK_LichSuHang PRIMARY KEY CLUSTERED (MaHV, ThoiDiemHieuLuc),   -- RB-34
    CONSTRAINT FK_LichSuHang_HoiVien FOREIGN KEY (MaHV)
        REFERENCES dbo.HoiVien (MaHV) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_LichSuHang_Hang FOREIGN KEY (MaHang)
        REFERENCES dbo.HangThanhVien (MaHang) ON DELETE NO ACTION ON UPDATE NO ACTION
);
GO

/* ---------------------------------------------------------------------
   GoiDichVu  (RB-31, RB-37, RB-38, RB-44)
   --------------------------------------------------------------------- */
IF OBJECT_ID(N'dbo.GoiDichVu', N'U') IS NULL
CREATE TABLE dbo.GoiDichVu
(
    MaGoi     INT           IDENTITY(1,1) NOT NULL,
    TenGoi    NVARCHAR(100) NOT NULL,
    LoaiGoi   NVARCHAR(10)  NOT NULL,                           -- (Gym, Yoga, PT 1-1, Spa)
    ThoiHan   TINYINT       NOT NULL,                           -- so thang {3, 6, 12}
    SoBuoiPT  SMALLINT      NULL,
    GiaBan    DECIMAL(15,0) NOT NULL,
    CONSTRAINT PK_GoiDichVu PRIMARY KEY CLUSTERED (MaGoi),
    CONSTRAINT UQ_GoiDichVu_TenGoi UNIQUE (TenGoi),             -- RB-31, RB-33
    CONSTRAINT CK_GoiDichVu_Loai CHECK (LoaiGoi IN (N'Gym', N'Yoga', N'PT 1-1', N'Spa')), -- RB-37
    CONSTRAINT CK_GoiDichVu_ThoiHan CHECK (ThoiHan IN (3, 6, 12)),                         -- RB-37
    CONSTRAINT CK_GoiDichVu_Gia CHECK (GiaBan > 0),                                        -- RB-37
    CONSTRAINT CK_GoiDichVu_SoBuoiPT CHECK                                                 -- RB-38
        ( (LoaiGoi = N'PT 1-1' AND SoBuoiPT IS NOT NULL AND SoBuoiPT > 0)
       OR (LoaiGoi <> N'PT 1-1' AND SoBuoiPT IS NULL) )
);
GO



IF OBJECT_ID(N'dbo.ChiNhanh', N'U') IS NULL
CREATE TABLE dbo.ChiNhanh
(
    MaCN       INT           NOT NULL,
    TenCN      NVARCHAR(100) NOT NULL,
    TrangThai  NVARCHAR(20)  NOT NULL CONSTRAINT DF_stub_ChiNhanh_TT DEFAULT (N'Đang hoạt động'),
    CONSTRAINT PK_ChiNhanh PRIMARY KEY CLUSTERED (MaCN)
);
GO

IF OBJECT_ID(N'dbo.NhanVien', N'U') IS NULL
CREATE TABLE dbo.NhanVien
(
    MaNV   INT           NOT NULL,
    HoTen  NVARCHAR(100) NOT NULL,
    CONSTRAINT PK_NhanVien PRIMARY KEY CLUSTERED (MaNV)
);
GO

IF OBJECT_ID(N'dbo.HoaDon', N'U') IS NULL
CREATE TABLE dbo.HoaDon
(
    MaHD                INT           IDENTITY(1,1) NOT NULL,
    NgayLap             DATETIME2(0)  NOT NULL,
    MaNVLap             INT           NOT NULL,
    MaHV                INT           NULL,                       -- NULL = khach vang lai
    MaCN                INT           NOT NULL,
    GiamGia             DECIMAL(15,0) NOT NULL CONSTRAINT DF_stub_HoaDon_GG DEFAULT (0),
    HinhThucThanhToan   NVARCHAR(10)  NOT NULL,
    CONSTRAINT PK_HoaDon PRIMARY KEY CLUSTERED (MaHD),
    CONSTRAINT FK_HoaDon_NhanVien FOREIGN KEY (MaNVLap) REFERENCES dbo.NhanVien (MaNV),
    CONSTRAINT FK_HoaDon_HoiVien  FOREIGN KEY (MaHV)    REFERENCES dbo.HoiVien (MaHV),
    CONSTRAINT FK_HoaDon_ChiNhanh FOREIGN KEY (MaCN)    REFERENCES dbo.ChiNhanh (MaCN),
    CONSTRAINT CK_HoaDon_HTTT CHECK (HinhThucThanhToan IN (N'Tiền mặt', N'VNPay', N'Thẻ'))
);
GO

IF OBJECT_ID(N'dbo.ChiTietHoaDon', N'U') IS NULL
CREATE TABLE dbo.ChiTietHoaDon
(
    MaHD      INT           NOT NULL,
    STT       SMALLINT      NOT NULL,
    DonGia    DECIMAL(15,0) NOT NULL,
    SoLuong   INT           NOT NULL,
    ThoiGianLap DATETIME2(0) NOT NULL
        CONSTRAINT DF_stub_ChiTietHoaDon_ThoiGianLap DEFAULT (GETDATE()),
    CONSTRAINT PK_ChiTietHoaDon PRIMARY KEY CLUSTERED (MaHD, STT),
    CONSTRAINT FK_ChiTietHoaDon_HoaDon FOREIGN KEY (MaHD) REFERENCES dbo.HoaDon (MaHD),
    CONSTRAINT CK_ChiTietHoaDon_DonGia CHECK (DonGia >= 0),
    CONSTRAINT CK_ChiTietHoaDon_SoLuong CHECK (SoLuong > 0)
);
GO

IF OBJECT_ID(N'dbo.ChiTietHoaDonGoi', N'U') IS NULL
CREATE TABLE dbo.ChiTietHoaDonGoi
(
    MaHD   INT       NOT NULL,
    STT    SMALLINT  NOT NULL,
    MaGoi  INT       NOT NULL,
    CONSTRAINT PK_ChiTietHoaDonGoi PRIMARY KEY CLUSTERED (MaHD, STT),
    CONSTRAINT FK_CTHDGoi_CTHD FOREIGN KEY (MaHD, STT) REFERENCES dbo.ChiTietHoaDon (MaHD, STT),
    CONSTRAINT FK_CTHDGoi_Goi  FOREIGN KEY (MaGoi) REFERENCES dbo.GoiDichVu (MaGoi)
    -- [CHUA VIET - file 02] RB-43: dong goi phai co SoLuong = 1.
    -- [CHUA VIET - file 02] RB-42: HoaDon co dong goi thi MaHV NOT NULL.
);
GO


/* ---------------------------------------------------------------------
   GoiDaMua  (RB-35, RB-39, RB-42, RB-45, RB-49, RB-50, RB-115)
             -- phi chuan hoa co chu dich (1NF)
   --------------------------------------------------------------------- */
IF OBJECT_ID(N'dbo.GoiDaMua', N'U') IS NULL
CREATE TABLE dbo.GoiDaMua
(
    MaGoiDM     INT           IDENTITY(1,1) NOT NULL,
    NgayBatDau  DATE          NOT NULL,
    NgayHetHan  DATE          NOT NULL,
    TrangThai   NVARCHAR(12)  NOT NULL
        CONSTRAINT DF_GoiDaMua_TrangThai DEFAULT (N'Còn hiệu lực'),
    SoBuoiConLai SMALLINT     NULL,                              -- D25: chi PT 1-1 = SoBuoiPT; con lai NULL
    MaHV        INT           NOT NULL,
    MaGoi       INT           NOT NULL,
    MaHD        INT           NOT NULL,
    STT         SMALLINT      NOT NULL,
    CONSTRAINT PK_GoiDaMua PRIMARY KEY CLUSTERED (MaGoiDM),
    CONSTRAINT UQ_GoiDaMua_MaGoiDM_MaHV UNIQUE (MaGoiDM, MaHV),          -- D09
    CONSTRAINT UQ_GoiDaMua_MaHD_STT     UNIQUE (MaHD, STT),              -- RB-35
    CONSTRAINT CK_GoiDaMua_TrangThai CHECK (TrangThai IN (N'Còn hiệu lực', N'Hết hạn')), -- RB-39
    CONSTRAINT CK_GoiDaMua_Ngay CHECK (NgayHetHan > NgayBatDau),
    CONSTRAINT CK_GoiDaMua_SoBuoiConLai CHECK (SoBuoiConLai IS NULL OR SoBuoiConLai >= 0),   -- RB-115
    CONSTRAINT FK_GoiDaMua_HoiVien FOREIGN KEY (MaHV)
        REFERENCES dbo.HoiVien (MaHV) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_GoiDaMua_GoiDichVu FOREIGN KEY (MaGoi)
        REFERENCES dbo.GoiDichVu (MaGoi) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_GoiDaMua_CTHDGoi FOREIGN KEY (MaHD, STT)
        REFERENCES dbo.ChiTietHoaDonGoi (MaHD, STT) ON DELETE NO ACTION ON UPDATE NO ACTION
);
GO

/* ---------------------------------------------------------------------
   LichSuDiem  (RB-35, RB-41, RB-47, RB-50) -- so cai append-only
   --------------------------------------------------------------------- */
IF OBJECT_ID(N'dbo.LichSuDiem', N'U') IS NULL
CREATE TABLE dbo.LichSuDiem
(
    MaHD          INT          NOT NULL,
    MaHV          INT          NOT NULL,
    ThoiDiem      DATETIME2(0) NOT NULL,
    SoDiem        INT          NOT NULL,
    TrangThaiXet  NVARCHAR(10) NOT NULL
        CONSTRAINT DF_LichSuDiem_TrangThaiXet DEFAULT (N'Còn hạn'),
    CONSTRAINT PK_LichSuDiem PRIMARY KEY CLUSTERED (MaHD),
    CONSTRAINT CK_LichSuDiem_SoDiem CHECK (SoDiem > 0),                                  -- RB-35, RB-41
    CONSTRAINT CK_LichSuDiem_TrangThai CHECK (TrangThaiXet IN (N'Còn hạn', N'Hết hạn')), -- RB-41
    CONSTRAINT FK_LichSuDiem_HoaDon FOREIGN KEY (MaHD)
        REFERENCES dbo.HoaDon (MaHD) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_LichSuDiem_HoiVien FOREIGN KEY (MaHV)
        REFERENCES dbo.HoiVien (MaHV) ON DELETE NO ACTION ON UPDATE NO ACTION
);
GO