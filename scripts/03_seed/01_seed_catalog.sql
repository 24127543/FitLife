/* =====================================================================
   03_data.sql  -  FitLife Hub / GD2
   NOI DUNG: du lieu danh muc (seed). Data gen/benchmark nam o scripts/t05/.

   ---------------------------------------------------------------------
   OWNER / JOB
     [THIEN]  Seed 3 hang + 12 goi (Gym/Yoga/Spa/PT); sinh du lieu 4 bang module.
     [THAO]   HoaDon / ChiTietHoaDon / ChiTietHoaDonGoi that (can truoc).
     [TAI]    ChiNhanh / NhanVien that + danh sach TienIch (RB-43).
     [TONY]   CheckIn (~300-500k dong) de thu nghiem partition D11.
   ---------------------------------------------------------------------
   TRANG THAI
     [DA CHOT]    Seed danh muc HangThanhVien + GoiDichVu duoi day (idempotent, khong nhan doi).
     [DA CHOT]    HoiVien + LichSuHang: seed tai 03_seed/02_seed_master.sql [OWNER: Thien].
     [DA CHOT]    D24: quay ve GD1 - Spa la goi 3/6/12 thang (khong ve le,
                  khong thoi han 99). D18/D21 da huy.
     [DA CHOT]    Data gen >= 70.000 dong: scripts/t05/01_gen_data.sql.
                  Dang dung stub cua Thao/Tai; can thay bang bang that.
   ---------------------------------------------------------------------
   THU TU CHAY: sau file 01 va 02. Chay lai an toan.
   Chay file: luu UTF-8; neu dung sqlcmd them -f 65001.
   ===================================================================== */

USE FitLifeHub;
GO
SET NOCOUNT ON;
GO

/* ####################################################################
   # [OWNER: THIEN] [DA CHOT] SEED danh muc.
   # - 3 hang theo GD-04 / RB-40: Silver 0/0%, Gold 200/5%, Platinum 500/10%.
   # - D24: Spa la goi 3/6/12 thang nhu Gym/Yoga (GD1 GD-21, RB-37).
   # - 12 dong MAU (9 goi Gym/Yoga/Spa + 3 goi PT): ten/gia/so buoi la DU LIEU
   #   GIA LAP de demo, KHONG phai so lieu cua de bai. Ty le giam gia luu
   #   0.050 = 5%.
   # - D03: khong co cot trang thai ban; GOI-01 liet ke tat ca goi.
   #################################################################### */

INSERT INTO dbo.HangThanhVien (MaHang, TenHang, DiemToiThieu, TyLeGiamGia)
SELECT v.MaHang, v.TenHang, v.DiemToiThieu, v.TyLeGiamGia
FROM (VALUES ('SIL', N'Silver',   0, 0.000),
             ('GLD', N'Gold',   200, 0.050),
             ('PLT', N'Platinum',500, 0.100)) AS v(MaHang, TenHang, DiemToiThieu, TyLeGiamGia)
WHERE NOT EXISTS (SELECT 1 FROM dbo.HangThanhVien h WHERE h.MaHang = v.MaHang);
GO

INSERT INTO dbo.GoiDichVu (TenGoi, LoaiGoi, ThoiHan, SoBuoiPT, GiaBan)
SELECT v.TenGoi, v.LoaiGoi, v.ThoiHan, v.SoBuoiPT, v.GiaBan
FROM (VALUES
    (N'Gym 3 tháng',    N'Gym',    3,  CAST(NULL AS SMALLINT),  1500000),
    (N'Gym 6 tháng',    N'Gym',    6,  CAST(NULL AS SMALLINT),  2700000),
    (N'Gym 12 tháng',   N'Gym',   12,  CAST(NULL AS SMALLINT),  4800000),
    (N'Yoga 3 tháng',   N'Yoga',   3,  CAST(NULL AS SMALLINT),  1800000),
    (N'Yoga 6 tháng',   N'Yoga',   6,  CAST(NULL AS SMALLINT),  3200000),
    (N'Yoga 12 tháng',  N'Yoga',  12,  CAST(NULL AS SMALLINT),  5800000),
    (N'Spa 3 tháng',    N'Spa',    3,  CAST(NULL AS SMALLINT),  2000000),
    (N'Spa 6 tháng',    N'Spa',    6,  CAST(NULL AS SMALLINT),  3600000),
    (N'Spa 12 tháng',   N'Spa',   12,  CAST(NULL AS SMALLINT),  6500000),
    (N'PT 1-1 12 buổi (3 tháng)',  N'PT 1-1',  3, 12,  3600000),
    (N'PT 1-1 24 buổi (6 tháng)',  N'PT 1-1',  6, 24,  6600000),
    (N'PT 1-1 48 buổi (12 tháng)', N'PT 1-1', 12, 48, 12000000)
) AS v(TenGoi, LoaiGoi, ThoiHan, SoBuoiPT, GiaBan)
WHERE NOT EXISTS (SELECT 1 FROM dbo.GoiDichVu g WHERE g.TenGoi = v.TenGoi);
GO

/* ####################################################################
   # [OWNER: THIEN] [DA CHOT] T19 - SINH DU LIEU >= 70.000:
   #   scripts/t05/01_gen_data.sql (chay rieng, KHONG nam trong 3 file chinh).
   # Can co truoc: seed tai file 03 + stub HoaDon/ChiNhanh/NhanVien.
   # Thu tu sinh theo do thi FK:
   #   HoiVien -> LichSuHang; HoaDon -> ChiTietHoaDon -> ChiTietHoaDonGoi
   #   -> GoiDaMua -> LichSuDiem.
   # Phat hien lech co chu dich (nhieu goi het han, it con han) de filtered
   # index V1 the hien ro; CCCD 12 chu so (D15).
   #################################################################### */

/* ####################################################################
   # [OWNER: TONY] [CHUA VIET / CHUA CHOT] Du lieu CheckIn 300.000-500.000
   # dong, rai deu 12 thang de thay partition elimination (D11).
   # 70.000 dong / 12 partition (~6.000 dong/cai) la qua it de do.
   #################################################################### */

/* ####################################################################
   # [OWNER: TAI] [CHUA CO] Seed TienIch: Gym, Yoga, Personal Training,
   # Spa/Sauna. Thien can ten that de anh xa RB-43 trong sp_GoiDaMua_Tao.
   #################################################################### */
