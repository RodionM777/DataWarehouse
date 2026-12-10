DECLARE @n INT;

BEGIN TRY
    BEGIN TRANSACTION;

    SET IDENTITY_INSERT location ON;
    INSERT INTO location (location_id, district_name, postal_code, street_and_building_number)
    SELECT o.location_id, t.district_name, t.postal_code, t.street_address
    FROM Operational.dbo.location AS o
    INNER JOIN temp_LaundryLocation t ON o.location_id = t.location_id
    WHERE NOT EXISTS (SELECT 1 FROM location WHERE o.location_id = location.location_id)
    SET @n = @@ROWCOUNT;
    SET IDENTITY_INSERT location OFF;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

SELECT 'DIM Location: rows inserted' AS Step, @n AS RowsAffected;
GO