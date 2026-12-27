/* =====================================================================
   03_seed_transactions.sql - FitLife Hub / GD2
   [OWNER: Thao/Thien] Seed du lieu giao dich: SanPham, ThietBi, TonKho,
   HoaDon, ChiTietHoaDon, ChiTietHoaDonGoi, ChiTietHoaDonSP, GoiDaMua,
   LichSuDiem.

   Yeu cau:
   - >= 70.000 dong cho HoaDon, ChiTietHoaDon, GoiDaMua, LichSuDiem.
   - Kiem tra khoa ngoai: tat ca FK phai tro toi ban ghi cha ton tai.
   - Idempotent cho du lieu danh muc (SanPham, ThietBi, TonKho).
   - Chay bang sqlcmd (-f 65001 UTF-8).

   Thu tu chay: sau 01_schema/01_tables.sql, 03_seed/01_seed_catalog.sql,
                03_seed/02_seed_master.sql.
   (Co the chay doc lap; script tu dam bao ChiNhanh/NhanVien/ThietBi toi thieu neu thieu.)
   ===================================================================== */

USE FitLifeHub;
GO
SET NOCOUNT ON;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* ---------------------------------------------------------------------
   Bien cau hinh kich thuoc du lieu (co the chinh)
   --------------------------------------------------------------------- */
DECLARE @SoHoaDonGoi INT = 80000;  /* >= 70000 => GoiDaMua/LichSuDiem >= 70000 */
DECLARE @SoHoaDonSP  INT = 10000;  /* hoa don ban le (co them SP line) */

IF OBJECT_ID('tempdb..#Cfg') IS NOT NULL DROP TABLE #Cfg;
CREATE TABLE #Cfg (SoHoaDonGoi INT NOT NULL, SoHoaDonSP INT NOT NULL);
INSERT INTO #Cfg VALUES (@SoHoaDonGoi, @SoHoaDonSP);
GO

/* ---------------------------------------------------------------------
   0) Prereq toi thieu: ChiNhanh + NhanVien (idempotent)
      (deploy chuan co the da co; 05_seed_roles_hr_pt.sql cung seed cac bang nay)
   --------------------------------------------------------------------- */
INSERT INTO dbo.ChiNhanh (MaCN, TenCN, DiaChi, SDT, GioMo, GioDong, SucChua, TrangThai)
SELECT v.MaCN, v.TenCN, N'Dia chi ' + v.TenCN,
       '090' + RIGHT('0000000' + CAST(v.MaCN AS VARCHAR(7)), 7),
       '06:00:00', '22:00:00', 200, N'Đang hoạt động'
FROM (VALUES
    (1,  N'Chi nhánh 01'), (2,  N'Chi nhánh 02'), (3,  N'Chi nhánh 03'),
    (4,  N'Chi nhánh 04'), (5,  N'Chi nhánh 05'), (6,  N'Chi nhánh 06'),
    (7,  N'Chi nhánh 07'), (8,  N'Chi nhánh 08'), (9,  N'Chi nhánh 09'),
    (10, N'Chi nhánh 10'), (11, N'Chi nhánh 11'), (12, N'Chi nhánh 12')
) AS v(MaCN, TenCN)
WHERE NOT EXISTS (SELECT 1 FROM dbo.ChiNhanh c WHERE c.MaCN = v.MaCN);
GO

;WITH so AS (
    SELECT TOP (120) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS MaNV
    FROM sys.all_objects a CROSS JOIN sys.all_objects b
)
INSERT INTO dbo.NhanVien (MaNV, HoTen, SDT, LuongCoBan, TrangThai, ChucVu)
SELECT so.MaNV,
       N'NV ' + RIGHT(N'000' + CAST(so.MaNV AS NVARCHAR(3)), 3),
       '091' + RIGHT('0000000' + CAST(so.MaNV AS VARCHAR(7)), 7),
       10000000,
       N'Đang làm',
       CASE WHEN so.MaNV <= 60 THEN N'HLV'
            WHEN so.MaNV <= 80 THEN N'Lễ tân'
            WHEN so.MaNV <= 100 THEN N'Nhân viên bán hàng'
            ELSE N'Quản lý chi nhánh' END
FROM so
WHERE NOT EXISTS (SELECT 1 FROM dbo.NhanVien nv WHERE nv.MaNV = so.MaNV);
GO

/* ---------------------------------------------------------------------
   1) SanPham - danh muc san pham ban le (khong FK)
   --------------------------------------------------------------------- */
IF NOT EXISTS (SELECT 1 FROM dbo.SanPham)
BEGIN
    ;WITH nums AS (
        SELECT TOP (100) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
        FROM sys.all_objects a CROSS JOIN sys.all_objects b
    )
    INSERT INTO dbo.SanPham (TenSP, GiaBan, LoaiSP)
    SELECT
        N'San pham ' + RIGHT(N'000' + CAST(n AS NVARCHAR(3)), 3),
        CAST(((n * 37) % 500 + 10) * 10000 AS DECIMAL(15,0)),
        CASE n % 5
            WHEN 0 THEN N'Thuc pham'
            WHEN 1 THEN N'Do uong'
            WHEN 2 THEN N'The thao'
            WHEN 3 THEN N'Lam dep'
            ELSE N'Phu kien'
        END
    FROM nums;
END
GO

/* ---------------------------------------------------------------------
   2) ThietBi - thiet bi quet QR theo chi nhanh
   FK: MaCN -> ChiNhanh
   --------------------------------------------------------------------- */
IF NOT EXISTS (SELECT 1 FROM dbo.ThietBi)
BEGIN
    ;WITH nums AS (
        SELECT TOP (60) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
        FROM sys.all_objects a CROSS JOIN sys.all_objects b
    )
    INSERT INTO dbo.ThietBi (MaThietBi, TenThietBi, MaCN, TrangThai)
    SELECT
        'QR' + RIGHT('000' + CAST(((n - 1) % 12) + 1 AS VARCHAR(3)), 3)
             + RIGHT('00' + CAST((n - 1) / 12 + 1 AS VARCHAR(2)), 2),
        N'May quet QR ' + RIGHT(N'000' + CAST(n AS NVARCHAR(3)), 3),
        ((n - 1) % 12) + 1,
        N'Hoạt động'
    FROM nums;
END
GO

/* ---------------------------------------------------------------------
   3) TonKho - ton kho san pham theo chi nhanh
   FK: MaSP -> SanPham, MaCN -> ChiNhanh
   --------------------------------------------------------------------- */
IF NOT EXISTS (SELECT 1 FROM dbo.TonKho)
BEGIN
    INSERT INTO dbo.TonKho (MaSP, MaCN, SoLuongTon)
    SELECT sp.MaSP, cn.MaCN,
           CAST((ABS(CHECKSUM(sp.MaSP, cn.MaCN)) % 100) + 10 AS INT)
    FROM dbo.SanPham sp
    CROSS JOIN dbo.ChiNhanh cn;
END
GO

/* ---------------------------------------------------------------------
   4) TienIch + ChiNhanh_TienIch (toi thieu, idempotent)
   --------------------------------------------------------------------- */
INSERT INTO dbo.TienIch (TenTI)
SELECT v.TenTI
FROM (VALUES (N'Gym'), (N'Yoga'), (N'Personal Training'), (N'Spa/Sauna')) AS v(TenTI)
WHERE NOT EXISTS (SELECT 1 FROM dbo.TienIch t WHERE t.TenTI = v.TenTI);
GO

INSERT INTO dbo.ChiNhanh_TienIch (MaCN, MaTI)
SELECT cn.MaCN, t.MaTI
FROM dbo.ChiNhanh cn
CROSS JOIN dbo.TienIch t
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.ChiNhanh_TienIch x WHERE x.MaCN = cn.MaCN AND x.MaTI = t.MaTI
);
GO
/* ---------------------------------------------------------------------
   5) HoaDon + ChiTietHoaDon + ChiTietHoaDonGoi + GoiDaMua + LichSuDiem
   (idempotent theo marker [SEED-GD2] trong HoaDon + ton tai GoiDaMua/LichSuDiem)

   Chien luoc:
   - Tao 1 dong HoaDon + 1 dong ChiTietHoaDon + 1 dong ChiTietHoaDonGoi
     cho moi GoiDaMua seed (dam bao FK chuoi va >= 70k).
   - GoiDaMua: ~80% Con hieu luc, ~20% Het han (de filtered index V1 co y nghia).
   - LichSuDiem: 1 dong / HoaDon-goi (MaHD la PK), SoDiem > 0.
   --------------------------------------------------------------------- */

DECLARE @SoHoaDonGoi INT = (SELECT TOP 1 SoHoaDonGoi FROM #Cfg);
DECLARE @SoHoaDonSP  INT = (SELECT TOP 1 SoHoaDonSP  FROM #Cfg);
DECLARE @MaxHV INT = (SELECT MAX(MaHV) FROM dbo.HoiVien);
DECLARE @MinHV INT = (SELECT MIN(MaHV) FROM dbo.HoiVien);
DECLARE @CntHV INT = (SELECT COUNT(*) FROM dbo.HoiVien);
DECLARE @MaxCN INT = (SELECT MAX(MaCN) FROM dbo.ChiNhanh);
DECLARE @MinCN INT = (SELECT MIN(MaCN) FROM dbo.ChiNhanh);
DECLARE @CntCN INT = (SELECT COUNT(*) FROM dbo.ChiNhanh);
DECLARE @MaxNV INT = (SELECT MAX(MaNV) FROM dbo.NhanVien);
DECLARE @MinNV INT = (SELECT MIN(MaNV) FROM dbo.NhanVien);
DECLARE @CntNV INT = (SELECT COUNT(*) FROM dbo.NhanVien);
DECLARE @MaxGoi INT = (SELECT MAX(MaGoi) FROM dbo.GoiDichVu);
DECLARE @MinGoi INT = (SELECT MIN(MaGoi) FROM dbo.GoiDichVu);
DECLARE @CntGoi INT = (SELECT COUNT(*) FROM dbo.GoiDichVu);

IF @CntHV IS NULL OR @CntHV = 0 RAISERROR(N'Thieu HoiVien. Chay 03_seed/02_seed_master.sql truoc.', 16, 1);
IF @CntGoi IS NULL OR @CntGoi = 0 RAISERROR(N'Thieu GoiDichVu. Chay 03_seed/01_seed_catalog.sql truoc.', 16, 1);
IF @CntCN IS NULL OR @CntCN = 0 RAISERROR(N'Thieu ChiNhanh.', 16, 1);
IF @CntNV IS NULL OR @CntNV = 0 RAISERROR(N'Thieu NhanVien.', 16, 1);

IF EXISTS (SELECT 1 FROM dbo.GoiDaMua) OR EXISTS (SELECT 1 FROM dbo.LichSuDiem)
BEGIN
    PRINT N'  [SKIP] GoiDaMua/LichSuDiem da co du lieu -> bo qua sinh giao dich de dam bao idempotent.';
END
ELSE
BEGIN
    /* Map MaGoi lien tuc 1..N theo thu tu MaGoi */
    IF OBJECT_ID('tempdb..#GoiMap') IS NOT NULL DROP TABLE #GoiMap;
    CREATE TABLE #GoiMap (rn INT PRIMARY KEY, MaGoi INT NOT NULL, ThoiHan TINYINT NOT NULL, GiaBan DECIMAL(15,0) NOT NULL, SoBuoiPT SMALLINT NULL);
    INSERT INTO #GoiMap (rn, MaGoi, ThoiHan, GiaBan, SoBuoiPT)
    SELECT ROW_NUMBER() OVER (ORDER BY MaGoi), MaGoi, ThoiHan, GiaBan, SoBuoiPT
    FROM dbo.GoiDichVu;

    IF OBJECT_ID('tempdb..#CNMap') IS NOT NULL DROP TABLE #CNMap;
    CREATE TABLE #CNMap (rn INT PRIMARY KEY, MaCN INT NOT NULL);
    INSERT INTO #CNMap (rn, MaCN) SELECT ROW_NUMBER() OVER (ORDER BY MaCN), MaCN FROM dbo.ChiNhanh;

    IF OBJECT_ID('tempdb..#NVMap') IS NOT NULL DROP TABLE #NVMap;
    CREATE TABLE #NVMap (rn INT PRIMARY KEY, MaNV INT NOT NULL);
    INSERT INTO #NVMap (rn, MaNV) SELECT ROW_NUMBER() OVER (ORDER BY MaNV), MaNV FROM dbo.NhanVien;

    DECLARE @Today DATE = CAST(GETDATE() AS DATE);

    IF OBJECT_ID('tempdb..#HDGoi') IS NOT NULL DROP TABLE #HDGoi;
    CREATE TABLE #HDGoi (MaHD INT PRIMARY KEY, MaHV INT NOT NULL, MaCN INT NOT NULL, NgayLap DATE NOT NULL, n INT NOT NULL);

    /* ---------- 5A. HoaDon goi (1 dong/hoa don) + capture MaHD ---------- */
    ;WITH nums AS (
        SELECT TOP (@SoHoaDonGoi) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
        FROM sys.all_objects a CROSS JOIN sys.all_objects b CROSS JOIN sys.all_objects c
    ),
    src AS (
        SELECT
            n,
            @MinHV + ((n - 1) % @CntHV) AS MaHV,
            cn.MaCN,
            nv.MaNV,
            DATEADD(DAY, -((n * 7) % 730), @Today) AS NgayLapDate
        FROM nums
        JOIN #CNMap cn ON cn.rn = ((n - 1) % @CntCN) + 1
        JOIN #NVMap nv ON nv.rn = ((n - 1) % @CntNV) + 1
    )
    INSERT INTO dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
    OUTPUT inserted.MaHD, inserted.MaHV, inserted.MaCN, inserted.NgayLap, 0
    INTO #HDGoi (MaHD, MaHV, MaCN, NgayLap, n)
    SELECT
        s.NgayLapDate,
        s.MaNV,
        s.MaHV,
        s.MaCN,
        0,
        CASE (s.n % 3) WHEN 0 THEN N'Tiền mặt' WHEN 1 THEN N'VNPay' ELSE N'Thẻ' END
    FROM src s;

    ;WITH x AS (
        SELECT MaHD, ROW_NUMBER() OVER (ORDER BY MaHD) AS rn FROM #HDGoi
    )
    UPDATE g SET n = x.rn FROM #HDGoi g JOIN x ON x.MaHD = g.MaHD;

    /* ---------- 5B. ChiTietHoaDon + ChiTietHoaDonGoi ---------- */
    INSERT INTO dbo.ChiTietHoaDon (MaHD, STT, DonGia, SoLuong, ThoiGianLap)
    SELECT h.MaHD, CAST(1 AS SMALLINT), g.GiaBan, 1, CAST(h.NgayLap AS DATETIME2(0))
    FROM #HDGoi h
    JOIN #GoiMap g ON g.rn = ((h.n * 13) % @CntGoi) + 1;

    INSERT INTO dbo.ChiTietHoaDonGoi (MaHD, STT, MaGoi)
    SELECT h.MaHD, CAST(1 AS SMALLINT), g.MaGoi
    FROM #HDGoi h
    JOIN #GoiMap g ON g.rn = ((h.n * 13) % @CntGoi) + 1;

    /* ---------- 5C. GoiDaMua (1-1 voi ChiTietHoaDonGoi vua tao) ---------- */
    INSERT INTO dbo.GoiDaMua (NgayBatDau, NgayHetHan, TrangThai, SoBuoiConLai, MaHV, MaGoi, MaHD, STT)
    SELECT
        h.NgayLap AS NgayBatDau,
        DATEADD(MONTH, g.ThoiHan, h.NgayLap) AS NgayHetHan,
        CASE WHEN (h.n % 10) < 8 THEN N'Còn hiệu lực' ELSE N'Hết hạn' END AS TrangThai,
        g.SoBuoiPT AS SoBuoiConLai,
        h.MaHV,
        g.MaGoi,
        h.MaHD,
        CAST(1 AS SMALLINT)
    FROM #HDGoi h
    JOIN #GoiMap g ON g.rn = ((h.n * 13) % @CntGoi) + 1;

    /* ---------- 5D. LichSuDiem (1 dong / hoa don goi, MaHD la PK) ---------- */
    INSERT INTO dbo.LichSuDiem (MaHD, MaHV, ThoiDiem, SoDiem, TrangThaiXet)
    SELECT
        h.MaHD,
        h.MaHV,
        CAST(h.NgayLap AS DATETIME2(0)),
        ((h.n * 17) % 20) + 1 AS SoDiem, -- 1..20 diem, > 0
        CASE WHEN (h.n % 10) < 9 THEN N'Còn hạn' ELSE N'Hết hạn' END
    FROM #HDGoi h
    WHERE NOT EXISTS (SELECT 1 FROM dbo.LichSuDiem ls WHERE ls.MaHD = h.MaHD);

    PRINT N'  [SEED] Da sinh HoaDon(goi)+CTHD+CTHDGoi+GoiDaMua+LichSuDiem: ' + CAST(@SoHoaDonGoi AS NVARCHAR(20));

    /* ---------- 5E. HoaDon ban le (SP) + ChiTietHoaDonSP ---------- */
    IF @SoHoaDonSP > 0 AND EXISTS (SELECT 1 FROM dbo.SanPham)
    BEGIN
        IF OBJECT_ID('tempdb..#SPMap') IS NOT NULL DROP TABLE #SPMap;
        CREATE TABLE #SPMap (rn INT PRIMARY KEY, MaSP INT NOT NULL, GiaBan DECIMAL(15,0) NOT NULL);
        INSERT INTO #SPMap (rn, MaSP, GiaBan)
        SELECT ROW_NUMBER() OVER (ORDER BY MaSP), MaSP, GiaBan FROM dbo.SanPham;
        DECLARE @CntSP INT = (SELECT COUNT(*) FROM #SPMap);

        IF OBJECT_ID('tempdb..#HDSP') IS NOT NULL DROP TABLE #HDSP;
        CREATE TABLE #HDSP (MaHD INT PRIMARY KEY, NgayLap DATE NOT NULL, n INT NOT NULL);

        ;WITH nums AS (
            SELECT TOP (@SoHoaDonSP) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
            FROM sys.all_objects a CROSS JOIN sys.all_objects b CROSS JOIN sys.all_objects c
        ),
        src AS (
            SELECT n,
                   @MinHV + ((n * 3) % @CntHV) AS MaHV,
                   cn.MaCN,
                   nv.MaNV,
                   DATEADD(DAY, -((n * 5) % 365), @Today) AS NgayLapDate,
                   ((n * 19) % @CntSP) + 1 AS SPRn
            FROM nums
            JOIN #CNMap cn ON cn.rn = ((n * 7 - 1) % @CntCN) + 1
            JOIN #NVMap nv ON nv.rn = ((n * 11 - 1) % @CntNV) + 1
        )
        INSERT INTO dbo.HoaDon (NgayLap, MaNVLap, MaHV, MaCN, GiamGia, HinhThucThanhToan)
        OUTPUT inserted.MaHD, inserted.NgayLap, 0
        INTO #HDSP (MaHD, NgayLap, n)
        SELECT s.NgayLapDate, s.MaNV, s.MaHV, s.MaCN, 0,
               CASE (s.n % 3) WHEN 0 THEN N'Tiền mặt' WHEN 1 THEN N'VNPay' ELSE N'Thẻ' END
        FROM src s;

        ;WITH x AS (SELECT MaHD, ROW_NUMBER() OVER (ORDER BY MaHD) AS rn FROM #HDSP)
        UPDATE h SET n = x.rn FROM #HDSP h JOIN x ON x.MaHD = h.MaHD;

        INSERT INTO dbo.ChiTietHoaDon (MaHD, STT, DonGia, SoLuong, ThoiGianLap)
        SELECT h.MaHD, CAST(1 AS SMALLINT), sp.GiaBan, ((h.n % 3) + 1), CAST(h.NgayLap AS DATETIME2(0))
        FROM #HDSP h
        JOIN #SPMap sp ON sp.rn = ((h.n * 19) % @CntSP) + 1;

        INSERT INTO dbo.ChiTietHoaDonSP (MaHD, STT, MaSP)
        SELECT h.MaHD, CAST(1 AS SMALLINT), sp.MaSP
        FROM #HDSP h
        JOIN #SPMap sp ON sp.rn = ((h.n * 19) % @CntSP) + 1;

        PRINT N'  [SEED] Da sinh HoaDon(SP)+CTHD+CTHDSP: ' + CAST(@SoHoaDonSP AS NVARCHAR(20));
        DROP TABLE #SPMap;
        DROP TABLE #HDSP;
    END

    DROP TABLE #GoiMap;
    DROP TABLE #CNMap;
    DROP TABLE #NVMap;
    DROP TABLE IF EXISTS #HDGoi;
END
GO

DROP TABLE IF EXISTS #Cfg;
GO

/* ---------------------------------------------------------------------
   6) BAO CAO SO DONG + KIEM TRA FK MO COI (tat ca phai = 0)
   --------------------------------------------------------------------- */
PRINT N'== [03] SO DONG THUC TE ==';
SELECT N'SanPham' AS Bang, COUNT(*) AS SoDong FROM dbo.SanPham
UNION ALL SELECT N'ThietBi', COUNT(*) FROM dbo.ThietBi
UNION ALL SELECT N'TonKho', COUNT(*) FROM dbo.TonKho
UNION ALL SELECT N'HoaDon', COUNT(*) FROM dbo.HoaDon
UNION ALL SELECT N'ChiTietHoaDon', COUNT(*) FROM dbo.ChiTietHoaDon
UNION ALL SELECT N'ChiTietHoaDonGoi', COUNT(*) FROM dbo.ChiTietHoaDonGoi
UNION ALL SELECT N'ChiTietHoaDonSP', COUNT(*) FROM dbo.ChiTietHoaDonSP
UNION ALL SELECT N'GoiDaMua', COUNT(*) FROM dbo.GoiDaMua
UNION ALL SELECT N'LichSuDiem', COUNT(*) FROM dbo.LichSuDiem;
GO

PRINT N'== [03] KIEM TRA FK MO COI (tat ca phai = 0) ==';
SELECT N'FK_ThietBi_ChiNhanh' AS KiemTra, COUNT(*) AS MoCoi FROM dbo.ThietBi t LEFT JOIN dbo.ChiNhanh c ON c.MaCN=t.MaCN WHERE c.MaCN IS NULL
UNION ALL SELECT N'FK_TonKho_SanPham', COUNT(*) FROM dbo.TonKho k LEFT JOIN dbo.SanPham s ON s.MaSP=k.MaSP WHERE s.MaSP IS NULL
UNION ALL SELECT N'FK_TonKho_ChiNhanh', COUNT(*) FROM dbo.TonKho k LEFT JOIN dbo.ChiNhanh c ON c.MaCN=k.MaCN WHERE c.MaCN IS NULL
UNION ALL SELECT N'FK_HoaDon_HoiVien', COUNT(*) FROM dbo.HoaDon h LEFT JOIN dbo.HoiVien hv ON hv.MaHV=h.MaHV WHERE h.MaHV IS NOT NULL AND hv.MaHV IS NULL
UNION ALL SELECT N'FK_HoaDon_NhanVien', COUNT(*) FROM dbo.HoaDon h LEFT JOIN dbo.NhanVien nv ON nv.MaNV=h.MaNVLap WHERE nv.MaNV IS NULL
UNION ALL SELECT N'FK_HoaDon_ChiNhanh', COUNT(*) FROM dbo.HoaDon h LEFT JOIN dbo.ChiNhanh c ON c.MaCN=h.MaCN WHERE c.MaCN IS NULL
UNION ALL SELECT N'FK_CTHD_HoaDon', COUNT(*) FROM dbo.ChiTietHoaDon ct LEFT JOIN dbo.HoaDon h ON h.MaHD=ct.MaHD WHERE h.MaHD IS NULL
UNION ALL SELECT N'FK_CTHDGoi_CTHD', COUNT(*) FROM dbo.ChiTietHoaDonGoi g LEFT JOIN dbo.ChiTietHoaDon ct ON ct.MaHD=g.MaHD AND ct.STT=g.STT WHERE ct.MaHD IS NULL
UNION ALL SELECT N'FK_CTHDGoi_GoiDV', COUNT(*) FROM dbo.ChiTietHoaDonGoi g LEFT JOIN dbo.GoiDichVu dv ON dv.MaGoi=g.MaGoi WHERE dv.MaGoi IS NULL
UNION ALL SELECT N'FK_CTHDSP_CTHD', COUNT(*) FROM dbo.ChiTietHoaDonSP sp LEFT JOIN dbo.ChiTietHoaDon ct ON ct.MaHD=sp.MaHD AND ct.STT=sp.STT WHERE ct.MaHD IS NULL
UNION ALL SELECT N'FK_CTHDSP_SanPham', COUNT(*) FROM dbo.ChiTietHoaDonSP sp LEFT JOIN dbo.SanPham s ON s.MaSP=sp.MaSP WHERE s.MaSP IS NULL
UNION ALL SELECT N'FK_GoiDaMua_HoiVien', COUNT(*) FROM dbo.GoiDaMua g LEFT JOIN dbo.HoiVien hv ON hv.MaHV=g.MaHV WHERE hv.MaHV IS NULL
UNION ALL SELECT N'FK_GoiDaMua_GoiDV', COUNT(*) FROM dbo.GoiDaMua g LEFT JOIN dbo.GoiDichVu dv ON dv.MaGoi=g.MaGoi WHERE dv.MaGoi IS NULL
UNION ALL SELECT N'FK_GoiDaMua_CTHDGoi', COUNT(*) FROM dbo.GoiDaMua g LEFT JOIN dbo.ChiTietHoaDonGoi ct ON ct.MaHD=g.MaHD AND ct.STT=g.STT WHERE ct.MaHD IS NULL
UNION ALL SELECT N'FK_LichSuDiem_HoaDon', COUNT(*) FROM dbo.LichSuDiem ls LEFT JOIN dbo.HoaDon h ON h.MaHD=ls.MaHD WHERE h.MaHD IS NULL
UNION ALL SELECT N'FK_LichSuDiem_HoiVien', COUNT(*) FROM dbo.LichSuDiem ls LEFT JOIN dbo.HoiVien hv ON hv.MaHV=ls.MaHV WHERE hv.MaHV IS NULL;
GO
