# Ghi chú phân công GĐ2 – file làm việc, không nộp kèm báo cáo

Cập nhật: 27/12/2026. Dùng để đọc lại khi gộp các phần do từng thành viên viết.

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
| DM-01 | Đăng ký hội viên và mua gói đầu tiên (Thêm) | KB-01 / [V1],[V4] | KT-02 | ~40 hồ sơ/ngày, thấp | Thiên | `usp_DangKy_HV`, `usp_Tao_GoiDaMua` (đã cài) |
| DM-02 | Lập hóa đơn bán lẻ/mua gói (Thêm) | KB-02 / [V3],[V4] | KT-03 | ~500 HĐ/ngày, cao | Thảo | `usp_ThanhToan_HoaDon` (đã cài) |
| DM-03 | Ghi điểm thưởng và xét nâng hạng (Cập nhật) | KB-03 / [V4] | KT-04 | ~250 lần/ngày, cao | Thiên | `usp_Loyalty_GhiDiem` (đã cài) |
| DM-04 | Kiểm tra quyền vào cổng (Tìm kiếm) | KB-04 / [V1] | KT-01 | >10.000 lượt/3h, cao | Thiên | `sp_KiemTraQuyenVaoCong` (đề xuất, chưa cài; nền `fn_CoGoiHieuLuc`/`fn_TienIchChoLoaiGoi` đã có) |
| DM-05 | Ghi nhận check-in/check-out (Thêm/Cập nhật) | KB-05 / [V1],[V3] | KT-01 | >10.000 lượt/3h, cao | Tony | `sp_GhiNhanCheckInOut` (đề xuất, chưa cài; bảng `CheckIn` + partition + trigger đã có) |
| DM-06 | Đặt lịch PT, chống trùng lịch (Thêm) | KB-06 / [V2] | KT-05 | ~480 lịch/ngày, cao | Tony | `sp_DatLichPT` (đề xuất, chưa cài; bảng `LichHenPT` + index đã có) |
| DM-07 | Hủy/đổi lịch PT (Cập nhật) | KB-07 / [V2] | KT-05 | 50–100 lần/ngày, TB | Tony | `sp_HuyDoiLichPT` (đề xuất, chưa cài) |
| DM-08 | Hoàn thành và đánh giá buổi PT (Cập nhật) | KB-07 / [V2],[V5] | KT-05 | 430–480 buổi/ngày, cao | Tony | `sp_HoanThanhDanhGiaPT` (đề xuất, chưa cài; `DanhGiaHLV` + unique index đã có) |
| DM-09 | Tra cứu chi nhánh công tác tại ngày D (Tìm kiếm) | KB-08 / [V5] | KT-06 | theo nhu cầu, thấp | Tài | `fn_XacDinhChiNhanhTaiNgay` (đã cài) |
| DM-10 | Điều chuyển nhân viên (Cập nhật) | KB-08 / [V5] | KT-06 | ~5 lần/tháng, thấp | Tài | `sp_DieuChuyenNhanVien` (đã cài) |
| DM-11 | Tính hoa hồng PT theo kỳ (Thống kê) | KB-09 / [V5] | KT-06 | 1 lần/tháng, thấp | Tài | `sp_TinhHoaHongPT` (đã cài) |
| DM-12 | Xóa kết quả hoa hồng kỳ chưa chốt (Xóa) | KB-09 / [V5] | KT-06 | khi cần tính lại, thấp | Tài | `DELETE dbo.HoaHongPT` (kỳ chưa chốt; trigger khóa kỳ đã chốt) |
| DM-13 | Chốt kỳ hoa hồng (Cập nhật trạng thái) | KB-09 / [V5] | KT-06 | 1 lần/tháng, thấp | Tài | `sp_ChotKyHoaHong` (đã cài) |
| DM-14 | Báo cáo doanh thu theo chi nhánh/kỳ (Thống kê) | KB-10 / [V3] | KT-03 | ngày/tháng, thấp | Thảo | `sp_BaoCaoDoanhThu` (đề xuất, chưa cài) |
| DM-15 | Báo cáo tỷ lệ lấp đầy theo khung giờ (Thống kê) | KB-10 / [V3] | KT-03 | ngày/tháng, thấp | Thảo | `sp_BaoCaoTyLeLapDay` (đề xuất, chưa cài) |

## 5. Workplace (file làm việc) theo vai trò

> Workplace bám theo **cấu trúc thực tế** của thư mục demo & web app `FitLife/` (`/home/chistaif/University/FitLife`). Báo cáo nằm ở `docs/Báo cáo GĐ 2(Template).md`. Đường dẫn `scripts/...`, `docs/...`, `app/...` dưới đây đều tính từ gốc `FitLife/`.
>
> Ghi chú trạng thái: *(đã có nội dung)* = file đã viết; *(placeholder)* = hiện mới có khung 1 dòng, cần điền khi triển khai; *(đề xuất, chưa cài)* = đối tượng chỉ nêu trong báo cáo, chưa có trong script.

### File dùng chung / Integrator (`FitLife/`)

- **Triển khai & reset:** `scripts/00_reset_db.sql`, `scripts/deploy_baseline.sql` (base chưa partition/index tối ưu + seed đầy đủ), `scripts/deploy_optimized.sql` (partition CheckIn + index tối ưu + seed đầy đủ), `docker-compose.yml`.
- **Schema & index chung:** `scripts/01_schema/01_tables.sql` *(đã có nội dung)*, `scripts/01_schema/02_indexes.sql` *(đã có nội dung)*, `scripts/01_schema/03_partition_checkin.sql` *(đã có nội dung — chỉ partition `CheckIn`)*.
- **Programmability chung:** `scripts/02_programmability/00_functions.sql`, `10_procs_membership.sql`, `20_procs_sales.sql`, `30_procs_facility.sql`, `90_triggers.sql` *(đã có nội dung)*; `40_procs_checkin_report.sql` *(placeholder — chưa cài thủ tục M3)*.
- **Test chung:** `scripts/04_tests/01_smoke_schema.sql`, `05_constraint_rb38.sql`, `10_test_membership.sql`, `20_test_sales.sql`, `30_test_facility.sql` *(đã có nội dung, đã chạy pass)*; `40_test_checkin_partition.sql` *(placeholder)*.
- **Demo app shell:** `app/server.js`, `app/db.js`, `app/routes/_utils.js`, `app/routes/entities.js`, `app/public/index.html`, `app/public/style.css`, `app/public/app.js`, `app/public/js/common.js`, `app/public/js/shell.js`, `app/public/js/entities.js` (`app/public/js/home.js` là legacy re-export, không dùng ở runtime).

### Tài — M1 / V5 (KB-08, KB-09, KT-06, DM-09..13)

- **Báo cáo:** `docs/Báo cáo GĐ 2(Template).md` — 1.1 KB-08/09; 1.2 dòng 11-12; 1.3 Mẫu 5; 2.1 (cụm Chi nhánh & Nhân sự); 3.1/3.2 hàng M1; 3.3.5; 3.4.1/3.4.2; 4.1/4.2/4.3 KT-06; 5.3 DM-09..13.
- **Schema/index:** bảng `HLV`, `LichSuCongTac`, `MucHoaHongPT`, `KyHoaHong`, `HoaHongPT`, `LichHenPT` trong `scripts/01_schema/01_tables.sql`; index `IX_LichSuCongTac_MaNV_DangMo`, `IX_LichHenPT_ThoiGianBatDau_MaHLV`, `IX_LichHenPT_MaHLV_ThoiGian`, `IX_LichHenPT_HV_Gio`, `IX_LichHenPT_GoiDM` trong `scripts/01_schema/02_indexes.sql`. Đã bỏ bảng mock `LichHenPT_V5Bench`; dùng `dbo.LichHenPT` thật.
- **Script SQL:** `scripts/02_programmability/30_procs_facility.sql` *(đã có nội dung)* — `fn_XacDinhChiNhanhTaiNgay`, `TRG_LichSuCongTac_KhoangCongTac`, `sp_DieuChuyenNhanVien`, `TRG_MucHoaHongPT_AppendOnly`, `TRG_KyHoaHong_KhoaKyChot`, `TRG_KyHoaHong_ChanMoKhoa`, `sp_TinhHoaHongPT`, `sp_ChotKyHoaHong`.
- **Seed/benchmark:** `scripts/03_seed/05_seed_roles_hr_pt.sql` *(đã có nội dung)*; `scripts/03_seed/02_seed_master.sql` *(đã có nội dung)*; `scripts/04_tests/30_test_facility.sql` *(đã có nội dung — KT-06)*.
- **Minh chứng:** `docs/log_kt06.md` (số đo lần chạy lại 27/12/2026: logical reads 831 -> 20, elapsed 27–28 ms -> 4–5 ms), `docs/plan_baseline.png`, `docs/plan_optim.png` (bản dùng trên web app: `app/public/plans/plan_baseline.png`, `app/public/plans/plan_optim.png`). Hai ảnh plan là ảnh tham khảo cũ, không phải Actual Plan của lần chạy lại.
- **Demo app:** `app/routes/module1.js`, `app/public/js/module1.js` *(đã có nội dung, runtime)*; tab nhóm trên UI (`app/public/index.html`): **“Nhân viên và hoa hồng”**.

### Thiên — M2 / V4 + V1 cổng (KB-01, KB-03, KB-04, KT-02, KT-04, KT-01 phần cổng, DM-01,03,04)

- **Báo cáo:** `docs/Báo cáo GĐ 2(Template).md` — 1.1 KB-01/03/04; 1.2 dòng 1-2-5-6; 1.3 Mẫu 1 & Mẫu 4; 2.2; 3.1/3.2 hàng M2; 3.3.1 (phần quyền cổng)/3.3.4; 3.4.1/3.4.2; 4.1/4.2/4.3 KT-01(cổng), KT-02, KT-04; 5.3 DM-01,03,04.
- **Schema/index/trigger:** bảng M2 trong `scripts/01_schema/01_tables.sql` *(đã có nội dung)*; index M2 trong `scripts/01_schema/02_indexes.sql` *(đã có nội dung — `IX_GoiDaMua_Cong`, unique index `DanhGiaHLV`...)* và trigger trong `scripts/02_programmability/90_triggers.sql` *(đã có nội dung)*.
- **Script SQL:** `scripts/02_programmability/00_functions.sql` *(đã có nội dung — `fn_CoGoiHieuLuc`, `fn_TraHang_TyLeGiam`, `fn_TienIchChoLoaiGoi`, `fn_SoBuoiPTConLai`)*; `scripts/02_programmability/10_procs_membership.sql` *(đã có nội dung — `usp_DangKy_HV`, `usp_Tao_GoiDaMua`, `usp_Loyalty_GhiDiem`, `usp_Job_HetHanGoi`, `usp_Job_HetHanDiem`)*. `sp_KiemTraQuyenVaoCong` là đề xuất, chưa cài.
- **Seed/benchmark:** `scripts/03_seed/01_seed_catalog.sql`, `02_seed_master.sql`, `03_seed_transactions.sql` *(đã có nội dung)*; `scripts/04_tests/05_constraint_rb38.sql` *(đã có nội dung — regression RB-38 `CK_GoiDichVu_SoBuoiPT`, tự rollback)*; `scripts/04_tests/10_test_membership.sql` *(đã có nội dung — KT-01 cổng, KT-02, KT-04, pass 24/0)*.
- **Minh chứng:** `docs/log_kt01_cong.md`, `docs/log_kt02.md`, `docs/log_kt04.md` (+ ảnh plan; chưa có file).
- **Demo app:** `app/routes/module2.js`, `app/public/js/module2.js` *(router `/api/m2` mới có `_info` và trả 501; các HTTP endpoint membership đã gắn ở `/api/m1` trong `module1.js`)*; tab nhóm trên UI: **“Hội viên và điểm thưởng”**.

### Tony — M3 / V1,V2 (KB-05, KB-06, KB-07, KT-01 phần check-in, KT-05, DM-05..08)

- **Báo cáo:** `docs/Báo cáo GĐ 2(Template).md` — 1.1 KB-05/06/07; 1.2 dòng 7-8-9-10; 1.3 Mẫu 2; 2.3; 3.1/3.2 hàng M3; 3.3.1 (phần check-in)/3.3.2; 3.4.1/3.4.2; 4.1/4.2/4.3 KT-01(check-in), KT-05; 5.3 DM-05..08.
- **Schema/index/partition/trigger:** `scripts/01_schema/03_partition_checkin.sql` *(đã có nội dung — `pf_CheckIn_ThoiGianVao` / `ps_CheckIn_ThoiGianVao`, partition `CheckIn` theo tháng; `LichHenPT` không partition)*; phần M3 trong `scripts/01_schema/02_indexes.sql` *(đã có nội dung — `IX_Filtered_CheckIn_MaHV_DangMo` non-unique filtered + INCLUDE, `IX_LichHenPT_MaHLV_ThoiGian`, `IX_LichHenPT_HV_Gio`, `IX_DanhGiaHLV_MaLichHen`)* và `scripts/02_programmability/90_triggers.sql` *(đã có nội dung — `trg_CheckIn_MotLuotMo`)*.
- **Script SQL:** `scripts/02_programmability/40_procs_checkin_report.sql` *(placeholder)* — `sp_GhiNhanCheckInOut`, `sp_DatLichPT`, `sp_HuyDoiLichPT`, `sp_HoanThanhDanhGiaPT` mới là đề xuất, chưa cài.
- **Seed/benchmark:** `scripts/03_seed/04_seed_checkin_bulk.sql` *(đã có nội dung — bulk 400.000 dòng `CheckIn`, deploy optimized/baseline đều gọi)*; `scripts/04_tests/40_test_checkin_partition.sql` *(placeholder)*.
- **Minh chứng:** `docs/log_kt01_checkin.md`, `docs/log_kt05.md` (+ ảnh plan; chưa có file).
- **Demo app:** `app/routes/module3.js`, `app/public/js/module3.js` *(router `/api/m3` mới có `_info` và trả 501)*; tab nhóm trên UI: **“Vào phòng tập và lịch huấn luyện”**.

### Thảo — M4 / V3 (KB-02, KB-10, KT-03, DM-02,14,15)

- **Báo cáo:** `docs/Báo cáo GĐ 2(Template).md` — 1.1 KB-02/10; 1.2 dòng 3-4-13; 1.3 Mẫu 3; 2.4; 3.1/3.2 hàng M4; 3.3.3; 3.4.1/3.4.2; 4.1/4.2/4.3 KT-03; 5.3 DM-02,14,15.
- **Schema/index:** bảng hóa đơn trong `scripts/01_schema/01_tables.sql` *(đã có nội dung)*; index M4 trong `scripts/01_schema/02_indexes.sql` *(đã có nội dung — `IX_HoaDon_MaCN_NgayLap`, `IX_ChiTietHoaDonSP_MaSP`)*.
- **Script SQL:** `scripts/02_programmability/20_procs_sales.sql` *(đã có nội dung — `usp_ThanhToan_HoaDon`)*. `sp_BaoCaoDoanhThu`, `sp_BaoCaoTyLeLapDay` là đề xuất, chưa cài.
- **Seed/benchmark:** `scripts/03_seed/03_seed_transactions.sql` *(đã có nội dung)*; `scripts/04_tests/20_test_sales.sql` *(đã có nội dung — KT-03, pass 14/0)*.
- **Minh chứng:** `docs/log_kt03.md` (+ ảnh plan; chưa có file).
- **Demo app:** `app/routes/module4.js`, `app/public/js/module4.js` *(router `/api/m4` mới có `_info` và trả 501)*; tab nhóm trên UI: **“Hóa đơn & Báo cáo”**.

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
