# Kế hoạch demo Module 2 (Hội viên & Loyalty) — Thiên

Ngày lập: 27/12/2026  
Căn cứ: `docs/Phan_cong_GĐ2.md` (M2: KB-01, KB-03, KB-04), `docs/Báo cáo GĐ 2.md` và code đã cài trong `app/routes/module2.js`, `app/public/js/module2.js`, `app/public/index.html`.

---

## 1. Phạm vi và thông điệp demo

| DM | KB | KT phụ trách | Vấn đề | Vai trò demo | Đối tượng CSDL / API thực tế | Vị trí trong báo cáo |
| --- | --- | --- | --- | --- | --- | --- |
| DM-01 | KB-01 | KT-02 | [V1], [V4] | Đăng ký hội viên mới + mua gói đầu tiên (Thêm) | `usp_ThanhToan_HoaDon` (TVP `dbo.tvp_DongHoaDon`), gọi bên trong: `usp_DangKy_HV` → `usp_Tao_GoiDaMua` → `usp_Loyalty_GhiDiem`; `POST /api/m2/dang-ky-mua-goi` | 1.1 KB-01; 1.3 KB-01; 2.2; 3.3.1/3.3.4; 4.2–4.3 KT-02; 5.3 DM-01 |
| DM-03 | KB-03 | KT-04 | [V4] | Ghi điểm thưởng, xét nâng hạng (Cập nhật) | `usp_Loyalty_GhiDiem`, các bảng `HoaDon`, `LichSuDiem`, `HoiVien`, `LichSuHang`, `HangThanhVien`; `POST /api/m2/ghi-diem-xet-hang` | 1.1 KB-03; 1.3 KB-03; 2.2; 3.3.4; 4.2–4.3 KT-04; 5.3 DM-03 |
| DM-04 | KB-04 | KT-01 (phần cổng) | [V1] | Kiểm tra quyền vào cổng (Tìm kiếm) | `fn_CoGoiHieuLuc(@MaHV, @HomNay)` trên bảng `GoiDaMua`, dùng filtered index `IX_GoiDaMua_Cong`; `GET /api/m2/kiem-tra-quyen-vao-cong` | 1.1 KB-04; 1.3 KB-04; 3.1; 3.3.1; 4.2–4.3 KT-01 (phần cổng); 5.3 DM-04 |

Thông điệp xuyên suốt:

1. **DM-01**: một giao dịch duy nhất tạo hồ sơ hội viên, hóa đơn, gói đã mua và ghi điểm; lỗi bất kỳ bước nào thì rollback toàn bộ, không để dữ liệu treo (KT-02).
2. **DM-03**: ghi điểm tăng dần bằng sổ `LichSuDiem` + cache `HoiVien.DiemTichLuy`, không quét lại hóa đơn cũ; chỉ thêm `LichSuHang` khi vượt ngưỡng hạng (KT-04, [V4]).
3. **DM-04**: chỉ kiểm tra gói còn hiệu lực trên một bảng `GoiDaMua` bằng hàm `fn_CoGoiHieuLuc`, dùng filtered index nên đáp ứng yêu cầu dưới 50 ms (KT-01 phần cổng, [V1]).

> Phạm vi DM-04 trong app demo: chỉ kiểm tra quyền theo gói của hội viên qua `fn_CoGoiHieuLuc`. App **không** kiểm tra trạng thái thiết bị/chi nhánh trong endpoint này; các phần đó thuộc luồng cổng/check-in M3. Khi trình bày cần nói rõ phạm vi này để tránh mâu thuẫn với mô tả KB-04 đầy đủ trong báo cáo.

---

## 2. Chuẩn bị trước demo

### 2.1. Trạng thái code và môi trường

- Code M2 đã được commit và push ở commit `b25670e` (`feat(m2): implement member registration, loyalty and gate check demo`) trên nhánh `fix/m1-demo-accuracy`.
- **Phải khởi động lại server** trong thư mục `app/` (tiến trình cũ chưa nạp code M2 mới):
  ```bash
  cd app
  node server.js
  ```
- Kiểm tra nhanh API:
  ```bash
  curl -s http://localhost:3000/api/m2/_info
  curl -s http://localhost:3000/api/m2/danh-muc
  curl -s http://localhost:3000/api/m2/hoa-don-chua-ghi-diem
  ```
- Bật tab **“Hội viên và điểm thưởng”** trên UI → 3 tab con: **Đăng ký & mua gói**, **Ghi điểm & xét hạng**, **Kiểm tra gói tập**.

### 2.2. Dữ liệu nền để chọn sẵn

- Hạng thành viên: Silver = 0 điểm, giảm 0%; Gold = 200 điểm, giảm 5%; Platinum = 500 điểm, giảm 10%.
- 12 chi nhánh đang hoạt động và đều có đủ tiện ích Gym/Yoga/Personal Training/Spa-Sauna.
- Nhân viên hợp lệ tại chi nhánh 1: `MaNV = 61` (NV 061, Lễ tân), 73, 85, 97.
- Gói dịch vụ mẫu: `MaGoi = 1` — Gym 3 tháng, 1.500.000đ (15 điểm); `2` — Gym 6 tháng 2.700.000đ; `3` — Gym 12 tháng 4.800.000đ; …
- DM-04:
  - `MaHV = 1`: có 2 gói còn hiệu lực (`Spa 6 tháng` đến 20/05/2027, `Gym 6 tháng` đến 20/06/2027) → dự kiến `1`.
  - `MaHV = 8`: 2 gói đều ở trạng thái `Hết hạn` → dự kiến `0`.
  - `MaHV = 361`: 2 dòng `GoiDaMua` vẫn ghi `Còn hiệu lực` nhưng `NgayHetHan` lớn nhất là 24/07/2026 → dùng để demo biên ngày: `2026-07-24` trả `1`, `2026-07-25` trả `0`.
- DM-03: lúc lập kế hoạch, chọn nhanh **HĐ #89996** (HV #1801 — Trần Minh Nam, hiện 187 điểm, Silver; hóa đơn 4.350.000đ ngày 08/10/2026): dự kiến +43 điểm → 230 điểm → nâng **Gold**. Nếu dry-run đã dùng hóa đơn này, chọn hóa đơn khác trong dropdown có `Điểm tích lũy hiện tại + điểm của hóa đơn ≥ 200` (và < 500), hoặc dùng truy vấn gợi ý ở mục 5.

### 2.3. Lưu ý dữ liệu đã bị thay đổi bởi lần test trước

Trong lần kiểm thử trước có ghi thật vào DB:

- HĐ `#90001` của HV `#40051` (“Hội viên Demo M2”, CCCD `999999999901`, SĐT `0999999901`), kèm gói `#80001`; HĐ này đã có `LichSuDiem`.
- HĐ `#90000` của HV `#361` đã được ghi điểm (+9), nên `DiemTichLuy` của HV #361 đã thay đổi so với seed.

Vì vậy:

- Không dùng lại CCCD/SĐT của HV #40051 cho DM-01.
- Nếu muốn demo sạch như seed, nạp lại DB theo quy trình nhóm trước buổi demo; nếu không, dùng dữ liệu mới và ghi chú các bản ghi test cũ.
- Không cố xóa các bản ghi test bằng tay: trigger `trg_HoiVien_CamXoa`, `trg_LichSuDiem_BaoVe`, `trg_LichSuHang_BaoVe`, `trg_GoiDaMua_BaoVe` chặn xóa/sửa lịch sử.

---

## 3. Kịch bản demo chi tiết (khoảng 12–15 phút)

### 3.1. Mở đầu (1–2 phút)

- Nêu phạm vi M2: 3 KB (KB-01, KB-03, KB-04), 3 DM (DM-01, DM-03, DM-04), phụ trách 3 KT (KT-02, KT-04, KT-01 phần cổng).
- Chỉ ra 2 vấn đề chính được giải quyết: [V4] tính lại hạng/điểm gây nghẽn (DM-03) và [V1] kiểm tra quyền vào cổng phải nhanh (DM-04); DM-01 minh họa giao dịch tổng hợp không dữ liệu treo (KT-02).
- Nêu các đối tượng CSDL chính: `HoiVien`, `LichSuHang`, `LichSuDiem`, `GoiDaMua`, filtered index `IX_GoiDaMua_Cong`, các procedure con và `fn_CoGoiHieuLuc`.

### 3.2. DM-01 — Đăng ký hội viên và mua gói đầu tiên (3–4 phút)

**Thao tác trên UI**

1. Mở tab **Hội viên và điểm thưởng → Đăng ký & mua gói**.
2. Nhập hội viên mới (dùng CCCD/SĐT chưa tồn tại trong DB):
   - Họ tên: `Hội viên Demo M2` (hoặc tên khác).
   - Giới tính: `Nam`; Ngày sinh: `1995-05-20`.
   - CCCD: 12 chữ số mới; SĐT: 10 chữ số bắt đầu bằng `0`, mới; Email tùy chọn.
   - Chi nhánh: `1 — Chi nhánh 01`; Nhân viên: chọn `61 — NV 061 (Lễ tân)`.
   - Gói dịch vụ: `1 — Gym 3 tháng`; Hình thức: `Tiền mặt`; Thời điểm giao dịch: để trống.
3. Bấm **Đăng ký & mua gói**.

**Kết quả mong đợi trên UI**

- Thông báo thành công: đã tạo hóa đơn mới, hội viên mới, kích hoạt gói Gym 3 tháng và cộng 15 điểm.
- Bảng kết quả:
  - Hạng hiện tại: Silver; Điểm tích lũy: 15.
  - Gói: Gym 3 tháng; hiệu lực từ hôm nay đến đúng +3 tháng.
  - Tổng tiền hàng = 1.500.000đ; giảm giá = 0đ; số tiền thanh toán = 1.500.000đ; điểm cộng thêm = 15.

**Đối chiếu CSDL sau khi chạy** (thay `@MaHD`, `@MaHV` bằng kết quả trên UI):

```sql
SELECT * FROM dbo.HoiVien WHERE MaHV = @MaHV;
SELECT * FROM dbo.LichSuHang WHERE MaHV = @MaHV;
SELECT * FROM dbo.HoaDon WHERE MaHD = @MaHD;
SELECT * FROM dbo.ChiTietHoaDon WHERE MaHD = @MaHD;
SELECT * FROM dbo.ChiTietHoaDonGoi WHERE MaHD = @MaHD;
SELECT * FROM dbo.GoiDaMua WHERE MaHD = @MaHD;
SELECT * FROM dbo.LichSuDiem WHERE MaHD = @MaHD;
SELECT dbo.fn_CoGoiHieuLuc(@MaHV, CAST(SYSDATETIME() AS DATE)) AS DuocVao;
```

Kỳ vọng: đúng 1 dòng mỗi bảng trên; `HoiVien.DiemTichLuy = 15`; `LichSuHang` có Silver; `HoaDon.GiamGia = 0`; `GoiDaMua.TrangThai = N'Còn hiệu lực'`; `LichSuDiem.SoDiem = 15`, `TrangThaiXet = N'Còn hạn'`; `fn_CoGoiHieuLuc = 1`.

**Giải thích gọi CSDL**: `POST /api/m2/dang-ky-mua-goi` dựng bảng TVP `dbo.tvp_DongHoaDon` 1 dòng (`STT=1, MaGoi=1, SoLuong=1`) và gọi `usp_ThanhToan_HoaDon`. Procedure mở transaction, gọi `usp_DangKy_HV` (tạo hồ sơ + hạng Silver), ghi hóa đơn/chi tiết, gọi `usp_Tao_GoiDaMua` (kiểm tra chi nhánh/tiện ích, tạo gói), gọi `usp_Loyalty_GhiDiem` (+15 điểm), rồi commit. Lỗi ở bất kỳ bước nào → rollback toàn bộ.

**Kiểm chứng giao dịch không dữ liệu treo (nếu thời gian hoặc dùng làm minh chứng KT-02)**

- Cách 1 (UI): nhập CCCD sai định dạng → API trả lỗi kiểm tra, không ghi dữ liệu; nhưng đây mới là validate đầu vào, chưa chứng minh rollback sau khi đã tạo hồ sơ.
- Cách 2 (khuyên dùng, gọi API với `maGoi` không tồn tại để lỗi xảy ra **sau khi** `usp_DangKy_HV` đã chèn hồ sơ):
  ```bash
  curl -s -X POST http://localhost:3000/api/m2/dang-ky-mua-goi \
    -H 'Content-Type: application/json' \
    -d '{"hoTenHV":"HV Rollback M2","gioiTinh":"Nam","ngaySinh":"1995-05-20","cccd":"<CCCD_MỚI_12_SỐ>","sdtHV":"<SĐT_MỚI_10_SỐ>","maCN":1,"maNVLap":61,"maGoi":9999,"hinhThucThanhToan":"Tiền mặt"}'
  ```
  Kỳ vọng: API báo lỗi “Sản phẩm hoặc gói dịch vụ không tồn tại.” (SQL error 50017); sau đó:
  ```sql
  SELECT COUNT(*) AS SoHoSoTreo FROM dbo.HoiVien WHERE CCCD = '<CCCD_MỚI_12_SỐ>';
  ```
  Kết quả phải là `0` — chứng minh `usp_DangKy_HV` đã bị rollback cùng transaction, không để lại hồ sơ treo.

### 3.3. DM-03 — Ghi điểm và xét nâng hạng (3–4 phút)

**Thao tác trên UI**

1. Mở tab **Ghi điểm & xét hạng**.
2. Trong dropdown **“Chọn nhanh hóa đơn chưa ghi điểm”**, chọn hóa đơn `#89996` (HV #1801 — Trần Minh Nam, ngày 08/10/2026, tổng tiền hàng 4.350.000đ). Form tự điền Mã HĐ, Mã HV, Tổng tiền hàng, Ngày lập.
3. Giữ **Thời điểm xét hạng** trống (= hiện tại) → bấm **Ghi điểm & xét hạng**.

> Nếu chọn hóa đơn khác, luôn chọn từ dropdown hoặc nhập đúng `TongTienHang` thực tế của hóa đơn (API tính điểm theo giá trị form gửi lên, không tự đọc lại tổng tiền từ DB).

**Kết quả mong đợi trên UI**

- Thông báo: đã ghi **43 điểm** cho HV #1801 từ HĐ #89996; nâng hạng mới **Gold**.
- Bảng kết quả: Điểm ghi thêm = 43; Hạng mới = Gold; Điểm tích lũy = 230 (187 + 43); Hạng hiện tại = Gold.
- Bảng lịch sử hạng gần đây có thêm dòng `Gold` ở thời điểm vừa xét; hạng Silver cũ vẫn còn.
- Dropdown tự tải lại và không còn HĐ #89996.

**Đối chiếu CSDL**

```sql
SELECT MaHD, MaHV, ThoiDiem, SoDiem, TrangThaiXet
FROM dbo.LichSuDiem WHERE MaHD = 89996;

SELECT MaHV, HoTenHV, DiemTichLuy
FROM dbo.HoiVien WHERE MaHV = 1801;

SELECT TOP (3) lh.ThoiDiemHieuLuc, hv.TenHang
FROM dbo.LichSuHang AS lh
JOIN dbo.HangThanhVien AS hv ON hv.MaHang = lh.MaHang
WHERE lh.MaHV = 1801
ORDER BY lh.ThoiDiemHieuLuc DESC;

SELECT TyLeGiamGia FROM dbo.fn_TraHang_TyLeGiam(1801); -- 0.050 (Gold)
```

Kỳ vọng: `LichSuDiem` có 1 dòng `SoDiem = 43`, `TrangThaiXet = N'Còn hạn'`; `HoiVien.DiemTichLuy = 230`; `LichSuHang` có dòng mới nhất hạng Gold; hóa đơn #89996 không bị sửa `GiamGia` (giảm giá 5% chỉ áp dụng cho hóa đơn kế tiếp).

**Ca âm cần thử nhanh (nếu có thời gian)**

- Ghi lại đúng HĐ #89996 (nhập tay Mã HĐ 89996, Mã HV 1801, tổng tiền 4.350.000, ngày 2026-10-08) → API từ chối: “Hóa đơn #89996 đã được ghi điểm trước đó.”; không phát sinh dòng mới.
- Đổi Mã HV sai (ví dụ 1) với HĐ 89996 → API từ chối: “Hóa đơn #89996 thuộc hội viên #1801, không phải #1.”; không ghi dữ liệu.
- Ca tổng tiền < 100.000đ (không có điểm) và nâng hạng Gold/Platinum đã được kiểm chứng bằng test P5/P6 trong `scripts/04_tests/10_test_membership.sql`; có thể trích kết quả PASS khi bị hỏi thay vì tạo dữ liệu mới trên UI.

**Giải thích gọi CSDL**: req gọi `usp_Loyalty_GhiDiem` trong transaction; procedure khóa dòng `HoiVien` (`UPDLOCK, HOLDLOCK`), tính `SoDiem = FLOOR(TongTienHang / 100000)`, chèn `LichSuDiem`, cộng dồn `HoiVien.DiemTichLuy`, tìm hạng theo ngưỡng và chỉ chèn `LichSuHang` khi hạng mới cao hơn. PK `LichSuDiem(MaHD)` chặn ghi điểm hai lần cho cùng hóa đơn.

### 3.4. DM-04 — Kiểm tra quyền vào cổng (2–3 phút)

**Thao tác trên UI** — tab **Kiểm tra gói tập**; lần lượt nhập Mã HV/ngày và quan sát kết quả:

| Lần | Mã HV | Ngày kiểm tra | Kết quả mong đợi |
| --- | --- | --- | --- |
| 1 | Mã HV vừa tạo ở DM-01 | để trống (hôm nay) | `duocVao = true`, `coGoiHieuLuc = 1`, hiển thị gói Gym 3 tháng; báo **MỞ cổng** |
| 2 | `1` (nút điền ví dụ có gói) | để trống | `1`; hiển thị 2 gói còn hiệu lực |
| 3 | `8` (nút điền ví dụ không có gói) | để trống | `0`; báo **ĐÓNG cổng**, không có gói còn hiệu lực |
| 4 | `361` | `2026-07-24` | `1` (đúng ngày hết hạn) |
| 5 | `361` | `2026-07-25` | `0` (quá ngày hết hạn, dù 2 dòng `GoiDaMua` vẫn ghi `Còn hiệu lực`) |
| 6 | `999999` | để trống | `0`; thông báo không tìm thấy hội viên, **ĐÓNG cổng** |

Sau lần 4–5, xóa ô ngày về trống để tránh ảnh hưởng lần sau.

**Đối chiếu CSDL**

```sql
SELECT MaHV, MaGoiDM, TrangThai,
       CONVERT(VARCHAR(10), NgayBatDau, 23) AS NgayBatDau,
       CONVERT(VARCHAR(10), NgayHetHan, 23) AS NgayHetHan
FROM dbo.GoiDaMua
WHERE MaHV IN (1, 8, 361)
ORDER BY MaHV, NgayHetHan;

SELECT dbo.fn_CoGoiHieuLuc(361, '2026-07-24') AS DungNgayHetHan,
       dbo.fn_CoGoiHieuLuc(361, '2026-07-25') AS QuaNgayHetHan;
```

**Giải thích gọi CSDL**: req gọi `GET /api/m2/kiem-tra-quyen-vao-cong`; backend gọi `dbo.fn_CoGoiHieuLuc(@MaHV, @HomNay)` — hàm `EXISTS` trên `GoiDaMua` với `TrangThai = N'Còn hiệu lực'` và `NgayHetHan >= @HomNay` (so sánh hằng để optimizer chọn filtered index `IX_GoiDaMua_Cong`). Gói quá hạn được job `usp_Job_HetHanGoi` cập nhật trạng thái lúc 00:00:01; hàm vẫn kiểm tra `NgayHetHan` nên đúng cả khi trạng thái chưa kịp chuyển sang `Hết hạn`.

**Đo minh chứng KT-01 phần cổng (nên chuẩn bị sẵn, trình bày ngắn khi nói về [V1])**

1. Chạy `SET STATISTICS IO, TIME ON` với truy vấn hàm `fn_CoGoiHieuLuc` trên HV mẫu (3 lần, buffer ấm), bật Actual Execution Plan → kỳ vọng thấy Index Seek trên `IX_GoiDaMua_Cong` của `GoiDaMua`, logical reads thấp, elapsed/thời gian thực thi dưới 50 ms.
2. Chạy baseline (truy vấn nối chuỗi cũ để kiểm tra hạn gói) để so sánh:
   ```sql
   SELECT CASE WHEN EXISTS (
       SELECT 1
       FROM dbo.HoaDon AS hd
       JOIN dbo.ChiTietHoaDonGoi AS cthg ON cthg.MaHD = hd.MaHD
       JOIN dbo.GoiDichVu AS gd ON gd.MaGoi = cthg.MaGoi
       WHERE hd.MaHV = 1
         AND DATEADD(MONTH, gd.ThoiHan, hd.NgayLap) >= '2026-12-27'
   ) THEN 1 ELSE 0 END AS BaselineDuocVao;
   ```
3. Ghi lại: cấu hình, 3 lần đo (elapsed, CPU, logical reads, physical reads, số dòng), 2 ảnh Actual Plan trước/sau, kết luận operator chính và đánh đổi; lưu `docs/log_kt01_cong.md` và ảnh plan dùng cho báo cáo 4.3.

---

## 4. Chuẩn bị minh chứng KT và đối chiếu với báo cáo

### 4.1. Ba bài KT của M2 cần có số liệu/log trước khi nộp

| Mã KT | Nội dung cần đo/kiểm chứng | Cách lấy minh chứng | File/log nên tạo |
| --- | --- | --- | --- |
| KT-01 (phần cổng) | Kiểm tra quyền vào cổng bằng `fn_CoGoiHieuLuc` + filtered index so với truy vấn nối chuỗi cũ; đúng kết quả, nhanh (<50 ms), reads thấp | `STATISTICS IO/TIME` + Actual Plan 3 lần mỗi cấu hình; kịch bản HV 1 / HV 8 / HV 361 (biên ngày) | `docs/log_kt01_cong.md`, ảnh 2 Actual Plan |
| KT-02 | KB-01: đăng ký HV + mua gói đầu tiên trong 1 giao dịch, không dữ liệu treo khi lỗi | Chạy test `scripts/04_tests/10_test_membership.sql`, `scripts/04_tests/20_test_sales.sql` (S10–S14, P1–P6…) và ghi kết quả PASS/FAIL; so sánh trước/sau khi lỗi ở bước sau (không transaction/tách bước vs `usp_ThanhToan_HoaDon`); kiểm tra số dòng các bảng liên quan = 0 khi rollback; có thể đo `STATISTICS IO/TIME` 3 lần cho ca thành công | `docs/log_kt02.md` |
| KT-04 | KB-03: ghi điểm tăng dần + xét nâng hạng thay vì tính lại 12 tháng | So sánh baseline quét/đối chiếu hóa đơn 12 tháng với `usp_Loyalty_GhiDiem` (chỉ thêm `LichSuDiem`, cộng cache, thêm `LichSuHang` khi vượt ngưỡng) trên dữ liệu seed (khoảng 80.000 `LichSuDiem`, 90.000 `HoaDon`); đo logical reads/elapsed 3 lần; đối soát `HoiVien.DiemTichLuy = SUM(SoDiem còn hạn)`; minh họa ca `usp_Job_HetHanDiem` khi hết hạn điểm | `docs/log_kt04.md` |

Lưu ý: không ghi số liệu ước đoán vào báo cáo; chỉ điền số đo thực tế kèm môi trường đo (container SQL Server 2022, buffer ấm, không drop buffer) giống cách làm ở `docs/log_kt06.md`.

### 4.2. Đối chiếu những phần báo cáo đã có / cần bổ sung cho M2

| Mục trong `docs/Báo cáo GĐ 2.md` | Hiện trạng liên quan M2 | Cần làm để khớp demo/báo cáo |
| --- | --- | --- |
| 1.1 Bảng 10 kịch bản; 1.2 Ma trận tham chiếu | Đã có KB-01, KB-03, KB-04 | Giữ nguyên; rà lại các dòng bảng M2 (HoiVien, LichSuHang, LichSuDiem, GoiDaMua) khớp 3 KB |
| 1.3 Phân tích truy vấn mẫu | Đã có KB-01, KB-03, KB-04 | Sửa lỗi nhỏ KB-01: `HangThanhVien.Hang` → `HangThanhVien.MaHang`; thống nhất mô tả KB-04 với phạm vi hàm `fn_CoGoiHieuLuc` (nếu báo cáo mô tả thêm thiết bị/chi nhánh thì ghi rõ đó là phạm vi KB-04 tổng thể, app demo chỉ hiện thực phần gói) |
| 2.2 Cụm Hội viên – Gói dịch vụ – Loyalty | Đã đủ bảng/ thuộc tính/ ràng buộc | Kiểm tra lại tên cột khi đối chiếu; giữ `GoiDaMua` là bảng phẳng `(MaHV, NgayHetHan, TrangThai)` và `LichSuDiem` PK `MaHD` |
| 3.1 Index; 3.2 Partition | Đã có `IX_GoiDaMua_Cong` filtered; unique index `HoiVien(SDTHV/CCCD)`; bảng M2 không partition | Giữ nguyên; nêu rõ `fn_CoGoiHieuLuc` so sánh hằng `TrangThai = N'Còn hiệu lực'` để dùng filtered index |
| 3.3.1 [V1]; 3.3.4 [V4] | Đã có giải pháp cho `fn_CoGoiHieuLuc`/`usp_Job_HetHanGoi` và `usp_Loyalty_GhiDiem`/`usp_Job_HetHanDiem` | Bổ sung/kiểm tra tên thực tế `usp_ThanhToan_HoaDon` → `usp_DangKy_HV` → `usp_Tao_GoiDaMua` → `usp_Loyalty_GhiDiem`; nêu vai trò trigger bảo vệ lịch sử |
| 3.4 (hiện chưa có trong báo cáo) | Báo cáo đang nhảy từ 3.3.5 sang Chương 4; nhiều chỗ ghi “Ch.3.4” | **Thêm mục 3.4** mô tả procedure/function/trigger M2: `usp_ThanhToan_HoaDon` (TVP, transaction, retry deadlock, mã lỗi 50004/50006/50010/50014/50017/50018), `usp_DangKy_HV`, `usp_Tao_GoiDaMua`, `usp_Loyalty_GhiDiem`, `fn_CoGoiHieuLuc`, `fn_TraHang_TyLeGiam`, `fn_TienIchChoLoaiGoi`, `fn_SoBuoiPTConLai`, `usp_Job_HetHanGoi`, `usp_Job_HetHanDiem`, 5 trigger |
| 4.1 Bộ dữ liệu; 4.2 Danh sách KT | **4.2 đang lệch**: KT-01 chỉ mô tả check-in của Tony; KT-02 đang ghi “Báo cáo doanh thu theo ngày…” (thuộc KB-10, không phải KB-01); KT-04 mô tả cũ/chưa đủ tiêu chí | Cập nhật KT-01 tách rõ phần **cổng KB-04 (Thiên)** và phần check-in KB-05 (Tony/Tài); thay nội dung KT-02 đúng KB-01/V1,V4 (giao dịch mua gói đầu tiên, không dữ liệu treo); làm rõ KT-04 theo `usp_Loyalty_GhiDiem` + `usp_Job_HetHanDiem` |
| 4.3 Kết quả trước/sau | KT-01 còn tiêu đề placeholder `<Tên ngắn>`; KT-02 đang đặt tiêu đề báo cáo doanh thu; KT-04 mới có tiêu đề, chưa có nội dung | Điền bảng đo 3+3 lần, ảnh Actual Plan, giải thích & đánh đổi cho đúng 3 KT của M2 (dùng log mục 4.1; không sao chép số của KT-06) |
| 5.1/5.2 | Mô tả chung kiến trúc web app | Có thể bổ sung danh sách endpoint `/api/m2` mới (xem `_info`) và ghi rõ file `app/routes/module2.js`, `app/public/js/module2.js` đã chạy thật |
| 5.3 Bảng DM | Đang ghi tên cũ: DM-01 `sp_DangKyHoiVien_MuaGoi`, DM-03 `sp_GhiDiem_XetHang`, DM-04 `sp_KiemTraQuyenVaoCong` | Cập nhật đúng đối tượng đang cài: DM-01 `usp_ThanhToan_HoaDon` (gọi `usp_DangKy_HV`, `usp_Tao_GoiDaMua`, `usp_Loyalty_GhiDiem`); DM-03 `usp_Loyalty_GhiDiem`; DM-04 `fn_CoGoiHieuLuc` (trên `IX_GoiDaMua_Cong`) |
| 6.1 Đánh giá cá nhân (Nguyễn Ngọc Thiên — MSSV 24127545) | Đang để trống | Ghi phần việc: schema/index/trigger/function/procedure/test M2; app demo M2; minh chứng commit `b25670e`, file code, test PASS, log KT-01/02/04 |
| `docs/Phan_cong_GĐ2.md` | Ghi “M2 router mới có `_info` + 501; DM-04 chưa cài” | Đây là file làm việc nội bộ; nếu dùng lại để bàn giao thì cập nhật ghi chú M2 đã cài, nhưng không cần nộp kèm báo cáo |

### 4.3. Truy vấn gợi ý chọn hóa đơn DM-03 phù hợp (nếu hóa đơn mẫu đã bị dùng)

```sql
SELECT TOP (15)
       hd.MaHD, hd.MaHV, hv.HoTenHV, hv.DiemTichLuy,
       CONVERT(VARCHAR(10), hd.NgayLap, 23) AS NgayLap,
       SUM(CAST(c.SoLuong AS DECIMAL(18,0)) * c.DonGia) AS TongTienHang,
       FLOOR(SUM(CAST(c.SoLuong AS DECIMAL(18,0)) * c.DonGia) / 100000) AS DiemThem
FROM dbo.HoaDon AS hd
JOIN dbo.HoiVien AS hv ON hv.MaHV = hd.MaHV
JOIN dbo.ChiTietHoaDon AS c ON c.MaHD = hd.MaHD
WHERE NOT EXISTS (SELECT 1 FROM dbo.LichSuDiem AS d WHERE d.MaHD = hd.MaHD)
GROUP BY hd.MaHD, hd.MaHV, hv.HoTenHV, hv.DiemTichLuy, hd.NgayLap
HAVING hv.DiemTichLuy + FLOOR(SUM(CAST(c.SoLuong AS DECIMAL(18,0)) * c.DonGia) / 100000) >= 200
   AND hv.DiemTichLuy + FLOOR(SUM(CAST(c.SoLuong AS DECIMAL(18,0)) * c.DonGia) / 100000) < 500
ORDER BY hd.MaHD DESC;
```

---

## 5. Checklist trước buổi demo

- [ ] Khởi động lại server trong `app/`; mở app, thử `/api/m2/_info` trả về bình thường.
- [ ] Chạy thử toàn bộ luồng DM-01 → DM-03 → DM-04 trên trình duyệt (dùng CCCD/SĐT tạm), ghi lại mã HV/HĐ dùng cho demo; sau đó chọn bộ dữ liệu mới cho buổi trình bày hoặc nạp lại seed nếu muốn sạch.
- [ ] Chuẩn bị sẵn CCCD 12 số và SĐT 10 số chưa tồn tại cho DM-01; kiểm tra trước bằng `SELECT ... FROM HoiVien WHERE CCCD/SDTHV = ...`.
- [ ] Xác nhận HĐ #89996 (hoặc hóa đơn thay thế) còn chưa có `LichSuDiem` và điểm hiện tại + điểm mới vượt 200 nhưng dưới 500.
- [ ] Xác nhận HV 1, HV 8, HV 361 và ngày biên `2026-07-24` / `2026-07-25` trả đúng kết quả; xóa trắng ô ngày trước khi demo.
- [ ] Chuẩn bị sẵn cửa sổ SQL/terminal để chạy truy vấn đối chiếu và lệnh curl rollback; thu gọn cửa sổ không cần thiết.
- [ ] Đã có 3 file log KT-01(cổng), KT-02, KT-04 và ảnh Actual Plan; đã cập nhật báo cáo mục 3.4, 4.2, 4.3, 5.3, 6.1.
- [ ] Mở sẵn các mục để chứng minh: `scripts/02_programmability/00_functions.sql` (`fn_CoGoiHieuLuc`), `10_procs_membership.sql` (`usp_Loyalty_GhiDiem`), `20_procs_sales.sql` (`usp_ThanhToan_HoaDon`), `scripts/01_schema/02_indexes.sql` (`IX_GoiDaMua_Cong`), `app/routes/module2.js`.

### Câu hỏi dự phòng khi bảo vệ

- **Vì sao DM-04 không tạo `sp_KiemTraQuyenVaoCong`?** Vì đã thống nhất dùng `fn_CoGoiHieuLuc` trực tiếp trên `GoiDaMua` phẳng + filtered index; không cần procedure bọc và giảm tầng xử lý.
- **Vì sao vẫn cần job `usp_Job_HetHanGoi` nếu hàm đã kiểm tra ngày?** Hàm đúng ngay cả khi trạng thái chưa cập nhật; job chuyển trạng thái dữ liệu về `Hết hạn` để dọn dữ liệu và giữ nhất quán báo cáo/tra cứu khác.
- **Vì sao dùng `usp_ThanhToan_HoaDon` cho DM-01 thay vì gọi lẻ `usp_DangKy_HV` rồi `usp_Tao_GoiDaMua`?** Để hồ sơ HV, hóa đơn, gói và điểm nằm trọn trong một transaction; lỗi giữa chừng rollback hết, không để hồ sơ/giao dịch treo.
- **Vì sao điểm/hạng có thể lệch cache?** Cache là tổng điểm cộng dồn; đối soát định kỳ với `SUM(SoDiem)` các dòng `TrangThaiXet = N'Còn hạn'`; job hết hạn điểm chạy 00:10:00 cập nhật cache và ghi hạ hạng.
- **Tại sao xét hạng lúc ghi điểm chỉ nâng hạng?** Hạ hạng do hết hạn điểm được xử lý bởi `usp_Job_HetHanDiem`; hạng mới chỉ giảm giá từ hóa đơn kế tiếp.
