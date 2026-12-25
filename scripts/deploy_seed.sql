/* Chi chay seed/data (sqlcmd mode). Chay tu thu muc scripts/. */
:on error exit

:r 03_seed/01_seed_catalog.sql
:r 03_seed/02_seed_master.sql
:r 03_seed/03_seed_transactions.sql
-- :r 03_seed/04_seed_checkin_bulk.sql
GO
