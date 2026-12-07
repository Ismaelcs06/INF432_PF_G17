USE OlistDW;
GO
-- Resumen de intentos. Las horas se guardan en UTC.
SELECT ejecucion_id,inicio,fin,estado,etapa,mensaje
FROM etl.ejecucion ORDER BY ejecucion_id DESC;

-- Comparación de las últimas dos ejecuciones exitosas.
DECLARE @actual BIGINT=(SELECT MAX(ejecucion_id) FROM etl.ejecucion WHERE estado='OK');
DECLARE @anterior BIGINT=(SELECT MAX(ejecucion_id) FROM etl.ejecucion WHERE estado='OK' AND ejecucion_id<@actual);
SELECT @anterior AS ejecucion_anterior,@actual AS ejecucion_actual,
       a.capa,a.tabla,a.leidas,a.cargadas,a.rechazadas,
       b.cargadas AS cargadas_anteriores,a.cargadas-b.cargadas AS diferencia_filas,
       a.precio,a.flete,a.precio-b.precio AS diferencia_precio,a.flete-b.flete AS diferencia_flete
FROM etl.control_carga a
LEFT JOIN etl.control_carga b ON b.ejecucion_id=@anterior AND b.capa=a.capa AND b.tabla=a.tabla
WHERE a.ejecucion_id=@actual ORDER BY a.capa,a.tabla;

-- Los avisos son filas conservadas. Los rechazos incluyen el motivo y la fila original.
SELECT tabla,tipo,motivo,COUNT_BIG(*) AS cantidad
FROM etl.incidencias WHERE ejecucion_id=@actual
GROUP BY tabla,tipo,motivo ORDER BY tabla,tipo,motivo;

SELECT tabla,clave,motivo,fila_original
FROM etl.incidencias WHERE ejecucion_id=@actual AND tipo='Rechazo'
ORDER BY tabla,incidencia_id;
GO
