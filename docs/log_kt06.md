# KT-06 - lần chạy lại 27/12/2026

Đã chạy `scripts/04_tests/30_test_facility.sql` bằng `sqlcmd` trên SQL Server 2022
trong container FitLife, với bộ dữ liệu seed hiện tại (deploy optimized). Truy vấn
Optim gom theo HLV/ngày rồi JOIN trực tiếp `dbo.LichSuCongTac`, dùng filtered index
`IX_LichHenPT_ThoiGianBatDau_MaHLV` trên bảng thật `dbo.LichHenPT`.

Các kiểm tra RB-03/14/15/16 và DM-10 đều PASS. Bộ dữ liệu theo log có 12 chi nhánh,
120 nhân viên, 60 HLV, 121 bản lịch sử công tác, 3 mức hoa hồng, 12 kỳ, 61 dòng
`HoaHongPT`, 84.000 lịch hẹn thật `LichHenPT` và 1.000 đánh giá; cả 11 kiểm tra khóa
ngoại trong script đều bằng 0. Bản optimized đầy đủ có thêm 400.000 dòng `CheckIn`
(partition theo tháng) và 60 thiết bị.

## Kết quả đo (3 lần mỗi cấu hình, warm buffer cache)

| Lần | Cấu hình | Elapsed (ms) | CPU (ms) | Logical reads | Physical reads | Số dòng |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 1 | Baseline | 28 | 28 | 831 | 0 | 60 |
| 2 | Baseline | 27 | 28 | 831 | 0 | 60 |
| 3 | Baseline | 27 | 28 | 831 | 0 | 60 |
| 1 | Tối ưu (JOIN) | 4 | 5 | 20 (18 `LichHenPT` + 2 `LichSuCongTac`) | 0 | 61 |
| 2 | Tối ưu (JOIN) | 5 | 5 | 20 (18 `LichHenPT` + 2 `LichSuCongTac`) | 0 | 61 |
| 3 | Tối ưu (JOIN) | 4 | 5 | 20 (18 `LichHenPT` + 2 `LichSuCongTac`) | 0 | 61 |

Môi trường đo: container SQL Server 2022, `SET STATISTICS IO ON; SET STATISTICS TIME ON`,
chạy 3 lần liên tiếp không `DBCC DROPCLEANBUFFERS` nên dữ liệu đã nằm trong buffer cache
(`physical reads = 0`). Đây là số liệu của môi trường demo, không phải benchmark phần cứng
độc lập.

## Đối soát kết quả

- RB-21: HLV 1 chuyển từ CN1 sang CN2 hiệu lực 16/06/2026. Baseline (lấy `LichHenPT.MaCN`)
  gán 81 buổi của HLV 1 vào CN2; cách đúng tách thành CN1 = 40 buổi và CN2 = 41 buổi
  (tổng 81 buổi). Vì vậy baseline có 60 nhóm, kết quả đúng có 61 nhóm.
- `SoDongLech` giữa kết quả tối ưu và `HoaHongPT` đã lưu là `0`.
- RB-26: `TongHoaHong` được tính khi truy vấn; ví dụ HLV 57 / MaCN 9 / tháng 6/2026:
  `82 × 120000 = 9840000`.
- Logical reads giảm 831 → 20 (khoảng 41,6 lần); elapsed giảm từ 27–28 ms xuống 4–5 ms;
  CPU giảm từ 28 ms xuống 5 ms.

## Trích log thô (rút gọn)

```text
== [4.1] SO DONG THUC TE ==
ChiNhanh 12; NhanVien 120; HLV 60; LichSuCongTac 121; MucHoaHongPT 3;
KyHoaHong 12; HoaHongPT 61; LichHenPT 84000; DanhGiaHLV 1000

== [4.1] KIEM TRA FK MO COI (tat ca phai = 0) ==
11/11 dòng kiểm tra FK mồ côi = 0

=== KT-06 Baseline-1 ===
MaHLV=1, MaCN=2, SoBuoi=81
Table 'LichHenPT'. Scan count 1, logical reads 831, physical reads 0
CPU time = 28 ms,  elapsed time = 28 ms.

=== KT-06 Optim-1 ===
Table 'LichHenPT'. Scan count 1, logical reads 18, physical reads 0
Table 'LichSuCongTac'. Scan count 1, logical reads 2, physical reads 0
CPU time = 5 ms,  elapsed time = 4 ms.

== [KT-06] CAC NHOM LECH CHI NHANH GIUA BASELINE VA SAU (RB-21) ==
MaHLV=1  MaCN_Baseline=2  SoBuoi_Baseline=81  MaCN_Dung=1  SoBuoi_Dung=40

== [RB-26/28] SO DONG HoaHongPT LECH VOI KET QUA SAU (phai = 0) ==
SoDongLech = 0
```

Log đầy đủ của lần chạy: `/tmp/opencode/final_test_30_test_facility.sql.log` (không
nằm trong repo). Các ảnh `docs/plan_baseline.png`, `docs/plan_optim.png` (và bản sao
trong `app/public/plans/`) là ảnh tham khảo cũ, **không phải** Actual Plan của lần chạy
27/12/2026. Lần đo này chạy bằng `sqlcmd` nên chưa xuất được ảnh Actual Execution Plan;
không dùng ảnh cũ để khẳng định operator của lần đo mới.
