USE OlistDW;
GO
-- Ejecutar las tres capas en una transacción y conservar el resultado de cada intento.
CREATE OR ALTER PROCEDURE etl.cargar_todo
    @carpeta_csv NVARCHAR(2000),
    @archivo_json NVARCHAR(2000)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @@TRANCOUNT<>0 THROW 50024,N'Ejecuta la carga fuera de otra transacción.',1;

    DECLARE @id BIGINT,@etapa VARCHAR(20)='inicio',@bloqueo INT;
    INSERT etl.ejecucion(estado,etapa) VALUES('EN CURSO',@etapa);
    SET @id=SCOPE_IDENTITY();
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC @bloqueo=sys.sp_getapplock @Resource=N'OlistDW_carga_completa',
             @LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=0;
        IF @bloqueo<0 THROW 50025,N'Ya hay una carga completa en ejecución.',1;

        SET @etapa='bronze';
        RAISERROR(N'Carga completa: iniciando Bronce...',10,1) WITH NOWAIT;
        EXEC bronze.cargar_fuentes @carpeta_csv=@carpeta_csv,@archivo_json=@archivo_json;
        INSERT etl.control_carga(ejecucion_id,capa,tabla,leidas,cargadas)
        SELECT @id,'bronze','orders',COUNT_BIG(*),COUNT_BIG(*) FROM bronze.orders_raw
        UNION ALL SELECT @id,'bronze','order_items',COUNT_BIG(*),COUNT_BIG(*) FROM bronze.order_items_raw
        UNION ALL SELECT @id,'bronze','customers',COUNT_BIG(*),COUNT_BIG(*) FROM bronze.customers_raw
        UNION ALL SELECT @id,'bronze','products',COUNT_BIG(*),COUNT_BIG(*) FROM bronze.products_raw
        UNION ALL SELECT @id,'bronze','sellers',COUNT_BIG(*),COUNT_BIG(*) FROM bronze.sellers_raw
        UNION ALL SELECT @id,'bronze','product_category_translation',COUNT_BIG(*),COUNT_BIG(*) FROM bronze.product_category_translation_raw
        UNION ALL SELECT @id,'bronze','ibge_states',COUNT_BIG(*),COUNT_BIG(*) FROM bronze.ibge_states_raw
        UNION ALL SELECT @id,'bronze','ibge_json',COUNT_BIG(*),COUNT_BIG(*) FROM bronze.ibge_json;

        -- Los importes no convertibles se investigan en los rechazos de Plata.
        UPDATE etl.control_carga
        SET precio=(SELECT SUM(TRY_CONVERT(DECIMAL(19,2),NULLIF(LTRIM(RTRIM(price)),N''))) FROM bronze.order_items_raw),
            flete=(SELECT SUM(TRY_CONVERT(DECIMAL(19,2),NULLIF(LTRIM(RTRIM(freight_value)),N''))) FROM bronze.order_items_raw)
        WHERE ejecucion_id=@id AND capa='bronze' AND tabla='order_items';

        SET @etapa='silver';
        RAISERROR(N'Carga completa: iniciando Plata...',10,1) WITH NOWAIT;
        EXEC silver.cargar_plata @ejecucion_id=@id;
        SET @etapa='gold';
        RAISERROR(N'Carga completa: iniciando Oro...',10,1) WITH NOWAIT;
        EXEC gold.cargar_oro @ejecucion_id=@id;

        UPDATE etl.ejecucion SET estado='OK',etapa='fin',fin=SYSUTCDATETIME() WHERE ejecucion_id=@id;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        UPDATE etl.ejecucion SET estado='ERROR',etapa=@etapa,fin=SYSUTCDATETIME(),mensaje=ERROR_MESSAGE()
        WHERE ejecucion_id=@id;
        THROW;
    END CATCH;
    SELECT * FROM etl.ejecucion WHERE ejecucion_id=@id;
    SELECT * FROM etl.control_carga WHERE ejecucion_id=@id ORDER BY capa,tabla;
END;
GO
