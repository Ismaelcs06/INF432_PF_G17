USE OlistDW;
GO

-- Una fila por pedido, incluyendo pedidos sin art�culos.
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
