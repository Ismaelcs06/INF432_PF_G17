USE OlistDW;
GO

-- Crear la tabla una vez. El procedimiento bronze.cargar_fuentes carga el JSON.
CREATE TABLE bronze.ibge_states_raw (
    id NVARCHAR(20),
    sigla NVARCHAR(10),
    nome NVARCHAR(100),
    regiao_id NVARCHAR(20),
    regiao_sigla NVARCHAR(10),
    regiao_nome NVARCHAR(100)
);
GO
