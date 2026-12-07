USE OlistDW;
GO

CREATE NONCLUSTERED INDEX IX_fact_order_items_purchase_date_order
ON gold.fact_order_items (purchase_date_key, order_id)
INCLUDE (item_count, price, freight_value);

SELECT *
FROM gold.vw_sales_monthly
ORDER BY calendar_year, calendar_month;
SELECT COUNT_BIG(*)
FROM gold.fact_order_items;