# Mô tả giao diện trang "Lịch tập PT & Ca làm việc" của FitLife Hub

## 1. Tổng quan

- **Kiểu trang:** bảng điều khiển vận hành dành cho nhân viên quầy, dùng để quản lý lịch tập với huấn luyện viên (PT) và ca làm việc.
- **Bố cục:** một cột dọc, canh giữa, lề hai bên rộng. Thanh điều hướng và chân trang trải hết chiều ngang.
- **Thứ tự từ trên xuống:** thanh điều hướng, banner, tab, thanh tra cứu, 4 thẻ thống kê, bảng lịch tập, bảng ca PT, chân trang.
- **Phong cách:** phẳng, hiện đại, chia khối bằng các thẻ (card) bo góc, viền mảnh, đổ bóng nhẹ.

## 2. Màu sắc (mã màu ước lượng từ ảnh)

| Vai trò | Màu |
|---|---|
| Thanh điều hướng | Đen xám (~#212529), logo trắng, menu xám nhạt |
| Màu chủ đạo | Xanh lá đậm (~#14523D) cho nút và tab đang chọn |
| Banner | Gradient xanh rêu rất đậm sang xanh lá đậm |
| Màu nhấn | Xanh nõn chuối (~#B5F59A) cho nút chính và dòng chữ phụ |
| Nền trang | Trắng ngà, hơi ám xám xanh |
| Thẻ | Trắng, viền xám nhạt |
| Trạng thái | Xanh nhạt là "Hoàn thành", hồng nhạt chữ đỏ là "Đã hủy" |

## 3. Các thành phần

### Thanh điều hướng

- Bên trái là logo chữ "FitLife Hub".
- Bên phải có 9 mục: Trang chủ, Bán hàng, Hóa đơn, Loyalty, Tồn kho, Kiểm tra SQL, Lịch PT, Hội viên, Check-in.
- Trong ảnh, mục "Lịch PT" không được làm nổi bật dù đây có vẻ là trang đang mở.

### Banner

- Họa tiết lưới chấm mờ ở nửa phải.
- Bên trái là dòng nhỏ "VẬN HÀNH TẠI QUẦY · NGÀY 25/11/2026", tiêu đề lớn màu trắng và một câu mô tả chức năng.
- Bên phải có nút phụ "Tra mã lịch" (nền trong mờ, có viền) và nút chính "+ Đặt lịch mới" (nền xanh sáng).

### Tab

- "Lịch PT & Khung giờ" đang chọn, có chấm tròn, huy hiệu số 3 và gạch chân xanh đậm.
- "Công tác, Lương & Hoa hồng" đang không chọn, chữ xám.

### Thanh tra trạng thái theo mã lịch

- Một dải ngang có tiêu đề màu xanh bên trái và chú thích bên phải. Trông giống khối có thể bấm để mở rộng.

### 4 thẻ thống kê

Các thẻ rộng bằng nhau, gồm nhãn in hoa, số lớn và chú thích.

| Thẻ | Số | Chú thích |
|---|---|---|
| Lịch khớp bộ lọc | 3 | 0 đã đặt · 1 hoàn thành · 2 đã hủy |
| Đã đặt (chờ xử lý) | 0 | Cần xác nhận hoàn thành hoặc hủy |
| Hoàn thành | 1 | Buổi tập đã chốt hoàn thành |
| Ca PT đã duyệt | 3 | 2 huấn luyện viên có ca |

## 4. Khối "Lịch tập trong ngày"

### Bộ lọc và điều khiển

- Nhóm nút chọn nhanh: Hôm qua, Hôm nay, Ngày mai.
- Ô chọn ngày (11/25/2026), ô nhập Mã PT và nút "Xem lịch".
- Ô tìm nhanh theo mã hội viên, mã PT hoặc mã lịch.
- Danh sách thả xuống "Chi nhánh tập" và "Sắp xếp" (Giờ tập, sớm đến muộn).
- Công tắc đổi chế độ xem: "Bảng chi tiết" (đang chọn) và "Timeline theo ca".
- Bộ lọc trạng thái kèm số đếm: Tất cả (3), Đã đặt (0), Hoàn thành (1), Đã hủy (2).

### Bảng dữ liệu

Tiêu đề in hoa trên nền xanh xám nhạt.

| Giờ tập / Mã lịch | Hội viên | PT | Chi nhánh | Trạng thái | Nút |
|---|---|---|---|---|---|
| 15:00–16:00, HTTP_PROV | D3_HV1 | D3_PT1 | D3_CN1 | Đã hủy (Lỗi cơ sở/PT) | Xem |
| 16:00–17:00, HTTP_VANG | D3_HV1 | D3_PT1 | D3_CN1 | Đã hủy (Vắng mặt) | Xem |
| 17:00–18:00, HTTP_SUB | D3_HV1 | D3_PT2 (dự kiến D3_PT1) | D3_CN1 | Hoàn thành (9/10) | Chi tiết |

Hai dòng đã hủy được làm mờ chữ, giúp dòng còn hiệu lực nổi bật hơn.

### Phân trang

Bên trái ghi "Hiển thị 1–3 / 3 lịch". Bên phải có ô chọn số dòng (10), nút Trước, "Trang 1 / 1" và nút Sau.

## 5. Khối "Ca PT đã duyệt trong ngày"

Khối này chỉ để xem, góc phải có nhãn "3 ca". Mỗi dòng có nút "Dùng ca" để điền nhanh phiếu đặt lịch.

| PT | Chi nhánh | Loại ca | Khung giờ (25/11) |
|---|---|---|---|
| D3_PT2 | D3_CN1 | Ca chủ quản | 14:00–20:00 |
| D3_PT1 | D3_CN1 | Ca chủ quản | 17:00–22:00 |
| D3_PT2 | D3_CN1 | Ca chủ quản | 17:00–22:00 |

**Chân trang:** "FitLife Hub · Demo cơ sở dữ liệu · Không chứa dữ liệu khách hàng thật".

## 6. Nhận xét

**Điểm tốt:** phân cấp thông tin rõ, màu sắc nhất quán, trạng thái dễ nhận biết, thao tác hay dùng được đặt ở chỗ dễ thấy.

**Điểm nên kiểm tra**

- D3_PT2 có hai ca **chồng nhau từ 17:00 đến 20:00**. Nếu quy tắc nghiệp vụ không cho phép thì đây là lỗi dữ liệu hoặc thiếu ràng buộc.
- Hai lịch của D3_PT1 (15:00–17:00) nằm **ngoài ca đã duyệt** của PT này (17:00–22:00). Cả hai đều đã hủy, nhưng bạn nên xác nhận hệ thống có chặn đặt lịch ngoài ca hay không.
- Ngày hiển thị không thống nhất: banner ghi 25/11/2026, còn ô chọn ngày ghi 11/25/2026. Ô ngày mặc định của trình duyệt thường hiển thị theo cài đặt ngôn ngữ của máy.
