USE OlistDW;
GO

CREATE OR ALTER VIEW gold.vw_orders_monthly AS
SELECT
    d.calendar_year,
    d.calendar_month,
    d.month_name,

    COUNT_BIG(*) AS total_orders,

    SUM(CASE
        WHEN st.order_status = N'delivered' THEN 1 ELSE 0
    END) AS delivered_orders,

    SUM(CASE
        WHEN st.order_status <> N'delivered' THEN 1 ELSE 0
    END) AS not_delivered_orders,

    SUM(CASE
        WHEN st.order_status = N'delivered' AND f.is_late = 1 THEN 1 ELSE 0
    END) AS late_orders,

    SUM(CASE
        WHEN st.order_status = N'delivered' AND f.is_late = 0 THEN 1 ELSE 0
    END) AS on_time_orders,

    -- El porcentaje se calcula solo entre pedidos con resultado de entrega.
    CAST(
        100.0 * SUM(CASE WHEN st.order_status = N'delivered' AND f.is_late = 1 THEN 1 ELSE 0 END)
        / NULLIF(SUM(CASE WHEN st.order_status = N'delivered' AND f.is_late IN (0, 1) THEN 1 ELSE 0 END), 0)
        AS DECIMAL(6,2)
    ) AS late_percentage,

    -- Los pedidos se cuentan por estado; las ventas solo incluyen entregados.
    SUM(CASE WHEN st.order_status = N'delivered' THEN f.order_item_count ELSE 0 END) AS items_sold,
    SUM(CASE WHEN st.order_status = N'delivered' THEN f.merchandise_amount ELSE 0 END) AS sales_amount,
    SUM(CASE WHEN st.order_status = N'delivered' THEN f.freight_amount ELSE 0 END) AS freight_amount
FROM gold.fact_orders AS f
INNER JOIN gold.dim_date AS d
    ON d.date_key = f.purchase_date_key
INNER JOIN gold.dim_order_status st ON st.status_key=f.status_key
GROUP BY
    d.calendar_year,
    d.calendar_month,
    d.month_name;
GO
