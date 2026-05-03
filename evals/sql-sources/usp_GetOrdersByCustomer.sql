-- =============================================
-- Stored Procedure: usp_GetOrdersByCustomer
-- Propósito: Recuperar órdenes de un cliente con filtros
-- Autor: Dev Team
-- Fecha: 2023-03-10
-- =============================================
CREATE PROCEDURE usp_GetOrdersByCustomer
    @CustomerID   INT,
    @StartDate    DATETIME = NULL,
    @EndDate      DATETIME = NULL,
    @StatusFilter NVARCHAR(20) = NULL,
    @PageNumber   INT = 1,
    @PageSize     INT = 50
AS
BEGIN
    SET NOCOUNT ON

    -- Defaults de rango de fechas
    IF @StartDate IS NULL SET @StartDate = DATEADD(DAY, -90, GETDATE())
    IF @EndDate   IS NULL SET @EndDate   = GETDATE()

    -- SELECT * sin especificar columnas
    SELECT *
    FROM Orders o
    -- Función en WHERE (non-SARGable)
    WHERE YEAR(o.OrderDate) = YEAR(@StartDate)
      AND o.CustomerID = @CustomerID
      AND (@StatusFilter IS NULL OR o.Status = @StatusFilter)

    -- Subconsulta correlacionada ineficiente
    SELECT o.OrderID,
           o.OrderDate,
           o.TotalAmount,
           (SELECT SUM(od.Quantity * od.UnitPrice)
            FROM OrderDetails od
            WHERE od.OrderID = o.OrderID) AS Subtotal,
           (SELECT COUNT(*)
            FROM OrderDetails od2
            WHERE od2.OrderID = o.OrderID) AS TotalItems
    FROM Orders o
    WHERE o.CustomerID = @CustomerID
    ORDER BY o.OrderDate DESC
    OFFSET (@PageNumber - 1) * @PageSize ROWS
    FETCH NEXT @PageSize ROWS ONLY
END
GO
