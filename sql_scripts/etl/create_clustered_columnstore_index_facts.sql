-- ETL: clustered columnstore index of the fact table BOOK_SALE (CCI_BOOK_SALE) and the primary key of AUTHORSHIP.
-- Idempotent. Created AFTER the load when it does not exist (a columnstore built over loaded data gets full, ordered row groups);
-- when it already exists the rows loaded in the meantime are compressed (REORGANIZE ... COMPRESS_ALL_ROW_GROUPS) instead.
-- The layout of the warehouse is detected:
--   * BOOK_SALE has the partitioning column SaleDate and the partition scheme PS_BOOK_SALE_SaleDate exists
--       -> CREATE CLUSTERED COLUMNSTORE INDEX ... ORDER (SaleDate) ON PS_BOOK_SALE_SaleDate (SaleDate)   (partitioned by sale date)
--   * otherwise -> CREATE CLUSTERED COLUMNSTORE INDEX ... ORDER (Id_SaleDate)                            (ORDER needs SQL Server 2022+)
USE Laundry;
GO

SET NOCOUNT ON;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.usage') AND name = N'CCI_MACHINE_USAGE')
BEGIN
    IF COL_LENGTH('dbo.usage', 'usage_date') IS NOT NULL AND EXISTS (SELECT 1 FROM sys.partition_schemes WHERE name = N'PS_MACHINE_USAGE_UseDate')
        EXEC (N'CREATE CLUSTERED COLUMNSTORE INDEX CCI_MACHINE_USAGE ON dbo.usage ORDER (usage_date) ON PS_MACHINE_USAGE_UseDate (usage_date);');
    ELSE
        EXEC (N'CREATE CLUSTERED COLUMNSTORE INDEX CCI_MACHINE_USAGE ON dbo.usage ORDER (date_id);');
END
ELSE
    ALTER INDEX CCI_MACHINE_USAGE ON dbo.usage REORGANIZE WITH (COMPRESS_ALL_ROW_GROUPS = ON);

