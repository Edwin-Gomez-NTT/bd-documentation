# Ejemplo: usp_GetCustomerOrders

## Información General

- **Tipo**: Stored Procedure
- **Nombre completo**: dbo.usp_GetCustomerOrders
- **Versión SQL Server**: SQL Server 2019
- **Última actualización**: 29 de abril de 2026

## Descripción

Stored procedure que recupera las órdenes de un cliente específico dentro de un rango de fechas, incluyendo detalles de productos y totales calculados. Permite filtrado opcional por estado de orden.

## Definición

### Parámetros de Entrada

| Parámetro | Tipo | Obligatorio | Descripción |
|-----------|------|-------------|-------------|
| @CustomerID | INT | Sí | ID único del cliente |
| @StartDate | DATETIME | No | Fecha inicial del rango (default: 30 días atrás) |
| @EndDate | DATETIME | No | Fecha final del rango (default: hoy) |
| @Status | NVARCHAR(20) | No | Filtro de estado ('Pending', 'Processing', 'Completed', 'Cancelled') |

### Parámetros de Salida / Retorno

Retorna un resultset con las siguientes columnas:
- OrderID, OrderDate, OrderNumber, Status
- TotalAmount, TotalItems, ShippingAddress
- Producto y cantidad por orden

Código de retorno:
- 0: Éxito
- -1: Error de validación o ejecución

### Dependencias

**Tablas utilizadas:**
- dbo.Orders (lectura)
- dbo.OrderDetails (lectura)
- dbo.Customers (lectura)
- dbo.Products (lectura)

**Objetos referenciados:**
- Ninguno

## Lógica de Ejecución

1. **Validación de parámetros de entrada**
   - Verifica que @CustomerID no sea NULL y sea mayor a 0
   - Establece valores por defecto para @StartDate y @EndDate si son NULL

2. **Verificación de existencia del cliente**
   - Valida que el cliente exista y esté activo en la tabla Customers

3. **Construcción de query con filtros dinámicos**
   - Aplica filtro de rango de fechas
   - Aplica filtro de estado si se proporciona

4. **Recuperación de datos con JOINs**
   - JOIN con OrderDetails para obtener items
   - JOIN con Products para nombres de producto
   - Cálculo de totales agregados

5. **Manejo de errores**
   - Captura excepciones y registra en tabla de logs
   - Retorna mensaje genérico al usuario

## Análisis de Seguridad

### Vulnerabilidades Identificadas

#### 🚨 CRÍTICA: SQL Injection en filtro dinámico

**Ubicación**: Línea 34
```sql
SET @SQL = 'SELECT * FROM Orders WHERE CustomerID = ' + CAST(@CustomerID AS VARCHAR)
EXEC(@SQL)
```

**Impacto**: Un atacante podría inyectar código SQL malicioso a través del parámetro @CustomerID.

**Recomendación**: Usar parámetros en lugar de concatenación:
```sql
EXEC sp_executesql @SQL, N'@CustomerID INT', @CustomerID
```

#### ⚠️ ALTA: SELECT * expone columnas innecesarias

**Ubicación**: Línea 34
```sql
SELECT * FROM Orders
```

**Impacto**: Expone datos sensibles no necesarios (ej. InternalNotes, DiscountCode).

**Recomendación**: Especificar columnas explícitamente:
```sql
SELECT OrderID, OrderDate, OrderNumber, Status, TotalAmount FROM Orders
```

#### ⚠️ MEDIA: Falta de validación de rangos de fecha

**Ubicación**: Líneas 18-19

**Impacto**: Permite rangos de fechas excesivamente amplios que pueden causar problemas de performance.

**Recomendación**: Limitar el rango máximo permitido:
```sql
IF DATEDIFF(DAY, @StartDate, @EndDate) > 365
BEGIN
    RAISERROR('El rango de fechas no puede exceder 1 año', 16, 1)
    RETURN -1
END
```

### Recomendaciones de Seguridad

1. **Implementar parametrización completa**
   - Eliminar toda concatenación de strings en SQL dinámico
   - Usar sp_executesql con parámetros tipados

2. **Validación de entrada robusta**
   - Validar rangos de valores permitidos
   - Implementar whitelist para el parámetro @Status
   - Sanitizar inputs antes de uso

3. **Principio de menor privilegio**
   ```sql
   -- En lugar de:
   GRANT EXECUTE ON dbo.usp_GetCustomerOrders TO [PublicRole]
   
   -- Usar:
   GRANT EXECUTE ON dbo.usp_GetCustomerOrders TO [CustomerServiceRole]
   ```

4. **Auditoría de acceso**
   - Registrar accesos a datos sensibles de clientes
   - Implementar trigger de auditoría en tabla Customers

5. **Enmascaramiento de datos (SQL Server 2016+)**
   ```sql
   ALTER TABLE Customers
   ALTER COLUMN CreditCardNumber ADD MASKED WITH (FUNCTION = 'partial(0,"XXXX-XXXX-XXXX-",4)')
   ```

## Recomendaciones de Optimización

### Performance

1. **Crear índice compuesto en Orders**
   ```sql
   CREATE INDEX IX_Orders_CustomerID_OrderDate 
   ON Orders(CustomerID, OrderDate)
   INCLUDE (OrderNumber, Status, TotalAmount)
   ```
   **Impacto**: Reduce de Table Scan a Index Seek, mejora 80% en consultas

2. **Evitar subconsulta correlacionada**
   
   **Actual** (línea 42):
   ```sql
   SELECT OrderID, 
          (SELECT SUM(Quantity) FROM OrderDetails WHERE OrderID = o.OrderID) AS TotalItems
   FROM Orders o
   ```
   
   **Optimizado**:
   ```sql
   SELECT o.OrderID, SUM(od.Quantity) AS TotalItems
   FROM Orders o
   LEFT JOIN OrderDetails od ON o.OrderID = od.OrderID
   GROUP BY o.OrderID
   ```

3. **Añadir OPTION (RECOMPILE) para parámetros variables**
   - El parámetro @Status es opcional y causa parameter sniffing
   ```sql
   SELECT ... FROM Orders
   WHERE ...
   OPTION (RECOMPILE)
   ```

4. **Implementar paginación**
   - Si se esperan muchos resultados, añadir parámetros @PageNumber y @PageSize
   ```sql
   OFFSET (@PageNumber - 1) * @PageSize ROWS
   FETCH NEXT @PageSize ROWS ONLY
   ```

### Mantenibilidad

1. **Mejorar nombres de variables**
   - Cambiar `@SQL` por `@DynamicQuery`
   - Usar nombres descriptivos para variables temporales

2. **Añadir comentarios explicativos**
   - Documentar lógica compleja
   - Explicar por qué se toman ciertas decisiones

3. **Extraer lógica de validación a función**
   ```sql
   CREATE FUNCTION dbo.fn_ValidateDateRange(@StartDate DATETIME, @EndDate DATETIME)
   RETURNS BIT
   AS
   BEGIN
       IF @StartDate > @EndDate OR DATEDIFF(DAY, @StartDate, @EndDate) > 365
           RETURN 0
       RETURN 1
   END
   ```

4. **Separar concerns**
   - Considerar dividir en dos SPs: uno para validación, otro para data retrieval

### Compatibilidad (SQL Server 2019)

1. **Aprovechar características modernas**
   - Usar STRING_AGG para concatenar productos (disponible desde 2017)
   ```sql
   SELECT OrderID, STRING_AGG(ProductName, ', ') AS Products
   FROM OrderDetails
   GROUP BY OrderID
   ```

2. **Considerar Intelligent Query Processing**
   - Habilitar batch mode on rowstore
   ```sql
   ALTER DATABASE SCOPED CONFIGURATION SET BATCH_MODE_ON_ROWSTORE = ON;
   ```

3. **Usar APPROX_COUNT_DISTINCT para conteos rápidos**
   ```sql
   SELECT APPROX_COUNT_DISTINCT(ProductID) AS UniqueProducts
   FROM OrderDetails
   ```

## Código Fuente

```sql
CREATE PROCEDURE dbo.usp_GetCustomerOrders
    @CustomerID INT,
    @StartDate DATETIME = NULL,
    @EndDate DATETIME = NULL,
    @Status NVARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON
    
    -- Variables
    DECLARE @SQL NVARCHAR(MAX)
    DECLARE @ErrorMessage NVARCHAR(4000)
    
    BEGIN TRY
        -- Validación básica
        IF @CustomerID IS NULL OR @CustomerID <= 0
        BEGIN
            RAISERROR('CustomerID inválido', 16, 1)
            RETURN -1
        END
        
        -- Defaults
        IF @StartDate IS NULL
            SET @StartDate = DATEADD(DAY, -30, GETDATE())
        
        IF @EndDate IS NULL
            SET @EndDate = GETDATE()
        
        -- Verificar cliente existe
        IF NOT EXISTS (SELECT 1 FROM Customers WHERE CustomerID = @CustomerID AND IsActive = 1)
        BEGIN
            RAISERROR('Cliente no encontrado o inactivo', 16, 1)
            RETURN -1
        END
        
        -- Query principal con VULNERABILIDAD
        SET @SQL = 'SELECT * FROM Orders WHERE CustomerID = ' + CAST(@CustomerID AS VARCHAR)
        SET @SQL = @SQL + ' AND OrderDate BETWEEN @StartDate AND @EndDate'
        
        IF @Status IS NOT NULL
            SET @SQL = @SQL + ' AND Status = @Status'
        
        -- Subconsulta ineficiente
        SELECT 
            o.OrderID,
            o.OrderDate,
            o.OrderNumber,
            o.Status,
            o.TotalAmount,
            (SELECT SUM(Quantity) FROM OrderDetails WHERE OrderID = o.OrderID) AS TotalItems
        FROM Orders o
        WHERE o.CustomerID = @CustomerID
            AND o.OrderDate BETWEEN @StartDate AND @EndDate
            AND (@Status IS NULL OR o.Status = @Status)
        ORDER BY o.OrderDate DESC
        
        RETURN 0
        
    END TRY
    BEGIN CATCH
        -- Log error
        INSERT INTO ErrorLog (ErrorMessage, ErrorLine, ErrorProcedure)
        VALUES (ERROR_MESSAGE(), ERROR_LINE(), ERROR_PROCEDURE())
        
        -- Mensaje genérico
        RAISERROR('Error al recuperar órdenes', 16, 1)
        RETURN -1
    END CATCH
END
GO
```

## Referencias

### Seguridad
- **OWASP SQL Injection**: https://owasp.org/www-community/attacks/SQL_Injection
- **OWASP Top 10 A03:2021**: Injection
- **CWE-89**: Improper Neutralization of Special Elements used in an SQL Command

### Performance
- **SQL Server Index Design Guide**: https://docs.microsoft.com/en-us/sql/relational-databases/sql-server-index-design-guide
- **Query Optimization**: https://docs.microsoft.com/en-us/sql/relational-databases/query-processing-architecture-guide

### Mejores Prácticas
- **T-SQL Coding Standards**: https://www.sqlservercentral.com/articles/t-sql-coding-standards
- **SQL Server Best Practices**: https://docs.microsoft.com/en-us/sql/relational-databases/security/

---

## Resumen de Hallazgos

| Categoría | Crítico | Alto | Medio | Bajo |
|-----------|---------|------|-------|------|
| Seguridad | 1 | 1 | 1 | 0 |
| Performance | 0 | 2 | 1 | 0 |
| Mantenibilidad | 0 | 0 | 4 | 0 |

**Total de recomendaciones**: 14

**Prioridad de implementación**:
1. 🚨 Corregir SQL Injection (CRÍTICO)
2. ⚠️ Reemplazar SELECT * (ALTO)
3. 🚀 Crear índices sugeridos (ALTO)
4. ✅ Implementar validaciones adicionales (MEDIO)
