USE master;
GO
IF DB_ID(N'FitLifeHub') IS NOT NULL
BEGIN
    PRINT N'CANH BAO: dang xoa database FitLifeHub (moi du lieu se mat).';
    ALTER DATABASE FitLifeHub SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE FitLifeHub;
    PRINT N'Da xoa FitLifeHub. Chay 01_setup_and_tables.sql de tao lai.';
END;
ELSE
    PRINT N'Khong tim thay FitLifeHub; khong co gi de xoa.';
GO
