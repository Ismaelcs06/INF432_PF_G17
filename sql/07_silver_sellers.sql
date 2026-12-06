USE OlistDW;
GO

CREATE TABLE silver.sellers (
    seller_id NVARCHAR(50),
    seller_zip_code_prefix NVARCHAR(10),
    seller_city NVARCHAR(100),
    seller_state NVARCHAR(2)
);
GO

INSERT INTO silver.sellers (
    seller_id, seller_zip_code_prefix, seller_city, seller_state
)
SELECT
    NULLIF(LTRIM(RTRIM(seller_id)), ''),
    NULLIF(LTRIM(RTRIM(seller_zip_code_prefix)), ''),
    NULLIF(LTRIM(RTRIM(seller_city)), ''),
    UPPER(NULLIF(LTRIM(RTRIM(seller_state)), ''))
FROM bronze.sellers_raw;