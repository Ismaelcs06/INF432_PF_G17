# INF432 G17 · Data Warehouse Olist

Sistema de apoyo a decisiones comerciales y logísticas, con Olist e IBGE. Grupo: Brandon Rodrigo Sánchez Holguín e Ismael Caraballo Salazar.

## Archivos y carpetas

- `data/raw/`: ZIP y JSON originales, además de los seis CSV de Olist utilizados por la carga.
- `sql/00_base_y_esquemas/`: base, esquemas y control ETL.
- `sql/01_bronze/`, `sql/02_silver/`, `sql/03_gold/`: estructuras y procedimientos de las tres capas.
- `sql/04_consultas/`: consultas analíticas y verificaciones.
- `sql/ejecutar_todo.sql`: archivo único de instalación inicial y carga de Bronce → Plata → Oro.
- `docs/`, `mineria/` y `powerbi/`: documentación y entregables posteriores.

Fuentes: [Brazilian E-Commerce de Olist en Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) y JSON de estados de IBGE. Documentar la fuente y condiciones de uso de IBGE en las referencias del informe.

## Instalación inicial y carga completa en SSMS

Requisitos: Windows, SQL Server 2017 o posterior, SSMS, permisos para crear la base `OlistDW` y ejecutar carga masiva. Los archivos en `data/raw/` deben ser accesibles para el servicio de SQL Server. Con un servidor remoto, la ruta debe ser accesible tanto desde SSMS como desde el servidor; revise los permisos de lectura.

1. Clonar el repositorio y comprobar que `data/raw/` contiene `ibge_states.json` y los seis CSV que usa el proyecto. No es necesario descomprimir el ZIP para ejecutar esta versión.
2. Abrir `sql/ejecutar_todo.sql` en SSMS y conectarse a la instancia de SQL Server. La instalación inicial se detiene si ya existe una base `OlistDW`; no la elimina ni la reemplaza.
3. En la línea `:setvar RutaProyecto`, reemplazar el texto de ejemplo por la ruta absoluta a la carpeta raíz clonada, conservando las comillas. Para evitar problemas de comillas SQL, la ruta no debe contener apóstrofes (`'`).
4. Activar **Consulta → Modo SQLCMD**, seleccionar todo el archivo y pulsar **F5**. El script crea las estructuras y ejecuta la carga completa. Verificar `estado = OK` y `etapa = fin` en los resultados.
5. Abrir `sql/04_consultas/20_verificacion.sql` para comprobar las tablas y conteos de Oro. Para ejecutar la carga de nuevo en una base ya creada consulte el procedimiento de carga, pasando las rutas de las fuentes.

`ejecutar_todo.sql` integra una copia de los scripts de instalación y procedimientos. Si se modifica alguno de esos scripts, se debe actualizar también su bloque correspondiente dentro del ejecutor antes de entregar el proyecto.

## Reglas de limpieza

- Bronce conserva los CSV como texto, el JSON como documento completo y su expansión en 27 filas, sin aplicar reglas de negocio.
- Plata recorta espacios, normaliza siglas, convierte números y fechas con `TRY_CONVERT` y conserva códigos postales como texto. Rechaza identificadores inválidos, conversiones fallidas, valores fuera de rango, duplicados según la clave de negocio y líneas sin pedido, producto o vendedor aceptados.
- Ante claves duplicadas se conserva primero una fila válida. El desempate compara las columnas originales en orden binario. `etl.incidencias` conserva la fila rechazada en JSON, su clave y el motivo. El JSON se construye para las filas rechazadas. Se conservan fechas opcionales vacías, fletes cero y atributos de producto opcionales. Se registran advertencias para categoría faltante, traducción faltante, peso cero, pedido entregado sin fecha real y pedidos sin artículos.
- Oro usa `gold.fact_order_items` por línea y `gold.fact_orders` por pedido. La dimensión geográfica se integra a partir del estado y la ciudad del cliente más los estados y regiones del IBGE. Las dimensiones de cliente y vendedor también conservan sus atributos geográficos. Las dimensiones se actualizan con SCD 1 y tienen miembro desconocido 0. En productos se muestra “Sin categoría” cuando falta y se conserva la categoría original si no tiene traducción.
- La ubicación geográfica se asigna al insertar cada hecho. El procedimiento de Oro muestra mensajes numerados en la pestaña Mensajes de SSMS. La mejora de tiempo debe comprobarse en la instancia de destino.
- Cada intento queda en `etl.ejecucion`; `etl.control_carga` registra conteos y los totales de precio y flete. `etl.incidencias` registra avisos y rechazos. La conciliación entre Plata y Oro detiene la carga cuando no coinciden filas o importes.
- Las ventas realizadas se definen como líneas de pedidos `delivered`. Las tasas de retraso cuentan pedidos entregados con fecha real y prometida. Los 775 pedidos sin artículos permanecen en `fact_orders`.

## Entregables y límites

La carga completa se ejecutó correctamente sobre la base existente. También se probó la instalación inicial desde SQLCMD en una base temporal con el mismo código y fuentes: 112.650 artículos y 99.441 pedidos. Falta verificar la ejecución desde SSMS y guardar la evidencia de dos cargas consecutivas. Registrar los conteos y rechazos observados. El modelo incluye las cinco dimensiones acordadas (fecha, producto, cliente, vendedor y geografía) y una dimensión auxiliar de estado. Conserva el hecho de líneas y un hecho adicional de pedidos para contabilizar pedidos sin artículos. La aplicación en una base existente requiere ejecutar la actualización y comprobar el resultado.

Para completar el informe, revisar `docs/guia_plantilla.md` y `docs/contenido_informe.md`. Las tablas `gold.model_runs`, `gold.forecast_results`, `gold.model_metrics`, `gold.product_segments` y `gold.delivery_predictions` definen dónde guardar los resultados de minería y se crean vacías. También faltan los resultados de minería, cinco páginas Power BI, el informe, la bitácora en PDF, las diapositivas, los commits y la etiqueta `entrega-final`.
