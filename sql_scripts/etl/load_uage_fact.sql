DECLARE @n INT;

BEGIN TRY
    BEGIN TRANSACTION;

    SET IDENTITY_INSERT dbo.usage ON;
        -- Detect whether the column exists in the target table
    DECLARE @HasUsageDate BIT =
        CASE WHEN COL_LENGTH('dbo.usage', 'usage_date') IS NULL THEN 0 ELSE 1 END;
    -- Build the column list and SELECT list
    DECLARE @colList  NVARCHAR(MAX) = N'usage_id, machine_id, person_id, date_id, time_id, duration_minutes, ingredient_id, location_id, machine_load, satisfaction_level, ingredient_used, use_count';
    DECLARE @selList NVARCHAR(MAX) = N's.usage_id, m.machine_id, p.person_id, d.date_id, t.time_id, DATEDIFF(MINUTE, s.start_datetime, DATEADD(MINUTE, DATEDIFF(MINUTE, 0, s.duration), s.start_datetime)) AS duration_minutes, s.ingredient_id, l.location_id, s.load, satisfaction.level, CASE WHEN s.ingredient_id IS NULL THEN 0 ELSE 1 END AS ingredient_used, 1 AS use_count';

    -- Append the optional column if it exists
    IF @HasUsageDate = 1
    BEGIN
        SET @colList  = @colList  + N', usage_date';
        SET @selList = @selList + N', d.date';
    END

    -- Full statement
    DECLARE @sql NVARCHAR(MAX) = N'
        INSERT INTO dbo.usage
        (
            usage_id,
            machine_id,
            person_id,
            date_id,
            '+ IIF(@HasUsageDate = 1, N'usage_date,', N'') +N'
            time_id,
            duration_minutes,
            ingredient_id,
            location_id,
            machine_load,
            satisfaction_level,
            ingredient_used,
            use_count
        )
        SELECT
            s.usage_id,
            m.machine_id,
            p.person_id,                 -- SCD2 lookup – current person
            d.date_id,
            '+ IIF (@HasUsageDate = 1, 'd.date,', '') +N'
            t.time_id,
            DATEDIFF(MINUTE, s.start_datetime, DATEADD(MINUTE, DATEDIFF(MINUTE, 0, s.duration), s.start_datetime)) AS duration_minutes,
            s.ingredient_id,
            l.location_id,
            s.load,
            satisfaction.level,
            CASE WHEN s.ingredient_id IS NULL THEN 0 ELSE 1 END AS ingredient_used,
            1 AS use_count
        FROM Operational.dbo.usage s
            JOIN machine m ON m.machine_id = s.machine_id
            JOIN Operational.dbo.machine om ON om.machine_id = s.machine_id
            JOIN dbo.person p ON p.person_id = s.person_id AND p.is_current = 1
            JOIN dbo.date d ON d.date = CAST(s.start_datetime AS DATE)
            JOIN dbo.time t ON t.hour = DATEPART(HOUR, s.start_datetime)
            LEFT JOIN dbo.ingredient i ON i.ingredient_id = s.ingredient_id
            JOIN dbo.location l ON l.location_id = om.location_id
            JOIN Operational.dbo.satisfaction satisfaction ON s.usage_id = satisfaction.usage_id
        WHERE NOT EXISTS (SELECT 1 FROM usage WHERE usage.usage_id = s.usage_id);';

    EXEC sys.sp_executesql @sql;
    SET @n = @@ROWCOUNT;
    SET IDENTITY_INSERT dbo.usage OFF;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

SELECT 'FACT Usage: rows inserted' AS Step, @n AS RowsAffected;
GO