-- =============================================
-- View: vw_OrderSummary
-- Propósito: Resumen de órdenes con información de cliente y totales
-- Autor: Dev Team
-- Fecha: 2023-02-20
-- =============================================
CREATE VIEW vw_OrderSummary
AS
    SELECT
        o.OrderID,
        o.OrderNumber,
        o.OrderDate,
        o.Status,
        -- Datos sensibles del cliente expuestos directamente
        c.CustomerID,
        c.FullName,
        c.Email,
        c.Phone,
        c.CreditCardLastFour,
        c.NationalID,           -- Dato sensible sin enmascarar
        -- Cálculos inline (repetidos en múltiples vistas)
        SUM(od.Quantity * od.UnitPrice) AS Subtotal,
        SUM(od.Quantity * od.UnitPrice) * 0.18 AS Tax,     -- Tasa fija hardcoded
        SUM(od.Quantity * od.UnitPrice) * 1.18 AS Total,
        COUNT(od.OrderDetailID) AS TotalItems,
        -- Subconsulta correlacionada en vista (costosa)
        (SELECT TOP 1 p.CategoryName
         FROM OrderDetails od2
         INNER JOIN Products p ON p.ProductID = od2.ProductID
         WHERE od2.OrderID = o.OrderID
         ORDER BY od2.Quantity DESC) AS TopCategory,
        o.ShippingAddress,
        o.CreatedDate,
        o.ModifiedDate
    FROM Orders o
    INNER JOIN Customers c ON c.CustomerID = o.CustomerID
    INNER JOIN OrderDetails od ON od.OrderID = o.OrderID
    -- Sin filtro: incluye todos los estados, incluyendo borrados lógicos
    GROUP BY
        o.OrderID, o.OrderNumber, o.OrderDate, o.Status,
        c.CustomerID, c.FullName, c.Email, c.Phone,
        c.CreditCardLastFour, c.NationalID,
        o.ShippingAddress, o.CreatedDate, o.ModifiedDate
GO
