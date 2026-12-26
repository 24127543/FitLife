# KT-06 - lần chạy lại 26/12/2026

Đã chạy `scripts/04_tests/30_test_facility.sql` trên SQL Server 2022 trong
container FitLife, với bộ dữ liệu seed hiện tại. Truy vấn Optim trong script
gom theo HLV/ngày rồi JOIN trực tiếp `LichSuCongTac`.

Các kiểm tra RB-03/14/15/16 đều PASS. Bộ dữ liệu có 12 chi nhánh, 120 nhân viên,
60 HLV, 121 bản lịch sử công tác, 3 mức hoa hồng, 12 kỳ, 61 dòng HoaHongPT và
84.000 lịch hẹn; cả 9 kiểm tra FK đều bằng 0.

| Lần | Cấu hình | Elapsed (ms) | CPU (ms) | Logical reads | Physical reads | Số dòng |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 1 | Baseline | 7 | 6 | 556 | 0 | 60 |
| 2 | Baseline | 6 | 7 | 556 | 0 | 60 |
| 3 | Baseline | 6 | 6 | 556 | 0 | 60 |
| 1 | Tối ưu (JOIN) | 2 | 2 | 17 (15 LichHenPT_V5Bench + 2 LichSuCongTac) | 0 | 61 |
| 2 | Tối ưu (JOIN) | 1 | 2 | 17 (15 LichHenPT_V5Bench + 2 LichSuCongTac) | 0 | 61 |
| 3 | Tối ưu (JOIN) | 1 | 2 | 17 (15 LichHenPT_V5Bench + 2 LichSuCongTac) | 0 | 61 |

Đối soát: HLV 1 có 82 buổi bị baseline gán vào CN2; kết quả đúng là CN1 = 40,
CN2 = 42. `SoDongLech = 0`. Logical reads giảm 556 -> 17 (khoảng 32,7 lần);
physical reads đều bằng 0.

Phần log thô bên dưới là lần chạy cũ, trước khi cập nhật truy vấn Optim hiện tại;
không dùng số liệu cũ làm kết quả cuối. Actual Plan chưa được xuất/chụp trong
lần chạy bằng sqlcmd.

---
