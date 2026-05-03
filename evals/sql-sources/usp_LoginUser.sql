-- =============================================
-- Stored Procedure: usp_LoginUser
-- Propósito: Autenticar usuarios en el sistema
-- Autor: Dev Team
-- Fecha: 2023-01-15
-- =============================================
CREATE PROCEDURE usp_LoginUser
    @Username NVARCHAR(100),
    @Password NVARCHAR(100)
AS
BEGIN
    DECLARE @SQL NVARCHAR(MAX)
    DECLARE @UserID INT

    -- ALERTA: Concatenación directa de parámetros (SQL Injection)
    SET @SQL = 'SELECT UserID, Username, Email, Role FROM Users WHERE Username = ''' + @Username + ''' AND Password = ''' + @Password + ''''
    EXEC(@SQL)

    -- Registro de acceso sin manejo de errores
    INSERT INTO AccessLog (Username, LoginDate, IPAddress)
    VALUES (@Username, GETDATE(), '0.0.0.0')
END
GO
