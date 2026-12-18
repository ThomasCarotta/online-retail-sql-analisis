-- 06_analisis.sql
-- Análisis de ventas. Reproduce los resultados del proyecto de Excel.
-- Ventas = solo Tipo_Linea 'Producto', ingreso neto (las cancelaciones restan).
-- Dic-2009 y dic-2011 son meses parciales (el dataset termina el 9/12/2011).

-- ============================================================
-- 1. Ingreso por período
-- ============================================================

-- 1.1 Por año. Esperado: 2009 = 781541,69 | 2010 = 9168080,95 | 2011 = 9024451,54
SELECT
    EXTRACT(YEAR FROM invoicedate)::int AS anio,
    ROUND(SUM(ingreso), 2)              AS ingreso
FROM ventas_limpio
WHERE tipo_linea = 'Producto'
GROUP BY anio
ORDER BY anio;

-- 1.2 Por trimestre, con su peso dentro del año.
-- Esperado: 2010 T1 1888228,08 | T2 1920992,82 | T3 2125506,70 | T4 3233353,35 (35,3 %)
--           2011 T1 1761499,53 | T2 1940136,42 | T3 2392830,83 | T4 2929984,76 (parcial)
WITH por_trimestre AS (
    SELECT
        EXTRACT(YEAR FROM invoicedate)::int    AS anio,
        EXTRACT(QUARTER FROM invoicedate)::int AS trimestre,
        SUM(ingreso)                           AS ingreso
    FROM ventas_limpio
    WHERE tipo_linea = 'Producto'
    GROUP BY anio, trimestre
)
SELECT
    anio,
    trimestre,
    ROUND(ingreso, 2) AS ingreso,
    ROUND(100 * ingreso / SUM(ingreso) OVER (PARTITION BY anio), 1) AS pct_del_anio
FROM por_trimestre
ORDER BY anio, trimestre;

-- 1.3 Por mes.
-- Esperado (spot checks): oct-2010 1072467,65 | nov-2010 1400559,24
--                         oct-2011 1060377,03 | nov-2011 1429341,66 | dic-2011 440266,07 (parcial)
SELECT
    EXTRACT(YEAR FROM invoicedate)::int  AS anio,
    EXTRACT(MONTH FROM invoicedate)::int AS mes,
    ROUND(SUM(ingreso), 2)               AS ingreso
FROM ventas_limpio
WHERE tipo_linea = 'Producto'
GROUP BY anio, mes
ORDER BY anio, mes;

-- 1.4 Variación contra el mismo mes del año anterior (LAG de 12 meses).
-- Esperado: sep-2011 +19,9 % | oct-2011 -1,1 % | nov-2011 +2,1 %
-- Los primeros 12 meses dan NULL (no tienen el mismo mes del año anterior).
-- Dic-2010 se compara contra dic-2009 y dic-2011 es parcial: no interpretarlos.
WITH por_mes AS (
    SELECT
        DATE_TRUNC('month', invoicedate)::date AS mes,
        SUM(ingreso)                           AS ingreso
    FROM ventas_limpio
    WHERE tipo_linea = 'Producto'
    GROUP BY 1
)
SELECT
    mes,
    ROUND(ingreso, 2) AS ingreso,
    ROUND(100 * (ingreso / LAG(ingreso, 12) OVER (ORDER BY mes) - 1), 1) AS var_vs_anio_anterior
FROM por_mes
ORDER BY mes;

-- ============================================================
-- 2. Ingreso por país
-- ============================================================

-- 2.1 Top 10 países con su peso sobre el total.
-- Esperado: United Kingdom 16213893,97 (85,5 %) | EIRE 603407,10 (3,2 %)
--           Netherlands 546097,08 (2,9 %) | Germany 375132,18 (2,0 %) | France 293626,34 (1,5 %)
SELECT
    country,
    ROUND(SUM(ingreso), 2) AS ingreso,
    ROUND(100 * SUM(ingreso) / SUM(SUM(ingreso)) OVER (), 1) AS pct_del_total
FROM ventas_limpio
WHERE tipo_linea = 'Producto'
GROUP BY country
ORDER BY SUM(ingreso) DESC
LIMIT 10;

-- 2.2 Peso de los 5 primeros países. Esperado: 95,0 %
WITH por_pais AS (
    SELECT country, SUM(ingreso) AS ingreso
    FROM ventas_limpio
    WHERE tipo_linea = 'Producto'
    GROUP BY country
),
top5 AS (
    SELECT ingreso FROM por_pais ORDER BY ingreso DESC LIMIT 5
)
SELECT ROUND(100 * SUM(ingreso) / (SELECT SUM(ingreso) FROM por_pais), 1) AS pct_top5
FROM top5;

-- ============================================================
-- 3. Ingreso por cliente
-- ============================================================

-- 3.1 Clientes identificados vs sin Customer ID.
-- Esperado: Sí 16404692,37 (86,5 %) | No 2569381,82 (13,5 %)
SELECT
    cliente_identificado,
    ROUND(SUM(ingreso), 2) AS ingreso,
    ROUND(100 * SUM(ingreso) / SUM(SUM(ingreso)) OVER (), 1) AS pct_del_total
FROM ventas_limpio
WHERE tipo_linea = 'Producto'
GROUP BY cliente_identificado;

-- 3.2 Top 10 clientes, con su peso sobre el ingreso de clientes identificados.
-- Esperado: 18102 578408,64 (3,5 %) | 14646 523202,74 (3,2 %) | 14156 297961,56 (1,8 %) | ...
SELECT
    customer_id,
    ROUND(SUM(ingreso), 2) AS ingreso,
    ROUND(100 * SUM(ingreso) / SUM(SUM(ingreso)) OVER (), 1) AS pct_de_identificados
FROM ventas_limpio
WHERE tipo_linea = 'Producto' AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY SUM(ingreso) DESC
LIMIT 10;

-- 3.3 Concentración del top 10. Esperado: 2660456,26 = 16,2 % de lo identificado
WITH por_cliente AS (
    SELECT customer_id, SUM(ingreso) AS ingreso
    FROM ventas_limpio
    WHERE tipo_linea = 'Producto' AND customer_id IS NOT NULL
    GROUP BY customer_id
),
top10 AS (
    SELECT ingreso FROM por_cliente ORDER BY ingreso DESC LIMIT 10
)
SELECT
    ROUND(SUM(ingreso), 2) AS ingreso_top10,
    ROUND(100 * SUM(ingreso) / (SELECT SUM(ingreso) FROM por_cliente), 1) AS pct_de_identificados
FROM top10;

-- ============================================================
-- 4. Ingreso por producto (agrupado por descripción, como en el Excel)
-- ============================================================

-- 4.1 Top 10 productos con su peso sobre el total.
-- Esperado: REGENCY CAKESTAND 3 TIER 314513,47 (1,7 %) | WHITE HANGING HEART T-LIGHT HOLDER 251944,32 (1,3 %) | ...
SELECT
    description,
    ROUND(SUM(ingreso), 2) AS ingreso,
    ROUND(100 * SUM(ingreso) / SUM(SUM(ingreso)) OVER (), 1) AS pct_del_total
FROM ventas_limpio
WHERE tipo_linea = 'Producto'
GROUP BY description
ORDER BY SUM(ingreso) DESC
LIMIT 10;

-- 4.2 Concentración del top 10. Esperado: 1391807,25 = 7,3 % del total
WITH por_producto AS (
    SELECT description, SUM(ingreso) AS ingreso
    FROM ventas_limpio
    WHERE tipo_linea = 'Producto'
    GROUP BY description
),
top10 AS (
    SELECT ingreso FROM por_producto ORDER BY ingreso DESC LIMIT 10
)
SELECT
    ROUND(SUM(ingreso), 2) AS ingreso_top10,
    ROUND(100 * SUM(ingreso) / (SELECT SUM(ingreso) FROM por_producto), 1) AS pct_del_total
FROM top10;