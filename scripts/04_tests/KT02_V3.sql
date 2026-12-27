/*
===============================================================================
File:      KT02_V3.sql
Project:   FitLifeHub
Purpose:   Performance verification for KT-02 only (V3)
Database:  FitLifeHub (SQL Server)

Cach chay:
1. Mo file nay trong SSMS, chon database FitLifeHub.
2. Bat Include Actual Execution Plan (Ctrl+M).
3. Execute mot lan. Moi cau query benchmark (Baseline va Toi uu) chi chay 1 lan.
4. Lay Actual Execution Plan va STATISTICS IO/TIME tu Messages.
5. KT-03 duoc tach rieng, khong chay trong file nay.

Luu y:
- MaCN = 1; tu 01/06/2026 den het 30/06/2026.
- Hai cau query benchmark khong co warm-up va khong lap 3 lan.
- Phan lam moi bang tong hop la buoc chuan bi, khong phai query benchmark.
- Baseline co chu y ep clustered index scan tren HoaDon.
===============================================================================
*/

USE FitLifeHub;
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @MaCN INT = 1;
DECLARE @TuNgay DATE = '20260601';
DECLARE @DenNgay DATE = '20260701'; -- exclusive
DECLARE @DenNgayChot DATE = DATEADD(DAY, -1, @DenNgay);

IF DB_NAME() <> N'FitLifeHub'
    THROW 51000, N'Hay chay script trong database FitLifeHub.', 1;

IF NOT EXISTS (SELECT 1 FROM dbo.ChiNhanh WHERE MaCN = @MaCN)
    THROW 51001, N'Khong ton tai MaCN = 1.', 1;

IF OBJECT_ID(N'dbo.TongHopDoanhThuNgay', N'U') IS NULL
   OR OBJECT_ID(N'dbo.usp_TongHop_DoanhThu', N'P') IS NULL
    THROW 51002, N'Thieu bang TongHopDoanhThuNgay hoac usp_TongHop_DoanhThu.', 1;

PRINT N'CHUAN BI: Lam moi TongHopDoanhThuNgay cho thang 06/2026';
EXEC dbo.usp_TongHop_DoanhThu
    @TuNgay = @TuNgay,
    @DenNgay = @DenNgayChot;

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

-------------------------------------------------------------------------------
-- KT-02 / BASELINE: tinh doanh thu tu HoaDon JOIN ChiTietHoaDon
-- GiamGia duoc tru mot lan tren moi hoa don.
-- Chay dung mot lan.
-------------------------------------------------------------------------------
PRINT N'KT-02 | BASELINE | CHAY 1 LAN';

;WITH DoanhThuTungHoaDon AS
(
    SELECT
        hd.MaHD,
        hd.MaCN,
        hd.NgayLap,
        SUM(ct.SoLuong * ct.DonGia) - hd.GiamGia AS DoanhThu
    FROM dbo.HoaDon AS hd WITH (INDEX(1), FORCESCAN)
    INNER JOIN dbo.ChiTietHoaDon AS ct
        ON ct.MaHD = hd.MaHD
    WHERE hd.MaCN = @MaCN
      AND hd.NgayLap >= @TuNgay
      AND hd.NgayLap < @DenNgay
    GROUP BY hd.MaHD, hd.MaCN, hd.NgayLap, hd.GiamGia
)
SELECT
    NgayLap AS Ngay,
    COUNT(*) AS SoHoaDon,
    SUM(DoanhThu) AS TongDoanhThu
FROM DoanhThuTungHoaDon
GROUP BY NgayLap
ORDER BY NgayLap
OPTION (RECOMPILE);

-------------------------------------------------------------------------------
-- KT-02 / TOI UU: doc bang TongHopDoanhThuNgay theo (MaCN, Ngay)
-- Chay dung mot lan.
-------------------------------------------------------------------------------
PRINT N'KT-02 | TOI UU | CHAY 1 LAN';

SELECT
    Ngay,
    SoHoaDon,
    TongDoanhThu
FROM dbo.TongHopDoanhThuNgay
WHERE MaCN = @MaCN
  AND Ngay >= @TuNgay
  AND Ngay < @DenNgay
ORDER BY Ngay
OPTION (RECOMPILE);

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;

PRINT N'HOAN TAT KT-02. Hay doi chieu ket qua Baseline va Toi uu.';
