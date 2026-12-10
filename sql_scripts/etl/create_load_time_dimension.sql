-- ETL: reference dimension TIME (generated prior to the facts).  The 24 hours of a day. Idempotent: only the missing hours are added.
USE BookstoreDW;
GO

SET NOCOUNT ON;

DECLARE @TimeRows INT;
INSERT dbo.[TIME] ([Hour], TimeOfDay)
SELECT h.Hr,
       CASE WHEN h.Hr <= 8  THEN 'between 0 and 8'
            WHEN h.Hr <= 12 THEN 'between 9 and 12'
            WHEN h.Hr <= 15 THEN 'between 13 and 15'
            WHEN h.Hr <= 20 THEN 'between 16 and 20'
            ELSE 'between 21 and 23' END
FROM (SELECT TOP (24) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS Hr FROM sys.all_objects) AS h
WHERE NOT EXISTS (SELECT 1 FROM dbo.[TIME] AS t WHERE t.[Hour] = h.Hr)
ORDER BY h.Hr;
SET @TimeRows = @@ROWCOUNT;

SELECT @TimeRows AS TimeRowsAdded;
GO
