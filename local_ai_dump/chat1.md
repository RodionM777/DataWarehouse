## Me
create a simmilar file for @file:01_00_create_tables.sql to enable and disable primary keys on dimenstion tables

## AI Assistant

``` sql
-- Enable or disable primary keys on the dimension tables
-- (Run this script after the dimension tables have been created)
USE BookstoreDW;
GO

/* ---------- DISABLE PRIMARY KEYS ---------- */
IF EXISTS (SELECT 1
           FROM sys.key_constraints
           WHERE parent_object_id = OBJECT_ID(N'dbo.person') AND type = 'PK')
    ALTER TABLE dbo.person DROP CONSTRAINT PK_PERSON;

IF EXISTS (SELECT 1
           FROM sys.key_constraints
           WHERE parent_object_id = OBJECT_ID(N'dbo.location') AND type = 'PK')
    ALTER TABLE dbo.location DROP CONSTRAINT PK_LOCATION;

IF EXISTS (SELECT 1
           FROM sys.key_constraints
           WHERE parent_object_id = OBJECT_ID(N'dbo.machine') AND type = 'PK')
    ALTER TABLE dbo.machine DROP CONSTRAINT PK_MACHINE;

IF EXISTS (SELECT 1
           FROM sys.key_constraints
           WHERE parent_object_id = OBJECT_ID(N'dbo.ingredient') AND type = 'PK')
    ALTER TABLE dbo.ingredient DROP CONSTRAINT PK_INGREDIENT;

IF EXISTS (SELECT 1
           FROM sys.key_constraints
           WHERE parent_object_id = OBJECT_ID(N'dbo.[date]') AND type = 'PK')
    ALTER TABLE dbo.[date] DROP CONSTRAINT PK_DATE;

IF EXISTS (SELECT 1
           FROM sys.key_constraints
           WHERE parent_object_id = OBJECT_ID(N'dbo.time') AND type = 'PK')
    ALTER TABLE dbo.time DROP CONSTRAINT PK_TIME;
GO

/* ---------- ENABLE PRIMARY KEYS ---------- */
IF OBJECT_ID(N'dbo.person') IS NOT NULL
    AND NOT EXISTS (SELECT 1
                    FROM sys.key_constraints
                    WHERE parent_object_id = OBJECT_ID(N'dbo.person') AND type = 'PK')
    ALTER TABLE dbo.person ADD CONSTRAINT PK_PERSON PRIMARY KEY (person_id);

IF OBJECT_ID(N'dbo.location') IS NOT NULL
    AND NOT EXISTS (SELECT 1
                    FROM sys.key_constraints
                    WHERE parent_object_id = OBJECT_ID(N'dbo.location') AND type = 'PK')
    ALTER TABLE dbo.location ADD CONSTRAINT PK_LOCATION PRIMARY KEY (location_id);

IF OBJECT_ID(N'dbo.machine') IS NOT NULL
    AND NOT EXISTS (SELECT 1
                    FROM sys.key_constraints
                    WHERE parent_object_id = OBJECT_ID(N'dbo.machine') AND type = 'PK')
    ALTER TABLE dbo.machine ADD CONSTRAINT PK_MACHINE PRIMARY KEY (machine_id);

IF OBJECT_ID(N'dbo.ingredient') IS NOT NULL
    AND NOT EXISTS (SELECT 1
                    FROM sys.key_constraints
                    WHERE parent_object_id = OBJECT_ID(N'dbo.ingredient') AND type = 'PK')
    ALTER TABLE dbo.ingredient ADD CONSTRAINT PK_INGREDIENT PRIMARY KEY (ingredient_id);

IF OBJECT_ID(N'dbo.[date]') IS NOT NULL
    AND NOT EXISTS (SELECT 1
                    FROM sys.key_constraints
                    WHERE parent_object_id = OBJECT_ID(N'dbo.[date]') AND type = 'PK')
    ALTER TABLE dbo.[date] ADD CONSTRAINT PK_DATE PRIMARY KEY (date_id);

IF OBJECT_ID(N'dbo.time') IS NOT NULL
    AND NOT EXISTS (SELECT 1
                    FROM sys.key_constraints
                    WHERE parent_object_id = OBJECT_ID(N'dbo.time') AND type = 'PK')
    ALTER TABLE dbo.time ADD CONSTRAINT PK_TIME PRIMARY KEY (time_id);
GO
```

This single file mirrors the structure of 
01_00_create_tables.sql but focuses on toggling the primary‑key constraints on the dimension tables.
The DISABLE section checks whether a PK constraint exists and drops it.
The ENABLE section checks that the table exists and that a PK constraint does not already exist before creating it.
You can execute the whole script to switch between the two states, or comment out one section when you only need one of the operations.

## Me
and now for foreign keys in fact table

## AI Assistant

``` sql
-- Enable or disable foreign keys on the fact table `usage`.
-- Run after the fact table has been created or dropped.
USE BookstoreDW;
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
```

This script mirrors the style of the primary‑key toggling file but targets the foreign‑key constraints that link the usage fact table to its dimension tables.
Use the DISABLE section when you need to truncate or bulk‑load the fact table without referential checks, and the ENABLE section when you want to restore referential integrity.

## Me
create a disable version of this script @file:04_indexes.sql 

## AI Assistant

``` sql
-- DISABLE (DROP) all indexes that were created in 04_indexes.sql
USE BookstoreDW;
GO

/* ---------- DIMENSION TABLE INDEXES ---------- */
IF EXISTS (SELECT 1 FROM sys.indexes
           WHERE object_id = OBJECT_ID(N'dbo.person') AND name = N'ix_person_pid')
    DROP INDEX ix_person_pid ON dbo.person;

IF EXISTS (SELECT 1 FROM sys.indexes
           WHERE object_id = OBJECT_ID(N'dbo.location') AND name = N'ix_location_district_name')
    DROP INDEX ix_location_district_name ON dbo.location;

IF EXISTS (SELECT 1 FROM sys.indexes
           WHERE object_id = OBJECT_ID(N'dbo.machine') AND name = N'ix_machine_machine_serial')
    DROP INDEX ix_machine_machine_serial ON dbo.machine;

IF EXISTS (SELECT 1 FROM sys.indexes
           WHERE object_id = OBJECT_ID(N'dbo.ingredient') AND name = N'ix_ingredient_brand')
    DROP INDEX ix_ingredient_brand ON dbo.ingredient;

IF EXISTS (SELECT 1 FROM sys.indexes
           WHERE object_id = OBJECT_ID(N'dbo.date') AND name = N'ux_date_date')
    DROP INDEX ux_date_date ON dbo.date;

IF EXISTS (SELECT 1 FROM sys.indexes
           WHERE object_id = OBJECT_ID(N'dbo.time') AND name = N'ux_time_hour')
    DROP INDEX ux_time_hour ON dbo.time;

/* ---------- FACT TABLE INDEXES ---------- */
IF EXISTS (SELECT 1 FROM sys.indexes
           WHERE object_id = OBJECT_ID(N'dbo.usage') AND name = N'ix_usage_machine_id')
    DROP INDEX ix_usage_machine_id ON dbo.usage;

IF EXISTS (SELECT 1 FROM sys.indexes
           WHERE object_id = OBJECT_ID(N'dbo.usage') AND name = N'ix_usage_person_id')
    DROP INDEX ix_usage_person_id ON dbo.usage;

IF EXISTS (SELECT 1 FROM sys.indexes
           WHERE object_id = OBJECT_ID(N'dbo.usage') AND name = N'ix_usage_date_id')
    DROP INDEX ix_usage_date_id ON dbo.usage;

IF EXISTS (SELECT 1 FROM sys.indexes
           WHERE object_id = OBJECT_ID(N'dbo.usage') AND name = N'ix_usage_time_id')
    DROP INDEX ix_usage_time_id ON dbo.usage;

IF EXISTS (SELECT 1 FROM sys.indexes
           WHERE object_id = OBJECT_ID(N'dbo.usage') AND name = N'ix_usage_ingredient_id')
    DROP INDEX ix_usage_ingredient_id ON dbo.usage;

IF EXISTS (SELECT 1 FROM sys.indexes
           WHERE object_id = OBJECT_ID(N'dbo.usage') AND name = N'ix_usage_location_id')
    DROP INDEX ix_usage_location_id ON dbo.usage;
GO
```

