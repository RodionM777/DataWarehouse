DECLARE @n INT;

BEGIN TRY
    BEGIN TRANSACTION;

    SET IDENTITY_INSERT dbo.usage ON;
    INSERT INTO dbo.usage
    (
        usage_id,
        machine_id,
        person_id,
        date_id,
        usage_date,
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
        d.date,
        t.time_id,
        DATEDIFF(MINUTE, s.start_datetime, DATEADD(MINUTE, DATEDIFF(MINUTE, 0, s.duration), s.start_datetime)) AS duration_minutes,
        s.ingredient_id,
        l.location_id,
        s.load,
        satisfaction.level,
        CASE WHEN s.ingredient_id IS NULL THEN 0 ELSE 1 END AS ingredient_used,
        1 AS use_count
    FROM Operational.dbo.usage s
        -- actual machine used
        JOIN machine m
            ON m.machine_id = s.machine_id

        -- machine location link
        JOIN Operational.dbo.machine om
            ON om.machine_id = s.machine_id

        -- lookup the *current* person record (SCD2)
        JOIN dbo.person p
            ON p.person_id = s.person_id
           AND p.is_current = 1

        -- lookup date part of the start timestamp
        JOIN dbo.date d
            ON d.date = CAST(s.start_datetime AS DATE)

        -- lookup hour part of the start timestamp
        JOIN dbo.time t
            ON t.hour = DATEPART(HOUR, s.start_datetime)

        -- lookup ingredient (nullable)
        LEFT JOIN dbo.ingredient i
            ON i.ingredient_id = s.ingredient_id

        -- lookup location by its surrogate key
        JOIN dbo.location l
            ON l.location_id = om.location_id

        -- lookup satisfaction
        JOIN Operational.dbo.satisfaction satisfaction
            ON s.usage_id = satisfaction.usage_id
    WHERE NOT EXISTS (SELECT 1 FROM usage WHERE usage.usage_id = s.usage_id)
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