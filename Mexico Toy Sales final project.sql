-- ============================================================
--  Mexico Toy Sales -- Analysis Project
--  Database: mexico toy sales
-- ============================================================

USE `mexico toy sales`;


-- ============================================================
-- PREPARATION: Fix price/cost columns to proper numeric types
-- ============================================================

UPDATE products
SET
    Product_Price = REPLACE(Product_Price, '$', ''),
    Product_Cost  = REPLACE(Product_Cost,  '$', '');

ALTER TABLE products
    MODIFY Product_Price DECIMAL(10, 2),
    MODIFY Product_Cost  DECIMAL(10, 2);


-- ============================================================
-- QUESTION 1: Which product categories drive the biggest
--             profits, and is this consistent across store
--             locations?
-- ============================================================

-- ── View: total units sold per product ──────────────────────
CREATE VIEW product_sold_units AS
    SELECT
        Product_ID,
        SUM(Units) AS sold_units
    FROM sales
    GROUP BY Product_ID;


-- ── Overall profit by category (descending) ─────────────────
-- Result: Electronics generates the highest total profit.

SELECT
    p.Product_Category,
    SUM((p.Product_Price - p.Product_Cost) * psu.sold_units) AS total_profit
FROM product_sold_units AS psu
INNER JOIN products AS p ON p.Product_ID = psu.Product_ID
GROUP BY p.Product_Category
ORDER BY total_profit DESC;


-- ── View: units sold per product per store location ──────────
CREATE VIEW product_sold_units_by_location AS
    SELECT
        s.Product_ID,
        SUM(s.Units)        AS sold_units,
        st.Store_Location
    FROM sales AS s
    INNER JOIN stores AS st ON st.Store_ID = s.Store_ID
    GROUP BY s.Product_ID, st.Store_Location;


-- ── Profit by category AND store location ───────────────────
-- Result: Electronics leads in most locations,
-- but ranking shifts for Airport and Residential stores.

SELECT
    p.Product_Category,
    psl.Store_Location,
    SUM((p.Product_Price - p.Product_Cost) * psl.sold_units) AS total_profit
FROM product_sold_units_by_location AS psl
INNER JOIN products AS p ON p.Product_ID = psl.Product_ID
GROUP BY p.Product_Category, psl.Store_Location
ORDER BY psl.Store_Location, total_profit DESC;


-- ============================================================
-- QUESTION 2: Are there seasonal trends or patterns in sales?
-- ============================================================

-- ── Monthly sales volume and revenue ────────────────────────
-- Aggregating by month reveals trends that daily data hides.

SELECT
    YEAR(s.Date)                                              AS sale_year,
    MONTH(s.Date)                                            AS sale_month,
    MONTHNAME(s.Date)                                        AS month_name,
    COUNT(s.Sale_ID)                                         AS total_transactions,
    SUM(s.Units)                                             AS total_units_sold,
    SUM(p.Product_Price * s.Units)                           AS total_revenue,
    SUM((p.Product_Price - p.Product_Cost) * s.Units)        AS total_profit
FROM sales AS s
INNER JOIN products AS p ON p.Product_ID = s.Product_ID
GROUP BY YEAR(s.Date), MONTH(s.Date), MONTHNAME(s.Date)
ORDER BY sale_year, sale_month;


-- ── Quarter-level summary ────────────────────────────────────
-- Useful for spotting Q4 holiday spikes, slow Q1/Q3 periods, etc.

SELECT
    YEAR(s.Date)                                             AS sale_year,
    QUARTER(s.Date)                                          AS sale_quarter,
    COUNT(s.Sale_ID)                                         AS total_transactions,
    SUM(s.Units)                                             AS total_units_sold,
    SUM(p.Product_Price * s.Units)                           AS total_revenue,
    SUM((p.Product_Price - p.Product_Cost) * s.Units)        AS total_profit
FROM sales AS s
INNER JOIN products AS p ON p.Product_ID = s.Product_ID
GROUP BY YEAR(s.Date), QUARTER(s.Date)
ORDER BY sale_year, sale_quarter;


-- ── Day-of-week pattern ──────────────────────────────────────
-- Reveals whether weekends outperform weekdays (or vice versa).

SELECT
    DAYNAME(s.Date)                                          AS day_of_week,
    DAYOFWEEK(s.Date)                                        AS day_number,
    COUNT(s.Sale_ID)                                         AS total_transactions,
    SUM(s.Units)                                             AS total_units_sold,
    ROUND(AVG(s.Units), 2)                                   AS avg_units_per_transaction
FROM sales AS s
GROUP BY DAYNAME(s.Date), DAYOFWEEK(s.Date)
ORDER BY day_number;


-- ============================================================
-- QUESTION 3: Are we losing sales due to out-of-stock products?
-- ============================================================

-- ── Out-of-stock inventory with product details ──────────────
-- Shows which products are stocked out and their unit prices,
-- giving a sense of the revenue opportunity being missed.

SELECT
    i.Store_ID,
    st.Store_Name,
    st.Store_Location,
    i.Product_ID,
    p.Product_Name,
    p.Product_Category,
    p.Product_Price                                          AS unit_price,
    i.Stock_On_Hand
FROM inventory AS i
INNER JOIN products AS p  ON p.Product_ID  = i.Product_ID
INNER JOIN stores   AS st ON st.Store_ID   = i.Store_ID
WHERE i.Stock_On_Hand = 0
ORDER BY st.Store_Location, p.Product_Category;


-- ── Estimated lost revenue per store location ────────────────
-- Uses each product's average daily sales rate to estimate
-- how much revenue is being lost while it is out of stock.

SELECT
    st.Store_Location,
    p.Product_Name,
    p.Product_Category,
    p.Product_Price                                                      AS unit_price,
    ROUND(AVG(s.Units), 2)                                               AS avg_daily_units_sold,
    ROUND(p.Product_Price * AVG(s.Units), 2)                             AS estimated_daily_revenue_lost
FROM inventory AS i
INNER JOIN products AS p  ON p.Product_ID = i.Product_ID
INNER JOIN stores   AS st ON st.Store_ID  = i.Store_ID
INNER JOIN sales    AS s  ON s.Product_ID = i.Product_ID
                         AND s.Store_ID   = i.Store_ID
WHERE i.Stock_On_Hand = 0
GROUP BY st.Store_Location, p.Product_Name, p.Product_Category, p.Product_Price
ORDER BY estimated_daily_revenue_lost DESC;


-- ============================================================
-- QUESTION 4: What is the top-selling product in each store?
-- ============================================================

-- ── View: total units sold per product per store ─────────────
CREATE VIEW store_product_totals AS
    SELECT
        Store_ID,
        Product_ID,
        SUM(Units) AS total_units
    FROM sales
    GROUP BY Store_ID, Product_ID;


-- ── Top-selling product per store (with product details) ─────
-- Uses a correlated subquery to find the best performer
-- in each store, then joins for readable output.

SELECT
    spt.Store_ID,
    st.Store_Name,
    st.Store_Location,
    spt.Product_ID,
    p.Product_Name,
    p.Product_Category,
    spt.total_units
FROM store_product_totals AS spt
INNER JOIN stores   AS st ON st.Store_ID  = spt.Store_ID
INNER JOIN products AS p  ON p.Product_ID = spt.Product_ID
WHERE spt.total_units = (
    SELECT MAX(total_units)
    FROM store_product_totals
    WHERE Store_ID = spt.Store_ID
)
ORDER BY spt.Store_ID;


-- Top 3 products per store (using window function) ──
-- More flexible than the correlated subquery approach.

SELECT
    Store_ID,
    Store_Name,
    Store_Location,
    Product_ID,
    Product_Name,
    Product_Category,
    total_units,
    store_rank
FROM (
    SELECT
        spt.Store_ID,
        st.Store_Name,
        st.Store_Location,
        spt.Product_ID,
        p.Product_Name,
        p.Product_Category,
        spt.total_units,
        RANK() OVER (PARTITION BY spt.Store_ID ORDER BY spt.total_units DESC) AS store_rank
    FROM store_product_totals AS spt
    INNER JOIN stores   AS st ON st.Store_ID  = spt.Store_ID
    INNER JOIN products AS p  ON p.Product_ID = spt.Product_ID
) AS ranked
WHERE store_rank <= 3
ORDER BY Store_ID, store_rank;