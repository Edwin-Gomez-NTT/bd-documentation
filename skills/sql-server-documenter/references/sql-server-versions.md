# SQL Server Versions - Features & Deprecations

## Version Overview

| Version | Release Year | End of Support | Key Features |
|---------|--------------|----------------|--------------|
| SQL Server 2012 | 2012 | July 2022 (Extended) | Sequences, Paging (OFFSET/FETCH) |
| SQL Server 2014 | 2014 | July 2024 | In-Memory OLTP, Buffer Pool Extension |
| SQL Server 2016 | 2016 | July 2026 | Always Encrypted, RLS, JSON, Temporal Tables |
| SQL Server 2017 | 2017 | Oct 2027 | Graph Database, Adaptive Query Processing |
| SQL Server 2019 | 2019 | Jan 2030 | Big Data Clusters, Intelligent QP, UTF-8 |
| SQL Server 2022 | 2022 | Jan 2033 | Ledger, JSON enhancements, Parameter Sensitive Plans |

## SQL Server 2012 Features

### New Features
- **Sequences**: Alternative to IDENTITY
  ```sql
  CREATE SEQUENCE dbo.OrderNumberSeq START WITH 1 INCREMENT BY 1
  ```
- **OFFSET/FETCH**: Paginación estándar SQL
  ```sql
  OFFSET 10 ROWS FETCH NEXT 20 ROWS ONLY
  ```
- **THROW**: Manejo de errores mejorado
  ```sql
  THROW 50000, 'Error message', 1
  ```
- **FORMAT()**: Formateo de fechas y números
- **TRY_CONVERT()**: Conversión segura sin errores

### Deprecated
- `FASTFIRSTROW` hint → usar `OPTION (FAST n)`
- Text/NText/Image → usar VARCHAR(MAX)/NVARCHAR(MAX)/VARBINARY(MAX)

## SQL Server 2014 Features

### New Features
- **In-Memory OLTP**: Tablas memory-optimized
  ```sql
  CREATE TABLE Orders_InMem
  WITH (MEMORY_OPTIMIZED = ON, DURABILITY = SCHEMA_AND_DATA)
  ```
- **Buffer Pool Extension**: Extensión SSD para buffer
- **Updatable Columnstore Indexes**
- **Incremental Statistics**

## SQL Server 2016 Features (MAJOR RELEASE)

### New Features

#### 🔒 Always Encrypted
```sql
CREATE COLUMN ENCRYPTION KEY CEK_Auto
WITH VALUES (
    COLUMN_MASTER_KEY = CMK_Auto,
    ALGORITHM = 'RSA_OAEP'
)

ALTER TABLE Customers
ALTER COLUMN SSN ADD ENCRYPTED WITH (
    COLUMN_ENCRYPTION_KEY = CEK_Auto,
    ENCRYPTION_TYPE = DETERMINISTIC,
    ALGORITHM = 'AEAD_AES_256_CBC_HMAC_SHA_256'
)
```

#### 🔒 Row-Level Security (RLS)
```sql
CREATE FUNCTION dbo.fn_SecurityPredicate(@TenantID INT)
RETURNS TABLE WITH SCHEMABINDING
AS RETURN 
    SELECT 1 AS AccessResult
    WHERE @TenantID = CAST(SESSION_CONTEXT(N'TenantID') AS INT)

CREATE SECURITY POLICY TenantFilter
ADD FILTER PREDICATE dbo.fn_SecurityPredicate(TenantID) ON dbo.Orders
WITH (STATE = ON)
```

#### 📊 Dynamic Data Masking
```sql
ALTER TABLE Users
ALTER COLUMN Email ADD MASKED WITH (FUNCTION = 'email()')

ALTER TABLE Users
ALTER COLUMN SSN ADD MASKED WITH (FUNCTION = 'partial(0,"XXX-XX-",4)')
```

#### 🕐 Temporal Tables (System-Versioned)
```sql
CREATE TABLE Orders
(
    OrderID INT PRIMARY KEY,
    CustomerID INT,
    OrderDate DATETIME2,
    SysStartTime DATETIME2 GENERATED ALWAYS AS ROW START NOT NULL,
    SysEndTime DATETIME2 GENERATED ALWAYS AS ROW END NOT NULL,
    PERIOD FOR SYSTEM_TIME (SysStartTime, SysEndTime)
)
WITH (SYSTEM_VERSIONING = ON (HISTORY_TABLE = dbo.OrdersHistory))
```

#### 📄 JSON Support
```sql
-- Parse JSON
SELECT * FROM OPENJSON(@json)

-- Generate JSON
SELECT OrderID, CustomerID, OrderDate
FROM Orders
FOR JSON AUTO

-- Extract values
DECLARE @json NVARCHAR(MAX) = '{"name":"John","age":30}'
SELECT JSON_VALUE(@json, '$.name') AS Name
```

#### Other
- **TRUNCATE TABLE** with partitions
- **DROP IF EXISTS**
  ```sql
  DROP TABLE IF EXISTS dbo.TempTable
  ```
- **Query Store**: Performance monitoring

### Deprecated
- `WITHIN GROUP` syntax for XML
- Old cardinality estimator (use compatibility level 130+)

## SQL Server 2017 Features

### New Features

#### 📊 Graph Database
```sql
-- Node tables
CREATE TABLE Person (
    ID INT PRIMARY KEY,
    Name NVARCHAR(100)
) AS NODE

-- Edge tables
CREATE TABLE Friends AS EDGE

-- Graph queries
SELECT Person1.Name, Person2.Name
FROM Person AS Person1, Friends, Person AS Person2
WHERE MATCH(Person1-(Friends)->Person2)
```

#### 🚀 Adaptive Query Processing
- Adaptive joins
- Interleaved execution
- Memory grant feedback

#### 🎯 Automatic Tuning
```sql
ALTER DATABASE MyDB SET AUTOMATIC_TUNING (FORCE_LAST_GOOD_PLAN = ON)
```

#### STRING_AGG()
```sql
SELECT CustomerID, STRING_AGG(ProductName, ', ') AS Products
FROM Orders
INNER JOIN OrderDetails ON Orders.OrderID = OrderDetails.OrderID
GROUP BY CustomerID
```

#### Other
- **CONCAT_WS()**: Concatenate with separator
- **TRIM()**: Remove leading/trailing chars
- Linux support

## SQL Server 2019 Features

### New Features

#### 🧠 Intelligent Query Processing
- Table variable deferred compilation
- Batch mode on rowstore
- Scalar UDF inlining
- Approximate query processing
  ```sql
  SELECT APPROX_COUNT_DISTINCT(CustomerID) FROM Orders
  ```

#### 🔒 Data Classification
```sql
ADD SENSITIVITY CLASSIFICATION TO
    dbo.Customers.SSN
WITH (
    LABEL = 'Highly Confidential',
    INFORMATION_TYPE = 'National ID'
)
```

#### UTF-8 Support
```sql
CREATE TABLE MyTable (
    Name NVARCHAR(100) COLLATE Latin1_General_100_CI_AS_SC_UTF8
)
```

#### 🔍 Accelerated Database Recovery (ADR)
```sql
ALTER DATABASE MyDB SET ACCELERATED_DATABASE_RECOVERY = ON
```

#### Other
- **OPTIMIZE_FOR_SEQUENTIAL_KEY**: Reduce last-page insert contention
- Big Data Clusters
- Java/Python integration

### Deprecated
- Replication heterogeneous subscribers

## SQL Server 2022 Features

### New Features

#### 📘 Ledger Tables
```sql
CREATE TABLE Transactions
(
    TransactionID INT PRIMARY KEY,
    Amount DECIMAL(18,2),
    TransactionDate DATETIME2
)
WITH (SYSTEM_VERSIONING = ON, LEDGER = ON)
```

#### 📄 JSON Enhancements
```sql
-- JSON_ARRAY
SELECT JSON_ARRAY('a', 'b', 'c')

-- JSON_OBJECT
SELECT JSON_OBJECT('name':'John', 'age':30)

-- ISJSON with type check
SELECT ISJSON(@json, VALUE)
```

#### ⚡ Parameter Sensitive Plan Optimization
- Automatic detection of parameter sensitivity
- Multiple plans for different parameter ranges

#### Time Series Functions
```sql
-- DATE_BUCKET
SELECT DATE_BUCKET(HOUR, 1, OrderDate), COUNT(*)
FROM Orders
GROUP BY DATE_BUCKET(HOUR, 1, OrderDate)

-- GENERATE_SERIES
SELECT value FROM GENERATE_SERIES(1, 10, 2)
```

#### Other
- **GREATEST() / LEAST()**
  ```sql
  SELECT GREATEST(10, 20, 5) -- Returns 20
  SELECT LEAST(10, 20, 5)    -- Returns 5
  ```
- Contained Always On Availability Groups
- Improved backup compression

## Recommendations by Version

### If on SQL Server 2012-2014
**UPGRADE RECOMMENDED** (End of support)

Priority upgrades:
1. Security: No RLS, Always Encrypted, Dynamic Data Masking
2. Performance: Missing Intelligent QP, Adaptive QP
3. Features: No JSON, Temporal Tables, Graph

### If on SQL Server 2016
**Consider Upgrade**

Benefits of upgrading:
1. Intelligent Query Processing (2019)
2. Accelerated Database Recovery (2019)
3. Parameter Sensitive Plans (2022)
4. UTF-8 support (2019)

Leverage existing features:
- ✅ Use Always Encrypted for sensitive data
- ✅ Implement Row-Level Security
- ✅ Apply Dynamic Data Masking
- ✅ Enable Query Store
- ✅ Use JSON functions

### If on SQL Server 2017-2019
**Current and Supported**

Leverage modern features:
- ✅ Enable Intelligent Query Processing
- ✅ Use STRING_AGG for concatenations
- ✅ Implement Data Classification
- ✅ Enable Accelerated Database Recovery
- ✅ Use APPROX_COUNT_DISTINCT for large sets

### If on SQL Server 2022
**Latest Version**

Leverage newest features:
- ✅ Implement Ledger tables for audit trails
- ✅ Use JSON enhancements
- ✅ Leverage Parameter Sensitive Plans
- ✅ Use Time Series functions for temporal data
- ✅ Apply GREATEST/LEAST for cleaner code

## Feature Detection Queries

### Check SQL Server Version
```sql
SELECT 
    SERVERPROPERTY('ProductVersion') AS Version,
    SERVERPROPERTY('ProductLevel') AS ServicePack,
    SERVERPROPERTY('Edition') AS Edition,
    CASE 
        WHEN CAST(SERVERPROPERTY('ProductVersion') AS VARCHAR(2)) = '11' THEN 'SQL Server 2012'
        WHEN CAST(SERVERPROPERTY('ProductVersion') AS VARCHAR(2)) = '12' THEN 'SQL Server 2014'
        WHEN CAST(SERVERPROPERTY('ProductVersion') AS VARCHAR(2)) = '13' THEN 'SQL Server 2016'
        WHEN CAST(SERVERPROPERTY('ProductVersion') AS VARCHAR(2)) = '14' THEN 'SQL Server 2017'
        WHEN CAST(SERVERPROPERTY('ProductVersion') AS VARCHAR(2)) = '15' THEN 'SQL Server 2019'
        WHEN CAST(SERVERPROPERTY('ProductVersion') AS VARCHAR(2)) = '16' THEN 'SQL Server 2022'
    END AS VersionName
```

### Check Database Compatibility Level
```sql
SELECT name, compatibility_level
FROM sys.databases
WHERE name = DB_NAME()
```

### Check if Query Store is Enabled
```sql
SELECT is_query_store_on
FROM sys.databases
WHERE name = DB_NAME()
```

## Deprecated Features to Flag

### All Versions
- **Text/NText/Image** → Use VARCHAR(MAX)/NVARCHAR(MAX)/VARBINARY(MAX)
- **sp_attach_db / sp_detach_db** → Use CREATE DATABASE FOR ATTACH
- **FASTFIRSTROW** hint → Use OPTION (FAST n)
- **Old-style JOINs** (*=, =*) → Use ANSI JOINs

### SQL Server 2012+
- **TIMESTAMP as synonym for ROWVERSION** → Use ROWVERSION explicitly

### SQL Server 2016+
- **Non-ANSI joins in compatibility mode 130+** → Use explicit INNER/OUTER JOIN

## Security Features Matrix

| Feature | 2012 | 2014 | 2016 | 2017 | 2019 | 2022 |
|---------|------|------|------|------|------|------|
| Transparent Data Encryption | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Always Encrypted | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ |
| Row-Level Security | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ |
| Dynamic Data Masking | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ |
| Data Classification | ❌ | ❌ | ❌ | ❌ | ✅ | ✅ |
| Ledger | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ |

## References

- SQL Server 2012: https://docs.microsoft.com/en-us/sql/sql-server/what-s-new-in-sql-server-2012
- SQL Server 2014: https://docs.microsoft.com/en-us/sql/sql-server/what-s-new-in-sql-server-2014
- SQL Server 2016: https://docs.microsoft.com/en-us/sql/sql-server/what-s-new-in-sql-server-2016
- SQL Server 2017: https://docs.microsoft.com/en-us/sql/sql-server/what-s-new-in-sql-server-2017
- SQL Server 2019: https://docs.microsoft.com/en-us/sql/sql-server/what-s-new-in-sql-server-2019
- SQL Server 2022: https://docs.microsoft.com/en-us/sql/sql-server/what-s-new-in-sql-server-2022
