/* Chi chay seed/data (sqlcmd mode). Chay tu thu muc scripts/. */
:on error exit

:r 03_seed/01_seed_catalog.sql
:r 03_seed/02_seed_master.sql
:r 03_seed/03_seed_transactions.sql
-- :r 03_seed/04_seed_checkin_bulk.sql
-- :r 03_seed/05_seed_facility_v5.sql -- mock/benchmark V5 (04_facility_v5_tables.sql xem như không tồn tại)
GO
