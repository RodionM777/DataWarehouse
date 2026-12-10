USE Operational;

DROP TABLE IF EXISTS #person, #location, #machine, #ingredient, #usage, #satisfaction, #StageDate, #StageTime;

IF OBJECT_ID(N'dbo.#person') IS NULL
    select * into #person from person WHERE 1 <> 1;
SET IDENTITY_INSERT person ON;
bulk insert #person
    from '/mssql-files/$(snapshot)_person.csv'
    with (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock, keepidentity);
INSERT INTO person (person_id, name, surname)
SELECT person_id, name, REPLACE(surname, CHAR(13), '')
FROM #person;
SET IDENTITY_INSERT person OFF;

bulk insert location
    from '/mssql-files/locations.csv'
    with (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock, keepidentity);

bulk insert machine
    from '/mssql-files/$(snapshot)_machine.csv'
    with (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock, keepidentity);

IF OBJECT_ID(N'dbo.#ingredient') IS NULL
    select * into #ingredient from ingredient WHERE 1 <> 1;
bulk insert #ingredient
    from '/mssql-files/ingredients.csv'
    with (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock, keepidentity);
SET IDENTITY_INSERT ingredient ON;
INSERT INTO ingredient (ingredient_id, name, intensity)
SELECT ingredient_id, name, REPLACE(intensity, CHAR(13), '')
FROM #ingredient;
SET IDENTITY_INSERT ingredient OFF;

bulk insert usage
    from '/mssql-files/$(snapshot)_usage.csv'
    with (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock, keepidentity);

IF OBJECT_ID(N'dbo.#satisfaction') IS NULL
    select * into #satisfaction from satisfaction WHERE 1 <> 1;
bulk insert satisfaction
    from '/mssql-files/$(snapshot)_satisfaction.csv'
    with (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock, keepidentity);
INSERT INTO satisfaction (usage_id, level, description)
SELECT usage_id, level, REPLACE(description, CHAR(13), '')
FROM #satisfaction;
