# Contenido para completar el informe del G17

Este texto describe el diseño de los scripts del repositorio. Las cifras finales, capturas y conclusiones deben completarse con los resultados de la ejecución real.

## Resumen ejecutivo

El proyecto apoya la planificación operativa, la gestión comercial y el seguimiento de entregas de un escenario académico de comercio electrónico basado en datos públicos de Olist. Integra pedidos, artículos, clientes, productos y vendedores con la información de estados y regiones del IBGE.

El perfilado del origen identificó 99.441 pedidos y 112.650 líneas, de los cuales 775 pedidos no tienen artículos. Los datos presentan 32.951 productos y 3.095 vendedores. De los pedidos registrados como entregados, 96.470 tienen fechas real y prometida evaluables, y 6.534 se entregaron tarde. Estos datos son referencias del perfilado de origen; deben contrastarse con la carga y los filtros utilizados en el informe.

Las recomendaciones finales se formularán a partir de las consultas, los informes y los resultados de minería efectivamente obtenidos. Se considerarán la capacidad para procesar pedidos, la priorización comercial de productos y el seguimiento de entregas.

## 2.2 Matriz de bus propuesta

| Proceso | Grano | Fecha | Producto | Cliente | Vendedor | Geografía destino | Estado |
|---|---|---|---|---|---|---|---|
| Artículos de pedido | Una línea de un pedido | X | X | X | X | X | X |
| Pedidos | Un pedido | X | — | X | — | X | X |

Geografía está conformada por ciudad y estado del cliente, enriquecidos con el estado y la región del IBGE. La dimensión de estado del pedido es auxiliar. El segundo hecho conserva los pedidos sin líneas y permite calcular indicadores de entrega a nivel de pedido.

## 4. Data Warehouse por capas

La arquitectura parte de seis archivos CSV de Olist y del JSON de estados del IBGE. Los datos se cargan en Bronce, se validan y transforman en Plata y se preparan para análisis en Oro. Desde Oro se exponen vistas para minería y un modelo dimensional para Power BI.

### 4.1 Bronce

| Objeto | Origen |
|---|---|
| bronze.orders_raw | olist_orders_dataset.csv |
| bronze.order_items_raw | olist_order_items_dataset.csv |
| bronze.customers_raw | olist_customers_dataset.csv |
| bronze.products_raw | olist_products_dataset.csv |
| bronze.sellers_raw | olist_sellers_dataset.csv |
| bronze.product_category_translation_raw | product_category_name_translation.csv |
| bronze.ibge_json | ibge_states.json completo |
| bronze.ibge_states_raw | estados expandidos del JSON |

El procedimiento `bronze.cargar_fuentes` recibe rutas como parámetros, carga los CSV y conserva el documento JSON. Las cifras de filas deben tomarse de `etl.control_carga` después de una ejecución exitosa.

### 4.2 Plata

El procedimiento `silver.cargar_plata` recorta espacios, estandariza siglas, convierte fechas y números, valida claves, elimina duplicados según su clave de negocio y registra las filas rechazadas con motivo y contenido original. Las fechas opcionales vacías y los fletes cero se conservan. Las advertencias identifican categorías faltantes, traducciones faltantes, pesos cero, fechas cronológicas inusuales y pedidos sin líneas.

La regla de duplicados conserva una fila válida por clave de negocio y usa el contenido original para ordenar los empates. Los conteos y rechazos reales deben extraerse de `etl.control_carga` y `etl.incidencias`.

### 4.3 Oro

`gold.fact_order_items` representa una línea identificada por `order_id` y `order_item_id`. `gold.fact_orders` representa un pedido identificado por `order_id`, incluyendo pedidos que no poseen líneas. Las dimensiones principales son fecha, producto, cliente, vendedor y geografía. Estado del pedido se conserva como dimensión auxiliar.

`gold.dim_geography` utiliza una clave sustituta y combina estado y ciudad de destino de Olist con los nombres y regiones del IBGE. Las dimensiones se actualizan con SCD tipo 1. La clave 0 identifica al miembro desconocido.

### 4.4 Diccionario y 4.5 Diseño físico

Ejecutar `sql/04_consultas/22_diccionario_fisico.sql` para obtener columnas, tipos, nulabilidad, claves foráneas e índices. Completar la descripción y el origen de cada campo. Ejemplos:

| Tabla y campo | Descripción | Origen y regla |
|---|---|---|
| dim_date.date_key | Clave de fecha AAAAMMDD | Fecha de compra u otras fechas de Plata; 0 desconocida |
| dim_product.product_key | Clave sustituta de producto | Generada en Oro; 0 desconocido |
| dim_customer.customer_unique_id | Identificador anónimo del comprador | silver.customers.customer_unique_id |
| dim_geography.geography_key | Clave del destino | Ciudad y estado del cliente unidos al IBGE |
| fact_order_items.price | Precio de la línea en BRL | silver.order_items.price |
| fact_order_items.freight_value | Flete de la línea en BRL | silver.order_items.freight_value |
| fact_orders.order_item_count | Cantidad de líneas del pedido | Conteo de líneas relacionadas; 0 si no tiene |
| fact_orders.is_late | Resultado de entrega | 1 tarde, 0 puntual, NULL sin resultado evaluable |

## 5. Proceso ETL

La carga completa ejecuta Bronce, Plata y Oro por medio de `etl.cargar_todo`. El procedimiento registra un identificador de ejecución y coordina la transacción. En Plata, los rechazos se documentan en `etl.incidencias`. En Oro, la carga conserva las claves de dimensiones, actualiza atributos y reemplaza los hechos dentro de la transacción. Los controles comparan conteos y las sumas de precio y flete entre Plata y Oro.

**Cifras pendientes de completar:** ejecutar dos veces la carga y copiar los resultados de `sql/04_consultas/21_bitacora_etl.sql`. Documentar fecha, filas leídas, aceptadas, rechazadas, importes y diferencias por cada ejecución.

## 6. Consultas analíticas

Las cinco consultas de `sql/04_consultas/19_consultas_analiticas.sql` se organizan así:

| N.º | Decisión | Pregunta | Técnica |
|---|---|---|---|
| C1 | D1 | ¿Cuántos pedidos con artículos se recibieron por año y mes? | ROLLUP |
| C2 | D1 | ¿Cómo cambia el número de pedidos entre meses? | LAG |
| C3 | D2 | ¿Qué categorías entregadas lideran las ventas por región? | DENSE_RANK |
| C4 | D2 | ¿Cuáles son los subtotales de ventas por región y año? | CUBE |
| C5 | D3 | ¿Cómo se compara la tasa de retraso por región con la nacional? | Función de ventana |

Añadir el resultado real de cada consulta y explicar su utilidad para la decisión.

## 7–10 y anexos

El Programador 2 debe completar los resultados reales de los cuatro algoritmos, sus evaluaciones y su persistencia en Oro. El equipo debe insertar las cinco páginas reales de Power BI y sus medidas, recomendaciones sustentadas por las salidas, despliegue, seguimiento, conclusiones, aportes individuales, declaración de IA y referencias. No se deben declarar cifras de modelos o acciones como resultados hasta verificarlas.
