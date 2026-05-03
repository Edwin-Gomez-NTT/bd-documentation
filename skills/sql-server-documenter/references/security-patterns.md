# Patrones de Seguridad SQL - OWASP

## SQL Injection - Patrones Inseguros

### 🚨 CRÍTICO - Concatenación Directa

```sql
-- INSEGURO
DECLARE @sql NVARCHAR(MAX) = 'SELECT * FROM Users WHERE Username = ''' + @UserInput + ''''
EXEC(@sql)

-- INSEGURO
EXEC('SELECT * FROM Products WHERE Category = ''' + @Category + '''')
```

**Riesgo**: Permite ejecución arbitraria de código SQL.

**Solución**:
```sql
-- SEGURO - Usar sp_executesql con parámetros
DECLARE @sql NVARCHAR(MAX) = N'SELECT * FROM Users WHERE Username = @Username'
EXEC sp_executesql @sql, N'@Username NVARCHAR(100)', @Username = @UserInput

-- SEGURO - Parámetros directos
SELECT * FROM Users WHERE Username = @UserInput
```

### 🚨 CRÍTICO - Dynamic SQL sin Parametrización

```sql
-- INSEGURO
SET @Query = 'DELETE FROM Orders WHERE OrderID = ' + CAST(@OrderID AS VARCHAR)
EXEC(@Query)
```

**Solución**:
```sql
-- SEGURO
DELETE FROM Orders WHERE OrderID = @OrderID
```

## Validación de Entrada

### ⚠️ ALTO - Falta de Validación

```sql
-- INSEGURO - No valida entrada
CREATE PROCEDURE usp_GetUser @UserID INT
AS
BEGIN
    SELECT * FROM Users WHERE UserID = @UserID
END
```

**Solución**:
```sql
-- SEGURO - Con validación
CREATE PROCEDURE usp_GetUser @UserID INT
AS
BEGIN
    -- Validar entrada
    IF @UserID IS NULL OR @UserID <= 0
    BEGIN
        RAISERROR('UserID inválido', 16, 1)
        RETURN
    END
    
    -- Validar que existe
    IF NOT EXISTS (SELECT 1 FROM Users WHERE UserID = @UserID)
    BEGIN
        RAISERROR('Usuario no encontrado', 16, 1)
        RETURN
    END
    
    SELECT UserID, Username, Email, CreatedDate 
    FROM Users 
    WHERE UserID = @UserID
END
```

## Control de Acceso

### ⚠️ ALTO - Permisos Excesivos

```sql
-- INSEGURO
EXECUTE AS LOGIN = 'sa'
-- código aquí
REVERT

-- INSEGURO
GRANT ALL PRIVILEGES ON DATABASE::MyDB TO [AppUser]
```

**Solución**:
```sql
-- SEGURO - Principio de menor privilegio
GRANT SELECT, INSERT, UPDATE ON dbo.Orders TO [AppUser]
GRANT EXECUTE ON dbo.usp_ProcessOrder TO [AppUser]

-- SEGURO - Usar roles específicos
CREATE ROLE OrderProcessors
GRANT EXECUTE ON dbo.usp_ProcessOrder TO OrderProcessors
ALTER ROLE OrderProcessors ADD MEMBER [AppUser]
```

### 🔒 Row-Level Security (SQL Server 2016+)

```sql
-- Implementar seguridad a nivel de fila
CREATE FUNCTION dbo.fn_SecurityPredicate(@TenantID INT)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN SELECT 1 AS AccessResult
WHERE @TenantID = CAST(SESSION_CONTEXT(N'TenantID') AS INT)

CREATE SECURITY POLICY TenantFilter
ADD FILTER PREDICATE dbo.fn_SecurityPredicate(TenantID) ON dbo.Orders
WITH (STATE = ON)
```

## Protección de Datos Sensibles

### 🔒 MEDIO - Datos en Texto Plano

```sql
-- INSEGURO
CREATE TABLE Users (
    UserID INT,
    Password NVARCHAR(100), -- Texto plano
    SSN NVARCHAR(11)         -- Sin encriptar
)
```

**Solución**:
```sql
-- SEGURO - Always Encrypted (SQL Server 2016+)
CREATE TABLE Users (
    UserID INT,
    PasswordHash VARBINARY(64), -- Hash con sal
    SSN NVARCHAR(11) ENCRYPTED WITH (
        COLUMN_ENCRYPTION_KEY = CEK_Auto,
        ENCRYPTION_TYPE = DETERMINISTIC,
        ALGORITHM = 'AEAD_AES_256_CBC_HMAC_SHA_256'
    )
)

-- Usar hashing apropiado
-- En el código: HASHBYTES('SHA2_256', @Password + @Salt)
```

### 🔒 Dynamic Data Masking

```sql
-- Enmascarar datos sensibles
ALTER TABLE Users
ALTER COLUMN Email ADD MASKED WITH (FUNCTION = 'email()')

ALTER TABLE Users  
ALTER COLUMN SSN ADD MASKED WITH (FUNCTION = 'partial(0,"XXX-XX-",4)')
```

## Manejo de Errores

### ⚠️ MEDIO - Exposición de Información

```sql
-- INSEGURO - Expone detalles internos
BEGIN TRY
    -- código
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER(), ERROR_MESSAGE(), ERROR_LINE()
END CATCH
```

**Solución**:
```sql
-- SEGURO - Registrar detalles, retornar mensaje genérico
BEGIN TRY
    -- código
END TRY
BEGIN CATCH
    -- Registrar en tabla de auditoría
    INSERT INTO ErrorLog (ErrorDate, ErrorNumber, ErrorMessage, ErrorLine)
    VALUES (GETDATE(), ERROR_NUMBER(), ERROR_MESSAGE(), ERROR_LINE())
    
    -- Retornar mensaje genérico al usuario
    RAISERROR('Ha ocurrido un error. Contacte al administrador.', 16, 1)
END CATCH
```

## Auditoría y Logging

### 📊 Recomendado - Implementar Auditoría

```sql
-- Crear tabla de auditoría
CREATE TABLE AuditLog (
    AuditID BIGINT IDENTITY PRIMARY KEY,
    TableName NVARCHAR(128),
    Operation NVARCHAR(10),
    UserName NVARCHAR(128) DEFAULT SYSTEM_USER,
    OperationDate DATETIME2 DEFAULT SYSDATETIME(),
    OldValues NVARCHAR(MAX),
    NewValues NVARCHAR(MAX)
)

-- Trigger de auditoría
CREATE TRIGGER trg_Users_Audit
ON Users
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON
    
    DECLARE @Operation NVARCHAR(10)
    IF EXISTS (SELECT * FROM inserted) AND EXISTS (SELECT * FROM deleted)
        SET @Operation = 'UPDATE'
    ELSE IF EXISTS (SELECT * FROM inserted)
        SET @Operation = 'INSERT'
    ELSE
        SET @Operation = 'DELETE'
    
    INSERT INTO AuditLog (TableName, Operation, OldValues, NewValues)
    SELECT 
        'Users',
        @Operation,
        (SELECT * FROM deleted FOR JSON AUTO),
        (SELECT * FROM inserted FOR JSON AUTO)
END
```

## Patrones de Código Seguro

### ✅ Stored Procedure Seguro - Template

```sql
CREATE PROCEDURE dbo.usp_SecureTemplate
    @InputParam NVARCHAR(100),
    @UserID INT
AS
BEGIN
    SET NOCOUNT ON
    
    -- 1. Validación de parámetros
    IF @InputParam IS NULL OR LEN(@InputParam) = 0
    BEGIN
        RAISERROR('Parámetro requerido', 16, 1)
        RETURN -1
    END
    
    IF @UserID IS NULL OR @UserID <= 0
    BEGIN
        RAISERROR('UserID inválido', 16, 1)
        RETURN -1
    END
    
    -- 2. Variables locales
    DECLARE @ErrorMessage NVARCHAR(4000)
    DECLARE @ErrorSeverity INT
    DECLARE @RowsAffected INT
    
    BEGIN TRY
        BEGIN TRANSACTION
        
        -- 3. Verificar permisos/autorización
        IF NOT EXISTS (SELECT 1 FROM Users WHERE UserID = @UserID AND IsActive = 1)
        BEGIN
            RAISERROR('Usuario no autorizado', 16, 1)
            RETURN -1
        END
        
        -- 4. Lógica principal con parámetros
        UPDATE Orders
        SET Status = @InputParam,
            ModifiedDate = SYSDATETIME(),
            ModifiedBy = @UserID
        WHERE OrderID IN (
            SELECT OrderID 
            FROM OrderPermissions 
            WHERE UserID = @UserID
        )
        
        SET @RowsAffected = @@ROWCOUNT
        
        -- 5. Auditoría
        INSERT INTO AuditLog (TableName, Operation, UserID, RowsAffected)
        VALUES ('Orders', 'UPDATE', @UserID, @RowsAffected)
        
        COMMIT TRANSACTION
        
        -- 6. Retornar resultado
        RETURN 0
        
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION
        
        -- Log detallado interno
        INSERT INTO ErrorLog (ErrorMessage, ErrorLine, ErrorProcedure)
        VALUES (ERROR_MESSAGE(), ERROR_LINE(), ERROR_PROCEDURE())
        
        -- Mensaje genérico al usuario
        RAISERROR('Error al procesar la solicitud', 16, 1)
        RETURN -1
    END CATCH
END
GO
```

## Checklist de Seguridad

### Para cada objeto SQL, verificar:

- [ ] **No hay concatenación de strings para SQL dinámico**
- [ ] **Parámetros validados (NULL, rangos, longitud)**
- [ ] **Usa parámetros en lugar de EXECUTE()**
- [ ] **Permisos siguiendo principio de menor privilegio**
- [ ] **No hay credenciales hardcodeadas**
- [ ] **Datos sensibles encriptados o enmascarados**
- [ ] **Manejo de errores sin exponer detalles internos**
- [ ] **Transacciones implementadas correctamente**
- [ ] **Auditoría de operaciones críticas**
- [ ] **No usa SELECT * (especificar columnas)**
- [ ] **Indices apropiados para consultas**
- [ ] **No hay dependencias de objetos deprecated**

## Referencias

- OWASP SQL Injection: https://owasp.org/www-community/attacks/SQL_Injection
- OWASP Top 10 2021: https://owasp.org/Top10/
- Microsoft SQL Security: https://docs.microsoft.com/en-us/sql/relational-databases/security/
- CWE-89 (SQL Injection): https://cwe.mitre.org/data/definitions/89.html
