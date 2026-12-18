-- 05_calidad_datos.sql
-- Reproduce en SQL los controles de calidad del registro del proyecto de Excel
-- (online_retail_II.txt). Cada hoja original se reconstruye por fecha:
--   2009-2010: filas anteriores al 10/12/2010
--   2010-2011: filas desde el 1/12/2010
-- (el solapamiento del 1 al 9/12/2010 cuenta en las dos, como en el log).

CREATE VIEW ventas_por_hoja AS
SELECT '2009-2010'::text AS hoja, l.*
FROM ventas_limpio l
WHERE invoicedate < '2010-12-10'
UNION ALL
SELECT '2010-2011'::text, l.*
FROM ventas_limpio l
WHERE invoicedate >= '2010-12-01';

-- 1) Controles por hoja. Esperado (2009-2010 / 2010-2011) en cada línea.
SELECT
    hoja,
    COUNT(*)                                                             AS filas,                -- 525461 / 541910
    COUNT(DISTINCT invoice)                                              AS facturas,             -- 28816 / 25900
    COUNT(*) FILTER (WHERE estado_factura = 'Cancelación')               AS filas_cancelacion,    -- 10206 / 9288
    COUNT(DISTINCT invoice) FILTER (WHERE estado_factura = 'Cancelación') AS facturas_cancelacion, -- 4592 / 3836
    COUNT(*) FILTER (WHERE description IS NULL)                          AS descripcion_vacia,    -- 2928 / 1454
    COUNT(*) FILTER (WHERE quantity < 0)                                 AS cantidad_negativa,    -- 12326 / 10624
    MIN(invoicedate)                                                     AS fecha_minima,         -- 2009-12-01 07:45 / 2010-12-01 08:26
    MAX(invoicedate)                                                     AS fecha_maxima,         -- 2010-12-09 20:01 / 2011-12-09 12:50
    COUNT(*) FILTER (WHERE price = 0)                                    AS precio_cero,          -- 3687 / 2515
    COUNT(*) FILTER (WHERE price < 0)                                    AS precio_negativo,      -- 3 / 2
    COUNT(*) FILTER (WHERE customer_id IS NULL)                          AS sin_customer_id,      -- 107927 / 135080
    COUNT(*) FILTER (WHERE price = 0 AND description IS NULL)            AS precio_cero_sin_desc, -- 2928 / 1454
    COUNT(*) FILTER (WHERE price = 0 AND customer_id IS NULL)            AS precio_cero_sin_cli,  -- 3656 / 2475
    COUNT(*) FILTER (WHERE country IS NULL OR TRIM(country) = '')        AS pais_vacio            -- 0 / 0
FROM ventas_por_hoja
GROUP BY hoja
ORDER BY hoja;

-- 2) Filas duplicadas dentro de cada hoja (filas idénticas en las 8 columnas,
--    sin contar la primera copia). Esperado: 6865 / 5268
SELECT hoja, COUNT(*) AS filas_duplicadas
FROM (
    SELECT hoja,
           ROW_NUMBER() OVER (
               PARTITION BY hoja, invoice, stockcode, description, quantity,
                            invoicedate, price, customer_id, country
           ) AS rn
    FROM ventas_por_hoja
) x
WHERE rn > 1
GROUP BY hoja
ORDER BY hoja;

-- 3) Filas por tipo de línea y hoja.
--    Esperado 2009-2010: Producto 522504, Envío 1739, Descuento 100, Cargo bancario 65,
--      Ajuste 920, Prueba 17, Vale de regalo 66, Cargo Amazon 9, Muestra 41
--    Esperado 2010-2011: Producto 538981, Envío 2111, Descuento 77, Cargo bancario 37,
--      Ajuste 573, Vale de regalo 34, Cargo Amazon 34, Muestra 63 (Prueba no aparece: 0 filas)
SELECT hoja, tipo_linea, COUNT(*) AS filas
FROM ventas_por_hoja
GROUP BY hoja, tipo_linea
ORDER BY hoja, filas DESC;

-- 4) Tabla final: tiene que dar 1044848 filas.
SELECT COUNT(*) AS filas_ventas_limpio FROM ventas_limpio;

-- Resultado: los controles coinciden con el registro del proyecto de Excel.
-- Única diferencia detectada: la factura A563185 (StockCode B, precio positivo)
-- figuraba como Producto en el registro y se clasifica como Ajuste, igual que
-- A563186 y A563187. El registro se corrigió.