-- Enable or disable foreign keys on the fact table `usage`.
-- Run after the fact table has been created or dropped.
USE Laundry;
GO

/* ---------- DISABLE FOREIGN KEYS ---------- */
IF EXISTS (SELECT 1
           FROM sys.foreign_keys
           WHERE name = N'usage_time_id')
    ALTER TABLE dbo."usage" DROP CONSTRAINT usage_time_id;

IF EXISTS (SELECT 1
           FROM sys.foreign_keys
           WHERE name = N'usage_date_id')
    ALTER TABLE dbo."usage" DROP CONSTRAINT usage_date_id;

IF EXISTS (SELECT 1
           FROM sys.foreign_keys
           WHERE name = N'usage_machine_id')
    ALTER TABLE dbo."usage" DROP CONSTRAINT usage_machine_id;

IF EXISTS (SELECT 1
           FROM sys.foreign_keys
           WHERE name = N'usage_ingredient_id')
    ALTER TABLE dbo."usage" DROP CONSTRAINT usage_ingredient_id;

IF EXISTS (SELECT 1
           FROM sys.foreign_keys
           WHERE name = N'usage_person_id')
    ALTER TABLE dbo."usage" DROP CONSTRAINT usage_person_id;

IF EXISTS (SELECT 1
           FROM sys.foreign_keys
           WHERE name = N'usage_location_id')
    ALTER TABLE dbo."usage" DROP CONSTRAINT usage_location_id;
GO