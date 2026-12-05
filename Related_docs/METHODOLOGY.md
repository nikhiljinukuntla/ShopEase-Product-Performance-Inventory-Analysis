# Methodology – ShopEase Product Performance & Inventory Analysis

## 1. Problem Framing
The project starts from a business problem: **product performance and inventory optimisation** for an Indian multi-category marketplace. The aim is to produce findings a merchandising or inventory manager can act on, at a scale that runs on a laptop.

Questions: revenue and profit drivers, revenue concentration, stock-out risk on fast-selling products, discount effectiveness, seasonality, and replenishment priorities.

## 2. Data Strategy
- **Synthetic data** keeps the project fully shareable and reproducible, with no privacy or licensing issues.
- **Scale:** 245,524 rows across 5 source tables (1,214 products, 25,000 customers, 81,628 orders, 136,468 order lines, 1,214 inventory records), covering Jan 2024 – Dec 2025.
- **Realism built into the generator (Faker `en_IN`, `SEED = 42`):**
  - 20 Indian cities with metro-weighted probabilities (Mumbai 14%, Delhi 12%, Bengaluru 11%); 7% of orders ship to a different city
  - Seasonality multipliers on daily order volume: October–November 1.7–2.4×, December 1.4–1.9×, 20 January onward and 1–20 August 1.3–1.7× (Republic Day and Independence Day sales), April–June about 1×
  - Category-specific price ranges and margin ranges (Electronics 12–28%, Beauty 40–60%)
  - Discount tiers of 0, 5, 10, 15, 20 and 25% drawn at random (35 / 25 / 20 / 12 / 6 / 2%)
  - Order status mix 78% Delivered, 8% Shipped, 6% Cancelled, 5% Returned, 3% Processing
  - Payment mix typical of Indian e-commerce (UPI 42%, Credit Card 18%, COD 15%)
  - 7% of products are inactive; inactive products receive no orders but still get an inventory record
  - Inventory: stock is set from each product's last-90-day velocity times a random days-of-cover choice; reorder point is 55% of monthly velocity
- **Metric rule:** revenue, profit and AOV are calculated on **Delivered** orders only. Cancelled, Returned, Shipped and Processing orders are excluded from revenue and kept only for status and leakage analysis.

## 3. Data Pipeline
| Step | Artifact | What it does |
|---|---|---|
| 1. Generation | `scripts/python/01_generate_synthetic_data.py` | Creates the 5 raw CSVs with a fixed random seed (`SEED = 42`) |
| 2. Cleaning & enrichment | `01_Data_Cleaning.ipynb` | Type casting, duplicate removal on primary keys, re-derived `gross_margin_pct`, `line_total`, date parts and `stock_status`; builds `sales_master` and `product_performance` (with ABC class) |
| 3. Exploratory analysis | `02_Exploratory_Data_Analysis.ipynb` | KPIs, category contribution, ABC, inventory risk, monthly seasonality, order status; 5 charts and 4 insight tables |
| 4. SQL layer | 3 MySQL scripts | Schema and load, product performance (view, scorecards, ABC, discount, trend), inventory and risk (health, velocity risk, turnover, slow movers, reorder, days of cover) |
| 5. Visualisation | Power BI file | Two dashboards: Product Performance and Inventory Health |

**Validation performed:** primary keys unique; every foreign key resolves (orders → customers, order_items → orders and products, inventory → products); no nulls; `order_total` equals the sum of its line totals; SQL Delivered revenue reconciles to the Python and Power BI figure (₹252.2 Cr).

**Note on cleaning:** the generated data arrived structurally clean (no nulls or duplicates), so cleaning focused on enforcing types, removing key duplicates, re-deriving calculated fields so they are consistent, and building the analysis tables.

## 4. Analytical Techniques
- KPI calculation: revenue, COGS, gross profit and margin, AOV, units
- Category, sub-category and brand scorecards
- Pareto / ABC classification (80% / 95% cumulative revenue thresholds)
- Discount-impact analysis (margin and units per line by discount tier)
- Seasonality via monthly trends and share of annual revenue
- Stock-status flagging (Out of Stock / Low Stock / Healthy) from stock and reorder point
- Risk identification: high-velocity products that are Low or Out of Stock (top 25% by units: Python quantile 0.75, SQL `NTILE(4)`); Class A products at or below reorder point
- Proxy metrics: inventory turnover and days of cover

## 5. Tool Justification
| Tool | Why used |
|---|---|
| Python (Pandas) | Flexible cleaning, feature engineering, EDA and charts |
| MySQL 8 | Industry-standard SQL: joins, views, CTEs and window functions |
| Power BI | Interactive dashboards with DAX measures, widely used by Indian employers |

## 6. Assumptions & Limitations
- Inventory is a single point-in-time snapshot, so turnover (annualised COGS ÷ current inventory value) and days of cover are proxies.
- Product cost is the current catalogue cost, applied to all historical sales.
- Returns are captured through order status; there are no return reasons or timestamps.
- Synthetic data: uniform return and cancellation rates across categories and payment methods reflect generation logic rather than real customers. Discounts are drawn at random and independent of quantity, so no conclusion about demand response to discounts can be drawn; only the margin effect is valid.
- "High-velocity" is the top 25% of sold products by units in both tools, but counts differ slightly (Python 40 of 289; SQL about 38 of 284) because `NTILE(4)` cuts exactly 284 rows while the Python quantile cutoff includes ties. Headline figures use the Python result.
- Inventory was generated from Oct–Dec 2025 velocity (the festive peak), so stock levels and Low Stock counts reflect peak-season demand.
- No customer lifetime value or cohort analysis (out of scope).

## 7. Reproducibility
The generator uses a fixed random seed (`SEED = 42` for NumPy, `random` and Faker), so the raw data can be regenerated identically. The two notebooks and three SQL scripts are run in order; each step's output is the next step's input.
