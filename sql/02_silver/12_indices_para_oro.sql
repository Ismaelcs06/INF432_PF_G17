USE OlistDW;
GO

-- Índices para unir las líneas con sus pedidos y agrupar por pedido.
-- Se crean una sola vez y permiten claves repetidas para que Plata registre
-- los duplicados siguiendo sus reglas de calidad.
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id=OBJECT_ID(N'silver.orders')
      AND name=N'IX_silver_orders_order_id'
)
    CREATE NONCLUSTERED INDEX IX_silver_orders_order_id
    ON silver.orders(order_id);
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id=OBJECT_ID(N'silver.order_items')
      AND name=N'IX_silver_order_items_order_id'
)
    CREATE NONCLUSTERED INDEX IX_silver_order_items_order_id
    ON silver.order_items(order_id);
GO
