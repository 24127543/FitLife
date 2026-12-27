/*
  FitLife Hub - DEPLOY ENTRYPOINT (sqlcmd mode)
  Chay:
    docker compose exec -w /scripts mssql /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -i deploy.sql

  LUU Y:
  - Chay bang sqlcmd (ho tro :r). Chay tu thu muc scripts/ (working dir = scripts).
  - Thu tu nay la "nguon su that" khi tich hop.
*/
:on error exit

PRINT N'== [0] RESET DB ==';
:r 00_reset_db.sql

PRINT N'== [1] SCHEMA (OPTIMIZED - partition + indexes) ==';
:r 01_schema/01_tables.sql
:r 01_schema/03_partition_checkin.sql
-- :r 01_schema/04_facility_v5_tables.sql -- mock/benchmark (Tài); xem như không tồn tại, bỏ khỏi deploy chuẩn Chương 2
:r 01_schema/02_indexes.sql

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
:r 03_seed/05_seed_facility_v5.sql

PRINT N'== DEPLOY DONE ==';
GO