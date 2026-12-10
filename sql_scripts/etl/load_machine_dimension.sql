DECLARE @n INT;

BEGIN TRY
    BEGIN TRANSACTION;

    SET IDENTITY_INSERT machine ON;
    INSERT INTO machine (machine_id, machine_serial, brand, model, type, max_load)
    SELECT o.machine_id, o.machine_serial, brand, precise_model, appliance_model, max_load_kg
    FROM Operational.dbo.machine AS o
    INNER JOIN temp_MachineSpec t ON o.machine_serial = t.machine_serial
    WHERE NOT EXISTS (SELECT 1 FROM machine WHERE o.machine_id = machine.machine_id)
    SET @n = @@ROWCOUNT;
    SET IDENTITY_INSERT machine OFF;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

SELECT 'DIM Machine: rows inserted' AS Step, @n AS RowsAffected;
GO