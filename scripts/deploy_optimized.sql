/*
  FitLife Hub - APPLY OPTIMIZATIONS (sau baseline)
  Mục đích: áp dụng tối ưu mức vật lý (partition + indexes) lên DB hiện có để đo hiệu suất sau tối ưu.
  - Chạy 03_partition_checkin.sql: tạo PF/PS và rebuild CheckIn, LichHenPT thành partitioned (DROP+CREATE các bảng này)
  - Chạy 02_indexes.sql: tạo NCI/filtered indexes theo Chương 3.1

  CẢNH BÁO: 03_partition_checkin.sql sẽ DROP + CREATE lại dbo.CheckIn, dbo.LichHenPT (và dbo.DanhGiaHLV nếu cần)
  => chạy sau khi đã đo baseline; nếu cần giữ dữ liệu, nạp lại dữ liệu sau bước này.

  Chạy:
    docker compose exec -w /scripts mssql /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -i deploy_optimized.sql
*/
:on error exit

PRINT N'== [OPT 1] PARTITION (CheckIn, LichHenPT) ==';
:r 01_schema/03_partition_checkin.sql

PRINT N'== [OPT 2] INDEXES ==';
:r 01_schema/02_indexes.sql

PRINT N'== APPLY OPTIMIZATIONS DONE ==';
GO
