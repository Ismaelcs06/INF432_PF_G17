USE OlistDW;
GO
-- Diccionario físico de Oro: tablas, columnas, tipos y nulabilidad.
-- La descripción de negocio y el mapeo desde Plata se completan en el informe.
SELECT s.name AS esquema,t.name AS tabla,c.column_id AS orden,c.name AS columna,
       ty.name AS tipo,
       CASE WHEN ty.name IN ('nvarchar','nchar') AND c.max_length<>-1 THEN c.max_length/2
            ELSE c.max_length END AS longitud,
       c.precision,c.scale,c.is_nullable AS permite_null,c.is_identity AS autoincremental
FROM sys.tables t JOIN sys.schemas s ON s.schema_id=t.schema_id
JOIN sys.columns c ON c.object_id=t.object_id
JOIN sys.types ty ON ty.user_type_id=c.user_type_id
WHERE s.name=N'gold' ORDER BY t.name,c.column_id;

-- Claves foráneas existentes en el modelo.
SELECT fk.name AS clave_foranea,OBJECT_SCHEMA_NAME(fk.parent_object_id) AS esquema,
       OBJECT_NAME(fk.parent_object_id) AS tabla,COL_NAME(fkc.parent_object_id,fkc.parent_column_id) AS columna,
       OBJECT_NAME(fk.referenced_object_id) AS tabla_referenciada,
       COL_NAME(fkc.referenced_object_id,fkc.referenced_column_id) AS columna_referenciada
FROM sys.foreign_keys fk JOIN sys.foreign_key_columns fkc ON fkc.constraint_object_id=fk.object_id
WHERE OBJECT_SCHEMA_NAME(fk.parent_object_id)=N'gold'
ORDER BY tabla,clave_foranea,fkc.constraint_column_id;

-- Índices de las tablas de Oro.
SELECT OBJECT_NAME(i.object_id) AS tabla,i.name AS indice,i.type_desc,i.is_primary_key,i.is_unique
FROM sys.indexes i JOIN sys.tables t ON t.object_id=i.object_id
WHERE SCHEMA_NAME(t.schema_id)=N'gold' AND i.name IS NOT NULL
ORDER BY tabla,indice;
GO
