USE OlistDW;
GO

-- Conservar el documento JSON original de IBGE además de sus 27 registros expandidos.
IF OBJECT_ID(N'bronze.ibge_json',N'U') IS NULL
CREATE TABLE bronze.ibge_json (contenido NVARCHAR(MAX) NOT NULL CHECK (ISJSON(contenido)=1));
GO

-- Instalar una sola vez en SSMS. Las rutas se indican al ejecutar el procedimiento.
-- SQL Server debe tener permiso de lectura sobre ambos archivos.
CREATE OR ALTER PROCEDURE bronze.cargar_fuentes
    @carpeta_csv NVARCHAR(2000),
    @archivo_json NVARCHAR(2000)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NULLIF(LTRIM(RTRIM(@carpeta_csv)), N'') IS NULL
       OR NULLIF(LTRIM(RTRIM(@archivo_json)), N'') IS NULL
        THROW 50001, N'Indica la carpeta de CSV y la ruta del JSON.', 1;

    IF RIGHT(@carpeta_csv, 1) NOT IN (N'\', N'/')
        SET @carpeta_csv += N'\';

    DECLARE @archivos TABLE (orden INT, tabla SYSNAME, archivo NVARCHAR(200), terminador VARCHAR(10));
    INSERT @archivos VALUES
        (1, N'orders_raw', N'olist_orders_dataset.csv', '0x0a'),
        (2, N'order_items_raw', N'olist_order_items_dataset.csv', '0x0a'),
        (3, N'customers_raw', N'olist_customers_dataset.csv', '0x0a'),
        (4, N'products_raw', N'olist_products_dataset.csv', '0x0a'),
        (5, N'sellers_raw', N'olist_sellers_dataset.csv', '0x0a'),
        (6, N'product_category_translation_raw', N'product_category_name_translation.csv', '0x0d0a');

    DECLARE @i INT = 1, @tabla SYSNAME, @archivo NVARCHAR(200),
            @terminador VARCHAR(10), @sql NVARCHAR(MAX), @json NVARCHAR(MAX);

    BEGIN TRY
        BEGIN TRANSACTION;
        WHILE @i <= 6
        BEGIN
            SELECT @tabla = tabla, @archivo = archivo, @terminador = terminador
            FROM @archivos WHERE orden = @i;

            -- Las tablas de Bronce se sustituyen dentro de la misma transacción.
            SET @sql = N'DELETE FROM bronze.' + QUOTENAME(@tabla) + N';';
            EXEC sys.sp_executesql @sql;
            SET @sql = N'BULK INSERT bronze.' + QUOTENAME(@tabla)
                + N' FROM ''' + REPLACE(@carpeta_csv + @archivo, N'''', N'''''') + N'''
                  WITH (FORMAT = ''CSV'', FIRSTROW = 2, FIELDTERMINATOR = '','',
                        ROWTERMINATOR = ''' + @terminador + N''', CODEPAGE = ''65001'',
                        KEEPNULLS, MAXERRORS = 0, TABLOCK);';
            EXEC sys.sp_executesql @sql;

            SET @sql = N'IF NOT EXISTS (SELECT 1 FROM bronze.' + QUOTENAME(@tabla)
                     + N') THROW 50002, N''Archivo CSV vacío.'', 1;';
            EXEC sys.sp_executesql @sql;
            SET @i += 1;
        END;

        SET @sql = N'SELECT @contenido = BulkColumn FROM OPENROWSET(BULK '''
                 + REPLACE(@archivo_json, N'''', N'''''') +
                 N''', SINGLE_CLOB, CODEPAGE = ''65001'') AS archivo;';
        EXEC sys.sp_executesql @sql, N'@contenido NVARCHAR(MAX) OUTPUT', @contenido = @json OUTPUT;
        IF ISJSON(@json) <> 1 OR @json IS NULL
            THROW 50003, N'El archivo IBGE no contiene JSON válido.', 1;

        DELETE FROM bronze.ibge_json;
        INSERT bronze.ibge_json(contenido) VALUES(@json);
        DELETE FROM bronze.ibge_states_raw;
        INSERT bronze.ibge_states_raw (id, sigla, nome, regiao_id, regiao_sigla, regiao_nome)
        SELECT id, sigla, nome, regiao_id, regiao_sigla, regiao_nome
        FROM OPENJSON(@json)
        WITH (
            id NVARCHAR(20) '$.id',
            sigla NVARCHAR(10) '$.sigla',
            nome NVARCHAR(100) '$.nome',
            regiao_id NVARCHAR(20) '$.regiao.id',
            regiao_sigla NVARCHAR(10) '$.regiao.sigla',
            regiao_nome NVARCHAR(100) '$.regiao.nome'
        );
        IF NOT EXISTS (SELECT 1 FROM bronze.ibge_states_raw)
            THROW 50004, N'El JSON no contiene estados.', 1;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT N'orders_raw' AS tabla, COUNT_BIG(*) AS filas FROM bronze.orders_raw
    UNION ALL SELECT N'order_items_raw', COUNT_BIG(*) FROM bronze.order_items_raw
    UNION ALL SELECT N'customers_raw', COUNT_BIG(*) FROM bronze.customers_raw
    UNION ALL SELECT N'products_raw', COUNT_BIG(*) FROM bronze.products_raw
    UNION ALL SELECT N'sellers_raw', COUNT_BIG(*) FROM bronze.sellers_raw
    UNION ALL SELECT N'product_category_translation_raw', COUNT_BIG(*) FROM bronze.product_category_translation_raw
    UNION ALL SELECT N'ibge_states_raw', COUNT_BIG(*) FROM bronze.ibge_states_raw;
END;
GO
