# FitLife Hub (GĐ2)

## Mục tiêu & deadline
- **Deadline nộp:** 23:00 ngày 27/12.
- **Nhóm:** 4 người.
- **Phạm vi cần xong:** script DB (schema) + stored procedure/function/trigger + index/partition + dữ liệu + ứng dụng gọi proc.

## Hiện trạng nhanh
- Đã có khung schema + seed danh mục (đã copy vào cấu trúc mới): `scripts/01_schema/01_tables.sql`, `scripts/03_seed/01_seed_catalog.sql`.
- Script cũ còn giữ để tham chiếu: `scripts/01_setup_and_tables.sql`, `scripts/03_data.sql`, `scripts/02_procs_triggers_fns.sql` (trống).
- Còn cần làm: hoàn thiện proc/function/trigger, partition `CheckIn`, index, data lớn, `app/`.
- Lưu ý: repo đang có thay đổi/xóa file dở (`git status`) — chốt lại trước khi chia việc.

## Cấu trúc thư mục đề xuất (để 4 người làm song song, ít conflict)
Tách theo **module/owner** (tránh 1 file lớn nhiều người cùng sửa):

```text
scripts/
  00_reset_db.sql

  01_schema/
    01_tables.sql                  # NGUỒN SỰ THẬT: bảng + PK/FK/CHECK/DEFAULT (1 người sở hữu)
    02_indexes.sql                 # index hiệu năng (làm sau khi query/proc chốt)
    03_partition_checkin.sql       # partition function/scheme + bảng CheckIn

  02_programmability/
    00_functions.sql               # hàm dùng chung
    10_procs_membership.sql        # OWNER: Thien (HoiVien/Hang/GoiDaMua/LichSuDiem...)
    20_procs_sales.sql             # OWNER: Thao (HoaDon/ChiTiet/ChiTietHoaDonGoi...)
    30_procs_facility.sql          # OWNER: Tai  (ChiNhanh/NhanVien/TienIch/master...)
    40_procs_checkin_report.sql    # OWNER: Tony (CheckIn + truy vấn báo cáo/partition)
    90_triggers.sql                # trigger (tách thêm 91_*.sql nếu nhiều)

  03_seed/
    01_seed_catalog.sql            # HangThanhVien, GoiDichVu, TienIch
    02_seed_master.sql             # ChiNhanh, NhanVien, HoiVien, LichSuHang
    03_seed_transactions.sql       # HoaDon -> ChiTiet -> CTHDGoi -> GoiDaMua -> LichSuDiem
    04_seed_checkin_bulk.sql       # 300k-500k dòng CheckIn (chia batch)

  04_tests/
    01_smoke_schema.sql
    10_test_membership.sql
    20_test_sales.sql
    30_test_facility.sql
    40_test_checkin_partition.sql

  deploy.sql                       # chạy đúng thứ tự (sqlcmd :r)
  deploy_seed.sql                  # chỉ chạy seed/data
```

> Ghi chú: có thể giữ tên file cũ để chạy ngay, nhưng nên chuyển dần sang cấu trúc trên. `deploy.sql` là entrypoint duy nhất để tránh "mỗi người chạy một kiểu".

## Quy tắc phối hợp (quan trọng)
- **1 file = 1 owner** (ghi `-- OWNER: <ten>` ở đầu file). Người khác không sửa trực tiếp.
- **Đóng băng schema sớm:** chỉ Schema Owner sửa `01_tables.sql`; đổi cột/bảng phải báo trước (ảnh hưởng proc/seed/app).
- **Chốt contract trước khi code proc:** tên proc, tham số, kiểu dữ liệu, giá trị trả về/mã lỗi, quy ước tên bảng/cột.
- **Không sửa file người khác để "chạy tạm"**. Cần stub thì đặt trong file của mình và ghi rõ trong contract.
- **Mỗi module có test riêng** (`scripts/04_tests/10_*.sql`) tự tạo/cleanup dữ liệu trong phạm vi test.
- **Quy ước tên object:** `sp_mem_*`, `sp_sales_*`, `sp_fac_*`, `sp_rpt_*`, `trg_*`, `fn_*`, `ix_<table>_<col>`.
- **Git:** mỗi người 1 nhánh (`feat/...`), PR nhỏ; chỉ Integrator merge và xử lý conflict ở `deploy.sql`. Không commit `.env`/file rác.

## Thứ tự ưu tiên (đến 23:00 27/12)

### P0 — Chốt nền (ngay, 25/12)
- Chốt schema + contract (proc/tham số/luồng nghiệp vụ). Chỉ định **1 Integrator** giữ `deploy.sql` + schema.
- Chốt thiết kế `CheckIn` + partition scheme (tạo trước khi sinh data lớn).
- Dọn entrypoint chạy: có `deploy.sql` chạy được trên DB sạch.

### P1 — Code song song (25/12 -> 26/12 trưa)
- Thien: function/proc/trigger module membership (gói, điểm, hội viên).
- Thao: proc bán hàng/hóa đơn/chi tiết + seed giao dịch tối thiểu.
- Tai: schema/proc master (CN/NV/Tiện ích) + dữ liệu master.
- Tony: `CheckIn` partition + proc ghi nhận check-in + query báo cáo demo partition.
- **Mốc:** chạy `deploy.sql` trên DB sạch không lỗi.

### P2 — Data + index + demo partition (26/12 trưa -> 26/12 tối)
- Sinh dữ liệu đạt yêu cầu (>=70k dòng; `CheckIn` 300k-500k, rải đều theo thời gian để thấy partition).
- Tạo index bám theo truy vấn/proc thật; có query so sánh trước/sau (nếu cần báo cáo).
- Có query demo partition elimination (lọc theo cột partition).

### P3 — Ổn định + app + đóng gói (26/12 tối -> 27/12 23:00)
- Ưu tiên **app gọi được các proc luồng chính** (phục vụ chấm điểm/demo).
- Script chạy sạch từ đầu đến cuối; test smoke PASS.
- Đóng gói: README cách chạy, script, data/seed, kịch bản demo.

> Nguyên tắc cắt phạm vi khi gấp: (1) schema chạy được -> (2) proc cho luồng chính -> (3) app gọi được proc -> (4) index/partition có demo tối thiểu.

## Cách chạy nhanh (Docker, local)

```bash
cp .env.example .env   # chỉnh MSSQL_SA_PASSWORD nếu cần
docker compose up -d

# Hiện tại (script rời)
docker compose exec mssql /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -i /scripts/00_reset_db.sql
docker compose exec mssql /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -i /scripts/01_setup_and_tables.sql
docker compose exec mssql /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -i /scripts/03_data.sql

# Mục tiêu (sau khi tách file)
# docker compose exec mssql /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -i /scripts/deploy.sql
```

## Ghi chú kỹ thuật
- SQL Server 2022 (Docker), collation `Vietnamese_CI_AS` (xem `docker-compose.yml`).
- Bảng `CheckIn` cần gắn partition scheme ngay từ lúc tạo bảng (tránh phải tạo lại khi đã có data lớn).
- Seed danh mục hiện có: 3 hạng + 12 gói (Gym/Yoga/Spa/PT). Dữ liệu bulk/benchmark đặt riêng theo cấu trúc `scripts/03_seed/`.
