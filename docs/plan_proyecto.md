# Plan del proyecto G17

## Propósito

Desarrollar un sistema de soporte a decisiones para la gestión comercial y logística de un marketplace de comercio electrónico. El proyecto integrará Olist y el Instituto Brasileño de Geografía y Estadística (IBGE) en un Data Warehouse con arquitectura de medallón, aplicará minería de datos y presentará indicadores en Power BI.

## Fuentes

Se usarán estos archivos del ZIP de Olist:

| Archivo | Uso |
|---|---|
| `olist_orders_dataset.csv` | Estado y fechas de cada pedido. |
| `olist_order_items_dataset.csv` | Grano principal del hecho, producto, vendedor, precio y flete. |
| `olist_customers_dataset.csv` | Identidad analítica y ubicación del comprador asociado al pedido. |
| `olist_products_dataset.csv` | Atributos y categoría del producto. |
| `olist_sellers_dataset.csv` | Atributos y ubicación del vendedor. |
| `product_category_name_translation.csv` | Nombre de categoría en inglés para enriquecer producto. |

La segunda fuente es `ibge_states.json`, con códigos, nombres y regiones de las 27 unidades federativas. Se integrará con los códigos de estado de clientes y vendedores. La dimensión geográfica del modelo representa el estado de destino del pedido a través del estado del cliente.

Pagos, reseñas y geolocalización detallada no forman parte del alcance inicial porque no son necesarios para las tres decisiones acordadas.

## Decisiones de negocio y minería

| ID | Decisión | Pregunta | Indicador / técnica |
|---|---|---|---|
| D1 | Planificar la capacidad operativa semanalmente. | ¿Cuántos pedidos esperamos recibir en los próximos 28 días? | Conteo diario de `order_id` con líneas válidas; Prophet y ARIMA sobre la misma serie y corte temporal. |
| D2 | Priorizar grupos de productos para promociones y visibilidad, mensualmente. | ¿Qué productos presentan comportamientos comerciales similares? | Participación en ventas por segmento; K-means sobre unidades, venta, precio medio, flete medio y pedidos por producto. |
| D3 | Priorizar el seguimiento de pedidos de alto riesgo, diariamente. | ¿Qué pedidos tienen mayor probabilidad de entregarse tarde? | Tasa de entregas tardías; árbol de decisión a nivel de pedido. |

El histórico de pedidos va del 4 de septiembre de 2016 al 17 de octubre de 2018. Enero de 2017 a agosto de 2018 queda como ventana inicial propuesta para estudiar el pronóstico; debe cerrarse según cobertura y validación temporal.

## Reglas de negocio

- Una fila de `gold.fact_order_items` representa una línea identificada por (`order_id`, `order_item_id`). Cada línea equivale a una unidad en el origen; Olist no aporta otra columna de cantidad.
- Se conservan los estados del pedido. Las ventas realizadas se reportan sobre pedidos entregados; la demanda operativa cuenta pedidos con líneas válidas y puede incluir pedidos que luego fueron cancelados.
- `price` y `freight_value` están expresados en BRL. El importe comercial es precio más flete y no representa utilidad.
- Un pedido está retrasado si la fecha calendario de entrega real es posterior a la fecha prometida. Una entrega real anterior o igual a la prometida es puntual. Si no hay resultado de entrega conocido, `is_late` queda desconocido; no se convierte en retraso.
- El árbol usa solo predictores disponibles al hacer el pedido: estado del cliente, número de líneas, importe del pedido, flete y plazo prometido. La fecha real de entrega se utiliza para formar la etiqueta, nunca como predictor. La partición de evaluación será temporal.
- No se calcularán rentabilidad ni quiebres de inventario: el conjunto no contiene costos de adquisición ni existencias.

## Modelo dimensional

Base de datos: `OlistDW`. Objetos técnicos en inglés; documentación y etiquetas de informes en español.

| Objeto | Grano o propósito |
|---|---|
| `gold.fact_order_items` | Una fila por línea de pedido. Incluye precio, flete, estado, fechas de compra y entrega, fecha prometida y la etiqueta logística cuando sea conocida. Unicidad: (`order_id`, `order_item_id`). |
| `gold.dim_date` | Fecha calendario con atributos de año, trimestre, mes, día y semana ISO. |
| `gold.dim_product` | Producto y categoría original y traducida; dimensiones físicas cuando estén disponibles. |
| `gold.dim_customer` | Registro de cliente asociado al pedido, `customer_unique_id`, ciudad y código de estado. |
| `gold.dim_seller` | Vendedor, ciudad y código de estado. |
| `gold.dim_geography` | Ciudad y estado de destino de Olist con código, nombre y región del IBGE. |

La tabla de hechos tendrá claves foráneas sustitutas para fecha, producto, cliente, vendedor y geografía, además de `order_id` como identificador degenerado. El hecho adicional `gold.fact_orders` conserva todos los pedidos, incluidos los que no tienen líneas. La dimensión auxiliar `gold.dim_order_status` identifica el estado del pedido. Las dimensiones aplicarán SCD Tipo 1. La dimensión de cliente conserva el identificador único de comprador para análisis de recurrencia; los informes no necesitan exponer los identificadores técnicos de origen.

## Capas y objetos

| Capa | Esquema SQL Server | Función |
|---|---|---|
| Bronce | `bronze` | Preservar los seis CSV seleccionados y el documento JSON original sin limpieza. |
| Plata | `silver` | Tipar y normalizar columnas, registrar incidencias y preparar datos consistentes. |
| Oro | `gold` | Modelo dimensional, vistas analíticas y tablas de resultados de minería. |
| Control | `etl` | Registrar ejecuciones, conteos, errores y rechazos. |

Vistas previstas para Python:

- `gold.vw_daily_demand`: una fila por día y conteo de pedidos.
- `gold.vw_product_profile`: una fila por producto con variables de K-means.
- `gold.vw_delivery_risk`: una fila por pedido, predictores sin fuga de información y etiqueta conocida para entrenamiento.

Python devolverá pronósticos y métricas, segmentos de productos y probabilidades de retraso a tablas de Oro. Las cinco consultas SQL del informe cubrirán `ROLLUP`, `CUBE`, `LAG`, `DENSE_RANK` y funciones de ventana para tasas de retraso.

## Avance y pendientes de implementación

Avance: repositorio local, archivos fuente, perfilado, base `OlistDW` y scripts de carga por capas. La ejecución de los scripts actualizados y la evidencia de dos cargas completas quedan pendientes.

1. Implementar cargas idempotentes a Bronce y Plata con control de ejecución y rechazos.
2. Implementar dimensiones, hecho, vistas y cinco consultas en Oro.
3. Preparar y evaluar Prophet, ARIMA, K-means y árbol de decisión; persistir resultados.
4. Construir el informe Power BI y completar documentación y entregables.

El uso y las condiciones de atribución de IBGE quedan pendientes de documentar antes de cerrar el informe final.
