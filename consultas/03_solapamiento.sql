SELECT MAX(invoicedate) FROM ventas_tipada WHERE id <= 525461;
SELECT MIN(invoicedate) FROM ventas_tipada WHERE id >  525461;

SELECT COUNT(*) FROM ventas_tipada
WHERE id <= 525461 AND invoicedate >= '2010-12-01';

SELECT COUNT(*) FROM ventas_tipada
WHERE id >  525461 AND invoicedate <  '2010-12-10';

SELECT invoice, stockcode, description, quantity, invoicedate, price, customer_id, country
FROM ventas_tipada WHERE id <= 525461 AND invoicedate >= '2010-12-01'
EXCEPT ALL
SELECT invoice, stockcode, description, quantity, invoicedate, price, customer_id, country
FROM ventas_tipada WHERE id > 525461 AND invoicedate < '2010-12-10';