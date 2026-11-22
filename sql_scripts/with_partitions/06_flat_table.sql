-- ===================== Flat table =====================

DROP TABLE IF EXISTS dbo.flat_table;
GO

CREATE TABLE dbo.flat_table (
    usage_id              BIGINT           NOT NULL,
    duration_minutes      INT              NOT NULL,
    machine_load          FLOAT            NOT NULL,
    satisfaction_level    INT              NOT NULL,
    ingredient_used       BIT              NOT NULL,
    use_count             INT              NOT NULL,

    pid                   BIGINT           NOT NULL,
    name                  VARCHAR(255)     NOT NULL,
    surname               VARCHAR(255)     NOT NULL,
    is_current            BIT              NOT NULL,

    machine_serial        VARCHAR(127)     NOT NULL,
    brand                 VARCHAR(127)     NOT NULL,
    model                 VARCHAR(127)     NOT NULL,
    type                  VARCHAR(127)     NOT NULL,
    max_load              DECIMAL(10, 2)   NOT NULL,
    machine_load_category VARCHAR(10)      NOT NULL,

    ingredient_name       VARCHAR(MAX)     NOT NULL,
    ingredient_brand      VARCHAR(MAX)     NOT NULL,
    ingredient_intensity  VARCHAR(255)     NOT NULL,
    ingredient_used_label VARCHAR(3)       NOT NULL,

    district_name         VARCHAR(255)     NOT NULL,
    postal_code           VARCHAR(127)     NOT NULL,
    street_and_building_number VARCHAR(MAX) NOT NULL,

    usage_date            DATE             NOT NULL,
    usage_date_year       INT              NOT NULL,
    usage_date_month      VARCHAR(10)      NOT NULL,
    usage_day_of_week     VARCHAR(10)      NOT NULL,
    working_day           VARCHAR(20)      NOT NULL,
    vacation              VARCHAR(30)      NOT NULL,
    holiday               VARCHAR(50)      NOT NULL,
    before_holiday        VARCHAR(67)      NOT NULL,

    time_of_day           VARCHAR(30)      NOT NULL,
    usage_hour            INT              NOT NULL,

    duration_band         VARCHAR(10)      NOT NULL,
    satisfaction_category VARCHAR(20)      NOT NULL
) ON PS_MACHINE_USAGE_UseDate (usage_date);
GO

-- ===================== Descriptions =====================
EXEC dbo.SetDesc N'FLAT_TABLE', NULL, N'Semantic layer table (One Big Table). One row describes one equipment usage fact with denormalized person, machine, ingredient, location, date, and time attributes.';

-- Fact
EXEC dbo.SetDesc N'FLAT_TABLE', N'usage_id',              N'Usage Identifier (PK).';
EXEC dbo.SetDesc N'FLAT_TABLE', N'duration_minutes',      N'Length of the machine cycle in minutes.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'machine_load',          N'Actual weight of the load in the machine.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'satisfaction_level',    N'Allowed values from 1 to 5.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'ingredient_used',       N'0 if ingredient_id is null else 1.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'use_count',             N'Always 1.';

-- Person
EXEC dbo.SetDesc N'FLAT_TABLE', N'pid',                   N'Person Identification Number (Business Key).';
EXEC dbo.SetDesc N'FLAT_TABLE', N'name',                  N'Name of the User.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'surname',               N'Surname of the User.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'is_current',            N'1 if information is current, otherwise 0.';

-- Machine
EXEC dbo.SetDesc N'FLAT_TABLE', N'machine_serial',        N'Unique machine model serial number (Business Key).';
EXEC dbo.SetDesc N'FLAT_TABLE', N'brand',                 N'Brand of the machine.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'model',                 N'Model of the machine.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'type',                  N'Type of the machine.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'max_load',              N'Maximum load the machine can take in kilograms.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'machine_load_category', N'Binned values for machine load category.';

-- Ingredient
EXEC dbo.SetDesc N'FLAT_TABLE', N'ingredient_name',       N'Full name of the ingredient (Business Key).';
EXEC dbo.SetDesc N'FLAT_TABLE', N'ingredient_brand',      N'Brand of the ingredient.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'ingredient_intensity',  N'Category of the intensity of the ingredient.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'ingredient_used_label', N'Label indicating whether the ingredient was used (Yes/No).';

-- Location
EXEC dbo.SetDesc N'FLAT_TABLE', N'district_name',         N'District where the laundromat is located.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'postal_code',           N'Postal Code of the location where the laundromat is located.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'street_and_building_number', N'Street and Building Number where the laundromat is located.';

-- Date
EXEC dbo.SetDesc N'FLAT_TABLE', N'usage_date',            N'Calendar date of usage.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'usage_date_year',       N'Year of usage.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'usage_date_month',      N'Month name of usage.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'usage_day_of_week',     N'Day of week of usage.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'working_day',           N'Whether the usage day is a working day or a day off.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'vacation',              N'Vacation time characteristics of the usage day.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'holiday',               N'Type of holiday on the usage day.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'before_holiday',        N'Which holiday is the day after the usage day.';

-- Time
EXEC dbo.SetDesc N'FLAT_TABLE', N'time_of_day',           N'Time of day of usage.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'usage_hour',            N'Hour of the usage (0-23).';

-- Derived Fields
EXEC dbo.SetDesc N'FLAT_TABLE', N'duration_band',         N'Binned values for the duration of the machine cycle.';
EXEC dbo.SetDesc N'FLAT_TABLE', N'satisfaction_category', N'Derived qualitative dimension mapping numeric satisfaction_level into Dissatisfied (1-2), Neutral (3), and Satisfied (4-5).';
GO

-- ===================== Load the flat table from the view =====================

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
FROM
FlatTable
GO

-- ===================== Test query: first 20 rows of the flat table =====================

SELECT * FROM dbo.flat_table ORDER BY usage_date, usage_id;
GO

-- ===================== Check: table and column descriptions =====================

SELECT
    o.name                  AS ObjectName,
    c.name                  AS ColumnName,
    CAST(ep.value AS NVARCHAR(3750)) AS Description
FROM sys.extended_properties AS ep
JOIN sys.objects AS o ON o.object_id = ep.major_id
LEFT JOIN sys.columns AS c ON c.object_id = ep.major_id AND c.column_id = ep.minor_id
WHERE ep.class = 1
  AND ep.name = N'MS_Description'
  AND ep.major_id = OBJECT_ID(N'dbo.flat_table')
ORDER BY ep.minor_id;
GO