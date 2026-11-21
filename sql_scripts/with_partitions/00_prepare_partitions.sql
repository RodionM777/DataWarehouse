IF DB_ID(N'Laundry') IS NULL
    CREATE DATABASE Laundry;
GO

USE Laundry;
GO

-- Yearly partitions: pre-2024, 2024, 2025, and 2026+
CREATE PARTITION FUNCTION PF_MACHINE_USAGE_UseDate (DATETIME2)
AS RANGE RIGHT FOR VALUES
(
    '20240101', '20240201', '20240301', '20240401', '20240501', '20240601', '20240701', '20240801', '20240901', '20241001', '20241101', '20241201',
    '20250101', '20250201', '20250301', '20250401', '20250501', '20250601', '20250701', '20250801', '20250901', '20251001', '20251101', '20251201',
    '20260101', '20260201', '20260301', '20260401', '20260501', '20260601', '20260701', '20260801', '20260901', '20261001', '20261101', '20261201'
);
GO

CREATE PARTITION SCHEME PS_MACHINE_USAGE_UseDate
AS PARTITION PF_MACHINE_USAGE_UseDate ALL TO ([PRIMARY]);
GO

-- ALL TO ([PRIMARY]) maps every partition created by the partition function to the PRIMARY filegroup.
-- The partitions remain logically separate, but they are not distributed across different filegroups.
--
-- A filegroup is a logical container for one or more SQL Server data files. Filegroups can help to:
-- - place data files on different storage devices to distribute I/O;
-- - manage large databases with filegroup-level backup and restore operations;
-- - isolate archival data and, when appropriate, mark its filegroup as read-only.
--
-- These benefits require deliberate storage and backup planning. Using multiple filegroups does not
-- automatically improve performance, especially when their files are stored on the same device.