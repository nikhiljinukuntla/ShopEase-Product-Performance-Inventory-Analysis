# Complete Project Workflow – ShopEase

```
┌──────────────────────────────────────────────────────────────────────┐
│ 1. BUSINESS UNDERSTANDING                                            │
│  Problem: product performance + inventory optimisation               │
│  Stakeholders: merchandising, inventory and finance leadership       │
│  Rule: revenue = Delivered orders only                               │
└──────────────────────────────────────────────────────────────────────┘
                                   │
                                   ▼
┌──────────────────────────────────────────────────────────────────────┐
│ 2. DATA GENERATION                                                   │
│  Script: scripts/python/01_generate_synthetic_data.py                │
│  Seed: SEED = 42 (NumPy, random, Faker en_IN)                        │
│  Output: data/raw - 5 CSVs (products, customers, orders,             │
│          order_items, inventory) - 245,524 rows                      │
└──────────────────────────────────────────────────────────────────────┘
                                   │
                                   ▼
┌──────────────────────────────────────────────────────────────────────┐
│ 3. DATA CLEANING & PREP                                              │
│  Notebook: 01_Data_Cleaning.ipynb                                    │
│  - Type casting, key de-duplication, re-derived fields               │
│    (margin, line_total, date parts, stock_status)                    │
│  - Builds sales_master (136,468 rows) and product_performance        │
│    (1,135 rows, with ABC class)                                      │
│  Output: data/cleaned (7 CSVs)                                       │
└──────────────────────────────────────────────────────────────────────┘
                                   │
                                   ▼
┌──────────────────────────────────────────────────────────────────────┐
│ 4. EXPLORATORY DATA ANALYSIS                                         │
│  Notebook: 02_Exploratory_Data_Analysis.ipynb                        │
│  - KPIs, category contribution, ABC, inventory risk,                 │
│    monthly seasonality, order status                                 │
│  Output: 5 charts + insight tables                                   │
└──────────────────────────────────────────────────────────────────────┘
                                   │
                                   ▼
┌──────────────────────────────────────────────────────────────────────┐
│ 5. SQL ANALYSIS LAYER (MySQL 8)                                      │
│  01_schema_and_load.sql   -> database, 5 tables, load, validation    │
│  02_product_performance   -> view, scorecards, ABC, brand, discount, │
│                              monthly trend                           │
│  03_inventory_and_risk    -> stock health, velocity risk, turnover,  │
│                              slow movers, reorder list, days of cover│
│  Check: Delivered revenue reconciles to Rs 252.2 Cr                  │
└──────────────────────────────────────────────────────────────────────┘
                                   │
                                   ▼
┌──────────────────────────────────────────────────────────────────────┐
│ 6. POWER BI DASHBOARDS                                               │
│  Page 1: Product Performance                                         │
│  Page 2: Inventory Health                                            │
│  DAX measures on a model of products, orders, order_items,           │
│  inventory and product_performance                                   │
└──────────────────────────────────────────────────────────────────────┘
                                   │
                                   ▼
┌──────────────────────────────────────────────────────────────────────┐
│ 7. INSIGHTS & STORYTELLING                                           │
│  Key Findings PDF, Interview Guide PDF, presentation,                │
│  Resume + LinkedIn summaries                                         │
└──────────────────────────────────────────────────────────────────────┘
```

## Recommended Order for a New User
1. Read `README.md`, `METHODOLOGY.md` and this file.
2. Open the cleaned CSVs in `Data/Cleaned/` (or re-run the generator and the cleaning notebook).
3. Run the EDA notebook and review the charts in `outputs/`.
4. Set up MySQL, run the three SQL scripts in order and confirm revenue reconciles to ₹252.2 Cr.
5. Open the Power BI file, or rebuild it with the dashboard build guide.
6. Study the Key Findings and Interview Explanation documents.

## Single Source of Truth
Every tool uses the same definitions (see README section 3): revenue is Delivered orders only, ABC thresholds are 80% / 95%, and stock status comes from stock quantity versus reorder point. If a number differs between Python, SQL and Power BI, check the order-status filter first.

This workflow mirrors a real analytics project lifecycle and is easy to talk through in an interview.
