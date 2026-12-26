# FitLife Hub Web

Ứng dụng web quản lý phòng gym (vanilla HTML/CSS/JS + Express + `mssql`), kết nối SQL Server.

## Chạy

```bash
cd app
npm install
cp .env.example .env
# sửa DB_PASSWORD trong .env
npm start
```

Mở: http://localhost:3000

## Cấu hình

Xem `.env.example`. Không commit mật khẩu thật.

- `BOOKING_TABLE=LichHenPT_V5Bench` (mặc định). Khi có bảng thật `LichHenPT`, đổi giá trị này.

## Chức năng

- Trang chủ: các tab quản lý nghiệp vụ (tra cứu công tác, điều chuyển nhân viên, mức hoa hồng, hoa hồng theo kỳ, đối soát hoa hồng).
- Header thực thể: xem danh sách dữ liệu các bảng chính (Hội viên, Gói dịch vụ, Hóa đơn, Chi nhánh, Nhân viên, Lịch công tác, Hoa hồng PT).
- API gọi thủ tục/hàm SQL Server: `fn_XacDinhChiNhanhTaiNgay`, `sp_DieuChuyenNhanVien`, `sp_TinhHoaHongPT`, `sp_ChotKyHoaHong`; trigger `TRG_MucHoaHongPT_AppendOnly` kiểm soát mức hoa hồng.

Backend: `server.js`, `db.js`, `routes/`. Frontend: `public/`.
