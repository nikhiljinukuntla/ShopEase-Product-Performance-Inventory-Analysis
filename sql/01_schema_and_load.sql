-- ============================================================================
-- ShopEase E-commerce Analytics
-- Script 01: Database Schema + Data Loading Guide
-- Target: MySQL 8.0+
-- ============================================================================
-- Purpose:
--   1. Create a clean database for the portfolio project
--   2. Define all dimension & fact tables with proper keys & indexes
--   3. Provide LOAD DATA / INSERT guidance for the cleaned CSVs
-- ============================================================================

-- ------------------------------------------------------------
-- STEP 1: Create Database
-- ------------------------------------------------------------
DROP DATABASE IF EXISTS shopease_analytics;
CREATE DATABASE shopease_analytics
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE shopease_analytics;

-- ------------------------------------------------------------
-- STEP 2: Dimension Tables
-- ------------------------------------------------------------

-- Products Dimension
CREATE TABLE dim_products (
    product_id          INT             PRIMARY KEY,
    product_name        VARCHAR(200)    NOT NULL,
    category            VARCHAR(50)     NOT NULL,
    sub_category        VARCHAR(50)     NOT NULL,
    brand               VARCHAR(50)     NOT NULL,
    cost_price          DECIMAL(12,2)   NOT NULL,
    selling_price       DECIMAL(12,2)   NOT NULL,
    gross_margin_pct    DECIMAL(5,2),
    launch_date         DATE,
    is_active           TINYINT         DEFAULT 1,
    
    INDEX idx_category (category),
    INDEX idx_brand (brand),
    INDEX idx_sub_category (sub_category)
) ENGINE=InnoDB;

-- Customers Dimension
CREATE TABLE dim_customers (
    customer_id         INT             PRIMARY KEY,
    customer_name       VARCHAR(100),
    email               VARCHAR(150),
    city                VARCHAR(50),
    state               VARCHAR(50),
    gender              VARCHAR(10),
    age_group           VARCHAR(10),
    registration_date   DATE,
    
    INDEX idx_city (city),
    INDEX idx_state (state),
    INDEX idx_age_group (age_group)
) ENGINE=InnoDB;

-- Inventory Snapshot (current)
CREATE TABLE dim_inventory (
    inventory_id        INT             PRIMARY KEY,
    product_id          INT             NOT NULL,
    warehouse           VARCHAR(50),
    stock_quantity      INT             NOT NULL DEFAULT 0,
    reorder_point       INT             NOT NULL DEFAULT 0,
    reorder_quantity    INT             NOT NULL DEFAULT 0,
    last_restock_date   DATE,
    unit_cost           DECIMAL(12,2),
    stock_status        VARCHAR(20),
    
    FOREIGN KEY (product_id) REFERENCES dim_products(product_id),
    INDEX idx_stock_status (stock_status),
    INDEX idx_warehouse (warehouse)
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- STEP 3: Fact Tables
-- ------------------------------------------------------------

-- Orders Header
CREATE TABLE fact_orders (
    order_id            INT             PRIMARY KEY,
    customer_id         INT             NOT NULL,
    order_date          DATE            NOT NULL,
    order_status        VARCHAR(20)     NOT NULL,
    payment_method      VARCHAR(30),
    shipping_city       VARCHAR(50),
    shipping_state      VARCHAR(50),
    order_total         DECIMAL(14,2),
    order_year          SMALLINT,
    order_month         TINYINT,
    order_quarter       TINYINT,
    order_year_month    VARCHAR(7),
    
    FOREIGN KEY (customer_id) REFERENCES dim_customers(customer_id),
    INDEX idx_order_date (order_date),
    INDEX idx_status (order_status),
    INDEX idx_year_month (order_year_month),
    INDEX idx_shipping_state (shipping_state)
) ENGINE=InnoDB;

-- Order Items (line-level fact)
CREATE TABLE fact_order_items (
    order_item_id       INT             PRIMARY KEY,
    order_id            INT             NOT NULL,
    product_id          INT             NOT NULL,
    quantity            INT             NOT NULL,
    unit_price          DECIMAL(12,2)   NOT NULL,
    discount_pct        DECIMAL(5,2)    DEFAULT 0,
    line_total          DECIMAL(14,2)   NOT NULL,
    
    FOREIGN KEY (order_id) REFERENCES fact_orders(order_id),
    FOREIGN KEY (product_id) REFERENCES dim_products(product_id),
    INDEX idx_product (product_id),
    INDEX idx_order (order_id)
) ENGINE=InnoDB;

-- STEP 4: Data Loading Instructions (run from MySQL client or Workbench)
-- ------------------------------------------------------------
/*
IMPORTANT: Place the cleaned CSV files in a directory accessible by MySQL
(or use LOCAL). Adjust the path below.

Example (Linux / MySQL with LOCAL capability):
*/

SET GLOBAL local_infile = 1;

-- 1. Products Dimension
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/products.csv'
INTO TABLE dim_products
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(product_id, product_name, category, sub_category, brand, cost_price,
 selling_price, launch_date, is_active, gross_margin_pct);


-- 2. Customers Dimension
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/customers.csv'
INTO TABLE dim_customers
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(customer_id, customer_name, email, city, state, gender, age_group, registration_date);


LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/orders.csv'
INTO TABLE fact_orders
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(order_id, customer_id, order_date, order_status, payment_method,
 shipping_city, shipping_state, order_total, order_year, order_month,
 order_year_month, @raw_quarter)
SET order_quarter = RIGHT(TRIM(@raw_quarter), 1);

-- 4. Order Items Fact
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/order_items.csv'
INTO TABLE fact_order_items
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(order_item_id, order_id, product_id, quantity, unit_price, discount_pct, line_total);

-- 5. Inventory Dimension
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/inventory.csv'
INTO TABLE dim_inventory
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(inventory_id, product_id, warehouse, stock_quantity, reorder_point,
 reorder_quantity, last_restock_date, unit_cost, stock_status);

-- 6. Final Validation Check
SELECT 'dim_products' AS table_name, COUNT(*) AS row_count FROM dim_products
UNION ALL
SELECT 'dim_customers', COUNT(*) FROM dim_customers
UNION ALL
SELECT 'fact_orders', COUNT(*) FROM fact_orders
UNION ALL
SELECT 'fact_order_items', COUNT(*) FROM fact_order_items
UNION ALL
SELECT 'dim_inventory', COUNT(*) FROM dim_inventory;


sELECT ROUND(SUM(oi.line_total)/10000000, 2) FROM fact_order_items oi 
JOIN fact_orders o ON oi.order_id = o.order_id
WHERE o.order_status = 'Delivered';

-- End of Script 01

