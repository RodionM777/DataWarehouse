DECLARE @n INT;

BEGIN TRY
    BEGIN TRANSACTION;

    INSERT INTO person (pid, name, surname, is_current)
    SELECT person_id, name, surname, 0
    FROM Operational.dbo.person AS o
    WHERE NOT EXISTS (
        SELECT 1 FROM person p
                 WHERE p.pid = o.person_id
                   AND o.name = p.name
                   AND o.surname = p.surname
                   AND p.is_current = 1
    )
    SET @n = @@ROWCOUNT;

    ;WITH newest AS (
        SELECT pid, MAX(person_id) AS [max] FROM person
        GROUP BY pid
    )
    UPDATE person
    SET is_current = CASE WHEN [max] = person_id THEN 1 ELSE 0 END
    FROM person INNER JOIN newest ON person.pid = newest.pid;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

SELECT 'DIM Person: rows inserted' AS Step, @n AS RowsAffected;
GO