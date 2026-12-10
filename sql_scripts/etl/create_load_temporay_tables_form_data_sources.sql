drop table dbo.temp_LaundryLocation
go

drop table dbo.temp_MachineSpec
go

drop table dbo.temp_XlsxCell
go

drop table dbo.temp_XlsxEntry
go

drop table dbo.temp_XlsxString
go

-- Create temporary tables for the new workbook structure
IF OBJECT_ID('dbo.temp_LaundryLocation') IS NULL BEGIN
CREATE TABLE dbo.temp_LaundryLocation (
    LocationId   INT NOT NULL PRIMARY KEY,
    DistrictName VARCHAR(100) NOT NULL,
    StreetAddress VARCHAR(200) NOT NULL,
    PostalCode   VARCHAR(20) NOT NULL
); END;

IF OBJECT_ID('dbo.temp_MachineSpec') IS NULL BEGIN
CREATE TABLE dbo.temp_MachineSpec (
    MachineSerial    VARCHAR(50) NOT NULL PRIMARY KEY,
    Brand            VARCHAR(100) NOT NULL,
    PreciseModel     VARCHAR(200) NOT NULL,
    ApplianceModel   VARCHAR(100) NOT NULL,
    MaxLoadKg        FLOAT NOT NULL
); END;

-- Read the workbook as a binary blob
DECLARE @xlsx VARBINARY(MAX);
SELECT @xlsx = BulkColumn FROM OPENROWSET(BULK '/mssql-files/ceo_excel.xlsx', SINGLE_BLOB) AS f;

-- Locate the central directory of the ZIP archive
DECLARE @eocd INT = 0, @p INT = 1, @q INT;
WHILE 1 = 1
BEGIN
    SET @q = CHARINDEX(0x504B0506, @xlsx, @p);
    IF @q = 0 BREAK;
    SET @eocd = @q;
    SET @p = @q + 1;
END;
IF @eocd = 0 THROW 50020, 'The workbook is not a valid XLSX (zip directory not found).', 1;

-- Determine number of entries and position of the central directory
DECLARE @entries INT = dbo.temp_LittleEndian(@xlsx, @eocd + 10, 2);
DECLARE @cd INT = dbo.temp_LittleEndian(@xlsx, @eocd + 16, 4) + 1;

-- Helper function for little‑endian decoding (included once per session)
-- IF OBJECT_ID('dbo.temp_LittleEndian') IS NULL
-- BEGIN
--     CREATE FUNCTION dbo.temp_LittleEndian (@b VARBINARY(MAX), @pos INT, @n INT)
--     RETURNS BIGINT
--     AS
--     BEGIN
--         DECLARE @v BIGINT = 0, @k INT = @n;
--         WHILE @k > 0
--         BEGIN
--             SET @v = @v * 256 + CAST(SUBSTRING(@b, @pos + @k - 1, 1) AS INT);
--             SET @k -= 1;
--         END;
--         RETURN @v;
--     END;
-- END;

-- Temporary table for extracted entries
IF OBJECT_ID('dbo.temp_XlsxEntry') IS NULL BEGIN
CREATE TABLE dbo.temp_XlsxEntry (Name VARCHAR(200) PRIMARY KEY, Xml XML NULL);
END;

-- Extract the XML content of the relevant sheets
DECLARE @i INT = 0, @name VARCHAR(200), @method INT, @comp INT, @local INT, @data INT, @bin VARBINARY(MAX), @txt NVARCHAR(MAX);
WHILE @i < @entries
BEGIN
    SET @name   = CAST(SUBSTRING(@xlsx, @cd + 46, dbo.temp_LittleEndian(@xlsx, @cd + 28, 2)) AS VARCHAR(200));
    SET @method = dbo.temp_LittleEndian(@xlsx, @cd + 10, 2);
    SET @comp   = dbo.temp_LittleEndian(@xlsx, @cd + 20, 4);
    SET @local  = dbo.temp_LittleEndian(@xlsx, @cd + 42, 4) + 1;
    SET @data   = @local + 30 + dbo.temp_LittleEndian(@xlsx, @local + 26, 2) + dbo.temp_LittleEndian(@xlsx, @local + 28, 2);

    IF @name LIKE 'xl/worksheets/sheet%.xml' OR @name IN ('xl/sharedStrings.xml', 'xl/styles.xml')
    BEGIN
        IF @method = 8  -- deflated
            SET @bin = DECOMPRESS(0x1F8B08000000000000FF + SUBSTRING(@xlsx, @data, @comp) + SUBSTRING(@xlsx, @cd + 16, 4) + SUBSTRING(@xlsx, @cd + 24, 4));
        ELSE
            SET @bin = SUBSTRING(@xlsx, @data, @comp);

--         SET @txt = CAST(CAST(@bin AS VARCHAR(MAX)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 AS NVARCHAR(MAX));
--         SET @txt = SUBSTRING(@txt, CHARINDEX(N'?>', @txt) + 2, LEN(@txt));
--         SELECT @txt;
--         INSERT dbo.temp_XlsxEntry (Name, Xml) VALUES (@name, CAST(@txt AS XML));

        SET @txt = CAST(CAST(@bin AS VARCHAR(MAX)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 AS NVARCHAR(MAX));
        DECLARE @pos INT = CHARINDEX(N'?>', @txt);
        -- If the XML declaration is absent, start from the first character; otherwise skip past the declaration.
        SET @txt = SUBSTRING(@txt, CASE WHEN @pos > 0 THEN @pos + 2 ELSE 1 END, LEN(@txt));
        INSERT dbo.temp_XlsxEntry (Name, Xml) VALUES (@name, CAST(@txt AS XML));
    END;

    SET @cd = @cd + 46 + dbo.temp_LittleEndian(@xlsx, @cd + 28, 2) + dbo.temp_LittleEndian(@xlsx, @cd + 30, 2) + dbo.temp_LittleEndian(@xlsx, @cd + 32, 2);
    SET @i += 1;
END;

-- Extract shared strings (used for cell values of type 's')
IF OBJECT_ID('dbo.temp_XlsxString') IS NULL BEGIN
CREATE TABLE dbo.temp_XlsxString (Idx INT PRIMARY KEY, Txt NVARCHAR(400) NULL); END;
;WITH XMLNAMESPACES (DEFAULT 'http://schemas.openxmlformats.org/spreadsheetml/2006/main')
INSERT dbo.temp_XlsxString (Idx, Txt)
SELECT si.value('for $i in . return count(/sst/si[. << $i])', 'int'),
       si.value('string(.)', 'nvarchar(400)')
FROM dbo.temp_XlsxEntry AS z CROSS APPLY z.Xml.nodes('/sst/si') AS t(si)
WHERE z.Name = 'xl/sharedStrings.xml';

-- Build a table of cells
CREATE TABLE dbo.temp_XlsxCell (Sheet VARCHAR(200) NOT NULL, RowNo INT NOT NULL, ColNo INT NOT NULL, Val NVARCHAR(400) NULL,
                                PRIMARY KEY (Sheet, RowNo, ColNo));
;WITH XMLNAMESPACES (DEFAULT 'http://schemas.openxmlformats.org/spreadsheetml/2006/main'),
raw AS (
    SELECT z.Name AS Sheet,
           c.value('@r', 'varchar(10)') AS Ref,
           c.value('@t', 'varchar(10)') AS T,
           ISNULL(c.value('@s', 'int'), 0) AS S,
           CASE WHEN c.value('@t', 'varchar(10)') = 'inlineStr' THEN c.value('(is/t)[1]', 'nvarchar(400)')
           ELSE c.value('(v)[1]', 'nvarchar(400)') END AS V
    FROM dbo.temp_XlsxEntry AS z CROSS APPLY z.Xml.nodes('/worksheet/sheetData/row/c') AS t(c)
    WHERE z.Name LIKE 'xl/worksheets/sheet%.xml'
)
INSERT dbo.temp_XlsxCell (Sheet, RowNo, ColNo, Val)
SELECT r.Sheet,
       CAST(SUBSTRING(r.Ref, PATINDEX('%[0-9]%', r.Ref), 10) AS INT),
       ASCII(LEFT(r.Ref, 1)) - 64,
       CASE WHEN r.T = 's' THEN ss.Txt
            ELSE r.V END
FROM raw AS r
LEFT JOIN dbo.temp_XlsxString AS ss ON ss.Idx = CASE WHEN r.T = 's' THEN TRY_CAST(r.V AS INT) END;

-- Identify the two sheets by their header rows
DECLARE @sheetLocation VARCHAR(200) = (SELECT Sheet FROM dbo.temp_XlsxCell WHERE RowNo = 1 AND ColNo = 1 AND Val LIKE 'location_id%');
DECLARE @sheetMachine  VARCHAR(200) = (SELECT Sheet FROM dbo.temp_XlsxCell WHERE RowNo = 1 AND ColNo = 1 AND Val LIKE 'machine_serial%');
IF @sheetLocation IS NULL OR @sheetMachine IS NULL
    THROW 50021, 'Could not locate the required sheets by header text.', 1;

-- Load the location data (Sheet 1)
INSERT dbo.temp_LaundryLocation (LocationId, DistrictName, StreetAddress, PostalCode)
SELECT TRY_CONVERT(INT, MAX(CASE ColNo WHEN 1 THEN Val END)),
       LTRIM(RTRIM(MAX(CASE ColNo WHEN 2 THEN Val END))),
       LTRIM(RTRIM(MAX(CASE ColNo WHEN 3 THEN Val END))),
       LTRIM(RTRIM(MAX(CASE ColNo WHEN 4 THEN Val END)))
FROM dbo.temp_XlsxCell
WHERE Sheet = @sheetLocation AND RowNo > 1
GROUP BY RowNo
HAVING MAX(CASE ColNo WHEN 1 THEN Val END) IS NOT NULL;

-- Load the machine specs (Sheet 2)
INSERT dbo.temp_MachineSpec (MachineSerial, Brand, PreciseModel, ApplianceModel, MaxLoadKg)
SELECT LTRIM(RTRIM(MAX(CASE ColNo WHEN 1 THEN Val END))),
       LTRIM(RTRIM(MAX(CASE ColNo WHEN 2 THEN Val END))),
       LTRIM(RTRIM(MAX(CASE ColNo WHEN 3 THEN Val END))),
       LTRIM(RTRIM(MAX(CASE ColNo WHEN 4 THEN Val END))),
       TRY_CONVERT(FLOAT, MAX(CASE ColNo WHEN 5 THEN Val END))
FROM dbo.temp_XlsxCell
WHERE Sheet = @sheetMachine AND RowNo > 1
GROUP BY RowNo
HAVING MAX(CASE ColNo WHEN 1 THEN Val END) IS NOT NULL;

-- Clean up helper tables if temporary tables are not needed afterward
-- IF '$(KeepTemporary)' = '0'
-- BEGIN
--     DROP TABLE IF EXISTS dbo.temp_XlsxCell, dbo.temp_XlsxString, dbo.temp_XlsxEntry;
-- END;