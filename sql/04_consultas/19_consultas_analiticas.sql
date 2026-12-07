USE OlistDW;
GO
-- C1 D1: pedidos con artículos por año y mes, incluidos subtotales.
SELECT d.calendar_year, d.calendar_month, GROUPING_ID(d.calendar_year,d.calendar_month) AS nivel,
       COUNT(DISTINCT f.order_id) AS pedidos
FROM gold.fact_order_items f JOIN gold.dim_date d ON d.date_key=f.purchase_date_key
GROUP BY ROLLUP(d.calendar_year,d.calendar_month)
ORDER BY GROUPING(d.calendar_year),d.calendar_year,GROUPING(d.calendar_month),d.calendar_month;
GO
-- C2 D1: evolución mensual de pedidos con artículos.
-- Un mes sin registros queda como NULL: no se ha confirmado cobertura completa.
SELECT calendar_year, calendar_month, pedidos, anterior, pedidos-anterior AS variacion
FROM (
    SELECT calendar_year,calendar_month,pedidos,
           LAG(pedidos) OVER (ORDER BY calendar_year,calendar_month) AS anterior
    FROM (
        SELECT d.calendar_year,d.calendar_month,
               NULLIF(COUNT(DISTINCT f.order_id),0) AS pedidos
        FROM gold.dim_date d
        CROSS JOIN (
            SELECT MIN(fecha.full_date) AS fecha_inicio,
                   MAX(fecha.full_date) AS fecha_fin
            FROM gold.fact_order_items lineas
            JOIN gold.dim_date fecha ON fecha.date_key=lineas.purchase_date_key
        ) limites
        LEFT JOIN gold.fact_order_items f ON f.purchase_date_key=d.date_key
        WHERE d.full_date BETWEEN limites.fecha_inicio AND limites.fecha_fin
        GROUP BY d.calendar_year,d.calendar_month
    ) m
) t ORDER BY calendar_year,calendar_month
OPTION (MAXDOP 1);
GO
-- C3 D2: categorías más vendidas por región del comprador.
SELECT region_name, categoria, ventas, posicion FROM (
    SELECT c.region_name, COALESCE(p.product_category_name_english,p.product_category_name,N'Sin categoría') AS categoria,
           SUM(f.price) AS ventas,
           DENSE_RANK() OVER(PARTITION BY c.region_name ORDER BY SUM(f.price) DESC) AS posicion
    FROM gold.fact_order_items f
    JOIN gold.dim_geography c ON c.geography_key=f.geography_key
    JOIN gold.dim_product p ON p.product_key=f.product_key
    JOIN gold.dim_order_status s ON s.status_key=f.status_key
    WHERE s.order_status=N'delivered'
    GROUP BY c.region_name,COALESCE(p.product_category_name_english,p.product_category_name,N'Sin categoría')
) t WHERE posicion<=5 ORDER BY region_name,posicion;
GO
-- C4 D2: ventas entregadas por región y año con subtotales.
SELECT c.region_name,d.calendar_year,GROUPING_ID(c.region_name,d.calendar_year) AS nivel,
       SUM(f.price) AS ventas,SUM(f.freight_value) AS flete
FROM gold.fact_order_items f
JOIN gold.dim_geography c ON c.geography_key=f.geography_key
JOIN gold.dim_date d ON d.date_key=f.purchase_date_key
JOIN gold.dim_order_status s ON s.status_key=f.status_key
WHERE s.order_status=N'delivered'
GROUP BY CUBE(c.region_name,d.calendar_year)
ORDER BY GROUPING(c.region_name),c.region_name,GROUPING(d.calendar_year),d.calendar_year;
GO
-- C5 D3: tasas por región y tasa nacional ponderada por pedidos evaluables.
SELECT region_name,evaluables,tardios,
       CAST(100.0*tardios/NULLIF(evaluables,0) AS DECIMAL(8,2)) AS tasa_region,
       CAST(100.0*SUM(tardios) OVER()/NULLIF(SUM(evaluables) OVER(),0) AS DECIMAL(8,2)) AS tasa_nacional
FROM (
    SELECT c.region_name,COUNT_BIG(*) AS evaluables,
           SUM(CONVERT(BIGINT,f.is_late)) AS tardios
    FROM gold.fact_orders f
    JOIN gold.dim_geography c ON c.geography_key=f.geography_key
    JOIN gold.dim_order_status s ON s.status_key=f.status_key
    WHERE s.order_status=N'delivered' AND f.is_late IS NOT NULL
          AND f.delivered_date_key IS NOT NULL AND f.estimated_delivery_date_key IS NOT NULL
    GROUP BY c.region_name
) t ORDER BY tasa_region DESC;
GO
