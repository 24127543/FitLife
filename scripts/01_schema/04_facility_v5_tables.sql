/* =====================================================================
   04_facility_v5_tables.sql - FitLife Hub / GD2
   [OWNER: TAI] Module 1 [V5]: KB-08, KB-09 (KT-06 / DM-08)
   - Khong sua 01_tables.sql; moi CREATE co IF OBJECT_ID(...) IS NULL.
   - Demo dung khoa INT khop stub ChiNhanh(MaCN INT), NhanVien(MaNV INT)
     (bao cao GD2 ghi varchar(10) -> ghi chu anh xa khi chuyen so lieu).
   - LichHenPT_V5Bench la bang mo phong LichHenPT cua Tony (>= 70.000 dong)
     de do KT-06 khong phu thuoc tien do Module 3.
   ===================================================================== */
USE FitLifeHub;
GO
SET NOCOUNT ON;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* 1) HLV - bang con cua NhanVien (RB-04) */
IF OBJECT_ID(N'dbo.HLV', N'U') IS NULL
CREATE TABLE dbo.HLV
(
    MaNV INT NOT NULL,
    CONSTRAINT PK_HLV PRIMARY KEY CLUSTERED (MaNV),
    CONSTRAINT FK_HLV_MaNV FOREIGN KEY (MaNV) REFERENCES dbo.NhanVien (MaNV)
);
GO

/* 2) LichSuCongTac - lich su cong tac theo khoang ngay (RB-08,09,12,13,21) */
IF OBJECT_ID(N'dbo.LichSuCongTac', N'U') IS NULL
CREATE TABLE dbo.LichSuCongTac
(
    MaNV        INT   NOT NULL,
    NgayBatDau  DATE  NOT NULL,
    MaCN        INT   NOT NULL,
    NgayKetThuc DATE  NULL,                     -- NULL = ban dang mo (RB-08)
    CONSTRAINT PK_LichSuCongTac PRIMARY KEY CLUSTERED (MaNV, NgayBatDau),
    CONSTRAINT FK_LichSuCongTac_MaNV FOREIGN KEY (MaNV) REFERENCES dbo.NhanVien (MaNV),
    CONSTRAINT FK_LichSuCongTac_MaCN FOREIGN KEY (MaCN) REFERENCES dbo.ChiNhanh (MaCN),
    CONSTRAINT CK_LichSuCongTac_Khoang CHECK (NgayKetThuc IS NULL OR NgayKetThuc >= NgayBatDau)
);
GO

-- RB-08: moi NV chi co 1 ban cong tac dang mo (chong lap/khe ho xu ly bang TRG_LichSuCongTac_KhoangCongTac)
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = N'IX_LichSuCongTac_MaNV_DangMo'
      AND object_id = OBJECT_ID(N'dbo.LichSuCongTac')
)
CREATE UNIQUE NONCLUSTERED INDEX IX_LichSuCongTac_MaNV_DangMo
    ON dbo.LichSuCongTac (MaNV)
    WHERE NgayKetThuc IS NULL;
GO

/* 3) MucHoaHongPT - append-only (RB-24,25,27) */
IF OBJECT_ID(N'dbo.MucHoaHongPT', N'U') IS NULL
CREATE TABLE dbo.MucHoaHongPT
(
    NgayApDung DATE           NOT NULL,
    SoTien     DECIMAL(18,0)  NOT NULL,
    CONSTRAINT PK_MucHoaHongPT PRIMARY KEY CLUSTERED (NgayApDung),
    CONSTRAINT CK_MucHoaHongPT_SoTien CHECK (SoTien > 0)
);
GO

/* 4) KyHoaHong - ky tinh hoa hong (RB-23,25,28,29) */
IF OBJECT_ID(N'dbo.KyHoaHong', N'U') IS NULL
CREATE TABLE dbo.KyHoaHong
(
    Thang       TINYINT      NOT NULL,
    Nam         SMALLINT     NOT NULL,
    NgayApDung  DATE         NOT NULL,
    TrangThai   NVARCHAR(20) NOT NULL
        CONSTRAINT DF_KyHoaHong_TrangThai DEFAULT (N'Chưa chốt'),
    CONSTRAINT PK_KyHoaHong PRIMARY KEY CLUSTERED (Thang, Nam),
    CONSTRAINT CK_KyHoaHong_Thang CHECK (Thang BETWEEN 1 AND 12),
    CONSTRAINT CK_KyHoaHong_TrangThai CHECK (TrangThai IN (N'Chưa chốt', N'Đã chốt')),
    CONSTRAINT FK_KyHoaHong_NgayApDung FOREIGN KEY (NgayApDung)
        REFERENCES dbo.MucHoaHongPT (NgayApDung)
);
GO

/* 5) HoaHongPT - TongHoaHong KHONG luu, tinh SoBuoi * SoTien khi truy van (RB-26) */
IF OBJECT_ID(N'dbo.HoaHongPT', N'U') IS NULL
CREATE TABLE dbo.HoaHongPT
(
    MaNV   INT      NOT NULL,
    MaCN   INT      NOT NULL,
    Thang  TINYINT  NOT NULL,
    Nam    SMALLINT NOT NULL,
    SoBuoi INT      NOT NULL,
    CONSTRAINT PK_HoaHongPT PRIMARY KEY CLUSTERED (MaNV, MaCN, Thang, Nam),
    CONSTRAINT FK_HoaHongPT_MaNV FOREIGN KEY (MaNV) REFERENCES dbo.HLV (MaNV),
    CONSTRAINT FK_HoaHongPT_MaCN FOREIGN KEY (MaCN) REFERENCES dbo.ChiNhanh (MaCN),
    CONSTRAINT FK_HoaHongPT_Ky   FOREIGN KEY (Thang, Nam) REFERENCES dbo.KyHoaHong (Thang, Nam),
    CONSTRAINT CK_HoaHongPT_SoBuoi CHECK (SoBuoi > 0)
);
GO

/* 6) LichHenPT_V5Bench - mo phong LichHenPT (Tony) de benchmark KT-06.
      Co MaCN de Baseline (sai RB-21) chay duoc; khi Tony nop LichHenPT that
      chi doi ten bang trong 30_test_facility.sql.
      CHUA tao filtered index o day: 30_test_facility.sql se tao sau 3 lan Baseline
      de dam bao cac cau hinh do khong giong nhau.                              */
IF OBJECT_ID(N'dbo.LichHenPT_V5Bench', N'U') IS NULL
CREATE TABLE dbo.LichHenPT_V5Bench
(
    MaLichHen        INT           IDENTITY(1,1) NOT NULL,
    MaHLV            INT           NOT NULL,
    MaCN             INT           NOT NULL,          -- CN ghi tren lich hen (Baseline dung, sai RB-21)
    ThoiGianBatDau   DATETIME2(3)  NOT NULL,
    TrangThai        NVARCHAR(20)  NOT NULL,
    CONSTRAINT PK_LichHenPT_V5Bench PRIMARY KEY CLUSTERED (MaLichHen),
    CONSTRAINT FK_LichHenPT_V5Bench_MaHLV FOREIGN KEY (MaHLV) REFERENCES dbo.HLV (MaNV),
    CONSTRAINT FK_LichHenPT_V5Bench_MaCN  FOREIGN KEY (MaCN)  REFERENCES dbo.ChiNhanh (MaCN),
    CONSTRAINT CK_LichHenPT_V5Bench_TrangThai
        CHECK (TrangThai IN (N'Đã đặt', N'Đã hoàn thành', N'Hủy'))
);
GO

IF EXISTS (
    SELECT 1
    FROM sys.check_constraints
    WHERE name = N'CK_LichHenPT_V5Bench_TrangThai'
      AND parent_object_id = OBJECT_ID(N'dbo.LichHenPT_V5Bench')
      AND definition NOT LIKE N'%N''Hủy''%'
)
OR NOT EXISTS (
    SELECT 1
    FROM sys.check_constraints
    WHERE name = N'CK_LichHenPT_V5Bench_TrangThai'
      AND parent_object_id = OBJECT_ID(N'dbo.LichHenPT_V5Bench')
)
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION;

        IF EXISTS (
            SELECT 1
            FROM sys.check_constraints
            WHERE name = N'CK_LichHenPT_V5Bench_TrangThai'
              AND parent_object_id = OBJECT_ID(N'dbo.LichHenPT_V5Bench')
        )
            ALTER TABLE dbo.LichHenPT_V5Bench
                DROP CONSTRAINT CK_LichHenPT_V5Bench_TrangThai;

        UPDATE dbo.LichHenPT_V5Bench
        SET TrangThai = CASE TrangThai
                            WHEN N'Đã hủy' THEN N'Hủy'
                            WHEN N'Chưa diễn ra' THEN N'Đã đặt'
                            ELSE TrangThai
                        END;

        ALTER TABLE dbo.LichHenPT_V5Bench WITH CHECK
            ADD CONSTRAINT CK_LichHenPT_V5Bench_TrangThai
            CHECK (TrangThai IN (N'Đã đặt', N'Đã hoàn thành', N'Hủy'));

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

SELECT name FROM sys.tables
WHERE is_ms_shipped = 0
  AND name IN (N'HLV', N'LichSuCongTac', N'MucHoaHongPT', N'KyHoaHong',
               N'HoaHongPT', N'LichHenPT_V5Bench')
ORDER BY name;
GO
