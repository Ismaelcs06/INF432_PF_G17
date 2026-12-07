USE OlistDW;
GO
SELECT 'bronze.orders_raw' AS tabla,COUNT_BIG(*) AS filas FROM bronze.orders_raw
UNION ALL SELECT 'bronze.order_items_raw',COUNT_BIG(*) FROM bronze.order_items_raw
UNION ALL SELECT 'bronze.customers_raw',COUNT_BIG(*) FROM bronze.customers_raw
UNION ALL SELECT 'bronze.products_raw',COUNT_BIG(*) FROM bronze.products_raw
UNION ALL SELECT 'bronze.sellers_raw',COUNT_BIG(*) FROM bronze.sellers_raw
UNION ALL SELECT 'bronze.product_category_translation_raw',COUNT_BIG(*) FROM bronze.product_category_translation_raw
UNION ALL SELECT 'bronze.ibge_states_raw',COUNT_BIG(*) FROM bronze.ibge_states_raw
UNION ALL SELECT 'silver.orders',COUNT_BIG(*) FROM silver.orders
UNION ALL SELECT 'silver.order_items',COUNT_BIG(*) FROM silver.order_items
UNION ALL SELECT 'silver.customers',COUNT_BIG(*) FROM silver.customers
UNION ALL SELECT 'silver.products',COUNT_BIG(*) FROM silver.products
UNION ALL SELECT 'silver.sellers',COUNT_BIG(*) FROM silver.sellers
UNION ALL SELECT 'silver.product_category_translation',COUNT_BIG(*) FROM silver.product_category_translation
UNION ALL SELECT 'silver.ibge_states',COUNT_BIG(*) FROM silver.ibge_states
UNION ALL SELECT 'gold.fact_order_items',COUNT_BIG(*) FROM gold.fact_order_items
UNION ALL SELECT 'gold.fact_orders',COUNT_BIG(*) FROM gold.fact_orders;
SELECT COUNT_BIG(*) AS pedidos, SUM(CASE WHEN order_item_count=0 THEN 1 ELSE 0 END) AS pedidos_sin_articulos
FROM gold.fact_orders;
SELECT COUNT_BIG(*) AS evaluables, SUM(CONVERT(BIGINT,f.is_late)) AS tardios
FROM gold.fact_orders f JOIN gold.dim_order_status s ON s.status_key=f.status_key
WHERE s.order_status='delivered' AND f.is_late IS NOT NULL
AND f.delivered_date_key IS NOT NULL AND f.estimated_delivery_date_key IS NOT NULL;
SELECT COUNT_BIG(*) AS dias,SUM(y) AS pedidos_en_serie FROM gold.vw_daily_demand;
-- Una geografía por estado y ciudad observados, más el miembro desconocido.
SELECT COUNT_BIG(*) AS geografias FROM gold.dim_geography;
SELECT COUNT_BIG(*) AS lineas_sin_geografia
FROM gold.fact_order_items WHERE geography_key IS NULL;
SELECT COUNT_BIG(*) AS pedidos_sin_geografia
FROM gold.fact_orders WHERE geography_key IS NULL;
GO
