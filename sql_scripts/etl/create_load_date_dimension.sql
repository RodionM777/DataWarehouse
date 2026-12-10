-- ETL: reference dimension DATE (generated prior to the facts).  Idempotent: only the missing days are added.
--   Every calendar day from 1 Jan of the earliest year to 31 Dec of the latest year found in the extracted bills
--   (IssueDate and PaymentDate of BillMaster.dbo.Bill, read through the linked server BILLSRC; only the bills issued in FromDate..ToDate). Holidays follow the convention of the project's DATE.csv (Polish public
--   holidays and popular observances; Easter-based dates computed with the Gauss/Meeus Gregorian algorithm).
USE Operational;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;
IF NOT EXISTS (SELECT 1 FROM sys.servers WHERE name = N'BILLSRC')
    THROW 50020, 'The linked server BILLSRC does not exist - run the step link_source (create_link_to_data_source.sql) first.', 1;

DECLARE @From DATE, @To DATE;
SELECT @From = DATEFROMPARTS(MIN(YEAR(start_datetime)), 1, 1),
       @To   = DATEFROMPARTS(MAX(YEAR(start_datetime)), 12, 31)
FROM Operational.dbo.usage;

IF @From IS NULL
BEGIN
    SELECT 'no usage records in the Operational database - nothing to add' AS DATE_dimension;
    RETURN;
END;

-- ---------------------------------------------------------------- holidays
DROP TABLE IF EXISTS #Holiday, #HolidayRaw;
CREATE TABLE #HolidayRaw (HDate DATE NOT NULL, Name VARCHAR(50) NOT NULL, IsPublic BIT NOT NULL);
CREATE TABLE #Holiday    (HDate DATE NOT NULL PRIMARY KEY, Name VARCHAR(50) NOT NULL, IsPublic BIT NOT NULL);

;WITH Years AS (
    SELECT TOP (YEAR(@To) - YEAR(@From) + 2) YEAR(@From) - 1 + ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS Y
    FROM sys.all_objects
),
Easter AS (   -- Easter Sunday (Gregorian calendar, Gauss/Meeus algorithm)
    SELECT y.Y, DATEFROMPARTS(y.Y, s8.mo, s8.da) AS EasterSunday
    FROM Years AS y
    CROSS APPLY (SELECT a = y.Y % 19, b = y.Y / 100, c = y.Y % 100)                                        AS s1
    CROSS APPLY (SELECT d = s1.b / 4, e = s1.b % 4, f = (s1.b + 8) / 25)                                   AS s2
    CROSS APPLY (SELECT g = (s1.b - s2.f + 1) / 3)                                                         AS s3
    CROSS APPLY (SELECT h = (19 * s1.a + s1.b - s2.d - s3.g + 15) % 30)                                    AS s4
    CROSS APPLY (SELECT i = s1.c / 4, k = s1.c % 4)                                                        AS s5
    CROSS APPLY (SELECT l = (32 + 2 * s2.e + 2 * s5.i - s4.h - s5.k) % 7)                                  AS s6
    CROSS APPLY (SELECT m = (s1.a + 11 * s4.h + 22 * s6.l) / 451)                                          AS s7
    CROSS APPLY (SELECT mo = (s4.h + s6.l - 7 * s7.m + 114) / 31, da = (s4.h + s6.l - 7 * s7.m + 114) % 31 + 1) AS s8
)
INSERT #HolidayRaw (HDate, Name, IsPublic)
SELECT h.HDate, h.Name, h.IsPublic
FROM (
    -- fixed-date holidays
    SELECT DATEFROMPARTS(y.Y, f.M, f.D) AS HDate, f.Name,
           CASE WHEN f.PublicFromYear IS NOT NULL AND y.Y >= f.PublicFromYear THEN 1 ELSE 0 END AS IsPublic
    FROM Years AS y
    CROSS JOIN (VALUES
        (1,  1, 'New Year''s Day',          0),
        (1,  6, 'Epiphany',                 2011),   -- public holiday in Poland since 2011
        (1, 21, 'Grandmother''s Day',       NULL),
        (1, 22, 'Grandfather''s Day',       NULL),
        (2, 14, 'Valentine''s Day',         NULL),
        (3,  8, 'Women''s Day',             NULL),
        (5,  1, 'Labour Day',               0),
        (5,  3, 'Constitution Day',         0),
        (5, 26, 'Mother''s Day',            NULL),
        (6,  1, 'Children''s Day',          NULL),
        (6, 23, 'Father''s Day',            NULL),
        (8, 15, 'Assumption of Mary',       0),
        (10,14, 'Teachers'' Day',           NULL),
        (11, 1, 'All Saints'' Day',         0),
        (11,11, 'Independence Day',         0),
        (11,30, 'St Andrew''s Day',         NULL),
        (12, 4, 'Miners'' Day',             NULL),
        (12, 6, 'St Nicholas Day',          NULL),
        (12,24, 'Christmas Eve',            2025),   -- public holiday in Poland since 2025
        (12,25, 'Christmas Day',            0),
        (12,26, 'Second Day of Christmas',  0)
    ) AS f (M, D, Name, PublicFromYear)
    UNION ALL
    -- Easter-based holidays
    SELECT DATEADD(DAY, f.Offset, e.EasterSunday), f.Name, f.IsPublic
    FROM Easter AS e
    CROSS JOIN (VALUES
        (-52, 'Fat Thursday',     0),
        ( -7, 'Palm Sunday',      0),
        ( -2, 'Good Friday',      0),
        ( -1, 'Holy Saturday',    0),
        (  0, 'Easter Sunday',    1),
        (  1, 'Easter Monday',    1),
        ( 49, 'Pentecost Sunday', 1),
        ( 60, 'Corpus Christi',   1)
    ) AS f (Offset, Name, IsPublic)
) AS h;
-- (a fixed holiday with PublicFromYear = 0 is public in every year; NULL = observance only)

-- Two holidays can fall on the same day (e.g. Fat Thursday and Valentine's Day in 1980) - they are shown together.
INSERT #Holiday (HDate, Name, IsPublic)
SELECT HDate, STRING_AGG(Name, ' and ') WITHIN GROUP (ORDER BY IsPublic DESC, Name), MAX(CAST(IsPublic AS INT))
FROM #HolidayRaw
GROUP BY HDate;

-- ---------------------------------------------------------------- DATE
DECLARE @DateRows INT;

;WITH Days AS (
    SELECT TOP (DATEDIFF(DAY, @From, @To) + 1)
           DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1, @From) AS D
    FROM sys.all_objects AS a CROSS JOIN sys.all_objects AS b
)
INSERT dbo.date ([date], [year], [month], month_no, [day_of_week], [day_of_week_no], [working_day], [vacation], [holiday], [before_holiday])
SELECT d.D,
       YEAR(d.D),
       CHOOSE(MONTH(d.D), 'January','February','March','April','May','June','July','August','September','October','November','December'),
       MONTH(d.D),
       CHOOSE(w.No, 'Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'),
       w.No,
       CASE WHEN w.No >= 6 OR hol.IsPublic = 1 THEN 'day off' ELSE 'working day' END,
       CASE WHEN MONTH(d.D) IN (1, 2) THEN 'winter holiday' WHEN MONTH(d.D) IN (7, 8) THEN 'summer holiday' ELSE 'non-holiday' END,
       ISNULL(hol.Name, 'N/A'),
       CASE WHEN hol.Name IS NOT NULL OR nxt.Name IS NULL OR nxt.Days > 10 THEN 'N/A'
            ELSE CONCAT(nxt.Days, CASE WHEN nxt.Days = 1 THEN ' day' ELSE ' days' END, ' before ', nxt.Name) END
FROM Days AS d
CROSS APPLY (SELECT DATEDIFF(DAY, '19000101', d.D) % 7 + 1 AS No) AS w          -- 1900-01-01 was a Monday
OUTER APPLY (SELECT h.Name, h.IsPublic FROM #Holiday AS h WHERE h.HDate = d.D) AS hol
OUTER APPLY (SELECT TOP 1 h.Name, DATEDIFF(DAY, d.D, h.HDate) AS Days
             FROM #Holiday AS h WHERE h.HDate > d.D ORDER BY h.HDate) AS nxt
WHERE NOT EXISTS (SELECT 1 FROM dbo.date AS x WHERE x.[date] = d.D)
ORDER BY d.D;
SET @DateRows = @@ROWCOUNT;

SELECT @From AS DateFrom, @To AS DateTo, @DateRows AS DateRowsAdded;
GO
