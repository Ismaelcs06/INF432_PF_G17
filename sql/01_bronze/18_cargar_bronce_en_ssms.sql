USE OlistDW;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF @@TRANCOUNT<>0 THROW 50100,N'Cierra cualquier transacción de esta ventana antes de ejecutar.',1;

-- Sustituye las dos rutas según la computadora donde corre SQL Server.
DECLARE @carpeta_csv NVARCHAR(2000)=N'REEMPLAZAR_CARPETA_CSV';
DECLARE @archivo_json NVARCHAR(2000)=N'REEMPLAZAR_ARCHIVO_JSON';
IF @carpeta_csv LIKE N'REEMPLAZAR%' OR @archivo_json LIKE N'REEMPLAZAR%'
    THROW 50101,N'Completa las rutas de los archivos en las primeras líneas.',1;

-- Cada ejecución manual registra su etapa como PARCIAL.
-- La evidencia de dos cargas completas se obtiene con etl.cargar_todo.
DECLARE @id BIGINT, @bloqueo INT;
INSERT etl.ejecucion(estado,etapa) VALUES('EN CURSO','bronze');
SET @id=SCOPE_IDENTITY();
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC @bloqueo=sys.sp_getapplock @Resource=N'OlistDW_carga_completa',
         @LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=0;
    IF @bloqueo<0 THROW 50104,N'Otra carga sigue activa. Espera a que termine.',1;
    RAISERROR(N'Bronce: cargando los archivos...',10,1) WITH NOWAIT;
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
    UPDATE etl.control_carga
    SET precio=(SELECT SUM(TRY_CONVERT(DECIMAL(19,2),NULLIF(LTRIM(RTRIM(price)),N''))) FROM bronze.order_items_raw),
        flete=(SELECT SUM(TRY_CONVERT(DECIMAL(19,2),NULLIF(LTRIM(RTRIM(freight_value)),N''))) FROM bronze.order_items_raw)
    WHERE ejecucion_id=@id AND capa='bronze' AND tabla='order_items';
    UPDATE etl.ejecucion SET estado='PARCIAL',etapa='bronze',fin=SYSUTCDATETIME()
    WHERE ejecucion_id=@id;
    COMMIT TRANSACTION;
    RAISERROR(N'Etapa bronze completada.',10,1) WITH NOWAIT;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    UPDATE etl.ejecucion SET estado='ERROR',etapa='bronze',
        fin=SYSUTCDATETIME(),mensaje=ERROR_MESSAGE() WHERE ejecucion_id=@id;
    THROW;
END CATCH;
SELECT * FROM etl.ejecucion WHERE ejecucion_id=@id;
SELECT * FROM etl.control_carga WHERE ejecucion_id=@id ORDER BY capa,tabla;
SELECT tabla,tipo,motivo,COUNT_BIG(*) AS cantidad FROM etl.incidencias
WHERE ejecucion_id=@id GROUP BY tabla,tipo,motivo ORDER BY tabla,tipo,motivo;
GO
