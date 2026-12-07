USE OlistDW;
GO

CREATE TABLE gold.dim_date (
    date_key INT NOT NULL PRIMARY KEY,
    full_date DATE NOT NULL UNIQUE,
    calendar_year SMALLINT NOT NULL,
    calendar_quarter TINYINT NOT NULL,
    calendar_month TINYINT NOT NULL,
    month_name NVARCHAR(20) NOT NULL,
    day_of_month TINYINT NOT NULL,
    day_of_week TINYINT NOT NULL,
    day_name NVARCHAR(20) NOT NULL
);
GO

CREATE TABLE gold.dim_customer (
    customer_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    customer_id NVARCHAR(50) NOT NULL UNIQUE,
    customer_unique_id NVARCHAR(50),
    customer_zip_code_prefix NVARCHAR(10),
    customer_city NVARCHAR(100),
    state_id INT,
    state_abbrev NVARCHAR(2),
    state_name NVARCHAR(100),
    region_abbrev NVARCHAR(2),
    region_name NVARCHAR(50)
);
GO

CREATE TABLE gold.dim_seller (
    seller_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    seller_id NVARCHAR(50) NOT NULL UNIQUE,
    seller_zip_code_prefix NVARCHAR(10),
    seller_city NVARCHAR(100),
    state_id INT,
    state_abbrev NVARCHAR(2),
    state_name NVARCHAR(100),
    region_abbrev NVARCHAR(2),
    region_name NVARCHAR(50)
);
GO

CREATE TABLE gold.dim_product (
    product_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    product_id NVARCHAR(50) NOT NULL UNIQUE,
    product_category_name NVARCHAR(100),
    product_category_name_english NVARCHAR(100),
    product_name_length INT,
    product_description_length INT,
    product_photos_qty INT,
    product_weight_g DECIMAL(10,2),
    product_length_cm DECIMAL(10,2),
    product_height_cm DECIMAL(10,2),
    product_width_cm DECIMAL(10,2)
);
GO

CREATE TABLE gold.dim_order_status (
    status_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    order_status NVARCHAR(30) NOT NULL UNIQUE
);
GO

CREATE TABLE gold.fact_order_items (
    order_id NVARCHAR(50) NOT NULL,
    order_item_id INT NOT NULL,
    customer_key INT NOT NULL,
    seller_key INT NOT NULL,
    product_key INT NOT NULL,
    status_key INT NOT NULL,
    purchase_date_key INT NOT NULL,
    approved_date_key INT,
    carrier_date_key INT,
    delivered_date_key INT,
    estimated_delivery_date_key INT,
    shipping_limit_date_key INT,
    price DECIMAL(10,2) NOT NULL,
    freight_value DECIMAL(10,2) NOT NULL,
    item_count TINYINT NOT NULL,
    delivery_delay_days INT,
    is_late BIT,
    CONSTRAINT PK_fact_order_items
        PRIMARY KEY (order_id, order_item_id),
    CONSTRAINT FK_fact_customer
        FOREIGN KEY (customer_key) REFERENCES gold.dim_customer(customer_key),
    CONSTRAINT FK_fact_seller
        FOREIGN KEY (seller_key) REFERENCES gold.dim_seller(seller_key),
    CONSTRAINT FK_fact_product
        FOREIGN KEY (product_key) REFERENCES gold.dim_product(product_key),
    CONSTRAINT FK_fact_status
        FOREIGN KEY (status_key) REFERENCES gold.dim_order_status(status_key),
    CONSTRAINT FK_fact_purchase_date
        FOREIGN KEY (purchase_date_key) REFERENCES gold.dim_date(date_key),
    CONSTRAINT FK_fact_approved_date
        FOREIGN KEY (approved_date_key) REFERENCES gold.dim_date(date_key),
    CONSTRAINT FK_fact_carrier_date
        FOREIGN KEY (carrier_date_key) REFERENCES gold.dim_date(date_key),
    CONSTRAINT FK_fact_delivered_date
        FOREIGN KEY (delivered_date_key) REFERENCES gold.dim_date(date_key),
    CONSTRAINT FK_fact_estimated_date
        FOREIGN KEY (estimated_delivery_date_key) REFERENCES gold.dim_date(date_key),
    CONSTRAINT FK_fact_shipping_limit_date
        FOREIGN KEY (shipping_limit_date_key) REFERENCES gold.dim_date(date_key)
);