# Perfilado inicial de fuentes

Los conteos siguientes se calcularon leyendo las tablas CSV directamente dentro de `archive.zip` y parseando `ibge_states.json`. Los archivos de origen permanecieron intactos. Los CSV incluidos son pedidos, líneas, clientes, productos, vendedores y traducción de categorías.

## Estructura, faltantes y claves

| Fuente | Filas | Columnas | Faltantes observados | Clave verificada |
|---|---:|---:|---|---|
| `olist_orders_dataset.csv` | 99.441 | 8 | 160 en `order_approved_at`; 1.783 en `order_delivered_carrier_date`; 2.965 en `order_delivered_customer_date`. | `order_id`: sin duplicados. |
| `olist_order_items_dataset.csv` | 112.650 | 7 | Ninguno. | (`order_id`, `order_item_id`): sin duplicados. |
| `olist_customers_dataset.csv` | 99.441 | 5 | Ninguno. | `customer_id`: sin duplicados. |
| `olist_products_dataset.csv` | 32.951 | 9 | 610 en categoría, longitud del nombre, longitud de descripción y cantidad de fotos; 2 en peso y cada dimensión física. | `product_id`: sin duplicados. |
| `olist_sellers_dataset.csv` | 3.095 | 4 | Ninguno. | `seller_id`: sin duplicados. |
| `product_category_name_translation.csv` | 71 | 2 | Ninguno. | `product_category_name`: sin duplicados. |
| `ibge_states.json` | 27 objetos | 6 atributos finales al expandir | Ninguno en el JSON observado. | 27 códigos de estado distintos; cinco regiones. |

## Relaciones

No se observaron huérfanos en las relaciones verificadas:

- pedidos → clientes: 0;
- líneas → pedidos: 0;
- líneas → productos: 0;
- líneas → vendedores: 0.

Todos los códigos de estado de clientes y vendedores tienen correspondencia en los 27 estados de IBGE.

## Período y logística

- `order_purchase_timestamp`: 2016-09-04 21:15:19 a 2018-10-17 17:30:18.
- Estados de pedido: 96.478 `delivered`, 1.107 `shipped`, 625 `canceled`, 609 `unavailable`, 314 `invoiced`, 301 `processing`, 5 `created` y 2 `approved`.
- De los pedidos entregados, 96.470 tienen fecha real y prometida; 6.534 resultan tardíos y 89.936 puntuales al comparar las fechas calendario. Ocho pedidos marcados `delivered` no tienen fecha real de entrega; quedan como resultado desconocido.
- `shipping_limit_date` llega hasta 2020-04-09, después del último pedido. Es una anomalía que debe investigarse antes de fijar la cobertura final de fechas; no se debe ampliar el calendario automáticamente por ese máximo.

## Consecuencias para el diseño

- Los campos de entrega nulos son esperables para pedidos aún no entregados o cancelados. Plata conservará esas fechas como `NULL`; no se rechazarán por sí solas.
- Los atributos de producto faltantes se conservarán como desconocidos en Plata/Oro, con indicadores de dato faltante si se usan en análisis.
- La evaluación de retraso usará únicamente entregas con fecha real y prometida conocidas. La etiqueta se compara por fecha, no por hora.
- El pronóstico es de carga operativa diaria de pedidos, no de venta neta ni de demanda de inventario. Las fechas sin pedidos solo se rellenarán con cero dentro de un intervalo con cobertura confirmada.
- Antes de cerrar tipos y longitudes de las tablas físicas se revisarán rangos numéricos, caracteres Unicode y fechas extremas en los CSV.
