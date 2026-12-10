-- Enable or disable foreign keys on the fact table `usage`.
-- Run after the fact table has been created or dropped.
USE Laundry;
GO

/* ---------- ENABLE FOREIGN KEYS ---------- */
IF NOT EXISTS (SELECT 1
               FROM sys.foreign_keys
               WHERE name = N'usage_time_id')
    ALTER TABLE dbo."usage" ADD CONSTRAINT usage_time_id
        FOREIGN KEY (time_id) REFERENCES dbo."time" (time_id)
        ON UPDATE NO ACTION ON DELETE NO ACTION;

IF NOT EXISTS (SELECT 1
               FROM sys.foreign_keys
               WHERE name = N'usage_date_id')
    ALTER TABLE dbo."usage" ADD CONSTRAINT usage_date_id
        FOREIGN KEY (date_id) REFERENCES dbo."date" (date_id)
        ON UPDATE NO ACTION ON DELETE NO ACTION;

IF NOT EXISTS (SELECT 1
               FROM sys.foreign_keys
               WHERE name = N'usage_machine_id')
    ALTER TABLE dbo."usage" ADD CONSTRAINT usage_machine_id
        FOREIGN KEY (machine_id) REFERENCES dbo."machine" (machine_id)
        ON UPDATE NO ACTION ON DELETE NO ACTION;

IF NOT EXISTS (SELECT 1
               FROM sys.foreign_keys
               WHERE name = N'usage_ingredient_id')
    ALTER TABLE dbo."usage" ADD CONSTRAINT usage_ingredient_id
        FOREIGN KEY (ingredient_id) REFERENCES dbo."ingredient" (ingredient_id)
        ON UPDATE NO ACTION ON DELETE NO ACTION;

IF NOT EXISTS (SELECT 1
               FROM sys.foreign_keys
               WHERE name = N'usage_person_id')
    ALTER TABLE dbo."usage" ADD CONSTRAINT usage_person_id
        FOREIGN KEY (person_id) REFERENCES dbo."person" (person_id)
        ON UPDATE NO ACTION ON DELETE NO ACTION;

IF NOT EXISTS (SELECT 1
               FROM sys.foreign_keys
               WHERE name = N'usage_location_id')
    ALTER TABLE dbo."usage" ADD CONSTRAINT usage_location_id
        FOREIGN KEY (location_id) REFERENCES dbo."location" (location_id)
        ON UPDATE NO ACTION ON DELETE NO ACTION;
GO