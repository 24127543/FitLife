-- OWNER: Integrator
/* =====================================================================
   01_smoke_schema.sql - FitLife Hub / GD2
   [OWNER: Integrator] Smoke test cho SQL Objects tu docs/FitLife_SQL_M2.md
   (da phan phoi vao 01_schema/02_indexes.sql va cac file trong 02_programmability).

   Kiem tra:
     - 4 Function, 6 Procedure, 5 Trigger, dbo.tvp_DongHoaDon,
       IX_GoiDaMua_Cong va IX_LichHenPT_GoiDM (neu co bang LichHenPT) ton tai.
     - 3 procedure con nem loi 50010 khi goi ngoai transaction.

   CHAY: sau deploy.sql. Khong tao/sua du lieu; co the chay lai nhieu lan.
   ===================================================================== */
USE FitLifeHub;
GO
SET NOCOUNT ON;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

DECLARE @Thieu INT = 0;

PRINT N'== [SMOKE-1] KIEM TRA TON TAI DOI TUONG ==';
SELECT @Thieu += CASE WHEN OBJECT_ID(N'dbo.' + name, type) IS NULL THEN 1 ELSE 0 END
FROM (VALUES
    (N'fn_CoGoiHieuLuc',          N'FN'),
    (N'fn_TraHang_TyLeGiam',      N'IF'),
    (N'fn_TienIchChoLoaiGoi',     N'FN'),
    (N'fn_SoBuoiPTConLai',        N'IF'),
    (N'usp_DangKy_HV',            N'P'),
    (N'usp_Tao_GoiDaMua',         N'P'),
    (N'usp_Loyalty_GhiDiem',      N'P'),
    (N'usp_ThanhToan_HoaDon',     N'P'),
    (N'usp_Job_HetHanGoi',        N'P'),
    (N'usp_Job_HetHanDiem',       N'P'),
    (N'trg_HoiVien_CamXoa',       N'TR'),
    (N'trg_GoiDaMua_BaoVe',       N'TR'),
    (N'trg_LichSuHang_BaoVe',     N'TR'),
    (N'trg_LichSuDiem_BaoVe',     N'TR'),
    (N'trg_GoiDichVu_KhoaThongSo',N'TR')
) AS v(name, type);

IF TYPE_ID(N'dbo.tvp_DongHoaDon') IS NULL
BEGIN
    SET @Thieu += 1;
    PRINT N'  [FAIL] Thieu dbo.tvp_DongHoaDon';
END;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_GoiDaMua_Cong'
               AND object_id = OBJECT_ID(N'dbo.GoiDaMua'))
BEGIN
    SET @Thieu += 1;
    PRINT N'  [FAIL] Thieu IX_GoiDaMua_Cong';
END;
IF OBJECT_ID(N'dbo.LichHenPT', N'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_LichHenPT_GoiDM'
                   AND object_id = OBJECT_ID(N'dbo.LichHenPT'))
BEGIN
    SET @Thieu += 1;
    PRINT N'  [FAIL] Thieu IX_LichHenPT_GoiDM';
END
ELSE IF OBJECT_ID(N'dbo.LichHenPT', N'U') IS NULL
    PRINT N'  [NOTE] Chua co dbo.LichHenPT -> bo qua kiem tra IX_LichHenPT_GoiDM (can xac nhan)';

IF @Thieu > 0
    RAISERROR(N'FAIL: thieu %d doi tuong/index cua module M2.', 16, 1, @Thieu);
PRINT N'  PASS: tat ca 15 doi tuong + table type + index can thiet da ton tai.';

PRINT N'== [SMOKE-2] PROCEDURE CON PHAI BAO LOI 50010 KHI GOI NGOAI TRANSACTION ==';
DECLARE @Err INT;

BEGIN TRY
    EXEC dbo.usp_DangKy_HV N' smoke', N'Nam', '1990-01-01', '000000000001', '0900000001',
         NULL, '2026-01-01', NULL, NULL;
    RAISERROR(N'FAIL: usp_DangKy_HV khong bao 50010.', 16, 1);
END TRY
BEGIN CATCH
    SET @Err = ERROR_NUMBER();
    IF @Err <> 50010 RAISERROR(N'FAIL: usp_DangKy_HV mong 50010, nhan %d.', 16, 1, @Err);
END CATCH;
PRINT N'  PASS: usp_DangKy_HV -> 50010';

BEGIN TRY
    EXEC dbo.usp_Tao_GoiDaMua -1, 1, NULL;
    RAISERROR(N'FAIL: usp_Tao_GoiDaMua khong bao 50010.', 16, 1);
END TRY
BEGIN CATCH
    SET @Err = ERROR_NUMBER();
    IF @Err <> 50010 RAISERROR(N'FAIL: usp_Tao_GoiDaMua mong 50010, nhan %d.', 16, 1, @Err);
END CATCH;
PRINT N'  PASS: usp_Tao_GoiDaMua -> 50010';

BEGIN TRY
    EXEC dbo.usp_Loyalty_GhiDiem -1, -1, 100000, '2026-01-01', NULL, NULL;
    RAISERROR(N'FAIL: usp_Loyalty_GhiDiem khong bao 50010.', 16, 1);
END TRY
BEGIN CATCH
    SET @Err = ERROR_NUMBER();
    IF @Err <> 50010 RAISERROR(N'FAIL: usp_Loyalty_GhiDiem mong 50010, nhan %d.', 16, 1, @Err);
END CATCH;
PRINT N'  PASS: usp_Loyalty_GhiDiem -> 50010';

PRINT N'== SMOKE PASS ==';
GO
