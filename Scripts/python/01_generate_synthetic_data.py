"""
ShopEase - Fast Synthetic Data Generation
Product Performance & Inventory Analysis
Period: 2024-01-01 to 2025-12-31 | Currency: INR
"""

import pandas as pd
import numpy as np
from faker import Faker
from datetime import datetime, timedelta
import random
from pathlib import Path

SEED = 42
np.random.seed(SEED)
random.seed(SEED)
fake = Faker('en_IN')
Faker.seed(SEED)

BASE_DIR = Path(__file__).resolve().parents[2]
RAW_DIR = BASE_DIR / "data" / "raw"
RAW_DIR.mkdir(parents=True, exist_ok=True)

print("=" * 60)
print("ShopEase Synthetic Data Generator (Optimized)")
print("=" * 60)

# ==================================================
# 1. PRODUCTS (~1,200)
# ==================================================
print("\n[1/5] Products...")

categories = {
    "Electronics": {
        "sub": ["Smartphones", "Laptops", "Headphones", "Smart Watches", "Power Banks", "Tablets"],
        "brands": ["Samsung", "Apple", "Xiaomi", "OnePlus", "Realme", "Boat", "Noise", "HP", "Lenovo", "Dell"],
        "price_range": (800, 120000), "margin": (0.12, 0.28)
    },
    "Fashion": {
        "sub": ["Men Clothing", "Women Clothing", "Footwear", "Accessories", "Ethnic Wear", "Kids Wear"],
        "brands": ["Allen Solly", "Peter England", "Levi's", "Puma", "Adidas", "Nike", "Biba", "W", "H&M", "Zara"],
        "price_range": (299, 8999), "margin": (0.35, 0.55)
    },
    "Home & Kitchen": {
        "sub": ["Cookware", "Home Decor", "Storage", "Appliances", "Bedding", "Furniture"],
        "brands": ["Prestige", "Hawkins", "Philips", "Bajaj", "Godrej", "Ikea", "Home Centre", "Urban Ladder"],
        "price_range": (199, 45000), "margin": (0.25, 0.45)
    },
    "Beauty & Personal Care": {
        "sub": ["Skincare", "Haircare", "Makeup", "Fragrances", "Bath & Body", "Men Grooming"],
        "brands": ["Lakme", "Maybelline", "Nivea", "Dove", "Himalaya", "Mamaearth", "The Body Shop", "Forest Essentials"],
        "price_range": (99, 4999), "margin": (0.40, 0.60)
    },
    "Sports & Fitness": {
        "sub": ["Fitness Equipment", "Sportswear", "Outdoor Gear", "Yoga", "Cycling", "Team Sports"],
        "brands": ["Decathlon", "Nike", "Adidas", "Puma", "Nivia", "Cosco", "Yonex", "Vector X"],
        "price_range": (249, 25000), "margin": (0.30, 0.50)
    },
    "Books & Media": {
        "sub": ["Fiction", "Non-Fiction", "Academic", "Children Books", "Comics", "Stationery"],
        "brands": ["Penguin", "HarperCollins", "Rupa", "Scholastic", "Classmate", "Navneet", "DC", "Marvel"],
        "price_range": (99, 2499), "margin": (0.25, 0.40)
    }
}

products = []
pid = 10001
adjectives = ["Pro", "Max", "Lite", "Plus", "Essential", "Premium", "Classic", "Ultra", "Smart", "Eco"]

for cat, info in categories.items():
    n = random.randint(190, 210)
    for _ in range(n):
        sub = random.choice(info["sub"])
        brand = random.choice(info["brands"])
        low, high = info["price_range"]
        sp = round(np.random.uniform(low, high), 0)
        margin = np.random.uniform(*info["margin"])
        cp = round(sp * (1 - margin), 0)
        name = f"{brand} {random.choice(adjectives)} {sub.split()[0]} {random.randint(1,99)}"
        launch = fake.date_between(start_date=datetime(2022,1,1), end_date=datetime(2025,6,30))
        products.append({
            "product_id": pid,
            "product_name": name,
            "category": cat,
            "sub_category": sub,
            "brand": brand,
            "cost_price": cp,
            "selling_price": sp,
            "launch_date": launch,
            "is_active": random.choices([1, 0], weights=[0.93, 0.07])[0]
        })
        pid += 1

df_products = pd.DataFrame(products)
print(f"   → {len(df_products)} products")

# ==================================================
# 2. CUSTOMERS (~25k)
# ==================================================
print("\n[2/5] Customers...")

cities = [
    ("Mumbai", "Maharashtra"), ("Delhi", "Delhi"), ("Bengaluru", "Karnataka"),
    ("Hyderabad", "Telangana"), ("Chennai", "Tamil Nadu"), ("Kolkata", "West Bengal"),
    ("Pune", "Maharashtra"), ("Ahmedabad", "Gujarat"), ("Jaipur", "Rajasthan"),
    ("Lucknow", "Uttar Pradesh"), ("Chandigarh", "Chandigarh"), ("Kochi", "Kerala"),
    ("Indore", "Madhya Pradesh"), ("Coimbatore", "Tamil Nadu"), ("Nagpur", "Maharashtra"),
    ("Visakhapatnam", "Andhra Pradesh"), ("Surat", "Gujarat"), ("Bhopal", "Madhya Pradesh"),
    ("Patna", "Bihar"), ("Guwahati", "Assam")
]
city_w = [0.14,0.12,0.11,0.08,0.07,0.06,0.06,0.05,0.04,0.04,0.03,0.03,0.03,0.02,0.02,0.02,0.02,0.02,0.02,0.02]

n_cust = 25000
city_idx = np.random.choice(len(cities), size=n_cust, p=city_w)
genders = np.random.choice(["Male", "Female", "Other"], size=n_cust, p=[0.48, 0.49, 0.03])
age_groups = np.random.choice(["18-24", "25-34", "35-44", "45-54", "55+"], size=n_cust, p=[0.22,0.35,0.25,0.12,0.06])

customers = []
for i in range(n_cust):
    c, s = cities[city_idx[i]]
    customers.append({
        "customer_id": 20001 + i,
        "customer_name": fake.name(),
        "email": fake.email(),
        "city": c,
        "state": s,
        "gender": genders[i],
        "age_group": age_groups[i],
        "registration_date": fake.date_between(start_date=datetime(2022,1,1), end_date=datetime(2025,11,30))
    })

df_customers = pd.DataFrame(customers)
print(f"   → {len(df_customers)} customers")

# ==================================================
# 3. ORDERS + ORDER ITEMS (vectorized-ish, faster)
# ==================================================
print("\n[3/5] Orders & Order Items...")

# Precompute
active = df_products[df_products["is_active"] == 1].reset_index(drop=True)
n_active = len(active)
# Popularity weights
cat_pop = {"Electronics": 1.4, "Fashion": 1.5, "Home & Kitchen": 1.0,
           "Beauty & Personal Care": 1.2, "Sports & Fitness": 0.9, "Books & Media": 0.7}
active["w"] = active["category"].map(cat_pop) * np.random.uniform(0.5, 1.5, n_active)
active["w"] = active["w"] / active["w"].sum()
prod_ids = active["product_id"].values
prod_prices = active["selling_price"].values
prod_w = active["w"].values

cust_ids = df_customers["customer_id"].values
cust_city = df_customers["city"].values
cust_state = df_customers["state"].values

# Generate daily order counts
start = datetime(2024, 1, 1)
end = datetime(2025, 12, 31)
days = pd.date_range(start, end, freq="D")
n_days = len(days)

def seasonal(d):
    m, day = d.month, d.day
    if m in (10, 11): return np.random.uniform(1.7, 2.4)
    if m == 12: return np.random.uniform(1.4, 1.9)
    if (m == 1 and day >= 20) or (m == 8 and day <= 20): return np.random.uniform(1.3, 1.7)
    if m in (4, 5, 6): return np.random.uniform(0.85, 1.1)
    return np.random.uniform(0.9, 1.15)

target = 82000
base = target / n_days
daily_counts = np.array([max(0, int(np.random.poisson(base * seasonal(d)))) for d in days])
# Adjust to hit target roughly
daily_counts = (daily_counts * (target / daily_counts.sum())).astype(int)
print(f"   Planned orders: {daily_counts.sum()}")

# Pre-allocate lists
order_rows = []
item_rows = []
oid = 500001
iid = 900001

pay_methods = np.array(["UPI", "Credit Card", "Debit Card", "Net Banking", "COD", "Wallet"])
pay_p = [0.42, 0.18, 0.12, 0.08, 0.15, 0.05]
statuses = np.array(["Delivered", "Shipped", "Cancelled", "Returned", "Processing"])
stat_p = [0.78, 0.08, 0.06, 0.05, 0.03]

for di, (dt, n_ord) in enumerate(zip(days, daily_counts)):
    if n_ord == 0:
        continue
    # Sample customers
    c_idx = np.random.randint(0, n_cust, size=n_ord)
    pays = np.random.choice(pay_methods, size=n_ord, p=pay_p)
    stats = np.random.choice(statuses, size=n_ord, p=stat_p)
    
    for j in range(n_ord):
        n_items = np.random.choice([1, 2, 3, 4], p=[0.55, 0.28, 0.12, 0.05])
        p_idx = np.random.choice(n_active, size=n_items, replace=False, p=prod_w)
        
        order_total = 0.0
        for k in p_idx:
            qty = np.random.choice([1, 2, 3], p=[0.75, 0.20, 0.05])
            unit = prod_prices[k]
            disc = np.random.choice([0, 5, 10, 15, 20, 25], p=[0.35, 0.25, 0.20, 0.12, 0.06, 0.02])
            line = round(unit * qty * (1 - disc / 100), 2)
            order_total += line
            item_rows.append({
                "order_item_id": iid,
                "order_id": oid,
                "product_id": int(prod_ids[k]),
                "quantity": int(qty),
                "unit_price": unit,
                "discount_pct": int(disc),
                "line_total": line
            })
            iid += 1
        
        # occasional different shipping city
        if np.random.rand() < 0.07:
            alt = random.choice(cities)
            sc, ss = alt
        else:
            sc = cust_city[c_idx[j]]
            ss = cust_state[c_idx[j]]
        
        order_rows.append({
            "order_id": oid,
            "customer_id": int(cust_ids[c_idx[j]]),
            "order_date": dt.date(),
            "order_status": stats[j],
            "payment_method": pays[j],
            "shipping_city": sc,
            "shipping_state": ss,
            "order_total": round(order_total, 2)
        })
        oid += 1
    
    if (di + 1) % 180 == 0:
        print(f"   ... processed {di+1} days, {len(order_rows)} orders")

df_orders = pd.DataFrame(order_rows)
df_items = pd.DataFrame(item_rows)
print(f"   → Orders: {len(df_orders)}")
print(f"   → Order Items: {len(df_items)}")

# ==================================================
# 4. INVENTORY
# ==================================================
print("\n[4/5] Inventory...")

# Recent velocity (last ~90 days)
cutoff = datetime(2025, 10, 1).date()
recent = df_items.merge(df_orders[["order_id", "order_date", "order_status"]], on="order_id")
recent = recent[(recent["order_date"] >= cutoff) & (recent["order_status"].isin(["Delivered", "Shipped"]))]
vel = recent.groupby("product_id")["quantity"].sum().to_dict()

warehouses = ["North Hub (Delhi)", "West Hub (Mumbai)", "South Hub (Bengaluru)", "East Hub (Kolkata)"]
inv_rows = []
for _, p in df_products.iterrows():
    pid = p["product_id"]
    units_90 = vel.get(pid, np.random.uniform(8, 50))
    monthly = units_90 / 3.0
    days_cover = np.random.choice([10, 15, 25, 40, 60, 90, 120], p=[0.08, 0.12, 0.20, 0.25, 0.18, 0.12, 0.05])
    stock = max(0, int(monthly * (days_cover / 30) * np.random.uniform(0.7, 1.3)))
    inv_rows.append({
        "inventory_id": 70000 + pid,
        "product_id": pid,
        "warehouse": random.choice(warehouses),
        "stock_quantity": stock,
        "reorder_point": max(5, int(monthly * 0.55)),
        "reorder_quantity": max(10, int(monthly * 1.6)),
        "last_restock_date": fake.date_between(start_date=datetime(2025, 8, 1), end_date=datetime(2025, 12, 15)),
        "unit_cost": p["cost_price"]
    })

df_inv = pd.DataFrame(inv_rows)
print(f"   → Inventory: {len(df_inv)}")

# ==================================================
# 5. SAVE
# ==================================================
print("\n[5/5] Saving CSVs...")

df_products.to_csv(RAW_DIR / "products.csv", index=False)
df_customers.to_csv(RAW_DIR / "customers.csv", index=False)
df_orders.to_csv(RAW_DIR / "orders.csv", index=False)
df_items.to_csv(RAW_DIR / "order_items.csv", index=False)
df_inv.to_csv(RAW_DIR / "inventory.csv", index=False)

total = len(df_products) + len(df_customers) + len(df_orders) + len(df_items) + len(df_inv)
print("\n" + "=" * 60)
print("DONE")
print(f"Products     : {len(df_products):,}")
print(f"Customers    : {len(df_customers):,}")
print(f"Orders       : {len(df_orders):,}")
print(f"Order Items  : {len(df_items):,}")
print(f"Inventory    : {len(df_inv):,}")
print(f"TOTAL ROWS   : {total:,}")
print(f"Location     : {RAW_DIR}")
print("=" * 60)