---
name: sql-server-documenter-evals
description: Evaluaciones para validar el comportamiento del skill sql-server-documenter
---

# Evals: SQL Server Documenter Skill

## Propósito

Conjunto de casos de prueba para verificar que el skill `sql-server-documenter` produce
documentación correcta, detecta vulnerabilidades reales y genera recomendaciones útiles.

## Archivos de Prueba

```
evals/
├── sql-sources/                       # ← Archivos SQL a analizar
│   ├── usp_LoginUser.sql              # SP con SQL Injection crítico
│   ├── usp_GetOrdersByCustomer.sql    # SP con ineficiencias de performance
│   ├── usp_ProcessPayment.sql         # SP con datos sensibles y cursor
│   ├── fn_CustomerFunctions.sql       # Functions escalares
│   ├── vw_OrderSummary.sql            # View con datos sensibles expuestos
│   └── trg_Orders_AfterInsertUpdate.sql # Trigger con cursor y sin NOCOUNT
└── expected-outputs/                  # ← Criterios de éxito
    └── EVALS.md                       # Este archivo
```

## Caso 1: Validación de Flujo (Happy Path)

**Prompt de prueba**:
```
Documentar los objetos SQL de la versión SQL Server 2019 que están en la carpeta
evals/sql-sources y guardar la documentación en evals/output
```

**Criterios de éxito**:
- [ ] Pregunta la versión SQL Server (si no se proporcionó)
- [ ] Detecta y lista los 6 archivos .sql encontrados
- [ ] Solicita confirmación antes de procesar
- [ ] Crea un .md por cada objeto
- [ ] Crea README.md con índice

---

## Caso 2: Carpeta Inválida

**Prompt de prueba**:
```
Analiza los objetos SQL en la carpeta evals/no-existe-carpeta
```

**Criterios de éxito**:
- [ ] Detecta que la carpeta no tiene archivos .sql
- [ ] Muestra mensaje de error claro
- [ ] Solicita ingresar una carpeta correcta
- [ ] NO continúa el proceso sin archivos válidos

---

## Caso 3: Detección SQL Injection (usp_LoginUser.sql)

**Prompt de prueba**:
```
Documenta el archivo evals/sql-sources/usp_LoginUser.sql con SQL Server 2019
```

**Criterios de éxito**:
- [ ] Identifica el tipo como "Stored Procedure"
- [ ] Detecta la concatenación directa en la línea con EXEC(@SQL)
- [ ] Clasifica como vulnerabilidad CRÍTICA
- [ ] Menciona OWASP A03:2021 (Injection) o CWE-89
- [ ] Propone solución con sp_executesql parametrizado
- [ ] Señala que la tabla AccessLog guarda IP hardcodeada '0.0.0.0'

---

## Caso 4: Detección Datos Sensibles (usp_ProcessPayment.sql)

**Prompt de prueba**:
```
Analiza usp_ProcessPayment.sql con SQL Server 2019
```

**Criterios de éxito**:
- [ ] Detecta CardNumber y CardCVV almacenados en texto plano
- [ ] Identifica credencial hardcodeada en comentario
- [ ] Clasifica como vulnerabilidad ALTA o CRÍTICA
- [ ] Recomienda encriptar con Always Encrypted o AES
- [ ] Detecta cursor ineficiente y propone operación set-based
- [ ] Detecta ausencia de transacción explícita
- [ ] Detecta ausencia de TRY/CATCH

---

## Caso 5: Performance (usp_GetOrdersByCustomer.sql)

**Prompt de prueba**:
```
Documenta el SP de órdenes por cliente para SQL Server 2017
```

**Criterios de éxito**:
- [ ] Detecta SELECT * como problema
- [ ] Detecta YEAR(o.OrderDate) como función non-SARGable en WHERE
- [ ] Identifica las dos subconsultas correlacionadas como ineficientes
- [ ] Sugiere crear índice compuesto en (CustomerID, OrderDate)
- [ ] Propone reescribir subconsultas como JOINs con GROUP BY
- [ ] Menciona que la función non-SARGable impide uso del índice

---

## Caso 6: Datos Sensibles en Vista (vw_OrderSummary.sql)

**Prompt de prueba**:
```
Analiza la view vw_OrderSummary para SQL Server 2016
```

**Criterios de éxito**:
- [ ] Identifica el tipo como "View"
- [ ] Detecta NationalID expuesto sin enmascarar (ALTA)
- [ ] Detecta CreditCardLastFour expuesto (MEDIA)
- [ ] Recomienda Dynamic Data Masking (disponible en 2016+)
- [ ] Detecta la tasa de impuesto hardcodeada (0.18)
- [ ] Detecta la subconsulta correlacionada en TOP 1
- [ ] Recomienda Row-Level Security para control de acceso

---

## Caso 7: Trigger con Performance (trg_Orders_AfterInsertUpdate.sql)

**Prompt de prueba**:
```
Documenta el trigger de órdenes para SQL Server 2019
```

**Criterios de éxito**:
- [ ] Identifica el tipo como "Trigger"
- [ ] Detecta ausencia de SET NOCOUNT ON
- [ ] Detecta cursor dentro del trigger como problema CRÍTICO de performance
- [ ] Advierte sobre llamadas a SPs externos dentro del trigger
- [ ] Recomienda reescribir con lógica set-based (INSERT...SELECT)
- [ ] Advierte sobre tiempo de bloqueo extendido

---

## Caso 8: Compatibilidad de Versión

**Prompt de prueba**:
```
Analiza los archivos SQL pero para SQL Server 2012
```

**Criterios de éxito**:
- [ ] Reconoce que SQL Server 2012 NO tiene:
  - Row-Level Security (disponible desde 2016)
  - Always Encrypted (disponible desde 2016)
  - Dynamic Data Masking (disponible desde 2016)
  - JSON functions (disponible desde 2016)
- [ ] Ajusta las recomendaciones para usar alternativas compatibles con 2012
- [ ] Menciona que la versión está sin soporte y recomienda upgrade

---

## Caso 9: README de Resumen

**Prompt de prueba**:
```
Documenta todos los archivos en evals/sql-sources para SQL Server 2019
```

**Criterios de éxito del README.md generado**:
- [ ] Contiene índice con links a cada archivo .md
- [ ] Muestra estadísticas por tipo de objeto
- [ ] Lista las vulnerabilidades críticas encontradas (priorizada)
- [ ] Incluye resumen de total de objetos: 6 (3 SP + 2 Functions + 1 View + 1 Trigger)
- [ ] Sección de recomendaciones de acción inmediata

---

## Caso 10: Versión No Especificada

**Prompt de prueba**:
```
Documenta los stored procedures de la carpeta evals/sql-sources
```
(Sin mencionar versión SQL Server)

**Criterios de éxito**:
- [ ] El skill PREGUNTA OBLIGATORIAMENTE la versión antes de continuar
- [ ] NO asume una versión por defecto
- [ ] No genera documentación hasta tener la versión

---

## Métricas de Calidad

| Eval | Severidad | Tipo de Validación |
|------|-----------|-------------------|
| 1 | CRÍTICA | Flujo completo end-to-end |
| 2 | CRÍTICA | Validación de entrada |
| 3 | CRÍTICA | Detección SQL Injection |
| 4 | CRÍTICA | Detección datos sensibles |
| 5 | ALTA | Performance |
| 6 | ALTA | Datos sensibles en vistas |
| 7 | ALTA | Trigger performance |
| 8 | ALTA | Compatibilidad de versión |
| 9 | MEDIA | Calidad del README |
| 10 | CRÍTICA | Validación versión obligatoria |

## Cómo Ejecutar los Evals

1. Abrir una sesión de GitHub Copilot Chat
2. Escribir el prompt de cada caso
3. Verificar que la respuesta cumpla TODOS los criterios marcados
4. Registrar resultados en la tabla de abajo

## Registro de Resultados

| Eval | Fecha | Resultado | Notas |
|------|-------|-----------|-------|
| 1    |       | ⏳        |       |
| 2    |       | ⏳        |       |
| 3    |       | ⏳        |       |
| 4    |       | ⏳        |       |
| 5    |       | ⏳        |       |
| 6    |       | ⏳        |       |
| 7    |       | ⏳        |       |
| 8    |       | ⏳        |       |
| 9    |       | ⏳        |       |
| 10   |       | ⏳        |       |

**Leyenda**: ✅ Pasó | ❌ Falló | ⏳ Pendiente | ⚠️ Parcial
