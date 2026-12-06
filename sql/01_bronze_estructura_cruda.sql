USE OlistDW;
GO

CREATE TABLE bronze.orders_raw (
    order_id NVARCHAR(255),
    customer_id NVARCHAR(255),
    order_status NVARCHAR(255),
    order_purchase_timestamp NVARCHAR(255),
    order_approved_at NVARCHAR(255),
    order_delivered_carrier_date NVARCHAR(255),
    order_delivered_customer_date NVARCHAR(255),
    order_estimated_delivery_date NVARCHAR(255)
);

CREATE TABLE bronze.order_items_raw (
    order_id NVARCHAR(255),
    order_item_id NVARCHAR(255),
    product_id NVARCHAR(255),
    seller_id NVARCHAR(255),
    shipping_limit_date NVARCHAR(255),
    price NVARCHAR(255),
    freight_value NVARCHAR(255)
);

CREATE TABLE bronze.customers_raw (
    customer_id NVARCHAR(255),
    customer_unique_id NVARCHAR(255),
    customer_zip_code_prefix NVARCHAR(255),
    customer_city NVARCHAR(255),
    customer_state NVARCHAR(255)
);

CREATE TABLE bronze.products_raw (
    product_id NVARCHAR(255),
    product_category_name NVARCHAR(255),
    product_name_lenght NVARCHAR(255),
    product_description_lenght NVARCHAR(255),
    product_photos_qty NVARCHAR(255),
    product_weight_g NVARCHAR(255),
    product_length_cm NVARCHAR(255),
    product_height_cm NVARCHAR(255),
    product_width_cm NVARCHAR(255)
);

CREATE TABLE bronze.sellers_raw (
    seller_id NVARCHAR(255),
    seller_zip_code_prefix NVARCHAR(255),
    seller_city NVARCHAR(255),
    seller_state NVARCHAR(255)
);

CREATE TABLE bronze.product_category_translation_raw (
    product_category_name NVARCHAR(255),
    product_category_name_english NVARCHAR(255)
);