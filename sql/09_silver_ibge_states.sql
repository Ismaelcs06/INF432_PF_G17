USE OlistDW;
GO

CREATE TABLE silver.ibge_states (
    state_id INT,
    state_abbrev NVARCHAR(2),
    state_name NVARCHAR(100),
    region_id INT,
    region_abbrev NVARCHAR(1),
    region_name NVARCHAR(50)
);
GO

ALTER TABLE silver.ibge_states
ALTER COLUMN region_abbrev NVARCHAR(2) NULL;

INSERT INTO silver.ibge_states (
    state_id, state_abbrev, state_name,
    region_id, region_abbrev, region_name
)
SELECT
    TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(id)), '')),
    UPPER(NULLIF(LTRIM(RTRIM(sigla)), '')),
    NULLIF(LTRIM(RTRIM(nome)), ''),
    TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(regiao_id)), '')),
    UPPER(NULLIF(LTRIM(RTRIM(regiao_sigla)), '')),
    NULLIF(LTRIM(RTRIM(regiao_nome)), '')
FROM bronze.ibge_states_raw;

--SELECT COUNT(*) AS filas
--FROM silver.ibge_states;

SELECT 'order_items' AS tabla, COUNT_BIG(*) AS filas FROM silver.order_items
UNION ALL SELECT 'customers', COUNT_BIG(*) FROM silver.customers
UNION ALL SELECT 'products', COUNT_BIG(*) FROM silver.products
UNION ALL SELECT 'sellers', COUNT_BIG(*) FROM silver.sellers
UNION ALL SELECT 'product_category_translation', COUNT_BIG(*) FROM silver.product_category_translation
UNION ALL SELECT 'ibge_states', COUNT_BIG(*) FROM silver.ibge_states;