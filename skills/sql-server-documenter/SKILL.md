---
name: sql-server-documenter
description: 'Genera documentación markdown completa de objetos de SQL Server (stored procedures, functions, views, tables) con análisis de código, recomendaciones de mejoras y buenas prácticas de seguridad basadas en OWASP. Use cuando necesite: documentar base de datos SQL Server, analizar objetos SQL, generar documentación markdown de BD, revisar seguridad SQL, optimizar consultas SQL Server, aplicar mejores prácticas de desarrollo seguro.'
argument-hint: 'Ruta a carpeta con archivos .sql'
---

# SQL Server Database Documenter

Analiza objetos de base de datos SQL Server y genera documentación técnica en markdown con recomendaciones de mejoras y buenas prácticas de seguridad.

## Objetivos

1. Generar documentación técnica profesional de objetos SQL Server
2. Analizar la lógica y propósito de cada objeto de BD
3. Identificar oportunidades de optimización
4. Aplicar mejores prácticas de seguridad (OWASP, desarrollo seguro)
5. Proveer recomendaciones accionables

## Cuándo Usar

- Documentar bases de datos SQL Server existentes
- Revisar código SQL para proyectos de migración
- Auditoría de seguridad de objetos de BD
- Generar documentación técnica para equipos
- Análisis de calidad de código SQL

## Procedimiento

### Paso 1: Recopilar Información Obligatoria

**OBLIGATORIO**: Solicitar la versión de SQL Server de los objetos a analizar.

Usar `vscode_askQuestions` para obtener:
- **Versión SQL Server**: (2008, 2012, 2014, 2016, 2017, 2019, 2022)
  - Esto determina las características disponibles, funciones deprecadas y mejores prácticas aplicables
  - Si no se proporciona, solicitar ANTES de continuar

### Paso 2: Validar Carpeta de Origen

1. Solicitar la carpeta donde están los archivos SQL fuente
2. **VALIDACIÓN CRÍTICA**: Verificar que existan archivos con extensión `.sql`
   ```
   - Usar file_search o list_dir para buscar archivos *.sql
   - Si NO existen archivos .sql:
     * Mostrar mensaje de error claro
     * Listar las extensiones encontradas
     * Solicitar una carpeta correcta
     * NO continuar hasta tener archivos .sql válidos
   ```
3. Listar los archivos encontrados para confirmación

### Paso 3: Solicitar Carpeta de Destino

1. Preguntar dónde guardar la documentación markdown generada
2. Validar o crear la carpeta si no existe
3. Confirmar la ruta con el usuario

### Paso 4: Analizar Objetos SQL

Para cada archivo `.sql` encontrado:

#### 4.1 Identificación del Objeto
- **Nombre**: Extraer del código o nombre de archivo
- **Tipo**: Determinar si es:
  - Stored Procedure (SP)
  - Function (Scalar, Table-Valued, Inline)
  - View
  - Table (DDL)
  - Trigger
  - Index
  - Otro

#### 4.2 Análisis de Código
Leer y analizar el contenido SQL:
- **Propósito**: ¿Qué hace este objeto?
- **Lógica principal**: Describir el flujo de ejecución
- **Parámetros**: Entradas y salidas (si aplica)
- **Dependencias**: Tablas, vistas u objetos referenciados
- **Operaciones**: SELECT, INSERT, UPDATE, DELETE, MERGE

#### 4.3 Evaluación de Seguridad (OWASP & Desarrollo Seguro)

Buscar y documentar:

**Vulnerabilidades Comunes:**
- SQL Injection (uso de concatenación de strings, EXECUTE sin sp_executesql)
- Permisos excesivos (uso de `sa` o roles elevados)
- Credenciales hardcodeadas
- Exposición de información sensible en errores
- Falta de validación de parámetros
- Uso de `EXECUTE AS` sin restricciones

**Mejores Prácticas de Seguridad:**
- Usar parámetros parametrizados
- Implementar validación de entrada
- Aplicar principio de menor privilegio
- Encriptar datos sensibles (Always Encrypted, TDE)
- Auditoría y logging apropiado
- Manejo seguro de errores (no exponer detalles internos)

#### 4.4 Recomendaciones de Optimización

Identificar oportunidades:
- **Performance**:
  - Falta de índices en columnas WHERE/JOIN
  - SELECT * en lugar de columnas específicas
  - Subconsultas que pueden ser JOINs
  - Uso de cursores (considerar alternativas set-based)
  - Funciones no-SARGable en WHERE
  - Hints innecesarios

- **Mantenibilidad**:
  - Código duplicado
  - Nombres descriptivos
  - Comentarios ausentes o desactualizados
  - Complejidad ciclomática alta

- **Compatibilidad (según versión SQL Server)**:
  - Características deprecadas
  - Funciones más modernas disponibles
  - Nuevas características de seguridad

### Paso 5: Generar Documentación Markdown

Crear un archivo markdown por objeto con la siguiente estructura:

```markdown
# [Nombre del Objeto]

## Información General

- **Tipo**: [Stored Procedure / Function / View / Table]
- **Nombre completo**: [Schema].[Nombre]
- **Versión SQL Server**: [versión especificada]
- **Última actualización**: [fecha de análisis]

## Descripción

[Descripción clara y concisa del propósito del objeto]

## Definición

### Parámetros de Entrada
[Si aplica - tabla con nombre, tipo, descripción]

### Parámetros de Salida / Retorno
[Si aplica - descripción del valor retornado]

### Dependencias
- Tablas utilizadas: [lista]
- Objetos referenciados: [lista]

## Lógica de Ejecución

[Descripción paso a paso de lo que hace el código]

1. [Paso 1]
2. [Paso 2]
...

## Análisis de Seguridad

### Vulnerabilidades Identificadas
[Listar vulnerabilidades encontradas con severidad: CRÍTICA, ALTA, MEDIA, BAJA]

### Recomendaciones de Seguridad
[Mejoras específicas basadas en OWASP y desarrollo seguro]

## Recomendaciones de Optimización

### Performance
[Sugerencias para mejorar rendimiento]

### Mantenibilidad
[Mejoras para código más limpio y mantenible]

### Compatibilidad
[Actualizaciones disponibles según versión SQL Server]

## Código Fuente

```sql
[Código SQL completo]
```

## Referencias

- OWASP Top 10: [enlaces relevantes]
- SQL Server Best Practices: [documentación Microsoft]
```

### Paso 6: Resumen de Documentación

Crear un archivo `README.md` en la carpeta destino con:
- Índice de todos los objetos documentados
- Resumen de hallazgos de seguridad críticos
- Estadísticas generales (cantidad por tipo de objeto)
- Priorización de recomendaciones

## Consideraciones Especiales

### Versiones SQL Server

Conocer características y deprecaciones por versión:

- **SQL Server 2008 / 2008 R2**: Introducción de tipos de datos `DATE`, `TIME`, `DATETIME2`, `DATETIMEOFFSET`; soporte para filestream, change data capture (CDC), policy-based management. Sin soporte para: Always Encrypted, Row-Level Security, JSON, columnas calculadas persistidas con funciones no deterministas. Evitar funciones y sintaxis deprecadas en versiones posteriores como `TEXT`, `NTEXT`, `IMAGE` (reemplazar por `VARCHAR(MAX)`, `NVARCHAR(MAX)`, `VARBINARY(MAX)`). Fin de soporte extendido: julio 2019.
- **SQL Server 2012**: Introducción de columnas calculadas, secuencias
- **SQL Server 2014**: In-Memory OLTP, Buffer Pool Extension
- **SQL Server 2016**: Always Encrypted, Row-Level Security, JSON
- **SQL Server 2017**: Graph Database, Python/R integration
- **SQL Server 2019**: Data Classification, Intelligent Query Processing
- **SQL Server 2022**: Ledger tables, JSON enhancements

### Patrones de Seguridad OWASP Específicos para SQL

1. **A01:2021 – Broken Access Control**
   - Verificar permisos granulares
   - Row-Level Security cuando corresponda

2. **A03:2021 – Injection**
   - SQL Injection prevention
   - Validación de entradas

3. **A04:2021 – Insecure Design**
   - Arquitectura de datos segura
   - Separación de responsabilidades

4. **A05:2021 – Security Misconfiguration**
   - Configuraciones por defecto inseguras
   - Permisos excesivos

5. **A07:2021 – Identification and Authentication Failures**
   - Gestión de credenciales
   - Autenticación segura

### Herramientas y Técnicas

- Usar expresiones regulares para detectar patrones inseguros
- Análisis estático del código SQL
- Comparar con baseline de mejores prácticas
- Referencias: Microsoft SQL Server Best Practices, OWASP Cheat Sheets

## Ejemplo de Uso

```
Usuario: "Necesito documentar los stored procedures de mi base de datos SQL Server"
Agente: [carga este skill]
1. ¿Qué versión de SQL Server? → "SQL Server 2019"
2. ¿Carpeta con archivos .sql? → "./database/procedures"
3. [Valida: encuentra 15 archivos .sql]
4. ¿Carpeta destino? → "./docs/database"
5. [Analiza cada archivo]
6. [Genera 15 archivos .md + README.md]
7. "Documentación generada: 15 objetos analizados, 3 vulnerabilidades críticas identificadas"
```

## Salida Esperada

- Archivos markdown individuales por cada objeto SQL
- Documentación estructurada y profesional
- Recomendaciones priorizadas y accionables
- README.md con índice y resumen ejecutivo
- Análisis de seguridad basado en frameworks reconocidos

## Validación Final

Antes de completar:
- [ ] Todos los archivos .sql fueron procesados
- [ ] Documentación generada en carpeta destino
- [ ] Recomendaciones de seguridad incluidas
- [ ] Sugerencias de optimización documentadas
- [ ] README.md creado con índice
- [ ] Versión SQL Server considerada en el análisis
