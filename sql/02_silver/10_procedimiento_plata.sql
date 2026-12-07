USE OlistDW;
GO
-- Ejecutar desde etl.cargar_todo. Acepta opcionales nulos y registra cada rechazo.
CREATE OR ALTER PROCEDURE silver.cargar_plata @ejecucion_id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    IF @@TRANCOUNT=0 THROW 50020,N'Llama al procedimiento desde etl.cargar_todo.',1;
    DECLARE @leidas BIGINT, @cargadas BIGINT;

    -- customers: limpieza, validación y deduplicación por clave de negocio.
    RAISERROR(N'Plata: procesando customers...',10,1) WITH NOWAIT;
    SELECT p.*,r.motivo,b.customer_id AS raw_customer_id, b.customer_unique_id AS raw_customer_unique_id, b.customer_zip_code_prefix AS raw_customer_zip_code_prefix, b.customer_city AS raw_customer_city, b.customer_state AS raw_customer_state,
           ROW_NUMBER() OVER(PARTITION BY p.customer_id
              ORDER BY CASE WHEN r.motivo IS NULL THEN 0 ELSE 1 END,
                       b.customer_id COLLATE Latin1_General_100_BIN2,
                       b.customer_unique_id COLLATE Latin1_General_100_BIN2,
                       b.customer_zip_code_prefix COLLATE Latin1_General_100_BIN2,
                       b.customer_city COLLATE Latin1_General_100_BIN2,
                       b.customer_state COLLATE Latin1_General_100_BIN2) AS orden
    INTO #customers
    FROM bronze.customers_raw b
    CROSS APPLY (SELECT NULLIF(LTRIM(RTRIM(b.customer_id)),N'') AS customer_id,
                 NULLIF(LTRIM(RTRIM(b.customer_unique_id)),N'') AS customer_unique_id,
                 NULLIF(LTRIM(RTRIM(b.customer_zip_code_prefix)),N'') AS customer_zip_code_prefix,
                 NULLIF(LTRIM(RTRIM(b.customer_city)),N'') AS customer_city,
                 NULLIF(LTRIM(RTRIM(b.customer_state)),N'') AS customer_state) v
    CROSS APPLY (SELECT v.customer_id AS customer_id,
                 v.customer_unique_id AS customer_unique_id,
                 v.customer_zip_code_prefix AS customer_zip_code_prefix,
                 v.customer_city AS customer_city,
                 UPPER(v.customer_state) AS customer_state) p
    CROSS APPLY (SELECT CASE
        WHEN v.customer_id IS NULL THEN N'Campo obligatorio vacío: customer_id'
        WHEN v.customer_id IS NOT NULL AND (LEN(v.customer_id)<>32 OR v.customer_id COLLATE Latin1_General_100_BIN2 LIKE '%[^0-9A-Fa-f]%') THEN N'Identificador inválido: customer_id'
        WHEN v.customer_unique_id IS NULL THEN N'Campo obligatorio vacío: customer_unique_id'
        WHEN v.customer_unique_id IS NOT NULL AND (LEN(v.customer_unique_id)<>32 OR v.customer_unique_id COLLATE Latin1_General_100_BIN2 LIKE '%[^0-9A-Fa-f]%') THEN N'Identificador inválido: customer_unique_id'
        WHEN LEN(v.customer_zip_code_prefix)>10 THEN N'Longitud inválida: customer_zip_code_prefix'
        WHEN LEN(v.customer_city)>100 THEN N'Longitud inválida: customer_city'
        WHEN LEN(v.customer_state)>2 THEN N'Longitud inválida: customer_state'
        END AS motivo) r
    OPTION (MAXDOP 1);
    INSERT etl.incidencias(ejecucion_id,tabla,tipo,clave,motivo,fila_original)
    SELECT @ejecucion_id,N'customers',N'Rechazo',LEFT(CONVERT(NVARCHAR(255),customer_id),255),
           COALESCE(motivo,N'Clave de negocio duplicada'),
           (SELECT raw_customer_id AS [customer_id], raw_customer_unique_id AS [customer_unique_id], raw_customer_zip_code_prefix AS [customer_zip_code_prefix], raw_customer_city AS [customer_city], raw_customer_state AS [customer_state] FOR JSON PATH, INCLUDE_NULL_VALUES, WITHOUT_ARRAY_WRAPPER)
    FROM #customers WHERE motivo IS NOT NULL OR orden>1;
    DELETE FROM silver.customers;
    INSERT silver.customers (customer_id,customer_unique_id,customer_zip_code_prefix,customer_city,customer_state)
    SELECT customer_id,customer_unique_id,customer_zip_code_prefix,customer_city,customer_state FROM #customers WHERE motivo IS NULL AND orden=1;
    SET @cargadas=@@ROWCOUNT;
    SELECT @leidas=COUNT_BIG(*) FROM #customers;
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas,rechazadas)
    VALUES(@ejecucion_id,'silver','customers',@leidas,@cargadas,@leidas-@cargadas);
    DROP TABLE #customers;

    -- products: limpieza, validación y deduplicación por clave de negocio.
    RAISERROR(N'Plata: procesando products...',10,1) WITH NOWAIT;
    SELECT p.*,r.motivo,b.product_id AS raw_product_id, b.product_category_name AS raw_product_category_name, b.product_name_lenght AS raw_product_name_lenght, b.product_description_lenght AS raw_product_description_lenght, b.product_photos_qty AS raw_product_photos_qty, b.product_weight_g AS raw_product_weight_g, b.product_length_cm AS raw_product_length_cm, b.product_height_cm AS raw_product_height_cm, b.product_width_cm AS raw_product_width_cm,
           ROW_NUMBER() OVER(PARTITION BY p.product_id
              ORDER BY CASE WHEN r.motivo IS NULL THEN 0 ELSE 1 END,
                       b.product_id COLLATE Latin1_General_100_BIN2,
                       b.product_category_name COLLATE Latin1_General_100_BIN2,
                       b.product_name_lenght COLLATE Latin1_General_100_BIN2,
                       b.product_description_lenght COLLATE Latin1_General_100_BIN2,
                       b.product_photos_qty COLLATE Latin1_General_100_BIN2,
                       b.product_weight_g COLLATE Latin1_General_100_BIN2,
                       b.product_length_cm COLLATE Latin1_General_100_BIN2,
                       b.product_height_cm COLLATE Latin1_General_100_BIN2,
                       b.product_width_cm COLLATE Latin1_General_100_BIN2) AS orden
    INTO #products
    FROM bronze.products_raw b
    CROSS APPLY (SELECT NULLIF(LTRIM(RTRIM(b.product_id)),N'') AS product_id,
                 NULLIF(LTRIM(RTRIM(b.product_category_name)),N'') AS product_category_name,
                 NULLIF(LTRIM(RTRIM(b.product_name_lenght)),N'') AS product_name_lenght,
                 NULLIF(LTRIM(RTRIM(b.product_description_lenght)),N'') AS product_description_lenght,
                 NULLIF(LTRIM(RTRIM(b.product_photos_qty)),N'') AS product_photos_qty,
                 NULLIF(LTRIM(RTRIM(b.product_weight_g)),N'') AS product_weight_g,
                 NULLIF(LTRIM(RTRIM(b.product_length_cm)),N'') AS product_length_cm,
                 NULLIF(LTRIM(RTRIM(b.product_height_cm)),N'') AS product_height_cm,
                 NULLIF(LTRIM(RTRIM(b.product_width_cm)),N'') AS product_width_cm) v
    CROSS APPLY (SELECT v.product_id AS product_id,
                 v.product_category_name AS product_category_name,
                 TRY_CONVERT(INT,v.product_name_lenght) AS product_name_length,
                 TRY_CONVERT(INT,v.product_description_lenght) AS product_description_length,
                 TRY_CONVERT(INT,v.product_photos_qty) AS product_photos_qty,
                 TRY_CONVERT(DECIMAL(10,2),v.product_weight_g) AS product_weight_g,
                 TRY_CONVERT(DECIMAL(10,2),v.product_length_cm) AS product_length_cm,
                 TRY_CONVERT(DECIMAL(10,2),v.product_height_cm) AS product_height_cm,
                 TRY_CONVERT(DECIMAL(10,2),v.product_width_cm) AS product_width_cm) p
    CROSS APPLY (SELECT CASE
        WHEN v.product_id IS NULL THEN N'Campo obligatorio vacío: product_id'
        WHEN v.product_id IS NOT NULL AND (LEN(v.product_id)<>32 OR v.product_id COLLATE Latin1_General_100_BIN2 LIKE '%[^0-9A-Fa-f]%') THEN N'Identificador inválido: product_id'
        WHEN LEN(v.product_category_name)>100 THEN N'Longitud inválida: product_category_name'
        WHEN v.product_name_lenght IS NOT NULL AND p.product_name_length IS NULL THEN N'Valor inválido: product_name_lenght'
        WHEN p.product_name_length < 0 THEN N'Valor fuera de rango: product_name_lenght'
        WHEN v.product_description_lenght IS NOT NULL AND p.product_description_length IS NULL THEN N'Valor inválido: product_description_lenght'
        WHEN p.product_description_length < 0 THEN N'Valor fuera de rango: product_description_lenght'
        WHEN v.product_photos_qty IS NOT NULL AND p.product_photos_qty IS NULL THEN N'Valor inválido: product_photos_qty'
        WHEN p.product_photos_qty < 0 THEN N'Valor fuera de rango: product_photos_qty'
        WHEN v.product_weight_g IS NOT NULL AND p.product_weight_g IS NULL THEN N'Valor inválido: product_weight_g'
        WHEN p.product_weight_g < 0 THEN N'Valor fuera de rango: product_weight_g'
        WHEN v.product_length_cm IS NOT NULL AND p.product_length_cm IS NULL THEN N'Valor inválido: product_length_cm'
        WHEN p.product_length_cm < 0 THEN N'Valor fuera de rango: product_length_cm'
        WHEN v.product_height_cm IS NOT NULL AND p.product_height_cm IS NULL THEN N'Valor inválido: product_height_cm'
        WHEN p.product_height_cm < 0 THEN N'Valor fuera de rango: product_height_cm'
        WHEN v.product_width_cm IS NOT NULL AND p.product_width_cm IS NULL THEN N'Valor inválido: product_width_cm'
        WHEN p.product_width_cm < 0 THEN N'Valor fuera de rango: product_width_cm'
        END AS motivo) r
    OPTION (MAXDOP 1);
    INSERT etl.incidencias(ejecucion_id,tabla,tipo,clave,motivo,fila_original)
    SELECT @ejecucion_id,N'products',N'Rechazo',LEFT(CONVERT(NVARCHAR(255),product_id),255),
           COALESCE(motivo,N'Clave de negocio duplicada'),
           (SELECT raw_product_id AS [product_id], raw_product_category_name AS [product_category_name], raw_product_name_lenght AS [product_name_lenght], raw_product_description_lenght AS [product_description_lenght], raw_product_photos_qty AS [product_photos_qty], raw_product_weight_g AS [product_weight_g], raw_product_length_cm AS [product_length_cm], raw_product_height_cm AS [product_height_cm], raw_product_width_cm AS [product_width_cm] FOR JSON PATH, INCLUDE_NULL_VALUES, WITHOUT_ARRAY_WRAPPER)
    FROM #products WHERE motivo IS NOT NULL OR orden>1;
    DELETE FROM silver.products;
    INSERT silver.products (product_id,product_category_name,product_name_length,product_description_length,product_photos_qty,product_weight_g,product_length_cm,product_height_cm,product_width_cm)
    SELECT product_id,product_category_name,product_name_length,product_description_length,product_photos_qty,product_weight_g,product_length_cm,product_height_cm,product_width_cm FROM #products WHERE motivo IS NULL AND orden=1;
    SET @cargadas=@@ROWCOUNT;
    SELECT @leidas=COUNT_BIG(*) FROM #products;
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas,rechazadas)
    VALUES(@ejecucion_id,'silver','products',@leidas,@cargadas,@leidas-@cargadas);
    DROP TABLE #products;

    -- sellers: limpieza, validación y deduplicación por clave de negocio.
    RAISERROR(N'Plata: procesando sellers...',10,1) WITH NOWAIT;
    SELECT p.*,r.motivo,b.seller_id AS raw_seller_id, b.seller_zip_code_prefix AS raw_seller_zip_code_prefix, b.seller_city AS raw_seller_city, b.seller_state AS raw_seller_state,
           ROW_NUMBER() OVER(PARTITION BY p.seller_id
              ORDER BY CASE WHEN r.motivo IS NULL THEN 0 ELSE 1 END,
                       b.seller_id COLLATE Latin1_General_100_BIN2,
                       b.seller_zip_code_prefix COLLATE Latin1_General_100_BIN2,
                       b.seller_city COLLATE Latin1_General_100_BIN2,
                       b.seller_state COLLATE Latin1_General_100_BIN2) AS orden
    INTO #sellers
    FROM bronze.sellers_raw b
    CROSS APPLY (SELECT NULLIF(LTRIM(RTRIM(b.seller_id)),N'') AS seller_id,
                 NULLIF(LTRIM(RTRIM(b.seller_zip_code_prefix)),N'') AS seller_zip_code_prefix,
                 NULLIF(LTRIM(RTRIM(b.seller_city)),N'') AS seller_city,
                 NULLIF(LTRIM(RTRIM(b.seller_state)),N'') AS seller_state) v
    CROSS APPLY (SELECT v.seller_id AS seller_id,
                 v.seller_zip_code_prefix AS seller_zip_code_prefix,
                 v.seller_city AS seller_city,
                 UPPER(v.seller_state) AS seller_state) p
    CROSS APPLY (SELECT CASE
        WHEN v.seller_id IS NULL THEN N'Campo obligatorio vacío: seller_id'
        WHEN v.seller_id IS NOT NULL AND (LEN(v.seller_id)<>32 OR v.seller_id COLLATE Latin1_General_100_BIN2 LIKE '%[^0-9A-Fa-f]%') THEN N'Identificador inválido: seller_id'
        WHEN LEN(v.seller_zip_code_prefix)>10 THEN N'Longitud inválida: seller_zip_code_prefix'
        WHEN LEN(v.seller_city)>100 THEN N'Longitud inválida: seller_city'
        WHEN LEN(v.seller_state)>2 THEN N'Longitud inválida: seller_state'
        END AS motivo) r
    OPTION (MAXDOP 1);
    INSERT etl.incidencias(ejecucion_id,tabla,tipo,clave,motivo,fila_original)
    SELECT @ejecucion_id,N'sellers',N'Rechazo',LEFT(CONVERT(NVARCHAR(255),seller_id),255),
           COALESCE(motivo,N'Clave de negocio duplicada'),
           (SELECT raw_seller_id AS [seller_id], raw_seller_zip_code_prefix AS [seller_zip_code_prefix], raw_seller_city AS [seller_city], raw_seller_state AS [seller_state] FOR JSON PATH, INCLUDE_NULL_VALUES, WITHOUT_ARRAY_WRAPPER)
    FROM #sellers WHERE motivo IS NOT NULL OR orden>1;
    DELETE FROM silver.sellers;
    INSERT silver.sellers (seller_id,seller_zip_code_prefix,seller_city,seller_state)
    SELECT seller_id,seller_zip_code_prefix,seller_city,seller_state FROM #sellers WHERE motivo IS NULL AND orden=1;
    SET @cargadas=@@ROWCOUNT;
    SELECT @leidas=COUNT_BIG(*) FROM #sellers;
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas,rechazadas)
    VALUES(@ejecucion_id,'silver','sellers',@leidas,@cargadas,@leidas-@cargadas);
    DROP TABLE #sellers;

    -- product_category_translation: limpieza, validación y deduplicación por clave de negocio.
    RAISERROR(N'Plata: procesando product_category_translation...',10,1) WITH NOWAIT;
    SELECT p.*,r.motivo,b.product_category_name AS raw_product_category_name, b.product_category_name_english AS raw_product_category_name_english,
           ROW_NUMBER() OVER(PARTITION BY p.product_category_name
              ORDER BY CASE WHEN r.motivo IS NULL THEN 0 ELSE 1 END,
                       b.product_category_name COLLATE Latin1_General_100_BIN2,
                       b.product_category_name_english COLLATE Latin1_General_100_BIN2) AS orden
    INTO #product_category_translation
    FROM bronze.product_category_translation_raw b
    CROSS APPLY (SELECT NULLIF(LTRIM(RTRIM(b.product_category_name)),N'') AS product_category_name,
                 NULLIF(LTRIM(RTRIM(b.product_category_name_english)),N'') AS product_category_name_english) v
    CROSS APPLY (SELECT v.product_category_name AS product_category_name,
                 v.product_category_name_english AS product_category_name_english) p
    CROSS APPLY (SELECT CASE
        WHEN v.product_category_name IS NULL THEN N'Campo obligatorio vacío: product_category_name'
        WHEN LEN(v.product_category_name)>100 THEN N'Longitud inválida: product_category_name'
        WHEN v.product_category_name_english IS NULL THEN N'Campo obligatorio vacío: product_category_name_english'
        WHEN LEN(v.product_category_name_english)>100 THEN N'Longitud inválida: product_category_name_english'
        END AS motivo) r
    OPTION (MAXDOP 1);
    INSERT etl.incidencias(ejecucion_id,tabla,tipo,clave,motivo,fila_original)
    SELECT @ejecucion_id,N'product_category_translation',N'Rechazo',LEFT(CONVERT(NVARCHAR(255),product_category_name),255),
           COALESCE(motivo,N'Clave de negocio duplicada'),
           (SELECT raw_product_category_name AS [product_category_name], raw_product_category_name_english AS [product_category_name_english] FOR JSON PATH, INCLUDE_NULL_VALUES, WITHOUT_ARRAY_WRAPPER)
    FROM #product_category_translation WHERE motivo IS NOT NULL OR orden>1;
    DELETE FROM silver.product_category_translation;
    INSERT silver.product_category_translation (product_category_name,product_category_name_english)
    SELECT product_category_name,product_category_name_english FROM #product_category_translation WHERE motivo IS NULL AND orden=1;
    SET @cargadas=@@ROWCOUNT;
    SELECT @leidas=COUNT_BIG(*) FROM #product_category_translation;
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas,rechazadas)
    VALUES(@ejecucion_id,'silver','product_category_translation',@leidas,@cargadas,@leidas-@cargadas);
    DROP TABLE #product_category_translation;

    -- ibge_states: limpieza, validación y deduplicación por clave de negocio.
    RAISERROR(N'Plata: procesando ibge_states...',10,1) WITH NOWAIT;
    SELECT p.*,r.motivo,b.id AS raw_id, b.sigla AS raw_sigla, b.nome AS raw_nome, b.regiao_id AS raw_regiao_id, b.regiao_sigla AS raw_regiao_sigla, b.regiao_nome AS raw_regiao_nome,
           ROW_NUMBER() OVER(PARTITION BY p.state_id
              ORDER BY CASE WHEN r.motivo IS NULL THEN 0 ELSE 1 END,
                       b.id COLLATE Latin1_General_100_BIN2,
                       b.sigla COLLATE Latin1_General_100_BIN2,
                       b.nome COLLATE Latin1_General_100_BIN2,
                       b.regiao_id COLLATE Latin1_General_100_BIN2,
                       b.regiao_sigla COLLATE Latin1_General_100_BIN2,
                       b.regiao_nome COLLATE Latin1_General_100_BIN2) AS orden
    INTO #ibge_states
    FROM bronze.ibge_states_raw b
    CROSS APPLY (SELECT NULLIF(LTRIM(RTRIM(b.id)),N'') AS id,
                 NULLIF(LTRIM(RTRIM(b.sigla)),N'') AS sigla,
                 NULLIF(LTRIM(RTRIM(b.nome)),N'') AS nome,
                 NULLIF(LTRIM(RTRIM(b.regiao_id)),N'') AS regiao_id,
                 NULLIF(LTRIM(RTRIM(b.regiao_sigla)),N'') AS regiao_sigla,
                 NULLIF(LTRIM(RTRIM(b.regiao_nome)),N'') AS regiao_nome) v
    CROSS APPLY (SELECT TRY_CONVERT(INT,v.id) AS state_id,
                 UPPER(v.sigla) AS state_abbrev,
                 v.nome AS state_name,
                 TRY_CONVERT(INT,v.regiao_id) AS region_id,
                 UPPER(v.regiao_sigla) AS region_abbrev,
                 v.regiao_nome AS region_name) p
    CROSS APPLY (SELECT CASE
        WHEN v.id IS NULL THEN N'Campo obligatorio vacío: id'
        WHEN v.id IS NOT NULL AND p.state_id IS NULL THEN N'Valor inválido: id'
        WHEN p.state_id <= 0 THEN N'Valor fuera de rango: id'
        WHEN v.sigla IS NULL THEN N'Campo obligatorio vacío: sigla'
        WHEN LEN(v.sigla)>2 THEN N'Longitud inválida: sigla'
        WHEN v.nome IS NULL THEN N'Campo obligatorio vacío: nome'
        WHEN LEN(v.nome)>100 THEN N'Longitud inválida: nome'
        WHEN v.regiao_id IS NULL THEN N'Campo obligatorio vacío: regiao_id'
        WHEN v.regiao_id IS NOT NULL AND p.region_id IS NULL THEN N'Valor inválido: regiao_id'
        WHEN p.region_id <= 0 THEN N'Valor fuera de rango: regiao_id'
        WHEN v.regiao_sigla IS NULL THEN N'Campo obligatorio vacío: regiao_sigla'
        WHEN LEN(v.regiao_sigla)>2 THEN N'Longitud inválida: regiao_sigla'
        WHEN v.regiao_nome IS NULL THEN N'Campo obligatorio vacío: regiao_nome'
        WHEN LEN(v.regiao_nome)>100 THEN N'Longitud inválida: regiao_nome'
        END AS motivo) r
    OPTION (MAXDOP 1);
    UPDATE a SET motivo=N'Sigla de estado duplicada'
    FROM #ibge_states a
    WHERE a.motivo IS NULL AND a.orden=1 AND EXISTS (
        SELECT 1 FROM #ibge_states b WHERE b.motivo IS NULL AND b.orden=1
        AND b.state_abbrev=a.state_abbrev AND b.state_id<a.state_id);
    INSERT etl.incidencias(ejecucion_id,tabla,tipo,clave,motivo,fila_original)
    SELECT @ejecucion_id,N'ibge_states',N'Rechazo',LEFT(CONVERT(NVARCHAR(255),state_id),255),
           COALESCE(motivo,N'Clave de negocio duplicada'),
           (SELECT raw_id AS [id], raw_sigla AS [sigla], raw_nome AS [nome], raw_regiao_id AS [regiao_id], raw_regiao_sigla AS [regiao_sigla], raw_regiao_nome AS [regiao_nome] FOR JSON PATH, INCLUDE_NULL_VALUES, WITHOUT_ARRAY_WRAPPER)
    FROM #ibge_states WHERE motivo IS NOT NULL OR orden>1;
    DELETE FROM silver.ibge_states;
    INSERT silver.ibge_states (state_id,state_abbrev,state_name,region_id,region_abbrev,region_name)
    SELECT state_id,state_abbrev,state_name,region_id,region_abbrev,region_name FROM #ibge_states WHERE motivo IS NULL AND orden=1;
    SET @cargadas=@@ROWCOUNT;
    SELECT @leidas=COUNT_BIG(*) FROM #ibge_states;
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas,rechazadas)
    VALUES(@ejecucion_id,'silver','ibge_states',@leidas,@cargadas,@leidas-@cargadas);
    DROP TABLE #ibge_states;

    -- orders: limpieza, validación y deduplicación por clave de negocio.
    RAISERROR(N'Plata: procesando orders...',10,1) WITH NOWAIT;
    SELECT p.*,r.motivo,b.order_id AS raw_order_id, b.customer_id AS raw_customer_id, b.order_status AS raw_order_status, b.order_purchase_timestamp AS raw_order_purchase_timestamp, b.order_approved_at AS raw_order_approved_at, b.order_delivered_carrier_date AS raw_order_delivered_carrier_date, b.order_delivered_customer_date AS raw_order_delivered_customer_date, b.order_estimated_delivery_date AS raw_order_estimated_delivery_date,
           ROW_NUMBER() OVER(PARTITION BY p.order_id
              ORDER BY CASE WHEN r.motivo IS NULL THEN 0 ELSE 1 END,
                       b.order_id COLLATE Latin1_General_100_BIN2,
                       b.customer_id COLLATE Latin1_General_100_BIN2,
                       b.order_status COLLATE Latin1_General_100_BIN2,
                       b.order_purchase_timestamp COLLATE Latin1_General_100_BIN2,
                       b.order_approved_at COLLATE Latin1_General_100_BIN2,
                       b.order_delivered_carrier_date COLLATE Latin1_General_100_BIN2,
                       b.order_delivered_customer_date COLLATE Latin1_General_100_BIN2,
                       b.order_estimated_delivery_date COLLATE Latin1_General_100_BIN2) AS orden
    INTO #orders
    FROM bronze.orders_raw b
    CROSS APPLY (SELECT NULLIF(LTRIM(RTRIM(b.order_id)),N'') AS order_id,
                 NULLIF(LTRIM(RTRIM(b.customer_id)),N'') AS customer_id,
                 NULLIF(LTRIM(RTRIM(b.order_status)),N'') AS order_status,
                 NULLIF(LTRIM(RTRIM(b.order_purchase_timestamp)),N'') AS order_purchase_timestamp,
                 NULLIF(LTRIM(RTRIM(b.order_approved_at)),N'') AS order_approved_at,
                 NULLIF(LTRIM(RTRIM(b.order_delivered_carrier_date)),N'') AS order_delivered_carrier_date,
                 NULLIF(LTRIM(RTRIM(b.order_delivered_customer_date)),N'') AS order_delivered_customer_date,
                 NULLIF(LTRIM(RTRIM(b.order_estimated_delivery_date)),N'') AS order_estimated_delivery_date) v
    CROSS APPLY (SELECT v.order_id AS order_id,
                 v.customer_id AS customer_id,
                 v.order_status AS order_status,
                 TRY_CONVERT(DATETIME2(0),v.order_purchase_timestamp,120) AS order_purchase_timestamp,
                 TRY_CONVERT(DATETIME2(0),v.order_approved_at,120) AS order_approved_at,
                 TRY_CONVERT(DATETIME2(0),v.order_delivered_carrier_date,120) AS order_delivered_carrier_date,
                 TRY_CONVERT(DATETIME2(0),v.order_delivered_customer_date,120) AS order_delivered_customer_date,
                 TRY_CONVERT(DATETIME2(0),v.order_estimated_delivery_date,120) AS order_estimated_delivery_date) p
    CROSS APPLY (SELECT CASE
        WHEN v.order_id IS NULL THEN N'Campo obligatorio vacío: order_id'
        WHEN v.order_id IS NOT NULL AND (LEN(v.order_id)<>32 OR v.order_id COLLATE Latin1_General_100_BIN2 LIKE '%[^0-9A-Fa-f]%') THEN N'Identificador inválido: order_id'
        WHEN v.customer_id IS NULL THEN N'Campo obligatorio vacío: customer_id'
        WHEN v.customer_id IS NOT NULL AND (LEN(v.customer_id)<>32 OR v.customer_id COLLATE Latin1_General_100_BIN2 LIKE '%[^0-9A-Fa-f]%') THEN N'Identificador inválido: customer_id'
        WHEN v.order_status IS NULL THEN N'Campo obligatorio vacío: order_status'
        WHEN LEN(v.order_status)>30 THEN N'Longitud inválida: order_status'
        WHEN v.order_purchase_timestamp IS NULL THEN N'Campo obligatorio vacío: order_purchase_timestamp'
        WHEN v.order_purchase_timestamp IS NOT NULL AND p.order_purchase_timestamp IS NULL THEN N'Valor inválido: order_purchase_timestamp'
        WHEN v.order_approved_at IS NOT NULL AND p.order_approved_at IS NULL THEN N'Valor inválido: order_approved_at'
        WHEN v.order_delivered_carrier_date IS NOT NULL AND p.order_delivered_carrier_date IS NULL THEN N'Valor inválido: order_delivered_carrier_date'
        WHEN v.order_delivered_customer_date IS NOT NULL AND p.order_delivered_customer_date IS NULL THEN N'Valor inválido: order_delivered_customer_date'
        WHEN v.order_estimated_delivery_date IS NOT NULL AND p.order_estimated_delivery_date IS NULL THEN N'Valor inválido: order_estimated_delivery_date'
        END AS motivo) r
    OPTION (MAXDOP 1);
    INSERT etl.incidencias(ejecucion_id,tabla,tipo,clave,motivo,fila_original)
    SELECT @ejecucion_id,N'orders',N'Rechazo',LEFT(CONVERT(NVARCHAR(255),order_id),255),
           COALESCE(motivo,N'Clave de negocio duplicada'),
           (SELECT raw_order_id AS [order_id], raw_customer_id AS [customer_id], raw_order_status AS [order_status], raw_order_purchase_timestamp AS [order_purchase_timestamp], raw_order_approved_at AS [order_approved_at], raw_order_delivered_carrier_date AS [order_delivered_carrier_date], raw_order_delivered_customer_date AS [order_delivered_customer_date], raw_order_estimated_delivery_date AS [order_estimated_delivery_date] FOR JSON PATH, INCLUDE_NULL_VALUES, WITHOUT_ARRAY_WRAPPER)
    FROM #orders WHERE motivo IS NOT NULL OR orden>1;
    DELETE FROM silver.orders;
    INSERT silver.orders (order_id,customer_id,order_status,order_purchase_timestamp,order_approved_at,order_delivered_carrier_date,order_delivered_customer_date,order_estimated_delivery_date)
    SELECT order_id,customer_id,order_status,order_purchase_timestamp,order_approved_at,order_delivered_carrier_date,order_delivered_customer_date,order_estimated_delivery_date FROM #orders WHERE motivo IS NULL AND orden=1;
    SET @cargadas=@@ROWCOUNT;
    SELECT @leidas=COUNT_BIG(*) FROM #orders;
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas,rechazadas)
    VALUES(@ejecucion_id,'silver','orders',@leidas,@cargadas,@leidas-@cargadas);
    DROP TABLE #orders;

    -- order_items: limpieza, validación y deduplicación por clave de negocio.
    RAISERROR(N'Plata: procesando order_items...',10,1) WITH NOWAIT;
    SELECT p.*,r.motivo,b.order_id AS raw_order_id, b.order_item_id AS raw_order_item_id, b.product_id AS raw_product_id, b.seller_id AS raw_seller_id, b.shipping_limit_date AS raw_shipping_limit_date, b.price AS raw_price, b.freight_value AS raw_freight_value,
           ROW_NUMBER() OVER(PARTITION BY p.order_id,p.order_item_id
              ORDER BY CASE WHEN r.motivo IS NULL THEN 0 ELSE 1 END,
                       b.order_id COLLATE Latin1_General_100_BIN2,
                       b.order_item_id COLLATE Latin1_General_100_BIN2,
                       b.product_id COLLATE Latin1_General_100_BIN2,
                       b.seller_id COLLATE Latin1_General_100_BIN2,
                       b.shipping_limit_date COLLATE Latin1_General_100_BIN2,
                       b.price COLLATE Latin1_General_100_BIN2,
                       b.freight_value COLLATE Latin1_General_100_BIN2) AS orden
    INTO #order_items
    FROM bronze.order_items_raw b
    CROSS APPLY (SELECT NULLIF(LTRIM(RTRIM(b.order_id)),N'') AS order_id,
                 NULLIF(LTRIM(RTRIM(b.order_item_id)),N'') AS order_item_id,
                 NULLIF(LTRIM(RTRIM(b.product_id)),N'') AS product_id,
                 NULLIF(LTRIM(RTRIM(b.seller_id)),N'') AS seller_id,
                 NULLIF(LTRIM(RTRIM(b.shipping_limit_date)),N'') AS shipping_limit_date,
                 NULLIF(LTRIM(RTRIM(b.price)),N'') AS price,
                 NULLIF(LTRIM(RTRIM(b.freight_value)),N'') AS freight_value) v
    CROSS APPLY (SELECT v.order_id AS order_id,
                 TRY_CONVERT(INT,v.order_item_id) AS order_item_id,
                 v.product_id AS product_id,
                 v.seller_id AS seller_id,
                 TRY_CONVERT(DATETIME2(0),v.shipping_limit_date,120) AS shipping_limit_date,
                 TRY_CONVERT(DECIMAL(10,2),v.price) AS price,
                 TRY_CONVERT(DECIMAL(10,2),v.freight_value) AS freight_value) p
    LEFT JOIN silver.orders o ON o.order_id=p.order_id
    LEFT JOIN silver.products pr ON pr.product_id=p.product_id
    LEFT JOIN silver.sellers se ON se.seller_id=p.seller_id
    CROSS APPLY (SELECT CASE
        WHEN v.order_id IS NULL THEN N'Campo obligatorio vacío: order_id'
        WHEN v.order_id IS NOT NULL AND (LEN(v.order_id)<>32 OR v.order_id COLLATE Latin1_General_100_BIN2 LIKE '%[^0-9A-Fa-f]%') THEN N'Identificador inválido: order_id'
        WHEN v.order_item_id IS NULL THEN N'Campo obligatorio vacío: order_item_id'
        WHEN v.order_item_id IS NOT NULL AND p.order_item_id IS NULL THEN N'Valor inválido: order_item_id'
        WHEN p.order_item_id <= 0 THEN N'Valor fuera de rango: order_item_id'
        WHEN v.product_id IS NULL THEN N'Campo obligatorio vacío: product_id'
        WHEN v.product_id IS NOT NULL AND (LEN(v.product_id)<>32 OR v.product_id COLLATE Latin1_General_100_BIN2 LIKE '%[^0-9A-Fa-f]%') THEN N'Identificador inválido: product_id'
        WHEN v.seller_id IS NULL THEN N'Campo obligatorio vacío: seller_id'
        WHEN v.seller_id IS NOT NULL AND (LEN(v.seller_id)<>32 OR v.seller_id COLLATE Latin1_General_100_BIN2 LIKE '%[^0-9A-Fa-f]%') THEN N'Identificador inválido: seller_id'
        WHEN v.shipping_limit_date IS NOT NULL AND p.shipping_limit_date IS NULL THEN N'Valor inválido: shipping_limit_date'
        WHEN v.price IS NULL THEN N'Campo obligatorio vacío: price'
        WHEN v.price IS NOT NULL AND p.price IS NULL THEN N'Valor inválido: price'
        WHEN p.price <= 0 THEN N'Valor fuera de rango: price'
        WHEN v.freight_value IS NULL THEN N'Campo obligatorio vacío: freight_value'
        WHEN v.freight_value IS NOT NULL AND p.freight_value IS NULL THEN N'Valor inválido: freight_value'
        WHEN p.freight_value < 0 THEN N'Valor fuera de rango: freight_value'
        WHEN o.order_id IS NULL THEN N'Pedido no encontrado en Plata'
        WHEN pr.product_id IS NULL THEN N'Producto no encontrado en Plata'
        WHEN se.seller_id IS NULL THEN N'Vendedor no encontrado en Plata'
        END AS motivo) r
    OPTION (MAXDOP 1);
    INSERT etl.incidencias(ejecucion_id,tabla,tipo,clave,motivo,fila_original)
    SELECT @ejecucion_id,N'order_items',N'Rechazo',LEFT(CONCAT(order_id,N'/',order_item_id),255),
           COALESCE(motivo,N'Clave de negocio duplicada'),
           (SELECT raw_order_id AS [order_id], raw_order_item_id AS [order_item_id], raw_product_id AS [product_id], raw_seller_id AS [seller_id], raw_shipping_limit_date AS [shipping_limit_date], raw_price AS [price], raw_freight_value AS [freight_value] FOR JSON PATH, INCLUDE_NULL_VALUES, WITHOUT_ARRAY_WRAPPER)
    FROM #order_items WHERE motivo IS NOT NULL OR orden>1;
    DELETE FROM silver.order_items;
    INSERT silver.order_items (order_id,order_item_id,product_id,seller_id,shipping_limit_date,price,freight_value)
    SELECT order_id,order_item_id,product_id,seller_id,shipping_limit_date,price,freight_value FROM #order_items WHERE motivo IS NULL AND orden=1;
    SET @cargadas=@@ROWCOUNT;
    SELECT @leidas=COUNT_BIG(*) FROM #order_items;
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas,rechazadas)
    VALUES(@ejecucion_id,'silver','order_items',@leidas,@cargadas,@leidas-@cargadas);
    DROP TABLE #order_items;

    -- Guarda los importes de Plata en la misma ejecución, también cuando
    -- se carga manualmente por etapas con un ID diferente para Oro.
    UPDATE etl.control_carga
    SET precio=(SELECT SUM(CONVERT(DECIMAL(19,2),price)) FROM silver.order_items),
        flete=(SELECT SUM(CONVERT(DECIMAL(19,2),freight_value)) FROM silver.order_items)
    WHERE ejecucion_id=@ejecucion_id AND capa='silver' AND tabla='order_items';

    -- Avisos: se conservan las filas y se documenta su limitación.
    INSERT etl.incidencias(ejecucion_id,tabla,tipo,clave,motivo)
    SELECT @ejecucion_id,'products','Aviso',product_id,N'Producto sin categoría'
    FROM silver.products WHERE product_category_name IS NULL
    UNION ALL
    SELECT @ejecucion_id,'products','Aviso',p.product_id,N'Categoría sin traducción'
    FROM silver.products p WHERE p.product_category_name IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM silver.product_category_translation t WHERE t.product_category_name=p.product_category_name)
    UNION ALL
    SELECT @ejecucion_id,'products','Aviso',product_id,N'Peso cero'
    FROM silver.products WHERE product_weight_g=0
    UNION ALL
    SELECT @ejecucion_id,'orders','Aviso',order_id,N'Entregado sin fecha real'
    FROM silver.orders WHERE order_status=N'delivered' AND order_delivered_customer_date IS NULL
    UNION ALL
    SELECT @ejecucion_id,'orders','Aviso',order_id,N'Fecha de aprobación anterior a la compra'
    FROM silver.orders WHERE order_approved_at<order_purchase_timestamp
    UNION ALL
    SELECT @ejecucion_id,'orders','Aviso',order_id,N'Entrega al cliente anterior a la compra'
    FROM silver.orders WHERE order_delivered_customer_date<order_purchase_timestamp
    UNION ALL
    SELECT @ejecucion_id,'orders','Aviso',order_id,N'Fecha prometida anterior a la compra'
    FROM silver.orders WHERE order_estimated_delivery_date<order_purchase_timestamp
    UNION ALL
    SELECT @ejecucion_id,'orders','Aviso',o.order_id,N'Pedido sin artículos'
    FROM silver.orders o WHERE NOT EXISTS(SELECT 1 FROM silver.order_items i WHERE i.order_id=o.order_id)
    -- Evita la espera paralela observada al registrar los avisos de calidad.
    OPTION (MAXDOP 1);
END;
GO
