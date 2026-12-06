USE OlistDW;
GO

-- Una fila por pedido, incluyendo pedidos sin artículos.
CREATE TABLE gold.fact_orders (
    order_id NVARCHAR(50) NOT NULL PRIMARY KEY,
    customer_key INT NOT NULL,
    status_key INT NOT NULL,
    purchase_date_key INT NOT NULL,
    approved_date_key INT,
    carrier_date_key INT,
    delivered_date_key INT,
    estimated_delivery_date_key INT,
    order_item_count INT NOT NULL,
    merchandise_amount DECIMAL(12,2) NOT NULL,
    freight_amount DECIMAL(12,2) NOT NULL,
    delivery_delay_days INT,
    is_late BIT,

    CONSTRAINT FK_fact_orders_customer
        FOREIGN KEY (customer_key) REFERENCES gold.dim_customer(customer_key),
    CONSTRAINT FK_fact_orders_status
        FOREIGN KEY (status_key) REFERENCES gold.dim_order_status(status_key),
    CONSTRAINT FK_fact_orders_purchase_date
        FOREIGN KEY (purchase_date_key) REFERENCES gold.dim_date(date_key),
    CONSTRAINT FK_fact_orders_approved_date
        FOREIGN KEY (approved_date_key) REFERENCES gold.dim_date(date_key),
    CONSTRAINT FK_fact_orders_carrier_date
        FOREIGN KEY (carrier_date_key) REFERENCES gold.dim_date(date_key),
    CONSTRAINT FK_fact_orders_delivered_date
        FOREIGN KEY (delivered_date_key) REFERENCES gold.dim_date(date_key),
    CONSTRAINT FK_fact_orders_estimated_date
        FOREIGN KEY (estimated_delivery_date_key) REFERENCES gold.dim_date(date_key)
);
GO

-- Copia todos los pedidos de Silver y suma sus artículos, si los tienen.
INSERT INTO gold.fact_orders (
    order_id,
    customer_key,
    status_key,
    purchase_date_key,
    approved_date_key,
    carrier_date_key,
    delivered_date_key,
    estimated_delivery_date_key,
    order_item_count,
    merchandise_amount,
    freight_amount,
    delivery_delay_days,
    is_late
)
SELECT
    o.order_id,
    c.customer_key,
    st.status_key,
    dpurchase.date_key,
    dapproved.date_key,
    dcarrier.date_key,
    ddelivered.date_key,
    destimated.date_key,
    COALESCE(items.order_item_count, 0),
    COALESCE(items.merchandise_amount, 0),
    COALESCE(items.freight_amount, 0),

    -- Diferencia entre la fecha estimada y la fecha real de entrega.
    CASE
        WHEN o.order_delivered_customer_date IS NULL
          OR o.order_estimated_delivery_date IS NULL
        THEN NULL
        ELSE DATEDIFF(
            DAY,
            CONVERT(DATE, o.order_estimated_delivery_date),
            CONVERT(DATE, o.order_delivered_customer_date)
        )
    END,

    -- 1 = tarde; 0 = a tiempo o antes; NULL = sin datos para calcularlo.
    CASE
        WHEN o.order_delivered_customer_date IS NULL
          OR o.order_estimated_delivery_date IS NULL
        THEN NULL
        WHEN CONVERT(DATE, o.order_delivered_customer_date)
           > CONVERT(DATE, o.order_estimated_delivery_date)
        THEN CAST(1 AS BIT)
        ELSE CAST(0 AS BIT)
    END
FROM silver.orders AS o
INNER JOIN gold.dim_customer AS c
    ON c.customer_id = o.customer_id
INNER JOIN gold.dim_order_status AS st
    ON st.order_status = o.order_status
INNER JOIN gold.dim_date AS dpurchase
    ON dpurchase.full_date = CONVERT(DATE, o.order_purchase_timestamp)
LEFT JOIN gold.dim_date AS dapproved
    ON dapproved.full_date = CONVERT(DATE, o.order_approved_at)
LEFT JOIN gold.dim_date AS dcarrier
    ON dcarrier.full_date = CONVERT(DATE, o.order_delivered_carrier_date)
LEFT JOIN gold.dim_date AS ddelivered
    ON ddelivered.full_date = CONVERT(DATE, o.order_delivered_customer_date)
LEFT JOIN gold.dim_date AS destimated
    ON destimated.full_date = CONVERT(DATE, o.order_estimated_delivery_date)
LEFT JOIN (
    SELECT
        order_id,
        SUM(CONVERT(INT, item_count)) AS order_item_count,
        SUM(price) AS merchandise_amount,
        SUM(freight_value) AS freight_amount
    FROM gold.fact_order_items
    GROUP BY order_id
) AS items
    ON items.order_id = o.order_id;

SELECT
    COUNT_BIG(*) AS total_pedidos,
    SUM(CASE WHEN order_item_count = 0 THEN 1 ELSE 0 END) AS pedidos_sin_items
FROM gold.fact_orders;

