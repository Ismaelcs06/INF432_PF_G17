-- INF432 G17: ejecutar todo en SSMS con F5, sin modo SQLCMD.
-- Indica la ruta absoluta de la carpeta raíz del proyecto entre las comillas.
DECLARE @RutaProyecto NVARCHAR(2000) = N'CAMBIAR_POR_LA_RUTA_COMPLETA_DEL_PROYECTO';

SET NOCOUNT ON;
IF @RutaProyecto = N'CAMBIAR_POR_LA_RUTA_COMPLETA_DEL_PROYECTO' OR NULLIF(LTRIM(RTRIM(@RutaProyecto)), N'') IS NULL
    THROW 50030, N'Indica primero la ruta completa del proyecto en @RutaProyecto.', 1;
IF DB_ID(N'OlistDW') IS NOT NULL
    THROW 50010, N'OlistDW ya existe. La instalacion inicial no modifica una base existente.', 1;
WHILE RIGHT(@RutaProyecto,1) IN (N'\',N'/') SET @RutaProyecto=LEFT(@RutaProyecto,LEN(@RutaProyecto)-1);
DECLARE @csv NVARCHAR(2000)=@RutaProyecto+N'\data\raw';
DECLARE @json NVARCHAR(2000)=@csv+N'\ibge_states.json';
DECLARE @paso NVARCHAR(MAX);

BEGIN TRY
    PRINT N'Creando OlistDW y sus estructuras...';
    EXEC(N'CREATE DATABASE [OlistDW]');

    -- Origen: sql/00_base_y_esquemas/00_base_y_esquemas.sql
    SET @paso=N'IF SCHEMA_ID(N''bronze'') IS NULL
    EXEC(N''CREATE SCHEMA [bronze] AUTHORIZATION [dbo];'');';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/00_base_y_esquemas/00_base_y_esquemas.sql
    SET @paso=N'IF SCHEMA_ID(N''silver'') IS NULL
    EXEC(N''CREATE SCHEMA [silver] AUTHORIZATION [dbo];'');';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/00_base_y_esquemas/00_base_y_esquemas.sql
    SET @paso=N'IF SCHEMA_ID(N''gold'') IS NULL
    EXEC(N''CREATE SCHEMA [gold] AUTHORIZATION [dbo];'');';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/00_base_y_esquemas/00_base_y_esquemas.sql
    SET @paso=N'IF SCHEMA_ID(N''etl'') IS NULL
    EXEC(N''CREATE SCHEMA [etl] AUTHORIZATION [dbo];'');';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/00_base_y_esquemas/00_base_y_esquemas.sql
    SET @paso=N'PRINT N''OlistDW y los esquemas bronze, silver, gold y etl están listos.'';';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/00_base_y_esquemas/01_control_etl.sql
    SET @paso=N'-- Una fila por intento. El estado ''ERROR'' se conserva aunque la carga se revierta.
IF OBJECT_ID(N''etl.ejecucion'', N''U'') IS NULL
CREATE TABLE etl.ejecucion (
    ejecucion_id BIGINT IDENTITY(1,1) PRIMARY KEY,
    inicio DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
    fin DATETIME2(0) NULL,
    estado VARCHAR(20) NOT NULL,
    etapa VARCHAR(20) NULL,
    mensaje NVARCHAR(2048) NULL
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/00_base_y_esquemas/01_control_etl.sql
    SET @paso=N'IF OBJECT_ID(N''etl.control_carga'', N''U'') IS NULL
CREATE TABLE etl.control_carga (
    ejecucion_id BIGINT NOT NULL REFERENCES etl.ejecucion(ejecucion_id),
    capa VARCHAR(10) NOT NULL,
    tabla SYSNAME NOT NULL,
    leidas BIGINT NOT NULL,
    cargadas BIGINT NOT NULL,
    rechazadas BIGINT NOT NULL DEFAULT 0,
    precio DECIMAL(19,2) NULL,
    flete DECIMAL(19,2) NULL,
    PRIMARY KEY(ejecucion_id,capa,tabla)
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/00_base_y_esquemas/01_control_etl.sql
    SET @paso=N'IF OBJECT_ID(N''etl.incidencias'', N''U'') IS NULL
CREATE TABLE etl.incidencias (
    incidencia_id BIGINT IDENTITY(1,1) PRIMARY KEY,
    ejecucion_id BIGINT NOT NULL REFERENCES etl.ejecucion(ejecucion_id),
    tabla SYSNAME NOT NULL,
    tipo VARCHAR(12) NOT NULL,
    clave NVARCHAR(255) NULL,
    motivo NVARCHAR(300) NOT NULL,
    fila_original NVARCHAR(MAX) NULL
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/01_bronze/01_bronze_estructura_cruda.sql
    SET @paso=N'CREATE TABLE bronze.orders_raw (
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
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/01_bronze/02_carga_para_el_JSON.sql
    SET @paso=N'-- Crear la tabla una vez. El procedimiento bronze.cargar_fuentes carga el JSON.
CREATE TABLE bronze.ibge_states_raw (
    id NVARCHAR(20),
    sigla NVARCHAR(10),
    nome NVARCHAR(100),
    regiao_id NVARCHAR(20),
    regiao_sigla NVARCHAR(10),
    regiao_nome NVARCHAR(100)
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/01_bronze/17_procedimiento_bronze.sql
    SET @paso=N'-- Conservar el documento JSON original de IBGE además de sus 27 registros expandidos.
IF OBJECT_ID(N''bronze.ibge_json'',N''U'') IS NULL
CREATE TABLE bronze.ibge_json (contenido NVARCHAR(MAX) NOT NULL CHECK (ISJSON(contenido)=1));';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/01_bronze/17_procedimiento_bronze.sql
    SET @paso=N'-- Instalar una sola vez en SSMS. Las rutas se indican al ejecutar el procedimiento.
-- SQL Server debe tener permiso de lectura sobre ambos archivos.
CREATE OR ALTER PROCEDURE bronze.cargar_fuentes
    @carpeta_csv NVARCHAR(2000),
    @archivo_json NVARCHAR(2000)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NULLIF(LTRIM(RTRIM(@carpeta_csv)), N'''') IS NULL
       OR NULLIF(LTRIM(RTRIM(@archivo_json)), N'''') IS NULL
        THROW 50001, N''Indica la carpeta de CSV y la ruta del JSON.'', 1;

    IF RIGHT(@carpeta_csv, 1) NOT IN (N''\'', N''/'')
        SET @carpeta_csv += N''\'';

    DECLARE @archivos TABLE (orden INT, tabla SYSNAME, archivo NVARCHAR(200), terminador VARCHAR(10));
    INSERT @archivos VALUES
        (1, N''orders_raw'', N''olist_orders_dataset.csv'', ''0x0a''),
        (2, N''order_items_raw'', N''olist_order_items_dataset.csv'', ''0x0a''),
        (3, N''customers_raw'', N''olist_customers_dataset.csv'', ''0x0a''),
        (4, N''products_raw'', N''olist_products_dataset.csv'', ''0x0a''),
        (5, N''sellers_raw'', N''olist_sellers_dataset.csv'', ''0x0a''),
        (6, N''product_category_translation_raw'', N''product_category_name_translation.csv'', ''0x0d0a'');

    DECLARE @i INT = 1, @tabla SYSNAME, @archivo NVARCHAR(200),
            @terminador VARCHAR(10), @sql NVARCHAR(MAX), @json NVARCHAR(MAX);

    BEGIN TRY
        BEGIN TRANSACTION;
        WHILE @i <= 6
        BEGIN
            SELECT @tabla = tabla, @archivo = archivo, @terminador = terminador
            FROM @archivos WHERE orden = @i;

            -- Las tablas de Bronce se sustituyen dentro de la misma transacción.
            SET @sql = N''DELETE FROM bronze.'' + QUOTENAME(@tabla) + N'';'';
            EXEC sys.sp_executesql @sql;
            SET @sql = N''BULK INSERT bronze.'' + QUOTENAME(@tabla)
                + N'' FROM '''''' + REPLACE(@carpeta_csv + @archivo, N'''''''', N'''''''''''') + N''''''
                  WITH (FORMAT = ''''CSV'''', FIRSTROW = 2, FIELDTERMINATOR = '''','''',
                        ROWTERMINATOR = '''''' + @terminador + N'''''', CODEPAGE = ''''65001'''',
                        KEEPNULLS, MAXERRORS = 0, TABLOCK);'';
            EXEC sys.sp_executesql @sql;

            SET @sql = N''IF NOT EXISTS (SELECT 1 FROM bronze.'' + QUOTENAME(@tabla)
                     + N'') THROW 50002, N''''Archivo CSV vacío.'''', 1;'';
            EXEC sys.sp_executesql @sql;
            SET @i += 1;
        END;

        SET @sql = N''SELECT @contenido = BulkColumn FROM OPENROWSET(BULK ''''''
                 + REPLACE(@archivo_json, N'''''''', N'''''''''''') +
                 N'''''', SINGLE_CLOB, CODEPAGE = ''''65001'''') AS archivo;'';
        EXEC sys.sp_executesql @sql, N''@contenido NVARCHAR(MAX) OUTPUT'', @contenido = @json OUTPUT;
        IF ISJSON(@json) <> 1 OR @json IS NULL
            THROW 50003, N''El archivo IBGE no contiene JSON válido.'', 1;

        DELETE FROM bronze.ibge_json;
        INSERT bronze.ibge_json(contenido) VALUES(@json);
        DELETE FROM bronze.ibge_states_raw;
        INSERT bronze.ibge_states_raw (id, sigla, nome, regiao_id, regiao_sigla, regiao_nome)
        SELECT id, sigla, nome, regiao_id, regiao_sigla, regiao_nome
        FROM OPENJSON(@json)
        WITH (
            id NVARCHAR(20) ''$.id'',
            sigla NVARCHAR(10) ''$.sigla'',
            nome NVARCHAR(100) ''$.nome'',
            regiao_id NVARCHAR(20) ''$.regiao.id'',
            regiao_sigla NVARCHAR(10) ''$.regiao.sigla'',
            regiao_nome NVARCHAR(100) ''$.regiao.nome''
        );
        IF NOT EXISTS (SELECT 1 FROM bronze.ibge_states_raw)
            THROW 50004, N''El JSON no contiene estados.'', 1;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT N''orders_raw'' AS tabla, COUNT_BIG(*) AS filas FROM bronze.orders_raw
    UNION ALL SELECT N''order_items_raw'', COUNT_BIG(*) FROM bronze.order_items_raw
    UNION ALL SELECT N''customers_raw'', COUNT_BIG(*) FROM bronze.customers_raw
    UNION ALL SELECT N''products_raw'', COUNT_BIG(*) FROM bronze.products_raw
    UNION ALL SELECT N''sellers_raw'', COUNT_BIG(*) FROM bronze.sellers_raw
    UNION ALL SELECT N''product_category_translation_raw'', COUNT_BIG(*) FROM bronze.product_category_translation_raw
    UNION ALL SELECT N''ibge_states_raw'', COUNT_BIG(*) FROM bronze.ibge_states_raw;
END;';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/02_silver/03_silver_orders.sql
    SET @paso=N'-- creacion de tabla limpia
CREATE TABLE silver.orders (
    order_id NVARCHAR(50),
    customer_id NVARCHAR(50),
    order_status NVARCHAR(30),
    order_purchase_timestamp DATETIME2(0),
    order_approved_at DATETIME2(0),
    order_delivered_carrier_date DATETIME2(0),
    order_delivered_customer_date DATETIME2(0),
    order_estimated_delivery_date DATETIME2(0)
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/02_silver/04_silver_order_items.sql
    SET @paso=N'CREATE TABLE silver.order_items (
    order_id NVARCHAR(50),
    order_item_id INT,
    product_id NVARCHAR(50),
    seller_id NVARCHAR(50),
    shipping_limit_date DATETIME2(0),
    price DECIMAL(10,2),
    freight_value DECIMAL(10,2)
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/02_silver/05_silver_customers.sql
    SET @paso=N'CREATE TABLE silver.customers (
    customer_id NVARCHAR(50),
    customer_unique_id NVARCHAR(50),
    customer_zip_code_prefix NVARCHAR(10),
    customer_city NVARCHAR(100),
    customer_state NVARCHAR(2)
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/02_silver/06_silver_products.sql
    SET @paso=N'CREATE TABLE silver.products (
    product_id NVARCHAR(50),
    product_category_name NVARCHAR(100),
    product_name_length INT,
    product_description_length INT,
    product_photos_qty INT,
    product_weight_g DECIMAL(10,2),
    product_length_cm DECIMAL(10,2),
    product_height_cm DECIMAL(10,2),
    product_width_cm DECIMAL(10,2)
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/02_silver/07_silver_sellers.sql
    SET @paso=N'CREATE TABLE silver.sellers (
    seller_id NVARCHAR(50),
    seller_zip_code_prefix NVARCHAR(10),
    seller_city NVARCHAR(100),
    seller_state NVARCHAR(2)
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/02_silver/08_silver_product_category_translation.sql
    SET @paso=N'CREATE TABLE silver.product_category_translation (
    product_category_name NVARCHAR(100),
    product_category_name_english NVARCHAR(100)
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/02_silver/09_silver_ibge_states.sql
    SET @paso=N'CREATE TABLE silver.ibge_states (
    state_id INT,
    state_abbrev NVARCHAR(2),
    state_name NVARCHAR(100),
    region_id INT,
    region_abbrev NVARCHAR(2),
    region_name NVARCHAR(50)
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/02_silver/10_procedimiento_plata.sql
    SET @paso=N'-- Ejecutar desde etl.cargar_todo. Acepta opcionales nulos y registra cada rechazo.
CREATE OR ALTER PROCEDURE silver.cargar_plata @ejecucion_id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    IF @@TRANCOUNT=0 THROW 50020,N''Llama al procedimiento desde etl.cargar_todo.'',1;
    DECLARE @leidas BIGINT, @cargadas BIGINT;

    -- customers: limpieza, validación y deduplicación por clave de negocio.
    RAISERROR(N''Plata: procesando customers...'',10,1) WITH NOWAIT;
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
    CROSS APPLY (SELECT NULLIF(LTRIM(RTRIM(b.customer_id)),N'''') AS customer_id,
                 NULLIF(LTRIM(RTRIM(b.customer_unique_id)),N'''') AS customer_unique_id,
                 NULLIF(LTRIM(RTRIM(b.customer_zip_code_prefix)),N'''') AS customer_zip_code_prefix,
                 NULLIF(LTRIM(RTRIM(b.customer_city)),N'''') AS customer_city,
                 NULLIF(LTRIM(RTRIM(b.customer_state)),N'''') AS customer_state) v
    CROSS APPLY (SELECT v.customer_id AS customer_id,
                 v.customer_unique_id AS customer_unique_id,
                 v.customer_zip_code_prefix AS customer_zip_code_prefix,
                 v.customer_city AS customer_city,
                 UPPER(v.customer_state) AS customer_state) p
    CROSS APPLY (SELECT CASE
        WHEN v.customer_id IS NULL THEN N''Campo obligatorio vacío: customer_id''
        WHEN v.customer_id IS NOT NULL AND (LEN(v.customer_id)<>32 OR v.customer_id COLLATE Latin1_General_100_BIN2 LIKE ''%[^0-9A-Fa-f]%'') THEN N''Identificador inválido: customer_id''
        WHEN v.customer_unique_id IS NULL THEN N''Campo obligatorio vacío: customer_unique_id''
        WHEN v.customer_unique_id IS NOT NULL AND (LEN(v.customer_unique_id)<>32 OR v.customer_unique_id COLLATE Latin1_General_100_BIN2 LIKE ''%[^0-9A-Fa-f]%'') THEN N''Identificador inválido: customer_unique_id''
        WHEN LEN(v.customer_zip_code_prefix)>10 THEN N''Longitud inválida: customer_zip_code_prefix''
        WHEN LEN(v.customer_city)>100 THEN N''Longitud inválida: customer_city''
        WHEN LEN(v.customer_state)>2 THEN N''Longitud inválida: customer_state''
        END AS motivo) r
    OPTION (MAXDOP 1);
    INSERT etl.incidencias(ejecucion_id,tabla,tipo,clave,motivo,fila_original)
    SELECT @ejecucion_id,N''customers'',N''Rechazo'',LEFT(CONVERT(NVARCHAR(255),customer_id),255),
           COALESCE(motivo,N''Clave de negocio duplicada''),
           (SELECT raw_customer_id AS [customer_id], raw_customer_unique_id AS [customer_unique_id], raw_customer_zip_code_prefix AS [customer_zip_code_prefix], raw_customer_city AS [customer_city], raw_customer_state AS [customer_state] FOR JSON PATH, INCLUDE_NULL_VALUES, WITHOUT_ARRAY_WRAPPER)
    FROM #customers WHERE motivo IS NOT NULL OR orden>1;
    DELETE FROM silver.customers;
    INSERT silver.customers (customer_id,customer_unique_id,customer_zip_code_prefix,customer_city,customer_state)
    SELECT customer_id,customer_unique_id,customer_zip_code_prefix,customer_city,customer_state FROM #customers WHERE motivo IS NULL AND orden=1;
    SET @cargadas=@@ROWCOUNT;
    SELECT @leidas=COUNT_BIG(*) FROM #customers;
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas,rechazadas)
    VALUES(@ejecucion_id,''silver'',''customers'',@leidas,@cargadas,@leidas-@cargadas);
    DROP TABLE #customers;

    -- products: limpieza, validación y deduplicación por clave de negocio.
    RAISERROR(N''Plata: procesando products...'',10,1) WITH NOWAIT;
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
    CROSS APPLY (SELECT NULLIF(LTRIM(RTRIM(b.product_id)),N'''') AS product_id,
                 NULLIF(LTRIM(RTRIM(b.product_category_name)),N'''') AS product_category_name,
                 NULLIF(LTRIM(RTRIM(b.product_name_lenght)),N'''') AS product_name_lenght,
                 NULLIF(LTRIM(RTRIM(b.product_description_lenght)),N'''') AS product_description_lenght,
                 NULLIF(LTRIM(RTRIM(b.product_photos_qty)),N'''') AS product_photos_qty,
                 NULLIF(LTRIM(RTRIM(b.product_weight_g)),N'''') AS product_weight_g,
                 NULLIF(LTRIM(RTRIM(b.product_length_cm)),N'''') AS product_length_cm,
                 NULLIF(LTRIM(RTRIM(b.product_height_cm)),N'''') AS product_height_cm,
                 NULLIF(LTRIM(RTRIM(b.product_width_cm)),N'''') AS product_width_cm) v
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
        WHEN v.product_id IS NULL THEN N''Campo obligatorio vacío: product_id''
        WHEN v.product_id IS NOT NULL AND (LEN(v.product_id)<>32 OR v.product_id COLLATE Latin1_General_100_BIN2 LIKE ''%[^0-9A-Fa-f]%'') THEN N''Identificador inválido: product_id''
        WHEN LEN(v.product_category_name)>100 THEN N''Longitud inválida: product_category_name''
        WHEN v.product_name_lenght IS NOT NULL AND p.product_name_length IS NULL THEN N''Valor inválido: product_name_lenght''
        WHEN p.product_name_length < 0 THEN N''Valor fuera de rango: product_name_lenght''
        WHEN v.product_description_lenght IS NOT NULL AND p.product_description_length IS NULL THEN N''Valor inválido: product_description_lenght''
        WHEN p.product_description_length < 0 THEN N''Valor fuera de rango: product_description_lenght''
        WHEN v.product_photos_qty IS NOT NULL AND p.product_photos_qty IS NULL THEN N''Valor inválido: product_photos_qty''
        WHEN p.product_photos_qty < 0 THEN N''Valor fuera de rango: product_photos_qty''
        WHEN v.product_weight_g IS NOT NULL AND p.product_weight_g IS NULL THEN N''Valor inválido: product_weight_g''
        WHEN p.product_weight_g < 0 THEN N''Valor fuera de rango: product_weight_g''
        WHEN v.product_length_cm IS NOT NULL AND p.product_length_cm IS NULL THEN N''Valor inválido: product_length_cm''
        WHEN p.product_length_cm < 0 THEN N''Valor fuera de rango: product_length_cm''
        WHEN v.product_height_cm IS NOT NULL AND p.product_height_cm IS NULL THEN N''Valor inválido: product_height_cm''
        WHEN p.product_height_cm < 0 THEN N''Valor fuera de rango: product_height_cm''
        WHEN v.product_width_cm IS NOT NULL AND p.product_width_cm IS NULL THEN N''Valor inválido: product_width_cm''
        WHEN p.product_width_cm < 0 THEN N''Valor fuera de rango: product_width_cm''
        END AS motivo) r
    OPTION (MAXDOP 1);
    INSERT etl.incidencias(ejecucion_id,tabla,tipo,clave,motivo,fila_original)
    SELECT @ejecucion_id,N''products'',N''Rechazo'',LEFT(CONVERT(NVARCHAR(255),product_id),255),
           COALESCE(motivo,N''Clave de negocio duplicada''),
           (SELECT raw_product_id AS [product_id], raw_product_category_name AS [product_category_name], raw_product_name_lenght AS [product_name_lenght], raw_product_description_lenght AS [product_description_lenght], raw_product_photos_qty AS [product_photos_qty], raw_product_weight_g AS [product_weight_g], raw_product_length_cm AS [product_length_cm], raw_product_height_cm AS [product_height_cm], raw_product_width_cm AS [product_width_cm] FOR JSON PATH, INCLUDE_NULL_VALUES, WITHOUT_ARRAY_WRAPPER)
    FROM #products WHERE motivo IS NOT NULL OR orden>1;
    DELETE FROM silver.products;
    INSERT silver.products (product_id,product_category_name,product_name_length,product_description_length,product_photos_qty,product_weight_g,product_length_cm,product_height_cm,product_width_cm)
    SELECT product_id,product_category_name,product_name_length,product_description_length,product_photos_qty,product_weight_g,product_length_cm,product_height_cm,product_width_cm FROM #products WHERE motivo IS NULL AND orden=1;
    SET @cargadas=@@ROWCOUNT;
    SELECT @leidas=COUNT_BIG(*) FROM #products;
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas,rechazadas)
    VALUES(@ejecucion_id,''silver'',''products'',@leidas,@cargadas,@leidas-@cargadas);
    DROP TABLE #products;

    -- sellers: limpieza, validación y deduplicación por clave de negocio.
    RAISERROR(N''Plata: procesando sellers...'',10,1) WITH NOWAIT;
    SELECT p.*,r.motivo,b.seller_id AS raw_seller_id, b.seller_zip_code_prefix AS raw_seller_zip_code_prefix, b.seller_city AS raw_seller_city, b.seller_state AS raw_seller_state,
           ROW_NUMBER() OVER(PARTITION BY p.seller_id
              ORDER BY CASE WHEN r.motivo IS NULL THEN 0 ELSE 1 END,
                       b.seller_id COLLATE Latin1_General_100_BIN2,
                       b.seller_zip_code_prefix COLLATE Latin1_General_100_BIN2,
                       b.seller_city COLLATE Latin1_General_100_BIN2,
                       b.seller_state COLLATE Latin1_General_100_BIN2) AS orden
    INTO #sellers
    FROM bronze.sellers_raw b
    CROSS APPLY (SELECT NULLIF(LTRIM(RTRIM(b.seller_id)),N'''') AS seller_id,
                 NULLIF(LTRIM(RTRIM(b.seller_zip_code_prefix)),N'''') AS seller_zip_code_prefix,
                 NULLIF(LTRIM(RTRIM(b.seller_city)),N'''') AS seller_city,
                 NULLIF(LTRIM(RTRIM(b.seller_state)),N'''') AS seller_state) v
    CROSS APPLY (SELECT v.seller_id AS seller_id,
                 v.seller_zip_code_prefix AS seller_zip_code_prefix,
                 v.seller_city AS seller_city,
                 UPPER(v.seller_state) AS seller_state) p
    CROSS APPLY (SELECT CASE
        WHEN v.seller_id IS NULL THEN N''Campo obligatorio vacío: seller_id''
        WHEN v.seller_id IS NOT NULL AND (LEN(v.seller_id)<>32 OR v.seller_id COLLATE Latin1_General_100_BIN2 LIKE ''%[^0-9A-Fa-f]%'') THEN N''Identificador inválido: seller_id''
        WHEN LEN(v.seller_zip_code_prefix)>10 THEN N''Longitud inválida: seller_zip_code_prefix''
        WHEN LEN(v.seller_city)>100 THEN N''Longitud inválida: seller_city''
        WHEN LEN(v.seller_state)>2 THEN N''Longitud inválida: seller_state''
        END AS motivo) r
    OPTION (MAXDOP 1);
    INSERT etl.incidencias(ejecucion_id,tabla,tipo,clave,motivo,fila_original)
    SELECT @ejecucion_id,N''sellers'',N''Rechazo'',LEFT(CONVERT(NVARCHAR(255),seller_id),255),
           COALESCE(motivo,N''Clave de negocio duplicada''),
           (SELECT raw_seller_id AS [seller_id], raw_seller_zip_code_prefix AS [seller_zip_code_prefix], raw_seller_city AS [seller_city], raw_seller_state AS [seller_state] FOR JSON PATH, INCLUDE_NULL_VALUES, WITHOUT_ARRAY_WRAPPER)
    FROM #sellers WHERE motivo IS NOT NULL OR orden>1;
    DELETE FROM silver.sellers;
    INSERT silver.sellers (seller_id,seller_zip_code_prefix,seller_city,seller_state)
    SELECT seller_id,seller_zip_code_prefix,seller_city,seller_state FROM #sellers WHERE motivo IS NULL AND orden=1;
    SET @cargadas=@@ROWCOUNT;
    SELECT @leidas=COUNT_BIG(*) FROM #sellers;
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas,rechazadas)
    VALUES(@ejecucion_id,''silver'',''sellers'',@leidas,@cargadas,@leidas-@cargadas);
    DROP TABLE #sellers;

    -- product_category_translation: limpieza, validación y deduplicación por clave de negocio.
    RAISERROR(N''Plata: procesando product_category_translation...'',10,1) WITH NOWAIT;
    SELECT p.*,r.motivo,b.product_category_name AS raw_product_category_name, b.product_category_name_english AS raw_product_category_name_english,
           ROW_NUMBER() OVER(PARTITION BY p.product_category_name
              ORDER BY CASE WHEN r.motivo IS NULL THEN 0 ELSE 1 END,
                       b.product_category_name COLLATE Latin1_General_100_BIN2,
                       b.product_category_name_english COLLATE Latin1_General_100_BIN2) AS orden
    INTO #product_category_translation
    FROM bronze.product_category_translation_raw b
    CROSS APPLY (SELECT NULLIF(LTRIM(RTRIM(b.product_category_name)),N'''') AS product_category_name,
                 NULLIF(LTRIM(RTRIM(b.product_category_name_english)),N'''') AS product_category_name_english) v
    CROSS APPLY (SELECT v.product_category_name AS product_category_name,
                 v.product_category_name_english AS product_category_name_english) p
    CROSS APPLY (SELECT CASE
        WHEN v.product_category_name IS NULL THEN N''Campo obligatorio vacío: product_category_name''
        WHEN LEN(v.product_category_name)>100 THEN N''Longitud inválida: product_category_name''
        WHEN v.product_category_name_english IS NULL THEN N''Campo obligatorio vacío: product_category_name_english''
        WHEN LEN(v.product_category_name_english)>100 THEN N''Longitud inválida: product_category_name_english''
        END AS motivo) r
    OPTION (MAXDOP 1);
    INSERT etl.incidencias(ejecucion_id,tabla,tipo,clave,motivo,fila_original)
    SELECT @ejecucion_id,N''product_category_translation'',N''Rechazo'',LEFT(CONVERT(NVARCHAR(255),product_category_name),255),
           COALESCE(motivo,N''Clave de negocio duplicada''),
           (SELECT raw_product_category_name AS [product_category_name], raw_product_category_name_english AS [product_category_name_english] FOR JSON PATH, INCLUDE_NULL_VALUES, WITHOUT_ARRAY_WRAPPER)
    FROM #product_category_translation WHERE motivo IS NOT NULL OR orden>1;
    DELETE FROM silver.product_category_translation;
    INSERT silver.product_category_translation (product_category_name,product_category_name_english)
    SELECT product_category_name,product_category_name_english FROM #product_category_translation WHERE motivo IS NULL AND orden=1;
    SET @cargadas=@@ROWCOUNT;
    SELECT @leidas=COUNT_BIG(*) FROM #product_category_translation;
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas,rechazadas)
    VALUES(@ejecucion_id,''silver'',''product_category_translation'',@leidas,@cargadas,@leidas-@cargadas);
    DROP TABLE #product_category_translation;

    -- ibge_states: limpieza, validación y deduplicación por clave de negocio.
    RAISERROR(N''Plata: procesando ibge_states...'',10,1) WITH NOWAIT;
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
    CROSS APPLY (SELECT NULLIF(LTRIM(RTRIM(b.id)),N'''') AS id,
                 NULLIF(LTRIM(RTRIM(b.sigla)),N'''') AS sigla,
                 NULLIF(LTRIM(RTRIM(b.nome)),N'''') AS nome,
                 NULLIF(LTRIM(RTRIM(b.regiao_id)),N'''') AS regiao_id,
                 NULLIF(LTRIM(RTRIM(b.regiao_sigla)),N'''') AS regiao_sigla,
                 NULLIF(LTRIM(RTRIM(b.regiao_nome)),N'''') AS regiao_nome) v
    CROSS APPLY (SELECT TRY_CONVERT(INT,v.id) AS state_id,
                 UPPER(v.sigla) AS state_abbrev,
                 v.nome AS state_name,
                 TRY_CONVERT(INT,v.regiao_id) AS region_id,
                 UPPER(v.regiao_sigla) AS region_abbrev,
                 v.regiao_nome AS region_name) p
    CROSS APPLY (SELECT CASE
        WHEN v.id IS NULL THEN N''Campo obligatorio vacío: id''
        WHEN v.id IS NOT NULL AND p.state_id IS NULL THEN N''Valor inválido: id''
        WHEN p.state_id <= 0 THEN N''Valor fuera de rango: id''
        WHEN v.sigla IS NULL THEN N''Campo obligatorio vacío: sigla''
        WHEN LEN(v.sigla)>2 THEN N''Longitud inválida: sigla''
        WHEN v.nome IS NULL THEN N''Campo obligatorio vacío: nome''
        WHEN LEN(v.nome)>100 THEN N''Longitud inválida: nome''
        WHEN v.regiao_id IS NULL THEN N''Campo obligatorio vacío: regiao_id''
        WHEN v.regiao_id IS NOT NULL AND p.region_id IS NULL THEN N''Valor inválido: regiao_id''
        WHEN p.region_id <= 0 THEN N''Valor fuera de rango: regiao_id''
        WHEN v.regiao_sigla IS NULL THEN N''Campo obligatorio vacío: regiao_sigla''
        WHEN LEN(v.regiao_sigla)>2 THEN N''Longitud inválida: regiao_sigla''
        WHEN v.regiao_nome IS NULL THEN N''Campo obligatorio vacío: regiao_nome''
        WHEN LEN(v.regiao_nome)>100 THEN N''Longitud inválida: regiao_nome''
        END AS motivo) r
    OPTION (MAXDOP 1);
    UPDATE a SET motivo=N''Sigla de estado duplicada''
    FROM #ibge_states a
    WHERE a.motivo IS NULL AND a.orden=1 AND EXISTS (
        SELECT 1 FROM #ibge_states b WHERE b.motivo IS NULL AND b.orden=1
        AND b.state_abbrev=a.state_abbrev AND b.state_id<a.state_id);
    INSERT etl.incidencias(ejecucion_id,tabla,tipo,clave,motivo,fila_original)
    SELECT @ejecucion_id,N''ibge_states'',N''Rechazo'',LEFT(CONVERT(NVARCHAR(255),state_id),255),
           COALESCE(motivo,N''Clave de negocio duplicada''),
           (SELECT raw_id AS [id], raw_sigla AS [sigla], raw_nome AS [nome], raw_regiao_id AS [regiao_id], raw_regiao_sigla AS [regiao_sigla], raw_regiao_nome AS [regiao_nome] FOR JSON PATH, INCLUDE_NULL_VALUES, WITHOUT_ARRAY_WRAPPER)
    FROM #ibge_states WHERE motivo IS NOT NULL OR orden>1;
    DELETE FROM silver.ibge_states;
    INSERT silver.ibge_states (state_id,state_abbrev,state_name,region_id,region_abbrev,region_name)
    SELECT state_id,state_abbrev,state_name,region_id,region_abbrev,region_name FROM #ibge_states WHERE motivo IS NULL AND orden=1;
    SET @cargadas=@@ROWCOUNT;
    SELECT @leidas=COUNT_BIG(*) FROM #ibge_states;
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas,rechazadas)
    VALUES(@ejecucion_id,''silver'',''ibge_states'',@leidas,@cargadas,@leidas-@cargadas);
    DROP TABLE #ibge_states;

    -- orders: limpieza, validación y deduplicación por clave de negocio.
    RAISERROR(N''Plata: procesando orders...'',10,1) WITH NOWAIT;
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
    CROSS APPLY (SELECT NULLIF(LTRIM(RTRIM(b.order_id)),N'''') AS order_id,
                 NULLIF(LTRIM(RTRIM(b.customer_id)),N'''') AS customer_id,
                 NULLIF(LTRIM(RTRIM(b.order_status)),N'''') AS order_status,
                 NULLIF(LTRIM(RTRIM(b.order_purchase_timestamp)),N'''') AS order_purchase_timestamp,
                 NULLIF(LTRIM(RTRIM(b.order_approved_at)),N'''') AS order_approved_at,
                 NULLIF(LTRIM(RTRIM(b.order_delivered_carrier_date)),N'''') AS order_delivered_carrier_date,
                 NULLIF(LTRIM(RTRIM(b.order_delivered_customer_date)),N'''') AS order_delivered_customer_date,
                 NULLIF(LTRIM(RTRIM(b.order_estimated_delivery_date)),N'''') AS order_estimated_delivery_date) v
    CROSS APPLY (SELECT v.order_id AS order_id,
                 v.customer_id AS customer_id,
                 v.order_status AS order_status,
                 TRY_CONVERT(DATETIME2(0),v.order_purchase_timestamp,120) AS order_purchase_timestamp,
                 TRY_CONVERT(DATETIME2(0),v.order_approved_at,120) AS order_approved_at,
                 TRY_CONVERT(DATETIME2(0),v.order_delivered_carrier_date,120) AS order_delivered_carrier_date,
                 TRY_CONVERT(DATETIME2(0),v.order_delivered_customer_date,120) AS order_delivered_customer_date,
                 TRY_CONVERT(DATETIME2(0),v.order_estimated_delivery_date,120) AS order_estimated_delivery_date) p
    CROSS APPLY (SELECT CASE
        WHEN v.order_id IS NULL THEN N''Campo obligatorio vacío: order_id''
        WHEN v.order_id IS NOT NULL AND (LEN(v.order_id)<>32 OR v.order_id COLLATE Latin1_General_100_BIN2 LIKE ''%[^0-9A-Fa-f]%'') THEN N''Identificador inválido: order_id''
        WHEN v.customer_id IS NULL THEN N''Campo obligatorio vacío: customer_id''
        WHEN v.customer_id IS NOT NULL AND (LEN(v.customer_id)<>32 OR v.customer_id COLLATE Latin1_General_100_BIN2 LIKE ''%[^0-9A-Fa-f]%'') THEN N''Identificador inválido: customer_id''
        WHEN v.order_status IS NULL THEN N''Campo obligatorio vacío: order_status''
        WHEN LEN(v.order_status)>30 THEN N''Longitud inválida: order_status''
        WHEN v.order_purchase_timestamp IS NULL THEN N''Campo obligatorio vacío: order_purchase_timestamp''
        WHEN v.order_purchase_timestamp IS NOT NULL AND p.order_purchase_timestamp IS NULL THEN N''Valor inválido: order_purchase_timestamp''
        WHEN v.order_approved_at IS NOT NULL AND p.order_approved_at IS NULL THEN N''Valor inválido: order_approved_at''
        WHEN v.order_delivered_carrier_date IS NOT NULL AND p.order_delivered_carrier_date IS NULL THEN N''Valor inválido: order_delivered_carrier_date''
        WHEN v.order_delivered_customer_date IS NOT NULL AND p.order_delivered_customer_date IS NULL THEN N''Valor inválido: order_delivered_customer_date''
        WHEN v.order_estimated_delivery_date IS NOT NULL AND p.order_estimated_delivery_date IS NULL THEN N''Valor inválido: order_estimated_delivery_date''
        END AS motivo) r
    OPTION (MAXDOP 1);
    INSERT etl.incidencias(ejecucion_id,tabla,tipo,clave,motivo,fila_original)
    SELECT @ejecucion_id,N''orders'',N''Rechazo'',LEFT(CONVERT(NVARCHAR(255),order_id),255),
           COALESCE(motivo,N''Clave de negocio duplicada''),
           (SELECT raw_order_id AS [order_id], raw_customer_id AS [customer_id], raw_order_status AS [order_status], raw_order_purchase_timestamp AS [order_purchase_timestamp], raw_order_approved_at AS [order_approved_at], raw_order_delivered_carrier_date AS [order_delivered_carrier_date], raw_order_delivered_customer_date AS [order_delivered_customer_date], raw_order_estimated_delivery_date AS [order_estimated_delivery_date] FOR JSON PATH, INCLUDE_NULL_VALUES, WITHOUT_ARRAY_WRAPPER)
    FROM #orders WHERE motivo IS NOT NULL OR orden>1;
    DELETE FROM silver.orders;
    INSERT silver.orders (order_id,customer_id,order_status,order_purchase_timestamp,order_approved_at,order_delivered_carrier_date,order_delivered_customer_date,order_estimated_delivery_date)
    SELECT order_id,customer_id,order_status,order_purchase_timestamp,order_approved_at,order_delivered_carrier_date,order_delivered_customer_date,order_estimated_delivery_date FROM #orders WHERE motivo IS NULL AND orden=1;
    SET @cargadas=@@ROWCOUNT;
    SELECT @leidas=COUNT_BIG(*) FROM #orders;
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas,rechazadas)
    VALUES(@ejecucion_id,''silver'',''orders'',@leidas,@cargadas,@leidas-@cargadas);
    DROP TABLE #orders;

    -- order_items: limpieza, validación y deduplicación por clave de negocio.
    RAISERROR(N''Plata: procesando order_items...'',10,1) WITH NOWAIT;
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
    CROSS APPLY (SELECT NULLIF(LTRIM(RTRIM(b.order_id)),N'''') AS order_id,
                 NULLIF(LTRIM(RTRIM(b.order_item_id)),N'''') AS order_item_id,
                 NULLIF(LTRIM(RTRIM(b.product_id)),N'''') AS product_id,
                 NULLIF(LTRIM(RTRIM(b.seller_id)),N'''') AS seller_id,
                 NULLIF(LTRIM(RTRIM(b.shipping_limit_date)),N'''') AS shipping_limit_date,
                 NULLIF(LTRIM(RTRIM(b.price)),N'''') AS price,
                 NULLIF(LTRIM(RTRIM(b.freight_value)),N'''') AS freight_value) v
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
        WHEN v.order_id IS NULL THEN N''Campo obligatorio vacío: order_id''
        WHEN v.order_id IS NOT NULL AND (LEN(v.order_id)<>32 OR v.order_id COLLATE Latin1_General_100_BIN2 LIKE ''%[^0-9A-Fa-f]%'') THEN N''Identificador inválido: order_id''
        WHEN v.order_item_id IS NULL THEN N''Campo obligatorio vacío: order_item_id''
        WHEN v.order_item_id IS NOT NULL AND p.order_item_id IS NULL THEN N''Valor inválido: order_item_id''
        WHEN p.order_item_id <= 0 THEN N''Valor fuera de rango: order_item_id''
        WHEN v.product_id IS NULL THEN N''Campo obligatorio vacío: product_id''
        WHEN v.product_id IS NOT NULL AND (LEN(v.product_id)<>32 OR v.product_id COLLATE Latin1_General_100_BIN2 LIKE ''%[^0-9A-Fa-f]%'') THEN N''Identificador inválido: product_id''
        WHEN v.seller_id IS NULL THEN N''Campo obligatorio vacío: seller_id''
        WHEN v.seller_id IS NOT NULL AND (LEN(v.seller_id)<>32 OR v.seller_id COLLATE Latin1_General_100_BIN2 LIKE ''%[^0-9A-Fa-f]%'') THEN N''Identificador inválido: seller_id''
        WHEN v.shipping_limit_date IS NOT NULL AND p.shipping_limit_date IS NULL THEN N''Valor inválido: shipping_limit_date''
        WHEN v.price IS NULL THEN N''Campo obligatorio vacío: price''
        WHEN v.price IS NOT NULL AND p.price IS NULL THEN N''Valor inválido: price''
        WHEN p.price <= 0 THEN N''Valor fuera de rango: price''
        WHEN v.freight_value IS NULL THEN N''Campo obligatorio vacío: freight_value''
        WHEN v.freight_value IS NOT NULL AND p.freight_value IS NULL THEN N''Valor inválido: freight_value''
        WHEN p.freight_value < 0 THEN N''Valor fuera de rango: freight_value''
        WHEN o.order_id IS NULL THEN N''Pedido no encontrado en Plata''
        WHEN pr.product_id IS NULL THEN N''Producto no encontrado en Plata''
        WHEN se.seller_id IS NULL THEN N''Vendedor no encontrado en Plata''
        END AS motivo) r
    OPTION (MAXDOP 1);
    INSERT etl.incidencias(ejecucion_id,tabla,tipo,clave,motivo,fila_original)
    SELECT @ejecucion_id,N''order_items'',N''Rechazo'',LEFT(CONCAT(order_id,N''/'',order_item_id),255),
           COALESCE(motivo,N''Clave de negocio duplicada''),
           (SELECT raw_order_id AS [order_id], raw_order_item_id AS [order_item_id], raw_product_id AS [product_id], raw_seller_id AS [seller_id], raw_shipping_limit_date AS [shipping_limit_date], raw_price AS [price], raw_freight_value AS [freight_value] FOR JSON PATH, INCLUDE_NULL_VALUES, WITHOUT_ARRAY_WRAPPER)
    FROM #order_items WHERE motivo IS NOT NULL OR orden>1;
    DELETE FROM silver.order_items;
    INSERT silver.order_items (order_id,order_item_id,product_id,seller_id,shipping_limit_date,price,freight_value)
    SELECT order_id,order_item_id,product_id,seller_id,shipping_limit_date,price,freight_value FROM #order_items WHERE motivo IS NULL AND orden=1;
    SET @cargadas=@@ROWCOUNT;
    SELECT @leidas=COUNT_BIG(*) FROM #order_items;
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas,rechazadas)
    VALUES(@ejecucion_id,''silver'',''order_items'',@leidas,@cargadas,@leidas-@cargadas);
    DROP TABLE #order_items;

    -- Guarda los importes de Plata en la misma ejecución, también cuando
    -- se carga manualmente por etapas con un ID diferente para Oro.
    UPDATE etl.control_carga
    SET precio=(SELECT SUM(CONVERT(DECIMAL(19,2),price)) FROM silver.order_items),
        flete=(SELECT SUM(CONVERT(DECIMAL(19,2),freight_value)) FROM silver.order_items)
    WHERE ejecucion_id=@ejecucion_id AND capa=''silver'' AND tabla=''order_items'';

    -- Avisos: se conservan las filas y se documenta su limitación.
    INSERT etl.incidencias(ejecucion_id,tabla,tipo,clave,motivo)
    SELECT @ejecucion_id,''products'',''Aviso'',product_id,N''Producto sin categoría''
    FROM silver.products WHERE product_category_name IS NULL
    UNION ALL
    SELECT @ejecucion_id,''products'',''Aviso'',p.product_id,N''Categoría sin traducción''
    FROM silver.products p WHERE p.product_category_name IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM silver.product_category_translation t WHERE t.product_category_name=p.product_category_name)
    UNION ALL
    SELECT @ejecucion_id,''products'',''Aviso'',product_id,N''Peso cero''
    FROM silver.products WHERE product_weight_g=0
    UNION ALL
    SELECT @ejecucion_id,''orders'',''Aviso'',order_id,N''Entregado sin fecha real''
    FROM silver.orders WHERE order_status=N''delivered'' AND order_delivered_customer_date IS NULL
    UNION ALL
    SELECT @ejecucion_id,''orders'',''Aviso'',order_id,N''Fecha de aprobación anterior a la compra''
    FROM silver.orders WHERE order_approved_at<order_purchase_timestamp
    UNION ALL
    SELECT @ejecucion_id,''orders'',''Aviso'',order_id,N''Entrega al cliente anterior a la compra''
    FROM silver.orders WHERE order_delivered_customer_date<order_purchase_timestamp
    UNION ALL
    SELECT @ejecucion_id,''orders'',''Aviso'',order_id,N''Fecha prometida anterior a la compra''
    FROM silver.orders WHERE order_estimated_delivery_date<order_purchase_timestamp
    UNION ALL
    SELECT @ejecucion_id,''orders'',''Aviso'',o.order_id,N''Pedido sin artículos''
    FROM silver.orders o WHERE NOT EXISTS(SELECT 1 FROM silver.order_items i WHERE i.order_id=o.order_id)
    -- Evita la espera paralela observada al registrar los avisos de calidad.
    OPTION (MAXDOP 1);
END;';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/02_silver/12_indices_para_oro.sql
    SET @paso=N'-- Índices para unir las líneas con sus pedidos y agrupar por pedido.
-- Se crean una sola vez y permiten claves repetidas para que Plata registre
-- los duplicados siguiendo sus reglas de calidad.
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id=OBJECT_ID(N''silver.orders'')
      AND name=N''IX_silver_orders_order_id''
)
    CREATE NONCLUSTERED INDEX IX_silver_orders_order_id
    ON silver.orders(order_id);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/02_silver/12_indices_para_oro.sql
    SET @paso=N'IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id=OBJECT_ID(N''silver.order_items'')
      AND name=N''IX_silver_order_items_order_id''
)
    CREATE NONCLUSTERED INDEX IX_silver_order_items_order_id
    ON silver.order_items(order_id);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/10_gold_estructura.sql
    SET @paso=N'CREATE TABLE gold.dim_date (
    date_key INT NOT NULL PRIMARY KEY,
    full_date DATE NOT NULL UNIQUE,
    calendar_year SMALLINT NOT NULL,
    calendar_quarter TINYINT NOT NULL,
    calendar_month TINYINT NOT NULL,
    month_name NVARCHAR(20) NOT NULL,
    day_of_month TINYINT NOT NULL,
    day_of_week TINYINT NOT NULL,
    day_name NVARCHAR(20) NOT NULL
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/10_gold_estructura.sql
    SET @paso=N'CREATE TABLE gold.dim_customer (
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
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/10_gold_estructura.sql
    SET @paso=N'CREATE TABLE gold.dim_seller (
    seller_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    seller_id NVARCHAR(50) NOT NULL UNIQUE,
    seller_zip_code_prefix NVARCHAR(10),
    seller_city NVARCHAR(100),
    state_id INT,
    state_abbrev NVARCHAR(2),
    state_name NVARCHAR(100),
    region_abbrev NVARCHAR(2),
    region_name NVARCHAR(50)
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/10_gold_estructura.sql
    SET @paso=N'CREATE TABLE gold.dim_product (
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
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/10_gold_estructura.sql
    SET @paso=N'CREATE TABLE gold.dim_order_status (
    status_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    order_status NVARCHAR(30) NOT NULL UNIQUE
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/10_gold_estructura.sql
    SET @paso=N'CREATE TABLE gold.fact_order_items (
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
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/13_gold_vw_sales_monthly.sql
    SET @paso=N'-- Resume ventas y entregas por a�o y mes de compra.
CREATE OR ALTER VIEW gold.vw_sales_monthly AS
SELECT
    d.calendar_year,
    d.calendar_month,
    d.month_name,

    -- Cuenta pedidos �nicos, aunque un pedido tenga varios art�culos.
    COUNT(DISTINCT f.order_id) AS order_count,

    -- Cada fila de la tabla de hechos representa un art�culo.
    SUM(f.item_count) AS items_sold,

    -- Valor de los art�culos, costo de env�o y ambos combinados.
    SUM(f.price) AS sales_amount,
    SUM(f.freight_value) AS freight_amount,
    SUM(f.price + f.freight_value) AS total_amount
FROM gold.fact_order_items AS f
INNER JOIN gold.dim_date AS d
    ON f.purchase_date_key = d.date_key
GROUP BY
    d.calendar_year,
    d.calendar_month,
    d.month_name;';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/14_gold_indices.sql
    SET @paso=N'CREATE NONCLUSTERED INDEX IX_fact_order_items_purchase_date_order
ON gold.fact_order_items (purchase_date_key, order_id)
INCLUDE (item_count, price, freight_value);

SELECT *
FROM gold.vw_sales_monthly
ORDER BY calendar_year, calendar_month;
SELECT COUNT_BIG(*)
FROM gold.fact_order_items;';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/15_gold_fact_orders.sql
    SET @paso=N'-- Una fila por pedido, incluyendo pedidos sin art�culos.
CREATE TABLE gold.fact_orders (
    order_id NVARCHAR(50) NOT NULL PRIMARY KEY,
    customer_key INT NOT NULL,
    status_key INT NOT NULL,
    purchase_date_key INT NOT NULL,
    approved_date_key INT,
    carrier_date_key INT,
    delivered_date_key INT,
    estimated_delivery_date_key INT,
    order_item_count INT NOT NULL,
    merchandise_amount DECIMAL(12,2) NOT NULL,
    freight_amount DECIMAL(12,2) NOT NULL,
    delivery_delay_days INT,
    is_late BIT,

    CONSTRAINT FK_fact_orders_customer
        FOREIGN KEY (customer_key) REFERENCES gold.dim_customer(customer_key),
    CONSTRAINT FK_fact_orders_status
        FOREIGN KEY (status_key) REFERENCES gold.dim_order_status(status_key),
    CONSTRAINT FK_fact_orders_purchase_date
        FOREIGN KEY (purchase_date_key) REFERENCES gold.dim_date(date_key),
    CONSTRAINT FK_fact_orders_approved_date
        FOREIGN KEY (approved_date_key) REFERENCES gold.dim_date(date_key),
    CONSTRAINT FK_fact_orders_carrier_date
        FOREIGN KEY (carrier_date_key) REFERENCES gold.dim_date(date_key),
    CONSTRAINT FK_fact_orders_delivered_date
        FOREIGN KEY (delivered_date_key) REFERENCES gold.dim_date(date_key),
    CONSTRAINT FK_fact_orders_estimated_date
        FOREIGN KEY (estimated_delivery_date_key) REFERENCES gold.dim_date(date_key)
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/16_gold_vw_orders_monthly.sql
    SET @paso=N'CREATE OR ALTER VIEW gold.vw_orders_monthly AS
SELECT
    d.calendar_year,
    d.calendar_month,
    d.month_name,

    COUNT_BIG(*) AS total_orders,

    SUM(CASE
        WHEN st.order_status = N''delivered'' AND f.delivered_date_key IS NOT NULL THEN 1 ELSE 0
    END) AS delivered_orders,

    SUM(CASE
        WHEN f.delivered_date_key IS NULL THEN 1 ELSE 0
    END) AS not_delivered_orders,

    SUM(CASE
        WHEN st.order_status = N''delivered'' AND f.is_late = 1 THEN 1 ELSE 0
    END) AS late_orders,

    SUM(CASE
        WHEN st.order_status = N''delivered'' AND f.is_late = 0 THEN 1 ELSE 0
    END) AS on_time_orders,

    -- El porcentaje se calcula solo entre pedidos con resultado de entrega.
    CAST(
        100.0 * SUM(CASE WHEN st.order_status = N''delivered'' AND f.is_late = 1 THEN 1 ELSE 0 END)
        / NULLIF(SUM(CASE WHEN st.order_status = N''delivered'' AND f.is_late IN (0, 1) THEN 1 ELSE 0 END), 0)
        AS DECIMAL(6,2)
    ) AS late_percentage,

    SUM(f.order_item_count) AS items_sold,
    SUM(f.merchandise_amount) AS sales_amount,
    SUM(f.freight_amount) AS freight_amount
FROM gold.fact_orders AS f
INNER JOIN gold.dim_date AS d
    ON d.date_key = f.purchase_date_key
INNER JOIN gold.dim_order_status st ON st.status_key=f.status_key
GROUP BY
    d.calendar_year,
    d.calendar_month,
    d.month_name;';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/17_dim_geography.sql
    SET @paso=N'-- Una ciudad de destino dentro de un estado. IBGE aporta estado y región.
IF OBJECT_ID(N''gold.dim_geography'',N''U'') IS NULL
CREATE TABLE gold.dim_geography (
    geography_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    state_abbrev NVARCHAR(2) NOT NULL,
    customer_city NVARCHAR(100) NOT NULL,
    state_id INT NULL,
    state_name NVARCHAR(100) NULL,
    region_abbrev NVARCHAR(2) NULL,
    region_name NVARCHAR(50) NULL,
    CONSTRAINT UQ_dim_geography_estado_ciudad UNIQUE(state_abbrev,customer_city)
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/17_dim_geography.sql
    SET @paso=N'-- En una base ya cargada los campos se completan en la primera carga completa.
IF COL_LENGTH(N''gold.fact_order_items'',N''geography_key'') IS NULL
    ALTER TABLE gold.fact_order_items ADD geography_key INT NULL;
IF COL_LENGTH(N''gold.fact_orders'',N''geography_key'') IS NULL
    ALTER TABLE gold.fact_orders ADD geography_key INT NULL;';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/17_dim_geography.sql
    SET @paso=N'IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N''gold.fact_order_items'') AND name=N''FK_fact_items_geography'')
    ALTER TABLE gold.fact_order_items ADD CONSTRAINT FK_fact_items_geography
        FOREIGN KEY(geography_key) REFERENCES gold.dim_geography(geography_key);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N''gold.fact_orders'') AND name=N''FK_fact_orders_geography'')
    ALTER TABLE gold.fact_orders ADD CONSTRAINT FK_fact_orders_geography
        FOREIGN KEY(geography_key) REFERENCES gold.dim_geography(geography_key);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/18_vistas_para_mineria.sql
    SET @paso=N'-- D1: pedidos distintos con artículos, por día de compra.
CREATE OR ALTER VIEW gold.vw_daily_demand AS
SELECT d.full_date AS ds, COUNT(DISTINCT f.order_id) AS y
FROM gold.dim_date d
LEFT JOIN gold.fact_order_items f ON f.purchase_date_key = d.date_key
WHERE d.full_date BETWEEN ''20170105'' AND ''20180829''
GROUP BY d.full_date;';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/18_vistas_para_mineria.sql
    SET @paso=N'-- D2: una fila por producto con líneas de pedidos entregados.
CREATE OR ALTER VIEW gold.vw_product_profile AS
SELECT p.product_key, p.product_id, p.product_category_name_english,
       COUNT_BIG(*) AS units_sold, SUM(f.price) AS total_sales,
       AVG(f.price) AS avg_price, AVG(f.freight_value) AS avg_freight,
       COUNT(DISTINCT f.order_id) AS order_count
FROM gold.fact_order_items f
JOIN gold.dim_product p ON p.product_key = f.product_key
JOIN gold.dim_order_status s ON s.status_key = f.status_key
WHERE s.order_status = N''delivered''
GROUP BY p.product_key, p.product_id, p.product_category_name_english;';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/18_vistas_para_mineria.sql
    SET @paso=N'-- D3: una fila por pedido. NULL indica que no hay resultado de entrega evaluable.
CREATE OR ALTER VIEW gold.vw_delivery_risk AS
SELECT f.order_id, d.full_date AS purchase_date, g.state_abbrev AS customer_state,
       f.order_item_count AS item_count, f.merchandise_amount, f.freight_amount,
       DATEDIFF(DAY, d.full_date, promised.full_date) AS promised_days,
       CASE WHEN s.order_status = N''delivered''
             AND f.delivered_date_key IS NOT NULL
             AND f.estimated_delivery_date_key IS NOT NULL
            THEN f.is_late ELSE NULL END AS is_late
FROM gold.fact_orders f
JOIN gold.dim_date d ON d.date_key = f.purchase_date_key
JOIN gold.dim_geography g ON g.geography_key = f.geography_key
JOIN gold.dim_order_status s ON s.status_key = f.status_key
LEFT JOIN gold.dim_date promised ON promised.date_key = f.estimated_delivery_date_key;';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/20_resultados_mineria.sql
    SET @paso=N'-- Resultados de minería: una ejecución identifica fecha de corte y configuración.
IF OBJECT_ID(N''gold.model_runs'',N''U'') IS NULL
CREATE TABLE gold.model_runs (
    run_id BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    model_name NVARCHAR(50) NOT NULL,
    created_at_utc DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
    train_from DATE NULL,
    train_to DATE NULL,
    test_from DATE NULL,
    test_to DATE NULL,
    configuration NVARCHAR(MAX) NULL,
    CONSTRAINT CK_model_runs_dates CHECK (
        (train_from IS NULL OR train_to IS NULL OR train_from<=train_to) AND
        (test_from IS NULL OR test_to IS NULL OR test_from<=test_to)
    )
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/20_resultados_mineria.sql
    SET @paso=N'-- Pronósticos: una fecha y ejecución, con valores reales cuando corresponda.
IF OBJECT_ID(N''gold.forecast_results'',N''U'') IS NULL
CREATE TABLE gold.forecast_results (
    run_id BIGINT NOT NULL REFERENCES gold.model_runs(run_id),
    forecast_date DATE NOT NULL,
    sample NVARCHAR(20) NOT NULL,
    observed DECIMAL(18,4) NULL,
    prediction DECIMAL(18,4) NOT NULL,
    lower_bound DECIMAL(18,4) NULL,
    upper_bound DECIMAL(18,4) NULL,
    CONSTRAINT PK_forecast_results PRIMARY KEY(run_id,forecast_date,sample),
    CONSTRAINT CK_forecast_interval CHECK (lower_bound IS NULL OR upper_bound IS NULL OR lower_bound<=upper_bound)
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/20_resultados_mineria.sql
    SET @paso=N'-- Métricas: especificar explícitamente la muestra usada.
IF OBJECT_ID(N''gold.model_metrics'',N''U'') IS NULL
CREATE TABLE gold.model_metrics (
    run_id BIGINT NOT NULL REFERENCES gold.model_runs(run_id),
    sample NVARCHAR(40) NOT NULL,
    metric NVARCHAR(50) NOT NULL,
    metric_value DECIMAL(19,6) NOT NULL,
    CONSTRAINT PK_model_metrics PRIMARY KEY(run_id,sample,metric)
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/20_resultados_mineria.sql
    SET @paso=N'-- Segmentos: identificador estable del producto y valores usados en el perfil.
IF OBJECT_ID(N''gold.product_segments'',N''U'') IS NULL
CREATE TABLE gold.product_segments (
    run_id BIGINT NOT NULL REFERENCES gold.model_runs(run_id),
    product_key INT NOT NULL REFERENCES gold.dim_product(product_key),
    segment INT NOT NULL,
    segment_label NVARCHAR(100) NULL,
    units_sold BIGINT NOT NULL,
    total_sales DECIMAL(19,2) NOT NULL,
    avg_price DECIMAL(19,4) NULL,
    avg_freight DECIMAL(19,4) NULL,
    order_count INT NOT NULL,
    CONSTRAINT PK_product_segments PRIMARY KEY(run_id,product_key)
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/20_resultados_mineria.sql
    SET @paso=N'-- La probabilidad corresponde a la información disponible al momento de compra.
-- Se conserva order_id para relacionar el resultado con un pedido histórico.
IF OBJECT_ID(N''gold.delivery_predictions'',N''U'') IS NULL
CREATE TABLE gold.delivery_predictions (
    run_id BIGINT NOT NULL REFERENCES gold.model_runs(run_id),
    order_id NVARCHAR(50) NOT NULL,
    probability DECIMAL(9,8) NOT NULL,
    predicted BIT NOT NULL,
    observed BIT NULL,
    CONSTRAINT PK_delivery_predictions PRIMARY KEY(run_id,order_id),
    CONSTRAINT CK_delivery_probability CHECK (probability BETWEEN 0 AND 1)
);';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/03_gold/19_procedimiento_oro.sql
    SET @paso=N'-- SCD tipo 1: se conservan las claves existentes al actualizar las dimensiones.
CREATE OR ALTER PROCEDURE gold.cargar_oro @ejecucion_id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    IF @@TRANCOUNT=0 THROW 50021,N''Llama al procedimiento desde etl.cargar_todo.'',1;

    RAISERROR(N''Oro 1/9: preparando fechas y miembros desconocidos...'',10,1) WITH NOWAIT;
    -- La clave cero representa a los miembros desconocidos.
    IF NOT EXISTS(SELECT 1 FROM gold.dim_date WHERE date_key=0)
        INSERT gold.dim_date(date_key,full_date,calendar_year,calendar_quarter,calendar_month,month_name,day_of_month,day_of_week,day_name)
        VALUES(0,''19000101'',1900,1,1,N''Desconocido'',1,1,N''Desconocido'');
    IF NOT EXISTS(SELECT 1 FROM gold.dim_customer WHERE customer_key=0)
    BEGIN
        SET IDENTITY_INSERT gold.dim_customer ON;
        INSERT gold.dim_customer(customer_key,customer_id) VALUES(0,N''__DESCONOCIDO__'');
        SET IDENTITY_INSERT gold.dim_customer OFF;
    END;
    IF NOT EXISTS(SELECT 1 FROM gold.dim_seller WHERE seller_key=0)
    BEGIN
        SET IDENTITY_INSERT gold.dim_seller ON;
        INSERT gold.dim_seller(seller_key,seller_id) VALUES(0,N''__DESCONOCIDO__'');
        SET IDENTITY_INSERT gold.dim_seller OFF;
    END;
    IF NOT EXISTS(SELECT 1 FROM gold.dim_product WHERE product_key=0)
    BEGIN
        SET IDENTITY_INSERT gold.dim_product ON;
        INSERT gold.dim_product(product_key,product_id) VALUES(0,N''__DESCONOCIDO__'');
        SET IDENTITY_INSERT gold.dim_product OFF;
    END;
    IF NOT EXISTS(SELECT 1 FROM gold.dim_order_status WHERE status_key=0)
    BEGIN
        SET IDENTITY_INSERT gold.dim_order_status ON;
        INSERT gold.dim_order_status(status_key,order_status) VALUES(0,N''__DESCONOCIDO__'');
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

        (DATEDIFF(DAY, ''19000101'', @current_date) % 7) + 1,

        -- El nombre depende del idioma configurado en SQL Server.
        DATENAME(WEEKDAY, @current_date)
    );

    SET @current_date = DATEADD(DAY, 1, @current_date);
END;

    RAISERROR(N''Oro 2/9: actualizando estados de pedidos...'',10,1) WITH NOWAIT;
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
    SELECT @ejecucion_id,''gold'',''dim_order_status'',(SELECT COUNT_BIG(*) FROM #dim_order_status),COUNT_BIG(*) FROM gold.dim_order_status;

    RAISERROR(N''Oro 3/9: actualizando productos...'',10,1) WITH NOWAIT;
    -- dim_product: actualizar atributos existentes y añadir claves nuevas.
    SELECT TOP (0) product_id,product_category_name,product_category_name_english,product_name_length,product_description_length,product_photos_qty,product_weight_g,product_length_cm,product_height_cm,product_width_cm INTO #dim_product FROM gold.dim_product;
    INSERT #dim_product (product_id,product_category_name,product_category_name_english,product_name_length,product_description_length,product_photos_qty,product_weight_g,product_length_cm,product_height_cm,product_width_cm)
    SELECT
    p.product_id,
    COALESCE(p.product_category_name,N''Sin categoría''),
    COALESCE(t.product_category_name_english,p.product_category_name,N''Sin categoría''),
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
    SELECT @ejecucion_id,''gold'',''dim_product'',(SELECT COUNT_BIG(*) FROM #dim_product),COUNT_BIG(*) FROM gold.dim_product;

    RAISERROR(N''Oro 4/9: actualizando clientes...'',10,1) WITH NOWAIT;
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
    SELECT @ejecucion_id,''gold'',''dim_customer'',(SELECT COUNT_BIG(*) FROM #dim_customer),COUNT_BIG(*) FROM gold.dim_customer;

    RAISERROR(N''Oro 5/9: actualizando vendedores...'',10,1) WITH NOWAIT;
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
    SELECT @ejecucion_id,''gold'',''dim_seller'',(SELECT COUNT_BIG(*) FROM #dim_seller),COUNT_BIG(*) FROM gold.dim_seller;

    RAISERROR(N''Oro 6/9: actualizando geografía de destino...'',10,1) WITH NOWAIT;
    -- Geografía de destino: estado y ciudad de Olist enriquecidos con IBGE.
    IF NOT EXISTS(SELECT 1 FROM gold.dim_geography WHERE geography_key=0)
    BEGIN
        SET IDENTITY_INSERT gold.dim_geography ON;
        INSERT gold.dim_geography(geography_key,state_abbrev,customer_city,state_name,region_name)
        VALUES(0,N''??'',N''Desconocida'',N''Desconocido'',N''Desconocida'');
        SET IDENTITY_INSERT gold.dim_geography OFF;
    END;
    SELECT DISTINCT c.customer_state AS state_abbrev,
           COALESCE(c.customer_city,N''Sin ciudad'') AS customer_city,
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
    SELECT @ejecucion_id,''gold'',''dim_geography'',
           (SELECT COUNT_BIG(*) FROM #dim_geography),COUNT_BIG(*) FROM gold.dim_geography;
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas)
    SELECT @ejecucion_id,''gold'',''dim_date'',COUNT_BIG(*),COUNT_BIG(*) FROM gold.dim_date;

    RAISERROR(N''Oro 7/9: reemplazando y cargando artículos...'',10,1) WITH NOWAIT;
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
        WHEN o.order_status <> N''delivered'' OR o.order_delivered_customer_date IS NULL OR o.order_estimated_delivery_date IS NULL THEN NULL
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
   AND g.customer_city=COALESCE(c.customer_city,N''Sin ciudad'')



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
    RAISERROR(N''Oro 8/9: cargando pedidos...'',10,1) WITH NOWAIT;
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
        WHEN o.order_status <> N''delivered'' OR o.order_delivered_customer_date IS NULL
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
   AND g.customer_city=COALESCE(c.customer_city,N''Sin ciudad'')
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

    RAISERROR(N''Oro 9/9: comprobando cantidades e importes...'',10,1) WITH NOWAIT;
    -- Conciliación de filas e importes: si falla se revierte toda la carga.
    IF (SELECT COUNT_BIG(*) FROM silver.order_items)<>(SELECT COUNT_BIG(*) FROM gold.fact_order_items)
       OR COALESCE((SELECT SUM(CONVERT(DECIMAL(19,2),price)) FROM silver.order_items),0)
          <>COALESCE((SELECT SUM(CONVERT(DECIMAL(19,2),price)) FROM gold.fact_order_items),0)
       OR COALESCE((SELECT SUM(CONVERT(DECIMAL(19,2),freight_value)) FROM silver.order_items),0)
          <>COALESCE((SELECT SUM(CONVERT(DECIMAL(19,2),freight_value)) FROM gold.fact_order_items),0)
        THROW 50022,N''No coinciden los artículos o importes de Plata y Oro.'',1;
    IF (SELECT COUNT_BIG(*) FROM silver.orders)<>(SELECT COUNT_BIG(*) FROM gold.fact_orders)
        THROW 50023,N''No coinciden los pedidos de Plata y Oro.'',1;

    UPDATE etl.control_carga SET precio=(SELECT SUM(CONVERT(DECIMAL(19,2),price)) FROM silver.order_items),
          flete=(SELECT SUM(CONVERT(DECIMAL(19,2),freight_value)) FROM silver.order_items)
    WHERE ejecucion_id=@ejecucion_id AND capa=''silver'' AND tabla=''order_items'';
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas,precio,flete)
    SELECT @ejecucion_id,''gold'',''fact_order_items'',COUNT_BIG(*),COUNT_BIG(*),
           SUM(CONVERT(DECIMAL(19,2),price)),SUM(CONVERT(DECIMAL(19,2),freight_value))
    FROM gold.fact_order_items;
    INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas)
    SELECT @ejecucion_id,''gold'',''fact_orders'',COUNT_BIG(*),COUNT_BIG(*) FROM gold.fact_orders;
END;';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    -- Origen: sql/00_base_y_esquemas/02_procedimiento_carga_total.sql
    SET @paso=N'-- Ejecutar las tres capas en una transacción y conservar el resultado de cada intento.
CREATE OR ALTER PROCEDURE etl.cargar_todo
    @carpeta_csv NVARCHAR(2000),
    @archivo_json NVARCHAR(2000)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @@TRANCOUNT<>0 THROW 50024,N''Ejecuta la carga fuera de otra transacción.'',1;

    DECLARE @id BIGINT,@etapa VARCHAR(20)=''inicio'',@bloqueo INT;
    INSERT etl.ejecucion(estado,etapa) VALUES(''EN CURSO'',@etapa);
    SET @id=SCOPE_IDENTITY();
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC @bloqueo=sys.sp_getapplock @Resource=N''OlistDW_carga_completa'',
             @LockMode=''Exclusive'',@LockOwner=''Transaction'',@LockTimeout=0;
        IF @bloqueo<0 THROW 50025,N''Ya hay una carga completa en ejecución.'',1;

        SET @etapa=''bronze'';
        RAISERROR(N''Carga completa: iniciando Bronce...'',10,1) WITH NOWAIT;
        EXEC bronze.cargar_fuentes @carpeta_csv=@carpeta_csv,@archivo_json=@archivo_json;
        INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas)
        SELECT @id,''bronze'',''orders'',COUNT_BIG(*),COUNT_BIG(*) FROM bronze.orders_raw
        UNION ALL SELECT @id,''bronze'',''order_items'',COUNT_BIG(*),COUNT_BIG(*) FROM bronze.order_items_raw
        UNION ALL SELECT @id,''bronze'',''customers'',COUNT_BIG(*),COUNT_BIG(*) FROM bronze.customers_raw
        UNION ALL SELECT @id,''bronze'',''products'',COUNT_BIG(*),COUNT_BIG(*) FROM bronze.products_raw
        UNION ALL SELECT @id,''bronze'',''sellers'',COUNT_BIG(*),COUNT_BIG(*) FROM bronze.sellers_raw
        UNION ALL SELECT @id,''bronze'',''product_category_translation'',COUNT_BIG(*),COUNT_BIG(*) FROM bronze.product_category_translation_raw
        UNION ALL SELECT @id,''bronze'',''ibge_states'',COUNT_BIG(*),COUNT_BIG(*) FROM bronze.ibge_states_raw
        UNION ALL SELECT @id,''bronze'',''ibge_json'',COUNT_BIG(*),COUNT_BIG(*) FROM bronze.ibge_json;

        -- Los importes no convertibles se investigan en los rechazos de Plata.
        UPDATE etl.control_carga
        SET precio=(SELECT SUM(TRY_CONVERT(DECIMAL(19,2),NULLIF(LTRIM(RTRIM(price)),N''''))) FROM bronze.order_items_raw),
            flete=(SELECT SUM(TRY_CONVERT(DECIMAL(19,2),NULLIF(LTRIM(RTRIM(freight_value)),N''''))) FROM bronze.order_items_raw)
        WHERE ejecucion_id=@id AND capa=''bronze'' AND tabla=''order_items'';

        SET @etapa=''silver'';
        RAISERROR(N''Carga completa: iniciando Plata...'',10,1) WITH NOWAIT;
        EXEC silver.cargar_plata @ejecucion_id=@id;
        SET @etapa=''gold'';
        RAISERROR(N''Carga completa: iniciando Oro...'',10,1) WITH NOWAIT;
        EXEC gold.cargar_oro @ejecucion_id=@id;

        UPDATE etl.ejecucion SET estado=''OK'',etapa=''fin'',fin=SYSUTCDATETIME() WHERE ejecucion_id=@id;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        UPDATE etl.ejecucion SET estado=''ERROR'',etapa=@etapa,fin=SYSUTCDATETIME(),mensaje=ERROR_MESSAGE()
        WHERE ejecucion_id=@id;
        THROW;
    END CATCH;
    SELECT * FROM etl.ejecucion WHERE ejecucion_id=@id;
    SELECT * FROM etl.control_carga WHERE ejecucion_id=@id ORDER BY capa,tabla;
END;';
    EXEC sys.sp_executesql N'EXEC [OlistDW].sys.sp_executesql @sentencia;', N'@sentencia nvarchar(max)', @sentencia=@paso;

    PRINT N'Iniciando la carga de Bronce, Plata y Oro...';
    EXEC sys.sp_executesql
        N'EXEC [OlistDW].etl.cargar_todo @carpeta_csv=@csv, @archivo_json=@json;',
        N'@csv nvarchar(2000), @json nvarchar(2000)', @csv=@csv, @json=@json;
    PRINT N'Instalacion y carga completa finalizadas.';
END TRY
BEGIN CATCH
    PRINT N'La instalacion se detuvo. Revise el error; puede existir una base parcial.';
    THROW;
END CATCH;
