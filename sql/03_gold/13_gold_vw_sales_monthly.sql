USE OlistDW;
GO

-- Resume ventas y entregas por a�o y mes de compra.
CREATE OR ALTER VIEW gold.vw_sales_monthly AS
SELECT
    d.calendar_year,
    d.calendar_month,
    d.month_name,

    -- Cuenta pedidos �nicos, aunque un pedido tenga varios art�culos.
    COUNT(DISTINCT f.order_id) AS order_count,

    -- Cada fila de la tabla de hechos representa un art�culo.
    SUM(f.item_count) AS items_sold,

    -- Valor de los art�culos, costo de env�o y ambos combinados.
    SUM(f.price) AS sales_amount,
    SUM(f.freight_value) AS freight_amount,
    SUM(f.price + f.freight_value) AS total_amount
FROM gold.fact_order_items AS f
INNER JOIN gold.dim_date AS d
    ON f.purchase_date_key = d.date_key
GROUP BY
    d.calendar_year,
    d.calendar_month,
    d.month_name;
GO