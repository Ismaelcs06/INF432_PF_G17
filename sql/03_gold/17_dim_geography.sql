USE OlistDW;
GO
-- Una ciudad de destino dentro de un estado. IBGE aporta estado y región.
IF OBJECT_ID(N'gold.dim_geography',N'U') IS NULL
CREATE TABLE gold.dim_geography (
    geography_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    state_abbrev NVARCHAR(2) NOT NULL,
    customer_city NVARCHAR(100) NOT NULL,
    state_id INT NULL,
    state_name NVARCHAR(100) NULL,
    region_abbrev NVARCHAR(2) NULL,
    region_name NVARCHAR(50) NULL,
    CONSTRAINT UQ_dim_geography_estado_ciudad UNIQUE(state_abbrev,customer_city)
);
GO
-- En una base ya cargada los campos se completan en la primera carga completa.
IF COL_LENGTH(N'gold.fact_order_items',N'geography_key') IS NULL
    ALTER TABLE gold.fact_order_items ADD geography_key INT NULL;
IF COL_LENGTH(N'gold.fact_orders',N'geography_key') IS NULL
    ALTER TABLE gold.fact_orders ADD geography_key INT NULL;
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'gold.fact_order_items') AND name=N'FK_fact_items_geography')
    ALTER TABLE gold.fact_order_items ADD CONSTRAINT FK_fact_items_geography
        FOREIGN KEY(geography_key) REFERENCES gold.dim_geography(geography_key);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'gold.fact_orders') AND name=N'FK_fact_orders_geography')
    ALTER TABLE gold.fact_orders ADD CONSTRAINT FK_fact_orders_geography
        FOREIGN KEY(geography_key) REFERENCES gold.dim_geography(geography_key);
GO
