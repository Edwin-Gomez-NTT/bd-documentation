# usp_LoginUser

## Información General

- **Tipo**: Stored Procedure
- **Nombre completo**: dbo.usp_LoginUser
- **Versión SQL Server**: SQL Server 2019
- **Última actualización**: 29 de abril de 2026

## Descripción

Stored procedure que autentica usuarios en el sistema verificando usuario y contraseña contra la tabla `Users`. Además registra cada intento de acceso en la tabla `AccessLog`.

## Definición

### Parámetros de Entrada

| Parámetro | Tipo | Obligatorio | Descripción |
|-----------|------|-------------|-------------|
| @Username | NVARCHAR(100) | Sí | Nombre de usuario a autenticar |
| @Password | NVARCHAR(100) | Sí | Contraseña en texto plano del usuario |

### Parámetros de Salida / Retorno

Retorna un resultset con columnas: `UserID`, `Username`, `Email`, `Role`  
(no hay código de retorno explícito definido)

### Dependencias

**Tablas utilizadas:**
- `dbo.Users` (lectura — autenticación)
- `dbo.AccessLog` (escritura — registro de acceso)

**Objetos referenciados:**
- Ninguno

## Lógica de Ejecución

1. Declara variables `@SQL` (para SQL dinámico) y `@UserID`
2. Construye una consulta SQL concatenando directamente `@Username` y `@Password`
3. Ejecuta la consulta dinámica con `EXEC(@SQL)` — retorna fila del usuario si las credenciales son válidas
4. Registra el intento en `AccessLog` con fecha actual e IP fija `'0.0.0.0'`

## Análisis de Seguridad

### Vulnerabilidades Identificadas

#### 🚨 CRÍTICA — SQL Injection (CWE-89 / OWASP A03:2021)

**Ubicación**: Línea 16

```sql
-- CÓDIGO VULNERABLE
SET @SQL = 'SELECT UserID, Username, Email, Role FROM Users WHERE Username = ''' + @Username + ''' AND Password = ''' + @Password + ''''
EXEC(@SQL)
```

**Impacto**: Un atacante puede inyectar SQL arbitrario a través de `@Username` o `@Password`.  
Ejemplo de ataque clásico — `@Username = ' OR '1'='1` permite omitir la autenticación completamente.

**Solución recomendada**:

```sql
-- OPCIÓN 1: Eliminar SQL dinámico (preferida)
SELECT UserID, Username, Email, Role
FROM Users
WHERE Username = @Username
  AND PasswordHash = HASHBYTES('SHA2_256', @Password + @Salt)

-- OPCIÓN 2: Si se requiere SQL dinámico, usar sp_executesql con parámetros
DECLARE @SQL NVARCHAR(MAX) = N'SELECT UserID, Username, Email, Role FROM Users WHERE Username = @u AND Password = @p'
EXEC sp_executesql @SQL, N'@u NVARCHAR(100), @p NVARCHAR(100)', @u = @Username, @p = @Password
```

---

#### 🚨 CRÍTICA — Contraseña almacenada / comparada en texto plano

**Ubicación**: Parámetro `@Password` y uso en query

**Impacto**: Si la tabla `Users` guarda contraseñas en texto plano, una brecha de BD expone todas las credenciales. Viola OWASP A02:2021 (Cryptographic Failures).

**Solución recomendada**:

```sql
-- Hashear la contraseña con sal antes de comparar
DECLARE @StoredHash VARBINARY(64)
DECLARE @Salt NVARCHAR(50)

SELECT @StoredHash = PasswordHash, @Salt = PasswordSalt
FROM Users WHERE Username = @Username

IF @StoredHash = HASHBYTES('SHA2_256', @Password + @Salt)
BEGIN
    -- autenticado
END
```

---

#### ⚠️ ALTA — IP de acceso hardcodeada ('0.0.0.0')

**Ubicación**: Línea 21

```sql
VALUES (@Username, GETDATE(), '0.0.0.0')  -- IP fija, sin valor real
```

**Impacto**: El registro de auditoría pierde valor forense. No es posible rastrear el origen de accesos sospechosos.

**Solución**: Recibir la IP como parámetro desde la capa de aplicación.

```sql
-- Agregar parámetro
@IPAddress NVARCHAR(45) = NULL  -- IPv4 e IPv6

-- Validar formato básico antes de insertar
INSERT INTO AccessLog (Username, LoginDate, IPAddress)
VALUES (@Username, SYSDATETIME(), ISNULL(@IPAddress, 'UNKNOWN'))
```

---

#### ⚠️ ALTA — Ausencia de manejo de errores (TRY/CATCH)

**Impacto**: Si `EXEC(@SQL)` falla, el error se propaga sin control, potencialmente exponiendo detalles internos del stack al usuario.

**Solución**:

```sql
BEGIN TRY
    -- lógica principal
END TRY
BEGIN CATCH
    INSERT INTO ErrorLog (ErrorMessage, ErrorLine, ErrorProcedure, ErrorDate)
    VALUES (ERROR_MESSAGE(), ERROR_LINE(), ERROR_PROCEDURE(), SYSDATETIME())
    
    RAISERROR('Error de autenticación. Intente nuevamente.', 16, 1)
END CATCH
```

---

#### ⚠️ ALTA — Ausencia de validación de parámetros de entrada

**Impacto**: Permite ejecución con `@Username` o `@Password` nulos o vacíos.

**Solución**:

```sql
IF @Username IS NULL OR LEN(LTRIM(RTRIM(@Username))) = 0
BEGIN
    RAISERROR('El nombre de usuario es requerido', 16, 1)
    RETURN
END

IF @Password IS NULL OR LEN(@Password) = 0
BEGIN
    RAISERROR('La contraseña es requerida', 16, 1)
    RETURN
END
```

---

#### ⚠️ MEDIA — Exposición de columna `Role` sin control de acceso

**Ubicación**: SELECT en query dinámico

**Impacto**: Retorna el rol del usuario directamente. Si un atacante logra autenticarse (o bypassear via SQLi), obtiene también información de privilegios.

**Solución**: No retornar `Role` en el SP de login; obtenerlo en un SP separado posterior a la sesión establecida.

---

#### 🔵 BAJA — Variable `@UserID` declarada y no utilizada

**Ubicación**: Línea 12

**Impacto**: Código muerto, puede indicar lógica incompleta o refactoring pendiente.

---

### Recomendaciones de Seguridad Consolidadas

1. **Inmediato**: Eliminar SQL dinámico y usar parámetros directos
2. **Inmediato**: Implementar hashing de contraseñas con sal (bcrypt vía CLR o SHA2_256 mínimo)
3. **Corto plazo**: Recibir IP real como parámetro
4. **Corto plazo**: Añadir TRY/CATCH y logging seguro de errores
5. **Corto plazo**: Validar todos los parámetros de entrada
6. **Medio plazo**: Implementar rate limiting de intentos fallidos a nivel de base de datos
7. **Medio plazo**: Considerar Always Encrypted para columna Password en SQL Server 2019

**Frameworks de referencia**:
- OWASP A02:2021 – Cryptographic Failures
- OWASP A03:2021 – Injection (CWE-89)
- OWASP Authentication Cheat Sheet

## Recomendaciones de Optimización

### Performance

1. **Eliminar SQL dinámico** — además del beneficio de seguridad, una query estática permite reutilización del plan de ejecución (plan caching).

2. **Añadir índice en columna de autenticación**:
   ```sql
   -- Índice covering para el lookup de login
   CREATE UNIQUE INDEX IX_Users_Username
   ON Users(Username)
   INCLUDE (PasswordHash, PasswordSalt, Email, Role, IsActive)
   ```

3. **Filtrar usuarios inactivos en el WHERE**:
   ```sql
   WHERE Username = @Username
     AND IsActive = 1  -- Evita autenticar cuentas deshabilitadas
   ```

### Mantenibilidad

1. Eliminar la variable `@UserID` no utilizada
2. Añadir `SET NOCOUNT ON` para evitar conteo de filas innecesario
3. Separar lógica de auditoría en SP propio (`usp_LogAccessAttempt`)
4. Documentar el contrato de retorno (qué devuelve si autenticación falla vs. exitosa)

### Compatibilidad (SQL Server 2019)

Aprovechar características modernas disponibles:

```sql
-- Usar SYSDATETIME() en lugar de GETDATE() (mayor precisión)
VALUES (@Username, SYSDATETIME(), @IPAddress)

-- Data Classification para columna Password
ADD SENSITIVITY CLASSIFICATION TO dbo.Users.PasswordHash
WITH (LABEL = 'Highly Confidential', INFORMATION_TYPE = 'Password')

-- Accelerated Database Recovery ya habilitado en 2019 (menor impacto de transacciones)
```

## Código Fuente

```sql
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
```

## Referencias

| Recurso | Enlace |
|---------|--------|
| OWASP A03:2021 – Injection | https://owasp.org/Top10/A03_2021-Injection/ |
| OWASP A02:2021 – Cryptographic Failures | https://owasp.org/Top10/A02_2021-Cryptographic_Failures/ |
| OWASP Authentication Cheat Sheet | https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html |
| CWE-89: SQL Injection | https://cwe.mitre.org/data/definitions/89.html |
| SQL Server Always Encrypted | https://docs.microsoft.com/en-us/sql/relational-databases/security/encryption/always-encrypted-database-engine |
| sp_executesql | https://docs.microsoft.com/en-us/sql/relational-databases/system-stored-procedures/sp-executesql-transact-sql |

---

## Resumen de Hallazgos

| Categoría | Crítico | Alto | Medio | Bajo |
|-----------|---------|------|-------|------|
| Seguridad | 2 | 3 | 1 | 1 |
| Performance | 0 | 1 | 2 | 0 |
| Mantenibilidad | 0 | 0 | 3 | 1 |

**Prioridad de acción**:
1. 🚨 Eliminar SQL Injection (CRÍTICO — riesgo inmediato)
2. 🚨 Hashear contraseñas (CRÍTICO — datos comprometidos si hay brecha)
3. ⚠️ Implementar TRY/CATCH y validación de parámetros
4. 🚀 Crear índice en columna Username
