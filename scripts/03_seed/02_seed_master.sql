-- OWNER: Thien
/* =====================================================================
   02_seed_master.sql - FitLife Hub / GD2
   [OWNER: Thien] Seed du lieu mau cho HoiVien va LichSuHang (module membership).

   Nguon lien quan (khong lap lai o day):
     - dbo.HangThanhVien (3 hang: SIL/GLD/PLT) va dbo.GoiDichVu (12 goi):
       da seed trong 03_seed/01_seed_catalog.sql.
     - dbo.ChiNhanh (12) va dbo.NhanVien (120): duoc dam bao boi 03_seed_transactions.sql / 05_seed_roles_hr_pt.sql
       (co the da co san tu seed truoc).

   Du lieu:
     - 40.050 HoiVien, ma CCCD/SDTHV tao deterministic theo stt 1..40050
       (1..50 tien to 9/09, 51..40050 tien to 8/08) -> TRUNG khop vi tri
       va khoa cua ban demo da co; chay lai tren DB demo khong them dong nao.
     - DiemTichLuy 0..600 (phan bo thuc te: ~95% duoi 200, ~5% GLD, ~1.25% PLT);
       LichSuHang: 1 dong SIL tai NgayDangKy, cong them GLD neu >= 200 diem,
       PLT neu >= 500 diem (moi dong cach 30 ngay, khong trung PK (MaHV, ThoiDiemHieuLuc)).
     - Chi INSERT vao cac HV MOI (dung OUTPUT inserted.MaHV vao @Moi),
       nen LichSuHang khong bi nhan doi khi chay lai.

   Chay: sau 01_tables.sql va 01_seed_catalog.sql; co the chay trong deploy.sql
   hoac deploy_seed.sql. Dung sqlcmd -f 65001 (UTF-8). Idempotent.
   ===================================================================== */
USE FitLifeHub;
GO
SET NOCOUNT ON;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

DECLARE @Moi TABLE (MaHV INT PRIMARY KEY, NgayDangKy DATE, DiemTichLuy INT);

/* ---------------------------------------------------------------------
   1) Sinh 40.050 HoiVien bang CTE tang dan (khong con tro), chi them nhung
      CCCD/SDTHV chua ton tai. Ma HV la IDENTITY nen tu dong tang.
   --------------------------------------------------------------------- */
;WITH so AS (
    SELECT TOP (40050) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects AS a CROSS JOIN sys.all_objects AS b
), src AS (
    SELECT n,
        CASE WHEN n <= 50 THEN '9' + RIGHT('00000000000' + CAST(n AS VARCHAR(11)), 11)
             ELSE '8' + RIGHT('00000000000' + CAST(n - 50 AS VARCHAR(11)), 11) END AS CCCD,
        CASE WHEN n <= 50 THEN '09' + RIGHT('00000000' + CAST(n AS VARCHAR(8)), 8)
             ELSE '08' + RIGHT('00000000' + CAST(n - 50 AS VARCHAR(8)), 8) END AS SDTHV,
        CHOOSE((n % 10) + 1,
            N'Nguyễn', N'Trần', N'Lê', N'Phạm', N'Hoàng',
            N'Phan', N'Vũ', N'Đặng', N'Bùi', N'Đỗ') + N' ' +
        CHOOSE(((n / 10) % 10) + 1,
            N'Minh', N'Thị', N'Văn', N'Quốc', N'Anh',
            N'Đức', N'Hải', N'Lan', N'Hùng', N'Linh') + N' ' +
        CHOOSE(((n / 100) % 10) + 1,
            N'An', N'Bình', N'Chi', N'Dũng', N'Giang',
            N'Khánh', N'Long', N'Mai', N'Nam', N'Trang') AS HoTenHV,
        CASE WHEN n % 3 = 0 THEN N'Khác' WHEN n % 3 = 1 THEN N'Nam' ELSE N'Nữ' END AS GioiTinh,
        DATEADD(DAY, -((n * 37) % 14000), '2007-12-20') AS NgaySinh,
        DATEADD(DAY, -((n * 13) % 540), '2026-12-20') AS NgayDangKy,
        /* ~5% dat GLD (200..600), trong do ~1.25% dat PLT (>=500); con lai 0..198 */
        CASE WHEN n % 20 = 0 THEN 200 + ((n * 7919) % 401)
             ELSE (n * 7919) % 199 END AS DiemTichLuy,
        CASE WHEN n % 3 = 0 THEN 'hv' + CAST(n AS VARCHAR(10)) + '@fitlife.vn' ELSE NULL END AS Email
    FROM so
)
INSERT dbo.HoiVien (HoTenHV, GioiTinh, NgaySinh, CCCD, SDTHV, Email, NgayDangKy, DiemTichLuy)
OUTPUT inserted.MaHV, inserted.NgayDangKy, inserted.DiemTichLuy INTO @Moi
SELECT s.HoTenHV, s.GioiTinh, s.NgaySinh, s.CCCD, s.SDTHV, s.Email, s.NgayDangKy, s.DiemTichLuy
FROM src AS s
WHERE NOT EXISTS (SELECT 1 FROM dbo.HoiVien AS h WHERE h.CCCD = s.CCCD)
  AND NOT EXISTS (SELECT 1 FROM dbo.HoiVien AS h WHERE h.SDTHV = s.SDTHV);

PRINT N'  [SEED] HoiVien moi them: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));

/* ---------------------------------------------------------------------
   2) LichSuHang: moi HV moi bat dau o Silver; nang Gold/Platinum theo DiemTichLuy
      (nguong 200 / 500 khop 01_seed_catalog.sql).
   --------------------------------------------------------------------- */
DECLARE @HangSilver INT   = (SELECT MaHang FROM dbo.HangThanhVien WHERE TenHang = N'Silver');
DECLARE @HangGold INT     = (SELECT MaHang FROM dbo.HangThanhVien WHERE TenHang = N'Gold');
DECLARE @HangPlatinum INT = (SELECT MaHang FROM dbo.HangThanhVien WHERE TenHang = N'Platinum');

INSERT dbo.LichSuHang (MaHV, ThoiDiemHieuLuc, MaHang)
SELECT m.MaHV, CAST(m.NgayDangKy AS DATETIME2(3)), @HangSilver
FROM @Moi AS m;

INSERT dbo.LichSuHang (MaHV, ThoiDiemHieuLuc, MaHang)
SELECT m.MaHV, DATEADD(DAY, 30, CAST(m.NgayDangKy AS DATETIME2(3))), @HangGold
FROM @Moi AS m
WHERE m.DiemTichLuy >= 200;

INSERT dbo.LichSuHang (MaHV, ThoiDiemHieuLuc, MaHang)
SELECT m.MaHV, DATEADD(DAY, 60, CAST(m.NgayDangKy AS DATETIME2(3))), @HangPlatinum
FROM @Moi AS m
WHERE m.DiemTichLuy >= 500;

DECLARE @SoLSH INT = (SELECT COUNT(*) FROM dbo.LichSuHang WHERE MaHV IN (SELECT MaHV FROM @Moi));
PRINT N'  [SEED] LichSuHang moi them: ' + CAST(@SoLSH AS NVARCHAR(10));
GO
