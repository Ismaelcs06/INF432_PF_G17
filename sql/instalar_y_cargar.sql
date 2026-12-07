-- Para una OlistDW ya creada con el modelo del G17. Ejecutar mediante reconstruir.ps1 -Existente.
:on error exit
USE master;
GO
IF DB_ID(N'OlistDW') IS NULL THROW 50026,N'No existe OlistDW. Utiliza la instalación inicial.',1;
GO
USE OlistDW;
GO
IF OBJECT_ID(N'gold.fact_orders',N'U') IS NULL OR OBJECT_ID(N'silver.orders',N'U') IS NULL
    THROW 50027,N'Faltan tablas del modelo G17. Consulta la guía antes de continuar.',1;
GO
:r "00_base_y_esquemas/01_control_etl.sql"
:r "01_bronze/17_procedimiento_bronze.sql"
:r "02_silver/10_procedimiento_plata.sql"
:r "02_silver/12_indices_para_oro.sql"
:r "03_gold/17_dim_geography.sql"
:r "03_gold/19_procedimiento_oro.sql"
:r "00_base_y_esquemas/02_procedimiento_carga_total.sql"
:r "03_gold/13_gold_vw_sales_monthly.sql"
:r "03_gold/16_gold_vw_orders_monthly.sql"
:r "03_gold/18_vistas_para_mineria.sql"
:r "03_gold/20_resultados_mineria.sql"
USE OlistDW;
GO
EXEC etl.cargar_todo @carpeta_csv=N'$(G17RutaCSV)', @archivo_json=N'$(G17RutaJSON)';
GO
