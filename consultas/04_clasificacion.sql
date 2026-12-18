-- 04_clasificacion.sql
-- Se clasifican las filas con columnas nuevas, sin borrar nada.
-- Equivale a las columnas de Power Query: Estado_Factura, Tipo_Linea,
-- Precio_Cero, Cliente_Identificado e Ingreso.

CREATE TABLE ventas_limpio AS
SELECT
    id, invoice, stockcode, description, quantity,
    invoicedate, price, customer_id, country,

    CASE WHEN invoice LIKE 'C%' THEN 'Cancelación' ELSE 'Venta' END AS estado_factura,

    CASE
        WHEN stockcode IN ('POST', 'DOT', 'C2')   THEN 'Envío'
        WHEN stockcode = 'D'                      THEN 'Descuento'
        WHEN stockcode = 'BANK CHARGES'           THEN 'Cargo bancario'
        WHEN stockcode = 'AMAZONFEE'              THEN 'Cargo Amazon'
        WHEN stockcode IN ('ADJUST', 'M', 'B')    THEN 'Ajuste'
        WHEN stockcode = 'S'                      THEN 'Muestra'
        WHEN stockcode LIKE 'TEST%'               THEN 'Prueba'
        WHEN LEFT(stockcode, 5) = 'gift_'         THEN 'Vale de regalo'
        ELSE 'Producto'
    END AS tipo_linea,

    CASE WHEN price = 0 THEN 'Sí' ELSE 'No' END AS precio_cero,

    CASE WHEN customer_id IS NULL THEN 'No' ELSE 'Sí' END AS cliente_identificado,

    quantity * price AS ingreso
FROM ventas_unica;

-- Ingreso neto de productos: tiene que dar 18823508,65
SELECT ROUND(SUM(ingreso), 2) FROM ventas_limpio WHERE tipo_linea = 'Producto';

-- Ingreso total sin filtrar: tiene que dar 18909762,12
SELECT ROUND(SUM(ingreso), 2) FROM ventas_limpio;

-- Filas por tipo de línea
SELECT tipo_linea, COUNT(*) AS filas
FROM ventas_limpio
GROUP BY tipo_linea
ORDER BY filas DESC;
-- QUITAR PARA ABAJO
SELECT ROUND(SUM(ingreso), 2) AS diferencia
FROM ventas_limpio
WHERE stockcode IN ('B', 'S', 'AMAZONFEE')
  AND invoicedate < '2010-12-01';

 SELECT invoice, invoicedate, price, ingreso, tipo_linea
FROM ventas_limpio
WHERE stockcode = 'B'
ORDER BY invoicedate;