# Sales Data Analysis using SQL

Designed and queried a SQLite e-commerce database with **900+ orders** across customers, products, and order-line tables, using JOINs, aggregations, CTEs and window functions to analyze revenue trends, regional performance and discounting, and to find customers who have been inactive for 90+ days.

> **Note:** the data is a **sample (synthetic) dataset** created with `generate_data.py` for practice. It is not real company data, so the findings are illustrative.

## Business questions

- How does revenue change month by month?
- Which categories, products and regions bring the most revenue?
- How much discount is given, and when?
- Who are the top customers in each region?
- Which customers have not ordered for 90+ days, and how much did they spend before?

## Database design

Four tables linked by primary and foreign keys (full definitions in `schema.sql`):

```
customers  1 --- *  orders  1 --- *  order_items  * --- 1  products
```

| Table | Rows | Main columns |
|---|---|---|
| `customers` | 150 | customer_id, customer_name, city, region, signup_date |
| `products` | 20 | product_id, product_name, category, list_price |
| `orders` | 960 | order_id, customer_id, order_date, status (Completed / Cancelled) |
| `order_items` | 1,848 | order_item_id, order_id, product_id, quantity, unit_price, discount_pct |

Net revenue of an order line = `quantity * unit_price * (1 - discount_pct / 100)`. Only completed orders (923) count as sales.

## SQL concepts used

- **JOINs:** multi-table joins across all four tables
- **Aggregations:** `SUM`, `COUNT(DISTINCT ...)`, `GROUP BY`, `WHERE` filters, `ORDER BY` and `LIMIT`
- **CTEs:** `WITH` queries for monthly revenue, customer ranking and inactivity
- **Window functions:** `LAG()` for month-over-month growth, `SUM() OVER` for running totals and revenue share, `RANK() OVER (PARTITION BY ...)` for top customers per region
- **Other:** `CASE` for discount bands, `strftime` and `julianday` for date logic, constraints, foreign keys and indexes

## Key findings

- 923 completed orders from 148 customers brought in **Rs. 43,75,965** net revenue (average order value about Rs. 4,741).
- October was the best month, and the last quarter delivered **31%** of the year's revenue.
- Electronics leads with 35.3% of revenue; Books bring only 5.8%.
- **North** brings 38.7% of revenue and **East** only 12.5%. The gap comes from the number of customers (58 vs 17), not smaller orders.
- Discounts cost Rs. 2,76,248 (5.9% of gross revenue), and the monthly discount rate rises from about 4-6% (Jan to Sep) to 7-8% (Oct to Dec).
- **59 customers (40% of buyers) have been inactive for 90+ days.** They previously spent Rs. 16,42,314, which is 38% of net revenue, so a win-back campaign is the clearest next action.

## Files

| File | Description |
|---|---|
| `sales_analysis_sql.ipynb` | Full analysis: code, query results and charts |
| `schema.sql` | Table definitions (keys, constraints, indexes) |
| `queries.sql` | All 9 SQL queries in one file |
| `customers.csv`, `products.csv`, `orders.csv`, `order_items.csv` | The dataset |
| `generate_data.py` | Script that creates the dataset (fixed random seed) |
| `ecommerce.db` | The finished SQLite database |

## How to run

1. Download all the files into one folder.
2. Install the libraries: `pip install pandas matplotlib`
3. Open `sales_analysis_sql.ipynb` in Jupyter Notebook or Google Colab (in Colab, upload the CSV files and `schema.sql` first) and run all cells. SQLite comes built in with Python.
4. To explore the database directly, open `ecommerce.db` in [DB Browser for SQLite](https://sqlitebrowser.org/) and paste queries from `queries.sql`.

## Tools

SQL, SQLite, Python, Pandas, Matplotlib
