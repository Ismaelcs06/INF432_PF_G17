USE OlistDW;
GO

CREATE TABLE silver.products (
    product_id NVARCHAR(50),
    product_category_name NVARCHAR(100),
    product_name_length INT,
    product_description_length INT,
    product_photos_qty INT,
    product_weight_g DECIMAL(10,2),
    product_length_cm DECIMAL(10,2),
    product_height_cm DECIMAL(10,2),
    product_width_cm DECIMAL(10,2)
);
GO

INSERT INTO silver.products (
    product_id, product_category_name, product_name_length,
    product_description_length, product_photos_qty, product_weight_g,
    product_length_cm, product_height_cm, product_width_cm
)
SELECT
    NULLIF(LTRIM(RTRIM(product_id)), ''),
    NULLIF(LTRIM(RTRIM(product_category_name)), ''),
    TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(product_name_lenght)), '')),
    TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(product_description_lenght)), '')),
    TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(product_photos_qty)), '')),
    TRY_CONVERT(DECIMAL(10,2), NULLIF(LTRIM(RTRIM(product_weight_g)), '')),
    TRY_CONVERT(DECIMAL(10,2), NULLIF(LTRIM(RTRIM(product_length_cm)), '')),
    TRY_CONVERT(DECIMAL(10,2), NULLIF(LTRIM(RTRIM(product_height_cm)), '')),
    TRY_CONVERT(DECIMAL(10,2), NULLIF(LTRIM(RTRIM(product_width_cm)), ''))
FROM bronze.products_raw;