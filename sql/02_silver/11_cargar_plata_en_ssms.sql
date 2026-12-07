USE OlistDW;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF @@TRANCOUNT<>0 THROW 50100,N'Cierra cualquier transacción de esta ventana antes de ejecutar.',1;


-- Cada ejecución manual registra su etapa como PARCIAL.
-- La evidencia de dos cargas completas se obtiene con etl.cargar_todo.
DECLARE @id BIGINT, @bloqueo INT;
INSERT etl.ejecucion(estado,etapa) VALUES('EN CURSO','silver');
SET @id=SCOPE_IDENTITY();
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC @bloqueo=sys.sp_getapplock @Resource=N'OlistDW_carga_completa',
         @LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=0;
    IF @bloqueo<0 THROW 50104,N'Otra carga sigue activa. Espera a que termine.',1;
    IF NOT EXISTS (SELECT 1 FROM bronze.orders_raw) OR NOT EXISTS (SELECT 1 FROM bronze.order_items_raw)
        THROW 50102,N'Primero carga y verifica las tablas de Bronce.',1;
    EXEC silver.cargar_plata @ejecucion_id=@id;
    UPDATE etl.ejecucion SET estado='PARCIAL',etapa='silver',fin=SYSUTCDATETIME()
    WHERE ejecucion_id=@id;
    COMMIT TRANSACTION;
    RAISERROR(N'Etapa silver completada.',10,1) WITH NOWAIT;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    UPDATE etl.ejecucion SET estado='ERROR',etapa='silver',
        fin=SYSUTCDATETIME(),mensaje=ERROR_MESSAGE() WHERE ejecucion_id=@id;
    THROW;
END CATCH;
SELECT * FROM etl.ejecucion WHERE ejecucion_id=@id;
SELECT * FROM etl.control_carga WHERE ejecucion_id=@id ORDER BY capa,tabla;
SELECT tabla,tipo,motivo,COUNT_BIG(*) AS cantidad FROM etl.incidencias
WHERE ejecucion_id=@id GROUP BY tabla,tipo,motivo ORDER BY tabla,tipo,motivo;
GO
