SELECT 'orders_raw' AS tabla, COUNT_BIG(*) AS filas FROM bronze.orders_raw
UNION ALL
SELECT 'order_items_raw', COUNT_BIG(*) FROM bronze.order_items_raw
UNION ALL
SELECT 'customers_raw', COUNT_BIG(*) FROM bronze.customers_raw
UNION ALL
SELECT 'products_raw', COUNT_BIG(*) FROM bronze.products_raw
UNION ALL
SELECT 'sellers_raw', COUNT_BIG(*) FROM bronze.sellers_raw
UNION ALL
SELECT 'product_category_translation_raw', COUNT_BIG(*) FROM bronze.product_category_translation_raw;