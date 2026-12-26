# Ghi chú phân công GĐ2 – file làm việc, không nộp kèm báo cáo

Cập nhật: 29/11/2026. Dùng để đọc lại khi gộp các phần do từng thành viên viết.

## 1. Nguyên tắc dùng KT / DM

- **KT (Kiểm chứng, Chương 4)**: bài đo ở mức CSDL để chứng minh giải pháp Chương 3 đúng/hiệu quả hơn (baseline vs sau tối ưu: `STATISTICS IO/TIME`, Actual Plan, logical reads, số dòng, tiêu chí đạt). **1 KT có thể bao phủ nhiều DM/KB** vì đo một điểm nghẽn đại diện.
- **DM (Demo, Chương 5)**: kịch bản thao tác trên ứng dụng để minh họa chức năng nghiệp vụ và **gọi đúng SP/FN/trigger/query**. **1 DM = 1 vai trò nghiệp vụ rành mạch** (không gộp nhiều nghiệp vụ).
- Quy ước ánh xạ: `DM -> KT` (demo tham chiếu kết quả KT). DM mang tính ràng buộc/ghi-xóa cũng thuộc KT của vấn đề tương ứng.

## 2. Phân công 10 kịch bản (3-3-2-2)

Nguyên tắc: người sở hữu bảng/cột bị đọc–ghi nhiều nhất trong KB làm chủ trì; người kia hỗ trợ. Chuỗi nghiệp vụ chung: KB-01 -> KB-02 -> ... -> KB-10.

| Mã KB | Tên kịch bản (rút gọn) | Module chính | Chủ trì | Hỗ trợ | KT | DM (vai trò riêng) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| KB-01 | Đăng ký HV, mua gói, tạo gói đã mua | M2 | Thiên | Thảo | KT-02 | DM-01 |
| KB-02 | Bán lẻ: kiểm tồn, lập HĐ, trừ tồn | M4 | Thảo | Thiên | KT-03 | DM-02 |
| KB-03 | Ghi điểm & xét nâng/hạ hạng | M2 | Thiên | Thảo | KT-04 | DM-03 |
| KB-04 | Kiểm tra quyền vào cổng (GOI-06) | M2 | Thiên | Tony | KT-01 | DM-04 |
| KB-05 | Quét QR check-in/check-out | M3 | Tony | Tài | KT-01 | DM-05 |
| KB-06 | Đặt lịch PT, chống overbooking | M3 | Tony | Thiên | KT-05 | DM-06 |
| KB-07 | Hủy/đổi lịch, hoàn thành + đánh giá PT | M3 | Tony | Tài | KT-05 | DM-07, DM-08 |
| KB-08 | Điều chuyển NV, xác định CN tại ngày D | M1 | Tài | — | KT-06 | DM-09, DM-10 |
| KB-09 | Tính & tra cứu/chốt hoa hồng PT theo kỳ | M1 | Tài | Tony | KT-06 | DM-11, DM-12, DM-13 |
| KB-10 | Báo cáo doanh thu + tỷ lệ lấp đầy | M4 | Thảo | Tony | KT-03 | DM-14, DM-15 |

Tổng KB: Thiên 3 · Tony 3 · Tài 2 · Thảo 2. Phủ đủ [V1]–[V5] và có cả đọc/ghi.

## 3. Phân công KT (Chương 4)

| Mã KT | Vấn đề / KB | Nội dung kiểm chứng (baseline vs sau tối ưu) | Chủ trì | Hỗ trợ | DM liên quan |
| :--- | :--- | :--- | :--- | :--- | :--- |
| KT-01 | [V1] / KB-04, KB-05 | Kiểm tra quyền vào cổng + ghi nhận check-in/out giờ cao điểm | Thiên (phần cổng KB-04) | Tony (phần check-in KB-05) | DM-04, DM-05 |
| KT-02 | [V1],[V4] / KB-01 | Đăng ký HV + mua gói đầu tiên (giao dịch, không dữ liệu treo) | Thiên | Thảo | DM-01 |
| KT-03 | [V3] / KB-02, KB-10 | Lập hóa đơn bán lẻ + báo cáo doanh thu/tỷ lệ lấp đầy | Thảo | Thiên/Tony | DM-02, DM-14, DM-15 |
| KT-04 | [V4] / KB-03 | Ghi điểm thưởng & xét nâng/hạ hạng | Thiên | Thảo | DM-03 |
| KT-05 | [V2] / KB-06, KB-07 | Đặt lịch PT chống overbooking + hủy/đổi/hoàn thành/đánh giá | Tony | Thiên/Tài | DM-06, DM-07, DM-08 |
| KT-06 | [V5] / KB-08, KB-09 | Xác định CN tại ngày D + tính/đối soát hoa hồng PT (CN theo ngày dạy) | Tài | Tony | DM-09, DM-10, DM-11, DM-12, DM-13 |

## 4. Phân công DM (Chương 5) – mỗi DM 1 vai trò

| Mã | Kịch bản demo (thao tác) | KB / Vấn đề | KT | Tần suất | Chủ trì | Đối tượng CSDL chính |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| DM-01 | Đăng ký hội viên và mua gói đầu tiên (Thêm) | KB-01 / [V1],[V4] | KT-02 | ~40 hồ sơ/ngày, thấp | Thiên | `sp_DangKyHoiVien_MuaGoi` |
| DM-02 | Lập hóa đơn bán lẻ/mua gói (Thêm) | KB-02 / [V3],[V4] | KT-03 | ~500 HĐ/ngày, cao | Thảo | `sp_LapHoaDon` |
| DM-03 | Ghi điểm thưởng và xét nâng hạng (Cập nhật) | KB-03 / [V4] | KT-04 | ~250 lần/ngày, cao | Thiên | `sp_GhiDiem_XetHang` |
| DM-04 | Kiểm tra quyền vào cổng (Tìm kiếm) | KB-04 / [V1] | KT-01 | >10.000 lượt/3h, cao | Thiên | `sp_KiemTraQuyenVaoCong` |
| DM-05 | Ghi nhận check-in/check-out (Thêm/Cập nhật) | KB-05 / [V1],[V3] | KT-01 | >10.000 lượt/3h, cao | Tony | `sp_GhiNhanCheckInOut` |
| DM-06 | Đặt lịch PT, chống trùng lịch (Thêm) | KB-06 / [V2] | KT-05 | ~480 lịch/ngày, cao | Tony | `sp_DatLichPT` |
| DM-07 | Hủy/đổi lịch PT (Cập nhật) | KB-07 / [V2] | KT-05 | 50–100 lần/ngày, TB | Tony | `sp_HuyDoiLichPT` |
| DM-08 | Hoàn thành và đánh giá buổi PT (Cập nhật) | KB-07 / [V2],[V5] | KT-05 | 430–480 buổi/ngày, cao | Tony | `sp_HoanThanhDanhGiaPT` |
| DM-09 | Tra cứu chi nhánh công tác tại ngày D (Tìm kiếm) | KB-08 / [V5] | KT-06 | theo nhu cầu, thấp | Tài | `fn_XacDinhChiNhanhTaiNgay` |
| DM-10 | Điều chuyển nhân viên (Cập nhật) | KB-08 / [V5] | KT-06 | ~5 lần/tháng, thấp | Tài | `sp_DieuChuyenNhanVien` |
| DM-11 | Tính hoa hồng PT theo kỳ (Thống kê) | KB-09 / [V5] | KT-06 | 1 lần/tháng, thấp | Tài | `sp_TinhHoaHongPT` |
| DM-12 | Xóa kết quả hoa hồng kỳ chưa chốt (Xóa) | KB-09 / [V5] | KT-06 | khi cần tính lại, thấp | Tài | `DELETE dbo.HoaHongPT` (kỳ chưa chốt) |
| DM-13 | Chốt kỳ hoa hồng (Cập nhật trạng thái) | KB-09 / [V5] | KT-06 | 1 lần/tháng, thấp | Tài | `sp_ChotKyHoaHong` |
| DM-14 | Báo cáo doanh thu theo chi nhánh/kỳ (Thống kê) | KB-10 / [V3] | KT-03 | ngày/tháng, thấp | Thảo | `sp_BaoCaoDoanhThu` |
| DM-15 | Báo cáo tỷ lệ lấp đầy theo khung giờ (Thống kê) | KB-10 / [V3] | KT-03 | ngày/tháng, thấp | Thảo | `sp_BaoCaoTyLeLapDay` |

## 5. Workplace (file làm việc) theo vai trò

> Workplace bám theo cấu trúc repo hiện có. Tên đối tượng V5 bám Chương 3/4; V1–V4 đặt theo quy ước và chốt theo script thực tế. Khi chốt script, cập nhật tên file/đối tượng thật vào **3.4.2 Script nộp kèm** và **Phụ lục A** của `GĐ2/Báo cáo GĐ 2(Template).md`.

### Tài — M1 / V5 (KB-08, KB-09, KT-06, DM-09..13)

- **Báo cáo:** `GĐ2/Báo cáo GĐ 2(Template).md` — 1.1 KB-08/09; 1.2 dòng 11-12; 1.3 Mẫu 5; 2.1 (cụm Chi nhánh & Nhân sự); 3.1/3.2 hàng M1; 3.3.5; 3.4.1/3.4.2; 4.1/4.2/4.3 KT-06; 5.3 DM-09..13.
- **Script SQL:** `scripts/02_programmability/30_procs_facility.sql` — `fn_XacDinhChiNhanhTaiNgay`, `sp_DieuChuyenNhanVien`, `sp_TinhHoaHongPT`, `sp_ChotKyHoaHong`, `TRG_LichSuCongTac_KhoangCongTac`, `TRG_MucHoaHongPT_AppendOnly`, `TRG_KyHoaHong_KhoaKyChot`.
- **Schema/index:** `scripts/01_schema/04_facility_v5_tables.sql` (bảng M1, `IX_LichSuCongTac_MaNV_DangMo`); index M1 bổ sung trong `scripts/01_schema/02_indexes.sql` (vd. `IX_LichHenPT_ThoiGianBatDau_MaHLV` khi chốt).
- **Seed/benchmark:** `scripts/03_seed/05_seed_facility_v5.sql`; `scripts/04_tests/30_test_facility.sql` (KT-06).
- **Minh chứng:** `docs/log_kt06.md`, `docs/plan_baseline.png`, `docs/plan_optim.png`.
- **Demo app:** `app/routes/module1.js`, `app/public/js/module1.js` (runtime M1, gắn qua `app/server.js`, `app/public/index.html`, `app/public/js/shell.js`); `app/public/js/home.js` là legacy re-export (không dùng runtime). Tab nhóm trên UI: **“Nhân sự & hoa hồng PT”** (không dùng tên Mx/tên thành viên).

### Thiên — M2 / V4 + V1 cổng (KB-01, KB-03, KB-04, KT-02, KT-04, KT-01 phần cổng, DM-01,03,04)

- **Báo cáo:** `GĐ2/Báo cáo GĐ 2(Template).md` — 1.1 KB-01/03/04; 1.2 dòng 1-2-5-6; 1.3 Mẫu 1 & Mẫu 4; 2.2; 3.1/3.2 hàng M2; 3.3.1 (phần quyền cổng)/3.3.4; 3.4.1/3.4.2; 4.1/4.2/4.3 KT-01(cổng), KT-02, KT-04; 5.3 DM-01,03,04.
- **Script SQL:** `scripts/02_programmability/10_procs_membership.sql` — `sp_DangKyHoiVien_MuaGoi`, `sp_GhiDiem_XetHang`, `sp_KiemTraQuyenVaoCong` (tên chốt theo script thực tế).
- **Schema/index/trigger:** phần M2 trong `scripts/01_schema/02_indexes.sql`; trigger/ràng buộc liên quan trong `scripts/02_programmability/90_triggers.sql` (nếu có).
- **Seed/benchmark:** dữ liệu M2 trong `scripts/03_seed/01_seed_catalog.sql`, `scripts/03_seed/02_seed_master.sql`, `scripts/03_seed/03_seed_transactions.sql`; `scripts/04_tests/10_test_membership.sql` (KT-01 cổng, KT-02, KT-04).
- **Minh chứng:** `docs/log_kt01_cong.md`, `docs/log_kt02.md`, `docs/log_kt04.md` (+ ảnh plan).
- **Demo app:** `app/routes/module2.js`, `app/public/js/module2.js`.

### Tony — M3 / V1,V2 (KB-05, KB-06, KB-07, KT-01 phần check-in, KT-05, DM-05..08)

- **Báo cáo:** `GĐ2/Báo cáo GĐ 2(Template).md` — 1.1 KB-05/06/07; 1.2 dòng 7-8-9-10; 1.3 Mẫu 2; 2.3; 3.1/3.2 hàng M3; 3.3.1 (phần check-in)/3.3.2; 3.4.1/3.4.2; 4.1/4.2/4.3 KT-01(check-in), KT-05; 5.3 DM-05..08.
- **Script SQL:** `scripts/02_programmability/40_procs_checkin_report.sql` (check-in/V1) và proc PT/V2 trong file module phù hợp — `sp_GhiNhanCheckInOut`, `sp_DatLichPT`, `sp_HuyDoiLichPT`, `sp_HoanThanhDanhGiaPT` (tên chốt theo script thực tế).
- **Schema/index/partition/trigger:** `scripts/01_schema/03_partition_checkin.sql`; phần M3 trong `scripts/01_schema/02_indexes.sql`; trigger/ràng buộc liên quan trong `scripts/02_programmability/90_triggers.sql`.
- **Seed/benchmark:** `scripts/03_seed/04_seed_checkin_bulk.sql` (+ dữ liệu lịch hẹn PT liên quan); `scripts/04_tests/40_test_checkin_partition.sql`, `scripts/04_tests/05_constraint_rb38.sql` và case KT-05 trong file test M3.
- **Minh chứng:** `docs/log_kt01_checkin.md`, `docs/log_kt05.md` (+ ảnh plan).
- **Demo app:** `app/routes/module3.js`, `app/public/js/module3.js`.

### Thảo — M4 / V3 (KB-02, KB-10, KT-03, DM-02,14,15)

- **Báo cáo:** `GĐ2/Báo cáo GĐ 2(Template).md` — 1.1 KB-02/10; 1.2 dòng 3-4-13; 1.3 Mẫu 3; 2.4; 3.1/3.2 hàng M4; 3.3.3; 3.4.1/3.4.2; 4.1/4.2/4.3 KT-03; 5.3 DM-02,14,15.
- **Script SQL:** `scripts/02_programmability/20_procs_sales.sql` — `sp_LapHoaDon`; proc báo cáo `sp_BaoCaoDoanhThu`, `sp_BaoCaoTyLeLapDay` đặt trong file module phù hợp (chốt theo script thực tế).
- **Schema/index:** phần M4 trong `scripts/01_schema/02_indexes.sql`.
- **Seed/benchmark:** `scripts/03_seed/03_seed_transactions.sql` (+ dữ liệu phục vụ báo cáo); `scripts/04_tests/20_test_sales.sql` và case báo cáo KT-03.
- **Minh chứng:** `docs/log_kt03.md` (+ ảnh plan).
- **Demo app:** `app/routes/module4.js`, `app/public/js/module4.js`.

## 6. Phân công các dòng ma trận 1.2 (13 dòng)

| Mã dòng | Người điền | Dòng ma trận tương ứng |
| :--- | :--- | :--- |
| 1 | Thiên | KB-01 / HV-01+GOI-03 |
| 2 | Thiên | KB-01 / HV-02 |
| 3 | Thảo | KB-02 / CI-24 |
| 4 | Thảo | KB-02 / CI-25 |
| 5 | Thiên | KB-03 / LY-01 |
| 6 | Thiên | KB-04 / GOI-06 |
| 7 | Tony | KB-05 / CI-04 |
| 8 | Tony | KB-05 / CI-01+CI-02 |
| 9 | Tony | KB-06 / CI-11 |
| 10 | Tony | KB-07 / CI-13+CN-17 |
| 11 | Tài | KB-08 / CN-14a |
| 12 | Tài | KB-09 / CN-20 |
| 13 | Thảo | KB-10 / CI-07+CI-32 |

**Người gộp ma trận và viết đoạn "Nhận xét tổng hợp":** người giữ phần thống nhất. Không đưa bảng phân công này vào báo cáo.

## 7. Phân công 5 truy vấn mẫu 1.3

Đánh số cố định theo V1->V5, không đổi khi gộp. Mỗi mẫu trỏ về đúng một dòng ma trận ở mục 6.

| Mẫu | Vấn đề | Truy vấn | Dòng ma trận | Người viết |
| :--- | :--- | :--- | :--- | :--- |
| Mẫu 1 | [V1] | GOI-06 kiểm tra quyền vào cổng | 6 | Thiên |
| Mẫu 2 | [V2] | CI-11 kiểm tra trùng lịch HLV | 9 | Tony |
| Mẫu 3 | [V3] | CI-07+CI-32 báo cáo lấp đầy/doanh thu | 13 | Thảo |
| Mẫu 4 | [V4] | LY-01 ghi điểm & xét hạng | 5 | Thiên |
| Mẫu 5 | [V5] | CN-14a xác định CN tại ngày D | 11 | Tài |

## 8. Quy ước đã chốt (không đổi khi gộp)

1. **Tên bảng/cột** theo GĐ1 bản nộp mục 5.1: `GoiDaMua`, `HangThanhVien`, `MaGoiDM`, `LichSuHang`, … Không dùng tên cũ (`DangKyGoi`, `HangHoiVien`, `MaDangKy`).
2. **Tần suất** ghi `số + đơn vị + nguồn`, ví dụ `>10.000 lượt/3h (GD-02)`.
3. **Ước lượng quét** ghi `số dòng + căn cứ`; nếu tự ước lượng thêm ghi `(giả định GĐ2)`.
4. **Nhận xét nghẽn** viết `[Vx] + cơ chế + từ khóa giải pháp`.
5. **Từ khóa giải pháp dùng chung**: `covering index` · `filtered index` · `unique filtered index` · `partition RANGE theo tháng` · `bảng tổng hợp` · `cột cache + sổ cái` · `ràng buộc khoảng công tác`.
6. **DBMS: SQL Server.** `GETDATE()`, `DATEPART()`, `DATEADD()`, `datetime2`, biến `@MaHV`, `@Tu`, `@Den`; chuỗi tiếng Việt có `N'...'`; đo bằng `SET STATISTICS IO/TIME ON` + execution plan, 3 lần chạy; đặt tên `IX_<Bang>_<Cot>`, `PF_...`, `PS_...`.
7. Khi chốt script, cập nhật tên file/đối tượng thật vào **3.4.2 Script nộp kèm** và **Phụ lục A**.
