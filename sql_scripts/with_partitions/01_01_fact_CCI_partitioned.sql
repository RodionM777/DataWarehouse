-- Partitioned variant: creates MACHINE_USAGE's CCI on PS_MACHINE_USAGE_UseDate before loading; without_partitions uses an unpartitioned CCI.
USE Laundry;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.usage')
      AND name = N'CCI_MACHINE_USAGE'
)
BEGIN
    CREATE CLUSTERED COLUMNSTORE INDEX CCI_MACHINE_USAGE
        ON dbo.usage
        ON PS_MACHINE_USAGE_UseDate (usage_date);
END;
GO
