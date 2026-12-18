ALTER TABLE ventas_raw ADD COLUMN id bigserial;

CREATE TABLE ventas_tipada AS
SELECT
    id,
    TRIM(invoice)                                   AS invoice,
    TRIM(stockcode)                                 AS stockcode,
    NULLIF(TRIM(description), '')                   AS description,
    quantity::integer                               AS quantity,
    to_timestamp(invoicedate, 'DD/MM/YYYY HH24:MI')::timestamp AS invoicedate,
    REPLACE(price, ',', '.')::numeric               AS price,
    NULLIF(TRIM(customer_id), '')::integer          AS customer_id,
    country
FROM ventas_raw;