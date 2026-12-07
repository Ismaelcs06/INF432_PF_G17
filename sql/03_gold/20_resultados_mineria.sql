USE OlistDW;
GO
-- Resultados de minería: una ejecución identifica fecha de corte y configuración.
IF OBJECT_ID(N'gold.model_runs',N'U') IS NULL
CREATE TABLE gold.model_runs (
    run_id BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    model_name NVARCHAR(50) NOT NULL,
    created_at_utc DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
    train_from DATE NULL,
    train_to DATE NULL,
    test_from DATE NULL,
    test_to DATE NULL,
    configuration NVARCHAR(MAX) NULL,
    CONSTRAINT CK_model_runs_dates CHECK (
        (train_from IS NULL OR train_to IS NULL OR train_from<=train_to) AND
        (test_from IS NULL OR test_to IS NULL OR test_from<=test_to)
    )
);
GO
-- Pronósticos: una fecha y ejecución, con valores reales cuando corresponda.
IF OBJECT_ID(N'gold.forecast_results',N'U') IS NULL
CREATE TABLE gold.forecast_results (
    run_id BIGINT NOT NULL REFERENCES gold.model_runs(run_id),
    forecast_date DATE NOT NULL,
    sample NVARCHAR(20) NOT NULL,
    observed DECIMAL(18,4) NULL,
    prediction DECIMAL(18,4) NOT NULL,
    lower_bound DECIMAL(18,4) NULL,
    upper_bound DECIMAL(18,4) NULL,
    CONSTRAINT PK_forecast_results PRIMARY KEY(run_id,forecast_date,sample),
    CONSTRAINT CK_forecast_interval CHECK (lower_bound IS NULL OR upper_bound IS NULL OR lower_bound<=upper_bound)
);
GO
-- Métricas: especificar explícitamente la muestra usada.
IF OBJECT_ID(N'gold.model_metrics',N'U') IS NULL
CREATE TABLE gold.model_metrics (
    run_id BIGINT NOT NULL REFERENCES gold.model_runs(run_id),
    sample NVARCHAR(40) NOT NULL,
    metric NVARCHAR(50) NOT NULL,
    metric_value DECIMAL(19,6) NOT NULL,
    CONSTRAINT PK_model_metrics PRIMARY KEY(run_id,sample,metric)
);
GO
-- Segmentos: identificador estable del producto y valores usados en el perfil.
IF OBJECT_ID(N'gold.product_segments',N'U') IS NULL
CREATE TABLE gold.product_segments (
    run_id BIGINT NOT NULL REFERENCES gold.model_runs(run_id),
    product_key INT NOT NULL REFERENCES gold.dim_product(product_key),
    segment INT NOT NULL,
    segment_label NVARCHAR(100) NULL,
    units_sold BIGINT NOT NULL,
    total_sales DECIMAL(19,2) NOT NULL,
    avg_price DECIMAL(19,4) NULL,
    avg_freight DECIMAL(19,4) NULL,
    order_count INT NOT NULL,
    CONSTRAINT PK_product_segments PRIMARY KEY(run_id,product_key)
);
GO
-- La probabilidad corresponde a la información disponible al momento de compra.
-- Se conserva order_id para relacionar el resultado con un pedido histórico.
IF OBJECT_ID(N'gold.delivery_predictions',N'U') IS NULL
CREATE TABLE gold.delivery_predictions (
    run_id BIGINT NOT NULL REFERENCES gold.model_runs(run_id),
    order_id NVARCHAR(50) NOT NULL,
    probability DECIMAL(9,8) NOT NULL,
    predicted BIT NOT NULL,
    observed BIT NULL,
    CONSTRAINT PK_delivery_predictions PRIMARY KEY(run_id,order_id),
    CONSTRAINT CK_delivery_probability CHECK (probability BETWEEN 0 AND 1)
);
GO
