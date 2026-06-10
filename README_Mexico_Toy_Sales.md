# 🧸 Mexico Toy Sales — SQL Analysis Project

A SQL-based data analysis project exploring sales performance, seasonal trends, inventory gaps, and top products across toy store locations in Mexico.

---

## 📂 Dataset

- **Database:** `mexico toy sales`
- **Tables:** `sales`, `products`, `stores`, `inventory`
- **Domain:** Retail toy sales across multiple store locations in Mexico

---

## 🎯 Objective

Answer four key business questions using SQL queries, views, and window functions:

1. Which product categories drive the biggest profits — and is this consistent across store locations?
2. Are there seasonal trends or patterns in sales?
3. Are we losing sales due to out-of-stock products?
4. What is the top-selling product in each store?

---

## 🔧 Data Preparation

Before analysis, the `products` table was cleaned to convert price/cost columns from string (with `$` signs) to proper `DECIMAL` types:

```sql
UPDATE products
SET Product_Price = REPLACE(Product_Price, '$', ''),
    Product_Cost  = REPLACE(Product_Cost,  '$', '');

ALTER TABLE products
    MODIFY Product_Price DECIMAL(10, 2),
    MODIFY Product_Cost  DECIMAL(10, 2);
```

---

## 📊 Analysis Questions

### Question 1 — Profit by Product Category
- Calculated total profit per category overall
- Broke it down further by **store location** to check consistency
- **Key finding:** Electronics generates the highest total profit overall, though rankings shift for Airport and Residential stores

**Views created:**
- `product_sold_units` — total units sold per product
- `product_sold_units_by_location` — units sold per product per store location

---

### Question 2 — Seasonal Trends
Sales were aggregated at three levels to reveal patterns:

| Level | Purpose |
|---|---|
| **Monthly** | Spot month-over-month trends in revenue and transactions |
| **Quarterly** | Identify Q4 holiday spikes or slow Q1/Q3 periods |
| **Day of Week** | Determine whether weekends outperform weekdays |

Metrics tracked: total transactions, units sold, revenue, and profit.

---

### Question 3 — Out-of-Stock Analysis
- Identified all products with `Stock_On_Hand = 0` across all stores
- Estimated **daily revenue lost** per out-of-stock product using each product's average daily sales rate
- Results sorted by estimated revenue loss to prioritize restocking decisions

---

### Question 4 — Top-Selling Products per Store
Two approaches used:

- **Correlated subquery** — finds the single best-selling product per store
- **Window function (`RANK()`)** — finds the **top 3** products per store, partitioned by `Store_ID`

**View created:**
- `store_product_totals` — total units sold per product per store

---

## 🛠️ Tech Stack

| Tool | Purpose |
|---|---|
| **MySQL** | Query execution and database management |
| SQL Views | Reusable aggregations across multiple queries |
| Window Functions | Ranking products within each store |

---

## 🚀 How to Run

1. Import the `mexico toy sales` database into your MySQL environment
2. Run the preparation block first to fix data types
3. Execute each question's queries in order (views must be created before they are used)

```bash
# Using MySQL CLI
mysql -u root -p < Mexico_Toy_Sales_final_project.sql
```

Or open the file in **MySQL Workbench** and run it section by section.

---

## 📁 Project Structure

```
mexico-toy-sales/
│
├── Mexico_Toy_Sales_final_project.sql   # All queries and views
└── README.md
```
