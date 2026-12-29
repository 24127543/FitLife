# FitLife Hub (GĐ2)

## 1) Yêu cầu môi trường

- Docker + Docker Compose (chạy SQL Server 2022)
- Node.js >= 18 (chạy web app demo và loader dự phòng `load_mssql.js`)
- Python >= 3.12 (chạy `generate.py` / `verify.py` / `load.py`; cần `pyodbc` + `ODBC Driver 18 for SQL Server` cho `load.py`, có thể cài qua `uv sync` hoặc `pip install pyodbc`) (Nếu đã có Node.js rồi thì có thể bỏ qua `pyodbc` + `ODBC`)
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

## 3) Setup Database (SQL Server + dataset 18 tháng)

> **Cảnh báo:** quy trình dưới đây **xóa sạch database `FitLifeHub`** (`00_reset_db.sql` → `DROP DATABASE`) rồi tạo lại từ đầu. Chỉ chạy khi không cần giữ dữ liệu cũ.
> Các script seed `03_seed/01..07` cũ **đã bị xóa**; toàn bộ dữ liệu hiện được sinh và nạp từ bộ `scripts/03_seed/fitlife_seed_18m/` (18 tháng: `01/07/2025 – 29/12/2026`).

### Cách A — Setup trọn gói với `seed_18m.sh` (Khuyến nghị)

Một lệnh làm đủ 4 bước: sinh CSV → kiểm định bằng SQLite → `docker compose up -d mssql` + reset/deploy schema & programmability → nạp CSV, chốt kỳ hoa hồng, chạy proc tổng hợp và `sp_updatestats`.

```bash
chmod +x seed_18m.sh
./seed_18m.sh --scale 0.05                 # Bản 5% optimized (~275k CheckIn), test nhanh
./seed_18m.sh                              # Bản full 18 tháng optimized (~5,5M CheckIn, ~340MB CSV)
./seed_18m.sh --mode baseline --scale 0.05 # Bản 5% baseline (chưa có partition/index, để đo hiệu năng)
```

Tùy chọn chính (xem thêm `./seed_18m.sh --help`):

| Tùy chọn | Mặc định | Ý nghĩa |
|---|---|---|
| `--mode <optimized\|baseline>` | `optimized` | `optimized` chạy thêm `03_partition_checkin.sql` + `02_indexes.sql`; `baseline` bỏ qua 2 file này |
| `--scale <số>` | `1.0` | Tỷ lệ dữ liệu; `1.0` → ~5,5 triệu `CheckIn`, `0.05` → ~275k |
| `--as-of <datetime>` | `2026-12-29T18:30:00` | Mốc "hiện tại" dùng cho sinh và kiểm định dữ liệu |
| `--out <thư mục>` | `.../out` (scale 1) hoặc `.../small` | Thư mục xuất CSV |
| `--only-csv` | tắt | Chỉ sinh CSV + `verify.py`, không chạm SQL Server |
| `--skip-generate` | tắt | Bỏ qua `generate.py`, dùng CSV sẵn có để verify và nạp |

Script tự chọn loader: dùng `load.py` nếu Python có `pyodbc` + `ODBC Driver 18 for SQL Server`, ngược lại chuyển sang `load_mssql.js` (qua `app/node_modules/mssql`, không cần cài ODBC Driver).

### Cách B — Deploy khung trước, tự nạp CSV sau

`deploy_optimized.sql` / `deploy_baseline.sql` **chỉ reset DB + tạo bảng, function, procedure, trigger** (chưa có dữ liệu):

```bash
docker compose up -d mssql
docker compose exec -w /scripts mssql /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -I -b -i deploy_optimized.sql
# hoặc đổi thành: -i deploy_baseline.sql
```

Sau đó sinh, kiểm định và nạp CSV thủ công (cần Python 3.12 + `pyodbc` + ODBC Driver 18):

```bash
cd scripts/03_seed/fitlife_seed_18m

python3 generate.py --scale 0.05 --out small   # hoặc bỏ --scale để ra out/ (~5,5M CheckIn)
python3 verify.py small 2026-12-29T18:30:00    # phải PASS trước khi nạp; dùng cùng mốc --as-of

export MSSQL_PWD="${MSSQL_SA_PASSWORD:-SqlLab_2026!Dev}"
python3 load.py small                           # hoặc: python3 load.py out
```

> Nếu đổi mốc "hiện tại", truyền **cùng giá trị** cho `--as-of` ở `generate.py` và tham số thứ 2 của `verify.py` (ví dụ `2027-01-05T18:30:00`).

`load.py` kiểm tra DB đang trống, bật/tắt `SET IDENTITY_INSERT` đúng bảng, chuyển `MaThietBi` sang dạng `TB00001`, chốt các kỳ `KyHoaHong` trước `--close-before` (mặc định `2026-06-01`) rồi chạy `usp_TongHop_DoanhThu` và `usp_Job_TongHopLapDay`. Sau khi nạp xong nên chạy `EXEC sp_updatestats;` trước khi benchmark (bước này `seed_18m.sh` đã làm tự động).

### Kiểm tra nhanh DB sau khi setup

```bash
docker compose exec -T mssql /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -d FitLifeHub \
  -Q "SET NOCOUNT ON; SELECT COUNT(*) AS SoBang FROM sys.tables; SELECT COUNT(*) AS SoCheckIn FROM dbo.CheckIn; SELECT COUNT(*) AS SoHoiVien FROM dbo.HoiVien;"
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

## 5) Cấu trúc project (hiện tại)

```text
FitLife/
├── seed_18m.sh                    # 1 lệnh setup trọn gói: sinh CSV → verify → deploy DB → nạp data
├── docker-compose.yml             # SQL Server 2022, mount ./scripts:/scripts:ro
├── .env / .env.example            # MSSQL_SA_PASSWORD, MSSQL_PORT (cho Docker/DB)
├── pyproject.toml, uv.lock, .python-version  # Python >= 3.12 + pyodbc
├── docs/                          # tài liệu thiết kế / benchmark
├── scripts/
│   ├── 00_reset_db.sql            # DROP database FitLifeHub (được 2 file deploy gọi)
│   ├── deploy_optimized.sql       # reset + schema (partition/index) + programmability
│   ├── deploy_baseline.sql        # reset + schema (không partition/index) + programmability
│   ├── 01_schema/
│   │   ├── 01_tables.sql          # schema Chương 2 (PK/FK/CHECK/DEFAULT, 30 bảng)
│   │   ├── 02_indexes.sql         # index tối ưu (chỉ optimized)
│   │   └── 03_partition_checkin.sql # partition CheckIn theo tháng (chỉ optimized)
│   ├── 02_programmability/
│   │   ├── 00_functions.sql
│   │   ├── 10_procs_membership.sql
│   │   ├── 20_procs_sales.sql
│   │   ├── 30_procs_facility.sql
│   │   ├── 40_procs_checkin_report.sql
│   │   └── 90_triggers.sql
│   ├── 03_seed/
│   │   └── fitlife_seed_18m/      # dataset 18 tháng, thay thế hoàn toàn seed 01..07 cũ
│   │       ├── generate.py        # sinh CSV (--scale, --as-of, --out)
│   │       ├── verify.py          # kiểm định độc lập trên SQLite
│   │       ├── load.py            # nạp CSV qua pyodbc + ODBC Driver 18
│   │       ├── load_mssql.js      # loader dự phòng qua app/node_modules/mssql
│   │       ├── README.txt         # ghi chú/giản lược về dataset
│   │       └── out/, small/       # CSV sinh ra (full ~340MB / bản --scale 0.05)
│   └── 04_tests/                  # smoke test, kiểm thử ràng buộc & benchmark SQL
│       ├── 01_smoke_schema.sql
│       ├── 05_constraint_rb38.sql
│       ├── 10_test_membership.sql
│       ├── 20_test_sales.sql
│       ├── 30_test_facility.sql
│       └── 40_test_checkin_partition.sql
└── app/                           # web app demo (Module 1)
    ├── .env / .env.example
    ├── package.json, server.js, db.js
    ├── routes/                    # module1..4.js, entities.js, _utils.js
    └── public/                    # index.html, app.js, style.css, js/, plans/
```

## 6) Ghi chú

- `deploy_baseline.sql` và `deploy_optimized.sql` **chỉ tạo khung DB** (chạy nhanh); còn `seed_18m.sh` sẽ DROP DB + deploy + sinh/nạp lại toàn bộ dataset 18 tháng nên chạy khá lâu, đặc biệt ở `--scale 1.0`.
- Nếu chỉ muốn demo nhanh sau khi đã nạp xong: không cần chạy lại script, chỉ cần `docker compose up -d` và `cd app && npm start`.
- `LichSuDiem`, `LichSuHang`, `DiemTichLuy` và `GiamGia` theo hạng hội viên (RB-48) được `generate.py` tính trực tiếp theo mốc `--as-of` và `verify.py` kiểm định; `load.py` bổ sung tổng hợp qua `usp_TongHop_DoanhThu` / `usp_Job_TongHopLapDay`. Các giản lược của dữ liệu giả lập xem trong `scripts/03_seed/fitlife_seed_18m/README.txt`.
- `BOOKING_TABLE` trong `app/.env` đặt là `LichHenPT` (giá trị mặc định và duy nhất được whitelist). Bảng mock cũ `LichHenPT_V5Bench` đã được bỏ khỏi schema/deploy; app dùng trực tiếp bảng thật `dbo.LichHenPT`.
