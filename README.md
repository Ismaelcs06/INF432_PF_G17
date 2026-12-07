# INF432 G17 · Data Warehouse Olist

Proyecto académico de soporte a decisiones comerciales y logísticas para un marketplace. Integra datos de Olist y de estados de Brasil del IBGE en SQL Server, con arquitectura Bronce → Plata → Oro. A partir del almacén se prevé aplicar minería de datos y construir un tablero en Power BI.

**Integrantes:** Brandon Rodrigo Sánchez Holguín e Ismael Caraballo Salazar.

## Estado actual

| Componente | Avance |
|---|---|
| Fuentes y perfilado | Se dispone del ZIP, seis CSV seleccionados y el JSON de estados; hay un perfil inicial en `docs/perfilado_fuentes.md`. |
| Data Warehouse y ETL | Existen scripts de base, esquemas, cargas por capas, control de ejecución, incidencias y conciliación. El ejecutor integrado instala y carga una base nueva. |
| Modelo analítico | Están definidos dos hechos, dimensiones, vistas mensuales, tres vistas para minería y cinco consultas analíticas. |
| Minería | Están definidas las tablas donde guardar ejecuciones, métricas y resultados; aún no hay código de modelos ni resultados en `mineria/`. |
| Power BI | `powerbi/` está preparado, pero aún no contiene el informe. |
| Entregables | Existen borradores Word del informe y la bitácora, con cifras y análisis; faltan evidencias, secciones pendientes, revisión, PDF y diapositivas. |

La bitácora `docs/INF432_PF_G17_Bitacora_ETL.docx` registra las ejecuciones completas 12 y 13 con estado `OK` y los mismos conteos y sumas: 112.650 líneas, 99.441 pedidos y cero rechazos en Plata. También registra que falta adjuntar la captura de la comparación. Estos resultados corresponden a la instancia documentada; **la versión actual del ejecutor y su instalación desde SSMS aún deben verificarse en la instancia de destino**. La documentación previa también registra una prueba de instalación en una base temporal.

## Objetivo y decisiones

| Decisión | Pregunta | Trabajo previsto |
|---|---|---|
| D1. Capacidad operativa | ¿Cuántos pedidos se esperan en los próximos 28 días? | Comparar Prophet y ARIMA sobre una misma serie y un corte temporal. |
| D2. Promociones y visibilidad | ¿Qué productos tienen comportamientos comerciales similares? | Segmentar productos con K-means a partir de unidades, ventas, precio, flete y pedidos. |
| D3. Seguimiento de entregas | ¿Qué pedidos tienen mayor probabilidad de llegar tarde? | Evaluar un árbol de decisión con información disponible al hacer el pedido. |

## Fuentes y estructura

Se utilizan seis archivos de [Brazilian E-Commerce de Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce): `olist_orders_dataset.csv`, `olist_order_items_dataset.csv`, `olist_customers_dataset.csv`, `olist_products_dataset.csv`, `olist_sellers_dataset.csv` y `product_category_name_translation.csv`. La segunda fuente es `ibge_states.json`, con las 27 unidades federativas y sus regiones. Queda pendiente documentar la referencia y las condiciones de uso del IBGE en el informe.

```text
INF432_PF_G17/
├── data/raw/                 ZIP, JSON y seis CSV utilizados
├── data/processed/           espacio para datos procesados
├── docs/                     plan, perfilado y material para el informe
├── mineria/                  espacio para código y resultados de modelos
├── powerbi/                  espacio para el informe de Power BI
└── sql/
    ├── 00_base_y_esquemas/   base, esquemas y control ETL
    ├── 01_bronze/            estructuras y carga de datos originales
    ├── 02_silver/            limpieza, validación e índices
    ├── 03_gold/              modelo dimensional, vistas y minería
    ├── 04_consultas/         análisis, verificación y bitácora
    ├── ejecutar_todo.sql     instalación inicial y carga completa en SSMS
    ├── instalar_y_cargar.sql actualización para el modelo G17 existente
    └── reconstruir.ps1       preparación de archivos y ejecución mediante sqlcmd
```

`docs/plan_proyecto.md` conserva el diseño y algunas tareas históricas; para conocer los pendientes actuales, seguir este README. En `docs/INF432_PF_G17_Informe.docx` y `docs/INF432_PF_G17_Bitacora_ETL.docx` están los borradores de trabajo. `docs/contenido_informe.md` y `docs/guia_plantilla.md` aportan material complementario, aunque algunas indicaciones son anteriores a esos borradores.

## Instalación inicial en SSMS

**Requisitos:** Windows, SQL Server 2017 o posterior, SQL Server Management Studio (SSMS), permisos para crear `OlistDW` y ejecutar cargas masivas. La cuenta del servicio de SQL Server debe poder leer las rutas de los archivos; si el servidor es remoto, usar una ruta accesible desde ese servidor y comprobar sus permisos.

1. Abrir la carpeta del proyecto y comprobar que `data/raw/` contiene los seis CSV y `ibge_states.json`. El ejecutor de SSMS lee directamente esos archivos; no necesita descomprimir el ZIP.
2. Conectarse en SSMS a la instancia donde se instalará la base y abrir `sql/ejecutar_todo.sql`. Esta instalación se detiene si `OlistDW` ya existe; no la elimina ni la reemplaza.
3. En la primera declaración, sustituir el marcador por la ruta absoluta de **la carpeta `INF432_PF_G17`**, conservando la sintaxis SQL. Por ejemplo:

   ```sql
   DECLARE @RutaProyecto NVARCHAR(2000) = N'C:\proyectos\INF432_PF_G17';
   ```

   Si la ruta contiene un apóstrofo, duplicarlo dentro del literal SQL. El script añade `\data\raw` y el nombre del JSON automáticamente.
4. Ejecutar todo el archivo con **F5**, sin activar el modo SQLCMD. Revisar la pestaña **Mensajes** y los resultados; la ejecución debe terminar con `estado = OK` y `etapa = fin`.
5. Ejecutar `sql/04_consultas/20_verificacion.sql` y revisar los conteos, pedidos sin artículos, entregas evaluables y geografía. Comparar con el perfilado y registrar las diferencias explicables.

Si la instalación falla después de crear la base, puede quedar una `OlistDW` parcial. Revisar el error y el estado de la base antes de decidir cómo recuperarla; volver a ejecutar la instalación inicial mientras exista se detendrá. El ejecutor integrado contiene copias de los scripts de estructuras y procedimientos: si se cambia un script fuente, actualizar y revisar también su bloque correspondiente en `ejecutar_todo.sql`.

## Cargas posteriores y verificación

Con el modelo G17 ya instalado, se puede repetir una carga completa en SSMS ajustando las rutas a las fuentes accesibles para SQL Server:

```sql
USE OlistDW;
GO
EXEC etl.cargar_todo
    @carpeta_csv = N'C:\proyectos\INF432_PF_G17\data\raw',
    @archivo_json = N'C:\proyectos\INF432_PF_G17\data\raw\ibge_states.json';
GO
```

La carga procesa las tres capas en una transacción, registra cada intento y concilia filas e importes entre Plata y Oro. Si falla, revierte la transacción y deja el intento con estado `ERROR`. Evitar ejecutar varias cargas simultáneas.

La bitácora ya documenta las ejecuciones 12 y 13. Para completar su evidencia, ejecutar `sql/04_consultas/21_bitacora_etl.sql` en la instancia correspondiente y guardar la captura de esa comparación si aún está disponible. El script muestra los intentos, compara las dos últimas ejecuciones exitosas y resume avisos y rechazos; revisar diferencias de filas, precio y flete. Si se necesita validar otra instancia o una versión nueva, ejecutar `etl.cargar_todo` dos veces consecutivas con las mismas fuentes y registrar la nueva comparación. Las horas de `etl.ejecucion` se guardan en UTC.

Para revisar una etapa por separado, con los procedimientos instalados, ejecutar en orden `sql/01_bronze/18_cargar_bronce_en_ssms.sql`, `sql/02_silver/11_cargar_plata_en_ssms.sql` y `sql/03_gold/21_cargar_oro_en_ssms.sql`. Primero editar las rutas en el archivo de Bronce. Cada etapa queda registrada como `PARCIAL`; estas ejecuciones no reemplazan la evidencia de dos cargas completas `OK`.

### Utilidad de PowerShell

`sql/reconstruir.ps1` exige `sqlcmd`, autenticación integrada de Windows, `data/raw/archive.zip` y el JSON. Extrae los seis CSV a `data/source/staging/list`, sin sobrescribir archivos existentes, y verifica sus hashes contra el ZIP. Para una base existente con el modelo G17 puede invocarse desde la raíz del proyecto con:

```powershell
.\sql\reconstruir.ps1 -Servidor 'EQUIPO\INSTANCIA' -Existente
```

La opción `-Existente` ejecuta `instalar_y_cargar.sql`, que actualiza objetos del modelo y realiza una carga; revisar los cambios y la base de destino antes de usarla. **La modalidad inicial sin `-Existente` está desactualizada:** invoca el ejecutor actual sin configurar su `@RutaProyecto`, por lo que se detiene. Para una base nueva, seguir el procedimiento de SSMS anterior hasta corregir y probar esa modalidad.

## Modelo y reglas de datos

- **Bronce:** conserva los CSV como texto, el JSON completo y sus estados expandidos.
- **Plata:** normaliza y tipa los datos; registra rechazos y advertencias en `etl.incidencias`. Conserva fechas opcionales vacías, fletes cero y atributos opcionales de producto. Los duplicados se resuelven de forma determinista priorizando una fila válida.
- **Oro:** `gold.fact_order_items` tiene una fila por línea de pedido y `gold.fact_orders` una por pedido, incluidos los que no tienen artículos. Las dimensiones principales son fecha, producto, cliente, vendedor y geografía de destino; estado del pedido es una dimensión auxiliar. Se usa SCD tipo 1 y miembro desconocido con clave 0.
- Las ventas realizadas consideran líneas de pedidos `delivered`; precio y flete se expresan en BRL y no representan utilidad. La demanda cuenta pedidos distintos con artículos, incluidos pedidos que después pudieron cancelarse.
- Un pedido entregado es tardío si su fecha calendario de entrega real supera la prometida. Sin ambas fechas, el resultado es desconocido; no se cuenta como retraso.
- La integración geográfica combina ciudad y estado del cliente con nombres y regiones del IBGE. El perfilado identifica 775 pedidos sin artículos, que permanecen en el hecho de pedidos; comprobar la cifra con la carga real.

## Consultas y minería

Ejecutar `sql/04_consultas/19_consultas_analiticas.sql` para obtener cinco análisis: pedidos por mes con `ROLLUP`, evolución con `LAG`, categorías por región con `DENSE_RANK`, ventas con `CUBE` y comparación de tasas de retraso mediante ventana. Guardar resultados e interpretaciones para el informe. `sql/04_consultas/22_diccionario_fisico.sql` permite consultar columnas, claves e índices para completar el diccionario.

Las vistas de entrada son `gold.vw_daily_demand`, `gold.vw_product_profile` y `gold.vw_delivery_risk`. La primera usa actualmente el intervalo del 05/01/2017 al 29/08/2018; confirmar su cobertura y el corte de evaluación antes de entrenar. Para el árbol, usar solo predictores disponibles al hacer el pedido y reservar la fecha real de entrega para construir la etiqueta. Evaluar los modelos con particiones adecuadas, incluyendo una partición temporal para pronóstico y clasificación.

Las tablas `gold.model_runs`, `gold.forecast_results`, `gold.model_metrics`, `gold.product_segments` y `gold.delivery_predictions` están definidas para almacenar las ejecuciones y sus salidas. Su existencia no implica que se hayan entrenado modelos ni generado resultados.

## Cómo continuar hasta la entrega

1. **Validar el ETL:** comprobar la versión actual en la instancia objetivo y adjuntar la captura de las ejecuciones documentadas; si se cambia de instancia o versión, repetir las cargas y registrar conteos, conciliación y rechazos.
2. **Cerrar el análisis SQL:** contrastar las cinco consultas y el diccionario físico con la instancia utilizada; revisar y completar los resultados e interpretaciones ya incluidos en el borrador del informe.
3. **Desarrollar minería:** implementar y evaluar Prophet, ARIMA, K-means y el árbol de decisión; registrar datos, cortes, configuración, métricas y resultados en las tablas de Oro.
4. **Construir Power BI:** crear las cinco páginas previstas con medidas y visualizaciones que respondan a las decisiones; validar sus cifras con Oro y guardar el archivo y capturas.
5. **Completar los documentos:** revisar los borradores Word de `docs/`, añadir capturas y secciones pendientes, confirmar aportes, fechas y condiciones de uso, exportar la bitácora ETL a PDF y preparar las diapositivas.
6. **Preparar la entrega:** revisar que código, evidencias y conclusiones correspondan a ejecuciones reales; completar commits y crear la etiqueta `entrega-final` cuando el equipo cierre la versión.
