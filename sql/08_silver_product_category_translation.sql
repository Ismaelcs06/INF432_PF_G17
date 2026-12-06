USE OlistDW;
GO

CREATE TABLE silver.product_category_translation (
    product_category_name NVARCHAR(100),
    product_category_name_english NVARCHAR(100)
);
GO

INSERT INTO silver.product_category_translation (
    product_category_name, product_category_name_english
)
SELECT
    NULLIF(LTRIM(RTRIM(product_category_name)), ''),
    NULLIF(LTRIM(RTRIM(product_category_name_english)), '')
FROM bronze.product_category_translation_raw;