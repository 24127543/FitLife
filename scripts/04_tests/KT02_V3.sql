SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @MaCN INT = 1;
DECLARE @TuNgay DATE = '20260601';
DECLARE @DenNgay DATE = '20260701'; -- exclusive
DECLARE @DenNgayChot DATE = DATEADD(DAY, -1, @DenNgay);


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