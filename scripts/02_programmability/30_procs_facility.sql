/* =====================================================================
   30_procs_facility.sql - FitLife Hub / GD2
   [OWNER: TAI] Module 1 [V5]: KB-08, KB-09 (7 doi tuong da chot o Chuong 3)
     - fn_XacDinhChiNhanhTaiNgay   (RB-08, RB-18, RB-21)
     - sp_DieuChuyenNhanVien       (RB-09,10,11,16,18)
     - sp_TinhHoaHongPT            (RB-19..RB-30)
     - sp_ChotKyHoaHong            (RB-16, RB-29)
     - TRG_LichSuCongTac_KhoangCongTac (RB-08,12,13,17)
     - TRG_MucHoaHongPT_AppendOnly     (RB-24, RB-27)
     - TRG_KyHoaHong_KhoaKyChot        (RB-16, RB-29)

   LU Y: sp_TinhHoaHongPT doc ten bang mo phong dbo.LichHenPT_V5Bench
         (cung cot lien quan voi LichHenPT cua Tony). Khi Tony nop
         LichHenPT that, chi doi ten bang nay thanh dbo.LichHenPT.
         TongHoaHong KHONG luu, tinh SoBuoi * SoTien khi truy van (RB-26).
   ===================================================================== */
USE FitLifeHub;
GO
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
SET NOCOUNT ON;
GO

/* ---------------------------------------------------------------------
   1) fn_XacDinhChiNhanhTaiNgay (KB-08, KB-09)
      Tra ve MaCN cua ban LichSuCongTac chua ngay @NgayD
      (khoang [NgayBatDau, NgayKetThuc], NgayKetThuc = NULL la dang mo).
   --------------------------------------------------------------------- */
CREATE OR ALTER FUNCTION dbo.fn_XacDinhChiNhanhTaiNgay
(
    @MaNV  INT,
    @NgayD DATE
)
RETURNS INT
AS
BEGIN
    DECLARE @MaCN INT = NULL;

    SELECT @MaCN = l.MaCN
    FROM dbo.LichSuCongTac AS l
    WHERE l.MaNV = @MaNV
      AND l.NgayBatDau <= @NgayD
      AND (l.NgayKetThuc IS NULL OR l.NgayKetThuc >= @NgayD);

    RETURN @MaCN;
END;
GO

/* ---------------------------------------------------------------------
   2) TRG_LichSuCongTac_KhoangCongTac (KB-08)
      Chan chong lap, khe ho va 2 ban dang mo cua cung nhan vien.
      Quy uoc: khoang inclusive hai dau; ban moi bat dau = NgayKetThuc + 1.
   --------------------------------------------------------------------- */
CREATE OR ALTER TRIGGER dbo.TRG_LichSuCongTac_KhoangCongTac
ON dbo.LichSuCongTac
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;

    /* 2a) Khong duoc chong lap khoang cua cung MaNV */
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        JOIN dbo.LichSuCongTac AS o
          ON o.MaNV = i.MaNV
         AND o.NgayBatDau <> i.NgayBatDau
         AND o.NgayBatDau <= ISNULL(i.NgayKetThuc, CONVERT(DATE, '9999-12-31'))
         AND ISNULL(o.NgayKetThuc, CONVERT(DATE, '9999-12-31')) >= i.NgayBatDau
    )
    BEGIN
        RAISERROR(N'RB-12/17: LichSuCongTac bi chong lap khoang cong tac.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    /* 2b) Khong duoc co khe ho voi ban ngay truoc (hoac ban truoc chua dong) */
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        CROSS APPLY (
            SELECT TOP (1) p.NgayKetThuc
            FROM dbo.LichSuCongTac AS p
            WHERE p.MaNV = i.MaNV
              AND p.NgayBatDau < i.NgayBatDau
            ORDER BY p.NgayBatDau DESC
        ) AS prev
        WHERE prev.NgayKetThuc IS NULL
           OR DATEADD(DAY, 1, prev.NgayKetThuc) <> i.NgayBatDau
    )
    BEGIN
        RAISERROR(N'RB-12/13: LichSuCongTac co khe ho hoac ban truoc chua dong.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    /* 2c) Khong duoc co khe ho voi ban ngay sau (hoac dong ban hien tai qua muon) */
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        CROSS APPLY (
            SELECT TOP (1) n.NgayBatDau
            FROM dbo.LichSuCongTac AS n
            WHERE n.MaNV = i.MaNV
              AND n.NgayBatDau > i.NgayBatDau
            ORDER BY n.NgayBatDau ASC
        ) AS nxt
        WHERE i.NgayKetThuc IS NULL
           OR DATEADD(DAY, 1, i.NgayKetThuc) <> nxt.NgayBatDau
    )
    BEGIN
        RAISERROR(N'RB-12/13: LichSuCongTac co khe ho truoc ban ke tiep.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    /* 2d) RB-08: moi MaNV chi co 1 ban dang mo (bo tro cho unique filtered index) */
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        WHERE i.NgayKetThuc IS NULL
          AND (
              SELECT COUNT(*)
              FROM dbo.LichSuCongTac AS x
              WHERE x.MaNV = i.MaNV
                AND x.NgayKetThuc IS NULL
          ) > 1
    )
    BEGIN
        RAISERROR(N'RB-08: Nhan vien khong the co hon 1 ban cong tac dang mo.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;
END;
GO

/* ---------------------------------------------------------------------
   3) sp_DieuChuyenNhanVien (KB-08)
      Dong ban dang mo tai ngay truoc @NgayApDung, mo ban moi tai @NgayApDung.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_DieuChuyenNhanVien
    @MaNV       INT,
    @MaCNMoi    INT,
    @NgayApDung DATE
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @MaNV IS NULL OR @MaCNMoi IS NULL OR @NgayApDung IS NULL
    BEGIN
        RAISERROR(N'RB-09/18: Thieu tham so dau vao.', 16, 1);
        RETURN;
    END;
    IF NOT EXISTS (SELECT 1 FROM dbo.NhanVien WHERE MaNV = @MaNV)
    BEGIN
        RAISERROR(N'RB-09: MaNV khong ton tai.', 16, 1);
        RETURN;
    END;
    IF NOT EXISTS (SELECT 1 FROM dbo.ChiNhanh WHERE MaCN = @MaCNMoi)
    BEGIN
        RAISERROR(N'RB-09: MaCNMoi khong ton tai.', 16, 1);
        RETURN;
    END;

    DECLARE @MaCNHienTai INT;
    SELECT @MaCNHienTai = l.MaCN
    FROM dbo.LichSuCongTac AS l
    WHERE l.MaNV = @MaNV
      AND l.NgayKetThuc IS NULL;

    IF @MaCNHienTai IS NULL
    BEGIN
        RAISERROR(N'RB-08/18: Khong tim thay ban cong tac dang mo cua nhan vien.', 16, 1);
        RETURN;
    END;
    IF @MaCNHienTai = @MaCNMoi
    BEGIN
        PRINT N'Nhan vien dang cong tac tai chinh chi nhanh nay; khong co gi thay doi.';
        RETURN 0;
    END;

    BEGIN TRANSACTION;
        UPDATE dbo.LichSuCongTac
        SET NgayKetThuc = DATEADD(DAY, -1, @NgayApDung)
        WHERE MaNV = @MaNV
          AND NgayKetThuc IS NULL;

        INSERT INTO dbo.LichSuCongTac (MaNV, NgayBatDau, MaCN, NgayKetThuc)
        VALUES (@MaNV, @NgayApDung, @MaCNMoi, NULL);
    COMMIT TRANSACTION;
    RETURN 0;
END;
GO

/* ---------------------------------------------------------------------
   4) TRG_MucHoaHongPT_AppendOnly (KB-09)
      Chi cho phep them muc moi; khong sua/xoa muc cu (RB-24, RB-27).
   --------------------------------------------------------------------- */
CREATE OR ALTER TRIGGER dbo.TRG_MucHoaHongPT_AppendOnly
ON dbo.MucHoaHongPT
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
    BEGIN
        RAISERROR(N'RB-24/27: MucHoaHongPT chi duoc them moi, khong duoc sua/xoa.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;
END;
GO

/* ---------------------------------------------------------------------
   5) TRG_KyHoaHong_KhoaKyChot (KB-09)
      Khoa khong cho them/sua/xoa HoaHongPT cua ky da chot (RB-16, RB-29).
   --------------------------------------------------------------------- */
CREATE OR ALTER TRIGGER dbo.TRG_KyHoaHong_KhoaKyChot
ON dbo.HoaHongPT
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1
        FROM (
            SELECT Thang, Nam FROM inserted
            UNION ALL
            SELECT Thang, Nam FROM deleted
        ) AS a
        JOIN dbo.KyHoaHong AS k
          ON k.Thang = a.Thang
         AND k.Nam   = a.Nam
        WHERE k.TrangThai = N'Đã chốt'
    )
    BEGIN
        RAISERROR(N'RB-16/29: Ky hoa hong da chot, khong the thay doi HoaHongPT.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;
END;
GO

/* ---------------------------------------------------------------------
   6) sp_TinhHoaHongPT (KB-09)
      - Chi lay buoi PT N'Đã hoàn thành' trong ky [@DauKy, @CuoiKy).
      - Gan MaCN theo fn_XacDinhChiNhanhTaiNgay tai ngay buoi day (RB-21).
      - Lay SoTien tu MucHoaHongPT co NgayApDung <= @DauKy gan nhat (RB-25).
      - Ky Chưa chốt: xoa-ghi lai toan bo, KHONG cong don (RB-28).
      - Khong luu TongHoaHong: tinh SoBuoi * SoTien khi truy van (RB-26).
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_TinhHoaHongPT
    @Thang TINYINT,
    @Nam   SMALLINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @Thang NOT BETWEEN 1 AND 12 OR @Nam < 2000
    BEGIN
        RAISERROR(N'RB-23: Thang/Nam khong hop le.', 16, 1);
        RETURN;
    END;

    DECLARE @TrangThai NVARCHAR(20);
    SELECT @TrangThai = k.TrangThai
    FROM dbo.KyHoaHong AS k
    WHERE k.Thang = @Thang AND k.Nam = @Nam;

    IF @TrangThai IS NULL
    BEGIN
        RAISERROR(N'RB-23: Ky hoa hong chua ton tai.', 16, 1);
        RETURN;
    END;
    IF @TrangThai = N'Đã chốt'
    BEGIN
        RAISERROR(N'RB-29: Ky hoa hong da chot, khong the tinh lai.', 16, 1);
        RETURN;
    END;

    DECLARE @DauKy  DATE = DATEFROMPARTS(@Nam, @Thang, 1);
    DECLARE @CuoiKy DATE = DATEADD(MONTH, 1, @DauKy);

    DECLARE @SoTien DECIMAL(18,0);
    SELECT TOP (1) @SoTien = m.SoTien
    FROM dbo.MucHoaHongPT AS m
    WHERE m.NgayApDung <= @DauKy
    ORDER BY m.NgayApDung DESC;

    IF @SoTien IS NULL
    BEGIN
        RAISERROR(N'RB-25: Chua co muc hoa hong ap dung cho dau ky.', 16, 1);
        RETURN;
    END;

    BEGIN TRANSACTION;
        DELETE FROM dbo.HoaHongPT
        WHERE Thang = @Thang AND Nam = @Nam;

        INSERT INTO dbo.HoaHongPT (MaNV, MaCN, Thang, Nam, SoBuoi)
        SELECT lh.MaHLV,
               dbo.fn_XacDinhChiNhanhTaiNgay(lh.MaHLV, CAST(lh.ThoiGianBatDau AS DATE)),
               @Thang,
               @Nam,
               COUNT(*)
        FROM dbo.LichHenPT_V5Bench AS lh
        WHERE lh.TrangThai = N'Đã hoàn thành'
          AND lh.ThoiGianBatDau >= @DauKy
          AND lh.ThoiGianBatDau <  @CuoiKy
        GROUP BY lh.MaHLV,
                 dbo.fn_XacDinhChiNhanhTaiNgay(lh.MaHLV, CAST(lh.ThoiGianBatDau AS DATE))
        HAVING COUNT(*) > 0;

        DECLARE @SoDong INT = @@ROWCOUNT;
        PRINT N'Da tinh ky ' + CAST(@Thang AS NVARCHAR(2)) + N'/' + CAST(@Nam AS NVARCHAR(4))
              + N': ' + CAST(@SoDong AS NVARCHAR(10)) + N' dong HoaHongPT, SoTien/buoi = '
              + CAST(@SoTien AS NVARCHAR(20)) + N' (TongHoaHong tinh khi truy van).';
    COMMIT TRANSACTION;
    RETURN 0;
END;
GO

/* ---------------------------------------------------------------------
   7) sp_ChotKyHoaHong (KB-09)
      Chuyen ky sang Da chot; sau do trigger khoa HoaHongPT cua ky nay.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_ChotKyHoaHong
    @Thang TINYINT,
    @Nam   SMALLINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.KyHoaHong WHERE Thang = @Thang AND Nam = @Nam
    )
    BEGIN
        RAISERROR(N'RB-23/29: Ky hoa hong khong ton tai.', 16, 1);
        RETURN;
    END;

    UPDATE dbo.KyHoaHong
    SET TrangThai = N'Đã chốt'
    WHERE Thang = @Thang
      AND Nam   = @Nam
      AND TrangThai <> N'Đã chốt';

    RETURN 0;
END;
GO

SELECT name, type_desc
FROM sys.objects
WHERE schema_id = SCHEMA_ID(N'dbo')
  AND name IN (N'fn_XacDinhChiNhanhTaiNgay', N'sp_DieuChuyenNhanVien',
               N'sp_TinhHoaHongPT', N'sp_ChotKyHoaHong',
               N'TRG_LichSuCongTac_KhoangCongTac', N'TRG_MucHoaHongPT_AppendOnly',
               N'TRG_KyHoaHong_KhoaKyChot')
ORDER BY type_desc, name;
GO
