USE OlistDW;
GO

CREATE TABLE silver.ibge_states (
    state_id INT,
    state_abbrev NVARCHAR(2),
    state_name NVARCHAR(100),
    region_id INT,
    region_abbrev NVARCHAR(2),
    region_name NVARCHAR(50)
);
GO
