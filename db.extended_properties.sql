-- Adds or updates MS_Description; @columnName = NULL describes the table or view itself.
CREATE OR ALTER PROCEDURE dbo.SetDesc @objectName SYSNAME, @columnName SYSNAME = NULL, @description NVARCHAR(3750)
AS
BEGIN
  SET @objectName = LOWER(@objectName);
  SET @columnName = LOWER(@columnName);
  DECLARE @object_id INT = OBJECT_ID(N'dbo.' + QUOTENAME(@objectName));
  DECLARE @l1t NVARCHAR(128);
  SELECT @l1t = CASE type WHEN 'V' THEN N'VIEW' WHEN 'U' THEN N'TABLE' END
  FROM sys.objects
  WHERE object_id = @object_id;

  IF @l1t IS NULL
    THROW 50000, 'The specified dbo object does not exist or is not a table or view.', 1;

  -- COLUMNPROPERTY resolves columns for both tables and views.
  DECLARE @minor INT = CASE WHEN @columnName IS NULL THEN 0 ELSE COLUMNPROPERTY(@object_id, @columnName, 'ColumnId') END;
  IF @columnName IS NOT NULL AND @minor IS NULL
    THROW 50001, 'The specified column does not exist on the dbo object.', 1;

  DECLARE @exists BIT = CASE WHEN EXISTS (SELECT 1 FROM sys.extended_properties
                                          WHERE class = 1 AND name = N'MS_Description'
                                            AND major_id = @object_id AND minor_id = @minor)
                             THEN 1 ELSE 0 END;
  DECLARE @l2t VARCHAR(128) = CASE WHEN @columnName IS NULL THEN NULL ELSE 'COLUMN' END;

    IF @exists = 1
        EXEC sys.sp_updateextendedproperty @name = N'MS_Description', @value = @description,
             @level0type = N'SCHEMA', @level0name = N'dbo',
             @level1type = @l1t,      @level1name = @objectName,
             @level2type = @l2t,      @level2name = @columnName;
    ELSE
        EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = @description,
             @level0type = N'SCHEMA', @level0name = N'dbo',
             @level1type = @l1t,      @level1name = @objectName,
             @level2type = @l2t,      @level2name = @columnName;
END;
GO

-- ===================== PERSON =====================
EXEC dbo.SetDesc N'PERSON', NULL, N'Dimension table. One tuple describes one user of the laundry network.';
EXEC dbo.SetDesc N'PERSON', N'Person_Id',   N'Surrogate key. User Identifier.';
EXEC dbo.SetDesc N'PERSON', N'Pid',         N'Business key. Person Identification Number.';
EXEC dbo.SetDesc N'PERSON', N'Name',        N'Name of the User.';
EXEC dbo.SetDesc N'PERSON', N'Surname',     N'Surname of the User.';
EXEC dbo.SetDesc N'PERSON', N'Is_Current',  N'1 if information is current, otherwise 0 (SCD2 implementation).';

-- ===================== LOCATION =====================
EXEC dbo.SetDesc N'LOCATION', NULL, N'Dimension table. One tuple describes one laundry location.';
EXEC dbo.SetDesc N'LOCATION', N'Location_Id',              N'Surrogate key. Location Identifier.';
EXEC dbo.SetDesc N'LOCATION', N'District_Name',            N'District where the laundromat is located.';
EXEC dbo.SetDesc N'LOCATION', N'Postal_Code',              N'Postal Code of the location where the laundromat is located.';
EXEC dbo.SetDesc N'LOCATION', N'Street_And_Building_Number', N'Street and Building Number where the laundromat is located.';

-- ===================== MACHINE =====================
EXEC dbo.SetDesc N'MACHINE', NULL, N'Dimension table. One tuple describes an individual machine, that the laundry network owns.';
EXEC dbo.SetDesc N'MACHINE', N'Machine_Id',         N'Surrogate key. Machine Identifier.';
EXEC dbo.SetDesc N'MACHINE', N'Machine_Serial',     N'Business key. Unique machine model serial number.';
EXEC dbo.SetDesc N'MACHINE', N'Brand',              N'Brand of the machine.';
EXEC dbo.SetDesc N'MACHINE', N'Model',              N'Model of the machine.';
EXEC dbo.SetDesc N'MACHINE', N'Type',               N'Type of the machine. Allowed values: Washing Machine, Dryer.';
EXEC dbo.SetDesc N'MACHINE', N'Max_Load',           N'Maximum load the machine can take in kilograms.';

-- ===================== INGREDIENT =====================
EXEC dbo.SetDesc N'INGREDIENT', NULL, N'Dimension table. One tuple describes the ingredient that can be used in a washing machine cycle.';
EXEC dbo.SetDesc N'INGREDIENT', N'Ingredient_Id',      N'Surrogate key. Ingredient Identifier.';
EXEC dbo.SetDesc N'INGREDIENT', N'Name',               N'Business key. Full name of the ingredient.';
EXEC dbo.SetDesc N'INGREDIENT', N'Brand',              N'Brand of the ingredient.';
EXEC dbo.SetDesc N'INGREDIENT', N'Intensity',          N'Category of the intensity of the ingredient. Allowed values: Low, Medium, High.';

-- ===================== DATE =====================
EXEC dbo.SetDesc N'DATE', NULL, N'Dimension table. One tuple describes one day.';
EXEC dbo.SetDesc N'DATE', N'Date_Id',               N'Surrogate key. Date identifier.';
EXEC dbo.SetDesc N'DATE', N'Date',                  N'Calendar date.';
EXEC dbo.SetDesc N'DATE', N'Year',                  N'Year (4 digits).';
EXEC dbo.SetDesc N'DATE', N'Month',                 N'Month name (January, February, ..., December).';
EXEC dbo.SetDesc N'DATE', N'Month_No',              N'Month''s numeric value.';
EXEC dbo.SetDesc N'DATE', N'Day_Of_Week',           N'Day of week (Monday, Tuesday, ..., Sunday).';
EXEC dbo.SetDesc N'DATE', N'Day_Of_Week_No',        N'Weekday''s numeric value.';
EXEC dbo.SetDesc N'DATE', N'Working_Day',           N'Allowed values: day off, working day.';
EXEC dbo.SetDesc N'DATE', N'Vacation',              N'Vacation time characteristics. Allowed values: non-holiday, winter holiday, summer holiday.';
EXEC dbo.SetDesc N'DATE', N'Holiday',               N'Type of holiday. Allowed values: Christmas, Grandmother''s day, Grandfather''s day, etc.';
EXEC dbo.SetDesc N'DATE', N'Before_Holiday',        N'Allowed values: tomorrow is Grandmother''s day, tomorrow is Grandfather''s day, etc.';

-- ===================== TIME =====================
EXEC dbo.SetDesc N'TIME', NULL, N'Dimension table. One tuple describes one hour (independent of date).';
EXEC dbo.SetDesc N'TIME', N'Time_Id',   N'Surrogate key. Time identifier.';
EXEC dbo.SetDesc N'TIME', N'Hour',      N'Hour (values from 0 to 23).';
EXEC dbo.SetDesc N'TIME', N'Time_Of_Day', N'Time of day. Allowed values: between 0 and 8, between 9 and 12, between 13 and 15, between 16 and 20, between 21 and 23.';

-- ===================== USAGE =====================
EXEC dbo.SetDesc N'USAGE', NULL, N'Fact table. One tuple describes one fact of machine usage.';
EXEC dbo.SetDesc N'USAGE', N'Usage_Id',         N'Surrogate key. Usage Identifier.';
EXEC dbo.SetDesc N'USAGE', N'Machine_Id',       N'Foreign key from dimension table. Machine.';
EXEC dbo.SetDesc N'USAGE', N'Person_Id',        N'Foreign key from dimension table. Person.';
EXEC dbo.SetDesc N'USAGE', N'Date_Id',          N'Foreign key from dimension table. Start Date.';
EXEC dbo.SetDesc N'USAGE', N'Time_Id',          N'Foreign key from dimension table. Start Time.';
EXEC dbo.SetDesc N'USAGE', N'Duration_Minutes', N'Length of machine cycle in minutes.';
EXEC dbo.SetDesc N'USAGE', N'Ingredient_Id',    N'Foreign key from dimension table. Ingredient.';
EXEC dbo.SetDesc N'USAGE', N'Location_Id',      N'Foreign key from dimension table. Location.';
EXEC dbo.SetDesc N'USAGE', N'Machine_Load',     N'Actual Weight of the load in the machine.';
EXEC dbo.SetDesc N'USAGE', N'Satisfaction_Level', N'Allowed values: (1-5).';
EXEC dbo.SetDesc N'USAGE', N'Ingredient_Used',  N'0 if ingredient_id is null else 1';
EXEC dbo.SetDesc N'USAGE', N'Use_Count',        N'Always 1.';