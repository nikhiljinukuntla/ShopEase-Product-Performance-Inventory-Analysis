-- ============================================================================
-- ShopEase E-commerce Analytics
-- Script 03: Inventory Health, Turnover & Risk Analysis
-- ============================================================================
-- Business Questions answered:
--   • Which products are at risk of stock-out while still selling well?
--   • What is the current inventory value and where is it concentrated?
--   • Inventory turnover proxy by product / category
--   • Reorder recommendations for Class A items
--   • Dead / slow-moving stock identification
-- ============================================================================

USE shopease_analytics;

-- ------------------------------------------------------------
-- 1. Inventory Status Overview
-- ------------------------------------------------------------
SELECT 
    stock_status,
    COUNT(*) AS product_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS pct_of_skus,
    ROUND(SUM(stock_quantity * unit_cost)/100000, 2) AS inventory_value_lakhs
FROM dim_inventory
GROUP BY stock_status
ORDER BY FIELD(stock_status, 'Out of Stock', 'Low Stock', 'Healthy');
-- ------------------------------------------------------------
-- 2. Inventory Value by Category & Warehouse
-- ------------------------------------------------------------
SELECT 
    p.category,
    i.warehouse,
    COUNT(*) AS skus,
    SUM(i.stock_quantity) AS total_units_on_hand,
    ROUND(SUM(i.stock_quantity * i.unit_cost)/100000, 2) AS value_lakhs
FROM dim_inventory i
JOIN dim_products p ON i.product_id = p.product_id
GROUP BY p.category, i.warehouse
ORDER BY p.category, value_lakhs DESC;




-- ------------------------------------------------------------
-- 3. High-Velocity Products Currently at Risk
--    (sold well but Low Stock or Out of Stock)
-- ------------------------------------------------------------
WITH sales_total AS (
    -- whole-period velocity (Jan 2024 - Dec 2025), Delivered orders only
    SELECT
        oi.product_id,
        SUM(oi.quantity)             AS units_sold,
        ROUND(SUM(oi.line_total), 0) AS revenue
    FROM fact_order_items oi
    JOIN fact_orders o ON oi.order_id = o.order_id
    WHERE o.order_status = 'Delivered'
    GROUP BY oi.product_id
),
ranked_sales AS (
    SELECT
        product_id, units_sold, revenue,
        NTILE(4) OVER (ORDER BY units_sold DESC) AS velocity_quartile
    FROM sales_total
)
SELECT
    p.product_name, p.category, p.brand,
    r.units_sold, r.revenue,
    i.stock_quantity, i.reorder_point, i.stock_status, i.warehouse,
    CASE
        WHEN i.stock_quantity = 0 THEN 'URGENT - Stockout'
        WHEN i.stock_quantity <= i.reorder_point THEN 'Reorder Now'
        ELSE 'Monitor'
    END AS action
FROM ranked_sales r
JOIN dim_products p  ON r.product_id = p.product_id
JOIN dim_inventory i ON r.product_id = i.product_id
WHERE r.velocity_quartile = 1
  AND i.stock_status IN ('Low Stock', 'Out of Stock')
ORDER BY r.revenue DESC
LIMIT 30;



-- ------------------------------------------------------------
-- 4. Inventory Turnover Proxy
--    Turnover ≈ Total COGS / Current Inventory Value
--    (True turnover needs average inventory; this is a useful proxy)
-- ------------------------------------------------------------
SELECT
    p.category,
    COUNT(DISTINCT p.product_id) AS skus,
    ROUND(SUM(COALESCE(pp.total_cogs, 0)) / 2 / 10000000, 2) AS annual_cogs_cr,
    ROUND(SUM(i.stock_quantity * i.unit_cost) / 10000000, 2) AS inv_value_cr,
    ROUND(SUM(COALESCE(pp.total_cogs, 0)) / 2
          / NULLIF(SUM(i.stock_quantity * i.unit_cost), 0), 2) AS annual_turnover_proxy
FROM dim_inventory i
JOIN dim_products p ON i.product_id = p.product_id
LEFT JOIN vw_product_performance pp ON i.product_id = pp.product_id
GROUP BY p.category
ORDER BY annual_turnover_proxy DESC;



-- ------------------------------------------------------------
-- 5. Slow-Moving / Potential Dead Stock
--    Products with very low or zero sales but still holding inventory
-- ------------------------------------------------------------
SELECT 
    p.product_id,
    p.product_name,
    p.category,
    p.brand,
    COALESCE(pp.total_units_sold, 0) AS units_sold_2yrs,
    i.stock_quantity,
    ROUND(i.stock_quantity * i.unit_cost, 0) AS inventory_value,
    i.warehouse,
    i.last_restock_date
FROM dim_products p
JOIN dim_inventory i ON p.product_id = i.product_id
LEFT JOIN vw_product_performance pp ON p.product_id = pp.product_id
WHERE (pp.total_units_sold IS NULL OR pp.total_units_sold < 15)
  AND i.stock_quantity > 20
ORDER BY inventory_value DESC
LIMIT 25;



-- ------------------------------------------------------------
-- 6. Reorder Recommendation for Class A Products
--    (Combine ABC logic with current stock position)
-- ------------------------------------------------------------
WITH ranked AS (
    SELECT 
        product_id,
        total_revenue,
        SUM(total_revenue) OVER (
            ORDER BY total_revenue DESC, product_id
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cum_rev,
        SUM(total_revenue) OVER () AS grand_total
    FROM vw_product_performance
    WHERE total_revenue > 0
),
abc AS (
    SELECT 
        product_id,
        CASE 
            WHEN cum_rev / grand_total <= 0.80 THEN 'A'
            WHEN cum_rev / grand_total <= 0.95 THEN 'B'
            ELSE 'C'
        END AS abc_class
    FROM ranked
)
SELECT 
    p.product_name,
    p.category,
    a.abc_class,
    pp.total_units_sold,
    ROUND(pp.total_revenue, 0) AS revenue,
    i.stock_quantity,
    i.reorder_point,
    i.reorder_quantity,
    i.stock_status,
    CASE 
        WHEN i.stock_quantity <= i.reorder_point THEN 
            CONCAT('Reorder ', i.reorder_quantity, ' units')
        ELSE 'Stock OK'
    END AS recommendation
FROM abc a
JOIN dim_products p ON a.product_id = p.product_id
JOIN vw_product_performance pp ON a.product_id = pp.product_id
JOIN dim_inventory i ON a.product_id = i.product_id
WHERE a.abc_class = 'A'
ORDER BY 
    CASE WHEN i.stock_quantity <= i.reorder_point THEN 0 ELSE 1 END,
    pp.total_revenue DESC
LIMIT 40;



-- ------------------------------------------------------------
-- 7. Days of Cover (approximate)
--    Using average monthly sales over the 24-month period
-- ------------------------------------------------------------
SELECT
    p.product_name,
    p.category,
    pp.total_units_sold,
    ROUND(pp.total_units_sold / 24.0, 1) AS avg_monthly_units,
    i.stock_quantity,
    ROUND(i.stock_quantity / (pp.total_units_sold / 731.0), 1) AS approx_days_of_cover,
    i.stock_status
FROM vw_product_performance pp
JOIN dim_products  p ON pp.product_id = p.product_id
JOIN dim_inventory i ON pp.product_id = i.product_id
WHERE pp.total_units_sold > 50
ORDER BY approx_days_of_cover ASC
LIMIT 20;

-- End of Script 03