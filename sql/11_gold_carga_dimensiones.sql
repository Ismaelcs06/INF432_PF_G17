-- Selecciona la base de datos del proyecto.
USE OlistDW;
GO

-- Variables para encontrar y recorrer las fechas del calendario.
DECLARE @min_date DATE;
DECLARE @max_date DATE;
DECLARE @current_date DATE;

-- Reúne las fechas de pedidos y envíos para encontrar
-- el primer y último día que debe cubrir la dimensión de fechas.
SELECT
    @min_date = MIN(date_value),
    @max_date = MAX(date_value)
FROM (
    SELECT CONVERT(DATE, order_purchase_timestamp) AS date_value
    FROM silver.orders

    UNION ALL
    SELECT CONVERT(DATE, order_approved_at)
    FROM silver.orders

    UNION ALL
    SELECT CONVERT(DATE, order_delivered_carrier_date)
    FROM silver.orders

    UNION ALL
    SELECT CONVERT(DATE, order_delivered_customer_date)
    FROM silver.orders

    UNION ALL
    SELECT CONVERT(DATE, order_estimated_delivery_date)
    FROM silver.orders

    UNION ALL
    SELECT CONVERT(DATE, shipping_limit_date)
    FROM silver.order_items
) AS source_dates;

-- El recorrido empieza en la fecha mínima encontrada.
SET @current_date = @min_date;

-- Inserta una fila en gold.dim_date por cada día del intervalo.
WHILE @current_date <= @max_date
BEGIN
    INSERT INTO gold.dim_date (
        date_key,
        full_date,
        calendar_year,
        calendar_quarter,
        calendar_month,
        month_name,
        day_of_month,
        day_of_week,
        day_name
    )
    VALUES (
        -- Clave con formato AAAAMMDD, por ejemplo 20180125.
        CONVERT(INT, CONVERT(CHAR(8), @current_date, 112)),

        -- Fecha completa y sus atributos de calendario.
        @current_date,
        YEAR(@current_date),
        DATEPART(QUARTER, @current_date),
        MONTH(@current_date),
        DATENAME(MONTH, @current_date),
        DAY(@current_date),

        -- Calcula el día de la semana: lunes = 1 y domingo = 7.
        (DATEDIFF(DAY, '19000101', @current_date) % 7) + 1,

        -- El nombre depende del idioma configurado en SQL Server.
        DATENAME(WEEKDAY, @current_date)
    );

    -- Avanza un día para la siguiente iteración del ciclo.
    SET @current_date = DATEADD(DAY, 1, @current_date);
END;

-- Inserta cada estado de pedido una sola vez.
INSERT INTO gold.dim_order_status (order_status)
SELECT DISTINCT order_status
FROM silver.orders
WHERE order_status IS NOT NULL;

-- Copia los productos y agrega su traducción de categoría al inglés.
-- LEFT JOIN mantiene los productos aunque no tengan traducción.
INSERT INTO gold.dim_product (
    product_id,
    product_category_name,
    product_category_name_english,
    product_name_length,
    product_description_length,
    product_photos_qty,
    product_weight_g,
    product_length_cm,
    product_height_cm,
    product_width_cm
)
SELECT
    p.product_id,
    p.product_category_name,
    t.product_category_name_english,
    p.product_name_length,
    p.product_description_length,
    p.product_photos_qty,
    p.product_weight_g,
    p.product_length_cm,
    p.product_height_cm,
    p.product_width_cm
FROM silver.products AS p
LEFT JOIN silver.product_category_translation AS t
    ON p.product_category_name = t.product_category_name;

-- Copia los clientes y agrega los datos de estado y región desde IBGE.
-- UPPER estandariza las siglas antes de compararlas.
-- LEFT JOIN conserva al cliente aunque no haya coincidencia en IBGE.
INSERT INTO gold.dim_customer (
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    customer_city,
    state_id,
    state_abbrev,
    state_name,
    region_abbrev,
    region_name
)
SELECT
    c.customer_id,
    c.customer_unique_id,
    c.customer_zip_code_prefix,
    c.customer_city,
    s.state_id,
    s.state_abbrev,
    s.state_name,
    s.region_abbrev,
    s.region_name
FROM silver.customers AS c
LEFT JOIN silver.ibge_states AS s
    ON UPPER(c.customer_state) = UPPER(s.state_abbrev);

-- Copia los vendedores y agrega los datos de estado y región desde IBGE.
-- LEFT JOIN conserva al vendedor aunque no haya coincidencia en IBGE.
INSERT INTO gold.dim_seller (
    seller_id,
    seller_zip_code_prefix,
    seller_city,
    state_id,
    state_abbrev,
    state_name,
    region_abbrev,
    region_name
)
SELECT
    v.seller_id,
    v.seller_zip_code_prefix,
    v.seller_city,
    s.state_id,
    s.state_abbrev,
    s.state_name,
    s.region_abbrev,
    s.region_name
FROM silver.sellers AS v
LEFT JOIN silver.ibge_states AS s
    ON UPPER(v.seller_state) = UPPER(s.state_abbrev);