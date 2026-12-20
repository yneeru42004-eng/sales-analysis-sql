"""Creates the sample (synthetic) e-commerce data as 4 CSV files:
customers.csv, products.csv, orders.csv, order_items.csv

Run: python generate_data.py
A fixed random seed makes the data identical every time."""
import csv
import random
from datetime import date, timedelta

random.seed(7)

FIRST = ["Aarav", "Ananya", "Rohan", "Priya", "Vikram", "Sneha", "Karan", "Neha", "Arjun", "Pooja",
         "Rahul", "Divya", "Amit", "Kavya", "Sanjay", "Meera", "Nikhil", "Ritu", "Manish", "Isha"]
LAST = ["Sharma", "Verma", "Gupta", "Singh", "Patel", "Reddy", "Nair", "Das", "Mehta", "Joshi",
        "Iyer", "Khan", "Yadav", "Bose", "Kulkarni"]
CITIES = {
    "North": ["Delhi", "Gurugram", "Chandigarh", "Jaipur"],
    "South": ["Bengaluru", "Chennai", "Hyderabad", "Kochi"],
    "East":  ["Kolkata", "Patna", "Bhubaneswar", "Guwahati"],
    "West":  ["Mumbai", "Pune", "Ahmedabad", "Surat"],
}
REGION_W = {"North": 0.32, "South": 0.26, "East": 0.18, "West": 0.24}

PRODUCTS = [
    ("Wireless Mouse", "Electronics", 799), ("Bluetooth Speaker", "Electronics", 2499),
    ("Headphones", "Electronics", 1999), ("Power Bank", "Electronics", 1299), ("Smart Watch", "Electronics", 3499),
    ("T-Shirt", "Clothing", 499), ("Jeans", "Clothing", 1499), ("Hoodie", "Clothing", 1799),
    ("Sneakers", "Clothing", 2999), ("Jacket", "Clothing", 2499),
    ("Water Bottle", "Home & Kitchen", 399), ("Mixer Grinder", "Home & Kitchen", 3499),
    ("Cookware Set", "Home & Kitchen", 2799), ("Table Lamp", "Home & Kitchen", 999), ("Bedsheet Set", "Home & Kitchen", 1299),
    ("Python Basics", "Books", 599), ("Data Science Guide", "Books", 899), ("SQL Handbook", "Books", 699),
    ("Notebook Pack", "Books", 249), ("Fiction Bestseller", "Books", 399),
]
CAT_W = {"Electronics": 1.2, "Clothing": 1.1, "Home & Kitchen": 1.1, "Books": 0.6}

N_CUSTOMERS, N_ORDERS = 150, 960
DATA_START, DATA_END = date(2025, 1, 1), date(2025, 12, 31)

# ---- customers (some stop buying early, to create inactive customers) ----
customers, active_until = [], {}
for cid in range(1, N_CUSTOMERS + 1):
    region = random.choices(list(REGION_W), weights=REGION_W.values())[0]
    signup = date(2024, 6, 1) + timedelta(days=random.randint(0, 460))      # 2024-06-01 .. 2025-09-04
    customers.append((cid, f"{random.choice(FIRST)} {random.choice(LAST)}", random.choice(CITIES[region]), region, signup.isoformat()))
    first_order = max(signup, DATA_START)
    if random.random() < 0.28:                                              # churners
        latest = date(2025, 9, 20)
        active_until[cid] = min(latest, first_order + timedelta(days=random.randint(30, 200)))
    else:
        active_until[cid] = DATA_END
    if active_until[cid] < first_order:
        active_until[cid] = first_order

signup_of = {c[0]: date.fromisoformat(c[4]) for c in customers}
cust_weights = [random.choice([0.4, 0.7, 1, 1, 1.5, 2.5]) for _ in customers]   # a few heavy buyers

# ---- orders and order items ----
prod_ids = list(range(1, len(PRODUCTS) + 1))
prod_w = [CAT_W[p[1]] for p in PRODUCTS]
orders, items = [], []
oid, item_id = 5001, 1
for _ in range(N_ORDERS):
    cid = random.choices(range(1, N_CUSTOMERS + 1), weights=cust_weights)[0]
    lo = max(signup_of[cid], DATA_START)
    hi = active_until[cid]
    while True:                                                             # festive season gets more orders
        d = lo + timedelta(days=random.randint(0, (hi - lo).days))
        if d.month >= 10 or random.random() < 0.6:
            break
    status = "Cancelled" if random.random() < 0.03 else "Completed"
    orders.append((oid, cid, d.isoformat(), status))
    n_items = random.choices([1, 2, 3, 4], weights=[45, 30, 17, 8])[0]
    chosen = set()
    while len(chosen) < n_items:
        chosen.add(random.choices(prod_ids, weights=prod_w)[0])
    festive = (d.month == 12) or (d.month == 11) or (d.month == 10 and d.day >= 15)
    disc_w = [30, 15, 25, 15, 15] if festive else [55, 15, 15, 10, 5]
    for pid in sorted(chosen):
        qty = random.choices([1, 2, 3, 4], weights=[60, 25, 10, 5])[0]
        disc = random.choices([0, 5, 10, 15, 20], weights=disc_w)[0]
        items.append((item_id, oid, pid, qty, PRODUCTS[pid - 1][2], disc))
        item_id += 1
    oid += 1
orders.sort(key=lambda r: (r[2], r[0]))

def write(name, header, rows):
    with open(name, "w", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(header)
        w.writerows(rows)

write("customers.csv", ["customer_id", "customer_name", "city", "region", "signup_date"], customers)
write("products.csv", ["product_id", "product_name", "category", "list_price"],
      [(i + 1, p[0], p[1], p[2]) for i, p in enumerate(PRODUCTS)])
write("orders.csv", ["order_id", "customer_id", "order_date", "status"], orders)
write("order_items.csv", ["order_item_id", "order_id", "product_id", "quantity", "unit_price", "discount_pct"], items)
print(f"customers={len(customers)} products={len(PRODUCTS)} orders={len(orders)} order_items={len(items)}")
