## Me
create one file for disable and one enable scripts for 01_create_tables.sql constraints

## AI Assistant

< llm-snippet-file>disable_constraints_01_create_tables.sql</llm-snippet-file>``` sql
-- ETL: DISABLE the constraints and the nonclustered indexes of the tables created by 01_create_tables.sql before they are loaded.
--   * foreign keys and check constraints of the tables -> NOCHECK (the load is not slowed down by them and the order of
--     the inserts does not matter; they are validated again by enable_constraints_01_create_tables.sql)
--   * every nonclustered rowstore index -> DISABLE (it is then not maintained during the load and is rebuilt afterwards by
--     create_nonclustered_indexes_01_create_tables.sql)
-- The clustered indexes (primary keys) stay. Works on whatever exists: tables without such objects are skipped.
USE BookstoreDW;
GO

SET NOCOUNT ON;
DECLARE @sql NVARCHAR(MAX) = N'';

-- Disable all foreign key and check constraints for the target tables
SELECT @sql += N'ALTER TABLE ' + QUOTENAME(SCHEMA_NAME(o.schema_id)) + N'.' + QUOTENAME(o.name) + N' NOCHECK CONSTRAINT ALL;' + CHAR(10)
FROM sys.objects AS o
WHERE o.type = 'U'
  AND SCHEMA_NAME(o.schema_id) = 'dbo'
  AND o.name IN (N'person', N'location', N'machine', N'ingredient', N'date', N'time', N'usage');

-- Disable all nonclustered rowstore indexes on the target tables
SELECT @sql += N'ALTER INDEX ' + QUOTENAME(i.name) + N' ON ' + QUOTENAME(SCHEMA_NAME(o.schema_id)) + N'.' + QUOTENAME(o.name) + N' DISABLE;' + CHAR(10)
FROM sys.indexes AS i
JOIN sys.objects AS o ON o.object_id = i.object_id
WHERE o.type = 'U'
  AND SCHEMA_NAME(o.schema_id) = 'dbo'
  AND o.name IN (N'person', N'location', N'machine', N'ingredient', N'date', N'time', N'usage')
  AND i.type = 2               -- nonclustered index
  AND i.is_primary_key = 0
  AND i.is_unique_constraint = 0
  AND i.is_disabled = 0;

EXEC (@sql);
GO
```

< llm-snippet-file>enable_constraints_01_create_tables.sql</llm-snippet-file>``` sql
-- ETL: ENABLE the constraints of the tables created by 01_create_tables.sql again and validate the loaded rows.
-- WITH CHECK makes the constraints trusted (the optimizer can rely on them). Counterpart: disable_constraints_01_create_tables.sql.
-- Run it after the keys / foreign keys are created (if any) and the indexes are rebuilt.
USE BookstoreDW;
GO

SET NOCOUNT ON;
DECLARE @sql NVARCHAR(MAX) = N'';

SELECT @sql += N'ALTER TABLE ' + QUOTENAME(SCHEMA_NAME(o.schema_id)) + N'.' + QUOTENAME(o.name) + N' WITH CHECK CHECK CONSTRAINT ALL;' + CHAR(10)
FROM sys.objects AS o
WHERE o.type = 'U'
  AND SCHEMA_NAME(o.schema_id) = 'dbo'
  AND o.name IN (N'person', N'location', N'machine', N'ingredient', N'date', N'time', N'usage');

EXEC (@sql);
GO
```

