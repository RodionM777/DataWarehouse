-- ETL: ENABLE the constraints of the tables created by 01_create_tables.sql again and validate the loaded rows.
-- WITH CHECK makes the constraints trusted (the optimizer can rely on them). Counterpart: disable_constraints_01_create_tables.sql.
-- Run it after the keys / foreign keys are created (if any) and the indexes are rebuilt.
SET NOCOUNT ON;
DECLARE @sql NVARCHAR(MAX) = N'';

SELECT @sql += N'ALTER TABLE ' + QUOTENAME(SCHEMA_NAME(o.schema_id)) + N'.' + QUOTENAME(o.name) + N' WITH CHECK CHECK CONSTRAINT ALL;' + CHAR(10)
FROM sys.objects AS o
WHERE o.type = 'U'
  AND SCHEMA_NAME(o.schema_id) = 'dbo'
  AND o.name IN (N'person', N'location', N'machine', N'ingredient', N'date', N'time', N'usage');

EXEC (@sql);
GO