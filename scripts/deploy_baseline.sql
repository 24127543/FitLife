/*
  FitLife Hub - DEPLOY BASELINE (NO physical optimizations)
  Mục đích: tạo CSDL ở trạng thái CHƯA tối ưu để đo hiệu suất.
  - KHÔNG chạy 02_indexes.sql (không tạo NCI/filtered index tối ưu)
  - KHÔNG chạy 03_partition_checkin.sql (CheckIn/LichHenPT ở dạng bảng thường, không partition)
  - Vẫn tạo đầy đủ bảng/PK/FK/UQ/CK/DF theo Chương 2, procs/functions/triggers, seed.

  Chạy:
    docker compose exec -w /scripts mssql /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -i deploy_baseline.sql
*/
:on error exit

PRINT N'== [0] RESET DB ==';
:r 00_reset_db.sql

PRINT N'== [1] SCHEMA (BASELINE - no partition/index optimizations) ==';
:r 01_schema/01_tables.sql
-- BỎ QUA: 01_schema/03_partition_checkin.sql (partition optimization)
-- BỎ QUA: 01_schema/02_indexes.sql (index optimization)

PRINT N'== [2] PROGRAMMABILITY ==';
:r 02_programmability/00_functions.sql
:r 02_programmability/10_procs_membership.sql
:r 02_programmability/20_procs_sales.sql
:r 02_programmability/30_procs_facility.sql
:r 02_programmability/40_procs_checkin_report.sql
:r 02_programmability/90_triggers.sql

PRINT N'== [3] SEED (optional but recommended) ==';
:r 03_seed/01_seed_catalog.sql
:r 03_seed/02_seed_master.sql
:r 03_seed/03_seed_transactions.sql
-- Bulk checkin chay rieng khi can (ton thoi gian):
-- :r 03_seed/04_seed_checkin_bulk.sql
-- :r 03_seed/05_seed_facility_v5.sql -- mock V5, bỏ qua

PRINT N'== DEPLOY BASELINE DONE ==';
GO
