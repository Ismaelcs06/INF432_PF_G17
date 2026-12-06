USE OlistDW;
GO
-- creacion de tabla para los datos del JSON
CREATE TABLE bronze.ibge_states_raw (
    id NVARCHAR(20),
    sigla NVARCHAR(10),
    nome NVARCHAR(100),
    regiao_id NVARCHAR(20),
    regiao_sigla NVARCHAR(10),
    regiao_nome NVARCHAR(100)
);
--carga del JSON para 
USE OlistDW;
GO

DECLARE @json NVARCHAR(MAX);

SELECT @json = BulkColumn
FROM OPENROWSET(
    BULK 'D:\UNIVERSIDAD\8vo Semestre 3ra parte\sOPORTE\PROYECTO FINAL\INF432_PF_G17\data\source\ibge_states.json',
    SINGLE_CLOB,
    CODEPAGE = '65001'
) AS archivo;

INSERT INTO bronze.ibge_states_raw (
    id, sigla, nome, regiao_id, regiao_sigla, regiao_nome
)
SELECT
    id, sigla, nome, regiao_id, regiao_sigla, regiao_nome
FROM OPENJSON(@json)
WITH (
    id NVARCHAR(20) '$.id',
    sigla NVARCHAR(10) '$.sigla',
    nome NVARCHAR(100) '$.nome',
    regiao_id NVARCHAR(20) '$.regiao.id',
    regiao_sigla NVARCHAR(10) '$.regiao.sigla',
    regiao_nome NVARCHAR(100) '$.regiao.nome'
);

-- Consulta para ver los datos
SELECT COUNT(*) AS estados_importados
FROM bronze.ibge_states_raw;