USE OlistDW;
GO
-- Una fila por intento. El estado 'ERROR' se conserva aunque la carga se revierta.
IF OBJECT_ID(N'etl.ejecucion', N'U') IS NULL
CREATE TABLE etl.ejecucion (
    ejecucion_id BIGINT IDENTITY(1,1) PRIMARY KEY,
    inicio DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
    fin DATETIME2(0) NULL,
    estado VARCHAR(20) NOT NULL,
    etapa VARCHAR(20) NULL,
    mensaje NVARCHAR(2048) NULL
);
GO
IF OBJECT_ID(N'etl.control_carga', N'U') IS NULL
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
);
GO
IF OBJECT_ID(N'etl.incidencias', N'U') IS NULL
CREATE TABLE etl.incidencias (
    incidencia_id BIGINT IDENTITY(1,1) PRIMARY KEY,
    ejecucion_id BIGINT NOT NULL REFERENCES etl.ejecucion(ejecucion_id),
    tabla SYSNAME NOT NULL,
    tipo VARCHAR(12) NOT NULL,
    clave NVARCHAR(255) NULL,
    motivo NVARCHAR(300) NOT NULL,
    fila_original NVARCHAR(MAX) NULL
);
GO
