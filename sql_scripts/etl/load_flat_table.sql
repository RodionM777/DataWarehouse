SET NOCOUNT ON;

IF OBJECT_ID(N'dbo.FlatTable') IS NULL
    THROW 50050, 'The view dbo.FlatTable does not exist - create it with dw_creation_scripts', 1;


TRUNCATE TABLE flat_table;

INSERT INTO dbo.flat_table (
    usage_id, duration_minutes, machine_load, satisfaction_level, ingredient_used, use_count,
    pid, name, surname, is_current,
    machine_serial, brand, model, type, max_load, machine_load_category,
    ingredient_name, ingredient_brand, ingredient_intensity, ingredient_used_label,
    district_name, postal_code, street_and_building_number,
    usage_date, usage_date_year, usage_date_month, usage_day_of_week, working_day, vacation, holiday, before_holiday,
    time_of_day, usage_hour,
    duration_band, satisfaction_category
)
SELECT
    usage_id, duration_minutes, machine_load, satisfaction_level, ingredient_used, use_count,
    pid, name, surname, is_current,
    machine_serial, brand, model, type, max_load, machine_load_category,
    ingredient_name, ingredient_brand, ingredient_intensity, ingredient_used_label,
    district_name, postal_code, street_and_building_number,
    usage_date, usage_date_year, usage_date_month, usage_day_of_week, working_day, vacation, holiday, before_holiday,
    time_of_day, usage_hour,
    duration_band, satisfaction_category
FROM FlatTable
ORDER BY usage_date, usage_id
GO

IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.flat_table') AND name = N'CCI_MACHINE_USAGE')
    ALTER INDEX CCI_MACHINE_USAGE ON dbo.flat_table REORGANIZE WITH (COMPRESS_ALL_ROW_GROUPS = ON);


