# ShopEase – Product Performance & Inventory Analysis
### End-to-end Data Analyst Portfolio Project | Python · MySQL · Power BI

| | |
|---|---|
| **Domain** | Indian multi-category e-commerce marketplace (fictional company: ShopEase) |
| **Period covered** | January 2024 – December 2025 (24 months) |
| **Currency** | INR (₹); 1 Cr = 10 million |
| **Data** | Synthetic, fully shareable (~245k rows across 5 source tables) |
| **Tools** | Python (Pandas, NumPy, Matplotlib, Seaborn) · MySQL 8 · Power BI Desktop |
| **Author** | Nikhil · [GitHub](https://github.com/nikhiljinukuntla) · [LinkedIn](https://www.linkedin.com/in/jinukuntla-nikhil/) |

---

## 1. Business Problem

ShopEase is a growing Indian online marketplace selling Electronics, Fashion, Home & Kitchen, Beauty & Personal Care, Sports & Fitness and Books & Media.

Leadership sees an inventory imbalance: some fast-selling products run low on stock while slow-moving items tie up working capital. This project answers:

1. Which categories and products drive the most revenue and profit?
2. How concentrated is revenue (ABC / Pareto)?
3. Which high-selling products are at stock-out risk right now, and how much revenue depends on them?
4. How do discounts affect margin and volume?
5. When is demand highest, and what does that mean for stock planning?
6. Where should replenishment and assortment decisions be prioritised?

---

## 2. Key Results (Delivered orders only)

| Metric | Value |
|---|---|
| Revenue | **₹252.2 Cr** |
| Gross profit / margin | **₹51.8 Cr / 20.5%** |
| Delivered orders / customers | 63,678 / 23,061 |
| Average order value (AOV) | ₹39,605 |
| Units sold | 1,38,482 |
| Electronics share of revenue | 68.1% (margin only 14.0%) |
| Class A products | 256 SKUs (22.6% of 1,135 sold SKUs) = 80% of revenue |
| Peak season (Oct–Dec) | 37.8% of annual revenue |
| Inventory value (current snapshot) | ₹22.7 Cr; 829 Healthy / 379 Low Stock / 6 Out of Stock |
| Revenue sitting in Low / Out-of-Stock products | ₹58.1 Cr (23.0% of revenue, 358 products) |
| High-velocity products at risk | 40 of 289 (top 25% by units sold), worth ₹20.0 Cr revenue |
| Class A products at or below reorder point | 68 of 256 |
| Discounts | 65% of order lines are discounted (₹18.3 Cr given away); line margin falls from 25.8% with no discount to 0.6% at a 25% discount |

Full write-up: [`Docs/Key_Findings.pdf`](Docs/Key_Findings.pdf).

---

## 3. Metric Definitions (used identically in Python, SQL and Power BI)

| Metric | Definition |
|---|---|
| Revenue | Sum of `line_total` for orders with status **Delivered** (Cancelled, Returned, Shipped and Processing are excluded) |
| COGS | `quantity × cost_price` |
| Gross profit | Revenue − COGS |
| Gross margin % | Gross profit ÷ Revenue |
| AOV | Revenue ÷ number of Delivered orders |
| ABC class | Products ranked by revenue; cumulative share ≤ 80% = A, ≤ 95% = B, rest = C |
| Stock status | `stock_quantity = 0` → Out of Stock; `stock_quantity ≤ reorder_point` → Low Stock; else Healthy |
| High-velocity product | Units sold in the top 25% of sold products |
| Days of cover (proxy) | Current stock ÷ average daily units sold (731-day period) |
| Inventory turnover (proxy) | Annualised COGS ÷ current inventory value |

---

## 4. Datasets

| Table | Rows | Description |
|---|---|---|
| `products` | 1,214 | SKU master: category, sub-category, brand, cost and selling price |
| `customers` | 25,000 | Customer demographics (city, state, gender, age group, registration date) |
| `orders` | 81,628 | Order header: status, payment method, shipping city/state, totals, date parts |
| `order_items` | 136,468 | Line-level sales: quantity, unit price, discount %, line total |
| `inventory` | 1,214 | Current stock snapshot by warehouse: stock, reorder point and quantity, unit cost, status |
| **Source total** | **245,524** | |
| `sales_master` *(derived)* | 136,468 | order_items + orders + products, with COGS, gross profit and completion flag |
| `product_performance` *(derived)* | 1,135 | Product-level KPIs on Delivered orders plus ABC class and current stock status |

1,135 of the 1,214 products have at least one Delivered sale. The other 79 are inactive products (`is_active = 0`) that never sold but still hold ₹1.16 Cr of stock.

---

## 5. Project Structure

```
ShopEase-Product-Performance-Inventory-Analysis/
├── Data/
│   ├── Raw/                      # Original synthetic CSVs (5 tables)
│   └── Cleaned/                  # Analysis-ready CSVs (6 stored; sales_master.csv is built by the cleaning notebook)
├── Scripts/
│   ├── python/
│   │   └── 01_generate_synthetic_data.py    # data generator (SEED = 42)
│   └── notebooks/
│       ├── Data_Cleaning.ipynb
│       └── Exploratory_Data_Analysis.ipynb
├── Sql/
│   ├── 01_schema_and_load.sql
│   ├── 02_product_performance_analysis.sql
│   └── 03_inventory_and_risk_analysis.sql
├── Dashboards/
│   ├── ShopEase_Product_Inventory_Dashboards.pbix
│   ├── ShopEase_Product_Inventory_Dashboards.pdf
│   └── 01_Product_Performance.png, 02_Inventory_Health.png
├── Docs/
│   ├── Key_Findings.pdf
│   ├── ShopEase_Project_Presentation.pptx
│   ├── METHODOLOGY.md
│   ├── WORKFLOW.md
│   └── REQUIREMENTS.md
├── Outputs/                      # EDA charts
├── LICENSE
└── README.md
```

---

## 6. How to Run

### Python
```bash
pip install pandas numpy faker matplotlib seaborn jupyter    # see Docs/REQUIREMENTS.md
python Scripts/python/01_generate_synthetic_data.py                # optional: regenerates the raw CSVs (SEED = 42)
jupyter notebook
```
1. Run `Scripts/notebooks/Data_Cleaning.ipynb`: reads the raw CSVs and writes 7 files to `Data/Cleaned`, including `sales_master.csv` (about 33 MB, so it is not stored in the repo).
2. Run `Scripts/notebooks/Exploratory_Data_Analysis.ipynb`: reads the cleaned CSVs and produces the charts and insight tables.

The notebooks set `RAW_DIR` and `CLEANED_DIR` in their first code cell; change them to the folders on your machine.

### MySQL 8
1. Check the upload folder: `SHOW VARIABLES LIKE 'secure_file_priv';` and copy the cleaned CSVs there (or edit the paths in the script).
2. Run `Sql/01_schema_and_load.sql` (creates `shopease_analytics`, 5 tables, loads CSVs, validates row counts).
3. Run `02_product_performance_analysis.sql` (creates `vw_product_performance`, then the analysis queries).
4. Run `03_inventory_and_risk_analysis.sql`.
5. Reconciliation: Delivered revenue from `fact_order_items` must equal **₹252.20 Cr**.

### Power BI
Open `Dashboards/ShopEase_Product_Inventory_Dashboards.pbix`. A PDF export and screenshots of both pages are in the same folder.
If prompted, point the data source folder to `Data/Cleaned`.

---

## 7. Dashboards

Palette: Dark Green `#1F3D2B` · Cream `#E8DCC4` · Purple `#8B5CF6`

![Product Performance dashboard](Dashboards/01_Product_Performance.png)

![Inventory Health dashboard](Dashboards/02_Inventory_Health.png)

**Page 1 – Product Performance**
- KPI cards: Total Orders, Total Revenue, Products Sold, Gross Margin %, Catalog Products, Average Order Value
- Revenue by Category (bar), Monthly Revenue Trend (line), Top 10 Products by Revenue (table)
- Slicers: Category, Brand, Stock Status

**Page 2 – Inventory Health**
- KPI cards: Inventory Value, At-Risk Revenue, # Out of Stock, At-Risk Revenue %, # Low Stock, % Healthy
- Stock Status Breakdown (donut), Inventory Value by Category (bar), Low / Out-of-Stock Products (table with units sold, stock and reorder point)
- Slicers: Category, Brand, Stock Status, ABC Class (dropdown)

Key DAX measures: `Festive Revenue`, `Total Revenue`, `Total Profit`, `Gross Margin %`, `Total Orders` (Delivered only), `Average Order Value (AOV)`, `Delivered Revenue`, `Products Sold`, `Inventory Value`, `# Out of Stock`, `# Low Stock`, `# Healthy Stock`, `% Healthy`, `At-Risk Revenue`, `At-Risk Revenue %`.

---

## 8. Key Insights

1. **Revenue is concentrated.** Electronics earns 68% of revenue and holds 72% of inventory value, but at a 14% margin. Beauty (46%) and Fashion (43%) have the highest margins but only 7% of revenue combined.
2. **256 Class A products produce 80% of revenue.** 572 Class C products (50% of sold SKUs) produce 5%.
3. **Stock risk sits on the products that matter.** 358 Low/Out-of-Stock products carry 23% of revenue; 68 Class A products are at or below their reorder point, with a median of about 22 days of cover.
4. **Demand is strongly seasonal.** October–December delivers 37.8% of revenue (October is about 2× a normal month); there is also an August bump. Year-on-year growth is flat (+1.4%).
5. **Deep discounts erase margin.** 65% of order lines carry a discount (₹18.3 Cr, 6.8% of list value); line margin falls from 25.8% with no discount to 17.6% at 10%, 7.5% at 20% and 0.6% at 25%.
6. **Leakage is uniform.** 11% of orders are Cancelled or Returned, with no category or payment method standing out.
7. **Sales are geographically concentrated.** Maharashtra, Delhi, Karnataka, Tamil Nadu and Telangana generate 59.9% of revenue.
8. **Inactive products still hold stock.** The 79 inactive products never sold but hold 1,062 units worth ₹1.16 Cr (27 of them flagged Low Stock), a liquidation or write-down candidate.

---

## 9. Limitations

- Data is synthetic: flat return rates, payment mix and the seasonality pattern reflect how the generator was built, not real customers. Discounts are assigned randomly, so demand does not respond to them by construction; only the margin arithmetic is meaningful.
- Inventory levels were generated from recent (Oct–Dec 2025) sales velocity, which is the festive peak.
- "High-velocity" is the top 25% of sold products by units in both Python (289 products, 40 Low Stock) and SQL (`NTILE(4)` takes exactly 284 products, about 38 Low Stock); the small difference comes from ties at the cutoff. Headline figures use the Python result.
- Inventory is a single snapshot, so turnover and days of cover are proxies.
- Product costs are current catalogue costs, not historical landed costs.
- Returns are captured via order status only; no return reasons.
- No customer lifetime value or cohort analysis (out of scope).

---

## 10. Documentation

- [`Docs/Key_Findings.pdf`](Docs/Key_Findings.pdf) – insights and recommendations
- [`Docs/ShopEase_Project_Presentation.pptx`](Docs/ShopEase_Project_Presentation.pptx) – project presentation
- [`Docs/METHODOLOGY.md`](Docs/METHODOLOGY.md), [`Docs/WORKFLOW.md`](Docs/WORKFLOW.md), [`Docs/REQUIREMENTS.md`](Docs/REQUIREMENTS.md)
