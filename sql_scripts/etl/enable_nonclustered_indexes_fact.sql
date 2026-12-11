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