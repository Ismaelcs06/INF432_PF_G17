USE OlistDW;
GO

CREATE TABLE silver.order_items (
    order_id NVARCHAR(50),
    order_item_id INT,
    product_id NVARCHAR(50),
    seller_id NVARCHAR(50),
    shipping_limit_date DATETIME2(0),
    price DECIMAL(10,2),
    freight_value DECIMAL(10,2)
);
GO
