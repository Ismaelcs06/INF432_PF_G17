# INF432_PF_G17 — Data Warehouse de Olist

Proyecto de soporte a decisiones para la gestión comercial y logística de un marketplace, con datos de Olist e información territorial de IBGE.

## Estado

Planificación y perfilado inicial completados. El repositorio local está preparado; `OlistDW` y sus cuatro esquemas ya están creados en SQL Server.

## Fuentes locales

Coloca los originales sin modificar en `data/source/`:

- `archive.zip` — dataset completo de Olist.
- `ibge_states.json` — respuesta JSON de IBGE.

Los archivos de datos se excluyen del control de versiones. El plan utiliza seis CSV del ZIP: pedidos, líneas de pedido, clientes, productos, vendedores y traducción de categorías. También integra los estados de IBGE. La geolocalización, pagos y reseñas quedan fuera del alcance inicial.

## Inicio del Data Warehouse

El script `sql/00_base_y_esquemas.sql` crea `OlistDW` si no existe y prepara `bronze`, `silver`, `gold` y `etl`. Ya fue ejecutado en la instancia local de SQL Server.

El siguiente bloque es implementar la carga reproducible de las fuentes originales en Bronce.

## Diseño y perfilado

- [Plan del proyecto](docs/plan_proyecto.md)
- [Perfilado inicial de fuentes](docs/perfilado_fuentes.md)

El perfilado se realizó leyendo los originales. No se modificaron datos ni se ejecutó todavía un ETL o un modelo de minería.
