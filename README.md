# FitLife Hub (GĐ2)

## 1) Yêu cầu môi trường

- Docker + Docker Compose (chạy SQL Server 2022)
- Node.js >= 18 (chạy web app demo)
- `sqlcmd` không cần cài local (đã dùng `sqlcmd` bên trong container MSSQL)

## 2) Chuẩn bị biến môi trường

### 2.1. Biến môi trường cho Docker/DB (repo root)

```bash
cp .env.example .env
```

Mặc định trong `.env`:

```env
MSSQL_SA_PASSWORD=SqlLab_2026!Dev
MSSQL_PORT=1433
```

> Nếu đổi password/port, nhớ dùng đúng giá trị đó ở các lệnh deploy bên dưới.

### 2.2. Biến môi trường cho web app

```bash
cp app/.env.example app/.env
```

Chỉnh `app/.env` cho khớp DB:

```env
PORT=3000
DB_SERVER=localhost
DB_PORT=1433
DB_NAME=FitLifeHub
DB_USER=sa
DB_PASSWORD=SqlLab_2026!Dev

# Bảng lịch hẹn dùng cho demo (schema chuẩn Chương 2)
BOOKING_TABLE=LichHenPT
```

## 3) Chạy Database (SQL Server + deploy script)

### Bước 1: Khởi động SQL Server

```bash
docker compose up -d
```

Kiểm tra container:

```bash
docker compose ps
```

Chờ MSSQL ở trạng thái `healthy`.

### Bước 2: Chọn 1 trong 2 chế độ deploy

> Chạy từ thư mục gốc repo. Cả 2 lệnh đều sẽ **reset DB + tạo lại schema + nạp lại toàn bộ dữ liệu**.

#### Cách A — Baseline (chưa tối ưu, dùng để đo baseline)

```bash
docker compose exec -w /scripts mssql /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -i deploy_baseline.sql
```

#### Cách B — Optimized (đã tối ưu, sẵn sàng chạy app demo)

```bash
docker compose exec -w /scripts mssql /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -i deploy_optimized.sql
```

### Bước 3: Kiểm tra nhanh DB đã có dữ liệu

```bash
docker compose exec -T mssql /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -d FitLifeHub \
  -Q "SET NOCOUNT ON; SELECT COUNT(*) AS SoBang FROM sys.tables; SELECT TOP 5 name FROM sys.tables ORDER BY name;"
```

## 4) Chạy Web App (demo)

### Bước 1: Cài dependency

```bash
cd app
npm install
```

### Bước 2: Chạy app

```bash
npm start
```

Hoặc chạy dev mode (auto-reload):

```bash
npm run dev
```

### Bước 3: Mở trình duyệt

- App: http://localhost:3000
- Health check API: http://localhost:3000/api/health

Nếu `api/health` trả về `ok: true` là app đã kết nối DB thành công.

## 5) Cấu trúc scripts (hiện tại)

```text
scripts/
  00_reset_db.sql                 # reset DB (được 2 file deploy gọi)
  deploy_baseline.sql              # deploy baseline (chưa tối ưu) + seed đầy đủ
  deploy_optimized.sql             # deploy optimized (partition/index) + seed đầy đủ
  01_schema/
    01_tables.sql                  # schema Chương 2 (PK/FK/CHECK/DEFAULT)
    03_partition_checkin.sql       # partition theo tháng cho CheckIn (không partition LichHenPT)
    02_indexes.sql                 # index optimization
  02_programmability/
    00_functions.sql
    10_procs_membership.sql
    20_procs_sales.sql
    30_procs_facility.sql
    40_procs_checkin_report.sql
    90_triggers.sql
  03_seed/
    01_seed_catalog.sql            # HangThanhVien, GoiDichVu
    02_seed_master.sql             # HoiVien, LichSuHang
    03_seed_transactions.sql       # giao dịch/hóa đơn/gói đã mua/điểm/...
    04_seed_checkin_bulk.sql       # bulk CheckIn 300k-500k dòng
    05_seed_roles_hr_pt.sql        # role HR + lịch PT + đánh giá + hoa hồng
```

## 6) Ghi chú

- `deploy_baseline.sql` và `deploy_optimized.sql` đều tự nạp lại dữ liệu (bao gồm bulk `CheckIn`), nên chạy khá lâu.
- Nếu chỉ muốn demo nhanh sau khi đã deploy optimized: không cần chạy lại script, chỉ cần `docker compose up -d` và `cd app && npm start`.
- `BOOKING_TABLE` trong `app/.env` đặt là `LichHenPT` (giá trị mặc định và duy nhất được whitelist). Bảng mock cũ `LichHenPT_V5Bench` đã được bỏ khỏi schema/deploy; app dùng trực tiếp bảng thật `dbo.LichHenPT`.
