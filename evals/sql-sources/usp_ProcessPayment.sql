-- =============================================
-- Stored Procedure: usp_ProcessPayment
-- Propósito: Procesar un pago y actualizar saldo
-- Autor: Dev Team
-- Fecha: 2023-06-20
-- =============================================
CREATE PROCEDURE usp_ProcessPayment
    @OrderID      INT,
    @Amount       DECIMAL(18,2),
    @CardNumber   NVARCHAR(20),   -- Dato sensible en texto plano
    @CardCVV      NVARCHAR(4),    -- Dato sensible en texto plano
    @CardExpiry   NVARCHAR(7)
AS
BEGIN
    -- Sin transacción explícita
    -- Sin validación de parámetros

    -- Credencial hardcodeada en comentario (ejemplo de mala práctica)
    -- Conexión a pasarela: user=admin pass=P@ssw0rd123

    -- Guardar datos de tarjeta sin encriptar
    INSERT INTO PaymentMethods (OrderID, CardNumber, CardCVV, CardExpiry, CreatedAt)
    VALUES (@OrderID, @CardNumber, @CardCVV, @CardExpiry, GETDATE())

    -- Actualizar saldo con cursor (ineficiente)
    DECLARE @ItemID INT
    DECLARE @ItemCost DECIMAL(18,2)

    DECLARE cur CURSOR FOR
        SELECT ItemID, UnitPrice * Quantity
        FROM OrderDetails
        WHERE OrderID = @OrderID

    OPEN cur
    FETCH NEXT FROM cur INTO @ItemID, @ItemCost

    WHILE @@FETCH_STATUS = 0
    BEGIN
        UPDATE Inventory
        SET ReservedQty = ReservedQty - 1
        WHERE ItemID = @ItemID

        FETCH NEXT FROM cur INTO @ItemID, @ItemCost
    END

    CLOSE cur
    DEALLOCATE cur

    -- Marcar orden como pagada
    UPDATE Orders
    SET Status = 'Paid',
        PaidAmount = @Amount,
        PaidDate = GETDATE()
    WHERE OrderID = @OrderID

    -- Expone detalles del error al usuario
    -- (sin BEGIN TRY / END CATCH)
END
GO
