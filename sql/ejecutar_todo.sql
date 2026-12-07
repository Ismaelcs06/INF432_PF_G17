-- Instalación inicial mediante sqlcmd. Ejecutar desde la carpeta sql.
-- Las variables G17RutaCSV y G17RutaJSON las proporciona reconstruir.ps1.
:on error exit
USE master;
GO
IF DB_ID(N'OlistDW') IS NOT NULL
    THROW 50010, N'OlistDW ya existe. Sigue los pasos para la base existente en README.', 1;
GO
:r "00_base_y_esquemas/00_base_y_esquemas.sql"
:r "00_base_y_esquemas/01_control_etl.sql"
:r "01_bronze/01_bronze_estructura_cruda.sql"
:r "01_bronze/02_carga_para_el_JSON.sql"
:r "01_bronze/17_procedimiento_bronze.sql"
:r "02_silver/03_silver_orders.sql"
:r "02_silver/04_silver_order_items.sql"
:r "02_silver/05_silver_customers.sql"
:r "02_silver/06_silver_products.sql"
:r "02_silver/07_silver_sellers.sql"
:r "02_silver/08_silver_product_category_translation.sql"
:r "02_silver/09_silver_ibge_states.sql"
:r "02_silver/10_procedimiento_plata.sql"
:r "02_silver/12_indices_para_oro.sql"
:r "03_gold/10_gold_estructura.sql"
:r "03_gold/13_gold_vw_sales_monthly.sql"
:r "03_gold/14_gold_indices.sql"
:r "03_gold/15_gold_fact_orders.sql"
:r "03_gold/16_gold_vw_orders_monthly.sql"
:r "03_gold/17_dim_geography.sql"
:r "03_gold/18_vistas_para_mineria.sql"
:r "03_gold/20_resultados_mineria.sql"
:r "03_gold/19_procedimiento_oro.sql"
:r "00_base_y_esquemas/02_procedimiento_carga_total.sql"
USE OlistDW;
GO
EXEC etl.cargar_todo @carpeta_csv=N'$(G17RutaCSV)', @archivo_json=N'$(G17RutaJSON)';
GO
