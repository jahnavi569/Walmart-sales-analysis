-- =====================================================
-- 1. DATABASE SETUP
-- =====================================================
CREATE DATABASE IF NOT EXISTS walmartSales;
USE walmartSales;

-- =====================================================
-- 2. TABLE CREATION
-- =====================================================
CREATE TABLE IF NOT EXISTS sales(
	invoice_id VARCHAR(30) PRIMARY KEY,
    branch VARCHAR(5),
    city VARCHAR(30),
    customer_type VARCHAR(30),
    gender VARCHAR(30),
    product_line VARCHAR(100),
    unit_price DECIMAL(10,2),
    quantity INT,
    tax_pct FLOAT,
    total DECIMAL(12,4),
    date DATE,
    time TIME,
    payment VARCHAR(15),
    cogs DECIMAL(10,2),
    gross_margin_pct FLOAT,
    gross_income DECIMAL(12,4),
    rating FLOAT(2,1)
);

-- =====================================================
-- 3. FEATURE ENGINEERING
-- =====================================================

-- Time of Day
ALTER TABLE sales ADD COLUMN time_of_day VARCHAR(20);

UPDATE sales
SET time_of_day =
CASE
    WHEN HOUR(time) BETWEEN 0 AND 11 THEN 'Morning'
    WHEN HOUR(time) BETWEEN 12 AND 16 THEN 'Afternoon'
    ELSE 'Evening'
END;

-- Day & Month
ALTER TABLE sales ADD COLUMN day_name VARCHAR(10);
ALTER TABLE sales ADD COLUMN month_name VARCHAR(10);

UPDATE sales
SET day_name = DAYNAME(date),
    month_name = MONTHNAME(date);

-- =====================================================
-- 4. KPI ANALYSIS
-- =====================================================

-- Total Business KPIs
SELECT 
    SUM(total) AS total_revenue,
    SUM(cogs) AS total_cogs,
    SUM(gross_income) AS total_profit,
    SUM(quantity) AS total_units
FROM sales;

-- Profit Margin
SELECT 
    ROUND(SUM(gross_income) / SUM(total) * 100, 2) AS profit_margin_pct
FROM sales;

-- Average Basket Value
SELECT 
    ROUND(AVG(total), 2) AS avg_basket_value
FROM sales;

-- Total Transactions
SELECT 
    COUNT(*) AS total_transactions
FROM sales;

-- =====================================================
-- 5. TIME ANALYSIS
-- =====================================================

-- Sales by Time of Day
SELECT 
    time_of_day,
    SUM(total) AS revenue
FROM sales
GROUP BY time_of_day
ORDER BY revenue DESC;

-- Sales by Day
SELECT 
    day_name,
    SUM(total) AS revenue
FROM sales
GROUP BY day_name
ORDER BY revenue DESC;

-- Monthly Sales Trend
SELECT 
    month_name,
    SUM(total) AS revenue
FROM sales
GROUP BY month_name
ORDER BY FIELD(month_name,
'January','February','March','April','May','June',
'July','August','September','October','November','December');

-- Running Total Sales (WINDOW FUNCTION)
SELECT 
    date,
    SUM(total) AS daily_sales,
    SUM(SUM(total)) OVER (ORDER BY date) AS running_total
FROM sales
GROUP BY date
ORDER BY date;

-- =====================================================
-- 6. PRODUCT ANALYSIS
-- =====================================================

-- Revenue by Product Line
SELECT 
    product_line,
    SUM(total) AS revenue
FROM sales
GROUP BY product_line
ORDER BY revenue DESC;

-- Quantity Sold by Product
SELECT 
    product_line,
    SUM(quantity) AS total_units
FROM sales
GROUP BY product_line
ORDER BY total_units DESC;

-- Product Efficiency
SELECT 
    product_line,
    SUM(quantity) AS units,
    SUM(total) AS revenue,
    ROUND(SUM(total)/SUM(quantity),2) AS revenue_per_unit
FROM sales
GROUP BY product_line
ORDER BY revenue_per_unit DESC;

-- Top Product Lines (Ranking)
SELECT *
FROM (
    SELECT 
        product_line,
        SUM(total) AS revenue,
        RANK() OVER (ORDER BY SUM(total) DESC) AS rnk
    FROM sales
    GROUP BY product_line
) t
WHERE rnk <= 5;

-- =====================================================
-- 7. CUSTOMER ANALYSIS
-- =====================================================

-- Revenue by Customer Type
SELECT 
    customer_type,
    SUM(total) AS revenue
FROM sales
GROUP BY customer_type
ORDER BY revenue DESC;

-- Gender Analysis
SELECT 
    gender,
    SUM(total) AS revenue
FROM sales
GROUP BY gender;

-- Payment Methods
SELECT 
    payment,
    COUNT(*) AS transactions,
    SUM(total) AS revenue,
    AVG(total) AS avg_ticket_size
FROM sales
GROUP BY payment
ORDER BY revenue DESC;

-- Customer Segmentation
SELECT 
    customer_type,
    SUM(total) AS revenue,
    CASE 
        WHEN SUM(total) > 50000 THEN 'High Value'
        WHEN SUM(total) BETWEEN 20000 AND 50000 THEN 'Mid Value'
        ELSE 'Low Value'
    END AS segment
FROM sales
GROUP BY customer_type;

-- =====================================================
-- 8. BRANCH & CITY ANALYSIS
-- =====================================================

-- Revenue by Branch
SELECT 
    branch,
    city,
    SUM(total) AS revenue
FROM sales
GROUP BY branch, city
ORDER BY revenue DESC;

-- Top Cities (Ranking)
SELECT *
FROM (
    SELECT 
        city,
        SUM(total) AS revenue,
        DENSE_RANK() OVER (ORDER BY SUM(total) DESC) AS rnk
    FROM sales
    GROUP BY city
) t
WHERE rnk <= 3;

-- =====================================================
-- 9. ADVANCED INSIGHTS
-- =====================================================

-- Rating Analysis
SELECT 
    product_line,
    AVG(rating) AS avg_rating
FROM sales
GROUP BY product_line
ORDER BY avg_rating DESC;

-- Tax Analysis
SELECT 
    city,
    AVG(tax_pct) AS avg_tax
FROM sales
GROUP BY city
ORDER BY avg_tax DESC;

-- Final Combined Insight View
SELECT 
    product_line,
    city,
    customer_type,
    SUM(total) AS revenue,
    AVG(rating) AS avg_rating
FROM sales
GROUP BY product_line, city, customer_type
ORDER BY revenue DESC;
