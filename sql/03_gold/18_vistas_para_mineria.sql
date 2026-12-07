USE OlistDW;
GO
-- D1: pedidos distintos con artículos, por día de compra.
CREATE OR ALTER VIEW gold.vw_daily_demand AS
SELECT d.full_date AS ds, COUNT(DISTINCT f.order_id) AS y
FROM gold.dim_date d
LEFT JOIN gold.fact_order_items f ON f.purchase_date_key = d.date_key
WHERE d.full_date BETWEEN '20170105' AND '20180829'
GROUP BY d.full_date;
GO
-- D2: una fila por producto con líneas de pedidos entregados.
CREATE OR ALTER VIEW gold.vw_product_profile AS
SELECT p.product_key, p.product_id, p.product_category_name_english,
       COUNT_BIG(*) AS units_sold, SUM(f.price) AS total_sales,
       AVG(f.price) AS avg_price, AVG(f.freight_value) AS avg_freight,
       COUNT(DISTINCT f.order_id) AS order_count
FROM gold.fact_order_items f
JOIN gold.dim_product p ON p.product_key = f.product_key
JOIN gold.dim_order_status s ON s.status_key = f.status_key
WHERE s.order_status = N'delivered'
GROUP BY p.product_key, p.product_id, p.product_category_name_english;
GO
-- D3: una fila por pedido. NULL indica que no hay resultado de entrega evaluable.
CREATE OR ALTER VIEW gold.vw_delivery_risk AS
SELECT f.order_id, d.full_date AS purchase_date, g.state_abbrev AS customer_state,
       f.order_item_count AS item_count, f.merchandise_amount, f.freight_amount,
       DATEDIFF(DAY, d.full_date, promised.full_date) AS promised_days,
       CASE WHEN s.order_status = N'delivered'
             AND f.delivered_date_key IS NOT NULL
             AND f.estimated_delivery_date_key IS NOT NULL
            THEN f.is_late ELSE NULL END AS is_late
FROM gold.fact_orders f
JOIN gold.dim_date d ON d.date_key = f.purchase_date_key
JOIN gold.dim_geography g ON g.geography_key = f.geography_key
JOIN gold.dim_order_status s ON s.status_key = f.status_key
LEFT JOIN gold.dim_date promised ON promised.date_key = f.estimated_delivery_date_key;
GO
