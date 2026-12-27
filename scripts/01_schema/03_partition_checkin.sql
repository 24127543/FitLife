-- OWNER: Tony
/*********************************************************************************
 * File:      03_partition_checkin.sql
 * Mục đích:  Tạo Partition Function/Scheme và bảng partitioned dbo.CheckIn.
 * Ghi chú:   CheckIn là bảng log lớn (300k-500k dòng) nên partition theo ThoiGianVao
 *            (theo tháng, RANGE RIGHT). Partition objects phải tồn tại trước bảng.
 *            LichHenPT và DanhGiaHLV giữ bảng gốc trong 01_tables.sql (không partition)
 *            để bảo toàn FK DanhGiaHLV(MaLichHen) -> LichHenPT(MaLichHen); các truy vấn
 *            LichHenPT dùng PK/index filtered theo thời gian.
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
