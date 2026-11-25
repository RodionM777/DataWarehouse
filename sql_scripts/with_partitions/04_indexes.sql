-- DIMENSION TABLE INDEXES

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.person') AND name = N'ix_person_pid')
    CREATE NONCLUSTERED INDEX ix_person_pid ON dbo.person (pid);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.location') AND name = N'ix_location_district_name')
    CREATE NONCLUSTERED INDEX ix_location_district_name ON dbo.location (district_name);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.machine') AND name = N'ix_machine_machine_serial')
    CREATE NONCLUSTERED INDEX ix_machine_machine_serial ON dbo.machine (machine_serial);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.ingredient') AND name = N'ix_ingredient_brand')
    CREATE NONCLUSTERED INDEX ix_ingredient_brand ON dbo.ingredient (brand);

-- unique dimension indexes
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.date') AND name = N'ux_date_date')
    CREATE UNIQUE NONCLUSTERED INDEX ux_date_date ON dbo.date ([date]);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.time') AND name = N'ux_time_hour')
    CREATE UNIQUE NONCLUSTERED INDEX ux_time_hour ON dbo.time ([hour]);

-- FACT TABLE INDEXES
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.usage') AND name = N'ix_usage_machine_id')
    CREATE NONCLUSTERED INDEX ix_usage_machine_id ON dbo.usage (machine_id);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.usage') AND name = N'ix_usage_person_id')
    CREATE NONCLUSTERED INDEX ix_usage_person_id ON dbo.usage (person_id);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.usage') AND name = N'ix_usage_date_id')
    CREATE NONCLUSTERED INDEX ix_usage_date_id ON dbo.usage (date_id);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.usage') AND name = N'ix_usage_time_id')
    CREATE NONCLUSTERED INDEX ix_usage_time_id ON dbo.usage (time_id);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.usage') AND name = N'ix_usage_ingredient_id')
    CREATE NONCLUSTERED INDEX ix_usage_ingredient_id ON dbo.usage (ingredient_id);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.usage') AND name = N'ix_usage_location_id')
    CREATE NONCLUSTERED INDEX ix_usage_location_id ON dbo.usage (location_id);
GO

-- COMPRESS CCI

ALTER INDEX CCI_MACHINE_USAGE
    ON dbo.usage
    REORGANIZE WITH (COMPRESS_ALL_ROW_GROUPS = ON);

ALTER TABLE dbo.usage WITH CHECK CHECK CONSTRAINT ALL;
GO
