-- ETL: removes ALL temporary objects of the ETL from Laundry: every table and every function whose name starts with "temp_".
--
-- Why a separate script: most load scripts drop their own temporary tables at their end. Two groups of temporary tables are shared
-- between scripts and so no single load script can drop them:
-- The tables of any step that was interrupted by an error are removed here too.
--
-- 02_etl.py runs this script as the last step; with --keep_temporary_tables it does not (and tells the other scripts to keep theirs).
-- It never touches any table without the prefix temp_. The warehouse tables are not modified.
USE Laundry;
GO

SET NOCOUNT ON;

DECLARE @sql NVARCHAR(MAX) = N'', @n INT;

SELECT @sql += N'DROP TABLE ' + QUOTENAME(SCHEMA_NAME(schema_id)) + N'.' + QUOTENAME(name) + N';' + CHAR(10)
FROM sys.tables
WHERE name LIKE N'temp[_]%';
SET @n = @@ROWCOUNT;
EXEC (@sql);

SET @sql = N'';
SELECT @sql += N'DROP FUNCTION ' + QUOTENAME(SCHEMA_NAME(schema_id)) + N'.' + QUOTENAME(name) + N';' + CHAR(10)
FROM sys.objects
WHERE type IN ('FN', 'IF', 'TF') AND name LIKE N'temp[_]%';
EXEC (@sql);

SELECT 'temporary tables dropped' AS Step, @n AS [Count];
SELECT COUNT(*) AS TemporaryTablesLeft FROM sys.tables WHERE name LIKE N'temp[_]%';
GO
