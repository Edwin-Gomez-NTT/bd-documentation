-- =============================================
-- Trigger: trg_Orders_AfterInsertUpdate
-- Propósito: Auditar cambios en la tabla Orders y enviar notificaciones
-- Autor: Dev Team
-- Fecha: 2023-05-01
-- =============================================
CREATE TRIGGER trg_Orders_AfterInsertUpdate
ON Orders
AFTER INSERT, UPDATE
AS
BEGIN
    -- Sin SET NOCOUNT ON: genera resultsets no deseados
    DECLARE @OrderID INT
    DECLARE @OldStatus NVARCHAR(20)
    DECLARE @NewStatus NVARCHAR(20)

    -- Cursor dentro de trigger (muy peligroso para performance)
    DECLARE cur CURSOR FOR
        SELECT i.OrderID, d.Status, i.Status
        FROM inserted i
        LEFT JOIN deleted d ON d.OrderID = i.OrderID

    OPEN cur
    FETCH NEXT FROM cur INTO @OrderID, @OldStatus, @NewStatus

    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- Registrar en auditoría
        INSERT INTO OrderAuditLog (OrderID, OldStatus, NewStatus, ChangedBy, ChangedDate)
        VALUES (@OrderID, @OldStatus, @NewStatus, SYSTEM_USER, GETDATE())

        -- Llamada a SP externo dentro del trigger (aumenta tiempo de bloqueo)
        IF @NewStatus = 'Shipped'
        BEGIN
            EXEC usp_SendShipmentEmail @OrderID
        END

        IF @NewStatus = 'Cancelled'
        BEGIN
            -- Sin manejo de errores: si falla rollback automático
            EXEC usp_RestoreInventory @OrderID
            EXEC usp_RefundPayment @OrderID
        END

        FETCH NEXT FROM cur INTO @OrderID, @OldStatus, @NewStatus
    END

    CLOSE cur
    DEALLOCATE cur
END
GO
