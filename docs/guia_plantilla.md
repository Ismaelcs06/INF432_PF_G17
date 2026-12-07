# Guía para completar la plantilla de informe G17

El PDF recibido tiene 11 páginas y presenta una portada, objetivos y matriz de decisiones ya escritos. Es una exportación sin campos de formulario. Continúen desde el Word editable del equipo y exporten el PDF al terminar. El enunciado pide 20 a 30 páginas sin anexos.

## Secciones ya empezadas

- Portada: nombres, registros y fecha figuran en el PDF. Verificar fecha y datos con el grupo.
- Resumen ejecutivo: permanece la instrucción de plantilla. Completar al final con resultados y recomendaciones verificadas.
- Sección 1: organización, problema y objetivos ya tienen texto. Aclarar que la situación organizacional es un escenario académico.
- Sección 2.1: las tres decisiones están escritas. En D1 precisar que la serie cuenta pedidos distintos con artículos. En D3 usar entregados con fechas real y prometida.
- Sección 2.2: la matriz representa el diagrama preliminar. Actualizarla para reflejar los hechos por línea y por pedido, las cinco dimensiones acordadas y la dimensión auxiliar de estado del pedido.

## Secciones por completar

- 3 Fuentes: tabla bastante avanzada. Confirmar condiciones de uso IBGE, referencias APA y validar los valores que se presenten como anomalías.
- 4.1 y 4.2: quitar las filas de ejemplo, incluir las siete fuentes de Bronce y Plata con conteos de la ejecución y reglas aplicadas. Bronce conserva el documento JSON completo en `bronze.ibge_json` y sus registros expandidos en `bronze.ibge_states_raw`.
- 4.3: insertar el diagrama real con la dimensión geográfica de destino y declarar los dos granos: `fact_order_items` por línea de pedido y `fact_orders` por pedido. Explicar los 775 pedidos sin artículos.
- 4.4 y 4.5: diccionario por tabla y columna, tipos, origen y transformación, claves e índices reales.
- 5: documentar el mapa de columnas, la limpieza y las cifras conciliadas. Los scripts incluyen procedimientos de Plata y Oro, rechazos, controles y SCD 1. Comprobarlos en la instancia antes de informar resultados y guardar la evidencia de dos cargas completas.
- 6: ejecutar `sql/04_consultas/19_consultas_analiticas.sql` y registrar pregunta, decisión, técnica, resultado e interpretación de cada consulta.
- 7: completar con resultados verificados del responsable de minería y tablas de Oro que realmente se hayan creado.
- 8: completar las cinco páginas de Power BI, la decisión a la que responden, tablas Gold y medidas DAX. Insertar una captura de cada página.
- 9 y 10: recomendaciones sustentadas por resultados, impacto esperado, responsables, monitoreo, limitaciones y conclusiones.
- Anexos: roles reales, contribución de cada integrante, declaración de herramientas de IA, referencias APA 7 y fuentes de los datos.
- Bitácora ETL: entregar un PDF separado con mapeo, reglas, rechazos, problemas y cifras de dos ejecuciones completas cuando esas ejecuciones existan.

## Carga por etapas desde SSMS

Después de instalar los procedimientos y verificar que ninguna carga anterior continúe, se pueden ejecutar `sql/01_bronze/18_cargar_bronce_en_ssms.sql`, `sql/02_silver/11_cargar_plata_en_ssms.sql` y `sql/03_gold/21_cargar_oro_en_ssms.sql`, en ese orden. Las rutas del archivo de Bronce se editan para la instancia utilizada. Cada etapa se guarda como `PARCIAL`, con su propio ID de ejecución. Estas ejecuciones permiten comprobar cada fase y no representan dos cargas completas `OK` para la bitácora. Para la evidencia de repetición, después se deberá ejecutar dos veces `etl.cargar_todo` y comparar los resultados.
