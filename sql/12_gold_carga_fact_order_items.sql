USE OlistDW;
GO

INSERT INTO gold.fact_order_items (
    order_id,
    order_item_id,
    customer_key,
    seller_key,
    product_key,
    status_key,
    purchase_date_key,
    approved_date_key,
    carrier_date_key,
    delivered_date_key,
    estimated_delivery_date_key,
    shipping_limit_date_key,
    price,
    freight_value,
    item_count,
    delivery_delay_days,
    is_late
)
SELECT
    oi.order_id,
    oi.order_item_id,
    c.customer_key,
    s.seller_key,
    p.product_key,
    st.status_key,
    dpurchase.date_key,
    dapproved.date_key,
    dcarrier.date_key,
    ddelivered.date_key,
    destimated.date_key,
    dshipping.date_key,
    oi.price,
    oi.freight_value,
    CAST(1 AS TINYINT),

    -- Diferencia en días entre la fecha estimada y la entrega real.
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

    -- 1 = llegó tarde; 0 = llegó a tiempo o antes; NULL = sin fecha real.
    CASE
        WHEN o.order_delivered_customer_date IS NULL THEN NULL
        WHEN CONVERT(DATE, o.order_delivered_customer_date)
           > CONVERT(DATE, o.order_estimated_delivery_date)
        THEN CAST(1 AS BIT)
        ELSE CAST(0 AS BIT)
    END
FROM silver.order_items AS oi

-- Añade los datos del pedido, como cliente, estado y fechas.
INNER JOIN silver.orders AS o
    ON o.order_id = oi.order_id

-- Busca las claves Gold correspondientes a cliente, vendedor,
-- producto y estado del pedido.
INNER JOIN gold.dim_customer AS c
    ON c.customer_id = o.customer_id
INNER JOIN gold.dim_seller AS s
    ON s.seller_id = oi.seller_id
INNER JOIN gold.dim_product AS p
    ON p.product_id = oi.product_id
INNER JOIN gold.dim_order_status AS st
    ON st.order_status = o.order_status

-- La dimensión fecha se relaciona varias veces,
-- una por cada función de fecha en la tabla de hechos.
INNER JOIN gold.dim_date AS dpurchase
    ON dpurchase.full_date = CONVERT(DATE, o.order_purchase_timestamp)
INNER JOIN gold.dim_date AS destimated
    ON destimated.full_date = CONVERT(DATE, o.order_estimated_delivery_date)
LEFT JOIN gold.dim_date AS dapproved
    ON dapproved.full_date = CONVERT(DATE, o.order_approved_at)
LEFT JOIN gold.dim_date AS dcarrier
    ON dcarrier.full_date = CONVERT(DATE, o.order_delivered_carrier_date)
LEFT JOIN gold.dim_date AS ddelivered
    ON ddelivered.full_date = CONVERT(DATE, o.order_delivered_customer_date)
LEFT JOIN gold.dim_date AS dshipping
    ON dshipping.full_date = CONVERT(DATE, oi.shipping_limit_date);