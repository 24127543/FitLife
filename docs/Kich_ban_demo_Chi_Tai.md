# Kịch bản demo Chí Tài — M1/V5

**Phạm vi:** DM-09 đến DM-13 và KT-06 theo phân công KB-08/KB-09.  
**Thời lượng dự kiến:** 7–10 phút.  
**Tài khoản demo:** dùng cơ sở dữ liệu `FitLifeHub` đã cài schema và seed hiện tại (deploy optimized).

## 1. Chuẩn bị trước buổi demo

### Cơ sở dữ liệu

Nếu SQL Server local chưa chạy:

```bash
docker compose up -d
```

Chỉ trên **database demo có thể xóa**, có thể triển khai lại toàn bộ để tạo dữ liệu sạch:

```bash
docker compose exec -w /scripts mssql /bin/bash -lc \
  '/opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -i deploy_optimized.sql'
```

`deploy_optimized.sql` gọi `00_reset_db.sql` và xóa database `FitLifeHub` nếu đã tồn tại. Không chạy lệnh này trên database có dữ liệu cần giữ. Seed hiện tại tạo bảng thật `dbo.LichHenPT` với 84.000 lịch hẹn, 400.000 dòng `dbo.CheckIn` (partition theo tháng), 12 kỳ hoa hồng năm 2026 chưa chốt, 3 mức hoa hồng, 61 dòng `dbo.HoaHongPT` cho tháng 6/2026 và 1.000 đánh giá HLV.

Nếu cần đo lại baseline/KT-06 trước khi demo, dùng `scripts/deploy_baseline.sql` hoặc chạy `scripts/04_tests/30_test_facility.sql` theo hướng dẫn ở `docs/log_kt06.md`; sau đó deploy lại `deploy_optimized.sql` để app demo sạch dữ liệu.

### Ứng dụng

Mở terminal tại `app/`, tạo `.env` từ `.env.example`, đặt `DB_PASSWORD` giống mật khẩu SQL Server, rồi chạy:

```bash
npm install
npm start
```

Mở <http://localhost:3000>. Kiểm tra trạng thái kết nối cơ sở dữ liệu trên thanh đầu trang trước khi demo. Nếu kết nối lỗi, kiểm tra `DB_SERVER`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`; không đưa mật khẩu vào slide hoặc commit.

Cấu hình `BOOKING_TABLE=LichHenPT` là mặc định và giá trị duy nhất được app chấp nhận; bảng mock cũ `LichHenPT_V5Bench` đã bị loại bỏ.

## 2. Mở đầu

**Người trình bày:** “Phần này minh họa M1/V5: tra cứu và điều chuyển nhân viên, tính và quản lý hoa hồng theo kỳ. KT-06 sẽ đối chiếu cách gán chi nhánh theo lịch hẹn với chi nhánh công tác tại ngày dạy.”

Mở nhóm **Nhân viên và hoa hồng**. Các mục tương ứng là **Nơi làm việc**, **Chuyển nhân viên**, **Mức hoa hồng mỗi buổi**, **Hoa hồng theo tháng** và **Kiểm tra kết quả hoa hồng**.

## 3. DM-09 — Tra cứu chi nhánh tại ngày D

1. Mở **Nơi làm việc**; nhập mã nhân viên `1`, ngày `2026-06-15`, bấm **Xem**.
2. Kết quả mong đợi: nhân viên đang ở **CN1**.
3. Đổi ngày thành `2026-06-16`, tra cứu lại.
4. Kết quả mong đợi: nhân viên ở **CN2**; bảng lịch sử cho thấy mốc bắt đầu bản công tác mới.

**Người trình bày:** “Hàm `fn_XacDinhChiNhanhTaiNgay` xác định chi nhánh theo khoảng ngày công tác. HLV 1 chuyển từ CN1 sang CN2 có hiệu lực ngày 16/06/2026.”

## 4. DM-10 — Chuyển nhân viên

### Minh họa ngày không hợp lệ

1. Mở **Chuyển nhân viên**, bấm **Điền ví dụ không chuyển được**.
2. Bấm **Lưu thay đổi**.
3. Kết quả mong đợi: hệ thống từ chối vì ngày hiệu lực `2025-01-01` không sau ngày bắt đầu công tác hiện tại; lịch sử không đổi.

### Minh họa điều chuyển thành công

1. Bấm **Điền ví dụ chuyển được**.
2. Bấm **Lưu thay đổi**.
3. Kết quả mong đợi trên dữ liệu seed sạch: NV61 chuyển từ CN1 sang CN2 từ `2026-06-01`; API báo đã thay đổi và hiển thị lịch sử mới.
4. Tra cứu lại `MaNV = 61`, ngày `2026-06-01`; kết quả mong đợi là CN2.

Nếu chạy lại sau khi NV61 đã ở CN2, ứng dụng báo **không cần thay đổi**. Để trình diễn lại từ đầu, dùng một database demo sạch.

**Người trình bày:** “Thủ tục `sp_DieuChuyenNhanVien` kiểm tra điều kiện trong transaction, cập nhật bản công tác cũ và tạo bản mới. Trường hợp nhân viên đã ở chi nhánh đích được báo là no-op.”

## 5. DM-11 — Tính và xem hoa hồng theo kỳ

1. Mở **Hoa hồng theo tháng**, chọn tháng `6`, năm `2026`.
2. Bấm **Xem kết quả** để xem trạng thái kỳ và dữ liệu hiện có.
3. Bấm **Tính hoa hồng**.
4. Kết quả mong đợi trên seed sạch: tháng vẫn **Chưa chốt**, có 61 dòng hoa hồng; bảng hiển thị số buổi hoàn thành (`SoBuoiHoanThanh`), mức hoa hồng áp dụng (`MucHoaHongApDung`) và tổng hoa hồng tính khi truy vấn (`TongHoaHong`).

**Người trình bày:** “Thủ tục `sp_TinhHoaHongPT` tính lại kết quả của kỳ chưa chốt; chi nhánh được xác định theo lịch sử công tác tại ngày dạy, còn tổng tiền được tính từ số buổi hoàn thành nhân mức hoa hồng áp dụng.”

Có thể minh họa phụ trợ trigger append-only ở mục **Mức hoa hồng mỗi buổi**: thử sửa/xóa mức cũ sẽ bị từ chối; muốn đổi mức phải thêm mức mới với ngày áp dụng mới.

## 6. KT-06 — Đối soát chi nhánh và kết quả hoa hồng

1. Mở **Kiểm tra kết quả hoa hồng**, đặt khoảng ngày `2026-06-01` đến `2026-07-01`, tháng `6/2026`.
2. Bấm **So sánh kết quả**.
3. Đối chiếu kết quả mong đợi trên seed sạch (tính trực tiếp trên `dbo.LichHenPT`):
   - Theo chi nhánh trên lịch hẹn (baseline): 60 nhóm; 81 buổi của HLV 1 bị gán vào CN2.
   - Theo nơi làm việc trong ngày tập: 61 nhóm; HLV 1 được tách thành CN1 = 40 buổi và CN2 = 41 buổi.
   - `SoDongLech` giữa kết quả tối ưu và `HoaHongPT` là `0`.
4. Mở **Thông tin dành cho kỹ thuật** để xem hai câu SQL. Số đo tham khảo và log kiểm chứng nằm ở `docs/log_kt06.md` (lần chạy lại 27/12/2026: logical reads 831 → 20, elapsed 27–28 ms → 4–5 ms); app không tự bịa số đo khi chưa có dữ liệu `STATISTICS IO/TIME` mới. Hai sơ đồ hiển thị là ảnh tham khảo cũ, không phải Actual Plan của lần chạy mới.

**Người trình bày:** “Baseline dùng MaCN ghi trên lịch hẹn nên không phản ánh ngày diễn ra buổi tập. Cách đúng gom theo HLV/ngày rồi nối với lịch sử công tác. Kết quả được đối soát với bảng hoa hồng đã lưu.”

## 7. DM-12 — Xóa kết quả tháng chưa xác nhận

1. Trên tháng `6/2026` đang **Chưa chốt**, bấm **Xóa kết quả tháng** và xác nhận.
2. Kết quả mong đợi: ứng dụng thông báo số dòng bị xóa; xem lại kỳ sẽ không còn kết quả hoa hồng.
3. Bấm **Tính hoa hồng** để khôi phục dữ liệu cho bước chốt kỳ tiếp theo.

**Người trình bày:** “Chỉ xóa kết quả của kỳ chưa chốt; trigger cơ sở dữ liệu chặn thao tác trên kỳ đã chốt.”

## 8. DM-13 — Xác nhận tháng

1. Kiểm tra lại tháng `6/2026` đã có kết quả sau khi tính lại.
2. Bấm **Xác nhận tháng**, xác nhận thao tác.
3. Kết quả mong đợi: trạng thái chuyển thành **Đã chốt**.
4. Có thể thử xóa kết quả để minh họa thao tác bị từ chối. Dừng thao tác trên kỳ này sau đó.

**Người trình bày:** “Kỳ đã chốt được khóa bởi `sp_ChotKyHoaHong` và trigger, không thể tính lại, sửa hoặc xóa kết quả. Đây là bước cuối vì trạng thái chốt không thể mở lại trong luồng demo thông thường.”

## 9. Lưu ý kết thúc

- DM-12 xóa dữ liệu; DM-13 chốt kỳ; DM-10 thay đổi lịch sử công tác. Các thao tác này làm thay đổi database thật.
- Xác nhận tháng là thao tác cuối. Không chạy lại seed/deploy để reset nếu database có dữ liệu cần giữ; `deploy_optimized.sql` sẽ xóa database.
- Nếu preset DM-10 báo no-op, nhân viên đã được chuyển trước đó. Nếu kỳ tháng 6 đã chốt, cần chuyển sang database demo sạch trước khi bắt đầu.
- Ứng dụng gọi trực tiếp `dbo.LichHenPT` và các bảng thật; không còn `LichHenPT_V5Bench`. Chỉ cần kiểm tra `BOOKING_TABLE=LichHenPT` trong `app/.env`.

## Tài liệu đối chiếu

- [Phân công DM — DM-09 đến DM-13 và KT-06](./Phan_cong_GĐ2.md)
- [Báo cáo GĐ2 — Chương 4 và Chương 5](./Báo cáo GĐ 2(Template).md)
- [Hướng dẫn chạy app](../app/README.md)
- [Log KT-06](./log_kt06.md)
- [Seed hiện tại](../scripts/03_seed/05_seed_roles_hr_pt.sql)
- [Kiểm thử KT-06](../scripts/04_tests/30_test_facility.sql)
