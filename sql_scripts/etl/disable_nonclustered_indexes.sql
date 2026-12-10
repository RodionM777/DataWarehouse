-- DIMENSION TABLE INDEXES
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


-- unique dimension indexes
IF EXISTS (SELECT 1 FROM sys.indexes
           WHERE object_id = OBJECT_ID(N'dbo.date') AND name = N'ux_date_date')
    DROP INDEX ux_date_date ON dbo.date;

IF EXISTS (SELECT 1 FROM sys.indexes
           WHERE object_id = OBJECT_ID(N'dbo.time') AND name = N'ux_time_hour')
    DROP INDEX ux_time_hour ON dbo.time;

-- FACT TABLE INDEXES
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