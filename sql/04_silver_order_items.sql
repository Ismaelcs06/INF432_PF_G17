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

INSERT INTO silver.order_items (
    order_id, order_item_id, product_id, seller_id,
    shipping_limit_date, price, freight_value
)
SELECT
    NULLIF(LTRIM(RTRIM(order_id)), ''),
    TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(order_item_id)), '')),
    NULLIF(LTRIM(RTRIM(product_id)), ''),
    NULLIF(LTRIM(RTRIM(seller_id)), ''),
    TRY_CONVERT(DATETIME2(0), NULLIF(LTRIM(RTRIM(shipping_limit_date)), ''), 120),
    TRY_CONVERT(DECIMAL(10,2), NULLIF(LTRIM(RTRIM(price)), '')),
    TRY_CONVERT(DECIMAL(10,2), NULLIF(LTRIM(RTRIM(freight_value)), ''))
FROM bronze.order_items_raw;