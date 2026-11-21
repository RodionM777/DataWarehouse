IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.person') AND name = N'ix_person_pid')
    CREATE NONCLUSTERED INDEX ix_person_pid ON dbo.person (pid);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.location') AND name = N'ix_location_postal_code')
    CREATE NONCLUSTERED INDEX ix_location_postal_code ON dbo.location (postal_code);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.machine') AND name = N'ix_machine_machine_serial')
    CREATE NONCLUSTERED INDEX ix_machine_machine_serial ON dbo.machine (machine_serial);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.ingredient') AND name = N'ix_ingredient_brand')
    CREATE NONCLUSTERED INDEX ix_ingredient_brand ON dbo.ingredient (brand);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.date') AND name = N'ix_date_date')
    CREATE NONCLUSTERED INDEX ix_date_date ON dbo.date ([date]);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.time') AND name = N'ix_time_hour')
    CREATE NONCLUSTERED INDEX ix_time_hour ON dbo.time ([hour]);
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