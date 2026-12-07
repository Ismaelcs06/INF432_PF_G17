USE OlistDW;
GO

-- Resume ventas de pedidos entregados por año y mes de compra.
CREATE OR ALTER VIEW gold.vw_sales_monthly AS
SELECT
    d.calendar_year,
    d.calendar_month,
    d.month_name,

    -- Cuenta pedidos únicos, aunque un pedido tenga varios artículos.
    COUNT(DISTINCT f.order_id) AS order_count,

    -- Cada fila de la tabla de hechos representa un artículo.
    SUM(f.item_count) AS items_sold,

    -- Valor de los artículos, costo de envío y ambos combinados.
    SUM(f.price) AS sales_amount,
    SUM(f.freight_value) AS freight_amount,
    SUM(f.price + f.freight_value) AS total_amount
FROM gold.fact_order_items AS f
INNER JOIN gold.dim_date AS d
    ON f.purchase_date_key = d.date_key
INNER JOIN gold.dim_order_status AS st
    ON f.status_key = st.status_key
WHERE st.order_status = N'delivered'
GROUP BY
    d.calendar_year,
    d.calendar_month,
    d.month_name;
GO
