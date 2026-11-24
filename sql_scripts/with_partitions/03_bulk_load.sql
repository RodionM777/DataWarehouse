DROP TABLE IF EXISTS #person, #location, #machine, #ingredient, #usage, #satisfaction, #StageDate, #StageTime;

create table #person
(
    person_id bigint identity (1, 1),
    name      varchar(255) not null,
    surname   varchar(255) not null,
    primary key (person_id)
);

create table #location
(
    location_id bigint identity(1, 1),
    district_name varchar(255) not null,
    postal_code varchar(127) not null,
    street_and_building_number varchar(max) not null,
    primary key (location_id)
);

create table #machine
(
    machine_id     bigint identity (1, 1),
    machine_serial varchar(127) not null,
    location_id    bigint       not null,
    primary key (machine_id),
    constraint machine_location_id
        foreign key (location_id) references #location on update no action on delete no action
);

create table #machine_spec
(
    machine_serial varchar(127) not null,
    manufacturer_brand varchar(127) not null,
    precise_appliance_model varchar(127) not null,
    appliance_model varchar(127) not null,
    max_load_capacity decimal(10, 2) not null
);

create table #ingredient
(
    ingredient_id bigint identity (1, 1),
    name          varchar(max) not null,
    intensity     varchar(255) not null,
    primary key (ingredient_id),
    constraint ingredient_enum_check_intensity
        check ( intensity in ('Low', 'Medium', 'High') )
);

create table #usage
(
    usage_id       bigint        not null,
    machine_id     bigint        not null,
    person_id      bigint        not null,
    start_datetime datetime2     not null,
    duration       time          not null,
    ingredient_id  bigint,
    load           decimal(5, 2) not null,
    primary key (usage_id),
    constraint usage_machine_id
        foreign key (machine_id) references #machine on update no action on delete no action,
    constraint usage_ingredient_id
        foreign key (ingredient_id) references #ingredient on update no action on delete no action,
    constraint usage_person_id
        foreign key (person_id) references #person on update no action on delete no action,
);

create table #satisfaction
(
    usage_id    bigint not null,
    level       int    not null,
    description varchar(max),
    primary key (usage_id),
    unique (usage_id),
    constraint satisfaction_usage_id
        foreign key (usage_id) references #usage on update no action on delete no action
);

CREATE TABLE #StageDate
(
    [Date]           DATE        NOT NULL,
    [Year]           SMALLINT    NOT NULL,
    [Month]          VARCHAR(10) NOT NULL,
    MonthNo          TINYINT     NOT NULL,
    DayOfWeek        VARCHAR(10) NOT NULL,
    DayOfWeekNo      TINYINT     NOT NULL,
    WorkingDay       VARCHAR(15) NOT NULL,
    Vacation         VARCHAR(20) NOT NULL,
    Holiday          VARCHAR(50) NULL,
    BeforeHolidayDay VARCHAR(62) NULL
);

CREATE TABLE #StageTime
(
    [Hour]    TINYINT     NOT NULL,
    TimeOfDay VARCHAR(20) NOT NULL
);


bulk insert #person
    from '/mssql-files/T2_person.csv'
    with (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock);

bulk insert #location
    from '/mssql-files/ceo_excel_sheet1.csv'
    with (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock);

bulk insert #machine
    from '/mssql-files/T2_machine.csv'
    with (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock);

bulk insert #machine_spec
    from '/mssql-files/ceo_excel_sheet2.csv'
    with (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock);

bulk insert #ingredient
    from '/mssql-files/ingredients.csv'
    with (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock);

bulk insert #usage
    from '/mssql-files/T2_usage.csv'
    with (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock);

bulk insert #satisfaction
    from '/mssql-files/T2_satisfaction.csv'
    with (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock);

BULK INSERT #StageDate
    FROM '/mssql-files/DATE.csv'
    WITH (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock);

BULK INSERT #StageTime
    FROM '/mssql-files/TIME.csv'
    WITH (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock);

INSERT date ([date], [year], [month], month_no, day_of_week, day_of_week_no, working_day, vacation, holiday, before_holiday)
SELECT [Date],
       [Year],
       [Month],
       MonthNo,
       DayOfWeek,
       DayOfWeekNo,
       WorkingDay,
       Vacation,
       Holiday,
       REPLACE(BeforeHolidayDay, CHAR(13), '')
FROM #StageDate;

INSERT time ([hour], time_of_day)
SELECT [Hour], REPLACE(TimeOfDay, CHAR(13), '')
FROM #StageTime;


-- Insert data into person table
INSERT INTO person (pid, name, surname, is_current)
SELECT person_id, name, REPLACE(surname, CHAR(13), ''), 1 -- Assuming all current data for now
FROM #person;

-- Insert data into location table
SET IDENTITY_INSERT location ON;
INSERT INTO location (location_id, district_name, postal_code, street_and_building_number)
SELECT location_id, district_name, postal_code, REPLACE(street_and_building_number, CHAR(13), '')
FROM #location;
SET IDENTITY_INSERT location OFF;

-- Insert data into machine table
INSERT INTO machine (machine_serial, brand, model, type, max_load)
SELECT #machine.machine_serial, manufacturer_brand, precise_appliance_model, appliance_model, max_load_capacity
FROM #machine
INNER JOIN #machine_spec ms on #machine.machine_serial = ms.machine_serial;

-- Insert data into ingredient table
INSERT INTO ingredient (name, brand, intensity)
SELECT name, LEFT(name, CHARINDEX(' ', name, 1)), REPLACE(intensity, CHAR(13), '') -- Placeholder values, update these with actual data
FROM #ingredient;

-- Insert data into usage table
INSERT INTO usage (machine_id, person_id, date_id, usage_date, time_id, duration_minutes, ingredient_id, location_id, machine_load,
                   satisfaction_level, ingredient_used, use_count)
SELECT #usage.machine_id,
       person_id,
       "date".date_id,
       CAST(#usage.start_datetime AS date),
       "time".time_id,
       DATEDIFF(
               MINUTE,
               0,
               duration
       ),
       ingredient_id,
       location_id,
       load,
       level                                             AS satisfaction_level,
       CASE WHEN ingredient_id IS NULL THEN 0 ELSE 1 END AS ingredient_used,
       1  -- Always 1
FROM #usage
LEFT JOIN #satisfaction ON #usage.usage_id = #satisfaction.usage_id
LEFT JOIN #machine ON #usage.machine_id = #machine.machine_id
LEFT JOIN "date" ON CAST(#usage.start_datetime AS date) = date.date
LEFT JOIN "time" ON DATEPART(hour, #usage.start_datetime) = time.hour;