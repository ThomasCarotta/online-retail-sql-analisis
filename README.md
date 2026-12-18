# Análisis de ventas minoristas con SQL: Online Retail II

Proyecto de análisis de datos en PostgreSQL sobre más de un millón de transacciones de una tienda online del Reino Unido: carga, limpieza, clasificación, control de calidad y análisis de ventas, todo con SQL.

Es la segunda etapa de un mismo dataset analizado con distintas herramientas. La primera, con Excel, está en [online-retail-excel-analisis](https://github.com/ThomasCarotta/online-retail-excel-analisis). **Los resultados de este proyecto coinciden con los del Excel.**

## Resumen

Se cargaron las dos hojas del dataset (dic-2009 a dic-2011) en PostgreSQL, se limpiaron y clasificaron sin borrar filas, y se respondieron las mismas preguntas de negocio: cómo evolucionan las ventas, qué tan estacionales son y qué tan concentrado está el ingreso por país, cliente y producto.

**Hallazgos principales**

1. **Crecimiento moderado:** entre enero y septiembre, el ingreso de 2011 superó al de 2010 en ~2,7 %, con un recorrido desparejo por trimestre (-6,7 %, +1,0 % y +12,6 %).
2. **Fuerte estacionalidad:** el cuarto trimestre de 2010 concentró el 35,3 % del ingreso anual, y octubre y noviembre son los dos meses más fuertes en ambos años.
3. **Dependencia de un solo mercado:** el Reino Unido aporta el 85,5 % del ingreso y los 5 primeros países, el 95,0 %.
4. **Sin dependencia de clientes ni productos individuales:** el top 10 de clientes pesa 16,2 % del ingreso de clientes identificados y el top 10 de productos, 7,3 % del total.

## Dataset

- **Fuente:** Online Retail II, UCI Machine Learning Repository.
- **Autor:** Daqing Chen (2019).
- **Enlace:** https://archive.ics.uci.edu/dataset/502/online-retail
- **Contenido:** 1.067.371 filas en dos hojas (2009-2010 y 2010-2011) con 8 columnas: Invoice, StockCode, Description, Quantity, InvoiceDate, Price, Customer ID y Country.
- **Moneda:** libras esterlinas (£), según la documentación del dataset.
- **Licencia:** CC BY 4.0, con atribución al autor.

Los datos no se incluyen en este repositorio (pesan más de 90 MB). El dataset original está en el repositorio del proyecto de Excel y en el enlace de UCI.

## Herramientas

- PostgreSQL 19
- pgAdmin 4
- Git y GitHub

## Estructura del repositorio

```
├── README.md
├── .gitignore
└── consultas/
    ├── 01_crear_tabla.sql        # Tabla de carga (todo como texto)
    ├── 02_tabla_tipada.sql       # Conversión de tipos y limpieza de espacios
    ├── 03_solapamiento.sql       # Verificación y eliminación del período repetido
    ├── 04_clasificacion.sql      # Columnas de clasificación e ingreso
    ├── 05_calidad_datos.sql      # Controles de calidad por hoja
    └── 06_analisis.sql           # Análisis de ventas
```

## Proceso

### 1. Carga (`01`)

Cada hoja se exportó a CSV (UTF-8, separador `;`, decimales con coma) y se importó con pgAdmin a una tabla `ventas_raw` con todas las columnas como texto. Así no se pierde ninguna fila por problemas de formato y la conversión de tipos queda en SQL, visible y repetible.

### 2. Tipos y limpieza (`02`)

Se creó `ventas_tipada` con los tipos correctos: fechas con `to_timestamp`, números con `REPLACE` y `::numeric`, y espacios sobrantes de texto con `TRIM`. Las cadenas vacías pasan a `NULL`.

### 3. Solapamiento entre hojas (`03`)

Del 1 al 9/12/2010 había 22.523 filas repetidas en ambas hojas. Se verificó con funciones de ventana que cada grupo de filas idénticas aparecía una cantidad par de veces y se conservó una sola copia. La tabla `ventas_unica` queda con **1.044.848 filas**.

### 4. Clasificación (`04`)

Sin borrar nada, `ventas_limpio` agrega columnas con `CASE`:

- `estado_factura`: Venta o Cancelación.
- `tipo_linea`: Producto, Envío, Descuento, Cargo bancario, Cargo Amazon, Ajuste, Muestra, Prueba o Vale de regalo.
- `precio_cero` y `cliente_identificado`.
- `ingreso`: cantidad × precio.

### 5. Calidad de datos (`05`)

Se reprodujeron en SQL los controles de calidad de cada hoja (filas vacías, cancelaciones, cantidades negativas, precios en cero y negativos, clientes sin ID, duplicados y tipos de línea) y coinciden con el registro del proyecto de Excel.

### 6. Análisis (`06`)

Ingreso por año, trimestre y mes, variación contra el mismo mes del año anterior, y ranking y concentración por país, cliente y producto.

## Reglas de análisis

- **Ingreso neto:** las cancelaciones se mantienen y restan.
- **Ventas:** solo `tipo_linea = 'Producto'` (excluye envíos, cargos, ajustes, descuentos, muestras, pruebas y vales).
- **Clientes:** solo filas con Customer ID.
- **Comparaciones:** solo períodos completos. Dic-2009 y dic-2011 son parciales (el dataset termina el 9/12/2011).

## Resultados

| Dimensión | Resultado |
|---|---|
| Filas tras eliminar el solapamiento | 1.044.848 |
| Ingreso neto de productos | £18.974.074,19 |
| Ene-sep 2011 vs 2010 | +2,7 % |
| Peso del T4 en 2010 | 35,3 % del ingreso anual |
| Reino Unido | 85,5 % del ingreso |
| Top 5 países | 95,0 % del ingreso |
| Ingreso sin Customer ID | 13,5 % |
| Top 10 clientes | 16,2 % del ingreso de clientes identificados |
| Cliente principal | 3,5 % del ingreso de clientes identificados |
| Top 10 productos | 7,3 % del ingreso |

## Técnicas de SQL utilizadas

`CASE`, `COALESCE`/`NULLIF`, conversión de tipos, `GROUP BY` y `HAVING`, `FILTER`, CTE (`WITH`), vistas, funciones de ventana (`ROW_NUMBER`, `SUM() OVER`, `LAG`) y `EXCEPT ALL`.

## Limitaciones

- Dic-2009 y dic-2011 son meses parciales; las comparaciones se hicieron solo con períodos completos.
- Los montos son ventas netas de productos, sin envíos, cargos ni ajustes.
- Agrupar por descripción puede dividir un mismo producto en varias filas.
- Los duplicados dentro de cada hoja (6.865 y 5.268 filas) se mantuvieron: no hay un identificador de línea que permita confirmar que sean errores.

## Cómo reproducirlo

1. Descargá el dataset desde UCI y guardalo como Excel.
2. Exportá cada hoja a CSV (UTF-8, separador `;`) en una carpeta `datos/` con los nombres `online_retail_2009_2010.csv` y `online_retail_2010_2011.csv`.
3. Creá una base de datos en PostgreSQL y ejecutá `01_crear_tabla.sql`.
4. Importá los dos CSV a `ventas_raw` (en pgAdmin: formato CSV, encabezado Sí, delimitador `;`, comilla `"`, escape `"`, codificación UTF8).
5. Ejecutá los archivos `02` a `06` en orden.

## Autor

Thomas Carotta · https://www.linkedin.com/in/thomas-gabriel-carotta-822b6332b/ · thomasgabrielcarotta@outlook.com
