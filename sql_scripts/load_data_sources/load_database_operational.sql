USE Operational;

SET IDENTITY_INSERT person ON;
select * into #person from person WHERE false;
bulk insert #person
    from '/mssql-files/$(snapshot)_person.csv'
    with (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock);
INSERT INTO person (person_id, name, surname)
SELECT person_id, name, REPLACE(surname, CHAR(13), '')
FROM #person;
SET IDENTITY_INSERT person OFF;

bulk insert location
    from '/mssql-files/locations.csv'
    with (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock);

bulk insert machine
    from '/mssql-files/$(snapshot)_machine.csv'
    with (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock);

SET IDENTITY_INSERT ingredient ON;
select * into #ingredient from ingredient WHERE false;
bulk insert ingredient
    from '/mssql-files/ingredients.csv'
    with (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock);
INSERT INTO ingredient (ingredient_id, name, intensity)
SELECT ingredient_id, name, REPLACE(intensity, CHAR(13), '')
FROM #ingredient;
SET IDENTITY_INSERT ingredient OFF;

bulk insert usage
    from '/mssql-files/$(snapshot)_usage.csv'
    with (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock);

SET IDENTITY_INSERT satisfaction ON;
select * into #satisfaction from satisfaction WHERE false;
bulk insert satisfaction
    from '/mssql-files/$(snapshot)_satisfaction.csv'
    with (fieldterminator = ',', firstrow = 2, rowterminator = '0x0a', tablock);
INSERT INTO satisfaction (usage_id, level, description)
SELECT usage_id, level, REPLACE(description, CHAR(13), '')
FROM #satisfaction;
SET IDENTITY_INSERT satisfaction OFF;
