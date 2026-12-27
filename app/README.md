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

- `BOOKING_TABLE=LichHenPT` (mặc định và duy nhất được whitelist). Bảng `LichHenPT_V5Bench` là bảng mô phỏng cũ, đã bỏ khỏi schema/deploy hiện tại.

## Chức năng

- Trang chủ: các tab quản lý nghiệp vụ M1 (tra cứu công tác, điều chuyển nhân viên, mức hoa hồng, hoa hồng theo kỳ, đối soát KT-06) cùng các API membership đã cài ở `/api/m1` (`dang-ky-hoi-vien`, `tao-goi-da-mua`, `ghi-diem`, `co-goi-hieu-luc`, `ty-le-giam`, `tien-ich`, `so-buoi-con-lai`, job hết hạn).
- Header thực thể: xem danh sách dữ liệu các bảng chính (Hội viên, Gói dịch vụ, Hóa đơn, Chi nhánh, Nhân viên, Lịch công tác, Hoa hồng PT, Kỳ hoa hồng).
- API gọi thủ tục/hàm SQL Server M1: `fn_XacDinhChiNhanhTaiNgay`, `sp_DieuChuyenNhanVien`, `sp_TinhHoaHongPT`, `sp_ChotKyHoaHong`; trigger `TRG_MucHoaHongPT_AppendOnly`, `TRG_KyHoaHong_KhoaKyChot`, `TRG_KyHoaHong_ChanMoKhoa`, `TRG_LichSuCongTac_KhoangCongTac` kiểm soát dữ liệu.
- Router `/api/m2`, `/api/m3`, `/api/m4`: chỉ trả `_info` mô tả đối tượng CSDL đã cài/đề xuất; chưa có endpoint HTTP demo riêng (trả 501).

Backend: `server.js`, `db.js`, `routes/`. Frontend: `public/`.
