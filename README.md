# INF432 G17 · Data Warehouse Olist

Sistema de apoyo a decisiones comerciales y logísticas, con Olist e IBGE. Grupo: Brandon Rodrigo Sánchez Holguín e Ismael Caraballo Salazar.

## Archivos y carpetas

- `data/raw/archive.zip` y `data/raw/ibge_states.json`: archivos originales que se incluyen en el repositorio para reproducir la carga. El ZIP pesa aproximadamente 44,7 MB.
- `data/source/staging/list/`: seis CSV originales extraídos automáticamente del ZIP; esta carpeta se excluye de Git.
- `sql/00_base_y_esquemas/`: base, esquemas y control ETL.
- `sql/01_bronze/`: tablas crudas y procedimiento de lectura.
- `sql/02_silver/`: tablas tipadas, validaciones, rechazos y procedimiento de carga.
- `sql/02_silver/12_indices_para_oro.sql`: índices sobre `order_id` para apoyar las uniones y agregaciones de la carga de Oro. El ejecutor los instala una sola vez.
- `sql/03_gold/`: dimensiones, hechos, carga, índices, vistas y tablas para guardar resultados de minería.
- `sql/04_consultas/`: cinco consultas de negocio, verificaciones y bitácora.
- `sql/ejecutar_todo.sql`: instalación en una instancia donde no existe OlistDW.
- `sql/instalar_y_cargar.sql`: instalación de los procedimientos y carga en la OlistDW ya existente.
- `sql/reconstruir.ps1`: localiza el proyecto y pasa las rutas al script SQL mediante SQLCMD.
- `docs/`, `mineria/` y `powerbi/`: documentación, trabajo de minería y entregables del informe.

Fuentes: [Brazilian E-Commerce de Olist en Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) y JSON de estados de IBGE. Documentar la fuente y condiciones de uso de IBGE en las referencias del informe.

## Preparar las fuentes

1. Comprobar que `archive.zip` y `ibge_states.json` estén en `data/raw/`. Al publicar el proyecto, hay que agregarlos al commit para que el docente y el compañero los reciban.
2. `sql/reconstruir.ps1` extrae automáticamente los seis CSV necesarios a `data/source/staging/list/` si faltan. Si ya existen, comprueba sus hashes con el ZIP y avisa si alguno difiere. No se sobreescriben los archivos existentes.
3. Usar los archivos sin volver a guardarlos en Excel. Los originales de Olist terminan líneas con LF y el archivo de traducciones con CRLF.

## Para Brandon con OlistDW ya creada

En PowerShell, desde la carpeta del repositorio, ejecutar dos veces el siguiente comando. Sustituir el servidor por el que aparece en SSMS.

```powershell
.\sql\reconstruir.ps1 -Servidor 'DESKTOP-G2UMAHC\BRANDON' -Existente
```

El parámetro `-Existente` instala control, procedimientos y vistas en las tablas actuales. Ejecuta una carga completa Bronce → Plata → Oro. La segunda ejecución actualiza la misma base sin duplicar hechos. No ejecutar directamente los scripts de creación de tablas de las carpetas 01, 02 y 03 sobre una base ya creada.

El proceso modifica las tablas de las tres capas dentro de una transacción. Conserva las claves sustitutas de las dimensiones existentes. Si una etapa falla, revierte el contenido de la carga y registra el error en `etl.ejecucion`. Ejecutar estas dos cargas cuando se esté preparado para actualizar el modelo.

Abrir SSMS y ejecutar `sql/04_consultas/20_verificacion.sql` y `sql/04_consultas/21_bitacora_etl.sql`. En el segundo script, las últimas dos ejecuciones exitosas deben mostrar diferencia de filas cero y diferencia de importes cero donde corresponda. Guardar las salidas para la bitácora. Las dimensiones incluyen un miembro desconocido con clave 0.

## Para instalar en otra computadora

1. Clonar el repositorio y preparar las fuentes indicadas arriba.
2. Tener Windows, SQL Server 2017 o posterior, PowerShell y `sqlcmd`, además de permisos para crear base y carga masiva.
3. Abrir PowerShell en el repositorio y ejecutar:

```powershell
.\sql\reconstruir.ps1 -Servidor 'EQUIPO\INSTANCIA'
```

Sin `-Existente`, el instalador se detiene si la instancia ya tiene una base llamada OlistDW. Las rutas se construyen desde la ubicación real del script; SQL Server debe poder leerlas y el usuario necesita permisos para importar. Para un servidor remoto, colocar los archivos en una ruta accesible por el servidor y llamar a `etl.cargar_todo` con esas rutas.

Después de crear la base, la siguiente ejecución debe utilizar `-Existente`. El primer intento crea estructuras antes de cargar; si falla, puede quedar una base parcial. Revisar el error antes de reintentar y no dar por comprobada la reconstrucción hasta ejecutarla de principio a fin.

## Reglas de limpieza

- Bronce conserva los CSV como texto, el JSON como documento completo y su expansión en 27 filas, sin aplicar reglas de negocio.
- Plata recorta espacios, normaliza siglas, convierte números y fechas con `TRY_CONVERT` y conserva códigos postales como texto. Rechaza identificadores inválidos, conversiones fallidas, valores fuera de rango, duplicados según la clave de negocio y líneas sin pedido, producto o vendedor aceptados.
- Ante claves duplicadas se conserva primero una fila válida. El desempate compara las columnas originales en orden binario. `etl.incidencias` conserva la fila rechazada en JSON, su clave y el motivo. El JSON se construye para las filas rechazadas. Se conservan fechas opcionales vacías, fletes cero y atributos de producto opcionales. Se registran advertencias para categoría faltante, traducción faltante, peso cero, pedido entregado sin fecha real y pedidos sin artículos.
- Oro usa `gold.fact_order_items` por línea y `gold.fact_orders` por pedido. La dimensión geográfica se integra a partir del estado y la ciudad del cliente más los estados y regiones del IBGE. Las dimensiones de cliente y vendedor también conservan sus atributos geográficos. Las dimensiones se actualizan con SCD 1 y tienen miembro desconocido 0. En productos se muestra “Sin categoría” cuando falta y se conserva la categoría original si no tiene traducción.
- La ubicación geográfica se asigna al insertar cada hecho. El procedimiento de Oro muestra mensajes numerados en la pestaña Mensajes de SSMS. La mejora de tiempo debe comprobarse en la instancia de destino.
- Cada intento queda en `etl.ejecucion`; `etl.control_carga` registra conteos y los totales de precio y flete. `etl.incidencias` registra avisos y rechazos. La conciliación entre Plata y Oro detiene la carga cuando no coinciden filas o importes.
- Las ventas realizadas se definen como líneas de pedidos `delivered`. Las tasas de retraso cuentan pedidos entregados con fecha real y prometida. Los 775 pedidos sin artículos permanecen en `fact_orders`.

## Entregables y límites

Los scripts se han revisado estáticamente, pero falta ejecutar la carga en una instancia SQL Server y guardar la evidencia de dos ejecuciones consecutivas. Registrar conteos y rechazos observados, no darlos por completados hasta ejecutar. El modelo incluye las cinco dimensiones acordadas (fecha, producto, cliente, vendedor y geografía) y una dimensión auxiliar de estado. Conserva el hecho de líneas y un hecho adicional de pedidos para contabilizar pedidos sin artículos. La aplicación en una base existente requiere ejecutar la actualización y comprobar el resultado.

Para completar el informe, revisar `docs/guia_plantilla.md` y `docs/contenido_informe.md`. Las tablas `gold.model_runs`, `gold.forecast_results`, `gold.model_metrics`, `gold.product_segments` y `gold.delivery_predictions` definen dónde guardar los resultados de minería y se crean vacías. También faltan los resultados de minería, cinco páginas Power BI, el informe, la bitácora en PDF, las diapositivas, los commits y la etiqueta `entrega-final`.
