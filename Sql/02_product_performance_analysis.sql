-- ============================================================================
-- ShopEase E-commerce Analytics
-- Script 02: Product Performance Analysis
-- ============================================================================
-- This script answers the core business questions:
--   • Which products / categories / brands drive the most revenue & profit?
--   • What is the revenue concentration (ABC / Pareto)?
--   • How do discounts affect performance?
--   • Monthly & seasonal trends at product-category level
-- ============================================================================

USE shopease_analytics;

-- ------------------------------------------------------------
-- 1. Overall Product Performance (Revenue, Units, Margin)
-- ------------------------------------------------------------
-- Creates a reusable view for product-level KPIs (Delivered orders only)

CREATE OR REPLACE VIEW vw_product_performance AS
SELECT 
    p.product_id,
    p.product_name,
    p.category,
    p.sub_category,
    p.brand,
    p.cost_price,
    p.selling_price,
    p.gross_margin_pct AS catalog_margin_pct,
    
    COUNT(DISTINCT oi.order_id)                     AS total_orders,
    SUM(oi.quantity)                                AS total_units_sold,
    ROUND(SUM(oi.line_total), 2)                    AS total_revenue,
    ROUND(SUM(oi.quantity * p.cost_price), 2)       AS total_cogs,
    ROUND(SUM(oi.line_total) - SUM(oi.quantity * p.cost_price), 2) AS gross_profit,
    ROUND( (SUM(oi.line_total) - SUM(oi.quantity * p.cost_price)) 
           / NULLIF(SUM(oi.line_total), 0) * 100, 2) AS realised_margin_pct,
    ROUND(AVG(oi.discount_pct), 2)                  AS avg_discount_pct,
    ROUND(AVG(oi.unit_price), 2)                    AS avg_selling_price
FROM fact_order_items oi
JOIN fact_orders o       ON oi.order_id = o.order_id
JOIN dim_products p      ON oi.product_id = p.product_id
WHERE o.order_status = 'Delivered'
GROUP BY
    p.product_id, p.product_name, p.category, p.sub_category,
    p.brand, p.cost_price, p.selling_price, p.gross_margin_pct;

-- Quick check
SELECT * FROM vw_product_performance ORDER BY total_revenue DESC LIMIT 10;


-- ------------------------------------------------------------
-- 2. Category Scorecard
-- ------------------------------------------------------------
SELECT 
    category,
    COUNT(DISTINCT product_id)          AS active_skus_sold,
    SUM(total_units_sold)               AS units,
    ROUND(SUM(total_revenue)/10000000, 2) AS revenue_cr,          -- ₹ Crores
    ROUND(SUM(gross_profit)/10000000, 2)  AS profit_cr,
    ROUND(SUM(gross_profit) / SUM(total_revenue) * 100, 1) AS margin_pct,
    ROUND(SUM(total_revenue) / SUM(SUM(total_revenue)) OVER() * 100, 1) AS revenue_share_pct
FROM vw_product_performance
GROUP BY category
ORDER BY revenue_cr DESC;


-- ------------------------------------------------------------
-- 3. Top 20 Products by Revenue
-- ------------------------------------------------------------
SELECT 
    product_name,
    category,
    brand,
    total_units_sold,
    ROUND(total_revenue, 0) AS revenue,
    realised_margin_pct,
    avg_discount_pct
FROM vw_product_performance
ORDER BY total_revenue DESC
LIMIT 20;


-- ------------------------------------------------------------
-- 4. ABC Analysis (Pareto on Revenue)
-- ------------------------------------------------------------
-- Step A: Rank products
WITH ranked AS (
    SELECT
        product_id,
        product_name,
        category,
        total_revenue,
        SUM(total_revenue) OVER (
            ORDER BY total_revenue DESC, product_id
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cum_revenue,
        SUM(total_revenue) OVER () AS grand_total
    FROM vw_product_performance
    WHERE total_revenue > 0
),
classified AS (
    SELECT
        *,
        ROUND(cum_revenue / grand_total * 100, 2) AS cum_pct,
        CASE
            WHEN cum_revenue / grand_total <= 0.80 THEN 'A'
            WHEN cum_revenue / grand_total <= 0.95 THEN 'B'
            ELSE 'C'
        END AS abc_class
    FROM ranked
)
SELECT
    abc_class,
    COUNT(*)                                                      AS product_count,
    ROUND(SUM(total_revenue) / 10000000, 2)                       AS revenue_cr,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1)            AS sku_share_pct,
    ROUND(SUM(total_revenue) * 100.0 / SUM(SUM(total_revenue)) OVER (), 1) AS revenue_share_pct
FROM classified
GROUP BY abc_class
ORDER BY abc_class;


-- Detailed ABC list (optional - can be large)
-- SELECT product_id, product_name, category, total_revenue, cum_pct, abc_class
-- FROM classified
-- ORDER BY total_revenue DESC;


-- ------------------------------------------------------------
-- 5. Brand Performance within Category (Top brands)
-- ------------------------------------------------------------
SELECT 
    category,
    brand,
    COUNT(DISTINCT product_id) AS skus,
    SUM(total_units_sold) AS units,
    ROUND(SUM(total_revenue), 0) AS revenue,
    ROUND(AVG(realised_margin_pct), 1) AS avg_margin_pct
FROM vw_product_performance
GROUP BY category, brand
HAVING SUM(total_revenue) > 500000          -- meaningful volume filter
ORDER BY category, revenue DESC;


-- ------------------------------------------------------------
-- 6. Discount Impact Analysis
-- ------------------------------------------------------------
-- Does higher discount actually increase units / revenue?

SELECT 
    CASE 
        WHEN avg_discount_pct = 0 THEN '0%'
        WHEN avg_discount_pct <= 5 THEN '1-5%'
        WHEN avg_discount_pct <= 10 THEN '6-10%'
        WHEN avg_discount_pct <= 15 THEN '11-15%'
        ELSE '16%+'
    END AS discount_bucket,
    COUNT(*) AS product_count,
    ROUND(AVG(total_units_sold), 0) AS avg_units,
    ROUND(AVG(total_revenue), 0) AS avg_revenue,
    ROUND(AVG(realised_margin_pct), 1) AS avg_realised_margin
FROM vw_product_performance
WHERE total_units_sold > 10
GROUP BY discount_bucket
ORDER BY MIN(avg_discount_pct);


-- ------------------------------------------------------------
-- 7. Monthly Category Revenue Trend (for seasonality)
-- ------------------------------------------------------------
SELECT 
    o.order_year_month,
    p.category,
    ROUND(SUM(oi.line_total)/100000, 2) AS revenue_lakhs
FROM fact_order_items oi
JOIN fact_orders o ON oi.order_id = o.order_id
JOIN dim_products p ON oi.product_id = p.product_id
WHERE o.order_status = 'Delivered'
GROUP BY o.order_year_month, p.category
ORDER BY o.order_year_month, revenue_lakhs DESC;


-- ------------------------------------------------------------
-- 8. Sub-category deep dive (example: within Electronics)
-- ------------------------------------------------------------
SELECT 
    sub_category,
    COUNT(DISTINCT product_id) AS skus,
    SUM(total_units_sold) AS units,
    ROUND(SUM(total_revenue)/10000000, 2) AS revenue_cr,
    ROUND(SUM(gross_profit)/10000000, 2) AS profit_cr,
    ROUND(SUM(gross_profit)/SUM(total_revenue)*100, 1) AS margin_pct
FROM vw_product_performance
WHERE category = 'Electronics'
GROUP BY sub_category
ORDER BY revenue_cr DESC;

-- End of Script 02