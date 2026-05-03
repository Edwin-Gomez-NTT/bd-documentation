-- =============================================
-- Function: fn_CalculateCustomerDiscount
-- Propósito: Calcular descuento según historial de compras del cliente
-- Tipo: Scalar Function
-- Autor: Dev Team
-- Fecha: 2023-04-05
-- =============================================
CREATE FUNCTION dbo.fn_CalculateCustomerDiscount
(
    @CustomerID INT
)
RETURNS DECIMAL(5,2)
AS
BEGIN
    DECLARE @Discount DECIMAL(5,2) = 0
    DECLARE @TotalPurchases DECIMAL(18,2)
    DECLARE @OrderCount INT

    -- Subconsultas múltiples que podrían unificarse
    SELECT @TotalPurchases = SUM(TotalAmount)
    FROM Orders
    WHERE CustomerID = @CustomerID
      AND Status = 'Completed'

    SELECT @OrderCount = COUNT(*)
    FROM Orders
    WHERE CustomerID = @CustomerID
      AND Status = 'Completed'

    -- Lógica de descuento (hardcoded sin tabla de configuración)
    IF @TotalPurchases >= 10000
        SET @Discount = 15.00
    ELSE IF @TotalPurchases >= 5000
        SET @Discount = 10.00
    ELSE IF @TotalPurchases >= 1000
        SET @Discount = 5.00
    ELSE IF @OrderCount >= 10
        SET @Discount = 3.00

    -- Sin manejo de NULL (si CustomerID no existe retorna 0 sin avisar)
    RETURN @Discount
END
GO

-- =============================================
-- Function: fn_GetCustomerFullAddress
-- Propósito: Construir dirección completa formateada
-- Tipo: Scalar Function
-- Autor: Dev Team
-- Fecha: 2023-04-10
-- =============================================
CREATE FUNCTION dbo.fn_GetCustomerFullAddress
(
    @CustomerID INT
)
RETURNS NVARCHAR(500)
AS
BEGIN
    DECLARE @Address NVARCHAR(500)

    -- CONCAT sin ISNULL puede devolver NULL si algún campo es nulo
    SELECT @Address = Street + ', ' + City + ', ' + State + ' ' + ZipCode + ', ' + Country
    FROM Customers
    WHERE CustomerID = @CustomerID

    RETURN @Address
END
GO
