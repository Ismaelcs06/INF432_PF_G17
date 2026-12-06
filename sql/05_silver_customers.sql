USE OlistDW;
GO

CREATE TABLE silver.customers (
    customer_id NVARCHAR(50),
    customer_unique_id NVARCHAR(50),
    customer_zip_code_prefix NVARCHAR(10),
    customer_city NVARCHAR(100),
    customer_state NVARCHAR(2)
);
GO

INSERT INTO silver.customers (
    customer_id, customer_unique_id, customer_zip_code_prefix,
    customer_city, customer_state
)
SELECT
    NULLIF(LTRIM(RTRIM(customer_id)), ''),
    NULLIF(LTRIM(RTRIM(customer_unique_id)), ''),
    NULLIF(LTRIM(RTRIM(customer_zip_code_prefix)), ''),
    NULLIF(LTRIM(RTRIM(customer_city)), ''),
    UPPER(NULLIF(LTRIM(RTRIM(customer_state)), ''))
FROM bronze.customers_raw;