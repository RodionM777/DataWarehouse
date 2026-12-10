DECLARE @n INT;

BEGIN TRY
    BEGIN TRANSACTION;

    SET IDENTITY_INSERT ingredient ON;
    INSERT INTO ingredient (ingredient_id, name, brand, intensity)
    SELECT o.ingredient_id, name, LEFT(name, CHARINDEX(' ', name)), intensity
    FROM Operational.dbo.ingredient AS o
    WHERE NOT EXISTS (SELECT 1 FROM ingredient WHERE o.ingredient_id = ingredient.ingredient_id)
    SET @n = @@ROWCOUNT;
    SET IDENTITY_INSERT ingredient OFF;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

SELECT 'DIM Ingredient: rows inserted' AS Step, @n AS RowsAffected;
GO