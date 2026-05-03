# Recomendaciones de Performance SQL Server

## Optimización de Consultas

### 🚀 SELECT Específico vs SELECT *

```sql
-- ❌ EVITAR
SELECT * FROM Orders WHERE CustomerID = @CustomerID

-- ✅ MEJOR
SELECT OrderID, OrderDate, TotalAmount, Status
FROM Orders 
WHERE CustomerID = @CustomerID
```

**Por qué**:
- Reduce I/O y transferencia de red
- Permite covering indexes
- Mejor rendimiento en red y memoria
- Evita breaking changes si la tabla cambia

### 🚀 Evitar Funciones en WHERE (Non-SARGable)

```sql
-- ❌ EVITAR - Non-SARGable (no puede usar índice)
SELECT * FROM Orders 
WHERE YEAR(OrderDate) = 2023

SELECT * FROM Users
WHERE UPPER(Username) = 'ADMIN'

-- ✅ MEJOR - SARGable (puede usar índice)
SELECT * FROM Orders 
WHERE OrderDate >= '2023-01-01' AND OrderDate < '2024-01-01'

SELECT * FROM Users
WHERE Username = 'admin' -- Usar collation case-insensitive

-- ✅ O crear columna computada con índice
ALTER TABLE Users ADD UsernameUpper AS UPPER(Username) PERSISTED
CREATE INDEX IX_Users_UsernameUpper ON Users(UsernameUpper)
```

### 🚀 JOINs en lugar de Subconsultas

```sql
-- ❌ MENOS EFICIENTE
SELECT 
    o.OrderID,
    o.OrderDate,
    (SELECT CustomerName FROM Customers c WHERE c.CustomerID = o.CustomerID) AS CustomerName,
    (SELECT SUM(Quantity) FROM OrderDetails od WHERE od.OrderID = o.OrderID) AS TotalItems
FROM Orders o

-- ✅ MÁS EFICIENTE
SELECT 
    o.OrderID,
    o.OrderDate,
    c.CustomerName,
    SUM(od.Quantity) AS TotalItems
FROM Orders o
INNER JOIN Customers c ON c.CustomerID = o.CustomerID
LEFT JOIN OrderDetails od ON od.OrderID = o.OrderID
GROUP BY o.OrderID, o.OrderDate, c.CustomerName
```

### 🚀 EXISTS vs IN con Subconsultas

```sql
-- ❌ MENOS EFICIENTE para datasets grandes
SELECT * FROM Customers c
WHERE CustomerID IN (SELECT CustomerID FROM Orders WHERE OrderDate > '2023-01-01')

-- ✅ MÁS EFICIENTE
SELECT * FROM Customers c
WHERE EXISTS (SELECT 1 FROM Orders o WHERE o.CustomerID = c.CustomerID AND o.OrderDate > '2023-01-01')
```

### 🚀 Evitar Cursores - Usar Set-Based Operations

```sql
-- ❌ EVITAR - Cursor lento
DECLARE @OrderID INT
DECLARE cur CURSOR FOR SELECT OrderID FROM Orders WHERE Status = 'Pending'

OPEN cur
FETCH NEXT FROM cur INTO @OrderID

WHILE @@FETCH_STATUS = 0
BEGIN
    UPDATE Orders SET Status = 'Processing' WHERE OrderID = @OrderID
    FETCH NEXT FROM cur INTO @OrderID
END

CLOSE cur
DEALLOCATE cur

-- ✅ MEJOR - Set-based
UPDATE Orders 
SET Status = 'Processing' 
WHERE Status = 'Pending'
```

## Índices

### 📊 Columnas Candidatas para Índices

```sql
-- Crear índices en columnas frecuentemente usadas en:
-- WHERE, JOIN, ORDER BY, GROUP BY

-- ❌ FALTA índice
SELECT * FROM Orders WHERE CustomerID = @CustomerID -- Scan completo

-- ✅ Con índice apropiado
CREATE INDEX IX_Orders_CustomerID ON Orders(CustomerID)
INCLUDE (OrderDate, TotalAmount) -- Covering index

SELECT OrderID, OrderDate, TotalAmount 
FROM Orders 
WHERE CustomerID = @CustomerID -- Index Seek
```

### 📊 Índices Compuestos - Orden Importa

```sql
-- Para consultas como:
-- WHERE CustomerID = X AND OrderDate > Y

-- ✅ CORRECTO - Orden: Igualdad primero, luego rango
CREATE INDEX IX_Orders_Customer_Date ON Orders(CustomerID, OrderDate)

-- ❌ MENOS EFICIENTE
CREATE INDEX IX_Orders_Date_Customer ON Orders(OrderDate, CustomerID)
```

### 📊 Índices con INCLUDE para Covering

```sql
-- Consulta frecuente:
SELECT OrderID, OrderDate, TotalAmount, Status
FROM Orders
WHERE CustomerID = @CustomerID

-- ✅ Covering Index - incluye todas las columnas necesarias
CREATE INDEX IX_Orders_CustomerID 
ON Orders(CustomerID) 
INCLUDE (OrderDate, TotalAmount, Status)
-- Evita Lookup en la tabla base
```

### 📊 Filtered Indexes para Subsets

```sql
-- Si consultas frecuentemente solo órdenes activas:
CREATE INDEX IX_Orders_Active 
ON Orders(CustomerID, OrderDate)
WHERE Status IN ('Pending', 'Processing')
-- Índice más pequeño y eficiente
```

## Paginación Eficiente

### 🚀 OFFSET-FETCH vs TOP

```sql
-- ❌ MENOS EFICIENTE para páginas grandes
SELECT * FROM Orders
ORDER BY OrderDate DESC
OFFSET 10000 ROWS FETCH NEXT 20 ROWS ONLY
-- Debe leer y descartar 10,000 filas

-- ✅ MEJOR - Keyset Pagination
SELECT TOP 20 * FROM Orders
WHERE OrderDate < @LastOrderDate
   OR (OrderDate = @LastOrderDate AND OrderID < @LastOrderID)
ORDER BY OrderDate DESC, OrderID DESC
```

## Transacciones y Locks

### 🔒 Minimizar Duración de Transacciones

```sql
-- ❌ EVITAR - Transacción larga con operaciones lentas
BEGIN TRANSACTION
    UPDATE Orders SET Status = 'Processing' WHERE OrderID = @OrderID
    
    EXEC dbo.SlowExternalAPICall -- Operación lenta
    
    INSERT INTO OrderHistory VALUES (@OrderID, 'Processed', GETDATE())
COMMIT

-- ✅ MEJOR - Transacción corta, operaciones lentas fuera
EXEC dbo.SlowExternalAPICall -- Antes de la transacción

BEGIN TRANSACTION
    UPDATE Orders SET Status = 'Processing' WHERE OrderID = @OrderID
    INSERT INTO OrderHistory VALUES (@OrderID, 'Processed', GETDATE())
COMMIT
```

### 🔒 Niveles de Aislamiento Apropiados

```sql
-- Para reportes que no requieren consistencia total
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
-- O usar NOLOCK hint (usar con precaución)
SELECT * FROM Orders WITH (NOLOCK) WHERE CustomerID = @CustomerID

-- Para evitar lecturas fantasma en transacciones críticas
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE

-- Snapshot para lectura consistente sin locks
SET TRANSACTION ISOLATION LEVEL SNAPSHOT
```

## Estadísticas e Índices

### 📊 Mantener Estadísticas Actualizadas

```sql
-- Actualizar estadísticas regularmente
UPDATE STATISTICS Orders WITH FULLSCAN

-- Auto-update habilitado
ALTER DATABASE MyDB SET AUTO_UPDATE_STATISTICS ON
ALTER DATABASE MyDB SET AUTO_UPDATE_STATISTICS_ASYNC ON
```

### 📊 Identificar Índices Faltantes

```sql
-- Query para detectar índices faltantes sugeridos por SQL Server
SELECT 
    OBJECT_NAME(d.object_id) AS TableName,
    d.equality_columns,
    d.inequality_columns,
    d.included_columns,
    s.avg_user_impact,
    s.user_seeks + s.user_scans AS TotalSeeks
FROM sys.dm_db_missing_index_details d
INNER JOIN sys.dm_db_missing_index_groups g ON d.index_handle = g.index_handle
INNER JOIN sys.dm_db_missing_index_group_stats s ON g.index_group_handle = s.group_handle
WHERE d.database_id = DB_ID()
ORDER BY s.avg_user_impact * (s.user_seeks + s.user_scans) DESC
```

## Table Variables vs Temp Tables

### 💾 Cuándo Usar Cada Uno

```sql
-- ✅ Table Variable - Para pocos registros (<100)
DECLARE @TempOrders TABLE (
    OrderID INT,
    CustomerID INT
)
-- Sin estadísticas, bueno para datasets pequeños

-- ✅ Temp Table - Para muchos registros o joins complejos
CREATE TABLE #TempOrders (
    OrderID INT,
    CustomerID INT,
    INDEX IX_CustomerID (CustomerID) -- Puede tener índices
)
-- Tiene estadísticas, mejor para datasets grandes
```

## Particionamiento

### 📦 Particionar Tablas Grandes

```sql
-- Para tablas con millones de registros
CREATE PARTITION FUNCTION PF_OrderDate (DATETIME2)
AS RANGE RIGHT FOR VALUES 
    ('2021-01-01', '2022-01-01', '2023-01-01', '2024-01-01')

CREATE PARTITION SCHEME PS_OrderDate
AS PARTITION PF_OrderDate ALL TO ([PRIMARY])

CREATE TABLE Orders_Partitioned (
    OrderID INT,
    OrderDate DATETIME2,
    CustomerID INT
) ON PS_OrderDate(OrderDate)
```

## Query Hints - Usar con Precaución

### ⚠️ Hints Específicos

```sql
-- RECOMPILE - para parámetros con alta variabilidad
CREATE PROCEDURE usp_GetOrders @Status NVARCHAR(20)
AS
BEGIN
    SELECT * FROM Orders 
    WHERE Status = @Status
    OPTION (RECOMPILE) -- Plan específico por parámetro
END

-- MAXDOP - limitar paralelismo si causa contención
SELECT * FROM LargeTable
WHERE ComplexCondition = 1
OPTION (MAXDOP 4)

-- FORCE ORDER - forzar orden de join
SELECT * FROM A
INNER JOIN B ON A.ID = B.ID
INNER JOIN C ON B.ID = C.ID
OPTION (FORCE ORDER)
```

## Monitoring y Troubleshooting

### 🔍 Queries Lentas

```sql
-- Top 10 queries más lentas
SELECT TOP 10
    qs.total_elapsed_time / qs.execution_count AS avg_elapsed_time,
    qs.execution_count,
    SUBSTRING(qt.text, (qs.statement_start_offset/2)+1, 
        ((CASE qs.statement_end_offset
            WHEN -1 THEN DATALENGTH(qt.text)
            ELSE qs.statement_end_offset
        END - qs.statement_start_offset)/2) + 1) AS query_text
FROM sys.dm_exec_query_stats qs
CROSS APPLY sys.dm_exec_sql_text(qs.sql_handle) qt
ORDER BY avg_elapsed_time DESC
```

### 🔍 Índices No Utilizados

```sql
-- Índices que nunca se usan (candidatos para eliminar)
SELECT 
    OBJECT_NAME(i.object_id) AS TableName,
    i.name AS IndexName,
    i.type_desc,
    us.user_seeks,
    us.user_scans,
    us.user_lookups
FROM sys.indexes i
LEFT JOIN sys.dm_db_index_usage_stats us 
    ON i.object_id = us.object_id AND i.index_id = us.index_id
WHERE us.user_seeks = 0 
    AND us.user_scans = 0 
    AND us.user_lookups = 0
    AND i.type_desc <> 'HEAP'
```

## Checklist de Performance

- [ ] **No usar SELECT * en producción**
- [ ] **Índices en columnas de WHERE, JOIN, ORDER BY**
- [ ] **Evitar funciones en WHERE clause**
- [ ] **Preferir JOINs sobre subconsultas**
- [ ] **Usar EXISTS en lugar de IN para subconsultas**
- [ ] **Evitar cursores, usar operaciones set-based**
- [ ] **Transacciones cortas y concisas**
- [ ] **Estadísticas actualizadas**
- [ ] **Sin índices duplicados o no utilizados**
- [ ] **Paginación eficiente implementada**
- [ ] **Nivel de aislamiento apropiado**
- [ ] **Sin N+1 queries (usar JOINs o batching)**

## Referencias

- SQL Server Performance Tuning: https://docs.microsoft.com/en-us/sql/relational-databases/performance/
- Query Optimization: https://docs.microsoft.com/en-us/sql/relational-databases/query-processing-architecture-guide
- Index Design Guide: https://docs.microsoft.com/en-us/sql/relational-databases/sql-server-index-design-guide
