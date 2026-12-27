**TRƯỜNG ĐẠI HỌC KHOA HỌC TỰ NHIÊN**

**KHOA CÔNG NGHỆ THÔNG TIN**

\-----༺📖༻-----

**24HTTT1**

**NHÓM 1**

**BÁO CÁO GIAI ĐOẠN II:**

**Thiết kế mức vật lý, tối ưu hiệu năng**

**& Cài đặt ứng dụng**

**ĐỒ ÁN MÔN HỌC CƠ SỞ DỮ LIỆU NÂNG CAO**

**CNTT CHƯƠNG TRÌNH ĐỀ ÁN**

Tp. Hồ Chí Minh, tháng 11/2026

**TRƯỜNG ĐẠI HỌC KHOA HỌC TỰ NHIÊN**

**KHOA CÔNG NGHỆ THÔNG TIN**

\-----༺📖༻-----

**24HTTT1**

**NHÓM 1**

**NGUYỄN CHÍ TÀI	– 24127529**

**NGUYỄN TRƯƠNG NGỌC THẢO	– 24127543**

**NGUYỄN NGỌC THIÊN	– 24127545**

**ĐÀNG THẾ TONY	– 24127561**

**BÁO CÁO GIAI ĐOẠN II:**

**Thiết kế mức vật lý, tối ưu hiệu năng**

**& Cài đặt ứng dụng**

**ĐỒ ÁN MÔN HỌC CƠ SỞ DỮ LIỆU NÂNG CAO**

**CNTT CHƯƠNG TRÌNH ĐỀ ÁN**

**GIẢNG VIÊN HƯỚNG DẪN**

**TS. VŨ THỊ MỸ HẰNG**

**ThS. TIẾT GIA HỒNG**

Tp. Hồ Chí Minh, tháng 11/2026

**MỤC LỤC**

# **CHƯƠNG 0\. THÔNG TIN CHUNG**

## **0.1 Thông tin nhóm và phân công vai trò Giai đoạn II**

| STT | Họ tên | MSSV | Email | Vai trò/nhiệm vụ chính GĐ2 |
| :---: | ----- | ----- | ----- | ----- |
| 1 | Nguyễn Chí Tài | 24127529 |  | M1/V5 – chi nhánh & hoa hồng, KT-06, DM-09..13 |
| 2 | Nguyễn Trương Ngọc Thảo | 24127543 |  | M4/V3 – hóa đơn & báo cáo, KT-03, DM-02/14/15 |
| 3 | Nguyễn Ngọc Thiên | 24127545 |  | M2/V4 – hội viên, gói, điểm thưởng, cổng vào, KT-02/04/01 |
| 4 | Đàng Thế Tony | 24127561 |  | M3/V1,V2 – check-in, lịch hẹn PT, đánh giá, KT-01/05 |

## **0.2 Công cụ quản lý phân công và theo dõi tiến độ**

* **Công cụ sử dụng:** \<Trello/Jira/GitHub Projects/Notion/...\>

* **Liên kết workspace/board:** \<URL\>

* **Cách nhóm theo dõi:** \<quy ước cột trạng thái, nhãn, người phụ trách, hạn chót, review, ...\>

* **Minh chứng:** \<chèn ảnh chụp board/timeline/burndown, ghi ngày chụp\>

| Hạng mục theo dõi | Người phụ trách | Trạng thái | Link/Minh chứng |
| ----- | ----- | ----- | ----- |
| Thiết kế vật lý |  |  |  |
| Script CSDL/Index/Partition |  |  |  |
| Sinh dữ liệu kiểm chứng |  |  |  |
| Benchmark trước/sau tối ưu |  |  |  |
| Ứng dụng demo |  |  |  |
| Tổng hợp báo cáo |  |  |  |

## **0.3 Phạm vi báo cáo Giai đoạn II và kế thừa từ Giai đoạn I**

Báo cáo GĐ2 cụ thể hóa mô hình khái niệm GĐ1 thành thiết kế vật lý và cài đặt trên SQL Server 2022: schema 28 bảng thật theo cụm nghiệp vụ, index/partition/trigger, các hàm và thủ tục nghiệp vụ đã cài, bộ dữ liệu kiểm chứng quy mô lớn (nhiều bảng ≥ 70.000 dòng), đo trước/sau tối ưu cho KT-06 và ứng dụng web demo trong phạm vi thực tế đã hoàn thiện. Các hạng mục mới ở mức đề xuất (thủ tục M3, báo cáo doanh thu/tỷ lệ lấp đầy, một phần giao diện M2–M4) được ghi rõ là đề xuất, không tính là đã triển khai.

| Hạng mục GĐ1 | Nội dung kế thừa giữ nguyên | Điểm cần cụ thể hóa/bổ sung ở GĐ2 | Vấn đề liên quan |
| ----- | ----- | ----- | ----- |
| Mô hình thực thể – thuộc tính – mối kết hợp (28 bảng) | Tên bảng/cột, khóa, ràng buộc nghiệp vụ RB-01…RB-113 | Kiểu dữ liệu vật lý, PK/FK/CHECK/DEFAULT, bảng con kế thừa `NhanVien`, cột cache `HoiVien.DiemTichLuy`, bỏ cột dẫn xuất `TongHoaHong` | Chương 2 |
| Kịch bản truy vấn KB-01…KB-10 và vấn đề V1–V5 | Câu truy vấn mẫu, tần suất, bảng liên quan | Index filtered/covering, partition `CheckIn` theo tháng, cơ chế transaction/khóa, kiểm chứng KT-06 | Chương 1, 3, 4 |
| Quy trình nghiệp vụ và ứng dụng demo | Luồng hội viên, bán hàng, lịch PT, nhân sự – hoa hồng | Ứng dụng Node.js/Express gọi CSDL thật cho M1/V5 và API M2; metadata/501 cho phần chưa gắn demo | Chương 5 |

# **CHƯƠNG 1\. Xác định kịch bản truy vấn**

## **1.1 Bảng 10 kịch bản sử dụng**

| Mã KB | Tên kịch bản sử dụng | Loại thao tác | Quy trình GĐ1 liên quan | Tần suất ước tính | Vấn đề liên quan |
| ----- | ----- | ----- | ----- | ----- | ----- |
| KB-01 | Đăng ký hồ sơ hội viên mới | Ghi | QT-05, HV-01 | ≈ 40 hồ sơ / ngày (GD-11) | \[V1\], \[V4\] |
| KB-02 | Lập hóa đơn (bán lẻ, mua gói, hoặc hỗn hợp)  | Ghi  | QT-12, QT-06 · CI-24–27, CI-29, GOI-03  | ≈ 500 HĐ/ngày (\~350 bán lẻ \+ \~150 gói/hỗn hợp)  | \[V3\], \[V4\]  |
| KB-03 | Ghi điểm thưởng và xét nâng hạng khi thanh toán | Ghi | QT-07 · LY-01, LY-04 | ≈ 250 lần/ngày | \[V4\] |
| KB-04 | Kiểm tra quyền vào cổng (GOI-06) | Đọc | QT-08, QT-06 · GOI-06, CI-03 | \> 10.000 lượt trong 17h–20h (GD-02) | \[V1\] |
| KB-05 | Quét QR check-in/check-out và ghi log lượt tập | Ghi | QT-08 · CI-01, CI-02, CI-04 | \> 10.000 lượt/3h; ≈ 2 lần quét/lượt | \[V1\], \[V3\] |
| KB-06 | Đặt lịch PT và kiểm tra trùng lịch HLV | Ghi | QT-10 · CI-10, CI-11, GOI-05 | ≈ 480 lịch/ngày (GD-08, GD-29) | \[V2\] |
| KB-07 | Hủy/đổi lịch, hoàn thành buổi PT và đánh giá HLV | Hỗn hợp | QT-10 · CI-12, CI-13, CI-15, CI-16 | 50–100 hủy/đổi \+ 430–480 hoàn thành \+ 170–240 đánh giá/ngày (GD-30) | \[V2\], \[V5\] |
| KB-08 | Điều chuyển nhân sự, xác định chi nhánh công tác tại ngày D | Hỗn hợp | QT-03 · CN-10, CN-12, CN-14a/b | ≈ 5 lần/tháng \+ ≈ 14.400 tra cứu/tháng theo đợt | \[V5\] |
| KB-09 | Tính và tra cứu hoa hồng PT theo kỳ, theo chi nhánh | Hỗn hợp | QT-04 · CN-16, CN-17, CN-20, CN-21 | 1 lần tính/tháng \+ ≈ 60 tra cứu/ngày | \[V5\] |
| KB-10 | Báo cáo doanh thu và tỷ lệ lấp đầy theo khung giờ/chi | Đọc | QT-12, QT-08 · CI-32, CI-07, CI-33 | Hàng ngày/tháng; hiện \> 1 phút/lần | \[V3\] |

**Cách từng kịch bản vận hành**

**KB-01. Đăng ký hồ sơ hội viên mới.** Khách mua gói lần đầu tại quầy. Lễ tân nhập họ tên, giới tính, ngày sinh, CCCD, SĐT, email.

1. Hệ thống tìm SĐT và CCCD trên toàn chuỗi xem đã có chưa.

2. Chưa có: tạo hồ sơ với điểm bằng 0 và ghi dòng hạng Silver đầu tiên.

3. Đã có đúng hồ sơ của chính khách: dùng lại. Trùng với người khác: từ chối.

4. Bước này luôn nằm trong cùng giao dịch với hóa đơn mua gói đầu tiên (KB-02), nên thanh toán lỗi thì không để lại hồ sơ treo.

**KB-02. Lập hóa đơn.** Thu ngân chọn sản phẩm hoặc gói khách mua tại chi nhánh.

1. Hệ thống kiểm tra nhân viên, chi nhánh đang mở, hàng còn đủ tồn, chi nhánh có tiện ích phù hợp với gói.

2. Lấy giá hiện hành làm đơn giá. Nếu khách là hội viên thì tính giảm giá theo hạng hiện tại.

3. Sau khi thanh toán thành công, trong một giao dịch duy nhất: ghi hóa đơn và các dòng, trừ tồn sản phẩm, tạo quyền sử dụng cho từng gói, rồi cộng điểm (KB-03).

4. Bước nào lỗi thì hủy toàn bộ, không ghi gì.

**KB-03. Ghi điểm thưởng và xét nâng hạng.** Chạy ngay sau khi hóa đơn của hội viên được ghi.

1. Điểm \= phần nguyên của (tổng tiền hàng chia 100.000). Không đủ 100.000 đồng thì không có điểm.

2. Có điểm: thêm một dòng vào sổ điểm và cộng vào điểm tích lũy của hội viên (không tính lại các hóa đơn cũ).

3. So điểm mới với ngưỡng hạng. Vượt ngưỡng thì ghi thêm dòng nâng hạng. Hạng mới chỉ giảm giá từ hóa đơn kế tiếp.

**KB-04. Kiểm tra quyền vào cổng.** Hội viên quét QR, cổng gửi mã hội viên và mã thiết bị.

1. Hệ thống kiểm tra thiết bị đang hoạt động và chi nhánh đang mở.

2. Kiểm tra hội viên có ít nhất một gói đang “Còn hiệu lực” và chưa quá ngày hết hạn.

3. Có thì mở cổng, không thì đóng. Phải xong dưới 50 ms vì giờ cao điểm có hơn 10.000 lượt.

**KB-05. Quét QR check-in/check-out.** Hệ thống đọc mã hội viên rồi tìm xem hội viên có lượt đang mở không.

1. Chưa có lượt mở: sau khi qua KB-04, ghi một lượt vào mới.

2. Đang có lượt mở ở chính chi nhánh này: đây là quét ra, ghi giờ ra cho lượt đó.

3. Đang có lượt mở ở chi nhánh khác: từ chối, chuyển lễ tân xử lý. Quét lặp trong vòng 1 phút thì bỏ qua.

4. Mỗi hội viên chỉ có tối đa một lượt mở tại một thời điểm.

**KB-06. Đặt lịch PT.** Hội viên (hoặc lễ tân đặt hộ) chọn gói PT còn hiệu lực, chi nhánh, HLV và giờ bắt đầu (buổi 60 phút, đúng mốc giờ).

1. Hệ thống kiểm tra số buổi còn lại của gói, giờ hẹn nằm trong thời hạn gói và giờ mở cửa, HLV đang làm và công tác tại chi nhánh vào ngày đó.

2. Ghi lịch với trạng thái “Đã đặt”.

3. Nếu hai người đặt cùng HLV, cùng giờ, cùng lúc thì chỉ một người thành công, người còn lại nhận thông báo trùng lịch.

**KB-07. Hủy/đổi, hoàn thành, đánh giá.** Lịch “Đã đặt” có thể chuyển sang một trong các hướng sau.

1. Hủy: giải phóng khung giờ. Đổi: hủy lịch cũ và tạo lịch mới cùng lúc.

2. Sau giờ hẹn, HLV hoặc lễ tân xác nhận “Đã hoàn thành”.

3. Hội viên chỉ đánh giá (1–5 điểm và nhận xét) lịch đã hoàn thành của mình, mỗi lịch một lần.

4. Quản lý xem số buổi dạy và điểm trung bình của từng HLV.

**KB-08. Điều chuyển nhân sự.** Nhân sự cấp công ty chọn nhân viên, chi nhánh đích và ngày hiệu lực D.

1. Hệ thống kiểm tra: nhân viên đang làm, chi nhánh đích đang hoạt động, D hợp lệ, kỳ hoa hồng chưa chốt, HLV không còn lịch PT từ ngày D tại chi nhánh cũ.

2. Đóng bản ghi công tác cũ ở ngày D − 1, mở bản ghi mới từ ngày D.

3. Tra cứu “nhân viên X thuộc chi nhánh nào vào ngày D” là tìm bản ghi công tác chứa ngày D.

**KB-09. Tính và tra cứu hoa hồng PT.** Cuối tháng hệ thống tính hoa hồng cho kỳ vừa kết thúc.

1. Lấy các buổi PT đã hoàn thành trong tháng. Với mỗi buổi, xác định chi nhánh mà HLV công tác đúng vào ngày dạy.

2. Gộp thành số buổi theo (HLV, chi nhánh); tiền hoa hồng \= số buổi nhân mức áp dụng cho kỳ.

3. Nhân sự chốt kỳ, kỳ đã chốt không đổi. HLV và quản lý tra cứu theo tháng.

**KB-10. Báo cáo doanh thu và tỷ lệ lấp đầy.** Quản lý chọn chi nhánh và khoảng thời gian.

1. Doanh thu \= tổng thành tiền các dòng hóa đơn trừ giảm giá (mỗi hóa đơn trừ một lần).

2. Tỷ lệ lấp đầy của một giờ \= số hội viên có mặt trong giờ đó chia sức chứa chi nhánh.

3. Hiện mất hơn 1 phút vì phải quét bảng log check-in rất lớn.

## 

## **1.2 Ma trận tham chiếu truy vấn \+ nhận xét tải trọng/index**

| Rel / Trans | KB\-01 | KB\-02 | KB\-03 | KB\-04 | KB\-05 | KB\-06 | KB\-07 | KB\-08 | KB\-09 | KB\-10 |
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- |
| ChiNhanh  |  | R |  | R | R | R |  | R | R | R |
| TienIch  |  | R |  |  |  |  |  |  |  |  |
| ChiNhanh\_TienIch  |  | R |  |  |  | R |  |  |  |  |
| NhanVien  |  | R |  |  |  | R | R | R | R |  |
| HLV  |  |  |  |  |  | R | R | R | R |  |
| LeTan  |  | R |  |  |  |  |  |  |  |  |
| QuanLyChiNhanh  |  |  |  |  |  |  |  | R, U |  |  |
| NhanVienBanHang  |  | R |  |  |  |  |  |  |  |  |
| LichSuCongTac  |  | R |  |  |  | R | R | R, C, U | R |  |
| MucHoaHongPT  |  |  |  |  |  |  |  |  | R |  |
| KyHoaHong  |  |  |  |  |  |  |  | R | R, C, U |  |
| HoaHongPT  |  |  |  |  |  |  |  |  | R, C, U, D |  |
| HoiVien  | R, C | R | R, U |  |  |  |  |  |  |  |
| HangThanhVien | R | R | R |  |  |  |  |  |  |  |
| LichSuHang | C | R | R, C |  |  |  |  |  |  |  |
| LichSuDiem  |  |  | R, C |  |  |  |  |  |  |  |
| GoiDichVu  |  | R |  |  |  |  |  |  |  |  |
| GoiDaMua  |  | C |  | R |  |  |  |  |  |  |
| ThietBi  |  |  |  | R |  |  |  |  |  |  |
| CheckIn  |  |  |  |  | R,C,U |  |  |  |  |  |
| LichHenPT  |  |  |  |  |  | R, C | R,U | R | R |  |
| DanhGiaHLV  |  |  |  |  |  |  | C |  |  |  |
| SanPham  |  | R |  |  |  |  |  |  |  |  |
| TonKho  |  | R, U |  |  |  |  |  |  |  |  |
| HoaDon  |  | C | R |  |  |  |  |  |  |  |
| ChiTietHoaDon  |  | C | R |  |  |  |  |  |  |  |
| ChiTietHoaDonSP  |  | C |  |  |  |  |  |  |  |  |
| ChiTietHoaDonGoi  |  | C |  |  |  |  |  |  |  |  |

C \= Insert, R \= Read, U \= Update, D \= Delete. Đọc để kiểm tra khóa ngọai/ ràng buộc cũng tính là R. 

Nhận xét / Đánh giá tải trọng trên các bảng: (nhận xét Nóng / Lạnh, bảng lớn / nhỏ, cân nhắc nên thêm NCI nữa hay k hay PK đã đủ rồi, tham khảo [Bonus 8 \- Ôn tập thi cuối kỳ \- Gợi ý đáp án](https://courses.ctda.hcmus.edu.vn/mod/resource/view.php?id=119373), Slide 12\)

| Bảng  | Truy vấn tham chiếu / tần suất  | Nhận xét sơ bộ về Index |
| ----- | ----- | ----- |
| ChiNhanh  | CN-06 ≈ 300 lần/ngày; KB-02, 04, 05, 06, 08, 09, 10 (đọc kiểm tra trạng thái/giờ/sức chứa) | Danh mục rất nhỏ (12 dòng), đọc theo MaCN \=\> Chỉ dùng PK (MaCN). |
| TienIch  | CN-04 1–2 lần/năm; KB-02 đọc danh mục | Rất nhỏ (\~10 dòng), gần như không ghi \=\> Chỉ dùng PK (MaTI). |
| ChiNhanh\_TienIch  | CN-03 ≈ 1 lần/tháng; KB-02 R, KB-06 R | Nhỏ (\~100 dòng), đọc theo MaCN \=\> Chỉ dùng PK (MaCN, MaTI). |
| NhanVien  | CN-11 ≈ 100 lần/ngày; CN-13 ≈ 1.000 lần/ngày; KB-02, 06, 07, 08, 09 | Bảng con nhỏ (120 dòng), tra cứu theo khóa \=\> Chỉ dùng PK (MaNV). |
| HLV  | KB-06, 07, 08, 09 (kiểm tra vai trò/tra cứu theo MaNV) | Bảng con nhỏ (120 dòng), tra cứu theo khóa \=\> Chỉ dùng PK (MaNV). |
| LeTan  | KB-02 (kiểm tra vai trò) | Bảng con nhỏ (\~60 dòng), ít truy vấn \=\> Chỉ dùng PK (MaNV). |
| QuanLyChiNhanh  | CN-10 ≈ 5 lần/tháng; KB-08 R,U; KB-09 R | Rất nhỏ (12 dòng), mỗi chi nhánh chỉ 1 quản lý \=\> Dùng PK (MaNV) \+ UNIQUE(MaCN). |
| NhanVienBanHang  | KB-02 (kiểm tra vai trò) | Bảng con nhỏ (\~100 dòng), ít truy vấn \=\> Chỉ dùng PK (MaNV) |
| LichSuCongTac  | CN-12 ≈ 20 lần/ngày; CN-14a ≈ 14.400 lần/tháng (đợt); CN-14b ≈ 20 lần/ngày; KB-02,06,07,08 R; KB-08 C,U; KB-09 R | Nhỏ (\~300 dòng, \+\~10/tháng) nhưng tra nhiều theo MaNV \+ ngày D và cần 1 bản công tác đang mở \=\> Dùng PK (MaNV, NgayBatDau) \+ UNIQUE filtered index (MaNV) WHERE NgayKetThuc IS NULL. |
| MucHoaHongPT  | CN-15 ≈ 1 lần/năm; CN-16 ≈ 1 lần/tháng | Rất nhỏ (\~3 dòng), chỉ thêm mới \=\> Chỉ dùng PK (NgayApDung). |
| KyHoaHong  | CN-16/17/18 ≈ 1 lần/tháng; KB-08 R; KB-09 R,C,U | Rất nhỏ (12 dòng đầu, \+1/tháng), tra theo kỳ \=\> Chỉ dùng PK (Thang, Nam). |
| HoaHongPT  | CN-17 ≈ 1 lần/tháng (đọc/ghi nặng); CN-20 ≈ 60 lần/ngày; CN-21 ≈ 10 lần/ngày; CN-22 ≈ 1 lần/tháng; KB-09 R,C,D,U | Nhỏ (\~120 dòng/tháng), PK lệch tiền tố trái với truy vấn theo Thang, Nam, MaCN/MaHLV \=\> Giữ PK (MaHLV, MaCN, Thang, Nam); chỉ thêm covering NCI (Thang, Nam, MaCN) INCLUDE (MaHLV, SoBuoiHoanThanh, MucHoaHongApDung) khi dữ liệu/benchmark cho thấy cần. |
| HoiVien  | KB-01 (40/ngày), KB-02, 05, 06 (mỗi giao dịch), KB-03 (≈ 250/ngày), tra cứu HV-02 ≈ 1.000/ngày | Nóng (đọc), vừa (40.000–54.000 dòng); ghi chỉ 40 dòng/ngày \=\> Hai UNIQUE index UQ\_HoiVien\_SDTHV và UQ\_HoiVien\_CCCD đã tạo là đủ. |
| HangThanhVien  | KB-01, 02, 03 | Nhỏ (3 dòng) \=\> PK là đủ |
| LichSuHang  | KB-01, KB-02 (đọc hạng, ≈ 350/ngày), KB-03 | Không quá Nóng, vừa (52.000–70.000), append-only. PK (MaHV, ThoiDiemHieuLuc) đủ để lấy dòng mới nhất bằng seek đọc ngược \=\> Không thêm NCI |
| LichSuDiem  | KB-03 (≈ 250/ngày); ngoài KB: job hết hạn điểm 1 lần/ngày, tra cứu LY-03 ≈ 50/ngày | Không quá Nóng, vừa-lớn (135.000–225.000), chỉ thêm dòng, có PK (MaHD) cho tra theo hóa đơn \=\> Không thêm NCI |
| GoiDichVu  | KB-02, 06, 07 (tra giá, loại, số buổi) | Lạnh/ấm, nhỏ (20 dòng) \=\> PK là đủ |
| GoiDaMua  | KB-04 (\> 10.000/3h), KB-05 (khi vào), KB-06 (khóa dòng để đếm buổi), KB-02 ( ≈ 150/ngày) | **Nóng nhất về đọc**, vừa (81.000–135.000); ghi thấp nên chi phí chấp nhận được; PK không đủ vì cổng lọc theo MaHV \=\> Đã cài filtered NCI IX\_GoiDaMua\_Cong (MaHV, NgayHetHan) WHERE TrangThai \= N'Còn hiệu lực'. |
| ThietBi  | KB-05 (CI-04: tra cứu thiết bị khi Check-in)  | Danh mục nhỏ, chủ yếu đọc theo MaThietBi, ít ghi \=\> Chỉ dùng PK **(**MaThietBi**)**.  |
| CheckIn  | KB-05 (CI-01, CI-02, CI-04); trên 10.000 lượt/3 giờ cao điểm; tăng hơn 300.000 dòng/tháng.  | Bảng rất nóng, lớn, đọc/ghi liên tục; PK (MaCheckIn, ThoiGianVao) không hỗ trợ truy vấn theo MaHV và lượt chưa Check-out \=\> Đã cài filtered NCI non-unique IX\_Filtered\_CheckIn\_MaHV\_DangMo (MaHV) INCLUDE (MaCN, ThoiGianVao) WHERE ThoiGianRa IS NULL, IX\_CheckIn\_MaHV và trigger trg\_CheckIn\_MotLuotMo bảo đảm tối đa 1 lượt mở/hội viên. |
| LichHenPT  | KB-06 (CI-11: kiểm tra trùng lịch); khoảng 480 lịch/ngày; KB-07 (CI-13: cập nhật lịch).  | Bảng nóng, quy mô vừa/lớn, thường xuyên thêm và cập nhật lịch; truy vấn theo MaHLV, thời gian \=\> Đã cài IX\_LichHenPT\_MaHLV\_ThoiGian (MaHLV, ThoiGianBatDau), IX\_LichHenPT\_HV\_Gio (MaHV, ThoiGianBatDau), IX\_LichHenPT\_GoiDM (MaGoiDM, TrangThai) và filtered IX\_LichHenPT\_ThoiGianBatDau\_MaHLV (ThoiGianBatDau, MaHLV) WHERE TrangThai \= N'Đã hoàn thành'; bảng không partition. |
| DanhGiaHLV  | KB-07 (nghiệp vụ đánh giá HLV); khoảng 170–240 đánh giá/ngày.  | Bảng ấm, tăng trưởng tương đối nhanh, chủ yếu thêm mới; mỗi lịch hẹn tối đa một đánh giá và bảng không có cột MaHLV \=\> PK (MaDG) \+ UNIQUE NCI (MaLichHen) là đủ; thống kê theo HLV JOIN qua LichHenPT.  |
| SanPham  | KB-02 (R: tra cứu sản phẩm, giá bán, loại sản phẩm) | Bảng danh mục nhỏ, lạnh, ít ghi \=\> Chỉ dùng PK (MaSP). |
| TonKho  | KB-02 (R, U: kiểm tra và cập nhật tồn kho theo chi nhánh, sản phẩm) | Bảng nhỏ-vừa, ấm, đọc/ghi thường xuyên \=\> Chỉ dùng PK (MaSP, MaCN). |
| HoaDon  | KB-02 (C, R); KB-10 (R: thống kê doanh thu theo chi nhánh, thời gian) | Bảng giao dịch nóng, lớn và tăng trưởng liên tục; PK (MaHD) không hỗ trợ tốt truy vấn theo MaCN, NgayLap \=\> Đã cài NCI IX\_HoaDon\_MaCN\_NgayLap (MaCN, NgayLap). |
| ChiTietHoaDon  | KB-02 (C, R); KB-10 (R: tổng hợp doanh thu từ chi tiết hóa đơn) | Bảng giao dịch nóng, lớn, ghi thường xuyên; PK (MaHD, STT) hỗ trợ tốt truy vấn chi tiết theo hóa đơn \=\> Chỉ dùng PK. |
| ChiTietHoaDonSP  | KB-02 (C, R); KB-10 (R: thống kê doanh thu sản phẩm) | Bảng giao dịch ấm, quy mô vừa-lớn; PK (MaHD, STT) không hỗ trợ truy vấn theo MaSP \=\> Đã cài NCI IX\_ChiTietHoaDonSP\_MaSP (MaSP). |
| ChiTietHoaDonGoi | KB-02 (C, R: ghi nhận và tra cứu gói dịch vụ bán ra) | Bảng giao dịch ấm, quy mô nhỏ-vừa; PK (MaHD, STT) đủ cho truy vấn theo hóa đơn \=\> Chỉ dùng PK. |
| SanPham  | KB-02 (R: tra cứu sản phẩm, giá bán, loại sản phẩm) | Bảng danh mục nhỏ, lạnh, ít ghi \=\> Chỉ dùng PK (MaSP). |

## **1.3 Phân tích truy vấn mẫu** 

10 Kịch bảng tương ứng với 10 bảng phân tích 

**KB-01 Đăng ký hồ sơ hội viên mới**

| Tiêu chí | Phân tích |
| ----- | ----- |
| Bảng liên quan | HoiVien, HangThanhVien, LichSuHang |
| Khóa chính | HoiVien.MaHV, HangThanhVien.MaHang, LichSuHang.(MaHV, ThoiDiemHieuLuc) \=\> Clustered Index trên  |
| Khóa ngoại | LichSuHang.MaHV và LichSuHang.MaHang \=\> Không cần thêm NCI vì tần suất ghi thấp (\~40 dòng/ngày) và MaHV đã đứng đầu PK của LichSuHang.  |
| Tìm kiếm (WHERE) | Kiểm tra trùng khi đăng ký mới trên HoiVien: WHERE SDTHV \= @SDT và WHERE CCCD \= @CCCD (và đối chiếu hạng khởi tạo `TenHang = N'Silver'` trên HangThanhVien).  |
| Sắp xếp (ORDER BY) | Không có.  |
| Gom nhóm, hàm kết hợp | Không có.  |
| Kết luận | \- Đã tạo UNIQUE Non-Clustered Index `UQ_HoiVien_SDTHV` trên HoiVien(SDTHV) và `UQ_HoiVien_CCCD` trên HoiVien(CCCD) (vừa đảm bảo RB duy nhất ở tầng CSDL, vừa tăng tốc bước kiểm tra trùng khi đăng ký và tra cứu HV-02). \- Không tạo thêm index trên HangThanhVien (bảng danh mục tĩnh chỉ 3 dòng) và LichSuHang (đã có PK (MaHV, ThoiDiemHieuLuc)). |

**KB-02 Lập hóa đơn (bán lẻ, mua gói, hoặc hỗn hợp)**

| Tiêu chí | Phân tích |
| ----- | ----- |
| Bảng liên quan | SanPham, TonKho, HoaDon, ChiTietHoaDon, ChiTietHoaDonSP,  ChiTietHoaDonGoi, GoiDichVu, GoiDaMua, HoiVien, HangThanhVien, LichSuHang, ChiNhanh, ChiNhanh\_TienIch,  TienIch, NhanVien, NhanVienBanHang, LichSuCongTac |
| Khóa chính | SanPham.MaSP; T-onKho.(MaSP, MaCN); HoaDon.MaHD; ChiTietHoaDon.(MaHD, STT); ChiTietHoaDonSP và ChiTietHoaDonGoi.(MaHD, STT); GoiDichVu.MaGoi; GoiDaMua.MaGoiDM; ChiNhanh\_TienIch.(MaCN, MaTI); NhanVien.MaNV; LichSuCongTac.(MaNV, NgayBatDau) \=\> Clustered Index trên các PK. MaHD tăng dần nên INSERT nối vào cuối bảng, ít tách trang. |
| Khóa ngoại | HoaDon.(MaNVLap, MaHV, MaCN), ChiTietHoaDon.(MaHD), ChiTietHoaDonSP.(MaHD, STT, MaSP), ChiTietHoaDonGoi.(MaHD, STT, MaGoi), GoiDaMua.(MaHV, MaGoi, MaHD, STT), LichSuCongTac.(MaNV, MaCN) — kiểm tra chủ yếu bằng PK/seek, không cần NCI phụ cho riêng KB-02  |
| Tìm kiếm (WHERE) | Seek theo PK/khóa: SanPham.MaSP, TonKho.(MaSP, MaCN) (kèm SoLuongTon \>= @SoLuong khi trừ), GoiDichVu.MaGoi, ChiNhanh\_TienIch.(MaCN, MaTI), TienIch theo LoaiGoi, NhanVien.MaNV, LichSuCongTac theo MaNV và khoảng hiệu lực ngày, LichSuHang.MaHV, HangThanhVien theo hạng hiện tại  |
| Sắp xếp (ORDER BY) | LichSuHang đọc ngược theo PK (ThoiDiemHieuLuc DESC, lấy 1 dòng)  |
| Gom nhóm, hàm kết hợp | SUM(SoLuong × DonGia) cho tổng tiền hàng trên các dòng của một hóa đơn; SUM(SoLuong) GROUP BY MaSP khi trừ tồn. Chỉ vài dòng mỗi hóa đơn, không đáng kể. |
| Kết luận | Giữ Clustered Index theo PK (MaHD tăng dần giảm phân mảnh); không thêm NCI riêng cho KB-02 để tránh chậm \~500 HĐ/ngày; khóa TonKho (UPDLOCK) theo MaSP tăng dần để tránh deadlock  |

**KB-03 Ghi điểm thưởng và xét nâng hạng khi thanh toán**

| Tiêu chí | Phân tích |
| ----- | ----- |
| Bảng liên quan | HoiVien, HangThanhVien, LichSuHang, LichSuDiem, HoaDon  |
| Khóa chính | HoiVien.MaHV; HangThanhVien.MaHang; LichSuHang.(MaHV, ThoiDiemHieuLuc); LichSuDiem.MaHD; HoaDon.MaHD \=\> Clustered Index trên các PK. |
| Khóa ngoại | LichSuDiem.MaHD (PK), LichSuDiem.MaHV; LichSuHang.MaHV (đầu PK), LichSuHang.MaHang. |
| Tìm kiếm (WHERE) | Đọc HoaDon theo MaHD; khóa HoiVien (UPDLOCK) theo MaHV; lọc HangThanhVien theo DiemToiThieu; kiểm tra LichSuDiem theo MaHD và LichSuHang theo MaHV  |
| Sắp xếp (ORDER BY) | HangThanhVien lấy hạng cao nhất theo DiemToiThieu DESC; LichSuHang lấy dòng mới nhất theo ThoiDiemHieuLuc DESC  |
| Gom nhóm, hàm kết hợp | Không có  |
| Kết luận | Giữ PK làm Clustered Index; không thêm NCI riêng cho KB-03 |

**KB-04 Kiểm tra quyền vào cổng** 

| Tiêu chí | Phân tích |
| ----- | ----- |
| Bảng liên quan | GoiDaMua, ChiNhanh, ThietBi  |
| Khóa chính | GoiDaMua.MaGoiDM; ThietBi.MaThietBi; ChiNhanh.MaCN \=\> Clustered Index trên các PK. ThietBi và ChiNhanh tra bằng PK. |
| Khóa ngoại | GoiDaMua.MaHV \=\> chính là cột lọc của cổng, nên cột khóa ngoại này BẮT BUỘC có NCI ThietBi.MaCN \=\> Không cần vì bảng nhỏ |
| Tìm kiếm (WHERE) | (1) ThietBi theo MaThietBi, TrangThai; (2) ChiNhanh theo MaCN, TrangThai; (3) GoiDaMua theo MaHV, TrangThai \= N'Còn hiệu lực', NgayHetHan \>= @HomNay |
| Sắp xếp (ORDER BY) | Không có. |
| Gom nhóm, hàm kết hợp | Không có. |
| Kết luận | Đã cài NCI filtered IX\_GoiDaMua\_Cong trên GoiDaMua(MaHV, NgayHetHan) WHERE TrangThai \= N'Còn hiệu lực'; không thêm NCI cho ThietBi, ChiNhanh vì bảng nhỏ. |

**KB-05 Quét QR Check-in/Check-out và ghi log lượt tập** 

| Tiêu chí | Phân tích |
| ----- | ----- |
| Bảng liên quan | HoiVien, ChiNhanh, ThietBi, CheckIn.  |
| Khóa chính | HoiVien.MaHV; ChiNhanh.MaCN; ThietBi.MaThietBi; CheckIn.(MaCheckIn, ThoiGianVao) \=\> Clustered Index trên các PK.   |
| Khóa ngoại | CheckIn tham chiếu HoiVien qua FK\_CheckIn\_HoiVien và ThietBi(MaThietBi, MaCN) qua FK\_CheckIn\_ThietBi; đã cài filtered NCI non-unique IX\_Filtered\_CheckIn\_MaHV\_DangMo trên CheckIn(MaHV) INCLUDE (MaCN, ThoiGianVao) WHERE ThoiGianRa IS NULL để tìm lượt đang mở (trigger trg\_CheckIn\_MotLuotMo bảo đảm tối đa 1 lượt mở/hội viên).   |
| Tìm kiếm (WHERE) | Tìm hội viên theo MaHV; kiểm tra lượt đang mở: MaHV \= @MaHV AND ThoiGianRa IS NULL; kiểm tra MaCN của lượt đang mở; tra cứu thiết bị theo MaThietBi và trạng thái hoạt động.   |
| Sắp xếp (ORDER BY) | Không có.  |
| Gom nhóm, hàm kết hợp | Không có.  |
| Kết luận | \- Giữ Clustered Index theo PK hiện có. \- Đã tạo filtered NCI non-unique IX\_Filtered\_CheckIn\_MaHV\_DangMo trên CheckIn(MaHV) INCLUDE (MaCN, ThoiGianVao) WHERE ThoiGianRa IS NULL để tìm nhanh lượt đang mở. Do CheckIn partition theo ThoiGianVao nên không dùng unique filtered index chỉ trên MaHV; trigger trg\_CheckIn\_MotLuotMo bảo đảm mỗi hội viên tối đa một lượt mở. \- Không thêm NCI cho ThietBi, ChiNhanh vì bảng danh mục nhỏ. |

**KB-06 Đặt lịch PT và kiểm tra trùng lịch HLV** 

| Tiêu chí | Phân tích |
| ----- | ----- |
| Bảng liên quan | HoiVien, GoiDaMua, GoiDichVu, LichHenPT, HLV, NhanVien, LichSuCongTac, ChiNhanh.   |
| Khóa chính | HoiVien.MaHV; GoiDaMua.MaGoiDM; GoiDichVu.MaGoi; LichHenPT.MaLichHen; HLV.MaNV; NhanVien.MaNV; LichSuCongTac.(MaNV, NgayBatDau); ChiNhanh.MaCN \=\> Clustered Index trên các PK.  |
| Khóa ngoại | LichHenPT tham chiếu hội viên, gói đã mua (MaGoiDM, MaHV), HLV và chi nhánh; GoiDaMua tham chiếu hội viên và gói dịch vụ. Đã cài NCI trên LichHenPT(MaHLV, ThoiGianBatDau) để hỗ trợ kiểm tra lịch trùng.   |
| Tìm kiếm (WHERE) | Kiểm tra đăng ký gói còn hiệu lực, số buổi còn lại và thời hạn gói; kiểm tra HLV đang làm và công tác tại chi nhánh vào ngày đặt; kiểm tra lịch trùng theo MaHLV, khoảng thời gian và TrangThai \= N'Đã đặt'; kiểm tra giờ mở cửa chi nhánh.  |
| Sắp xếp (ORDER BY) | Không có.  |
| Gom nhóm, hàm kết hợp | Không có.  |
| Kết luận | \- Giữ Clustered Index theo PK hiện có. \- Đã tạo NCI IX\_LichHenPT\_MaHLV\_ThoiGian trên LichHenPT(MaHLV, ThoiGianBatDau) để tăng tốc kiểm tra lịch trùng. \- Kết hợp Transaction và cơ chế kiểm soát đồng thời để ngăn Overbooking khi hai hội viên đặt cùng HLV, cùng giờ \[V2\] (lưu ý `sp_DatLichPT` đề xuất chưa cài đặt). |

**KB-07 Hủy/đổi lịch, hoàn thành buổi PT và đánh giá HLV** 

| Tiêu chí | Phân tích |
| ----- | ----- |
| Bảng liên quan | LichHenPT, DanhGiaHLV, HoiVien, HLV, NhanVien.  |
| Khóa chính | LichHenPT.MaLichHen; DanhGiaHLV.MaDG; HoiVien.MaHV; HLV.MaNV; NhanVien.MaNV \=\> Clustered Index trên các PK.  |
| Khóa ngoại | LichHenPT tham chiếu hội viên, gói đã mua, HLV và chi nhánh; DanhGiaHLV chỉ tham chiếu lịch hẹn qua FK\_DanhGiaHLV\_LichHenPT(MaLichHen) (không có cột MaHLV/MaHV riêng).  |
| Tìm kiếm (WHERE) | Tìm lịch theo MaLichHen và TrangThai \= N'Đã đặt' để hủy/đổi; cập nhật trạng thái N'Đã hoàn thành'; kiểm tra lịch đã hoàn thành và thuộc hội viên trước khi ghi đánh giá.  |
| Sắp xếp (ORDER BY) | Không có.  |
| Gom nhóm, hàm kết hợp | COUNT(\*) số buổi hoàn thành và AVG(DiemDanhGia) điểm đánh giá theo MaHLV để thống kê hiệu suất HLV.  |
| Kết luận | \- Giữ Clustered Index theo PK hiện có. \- Đã tạo UNIQUE NCI IX\_DanhGiaHLV\_MaLichHen trên DanhGiaHLV(MaLichHen) để bảo đảm mỗi lịch chỉ được đánh giá một lần. \- DanhGiaHLV không có cột MaHLV; thống kê đánh giá theo HLV cần JOIN qua LichHenPT(MaHLV), không thêm NCI MaHLV. \- Thực hiện hủy/đổi lịch và hoàn thành buổi PT trong Transaction để bảo đảm nhất quán dữ liệu \[V2\], \[V5\].  |

**KB-08 Điều chuyển nhân sự, xác định chi nhánh công tác tại ngày** 

| Tiêu chí | Phân tích |
| ----- | ----- |
| Bảng liên quan | NhanVien, ChiNhanh, LichSuCongTac, QuanLyChiNhanh, KyHoaHong; đọc thêm LichHenPT để kiểm tra lịch PT còn hiệu lực. |
| Khóa chính | LichSuCongTac(MaNV, NgayBatDau)  \=\> Clustered Index. Các bảng còn lại dùng khóa chính hiện có (MaNV, MaCN, Thang, Nam, MaLichHen). |
| Khóa ngoại | LichSuCongTac.MaNV \-\> NhanVien(MaNV), LichSuCongTac.MaCN \-\> ChiNhanh(MaCN). QuanLyChiNhanh.MaNV \-\> NhanVien(MaNV), QuanLyChiNhanh.MaCN \-\> ChiNhanh(MaCN), có UNIQUE(MaCN). Không cần NCI thêm cho FK vì truy vấn chính tìm theo MaNV. |
| Tìm kiếm (WHERE) | Nhân viên: MaNV \= @MaNV và TrangThai \= N'Đang làm'. Chi nhánh đích: MaCN \= @MaCNMoi và TrangThai \= N'Đang hoạt động'. Bản công tác đang mở: MaNV \= @MaNV và NgayKetThuc IS NULL. Ngày hiệu lực: @NgayHieuLuc \> NgayBatDau (bản hiện tại) và @NgayHieuLuc \<= ngày hiện tại. Kỳ hoa hồng chứa ngày hiệu lực: Thang, Nam tương ứng và TrangThai \<\> N'Đã chốt'. Lịch PT tương lai: MaHLV \= @MaNV, MaCN \= @MaCNCu, TrangThai \= N'Đã đặt', ThoiGianBatDau \>= @NgayHieuLuc. Tra cứu tại ngày D: MaNV \= @MaNV, NgayBatDau \<= @NgayD, và (NgayKetThuc IS NULL hoặc NgayKetThuc \>= @NgayD). |
| Sắp xếp (ORDER BY) | Tra cứu tại ngày D: ORDER BY NgayBatDau DESC \+ TOP (1). Xem lịch sử công tác: ORDER BY NgayBatDau ASC. |
| Gom nhóm, hàm kết hợp | Không có GROUP BY/hàm kết hợp; chỉ kiểm tra tồn tại bản công tác đang mở và lịch PT tương lai. |
| Kết luận | Điều kiện chính của LichSuCongTac là MaNV \= @MaNV (khớp tiền tố trái PK) cộng khoảng ngày \=\> giữ PK clustered (MaNV, NgayBatDau), không cần NCI thêm cho truy vấn tra ngày D. Đã cài UNIQUE filtered index IX\_LichSuCongTac\_MaNV\_DangMo (MaNV) WHERE NgayKetThuc IS NULL để tìm nhanh bản đang mở và đảm bảo mỗi nhân viên chỉ có 1 bản mở. Các bảng còn lại nhỏ, lọc theo PK nên không cần NCI. Kiểm tra chồng lấp khoảng công tác và cập nhật đóng/mở bản ghi xử lý bằng trigger/stored procedure. |

**KB-09 Tính và tra cứu hoa hồng PT theo kỳ, theo chi nhánh**

| Tiêu chí | Phân tích |
| ----- | ----- |
| Bảng liên quan | LichHenPT, LichSuCongTac, HLV, NhanVien, ChiNhanh, MucHoaHongPT, KyHoaHong, HoaHongPT. |
| Khóa chính | HoaHongPT(MaHLV, MaCN, Thang, Nam) \=\> Clustered Index. Các bảng còn lại dùng PK hiện có (Thang, Nam, NgayApDung, MaNV, NgayBatDau, MaLichHen, MaCN). |
| Khóa ngoại | HoaHongPT tham chiếu HLV, ChiNhanh, KyHoaHong; KyHoaHong không còn FK tới MucHoaHongPT; LichSuCongTac tham chiếu NhanVien, ChiNhanh. PK của HoaHongPT đứng đầu bằng MaHLV, chưa thuận với truy vấn lọc theo Thang, Nam, MaCN. |
| Tìm kiếm (WHERE) | Buổi PT hoàn thành: LichHenPT.TrangThai \= N'Đã hoàn thành', ThoiGianBatDau \>= @Tu và ThoiGianBatDau \< @Den. Chi nhánh tại ngày dạy: LichSuCongTac.MaNV \= @MaHLV, NgayBatDau \<= @NgayD, và (NgayKetThuc IS NULL hoặc NgayKetThuc \>= @NgayD). Mức hoa hồng áp dụng: MucHoaHongPT.NgayApDung \<= @DauKy. Kỳ tính: KyHoaHong.Thang \= @Thang, Nam \= @Nam, TrangThai \= N'Chưa chốt'. Tra cứu kết quả: HoaHongPT.Thang \= @Thang, Nam \= @Nam, có thể thêm MaCN \= @MaCN hoặc MaHLV \= @MaHLV. |
| Sắp xếp (ORDER BY) | Chọn mức hoa hồng: ORDER BY NgayApDung DESC \+ TOP (1). Tìm khoảng công tác tại ngày dạy: ORDER BY NgayBatDau DESC \+ TOP (1). |
| Gom nhóm, hàm kết hợp | COUNT(\*) gom buổi hoàn thành theo (MaHLV, NgayD); SUM(SoBuoiHoanThanh) gom theo (MaHLV, MaCN) để ghi HoaHongPT. TongHoaHong \= SoBuoiHoanThanh \* MucHoaHongApDung (tính khi truy vấn, không lưu). |
| Kết luận | LichHenPT (bảng lớn) lọc chính theo khoảng ThoiGianBatDau; TrangThai ít giá trị nên không dùng làm key riêng \=\> đã cài filtered index IX\_LichHenPT\_ThoiGianBatDau\_MaHLV trên (ThoiGianBatDau, MaHLV) WHERE TrangThai \= N'Đã hoàn thành'. LichSuCongTac tìm theo MaNV (tiền tố trái PK) và khoảng ngày \=\> giữ PK clustered (MaNV, NgayBatDau), không cần NCI. HoaHongPT lệch tiền tố trái với truy vấn theo kỳ/chi nhánh nhưng bảng nhỏ \=\> giữ PK (MaHLV, MaCN, Thang, Nam); chỉ cân nhắc thêm covering NCI (Thang, Nam, MaCN) INCLUDE (MaHLV, SoBuoiHoanThanh, MucHoaHongApDung) khi dữ liệu/benchmark cho thấy cần. MucHoaHongPT, KyHoaHong và các bảng danh mục nhỏ lọc theo PK \=\> không cần NCI. Tính lại kỳ chưa chốt, khóa kỳ đã chốt và thêm mới mức hoa hồng xử lý bằng stored procedure/trigger. |

**KB-10 Báo cáo doanh thu và tỷ lệ lấp đầy theo khung giờ/chi**

| Tiêu chí | Phân tích |
| ----- | ----- |
| Bảng liên quan | SanPham, TonKho, HoaDon, ChiTietHoaDon, ChiTietHoaDonSP, ChiTietHoaDonGoi. |
| Khóa chính | SanPham(MaSP), TonKho(MaSP, MaCN), HoaDon(MaHD), ChiTietHoaDon(MaHD, STT), ChiTietHoaDonSP(MaHD, STT), ChiTietHoaDonGoi(MaHD, STT). Sử dụng Clustered Index trên các PK. |
| Khóa ngoại | TonKho tham chiếu SanPham, ChiNhanh; HoaDon tham chiếu NhanVien, HoiVien, ChiNhanh; ChiTietHoaDon tham chiếu HoaDon; ChiTietHoaDonSP tham chiếu ChiTietHoaDon, SanPham; ChiTietHoaDonGoi tham chiếu ChiTietHoaDon, GoiDichVu. Các FK đảm bảo liên kết giữa hóa đơn, chi tiết và dữ liệu liên quan. |
| Tìm kiếm (WHERE) | Kiểm tra tồn kho: TonKho.MaSP \= @MaSP và MaCN \= @MaCN. Tra cứu hóa đơn: HoaDon.MaHD \= @MaHD. Thống kê doanh thu: HoaDon.MaCN \= @MaCN, NgayLap \>= @TuNgay và NgayLap \< @DenNgay. Tra cứu sản phẩm bán: ChiTietHoaDonSP.MaSP \= @MaSP. |
| Sắp xếp (ORDER BY) | KB-10: ORDER BY doanh thu tổng DESC. Việc sắp xếp thực hiện sau khi tổng hợp doanh thu; không cần tạo NCI riêng chỉ để hỗ trợ sắp xếp này. |
| Gom nhóm, hàm kết hợp | SUM(SoLuong \* DonGia) tính doanh thu; gom nhóm theo MaCN và thời gian trên HoaDon. Thống kê sản phẩm gom theo MaSP trên ChiTietHoaDonSP. TongTienHang và SoTienThanhToan được tính khi truy vấn, không lưu. |
| Kết luận | HoaDon (bảng nóng) truy vấn theo MaCN và NgayLap, không thuận với PK MaHD \=\> đã cài NCI IX\_HoaDon\_MaCN\_NgayLap (MaCN, NgayLap). ChiTietHoaDonSP tra cứu và thống kê theo MaSP, không thuận với PK (MaHD, STT) \=\> đã cài NCI IX\_ChiTietHoaDonSP\_MaSP (MaSP). TonKho tra cứu theo cặp MaSP, MaCN \=\> giữ PK. ChiTietHoaDon và ChiTietHoaDonGoi chủ yếu truy vấn theo MaHD \=\> PK hiện có đủ, không cần NCI. SanPham là bảng danh mục lạnh, quy mô nhỏ \=\> chỉ dùng PK. Kiểm tra tồn kho, tạo hóa đơn và cập nhật tồn kho thực hiện trong cùng Transaction bằng Stored Procedure; `usp_ThanhToan_HoaDon` đã cài, còn `sp_BaoCaoDoanhThu`/`sp_BaoCaoTyLeLapDay` là đề xuất chưa cài. |

# **CHƯƠNG 2\. THIẾT KẾ CƠ SỞ DỮ LIỆU MỨC VẬT LÝ**

DBMS đích: Microsoft SQL Server 2022\. Chương này đặc tả cách nhóm triển khai các bảng ở mức vật lý (cột, kiểu dữ liệu, NULL/DEFAULT, ràng buộc, index).

Quy ước tối thiểu: mã nghiệp vụ varchar(10); tên/địa chỉ nvarchar(...); SĐT varchar(15); ngày date, giờ time(0), mốc thời gian datetime2(3); tiền decimal(18,0); số lượng int/smallint/tinyint. Khóa/ràng buộc đặt tên theo chuẩn PK\_/FK\_/UQ\_/CK\_/DF\_/IX\_; FK cùng kiểu với khóa cha, mặc định ON DELETE/UPDATE NO ACTION (trừ khi ghi chú khác). Index chỉ ghi khi là có sẵn do PK/UQ hoặc đề xuất có căn cứ từ Chương 1\.

## **2.1 Cụm Chi nhánh & Nhân sự**

#### ***Bảng: ChiNhanh***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaCN | INT | NOT NULL | — | PK\_ChiNhanh | Mã chi nhánh. |
| TenCN | nvarchar(100) | NOT NULL | — | — | Tên chi nhánh. |
| DiaChi | nvarchar(200) | NOT NULL | — | — | Địa chỉ. |
| SDT | varchar(15) | NOT NULL | — | — | Số điện thoại liên hệ. |
| GioMo | time(0) | NOT NULL | — | CK\_ChiNhanh\_GioMoDong (GioMo \< GioDong) | RB-01. |
| GioDong | time(0) | NOT NULL | — | CK\_ChiNhanh\_GioMoDong | RB-01. |
| SucChua | int | NOT NULL | — | CK\_ChiNhanh\_SucChua (SucChua \> 0\) | RB-02; dùng cho KB-10. |
| TrangThai | nvarchar(30) | NOT NULL | N'Đang hoạt động' | CK\_ChiNhanh\_TrangThai (N'Đang hoạt động', N'Tạm đóng') | RB-03, RB-14; không xóa CN có lịch sử (FK NO ACTION). |

#### ***Bảng: TienIch***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaTI | INT | NOT NULL | — | PK\_TienIch | Mã tiện ích. |
| TenTI | nvarchar(100) | NOT NULL | — | — | Tên tiện ích; không xóa khi đã có tham chiếu (RB-07). |

#### ***Bảng: ChiNhanh\_TienIch***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaCN | INT | NOT NULL | — | PK\_ChiNhanh\_TienIch (MaCN, MaTI); FK\_ChiNhanh\_TienIch\_ChiNhanh \-\> ChiNhanh(MaCN) NO ACTION | Gán tiện ích cho chi nhánh; CN-03, RB-03. |
| MaTI | INT | NOT NULL | — | FK\_ChiNhanh\_TienIch\_TienIch \-\> TienIch(MaTI) NO ACTION | RB-07. |

#### ***Bảng: NhanVien***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaNV | INT | NOT NULL | — | PK\_NhanVien | Mã nhân viên; không lưu chi nhánh hiện tại trên bảng này (RB-08/09). |
| HoTen | nvarchar(100) | NOT NULL | — | — | Họ tên. |
| SDT | varchar(15) | NOT NULL | — | — | Số điện thoại. |
| LuongCoBan | decimal(18,0) | NOT NULL | — | CK\_NhanVien\_LuongCoBan (LuongCoBan \> 0\) | RB-05. |
| TrangThai | nvarchar(20) | NOT NULL | N'Đang làm' | CK\_NhanVien\_TrangThai (N'Đang làm', N'Đã nghỉ') | RB-06, RB-07, RB-08, RB-10. |
| ChucVu | nvarchar(30) | NOT NULL | — | CK\_NhanVien\_ChucVu (N'HLV', N'Lễ tân', N'Quản lý chi nhánh', N'Nhân viên bán hàng') | RB-04: đúng 1 bảng con theo chức vụ; đổi chức vụ trong 1 giao dịch. |

#### ***Bảng: HLV***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaNV | INT | NOT NULL | — | PK\_HLV; FK\_HLV\_NhanVien \-\> NhanVien(MaNV) NO ACTION | Bảng con HLV (RB-04); HoaHongPT tham chiếu HLV. |

#### ***Bảng: LeTan***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaNV | INT | NOT NULL | — | PK\_LeTan; FK\_LeTan\_NhanVien \-\> NhanVien(MaNV) NO ACTION | Bảng con lễ tân (RB-04). |

#### ***Bảng: QuanLyChiNhanh***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaNV | INT | NOT NULL | — | PK\_QuanLyChiNhanh; FK\_QuanLyChiNhanh\_NhanVien \-\> NhanVien(MaNV) NO ACTION | Bảng con quản lý chi nhánh (RB-04, RB-10). |
| MaCN | INT | NOT NULL | — | FK\_QuanLyChiNhanh\_ChiNhanh \-\> ChiNhanh(MaCN) NO ACTION; UQ\_QuanLyChiNhanh\_MaCN (MaCN) | Mỗi chi nhánh tối đa 1 quản lý (RB-11). |

#### ***Bảng: NhanVienBanHang***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaNV | INT | NOT NULL | — | PK\_NhanVienBanHang; FK\_NhanVienBanHang\_NhanVien \-\> NhanVien(MaNV) NO ACTION | Bảng con nhân viên bán hàng (RB-04). |

#### ***Bảng: LichSuCongTac***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaNV | INT | NOT NULL | — | PK\_LichSuCongTac (MaNV, NgayBatDau); FK\_LichSuCongTac\_NhanVien \-\> NhanVien(MaNV) NO ACTION | Tra cứu theo MaNV \+ ngày D (KB-08/KB-09); giữ lịch sử (RB-07). |
| NgayBatDau | date | NOT NULL | — | Thuộc PK; CK\_LichSuCongTac\_Ngay (NgayKetThuc IS NULL OR NgayKetThuc \>= NgayBatDau) | Biên khoảng công tác \[NgayBatDau, NgayKetThuc\] (RB-12, GD-16). |
| MaCN | INT | NOT NULL | — | FK\_LichSuCongTac\_ChiNhanh \-\> ChiNhanh(MaCN) NO ACTION | Chi nhánh công tác (RB-09, RB-14, RB-21). |
| NgayKetThuc | date | NULL | NULL | CK\_LichSuCongTac\_Ngay | NULL \= bản đang mở (RB-08). Index đảm bảo mỗi nhân viên chỉ có 1 bản mở; chồng lấp/liền mạch xử lý bằng trigger/SP. |

#### ***Bảng: MucHoaHongPT***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| NgayApDung | date | NOT NULL | — | PK\_MucHoaHongPT | Mốc áp dụng mức hoa hồng (RB-25). |
| SoTien | decimal(18,0) | NOT NULL | — | CK\_MucHoaHongPT\_SoTien (SoTien \> 0\) | Mức hoa hồng/buổi; chỉ thêm mới, không sửa/xóa (RB-24, RB-27). |

#### ***Bảng: KyHoaHong***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| Thang | tinyint | NOT NULL | — | PK\_KyHoaHong (Thang, Nam); CK\_KyHoaHong\_Thang (1..12) | Kỳ tính tháng (RB-23). |
| Nam | smallint | NOT NULL | — | Thuộc PK | Năm của kỳ. |
| TrangThai | nvarchar(20) | NOT NULL | N'Chưa chốt' | CK\_KyHoaHong\_TrangThai (N'Chưa chốt', N'Đã chốt') | RB-28/29; kỳ đã chốt bị khóa bởi trigger/SP. |
| NgayTinh | datetime2(0) | NULL | NULL | — | Thời điểm tính/chốt kỳ; KyHoaHong không có NgayApDung và không có FK tới MucHoaHongPT. |

#### ***Bảng: HoaHongPT***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaHLV | INT | NOT NULL | — | PK\_HoaHongPT (MaHLV, MaCN, Thang, Nam); FK\_HoaHongPT\_HLV \-\> HLV(MaNV) NO ACTION | HLV được tính hoa hồng (RB-19, RB-30). |
| MaCN | INT | NOT NULL | — | Thuộc PK; FK\_HoaHongPT\_ChiNhanh \-\> ChiNhanh(MaCN) NO ACTION | Chi nhánh tại ngày buổi dạy (RB-21). |
| Thang | tinyint | NOT NULL | — | Thuộc PK; FK\_HoaHongPT\_KyHoaHong (Thang,Nam) \-\> KyHoaHong(Thang,Nam) NO ACTION | Kỳ tính (RB-20, RB-23). |
| Nam | smallint | NOT NULL | — | Thuộc PK; thuộc FK kỳ | Năm kỳ tính. |
| SoBuoiHoanThanh | int | NOT NULL | 0 | CK\_HoaHongPT\_SoBuoiHoanThanh (SoBuoiHoanThanh \>= 0) | Số buổi PT hoàn thành (RB-22); TongHoaHong không lưu, tính SoBuoiHoanThanh \* MucHoaHongApDung khi truy vấn (RB-26). |
| MucHoaHongApDung | decimal(18,0) | NOT NULL | — | CK\_HoaHongPT\_MucHoaHongApDung (MucHoaHongApDung \>= 0) | Mức hoa hồng/buổi áp dụng tại kỳ; TongHoaHong không lưu, tính khi truy vấn (RB-26). |

## **2.2 Cụm Hội viên – Gói dịch vụ – Loyalty**

#### ***Bảng: HoiVien***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaHV | INT IDENTITY(1,1) | NOT NULL | Tự tăng (1,1) | PK (CLUSTERED) | Mã hội viên do hệ thống cấp, không tái sử dụng. Ánh xạ: **RB-31**. |
| HoTenHV | NVARCHAR(100) | NOT NULL | — | CK (LEN(LTRIM(RTRIM(HoTenHV))) \> 0\) | Họ tên hội viên, không được rỗng hoặc chỉ toàn khoảng trắng. |
| GioiTinh | NVARCHAR(4) | NOT NULL | — | CK GioiTinh (Nam, Nữ, Khác) | Giới tính hội viên. Ánh xạ: **RB-36**. |
| NgaySinh | DATE | NOT NULL | — | — | Ngày sinh của hội viên. |
| CCCD | VARCHAR(12) | NOT NULL | — | UQ,  CK CCCD (LEN \= 12 và chỉ gồm chữ số) | Căn cước công dân duy nhất toàn hệ thống (giả định 12 số; từ chối CMND 9 số). Ánh xạ: **RB-32**. |
| SDTHV | VARCHAR(10) | NOT NULL | — | UQ, CK SDT (LEN \= 10, chỉ gồm chữ số, bắt đầu bằng '0') | Số điện thoại hội viên duy nhất toàn hệ thống. Ánh xạ: **RB-32**. |
| Email | VARCHAR(100) | NULL | NULL | CK Email (IS NULL OR LIKE '%\_@\_%.\_%') | Địa chỉ email hội viên (không bắt buộc). |
| NgayDangKy | DATE | NOT NULL | — | CK (NgayDangKy \>= NgaySinh) | Ngày đăng ký hội viên, phải lớn hơn hoặc bằng ngày sinh. |
| DiemTichLuy | INT | NOT NULL | 0  | CK Diem \>= 0 | Cột cache điểm tích lũy, chỉ hệ thống cập nhật (file 02). Ánh xạ: **RB-47**. |

#### ***Bảng: HangThanhVien***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaHang | INT IDENTITY(1,1) | NOT NULL | Tự tăng (1, 1\) | PK (CLUSTERED) | Mã hạng thành viên. Ánh xạ: **RB-31**. |
| TenHang | NVARCHAR(20) | NOT NULL | — | UQ | Tên hạng thành viên, không trùng lặp. Ánh xạ: **RB-33**. |
| DiemToiThieu | INT | NOT NULL | — | UQ, CK \>= 0 | Ngưỡng điểm tối thiểu để đạt hạng (Silver \= 0), không trùng và không âm. Ánh xạ: **RB-33, RB-40**. |
| TyLeGiamGia | DECIMAL(4,3) | NOT NULL | — | CK\>= 0 AND \< 1 | Tỷ lệ giảm giá của hạng. Ánh xạ: **RB-40**. |

#### ***Bảng: LichSuHang***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaHV | INT | NOT NULL | — | PK (phần 1, CLUSTERED), FK (REFERENCES HoiVien(MaHV) | Mã hội viên. Hạng hiện tại là dòng có ThoiDiemHieuLuc mới nhất. Ánh xạ: **RB-34, RB-50**. |
| ThoiDiemHieuLuc | DATETIME2(3) | NOT NULL | — | PK (phần 2, CLUSTERED) | Thời điểm hạng bắt đầu có hiệu lực (cấm sửa/xóa bằng trigger ở file 02). Ánh xạ: **RB-34, RB-46**. |
| MaHang | INT | NOT NULL | — | FK (REFERENCES HangThanhVien(MaHang) | Mã hạng áp dụng tại thời điểm đó (INT khớp `HangThanhVien.MaHang`). Ánh xạ: **RB-34, RB-50**. |

#### ***Bảng: LichSuDiem***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaHD | INT | NOT NULL | — | PK (CLUSTERED), FK (REFERENCES HoaDon(MaHD) | Mã hóa đơn cộng điểm (mỗi hóa đơn ghi điểm 1 lần). Ánh xạ: **RB-35**. |
| MaHV | INT | NOT NULL | — | FK (REFERENCES HoiVien(MaHV) | Mã hội viên được cộng điểm. |
| ThoiDiem | DATETIME2(0) | NOT NULL | — | — | Thời điểm ghi nhận điểm. |
| SoDiem | INT | NOT NULL | — | CK \> 0 | Số điểm cộng từ hóa đơn, phải lớn hơn 0\. Ánh xạ: **RB-35, RB-41**. |
| TrangThaiXet | NVARCHAR(10) | NOT NULL | N'Còn hạn'  | CK (IN (N'Còn hạn', N'Hết hạn')) | Trạng thái còn hạn xét hạng của khoản điểm. Ánh xạ: **RB-41**. |

#### ***Bảng: GoiDichVu***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaGoi | INT IDENTITY(1,1) | NOT NULL | Tự tăng (1,1) | PK (CLUSTERED) | Mã gói dịch vụ. Ánh xạ: **RB-31**. |
| TenGoi | NVARCHAR(100) | NOT NULL | — | UQ | Tên gói dịch vụ, duy nhất. Ánh xạ: **RB-31, RB-33**. |
| LoaiGoi | NVARCHAR(10) | NOT NULL | — | CK (IN (Gym, Yoga, PT 1-1, Spa)) | Loại gói dịch vụ (khóa thông số khi đã có người mua bằng trigger ở file 02). Ánh xạ: **RB-37, RB-44**. |
| ThoiHan | TINYINT | NOT NULL | — | CK (IN (3, 6, 12)) | Thời hạn gói tính theo tháng; áp dụng cho mọi loại gói (D24). Ánh xạ: **RB-37, RB-44**. |
| SoBuoiPT | SMALLINT | NULL | NULL | CK (PT 1-1: NOT NULL AND \> 0; loại khác: NULL) | Số buổi PT đi kèm (chỉ có với gói PT 1-1). Ánh xạ: **RB-38, RB-44**. |
| GiaBan | DECIMAL(15,0) | NOT NULL | — | CK \> 0 | Giá bán gói (VND), phải lớn hơn 0\. Ánh xạ: **RB-37**. |

#### ***Bảng: GoiDaMua***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaGoiDM | INT IDENTITY(1,1) | NOT NULL | Tự tăng (1,1) | PK (CLUSTERED), UQ (phần 1\) | Mã định danh gói đã mua của hội viên. Ánh xạ: **D09**. |
| NgayBatDau | DATE | NOT NULL | — | CK (NgayHetHan \> NgayBatDau) | Ngày bắt đầu hiệu lực của gói đã mua. |
| NgayHetHan | DATE | NOT NULL | — | CK  (NgayHetHan \> NgayBatDau) | Ngày hết hạn của gói, phải sau ngày bắt đầu. |
| TrangThai | NVARCHAR(12) | NOT NULL | N'Còn hiệu lực'  | CK (IN ('Còn hiệu lực', 'Hết hạn')) | Trạng thái sử dụng của gói. Ánh xạ: **RB-39**. |
| SoBuoiConLai | SMALLINT | NULL | NULL | CK (`SoBuoiConLai IS NULL OR SoBuoiConLai >= 0`) | Số buổi PT còn lại (chỉ có với gói PT 1-1; NULL với loại gói khác). |
| MaHV | INT | NOT NULL | — | UQ (phần 2), FK (REFERENCES HoiVien(MaHV) | Mã hội viên sở hữu gói. Ánh xạ: **D09**. |
| MaGoi | INT | NOT NULL | — | FK (REFERENCES GoiDichVu(MaGoi)  | Mã gói dịch vụ đã mua. |
| MaHD | INT | NOT NULL | — | UQ(phần 1), FK (phần 1, REFERENCES ChiTietHoaDonGoi) | Mã hóa đơn phát sinh gói (kết hợp STT tạo quan hệ 1–1 với chi tiết hóa đơn gói). Ánh xạ: **RB-35**. |
| STT | SMALLINT | NOT NULL | — | UQ (phần 2), FK (phần 2, REFERENCES ChiTietHoaDonGoi) | Số thứ tự dòng chi tiết gói trong hóa đơn. Ánh xạ: **RB-35**. |

## **2.3 Cụm Check-in & Lịch hẹn PT**

#### ***Bảng: ThietBi*** 

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
|  MaThietBi  | varchar(10)  | NOT NULL  | —  | PK\_ThietBi (CLUSTERED); UQ\_ThietBi\_MaThietBi\_MaCN   | Mã định danh duy nhất của thiết bị. RB-54  |
| TenThietBi  | nvarchar(100)  | NOT NULL  | —  | UQ\_ThietBi\_MaCN\_TenThietBi (MaCN, TenThietBi)  | Tên thiết bị không NULL và không trùng trong cùng chi nhánh. RB-55.  |
| MaCN  | INT | NOT NULL  | —  | FK\_ThietBi\_ChiNhanh → ChiNhanh(MaCN), ON DELETE NO ACTION; thuộc UQ\_ThietBi\_MaThietBi\_MaCN  | Chi nhánh lắp đặt và quản lý thiết bị. Mỗi thiết bị thuộc đúng một chi nhánh; thiết bị đã có Check-in không được xóa hoặc đổi chi nhánh. RB-66.   |
| TrangThai  | nvarchar(20)  | NOT NULL  | N'Hoạt động'   | CK\_ThietBi\_TrangThai (N'Hoạt động', N'Bảo trì', N'Ngừng hoạt động')   | Trạng thái thiết bị chỉ thuộc một trong ba giá trị hợp lệ; mặc định là Hoạt động. RB-56.  |

#### ***Bảng: CheckIn*** 

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaCheckIn  | bigint IDENTITY(1,1)  | NOT NULL  | Tự tăng (1,1)  | PK\_CheckIn (CLUSTERED, MaCheckIn, ThoiGianVao)  | Mã định danh duy nhất của lượt Check-in. RB-51.  |
| MaHV  | int  | NOT NULL  | —  | FK\_CheckIn\_HoiVien → HoiVien(MaHV), ON DELETE NO ACTION; IX\_Filtered\_CheckIn\_MaHV\_DangMo (NONCLUSTERED, filtered WHERE ThoiGianRa IS NULL, INCLUDE (MaCN, ThoiGianVao)); trigger trg\_CheckIn\_MotLuotMo  | Hội viên thực hiện lượt Check-in. Mỗi lượt thuộc đúng một hội viên; tối đa một lượt đang mở/hội viên được bảo đảm bởi trigger (không phải unique index vì bảng partition theo ThoiGianVao). RB-52, RB-61.  |
| MaCN  | INT | NOT NULL  | —  | Thuộc FK\_CheckIn\_ThietBi: (MaThietBi, MaCN) → ThietBi(MaThietBi, MaCN)  | Chi nhánh diễn ra lượt tập; được giữ dư có chủ đích để phân vùng và thống kê. RB-52, RB-62.  |
| MaThietBi  | varchar(10)  | NOT NULL  | —  | Thuộc FK\_CheckIn\_ThietBi: (MaThietBi, MaCN) → ThietBi(MaThietBi, MaCN)  | Thiết bị được sử dụng để ghi nhận lượt Check-in; phải thuộc đúng chi nhánh diễn ra lượt tập. RB-52, RB-62  |
| ThoiGianVao  | datetime2(3)  | NOT NULL  | SYSUTCDATETIME()  | CK\_CheckIn\_ThoiGian; khóa partition theo tháng (pf\_CheckIn\_ThoiGianVao / ps\_CheckIn\_ThoiGianVao)  | Thời điểm hội viên bắt đầu lượt tập; không được ở tương lai. RB-52, RB-53, RB-63.  |
| ThoiGianRa  | datetime2(3)  | NULL  | NULL  | CK\_CheckIn\_ThoiGian: ThoiGianRa IS NULL OR ThoiGianRa \> ThoiGianVao  | Thời điểm hội viên kết thúc lượt tập; NULL biểu thị lượt tập đang mở. RB-53, RB-61, RB-64, RB-65.  |

#### ***Bảng: LichHenPT*** 

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaLichHen  | bigint IDENTITY(1,1)  | NOT NULL  | Tự tăng (1,1)  | PK\_LichHenPT (CLUSTERED)  | Mã định danh duy nhất của lịch hẹn PT. RB-57.  |
| MaHV  | int  | NOT NULL | —  | FK\_LichHenPT\_HoiVien → HoiVien(MaHV); thuộc FK\_LichHenPT\_GoiDaMua (MaGoiDM, MaHV) → GoiDaMua(MaGoiDM, MaHV)  | Hội viên đặt lịch PT; được giữ dư có chủ đích để kiểm soát mỗi hội viên không đặt trùng giờ. RB-58, RB-73.  |
| MaHLV  | INT | NOT NULL  | —  | FK\_LichHenPT\_HLV → HLV(MaNV), ON DELETE NO ACTION  | Mã nhân viên đảm nhiệm vai trò HLV. RB-58, RB-70.  |
| MaCN  | INT | NOT NULL  | —  | FK\_LichHenPT\_ChiNhanh → ChiNhanh(MaCN), ON DELETE NO ACTION  | Chi nhánh diễn ra buổi tập PT; baseline KT-06 cố ý gán theo CN hiện tại. RB-58, RB-69.  |
| MaGoiDM  | int  | NOT NULL  | —  | FK\_LichHenPT\_GoiDaMua: (MaGoiDM, MaHV) → GoiDaMua(MaGoiDM, MaHV)  | Gói PT đã mua được sử dụng cho lịch hẹn; phải thuộc đúng hội viên đặt lịch. RB-58, RB-67, RB-68  |
| ThoiGianBatDau  | datetime2(3)  | NOT NULL  | —  | IX\_LichHenPT\_MaHLV\_ThoiGian; IX\_LichHenPT\_HV\_Gio; IX\_LichHenPT\_ThoiGianBatDau\_MaHLV (filtered); IX\_LichHenPT\_GoiDM  | Thời điểm bắt đầu buổi PT; thời lượng buổi tập là 60 phút. Bảng không partition. RB-58, RB-68, RB-71, RB-72, RB-73.  |
| TrangThai  | nvarchar(20)  | NOT NULL  | N'Đã đặt'  | CK\_LichHenPT\_TrangThai: N'Đã đặt', N'Đã hoàn thành', N'Hủy'  | Trạng thái lịch hẹn; chỉ được chuyển từ Đã đặt sang Đã hoàn thành hoặc Hủy. RB-57, RB-75, RB-76, RB-77.  |

#### ***Bảng: DanhGiaHLV*** 

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaDG  | bigint IDENTITY(1,1) | NOT NULL  | Tự tăng (1,1)  | PK\_DanhGiaHLV (CLUSTERED)  | Mã định danh duy nhất của đánh giá. RB-60.  |
| MaLichHen  | bigint  | NOT NULL  | —  | FK\_DanhGiaHLV\_LichHenPT → LichHenPT(MaLichHen); IX\_DanhGiaHLV\_MaLichHen (UNIQUE NCI)  | Lịch hẹn PT được đánh giá; mỗi lịch chỉ được đánh giá tối đa một lần. RB-60, RB-79.  |
| DiemDanhGia  | tinyint  | NOT NULL  | —  | CK\_DanhGiaHLV\_Diem (DiemDanhGia BETWEEN 1 AND 5\)  | Điểm đánh giá HLV từ 1 đến 5\. RB-59.  |
| NhanXet  | nvarchar(500)  | NULL  | NULL  | —  | Nội dung nhận xét của hội viên dành cho HLV. RB-60.  |
| NgayDG  | datetime2(3)  | NOT NULL  | SYSDATETIME()  | —  | Thời điểm hội viên gửi đánh giá; không sớm hơn ngày diễn ra lịch PT. RB-60, RB-78. |

## 

## **2.4 Cụm Sản phẩm – Tồn kho – Hóa đơn**

### ***Bảng: SanPham***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaSP | INT IDENTITY(1,1) | NOT NULL | \- | PK | Mã định danh sản phẩm. |
| TenSP | NVARCHAR(150) | NOT NULL | \- | \- | Tên sản phẩm. |
| LoaiSP | NVARCHAR(30) | NOT NULL | \- | \- | RB-82: Loại sản phẩm thuộc danh mục mở rộng do hệ thống quản lý. |
| GiaBan | DECIMAL(15,0) | NOT NULL | \- | CK GiaBan \> 0 | RB-83: Giá bán phải lớn hơn 0\. RB-112: Không xóa sản phẩm đã phát sinh giao dịch. |

### ***Bảng: TonKho***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaSP | INT | NOT NULL | \- | PK (1/2), FK → SanPham(MaSP) | RB-84, RB-85: Sản phẩm phải tồn tại; một sản phẩm có thể có tồn kho tại nhiều chi nhánh. |
| MaCN | INT | NOT NULL | \- | PK (2/2), FK → ChiNhanh(MaCN) | RB-84, RB-86: Chi nhánh phải tồn tại; mỗi bản ghi tồn kho thuộc một chi nhánh (dùng INT để khớp `ChiNhanh.MaCN`). |
| SoLuongTon | INT | NOT NULL | \- | CK SoLuongTon \>= 0 | RB-87: Số lượng tồn kho không được nhỏ hơn 0\. |

### ***Bảng: HoaDon***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaHD | INT IDENTITY(1,1) | NOT NULL | \- | PK | RB-90: Mã hóa đơn duy nhất. |
| NgayLap | DATE | NOT NULL | \- | \- | RB-91: Ngày lập hóa đơn. |
| MaNVLap | INT | NOT NULL | \- | FK → NhanVien(MaNV) | RB-92, RB-113: Nhân viên lập hóa đơn phải tồn tại và đang làm việc tại thời điểm lập hóa đơn. |
| MaHV | INT | NULL | NULL | FK → HoiVien(MaHV) | RB-94: Được để trống với hóa đơn chỉ có sản phẩm bán lẻ; hóa đơn có dòng gói bắt buộc có hội viên. |
| MaCN | INT | NOT NULL | \- | FK → ChiNhanh(MaCN) | RB-93: Hóa đơn phải được lập tại một chi nhánh tồn tại (dùng INT để khớp `ChiNhanh.MaCN`). |
| GiamGia | DECIMAL(15,0) | NOT NULL | 0 | CK GiamGia \>= 0; kiểm tra không vượt TongTienHang bằng SP | RB-95: Mức giảm giá không âm, không vượt tổng tiền hàng và được xác định theo hạng hội viên tại thời điểm lập hóa đơn. |
| HinhThucThanhToan | NVARCHAR(20) | NOT NULL | \- | CK IN (N'Tiền mặt', N'VNPay', N'Thẻ') | Hình thức thanh toán bắt buộc và thuộc danh mục hợp lệ. |

### ***Bảng: ChiTietHoaDon***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaHD | INT | NOT NULL | \- | PK (1/2), FK → HoaDon(MaHD) | Mã hóa đơn chứa dòng chi tiết. |
| STT | SMALLINT | NOT NULL | \- | PK (2/2) | Số thứ tự dòng trong hóa đơn. |
| DonGia | DECIMAL(15,0) | NOT NULL | \- | CK DonGia \>= 0 | RB-105: Đơn giá được lưu tại thời điểm lập hóa đơn, không thay đổi khi giá hiện tại thay đổi. |
| SoLuong | INT | NOT NULL | \- | CK SoLuong \> 0; dòng gói phải có SoLuong \= 1 | RB-104: Số lượng phải lớn hơn 0; riêng dòng gói dịch vụ bắt buộc bằng 1\. |
| ThoiGianLap | DATETIME2(0) | NOT NULL | \- | \- | Thời điểm lập dòng chi tiết hóa đơn. |

RB-106: Thành tiền được tính bằng SoLuong × DonGia. RB-107: TongTienHang và SoTienThanhToan là các giá trị dẫn xuất, không lưu thành cột.

### ***Bảng: ChiTietHoaDonSP***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaHD | INT | NOT NULL | \- | PK (1/2), FK (MaHD, STT) → ChiTietHoaDon(MaHD, STT) | Mã hóa đơn của dòng chi tiết sản phẩm. |
| STT | SMALLINT | NOT NULL | \- | PK (2/2) | Số thứ tự dòng chi tiết; khóa được kế thừa từ ChiTietHoaDon. |
| MaSP | INT | NOT NULL | \- | FK → SanPham(MaSP) | RB-101: Dòng chi tiết sản phẩm phải tham chiếu đến sản phẩm tồn tại. |

RB-100, RB-109, RB-110: Mỗi dòng chi tiết hóa đơn chỉ thuộc một loại; dòng sản phẩm phải có bản ghi trong ChiTietHoaDonSP và không đồng thời thuộc ChiTietHoaDonGoi.

### ***Bảng: ChiTietHoaDonGoi***

| Tên thuộc tính | Kiểu dữ liệu & Kích thước | NULL/NOT NULL | Giá trị mặc định | Khóa/Ràng buộc vật lý | Diễn giải & Ánh xạ RB GĐ1 |
| ----- | ----- | ----- | ----- | ----- | ----- |
| MaHD | INT | NOT NULL | \- | PK (1/2), FK (MaHD, STT) → ChiTietHoaDon(MaHD, STT) | Mã hóa đơn của dòng chi tiết gói dịch vụ. |
| STT | SMALLINT | NOT NULL | \- | PK (2/2) | Số thứ tự dòng chi tiết; khóa được kế thừa từ ChiTietHoaDon. |
| MaGoi | INT | NOT NULL | \- | FK → GoiDichVu(MaGoi) | RB-101: Dòng chi tiết gói dịch vụ phải tham chiếu đến gói dịch vụ tồn tại (dùng INT để khớp `GoiDichVu.MaGoi`). |

RB-100, RB-109, RB-110: Mỗi dòng chi tiết hóa đơn chỉ thuộc một loại; dòng gói phải có bản ghi trong ChiTietHoaDonGoi và không đồng thời thuộc ChiTietHoaDonSP. RB-104: Số lượng dòng gói dịch vụ bắt buộc bằng 1\.

# **CHƯƠNG 3\. Đề xuất & cài đặt tối ưu**

## **3.1. Đề xuất và cài đặt Index**

| Bảng | Index | Giải thích |
| ----- | ----- | ----- |
| LichSuCongTac | IX\_LichSuCongTac\_MaNV\_DangMo (Unique NCI, filtered: NgayKetThuc IS NULL) | RB-08/KB-08 \[V5\]; đảm bảo mỗi NV chỉ có 1 bản công tác đang mở, chi phí ghi thấp. |
| LichHenPT | IX\_LichHenPT\_ThoiGianBatDau\_MaHLV (NCI, filtered: TrangThai \= N'Đã hoàn thành', key (ThoiGianBatDau, MaHLV)); kèm IX\_LichHenPT\_MaHLV\_ThoiGian, IX\_LichHenPT\_HV\_Gio, IX\_LichHenPT\_GoiDM | KB-09 \[V5\]: lọc buổi hoàn thành theo kỳ; LichHenPT không partition nên index không cần aligned với partition. Các index còn lại hỗ trợ KB-06/KB-07. |
| GoiDaMua | IX\_GoiDaMua\_Cong: NCI (MaHV, NgayHetHan) WHERE TrangThai \= N'Còn hiệu lực' | KB-04/05 \[V1\]: seek theo hội viên, không cần key lookup cho phép EXISTS. fn\_CoGoiHieuLuc phải so sánh TrangThai với hằng (không dùng tham số) để optimizer chọn filtered index. |
| CheckIn | IX\_Filtered\_CheckIn\_MaHV\_DangMo (NCI, non-unique, filtered WHERE ThoiGianRa IS NULL, INCLUDE (MaCN, ThoiGianVao)); IX\_CheckIn\_MaHV | KB-05 \[V1\]: tìm lượt đang mở theo MaHV; do CheckIn partition theo ThoiGianVao nên không thể dùng unique filtered index chỉ trên MaHV — ràng buộc 1 lượt mở/hội viên do trigger trg\_CheckIn\_MotLuotMo đảm bảo. |
| DanhGiaHLV | IX\_DanhGiaHLV\_MaLichHen (UNIQUE NCI) | KB-07: mỗi lịch hẹn tối đa một đánh giá. |
| HoaDon | IX\_HoaDon\_MaCN\_NgayLap (NCI) | KB-10 \[V3\]: lọc hóa đơn theo chi nhánh và khoảng ngày lập. |
| ChiTietHoaDonSP | IX\_ChiTietHoaDonSP\_MaSP (NCI) | KB-10 \[V3\]: thống kê sản phẩm theo MaSP. |
| HoiVien | UQ\_HoiVien\_SDTHV, UQ\_HoiVien\_CCCD (index do UNIQUE tạo) | KB-01: kiểm tra trùng. Không thêm NCI khác. |
|  |  |  |
|  |  |  |

## **3.2. Đề xuất và cài đặt Partition**

| Bảng | Partition (key/kiểu) | PF/PS \- số partition \- filegroup/scheme | KB/Vấn đề | Lý do / Ảnh hưởng index-truy vấn / Bảo trì |
| ----- | ----- | ----- | ----- | ----- |
| CheckIn | ThoiGianVao (DATETIME2(3)), RANGE RIGHT theo tháng 2025-01..2027-12 | pf\_CheckIn\_ThoiGianVao / ps\_CheckIn\_ThoiGianVao · 37 partition · ALL TO ([PRIMARY]) | \[V3\] | Partition elimination theo thời gian cho log 400.000 dòng test; PK clustered gồm (MaCheckIn, ThoiGianVao). Filtered index IX\_Filtered\_CheckIn\_MaHV\_DangMo non-unique + INCLUDE (MaCN, ThoiGianVao); trigger trg\_CheckIn\_MotLuotMo bảo đảm tối đa một lượt mở/hội viên. |
| LichHenPT | Không partition | Không PF\_/PS\_ | \[V2\]/\[V3\]/\[V5\] | Giữ bảng gốc để bảo toàn FK DanhGiaHLV(MaLichHen) → LichHenPT(MaLichHen); truy vấn dùng PK/filtered index IX\_LichHenPT\_ThoiGianBatDau\_MaHLV. |
| Các bảng còn lại | Không partition | Không PF\_/PS\_ | — | Bảng nhỏ/tăng chậm, giữ PK clustered; Module 1 (12 bảng) không partition, giữ LichSuCongTac(MaNV, NgayBatDau) cho KB-08/09. |

## **3.3. Giải pháp cho 5 vấn đề \[V1\]–\[V5\]**

### **3.3.1. \[V1\] Nghẽn check-in giờ cao điểm**

\- KB/CN & nguyên nhân nghẽn: KB-04 và KB-05 (GOI-06, CI-01, CI-03). Hơn 10.000 lượt trong 17h–20h. Nếu kiểm tra quyền phải nối HoaDon, ChiTietHoaDonGoi, GoiDichVu để tính hạn gói thì mỗi lượt đọc nhiều bảng và giữ khóa lâu.

\- Giải pháp cài đặt: 

1. GoiDaMua được làm phẳng (MaHV, NgayHetHan, TrangThai) nên kiểm tra quyền chỉ đọc một bảng.  
2. fn\_CoGoiHieuLuc(@MaHV, @HomNay): EXISTS trên GoiDaMua với TrangThai \= N'Còn hiệu lực' và NgayHetHan \>= @HomNay, trả BIT.  
3. usp\_Job\_HetHanGoi chạy 00:00:01, chuyển trạng thái các gói quá hạn.

### **3.3.2. \[V2\] Xung đột đặt lịch HLV cá nhân**

\- KB/CN & nguyên nhân nghẽn: KB-06 (đặt lịch PT). Nhiều hội viên đặt lịch cùng một HLV trong cùng khung giờ có thể khiến hai giao dịch đồng thời cùng kiểm tra thấy lịch còn trống, dẫn đến trùng lịch (overbooking). 

\- Giải pháp cài đặt: 

1. Tạo index trên `LichHenPT(MaHLV, ThoiGianBatDau)` để tăng tốc truy vấn lịch của HLV theo thời gian (đã cài `IX_LichHenPT_MaHLV_ThoiGian`).  
2. `sp_DatLichPT` (đề xuất, chưa cài đặt) kiểm tra lịch trùng trong transaction bằng điều kiện giao nhau giữa hai khoảng thời gian, chỉ cho đặt khi HLV không có lịch đang hiệu lực bị chồng lấn.  
3. Sử dụng `UPDLOCK, HOLDLOCK` khi kiểm tra lịch (thiết kế trong `sp_DatLichPT` đề xuất) để ngăn hai giao dịch đồng thời cùng đặt một khung giờ còn trống.  
4. Chỉ chuyển lịch sang trạng thái `Đã đặt` khi kiểm tra hợp lệ; transaction rollback nếu phát hiện xung đột (thuộc thiết kế `sp_DatLichPT` đề xuất, chưa cài đặt).  
5. **Đánh đổi:** Khóa có thể làm các yêu cầu đặt cùng HLV phải chờ nhau, nhưng bảo đảm không phát sinh lịch PT bị trùng thời gian.

### **3.3.3. \[V3\] Bùng nổ dữ liệu log & báo cáo doanh thu chậm**

\- KB/CN & nguyên nhân nghẽn: KB-05 (CI-26/27) và KB-10 (CI-32). CheckIn phát sinh trên 300.000 dòng/tháng, dữ liệu log tăng liên tục khiến truy vấn tỷ lệ lấp đầy theo chi nhánh và khung giờ phải đọc nhiều dòng. Báo cáo doanh thu phải JOIN HoaDon với ChiTietHoaDon rồi SUM(SoLuong \* DonGia), đồng thời lọc theo chi nhánh và thời gian nên thời gian truy vấn tăng khi dữ liệu lớn.

\- Giải pháp cài đặt:

1\. CheckIn phân vùng theo tháng dựa trên ThoiGianVao (pf\_CheckIn\_ThoiGianVao / ps\_CheckIn\_ThoiGianVao, 37 partition; đã cài) để giới hạn dữ liệu cần đọc khi truy vấn theo thời gian. Giữ PK clustered (MaCheckIn, ThoiGianVao) và tạo filtered NCI IX\_Filtered\_CheckIn\_MaHV\_DangMo trên (MaHV) INCLUDE (MaCN, ThoiGianVao) WHERE ThoiGianRa IS NULL; trigger trg\_CheckIn\_MotLuotMo bảo đảm mỗi hội viên tối đa một lượt đang mở.

2\. HoaDon bổ sung NCI (MaCN, NgayLap) (đã cài IX\_HoaDon\_MaCN\_NgayLap) để hỗ trợ lọc hóa đơn theo chi nhánh và khoảng thời gian. ChiTietHoaDon dùng PK (MaHD, STT) để JOIN với HoaDon; ChiTietHoaDonSP có NCI (MaSP) (đã cài IX\_ChiTietHoaDonSP\_MaSP).

3\. **Đề xuất, chưa cài đặt:** Tạo bảng tổng hợp doanh thu theo ngày và chi nhánh, lưu TongDoanhThu và SoHoaDon. Tạo bảng tổng hợp lượt CheckIn theo ngày, giờ và chi nhánh để phục vụ báo cáo tỷ lệ lấp đầy, tránh quét toàn bộ log.

4\. `usp_ThanhToan_HoaDon` (đã cài trong `scripts/02_programmability/20_procs_sales.sql`) xử lý thanh toán trong Transaction: chỉ khi thanh toán thành công mới cập nhật tồn kho. Việc ghi nhận doanh thu vào bảng tổng hợp ở bước 3 và kiểm tra chống ghi trùng theo MaHD là phần đề xuất chưa cài đặt.

5\. **Đề xuất, chưa cài đặt:** `sp_BaoCaoDoanhThu` và `sp_BaoCaoTyLeLapDay` đọc dữ liệu từ bảng tổng hợp thay vì JOIN và tính toán trực tiếp trên toàn bộ bảng giao dịch, log.

6\. **Đánh đổi:** Bảng tổng hợp (khi triển khai) cần được cập nhật đồng bộ với giao dịch gốc. Định kỳ đối soát doanh thu tổng hợp với HoaDon và đối soát lượt CheckIn tổng hợp với CheckIn để phát hiện sai lệch.

### **3.3.4. \[V4\] Tính lại hạng/điểm hội viên gây nghẽn**

\- KB/CN & nguyên nhân nghẽn: KB-02 và KB-03 (LY-01). Cộng lại hóa đơn 12 tháng ở mỗi lần thanh toán làm giao dịch đọc ngày càng nhiều dòng và kéo dài thời gian giữ khóa.

\- Giải pháp cài đặt: 

1. LichSuDiem là sổ điểm, HoiVien.DiemTichLuy là tổng cache. Thanh toán chỉ thêm 1 dòng và cộng dồn, không quét lịch sử.  
2. usp\_Loyalty\_GhiDiem chạy trong giao dịch của hóa đơn: khóa dòng HoiVien (UPDLOCK, HOLDLOCK), tính SoDiem \= T / 100000 (lấy phần nguyên), thêm LichSuDiem, cập nhật cache, chỉ thêm LichSuHang khi nâng hạng.  
3. PK LichSuDiem(MaHD) chặn cộng điểm hai lần cho cùng một hóa đơn khi ứng dụng gọi lại.  
4. usp\_Job\_HetHanDiem chạy 00:10:00: chuyển khoản điểm quá 12 tháng sang Hết hạn, trừ cache theo tổng từng hội viên, ghi dòng hạ hạng nếu cần, tất cả trong một giao dịch. Chạy lại không trừ hai lần vì chỉ chọn dòng còn hạn.  
5. Đánh đổi: cache có thể lệch nếu sửa tay. Kiểm tra đối soát: DiemTichLuy phải bằng tổng SoDiem còn hạn.

### **3.3.5. \[V5\] Tra cứu lịch sử điều chuyển & hoa hồng sai lệch**

**KB/CN và nguyên nhân nghẽn:**

\- KB-08 (QT-03; CN-10, CN-12, CN-14a/b): cần xác định nhân viên thuộc chi nhánh nào tại ngày D. Sai lệch xảy ra khi chỉ lưu "chi nhánh hiện tại" hoặc lịch sử công tác bị chồng lấp, khe hở, hoặc có 2 bản đang mở.

\- KB-09 (QT-04; CN-16, CN-17, CN-20, CN-21): cần tính hoa hồng theo chi nhánh nơi HLV thực tế dạy trong kỳ. Sai lệch xảy ra khi lấy nhầm chi nhánh hiện tại hoặc LichHenPT.MaCN, hoặc tính lại kỳ bằng cách cộng dồn.

**Giải pháp cài đặt:**

**1\. Giữ lịch sử công tác theo khoảng ngày** (KB-08): dùng LichSuCongTac với PK (MaNV, NgayBatDau), NgayKetThuc trống là bản đang mở. Cài IX\_LichSuCongTac\_MaNV\_DangMo (Unique NCI, filtered theo NgayKetThuc IS NULL) để bảo đảm mỗi NV Đang làm chỉ có đúng 1 bản mở (RB-08); chi nhánh hiện tại luôn suy ra từ LichSuCongTac, không lưu trên NhanVien (RB-09).

**2\. Cài sp\_DieuChuyenNhanVien** (KB-08): chạy trong 1 transaction, khóa dòng bằng UPDLOCK, HOLDLOCK; kiểm tra NV đang làm, CN đích đang hoạt động và khác CN hiện tại, ngày hiệu lực sau NgayBatDau hiện tại và không ở tương lai, không rơi vào kỳ hoa hồng đã chốt (KyHoaHong.TrangThai khác N'Đã chốt', RB-16), không còn lịch PT Đã đặt ở CN cũ từ ngày hiệu lực; sau đó đóng bản cũ (NgayKetThuc \= D-1), mở bản mới từ D và cập nhật phân công QuanLyChiNhanh nếu NV là quản lý (RB-10, RB-11). Các buổi dạy trước ngày hiệu lực vẫn thuộc CN cũ (RB-18).

**3\. Cài fn\_XacDinhChiNhanhTaiNgay** (KB-08, KB-09): trả về MaCN của bản LichSuCongTac có khoảng thời gian chứa ngày D, phục vụ tra cứu CN-14a và gán CN tính hoa hồng tại ngày dạy (RB-21).

**4\. Cài sp\_TinhHoaHongPT** (KB-09): chỉ lấy buổi PT Đã hoàn thành trong kỳ theo ngày diễn ra; gán CN tại ngày dạy qua fn\_XacDinhChiNhanhTaiNgay hoặc LichSuCongTac, không dùng LichHenPT.MaCN; lấy mức hoa hồng từ MucHoaHongPT có NgayApDung gần nhất nhưng không sau đầu kỳ; HLV nghỉ giữa tháng vẫn tính các buổi đã hoàn thành đến ngày nghỉ (RB-30); ghi `HoaHongPT(MaHLV, MaCN, Thang, Nam, SoBuoiHoanThanh, MucHoaHongApDung)`; với kỳ chưa chốt thì xóa và ghi lại toàn bộ kết quả, không cộng dồn. TongHoaHong không lưu cột, tính khi tra cứu bằng SoBuoiHoanThanh nhân MucHoaHongApDung (RB-26).

**5\. Cài sp\_ChotKyHoaHong** (KB-09): chuyển kỳ sang Đã chốt để khóa dữ liệu kỳ (RB-29).

**6\. Cài trigger ràng buộc**:

\- TRG\_LichSuCongTac\_KhoangCongTac (KB-08): chặn chồng lấp và khe hở, chặn 2 bản đang mở, kiểm tra CN của bản mở đang hoạt động (RB-08, RB-09, RB-12, RB-13, RB-17).

\- TRG\_MucHoaHongPT\_AppendOnly (KB-09): chặn sửa hoặc xóa mức hoa hồng cũ, đổi mức bằng cách thêm bản ghi mới (RB-24, RB-27).

\- TRG\_KyHoaHong\_KhoaKyChot (KB-09): chặn thay đổi khi kỳ đã chốt (RB-29).

# **CHƯƠNG 4\. KIỂM CHỨNG HIỆU NĂNG VÀ PHÂN TÍCH KẾT QUẢ**

## **4.1 Bộ dữ liệu kiểm chứng**

\[**Ghi chú**: 4.1 mô tả bộ dữ liệu kiểm chứng (bảng lớn ≥ 70.000 dòng, bảng danh mục nhỏ vẫn bảo toàn khóa ngoại); Bảng \= tên bảng thật trong mô hình, Số dòng thực tế \= COUNT(\*) sau seed (in đậm nếu đạt ngưỡng \-\> chứng minh đủ tải trọng), Kiểm tra FK / phân phối \= số dòng FK mồ côi (= 0 \-\> toàn vẹn tham chiếu) \+ quy luật phân phối ngắn, Script sinh \= tên file tạo dữ liệu (nguồn để tái lập); mỗi thành viên chỉ thêm dòng của bảng mình.\] 

| Bảng | Số dòng thực tế | Kiểm tra FK / phân phối | Script sinh |
| ----- | ----- | ----- | ----- |
| ChiNhanh | 12 | Danh mục gốc; cả 12 CN ở trạng thái Đang hoạt động theo seed | `03_seed_transactions.sql` |
| TienIch / ChiNhanh\_TienIch | 4 / 48 | Danh mục tiện ích và gán cho chi nhánh; FK = 0 | `03_seed_transactions.sql` |
| NhanVien | 120 | Phân bổ HLV 60, Lễ tân 20, Nhân viên bán hàng 20, Quản lý chi nhánh 12 | `03_seed_transactions.sql` + `05_seed_roles_hr_pt.sql` |
| HLV | 60 | FK → NhanVien = 0 | `05_seed_roles_hr_pt.sql` |
| LichSuCongTac | **121** | FK = 0; 120 bản đang mở + 1 bản đã đóng của HLV 1 (CN1 → CN2 hiệu lực 16/06/2026) | `05_seed_roles_hr_pt.sql` |
| MucHoaHongPT | 3 | 3 mức, append-only | `05_seed_roles_hr_pt.sql` |
| KyHoaHong | 12 | 12 tháng năm 2026, tất cả Chưa chốt; không còn FK tới MucHoaHongPT | `05_seed_roles_hr_pt.sql` |
| HoaHongPT | **61** | FK = 0; kỳ 6/2026 sinh bởi `sp_TinhHoaHongPT`, HLV 1 được tách theo CN tại ngày dạy; `SoDongLech` = 0 khi đối soát | `05_seed_roles_hr_pt.sql` (gọi `sp_TinhHoaHongPT`) |
| HoiVien | 40.050 | FK = 0; phân bố hạng theo điểm tích lũy (3 hạng Silver/Gold/Platinum) | `02_seed_master.sql` |
| GoiDichVu / HangThanhVien | 12 / 3 | Danh mục gói và hạng thành viên | `01_seed_catalog.sql` |
| GoiDaMua | 80.000 | FK = 0; gói đã mua gắn hội viên và giao dịch mua gói | `03_seed_transactions.sql` |
| LichSuDiem / LichSuHang | 80.000 / 42.557 | FK = 0; sổ điểm append-only và lịch sử hạng | `03_seed_transactions.sql` + `02_seed_master.sql` |
| ThietBi | 60 | FK → ChiNhanh = 0; 5 thiết bị/chi nhánh trên 12 CN | `03_seed_transactions.sql` |
| SanPham / TonKho | 100 / 1.200 | FK = 0; 100 sản phẩm, tồn kho theo 12 chi nhánh (100 dòng/CN) | `03_seed_transactions.sql` |
| HoaDon / ChiTietHoaDon | **90.000** / **90.000** | FK = 0; gồm hóa đơn mua gói và bán lẻ | `03_seed_transactions.sql` |
| ChiTietHoaDonGoi / ChiTietHoaDonSP | **80.000** / **10.000** | FK = 0; mỗi hóa đơn có đúng 1 dòng chi tiết tương ứng | `03_seed_transactions.sql` |
| CheckIn | **400.000** | FK = 0; trải đều 13 tháng, bảng partition theo tháng; 8.010 lượt đang mở ứng với 8.010 hội viên khác nhau (đúng tối đa 1 lượt mở/hội viên) | `04_seed_checkin_bulk.sql` |
| LichHenPT | **84.000** | FK = 0; 58.800 Đã hoàn thành (70%), 16.800 Đã đặt (20%), 8.400 Hủy (10%); trải trên 60 HLV/365 ngày ≈ 3,84 buổi/HLV/ngày. Baseline cố ý gán `MaCN` theo chi nhánh hiện tại để tái hiện RB-21 | `05_seed_roles_hr_pt.sql` |
| DanhGiaHLV | 1.000 | FK → LichHenPT = 0; 1.000 lịch khác nhau (unique index), điểm 1–5 | `05_seed_roles_hr_pt.sql` |

Ghi chú: các số dòng trên được xác nhận bằng `COUNT(*)` sau khi deploy optimized; 11/11 kiểm tra FK mồ côi trong `scripts/04_tests/30_test_facility.sql` đều bằng 0.

## **4.2 Phương pháp đo và danh sách kiểm chứng**

\[Phương pháp đo: Dùng SQL Server 2022, bật SET STATISTICS IO ON; SET STATISTICS TIME ON \+ Actual Execution Plan trên cùng bộ dữ liệu mục 4.1; mỗi cấu hình Baseline / Sau tối ưu chạy 3 lần liên tiếp (warm-up tự nhiên, không DBCC DROPCLEANBUFFERS nên physical reads \= 0, dữ liệu đã resident trong buffer cache), thu thập elapsed time, CPU time, logical reads, physical reads, số dòng trả về; giữ nguyên câu truy vấn, kỳ dữ liệu và cấu hình server, chỉ đổi giải pháp tối ưu (index/partition/thủ tục) để đối chiếu. Trong lần chạy lại 27/12/2026 bằng `sqlcmd`, chỉ KT-06 có số đo STATISTICS IO/TIME đầy đủ; ảnh Actual Plan chưa được xuất lại, các ảnh plan hiện có là ảnh tham khảo cũ.\]

| Mã KT | KB / \[Vx\] | Kịch bản kiểm thử | Baseline \-\> Sau tối ưu | Chỉ số đo / Tiêu chí đạt |
| :---- | :---- | :---- | :---- | :---- |
| KT-01 | KB-05 \[V1\] (check-in/check-out)  | Ghi nhận check-in/check-out và kiểm tra lượt chưa check-out của hội viên trên dữ liệu lớn.  | Đề xuất chưa cài đặt `sp_GhiNhanCheckInOut`; phần đã cài gồm bảng `CheckIn` partition + filtered non-unique index `IX_Filtered_CheckIn_MaHV_DangMo` và trigger `trg_CheckIn_MotLuotMo` bảo đảm tối đa 1 lượt mở/hội viên.  | STATISTICS IO/TIME \+ Actual Plan (khi chạy KT-01); số lượt ghi nhận đúng; trigger từ chối lượt mở thứ hai; logical reads và thời gian xử lý giảm.  |
| KT-02 | KB-01 \[V1\],\[V4\] | Đăng ký hội viên mới và mua gói đầu tiên trong một giao dịch, không để dữ liệu treo khi lỗi. | Đã cài `usp_DangKy_HV`, `usp_Tao_GoiDaMua`; kiểm thử chức năng trong `10_test_membership.sql` (pass 24/0). Chưa có bảng đo riêng trong lần chạy lại 27/12/2026. | STATISTICS IO/TIME \+ Actual Plan khi chạy bổ sung; đăng ký thành công, rollback toàn bộ khi hóa đơn/thanh toán lỗi. |
| KT-03 | KB-02, KB-10 \[V3\] | Lập hóa đơn bán lẻ/mua gói và báo cáo doanh thu/tỷ lệ lấp đầy. | Đã cài `usp_ThanhToan_HoaDon` và index `IX_HoaDon_MaCN_NgayLap`, `IX_ChiTietHoaDonSP_MaSP`; kiểm thử `20_test_sales.sql` pass 14/0. Hai báo cáo `sp_BaoCaoDoanhThu`, `sp_BaoCaoTyLeLapDay` đề xuất, chưa cài; chưa có bảng đo riêng trong lần chạy lại. | STATISTICS IO/TIME \+ Actual Plan khi chạy bổ sung; hóa đơn/tồn kho nhất quán, báo cáo đúng khi các đối tượng đề xuất được cài. |
| KT-04 | KB-03 \[V4\] | Ghi điểm thưởng và xét nâng/hạ hạng hội viên khi thanh toán. | Đã cài `usp_Loyalty_GhiDiem`, `usp_Job_HetHanDiem`; kiểm thử `10_test_membership.sql` pass 24/0. Chưa có bảng đo riêng trong lần chạy lại 27/12/2026. | STATISTICS IO/TIME \+ Actual Plan khi chạy bổ sung; điểm/cache/hạng nhất quán, không cộng trùng theo `MaHD`. |
| KT-05 | KB-06, KB-07 \[V2\]  | Đặt lịch PT đồng thời cho cùng HLV; kiểm tra xung đột thời gian, hủy/đổi lịch và hoàn thành lịch.  | Đề xuất chưa cài đặt `sp_DatLichPT`, `sp_HuyDoiLichPT`, `sp_HoanThanhDanhGiaPT`; phần đã cài gồm index `LichHenPT(MaHLV, ThoiGianBatDau)` và `DanhGiaHLV` unique index `IX_DanhGiaHLV_MaLichHen`.  | STATISTICS IO/TIME \+ Actual Plan (khi chạy KT-05); không có lịch PT chồng lấn theo thiết kế transaction; logical reads và thời gian xử lý giảm.  |
| KT-06 | KB-08, KB-09 \[V5\] (RB-21, RB-26, RB-28) | Gom buổi PT Đã hoàn thành tháng 6/2026 trên bảng thật `dbo.LichHenPT` theo (MaHLV, ngày), đối chiếu `LichSuCongTac` rồi đối soát `HoaHongPT` | GROUP BY lh.MaHLV, lh.MaCN (quét PK clustered, sai RB-21) \-\> filtered index IX\_LichHenPT\_ThoiGianBatDau\_MaHLV (key ThoiGianBatDau, MaHLV; WHERE TrangThai \= N'Đã hoàn thành') \+ gom theo (MaHLV, ngày) \+ JOIN `LichSuCongTac` + computed `SoBuoiHoanThanh * MucHoaHongApDung`. IX\_LichSuCongTac\_MaNV\_DangMo đã có ở cả hai cấu hình nên không tính là thay đổi | STATISTICS IO/TIME (elapsed, CPU, logical/physical reads, số dòng) đo lại 27/12/2026: logical reads 831 → 20 (18 + 2), elapsed 27–28 ms → 4–5 ms; đúng CN tại ngày dạy (40/41), SoDongLech = 0. Actual Plan chưa xuất ảnh cho lần chạy này |

## **4.3 Kết quả trước/sau và giải thích**

**Ghi chú KT-01..KT-05:** Lần chạy lại 27/12/2026 chỉ xuất số đo cho KT-06. Với KT-01 (phần cổng) và KT-05, các thủ tục nghiệp vụ `sp_GhiNhanCheckInOut`, `sp_KiemTraQuyenVaoCong`, `sp_DatLichPT`, `sp_HuyDoiLichPT`, `sp_HoanThanhDanhGiaPT` mới là đề xuất, chưa cài đặt trong bộ script hiện tại. Với KT-02, KT-03, KT-04, các thủ tục `usp_DangKy_HV`, `usp_Tao_GoiDaMua`, `usp_ThanhToan_HoaDon`, `usp_Loyalty_GhiDiem` đã cài và được kiểm thử chức năng bằng `scripts/04_tests/10_test_membership.sql`, `20_test_sales.sql`; riêng báo cáo `sp_BaoCaoDoanhThu`/`sp_BaoCaoTyLeLapDay` thuộc KT-03 vẫn là đề xuất chưa cài. Không ghi nhận số liệu benchmark cho KT-01..KT-05 khi chưa chạy đo bổ sung.

### **KT-06 Xác định chi nhánh công tác tại ngày D & đối soát hoa hồng PT \[V5\]**

**\-** **Mục tiêu:** Chứng minh KB-08/KB-09 \[V5\]: cột `MaCN` trên bảng thật `dbo.LichHenPT` được seed cố ý gán theo chi nhánh hiện tại để tái hiện lỗi RB-21 (không phải CN nơi buổi tập diễn ra). HLV 1 chuyển từ CN 1 sang CN 2 hiệu lực 16/06/2026 (giữa kỳ đo tháng 6/2026: @Tu \= '2026-06-01', @Den \= '2026-07-01'); dùng `LichSuCongTac` tại ngày dạy để phân nhóm đúng.

**\- Bộ dữ liệu:** 84.000 dòng `dbo.LichHenPT` (58.800 Đã hoàn thành), 12 chi nhánh, 120 nhân viên, 60 HLV, 121 bản ghi công tác, 3 mức hoa hồng, 12 kỳ, 61 dòng `HoaHongPT`, 400.000 dòng `CheckIn`; 11/11 kiểm tra khóa ngoại không có dòng mồ côi (mục 4.1).

**\-- Baseline (sai RB-21)**  
SELECT lh.MaHLV, lh.MaCN, COUNT(\*) AS SoBuoi  
FROM dbo.LichHenPT AS lh  
WHERE lh.TrangThai \= N'Đã hoàn thành'  
AND lh.ThoiGianBatDau \>= @Tu AND lh.ThoiGianBatDau \< @Den  
GROUP BY lh.MaHLV, lh.MaCN;

**\-- Sau (đúng RB-21; gom trước theo HLV/ngày rồi JOIN trực tiếp LichSuCongTac)**

;WITH TheoNgay AS (  
    SELECT lh.MaHLV, CAST(lh.ThoiGianBatDau AS DATE) AS NgayDay, COUNT(\*) AS SoBuoiNgay  
    FROM dbo.LichHenPT AS lh  
    WHERE lh.TrangThai \= N'Đã hoàn thành'  
      AND lh.ThoiGianBatDau \>= @Tu AND lh.ThoiGianBatDau \< @Den  
    GROUP BY lh.MaHLV, CAST(lh.ThoiGianBatDau AS DATE)  
)  
SELECT t.MaHLV, c.MaCN, SUM(t.SoBuoiNgay) AS SoBuoi  
FROM TheoNgay AS t  
JOIN dbo.LichSuCongTac AS c  
  ON c.MaNV \= t.MaHLV  
 AND c.NgayBatDau \<= t.NgayDay  
 AND (c.NgayKetThuc IS NULL OR c.NgayKetThuc \>= t.NgayDay)  
GROUP BY t.MaHLV, c.MaCN;

**\- Baseline \-\> Sau tối ưu**: Clustered Index Scan trên bảng thật `dbo.LichHenPT` (bảng không partition, baseline chưa có filtered index) \-\> cấu hình tối ưu tạo filtered index `IX_LichHenPT_ThoiGianBatDau_MaHLV` (key `ThoiGianBatDau, MaHLV`, `WHERE TrangThai = N'Đã hoàn thành'`) và đổi truy vấn thành gom theo (MaHLV, NgayDay) rồi JOIN trực tiếp `LichSuCongTac`. Index `IX_LichSuCongTac_MaNV_DangMo` đã có ở cả hai cấu hình nên không phải thay đổi mới của KT-06. Giữ scalar `fn_XacDinhChiNhanhTaiNgay` cho tra cứu lẻ (DM-09).

| Lần chạy | Elapsed (ms) | CPU (ms) | Logical reads | Physical reads | Số dòng |
| ----- | ----- | ----- | ----- | ----- | ----- |
| Baseline \- 1 | 28 | 28 | 831 | 0 | 60 |
| Baseline \- 2 | 27 | 28 | 831 | 0 | 60 |
| Baseline \- 3 | 27 | 28 | 831 | 0 | 60 |
| Tối ưu \- 1 | 4 | 5 | 20 (18 \+ 2\) | 0 | 61 |
| Tối ưu \- 2 | 5 | 5 | 20 (18 \+ 2\) | 0 | 61 |
| Tối ưu \- 3 | 4 | 5 | 20 (18 \+ 2\) | 0 | 61 |

Ghi chú: số liệu đo ngày 27/12/2026 bằng `sqlcmd` với `SET STATISTICS IO ON; SET STATISTICS TIME ON` trên SQL Server 2022 container, warm buffer cache (physical reads = 0), 3 lần liên tiếp cho mỗi cấu hình; xem log đầy đủ tại `docs/log_kt06.md`.

**\- Actual Plan:** chưa xuất được ảnh Actual Execution Plan cho lần chạy lại 27/12/2026 qua `sqlcmd`. Hai ảnh dưới đây là ảnh Actual Plan cũ (tham khảo), **không phải** minh chứng của lần đo mới:

**\- Ảnh tham khảo cũ trước tối ưu:**

![][image1]

**\- Ảnh tham khảo cũ sau tối ưu:**

**![][image2]**

**\- Giải thích & đánh đổi:**  
\+ Đúng hơn: HLV 1 chuyển CN có hiệu lực 16/06/2026; baseline lấy `LichHenPT.MaCN` (chi nhánh hiện tại) nên gộp 81 buổi vào CN 2, cách mới dựa trên `LichSuCongTac` tại ngày dạy tách đúng 40 buổi ở CN 1 + 41 buổi ở CN 2 (60 dòng baseline, 61 dòng sau tối ưu); `HoaHongPT` khớp hoàn toàn (SoDongLech = 0).  
\+ Đọc ít hơn: nhờ filtered index và gom theo ngày rồi JOIN trực tiếp `LichSuCongTac`, logical reads giảm 831 \-\> 20 (18 ở `LichHenPT` + 2 ở `LichSuCongTac`; khoảng 41,6 lần), elapsed giảm từ 27–28 ms xuống 4–5 ms, CPU giảm từ 28 ms xuống 5 ms.  
\+ Đánh đổi: thêm 1 filtered index trên bảng lịch hẹn nên tốn thêm dung lượng và chi phí duy trì khi ghi các dòng Đã hoàn thành; số liệu đo trên bảng thật 84.000 dòng với dữ liệu đã nằm trong buffer cache (physical reads = 0), là số liệu môi trường demo không phải benchmark phần cứng độc lập.

# **CHƯƠNG 5\. CÀI ĐẶT ỨNG DỤNG DEMO**

## **5.1 Phạm vi demo và môi trường**

Ứng dụng web demo được xây dựng trên CSDL đã thiết kế và tối ưu ở Giai đoạn 2\. Ở phạm vi đã hoàn thiện, ứng dụng gọi trực tiếp stored procedure/hàm/truy vấn SQL Server để thực hiện thao tác tìm kiếm, thêm/sửa/xóa, thống kê; các phần nghiệp vụ chưa cài đặt được ghi rõ là đề xuất và chưa được tính là đã triển khai.

Phạm vi chức năng demo và trạng thái triển khai (27/12/2026):

\- \[V5\] Nhân sự & hoa hồng (đã có giao diện và API M1): tra cứu công tác tại ngày D, điều chuyển nhân viên, quản lý mức hoa hồng, tính/chốt/đối soát hoa hồng PT (DM-09..13, KT-06).

\- \[V4\] Hóa đơn & hội viên (API nghiệp vụ đã có trong `/api/m1`, giao diện thao tác chưa hoàn thiện): đăng ký hội viên, tạo gói đã mua, ghi điểm thưởng và xét nâng hạng, các job hết hạn và hàm tiện ích (DM-01, DM-03).

\- \[V1\] Check-in, \[V2\] Lịch hẹn PT và \[V3\] Báo cáo vận hành: bảng, index, partition `CheckIn` và trigger đã cài; các stored procedure/report nghiệp vụ tương ứng (DM-04..08, DM-14..15) mới ở mức đề xuất, chưa cài đặt. Nhóm giao diện **Hội viên và điểm thưởng**, **Vào phòng tập và lịch huấn luyện**, **Hóa đơn & Báo cáo** mới có metadata `/api/m2|m3|m4/_info`; router tương ứng trả HTTP 501, chưa có giao diện thao tác đầy đủ cho DM-01..08 và DM-14..15.

Môi trường triển khai: Web app (Node.js \+ Express \+ mssql, giao diện HTML/CSS/JS), kết nối SQL Server; cấu hình qua file .env. Ứng dụng đọc trực tiếp bảng thật `dbo.LichHenPT` (không còn bảng mock `LichHenPT_V5Bench`).

## **5.2 Chức năng demo và thủ tục/đối tượng CSDL được gọi**

\- Loại ứng dụng: Web app demo, chạy trên trình duyệt.

\- Công nghệ sử dụng: Node.js \+ Express (backend), mssql (kết nối SQL Server), dotenv (cấu hình); giao diện HTML/CSS/JavaScript thuần (không framework/build). CSDL: Microsoft SQL Server (FitLifeHub).

\- Kiến trúc: Client – Web API – Database. Trình duyệt gọi REST API (/api/...); Express nhận request và gọi thủ tục/hàm/truy vấn SQL Server; kết quả trả về JSON và hiển thị trên giao diện.

\- Hiện trạng API (27/12/2026): `/api/m1/*` thực thi trên CSDL thật cho nhóm M1/V5 (DM-09..13, KT-06) và các API nghiệp vụ M2 (đăng ký hội viên, tạo gói đã mua, ghi điểm, job hết hạn, các hàm tiện ích); `/api/m2`, `/api/m3`, `/api/m4` chỉ có `/_info` và trả HTTP 501 cho thao tác nghiệp vụ chưa gắn demo; `/api/entities` đọc dữ liệu thật theo cấu hình thực thể (Hội viên, Gói dịch vụ, Hóa đơn, Chi nhánh, Nhân viên, Lịch công tác, Hoa hồng, Kỳ hoa hồng).

\- Cấu trúc thư mục source code:

\- server.js: khởi động server, khai báo route tĩnh và API.

\- db.js: cấu hình/kết nối SQL Server (connection pool).

\- routes/: API theo nhóm chức năng nghiệp vụ (module1–module4, entities, \_utils).

\- public/: giao diện (index.html, style.css, app.js, js/).

\- .env.example: mẫu cấu hình môi trường.

\- Cấu hình kết nối CSDL: Thông số kết nối đặt trong .env (DB\_SERVER, DB\_PORT, DB\_NAME, DB\_USER, DB\_PASSWORD, PORT); ứng dụng đọc qua dotenv, không hard-code mật khẩu trong mã nguồn/báo cáo.

## **5.3 Kịch bản demo tiêu biểu và minh chứng**

| Mã | Kịch bản demo (thao tác) | KB / Vấn đề · Tần suất | Đối tượng CSDL được gọi |
| ----- | ----- | ----- | ----- |
| DM-01 | Đăng ký hội viên và mua gói đầu tiên (Thêm) | KB-01 / \[V1\],\[V4\] · \~40 hồ sơ/ngày, thấp | `usp_DangKy_HV`, `usp_Tao_GoiDaMua` (đã cài; API `/api/m1/dang-ky-hoi-vien`, `/api/m1/tao-goi-da-mua`) |
| DM-02 | Lập hóa đơn bán lẻ/mua gói (Thêm) | KB-02 / \[V3\],\[V4\] · \~500 HĐ/ngày, cao | `usp_ThanhToan_HoaDon` (đã cài trong `20_procs_sales.sql`) |
| DM-03 | Ghi điểm thưởng và xét nâng hạng (Cập nhật) | KB-03 / \[V4\] · \~250 lần/ngày, cao | `usp_Loyalty_GhiDiem` (đã cài; API `/api/m1/ghi-diem`) |
| DM-04 | Kiểm tra quyền vào cổng (Tìm kiếm) | KB-04 / \[V1\] · \>10.000 lượt/3h, cao | `sp_KiemTraQuyenVaoCong` (đề xuất, chưa cài); nền đã có `fn_CoGoiHieuLuc`, `fn_TienIchChoLoaiGoi` |
| DM-05 | Ghi nhận check-in/check-out (Thêm/Cập nhật) | KB-05 / \[V1\],\[V3\] · \>10.000 lượt/3h, cao | `sp_GhiNhanCheckInOut` (đề xuất, chưa cài); đã có bảng `CheckIn` + partition + `IX_Filtered_CheckIn_MaHV_DangMo` + trigger `trg_CheckIn_MotLuotMo` |
| DM-06 | Đặt lịch PT, chống trùng lịch (Thêm) | KB-06 / \[V2\] · \~480 lịch/ngày, cao | `sp_DatLichPT` (đề xuất, chưa cài); đã có bảng `LichHenPT` + các NCI |
| DM-07 | Hủy/đổi lịch PT (Cập nhật) | KB-07 / \[V2\] · 50–100 lần/ngày, trung bình | `sp_HuyDoiLichPT` (đề xuất, chưa cài) |
| DM-08 | Hoàn thành và đánh giá buổi PT (Cập nhật) | KB-07 / \[V2\],\[V5\] · 430–480 buổi/ngày, cao | `sp_HoanThanhDanhGiaPT` (đề xuất, chưa cài); đã có `DanhGiaHLV` + unique index `IX_DanhGiaHLV_MaLichHen` |
| DM-09 | Tra cứu chi nhánh công tác tại ngày D (Tìm kiếm) | KB-08 / \[V5\] · theo nhu cầu, thấp | `fn_XacDinhChiNhanhTaiNgay` (đã cài; app M1 tra cứu lịch sử công tác) |
| DM-10 | Điều chuyển nhân viên (Cập nhật) | KB-08 / \[V5\] · \~5 lần/tháng, thấp | `sp_DieuChuyenNhanVien` (đã cài; API `/api/m1/dieu-chuyen`) |
| DM-11 | Tính hoa hồng PT theo kỳ (Thống kê) | KB-09 / \[V5\] · 1 lần/tháng, thấp | `sp_TinhHoaHongPT` (đã cài; API `/api/m1/tinh-hoa-hong`) |
| DM-12 | Xóa kết quả hoa hồng kỳ chưa chốt (Xóa) | KB-09 / \[V5\] · khi cần tính lại, thấp | `DELETE dbo.HoaHongPT` (kỳ chưa chốt; trigger khóa kỳ đã chốt; API `/api/m1/hoa-hong`) |
| DM-13 | Chốt kỳ hoa hồng (Cập nhật) | KB-09 / \[V5\] · 1 lần/tháng, thấp | `sp_ChotKyHoaHong` (đã cài; API `/api/m1/chot-ky`) |
| DM-14 | Báo cáo doanh thu theo chi nhánh/kỳ (Thống kê) | KB-10 / \[V3\] · ngày/tháng, thấp | `sp_BaoCaoDoanhThu` (đề xuất, chưa cài) |
| DM-15 | Báo cáo tỷ lệ lấp đầy theo khung giờ (Thống kê) | KB-10 / \[V3\] · ngày/tháng, thấp | `sp_BaoCaoTyLeLapDay` (đề xuất, chưa cài) |

Ghi chú: Các dòng ghi "đề xuất, chưa cài" chưa có đối tượng CSDL/API tương ứng trong bộ script và ứng dụng hiện tại; không minh họa các dòng này như chức năng đã hoàn thành. DM-09..13 đã có giao diện/API M1; DM-01, DM-03 gọi được qua API `/api/m1` (chưa có giao diện thao tác đầy đủ); DM-02 có thủ tục `usp_ThanhToan_HoaDon` nhưng chưa gắn HTTP endpoint demo.

# **CHƯƠNG 6\. ĐÁNH GIÁ VÀ PHÂN CÔNG THỰC HIỆN GIAI ĐOẠN II**

## **6.1 Đánh giá cá nhân**

*Mỗi thành viên tự đánh giá phần việc thực tế ở GĐ2, có minh chứng commit/task/đầu ra cụ thể.*

### **Nguyễn Chí Tài \- MSSV: 24127529**

* **Phần việc chính đã làm ở GĐ2:**

* **Hỗ trợ/Đóng góp chung:**

* **Đầu ra cụ thể/minh chứng:**

* **Mức đóng góp ước lượng:**

### **Nguyễn Trương Ngọc Thảo \- MSSV: 24127543**

* **Phần việc chính đã làm ở GĐ2:**

* **Hỗ trợ/Đóng góp chung:**

* **Đầu ra cụ thể/minh chứng:**

* **Mức đóng góp ước lượng:**

### **Nguyễn Ngọc Thiên \- MSSV: 24127545**

* **Phần việc chính đã làm ở GĐ2:**

* **Hỗ trợ/Đóng góp chung:**

* **Đầu ra cụ thể/minh chứng:**

* **Mức đóng góp ước lượng:**

### **Đàng Thế Tony \- MSSV: 24127561**

* **Phần việc chính đã làm ở GĐ2:**

* **Hỗ trợ/Đóng góp chung:**

* **Đầu ra cụ thể/minh chứng:**

* **Mức đóng góp ước lượng:**

## **6.2 Đánh giá nhóm**

| Tiêu chí đánh giá | Mức độ hoàn thành | Nhận xét & Đánh giá chi tiết |
| ----- | ----- | ----- |
| Mức độ hoàn thành theo kế hoạch |  |  |
| Phối hợp và trao đổi |  |  |
| Chất lượng thiết kế mức vật lý |  |  |
| Chất lượng script/index/partition/SP/trigger |  |  |
| Chất lượng kiểm chứng trước/sau tối ưu |  |  |
| Chất lượng ứng dụng demo |  |  |
| Sử dụng công cụ quản lý tiến độ |  |  |
| Hạn chế & Kế hoạch cải tiến |  |  |

## **6.3 Phân công công việc Giai đoạn II**

| Công việc | Người thực hiện | Người review | Thời gian/Trạng thái | Đầu ra phụ trách | Minh chứng |
| ----- | ----- | ----- | ----- | ----- | ----- |
|  |  |  |  |  |  |
|  |  |  |  |  |  |
|  |  |  |  |  |  |
|  |  |  |  |  |  |

# **PHỤ LỤC**

## **Phụ lục A. Danh sách file/script nộp kèm**

| STT | File/thư mục | Mô tả | Ghi chú |
| :---: | ----- | ----- | ----- |
| 1 | `scripts/deploy_optimized.sql` | Deploy đầy đủ bản tối ưu: reset DB → schema → partition/index → functions/SP/triggers → seed | Dùng cho app demo và lần đo KT-06 |
| 2 | `scripts/deploy_baseline.sql` | Deploy đầy đủ bản baseline (không tạo index/partition tối ưu) + seed | Dùng làm mốc so sánh trước tối ưu |
| 3 | `scripts/01_schema/01_tables.sql`, `02_indexes.sql`, `03_partition_checkin.sql` | Schema Chương 2, index Chương 3.1, partition theo tháng cho `CheckIn` (Chương 3.2) | Không partition `LichHenPT` |
| 4 | `scripts/02_programmability/00_functions.sql`, `10_procs_membership.sql`, `20_procs_sales.sql`, `30_procs_facility.sql`, `90_triggers.sql` | Hàm, thủ tục nghiệp vụ và trigger đã cài đặt | `40_procs_checkin_report.sql` mới là khung placeholder; các thủ tục M3 chỉ nêu đề xuất |
| 5 | `scripts/03_seed/01_seed_catalog.sql` … `05_seed_roles_hr_pt.sql` | Sinh dữ liệu kiểm chứng: danh mục, hội viên, giao dịch, bulk `CheckIn`, nhân sự/lịch PT/đánh giá/hoa hồng | Bảng lớn ≥ 70.000 dòng (mục 4.1) |
| 6 | `scripts/04_tests/01_smoke_schema.sql`, `05_constraint_rb38.sql`, `10_test_membership.sql`, `20_test_sales.sql`, `30_test_facility.sql` | Script kiểm thử schema, ràng buộc RB và chức năng; `30_test_facility.sql` chứa KT-06 | Cả 5 script có nội dung và chạy PASS ngày 27/12/2026; `40_test_checkin_partition.sql` mới là placeholder |
| 7 | `app/` | Ứng dụng web demo Node.js + Express + mssql, giao diện HTML/CSS/JS | Phạm vi thực tế: M1/V5 UI + API M2 trong `/api/m1`; M2–M4 metadata/501 |
| 8 | `docs/log_kt06.md`, `docs/Kich_ban_demo_Chi_Tai.md` | Log số đo KT-06 và kịch bản demo | `plan_baseline.png`/`plan_optim.png` là ảnh tham khảo cũ |

## **Phụ lục B. Hướng dẫn chạy script và benchmark**

1. Khởi động SQL Server 2022 container: `docker compose up -d`; chờ container `healthy`.
2. Deploy baseline để đo mốc trước tối ưu: chạy `scripts/deploy_baseline.sql` bằng `sqlcmd` (reset DB + schema + seed đầy đủ).
3. Deploy bản tối ưu: chạy `scripts/deploy_optimized.sql` (reset DB + schema + partition/index + functions/SP/triggers + seed đầy đủ).
4. Chạy kiểm thử lần lượt `01_smoke_schema.sql`, `05_constraint_rb38.sql`, `10_test_membership.sql`, `20_test_sales.sql`, `30_test_facility.sql` bằng `sqlcmd -C -b -f 65001 -i <file>` (hiện chưa có test nội dung cho `40_test_checkin_partition.sql`).
5. Đo KT-06: chạy `scripts/04_tests/30_test_facility.sql` trên bản baseline và bản tối ưu với `SET STATISTICS IO ON; SET STATISTICS TIME ON`; ghi elapsed/CPU/logical reads/physical reads/số dòng và đối soát RB-21.
6. Chạy app demo: `cd app && npm install && npm start`, mở trình duyệt theo hướng dẫn trong `app/README.md`.

## **Phụ lục C. Minh chứng execution plan/thống kê/ảnh demo**

\- Số liệu đo KT-06 lần chạy lại 27/12/2026 và trích log `STATISTICS IO/TIME`: mục 4.3 và `docs/log_kt06.md`.

\- Kiểm tra `COUNT(*)`, phân phối dữ liệu và 11/11 FK mồ côi = 0: mục 4.1, kết quả trong log chạy `30_test_facility.sql`.

\- Ảnh Actual Execution Plan hiện có (`docs/plan_baseline.png`, `docs/plan_optim.png`) là ảnh cũ dùng để tham khảo; lần đo lại 27/12/2026 chưa xuất lại ảnh Actual Plan nên không dùng ảnh cũ làm minh chứng cho số đo mới.

\- Minh chứng ứng dụng demo: ảnh màn hình/board quản lý tiến độ và đánh giá cá nhân do từng thành viên bổ sung ở Chương 6.

## **Phụ lục D. Tài liệu tham khảo**

1. Đề đồ án Cơ sở dữ liệu nâng cao – Hệ thống FitLife Hub, mã 2627.ADB.01.

2. Báo cáo Giai đoạn 1 – Nhóm 1\.

3. \<Tài liệu DBMS/tài liệu tham khảo khác...\>

[image1]: <data:image/png;base64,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>

[image2]: <data:image/png;base64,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>