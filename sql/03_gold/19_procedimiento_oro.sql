USE OlistDW;
GO
-- SCD tipo 1: se conservan las claves existentes al actualizar las dimensiones.
CREATE OR ALTER PROCEDURE gold.cargar_oro @ejecucion_id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    IF @@TRANCOUNT=0 THROW 50021,N'Llama al procedimiento desde etl.cargar_todo.',1;

    RAISERROR(N'Oro 1/9: preparando fechas y miembros desconocidos...',10,1) WITH NOWAIT;
    -- La clave cero representa a los miembros desconocidos.
    IF NOT EXISTS(SELECT 1 FROM gold.dim_date WHERE date_key=0)
        INSERT gold.dim_date(date_key,full_date,calendar_year,calendar_quarter,calendar_month,month_name,day_of_month,day_of_week,day_name)
        VALUES(0,'19000101',1900,1,1,N'Desconocido',1,1,N'Desconocido');
    IF NOT EXISTS(SELECT 1 FROM gold.dim_customer WHERE customer_key=0)
    BEGIN
        SET IDENTITY_INSERT gold.dim_customer ON;
        INSERT gold.dim_customer(customer_key,customer_id) VALUES(0,N'__DESCONOCIDO__');
        SET IDENTITY_INSERT gold.dim_customer OFF;
    END;
    IF NOT EXISTS(SELECT 1 FROM gold.dim_seller WHERE seller_key=0)
    BEGIN
        SET IDENTITY_INSERT gold.dim_seller ON;
        INSERT gold.dim_seller(seller_key,seller_id) VALUES(0,N'__DESCONOCIDO__');
        SET IDENTITY_INSERT gold.dim_seller OFF;
    END;
    IF NOT EXISTS(SELECT 1 FROM gold.dim_product WHERE product_key=0)
    BEGIN
        SET IDENTITY_INSERT gold.dim_product ON;
        INSERT gold.dim_product(product_key,product_id) VALUES(0,N'__DESCONOCIDO__');
        SET IDENTITY_INSERT gold.dim_product OFF;
    END;
    IF NOT EXISTS(SELECT 1 FROM gold.dim_order_status WHERE status_key=0)
    BEGIN
        SET IDENTITY_INSERT gold.dim_order_status ON;
        INSERT gold.dim_order_status(status_key,order_status) VALUES(0,N'__DESCONOCIDO__');
        SET IDENTITY_INSERT gold.dim_order_status OFF;
    END;

    DECLARE @min_date DATE;
DECLARE @max_date DATE;
DECLARE @current_date DATE;

SELECT
    @min_date = MIN(date_value),
    @max_date = MAX(date_value)
FROM (
    SELECT CONVERT(DATE, order_purchase_timestamp) AS date_value
    FROM silver.orders

    UNION ALL
    SELECT CONVERT(DATE, order_approved_at)
    FROM silver.orders

    UNION ALL
    SELECT CONVERT(DATE, order_delivered_carrier_date)
    FROM silver.orders

    UNION ALL
    SELECT CONVERT(DATE, order_delivered_customer_date)
    FROM silver.orders

    UNION ALL
    SELECT CONVERT(DATE, order_estimated_delivery_date)
    FROM silver.orders

    UNION ALL
    SELECT CONVERT(DATE, shipping_limit_date)
    FROM silver.order_items
) AS source_dates;

SET @current_date = @min_date;

WHILE @current_date <= @max_date
BEGIN
    IF NOT EXISTS (SELECT 1 FROM gold.dim_date WHERE date_key=CONVERT(INT,CONVERT(CHAR(8),@current_date,112)))
    INSERT INTO gold.dim_date (
        date_key,
        full_date,
        calendar_year,
        calendar_quarter,
        calendar_month,
        month_name,
        day_of_month,
        day_of_week,
        day_name
    )
    VALUES (
        -- Clave con formato AAAAMMDD, por ejemplo 20180125.
        CONVERT(INT, CONVERT(CHAR(8), @current_date, 112)),

        -- Fecha completa y sus atributos de calendario.
        @current_date,
        YEAR(@current_date),
        DATEPART(QUARTER, @current_date),
        MONTH(@current_date),
        DATENAME(MONTH, @current_date),
        DAY(@current_date),

        (DATEDIFF(DAY, '19000101', @current_date) % 7) + 1,

        -- El nombre depende del idioma configurado en SQL Server.
        DATENAME(WEEKDAY, @current_date)
    );

    SET @current_date = DATEADD(DAY, 1, @current_date);
END;

    RAISERROR(N'Oro 2/9: actualizando estados de pedidos...',10,1) WITH NOWAIT;
    -- dim_order_status: actualizar atributos existentes y añadir claves nuevas.
    SELECT TOP (0) order_status INTO #dim_order_status FROM gold.dim_order_status;
    INSERT #dim_order_status (order_status)
    SELECT DISTINCT order_status
FROM silver.orders
WHERE order_status IS NOT NULL;
    INSERT gold.dim_order_status (order_status)
    SELECT s.order_status FROM #dim_order_status s
    WHERE NOT EXISTS(SELECT 1 FROM gold.dim_order_status d WHERE d.order_status=s.order_status);
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas)
    SELECT @ejecucion_id,'gold','dim_order_status',(SELECT COUNT_BIG(*) FROM #dim_order_status),COUNT_BIG(*) FROM gold.dim_order_status;

    RAISERROR(N'Oro 3/9: actualizando productos...',10,1) WITH NOWAIT;
    -- dim_product: actualizar atributos existentes y añadir claves nuevas.
    SELECT TOP (0) product_id,product_category_name,product_category_name_english,product_name_length,product_description_length,product_photos_qty,product_weight_g,product_length_cm,product_height_cm,product_width_cm INTO #dim_product FROM gold.dim_product;
    INSERT #dim_product (product_id,product_category_name,product_category_name_english,product_name_length,product_description_length,product_photos_qty,product_weight_g,product_length_cm,product_height_cm,product_width_cm)
    SELECT
    p.product_id,
    COALESCE(p.product_category_name,N'Sin categoría'),
    COALESCE(t.product_category_name_english,p.product_category_name,N'Sin categoría'),
    p.product_name_length,
    p.product_description_length,
    p.product_photos_qty,
    p.product_weight_g,
    p.product_length_cm,
    p.product_height_cm,
    p.product_width_cm
FROM silver.products AS p
LEFT JOIN silver.product_category_translation AS t
    ON p.product_category_name = t.product_category_name
OPTION (MAXDOP 1);
    UPDATE d SET product_category_name=s.product_category_name, product_category_name_english=s.product_category_name_english, product_name_length=s.product_name_length, product_description_length=s.product_description_length, product_photos_qty=s.product_photos_qty, product_weight_g=s.product_weight_g, product_length_cm=s.product_length_cm, product_height_cm=s.product_height_cm, product_width_cm=s.product_width_cm
    FROM gold.dim_product d JOIN #dim_product s ON s.product_id=d.product_id
    WHERE EXISTS (SELECT s.product_category_name,s.product_category_name_english,s.product_name_length,s.product_description_length,s.product_photos_qty,s.product_weight_g,s.product_length_cm,s.product_height_cm,s.product_width_cm EXCEPT SELECT d.product_category_name,d.product_category_name_english,d.product_name_length,d.product_description_length,d.product_photos_qty,d.product_weight_g,d.product_length_cm,d.product_height_cm,d.product_width_cm)
    OPTION (MAXDOP 1);
    INSERT gold.dim_product (product_id,product_category_name,product_category_name_english,product_name_length,product_description_length,product_photos_qty,product_weight_g,product_length_cm,product_height_cm,product_width_cm)
    SELECT s.product_id,s.product_category_name,s.product_category_name_english,s.product_name_length,s.product_description_length,s.product_photos_qty,s.product_weight_g,s.product_length_cm,s.product_height_cm,s.product_width_cm FROM #dim_product s
    WHERE NOT EXISTS(SELECT 1 FROM gold.dim_product d WHERE d.product_id=s.product_id)
    OPTION (MAXDOP 1);
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas)
    SELECT @ejecucion_id,'gold','dim_product',(SELECT COUNT_BIG(*) FROM #dim_product),COUNT_BIG(*) FROM gold.dim_product;

    RAISERROR(N'Oro 4/9: actualizando clientes...',10,1) WITH NOWAIT;
    -- dim_customer: actualizar atributos existentes y añadir claves nuevas.
    SELECT TOP (0) customer_id,customer_unique_id,customer_zip_code_prefix,customer_city,state_id,state_abbrev,state_name,region_abbrev,region_name INTO #dim_customer FROM gold.dim_customer;
    INSERT #dim_customer (customer_id,customer_unique_id,customer_zip_code_prefix,customer_city,state_id,state_abbrev,state_name,region_abbrev,region_name)
    SELECT
    c.customer_id,
    c.customer_unique_id,
    c.customer_zip_code_prefix,
    c.customer_city,
    s.state_id,
    s.state_abbrev,
    s.state_name,
    s.region_abbrev,
    s.region_name
FROM silver.customers AS c
LEFT JOIN silver.ibge_states AS s
    ON UPPER(c.customer_state) = UPPER(s.state_abbrev)
OPTION (MAXDOP 1);
    UPDATE d SET customer_unique_id=s.customer_unique_id, customer_zip_code_prefix=s.customer_zip_code_prefix, customer_city=s.customer_city, state_id=s.state_id, state_abbrev=s.state_abbrev, state_name=s.state_name, region_abbrev=s.region_abbrev, region_name=s.region_name
    FROM gold.dim_customer d JOIN #dim_customer s ON s.customer_id=d.customer_id
    WHERE EXISTS (SELECT s.customer_unique_id,s.customer_zip_code_prefix,s.customer_city,s.state_id,s.state_abbrev,s.state_name,s.region_abbrev,s.region_name EXCEPT SELECT d.customer_unique_id,d.customer_zip_code_prefix,d.customer_city,d.state_id,d.state_abbrev,d.state_name,d.region_abbrev,d.region_name)
    OPTION (MAXDOP 1);
    INSERT gold.dim_customer (customer_id,customer_unique_id,customer_zip_code_prefix,customer_city,state_id,state_abbrev,state_name,region_abbrev,region_name)
    SELECT s.customer_id,s.customer_unique_id,s.customer_zip_code_prefix,s.customer_city,s.state_id,s.state_abbrev,s.state_name,s.region_abbrev,s.region_name FROM #dim_customer s
    WHERE NOT EXISTS(SELECT 1 FROM gold.dim_customer d WHERE d.customer_id=s.customer_id)
    OPTION (MAXDOP 1);
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas)
    SELECT @ejecucion_id,'gold','dim_customer',(SELECT COUNT_BIG(*) FROM #dim_customer),COUNT_BIG(*) FROM gold.dim_customer;

    RAISERROR(N'Oro 5/9: actualizando vendedores...',10,1) WITH NOWAIT;
    -- dim_seller: actualizar atributos existentes y añadir claves nuevas.
    SELECT TOP (0) seller_id,seller_zip_code_prefix,seller_city,state_id,state_abbrev,state_name,region_abbrev,region_name INTO #dim_seller FROM gold.dim_seller;
    INSERT #dim_seller (seller_id,seller_zip_code_prefix,seller_city,state_id,state_abbrev,state_name,region_abbrev,region_name)
    SELECT
    v.seller_id,
    v.seller_zip_code_prefix,
    v.seller_city,
    s.state_id,
    s.state_abbrev,
    s.state_name,
    s.region_abbrev,
    s.region_name
FROM silver.sellers AS v
LEFT JOIN silver.ibge_states AS s
    ON UPPER(v.seller_state) = UPPER(s.state_abbrev)
OPTION (MAXDOP 1);
    UPDATE d SET seller_zip_code_prefix=s.seller_zip_code_prefix, seller_city=s.seller_city, state_id=s.state_id, state_abbrev=s.state_abbrev, state_name=s.state_name, region_abbrev=s.region_abbrev, region_name=s.region_name
    FROM gold.dim_seller d JOIN #dim_seller s ON s.seller_id=d.seller_id
    WHERE EXISTS (SELECT s.seller_zip_code_prefix,s.seller_city,s.state_id,s.state_abbrev,s.state_name,s.region_abbrev,s.region_name EXCEPT SELECT d.seller_zip_code_prefix,d.seller_city,d.state_id,d.state_abbrev,d.state_name,d.region_abbrev,d.region_name)
    OPTION (MAXDOP 1);
    INSERT gold.dim_seller (seller_id,seller_zip_code_prefix,seller_city,state_id,state_abbrev,state_name,region_abbrev,region_name)
    SELECT s.seller_id,s.seller_zip_code_prefix,s.seller_city,s.state_id,s.state_abbrev,s.state_name,s.region_abbrev,s.region_name FROM #dim_seller s
    WHERE NOT EXISTS(SELECT 1 FROM gold.dim_seller d WHERE d.seller_id=s.seller_id)
    OPTION (MAXDOP 1);
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas)
    SELECT @ejecucion_id,'gold','dim_seller',(SELECT COUNT_BIG(*) FROM #dim_seller),COUNT_BIG(*) FROM gold.dim_seller;

    RAISERROR(N'Oro 6/9: actualizando geografía de destino...',10,1) WITH NOWAIT;
    -- Geografía de destino: estado y ciudad de Olist enriquecidos con IBGE.
    IF NOT EXISTS(SELECT 1 FROM gold.dim_geography WHERE geography_key=0)
    BEGIN
        SET IDENTITY_INSERT gold.dim_geography ON;
        INSERT gold.dim_geography(geography_key,state_abbrev,customer_city,state_name,region_name)
        VALUES(0,N'??',N'Desconocida',N'Desconocido',N'Desconocida');
        SET IDENTITY_INSERT gold.dim_geography OFF;
    END;
    SELECT DISTINCT c.customer_state AS state_abbrev,
           COALESCE(c.customer_city,N'Sin ciudad') AS customer_city,
           s.state_id,s.state_name,s.region_abbrev,s.region_name
    INTO #dim_geography
    FROM silver.customers c
    JOIN silver.ibge_states s ON s.state_abbrev=c.customer_state
    -- Limita el paralelismo tras la espera de sincronización observada.
    OPTION (MAXDOP 1);
    UPDATE d
    SET state_id=s.state_id,state_name=s.state_name,
        region_abbrev=s.region_abbrev,region_name=s.region_name
    FROM gold.dim_geography d JOIN #dim_geography s
      ON s.state_abbrev=d.state_abbrev AND s.customer_city=d.customer_city
    WHERE EXISTS (
        SELECT s.state_id,s.state_name,s.region_abbrev,s.region_name
        EXCEPT SELECT d.state_id,d.state_name,d.region_abbrev,d.region_name
    ) OPTION (MAXDOP 1);
    INSERT gold.dim_geography(state_abbrev,customer_city,state_id,state_name,region_abbrev,region_name)
    SELECT s.state_abbrev,s.customer_city,s.state_id,s.state_name,s.region_abbrev,s.region_name
    FROM #dim_geography s WHERE NOT EXISTS(
        SELECT 1 FROM gold.dim_geography d
        WHERE d.state_abbrev=s.state_abbrev AND d.customer_city=s.customer_city
    ) OPTION (MAXDOP 1);
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas)
    SELECT @ejecucion_id,'gold','dim_geography',
           (SELECT COUNT_BIG(*) FROM #dim_geography),COUNT_BIG(*) FROM gold.dim_geography;
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas)
    SELECT @ejecucion_id,'gold','dim_date',COUNT_BIG(*),COUNT_BIG(*) FROM gold.dim_date;

    RAISERROR(N'Oro 7/9: reemplazando y cargando artículos...',10,1) WITH NOWAIT;
    -- Los hechos se reemplazan dentro de la transacción de la carga completa.
    DELETE FROM gold.fact_orders;
    DELETE FROM gold.fact_order_items;
    INSERT gold.fact_order_items (order_id,order_item_id,customer_key,seller_key,product_key,status_key,geography_key,purchase_date_key,approved_date_key,carrier_date_key,delivered_date_key,estimated_delivery_date_key,shipping_limit_date_key,price,freight_value,item_count,delivery_delay_days,is_late)
    SELECT
    oi.order_id,
    oi.order_item_id,
    COALESCE(c.customer_key,0),
    COALESCE(s.seller_key,0),
    COALESCE(p.product_key,0),
    COALESCE(st.status_key,0),
    COALESCE(g.geography_key,0),
    dpurchase.date_key,
    dapproved.date_key,
    dcarrier.date_key,
    ddelivered.date_key,
    destimated.date_key,
    dshipping.date_key,
    oi.price,
    oi.freight_value,
    CAST(1 AS TINYINT),

    
    CASE
        WHEN o.order_delivered_customer_date IS NULL
          OR o.order_estimated_delivery_date IS NULL
        THEN NULL
        ELSE DATEDIFF(
            DAY,
            CONVERT(DATE, o.order_estimated_delivery_date),
            CONVERT(DATE, o.order_delivered_customer_date)
        )
    END,

    
    CASE
        WHEN o.order_status <> N'delivered' OR o.order_delivered_customer_date IS NULL OR o.order_estimated_delivery_date IS NULL THEN NULL
        WHEN CONVERT(DATE, o.order_delivered_customer_date)
           > CONVERT(DATE, o.order_estimated_delivery_date)
        THEN CAST(1 AS BIT)
        ELSE CAST(0 AS BIT)
    END
FROM silver.order_items AS oi


INNER JOIN silver.orders AS o
    ON o.order_id = oi.order_id



LEFT JOIN gold.dim_customer AS c
    ON c.customer_id = o.customer_id
LEFT JOIN gold.dim_seller AS s
    ON s.seller_id = oi.seller_id
LEFT JOIN gold.dim_product AS p
    ON p.product_id = oi.product_id
LEFT JOIN gold.dim_order_status AS st
    ON st.order_status = o.order_status
LEFT JOIN gold.dim_geography AS g
    ON g.state_abbrev=c.state_abbrev
   AND g.customer_city=COALESCE(c.customer_city,N'Sin ciudad')



INNER JOIN gold.dim_date AS dpurchase
    ON dpurchase.full_date = CONVERT(DATE, o.order_purchase_timestamp)
LEFT JOIN gold.dim_date AS destimated
    ON destimated.full_date = CONVERT(DATE, o.order_estimated_delivery_date)
LEFT JOIN gold.dim_date AS dapproved
    ON dapproved.full_date = CONVERT(DATE, o.order_approved_at)
LEFT JOIN gold.dim_date AS dcarrier
    ON dcarrier.full_date = CONVERT(DATE, o.order_delivered_carrier_date)
LEFT JOIN gold.dim_date AS ddelivered
    ON ddelivered.full_date = CONVERT(DATE, o.order_delivered_customer_date)
LEFT JOIN gold.dim_date AS dshipping
    ON dshipping.full_date = CONVERT(DATE, oi.shipping_limit_date)
OPTION (MAXDOP 1);
    RAISERROR(N'Oro 8/9: cargando pedidos...',10,1) WITH NOWAIT;
    INSERT gold.fact_orders (order_id,customer_key,status_key,geography_key,purchase_date_key,approved_date_key,carrier_date_key,delivered_date_key,estimated_delivery_date_key,order_item_count,merchandise_amount,freight_amount,delivery_delay_days,is_late)
    SELECT
    o.order_id,
    COALESCE(c.customer_key,0),
    COALESCE(st.status_key,0),
    COALESCE(g.geography_key,0),
    dpurchase.date_key,
    dapproved.date_key,
    dcarrier.date_key,
    ddelivered.date_key,
    destimated.date_key,
    COALESCE(items.order_item_count, 0),
    COALESCE(items.merchandise_amount, 0),
    COALESCE(items.freight_amount, 0),

    
    CASE
        WHEN o.order_delivered_customer_date IS NULL
          OR o.order_estimated_delivery_date IS NULL
        THEN NULL
        ELSE DATEDIFF(
            DAY,
            CONVERT(DATE, o.order_estimated_delivery_date),
            CONVERT(DATE, o.order_delivered_customer_date)
        )
    END,

    
    CASE
        WHEN o.order_status <> N'delivered' OR o.order_delivered_customer_date IS NULL
          OR o.order_estimated_delivery_date IS NULL
        THEN NULL
        WHEN CONVERT(DATE, o.order_delivered_customer_date)
           > CONVERT(DATE, o.order_estimated_delivery_date)
        THEN CAST(1 AS BIT)
        ELSE CAST(0 AS BIT)
    END
FROM silver.orders AS o
LEFT JOIN gold.dim_customer AS c
    ON c.customer_id = o.customer_id
LEFT JOIN gold.dim_order_status AS st
    ON st.order_status = o.order_status
LEFT JOIN gold.dim_geography AS g
    ON g.state_abbrev=c.state_abbrev
   AND g.customer_city=COALESCE(c.customer_city,N'Sin ciudad')
INNER JOIN gold.dim_date AS dpurchase
    ON dpurchase.full_date = CONVERT(DATE, o.order_purchase_timestamp)
LEFT JOIN gold.dim_date AS dapproved
    ON dapproved.full_date = CONVERT(DATE, o.order_approved_at)
LEFT JOIN gold.dim_date AS dcarrier
    ON dcarrier.full_date = CONVERT(DATE, o.order_delivered_carrier_date)
LEFT JOIN gold.dim_date AS ddelivered
    ON ddelivered.full_date = CONVERT(DATE, o.order_delivered_customer_date)
LEFT JOIN gold.dim_date AS destimated
    ON destimated.full_date = CONVERT(DATE, o.order_estimated_delivery_date)
LEFT JOIN (
    SELECT
        order_id,
        SUM(CONVERT(INT, item_count)) AS order_item_count,
        SUM(price) AS merchandise_amount,
        SUM(freight_value) AS freight_amount
    FROM gold.fact_order_items
    GROUP BY order_id
) AS items
    ON items.order_id = o.order_id
OPTION (MAXDOP 1);

    RAISERROR(N'Oro 9/9: comprobando cantidades e importes...',10,1) WITH NOWAIT;
    -- Conciliación de filas e importes: si falla se revierte toda la carga.
    IF (SELECT COUNT_BIG(*) FROM silver.order_items)<>(SELECT COUNT_BIG(*) FROM gold.fact_order_items)
       OR COALESCE((SELECT SUM(CONVERT(DECIMAL(19,2),price)) FROM silver.order_items),0)
          <>COALESCE((SELECT SUM(CONVERT(DECIMAL(19,2),price)) FROM gold.fact_order_items),0)
       OR COALESCE((SELECT SUM(CONVERT(DECIMAL(19,2),freight_value)) FROM silver.order_items),0)
          <>COALESCE((SELECT SUM(CONVERT(DECIMAL(19,2),freight_value)) FROM gold.fact_order_items),0)
        THROW 50022,N'No coinciden los artículos o importes de Plata y Oro.',1;
    IF (SELECT COUNT_BIG(*) FROM silver.orders)<>(SELECT COUNT_BIG(*) FROM gold.fact_orders)
        THROW 50023,N'No coinciden los pedidos de Plata y Oro.',1;

    UPDATE etl.control_carga SET precio=(SELECT SUM(CONVERT(DECIMAL(19,2),price)) FROM silver.order_items),
          flete=(SELECT SUM(CONVERT(DECIMAL(19,2),freight_value)) FROM silver.order_items)
    WHERE ejecucion_id=@ejecucion_id AND capa='silver' AND tabla='order_items';
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas,precio,flete)
    SELECT @ejecucion_id,'gold','fact_order_items',COUNT_BIG(*),COUNT_BIG(*),
           SUM(CONVERT(DECIMAL(19,2),price)),SUM(CONVERT(DECIMAL(19,2),freight_value))
    FROM gold.fact_order_items;
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas)
    SELECT @ejecucion_id,'gold','fact_orders',COUNT_BIG(*),COUNT_BIG(*) FROM gold.fact_orders;
END;
GO
