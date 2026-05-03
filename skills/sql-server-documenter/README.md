# SQL Server Database Documenter Skill

Skill de GitHub Copilot para generar documentación técnica completa de objetos de SQL Server con análisis de seguridad y recomendaciones de optimización.

## 🎯 Propósito

Automatizar la generación de documentación técnica profesional para objetos de base de datos SQL Server, incluyendo:
- Análisis detallado de código SQL
- Identificación de vulnerabilidades de seguridad (OWASP)
- Recomendaciones de optimización de performance
- Mejores prácticas de desarrollo seguro
- Sugerencias de compatibilidad según versión SQL Server

## 📋 Características

- ✅ **Validación de entrada**: Verificación obligatoria de versión SQL Server y archivos .sql
- ✅ **Análisis de seguridad**: Detección de SQL Injection, permisos excesivos, datos expuestos
- ✅ **Optimización de performance**: Índices faltantes, queries ineficientes, cursores
- ✅ **Compatibilidad**: Recomendaciones específicas por versión de SQL Server
- ✅ **Documentación estructurada**: Formato markdown profesional y consistente
- ✅ **Resumen ejecutivo**: README con índice y priorización de hallazgos

## 🚀 Uso

### Invocación por Slash Command

```
/sql-server-documenter
```

### Invocación Natural

Simplemente describe lo que necesitas:
- "Documenta los objetos SQL de la carpeta database/procedures"
- "Genera documentación markdown de mis stored procedures"
- "Analiza la seguridad de los objetos SQL Server"
- "Necesito documentar la base de datos con recomendaciones de mejora"

## 📝 Flujo de Trabajo

### 1. Versión SQL Server (Obligatorio)
El skill solicitará la versión de SQL Server:
- SQL Server 2012
- SQL Server 2014
- SQL Server 2016
- SQL Server 2017
- SQL Server 2019
- SQL Server 2022

**¿Por qué es importante?** Determina:
- Características disponibles
- Funciones deprecadas
- Mejores prácticas aplicables
- Recomendaciones de upgrade

### 2. Carpeta de Origen
Ruta donde se encuentran los archivos SQL a documentar.

**Validación automática**:
- ✅ Verifica existencia de archivos `.sql`
- ❌ Si no hay archivos .sql → Error y re-solicitud
- 📋 Lista archivos encontrados para confirmación

### 3. Carpeta de Destino
Ubicación donde se generará la documentación markdown.

**El skill creará**:
- Un archivo `.md` por cada objeto SQL
- Un `README.md` con índice y resumen
- Estructura organizada por tipo de objeto (opcional)

### 4. Análisis Automático
Para cada archivo SQL, el skill analiza:

#### Identificación
- Nombre del objeto
- Tipo (SP, Function, View, Table, Trigger)
- Dependencias
- Parámetros

#### Seguridad (OWASP)
- 🚨 **Crítico**: SQL Injection, credenciales hardcodeadas
- ⚠️ **Alto**: SELECT *, permisos excesivos
- ⚡ **Medio**: Validaciones faltantes, errores expuestos
- ℹ️ **Bajo**: Mejoras menores

#### Performance
- Índices faltantes o redundantes
- Queries ineficientes (subconsultas, cursores)
- Funciones non-SARGable
- Operaciones costosas

#### Mejores Prácticas
- Mantenibilidad del código
- Convenciones de nombres
- Comentarios y documentación
- Modularidad

### 5. Documentación Generada

#### Archivo por Objeto (ejemplo: `usp_GetOrders.md`)
```markdown
# Nombre del Objeto

## Información General
- Tipo, Nombre, Versión SQL Server

## Descripción
Propósito y funcionalidad

## Definición
Parámetros, retornos, dependencias

## Lógica de Ejecución
Paso a paso de la ejecución

## Análisis de Seguridad
### Vulnerabilidades Identificadas
### Recomendaciones de Seguridad

## Recomendaciones de Optimización
### Performance
### Mantenibilidad
### Compatibilidad

## Código Fuente
```sql
[código completo]
```

## Referencias
Enlaces a OWASP, Microsoft Docs
```

#### README.md (resumen ejecutivo)
- Índice de todos los objetos
- Estadísticas (cantidad por tipo)
- Hallazgos críticos de seguridad
- Recomendaciones priorizadas
- Métricas generales

## 📚 Recursos Incluidos

El skill incluye referencias detalladas:

### [security-patterns.md](./references/security-patterns.md)
- Patrones de código inseguro
- Soluciones para cada vulnerabilidad
- Checklist de seguridad OWASP
- Ejemplos de código seguro

### [performance-optimization.md](./references/performance-optimization.md)
- Técnicas de optimización
- Queries de diagnóstico
- Índices y estadísticas
- Mejores prácticas

### [sql-server-versions.md](./references/sql-server-versions.md)
- Características por versión
- Funciones deprecadas
- Recomendaciones de upgrade
- Matriz de compatibilidad

### [documentation-example.md](./references/documentation-example.md)
- Ejemplo completo de documentación
- Formato y estructura
- Todos los componentes explicados

## 🎯 Casos de Uso

### Migración de Aplicaciones
Documentar código SQL legacy antes de migrar a:
- Azure SQL Database
- SQL Server más nuevo
- PostgreSQL/MySQL (identificar incompatibilidades)

### Auditoría de Seguridad
Identificar vulnerabilidades en código SQL existente:
- SQL Injection
- Exposición de datos sensibles
- Permisos inadecuados

### Revisión de Código
Antes de deployment:
- Verificar mejores prácticas
- Optimización de queries
- Code quality

### Onboarding de Equipo
Documentación para nuevos desarrolladores:
- Entendimiento rápido del sistema
- Convenciones del proyecto
- Dependencias entre objetos

### Cumplimiento y Gobernanza
Documentación para auditorías:
- OWASP compliance
- Security baselines
- Performance standards

## 🔍 Tipos de Objetos Soportados

- ✅ **Stored Procedures**: Análisis completo de lógica y seguridad
- ✅ **Functions**: Scalar, Table-Valued, Inline
- ✅ **Views**: Análisis de performance y seguridad
- ✅ **Tables**: DDL, índices, constraints
- ✅ **Triggers**: Lógica, performance impact
- ✅ **Indexes**: Análisis de fragmentación y uso

## ⚙️ Configuración

No requiere configuración adicional. El skill está listo para usar una vez instalado en `.github/skills/sql-server-documenter/`.

## 📊 Ejemplo de Salida

```
📁 Carpeta destino: ./docs/database/
├── README.md                    # Resumen ejecutivo
├── usp_GetCustomerOrders.md     # 3 vulnerabilidades, 5 mejoras
├── usp_ProcessPayment.md        # 1 crítica, 3 altas
├── fn_CalculateDiscount.md      # 0 vulnerabilidades, 2 mejoras
├── vw_CustomerSummary.md        # 1 alta, 1 media
└── trg_Orders_Audit.md          # 0 vulnerabilidades, 1 mejora

✅ Documentación generada: 5 objetos
🚨 Vulnerabilidades críticas: 1
⚠️ Vulnerabilidades altas: 4
📈 Recomendaciones de performance: 12
```

## 🛠️ Troubleshooting

### "No se encontraron archivos .sql"
- Verifica que la ruta sea correcta
- Asegúrate de que los archivos tengan extensión `.sql`
- Usa rutas relativas desde la raíz del proyecto

### "Versión SQL Server no especificada"
- El skill REQUIERE la versión para análisis preciso
- Si no conoces la versión, ejecuta: `SELECT @@VERSION`

### "Documentación incompleta"
- Verifica permisos de escritura en carpeta destino
- Revisa que los archivos SQL tengan formato válido
- Archivos muy grandes pueden requerir análisis en lotes

## 🤝 Contribuciones

Para mejorar el skill:
1. Añade patrones de seguridad en `references/security-patterns.md`
2. Actualiza optimizaciones en `references/performance-optimization.md`
3. Agrega features de nuevas versiones en `references/sql-server-versions.md`

## 📄 Licencia

Este skill es parte del repositorio de documentación de bases de datos.

## 🔗 Referencias

- [OWASP Top 10](https://owasp.org/Top10/)
- [Microsoft SQL Server Best Practices](https://docs.microsoft.com/en-us/sql/relational-databases/security/)
- [T-SQL Coding Standards](https://www.sqlservercentral.com/articles/t-sql-coding-standards)
- [SQL Server Security Best Practices](https://docs.microsoft.com/en-us/sql/relational-databases/security/sql-server-security-best-practices)

---

**Versión**: 1.0.0  
**Última actualización**: Abril 2026  
**Mantenedor**: Team Database Documentation
