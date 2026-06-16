-- =====================================================
-- 1. DATABASE SETUP
-- =====================================================
CREATE DATABASE IF NOT EXISTS walmart_sales_analytics;
USE walmart_sales_analytics;

-- =====================================================
-- 2. TABLE CREATION
-- =====================================================
CREATE TABLE IF NOT EXISTS sales (
    invoice_id VARCHAR(30) PRIMARY KEY,
    branch VARCHAR(5),
    city VARCHAR(30),
    customer_type VARCHAR(30),
    gender VARCHAR(10),
    product_line VARCHAR(100),
    unit_price DECIMAL(10,2),
    quantity INT,
    tax_pct DECIMAL(5,2),
    total DECIMAL(12,2),
    date DATE,
    time TIME,
    payment VARCHAR(15),
    cogs DECIMAL(12,2),
    gross_margin_pct DECIMAL(5,2),
    gross_income DECIMAL(12,2),
    rating DECIMAL(2,1)
);

-- =====================================================
-- 3. FEATURE ENGINEERING
-- =====================================================

-- Time of Day
ALTER TABLE sales ADD COLUMN time_of_day VARCHAR(20);

UPDATE sales
SET time_of_day = CASE
    WHEN HOUR(time) BETWEEN 5 AND 11 THEN 'Morning'
    WHEN HOUR(time) BETWEEN 12 AND 17 THEN 'Afternoon'
    WHEN HOUR(time) BETWEEN 18 AND 22 THEN 'Evening'
    ELSE 'Night'
END;

-- Day Type
ALTER TABLE sales ADD COLUMN day_type VARCHAR(10);

UPDATE sales
SET day_type = CASE
    WHEN DAYOFWEEK(date) IN (1,7) THEN 'Weekend'
    ELSE 'Weekday'
END;

-- Revenue Per Unit
ALTER TABLE sales ADD COLUMN revenue_per_unit DECIMAL(10,2);

UPDATE sales
SET revenue_per_unit = total / NULLIF(quantity,0);

-- =====================================================
-- 4. KPI ANALYSIS
-- =====================================================

SELECT 
    ROUND(SUM(total),2) AS total_revenue,
    ROUND(SUM(gross_income),2) AS total_profit,
    SUM(quantity) AS total_units,
    COUNT(DISTINCT invoice_id) AS total_transactions,
    ROUND(AVG(total),2) AS avg_order_value,
    ROUND(AVG(rating),2) AS avg_rating
FROM sales;

-- Profit Margin
SELECT 
    ROUND(SUM(gross_income)/SUM(total)*100,2) AS profit_margin_pct
FROM sales;

-- =====================================================
-- 5. TIME ANALYSIS
-- =====================================================

-- Revenue by Time of Day
SELECT 
    time_of_day,
    SUM(total) AS revenue
FROM sales
GROUP BY time_of_day
ORDER BY revenue DESC;

-- Weekend vs Weekday
SELECT 
    day_type,
    SUM(total) AS revenue
FROM sales
GROUP BY day_type;

-- Running Total Revenue
SELECT 
    date,
    SUM(total) AS daily_revenue,
    SUM(SUM(total)) OVER (ORDER BY date) AS running_revenue
FROM sales
GROUP BY date
ORDER BY date;

-- =====================================================
-- 6. PRODUCT ANALYSIS
-- =====================================================

-- Revenue by Product Line (% contribution included)
SELECT 
    product_line,
    SUM(total) AS revenue,
    ROUND(SUM(total)*100 / SUM(SUM(total)) OVER (),2) AS revenue_pct
FROM sales
GROUP BY product_line
ORDER BY revenue DESC;

-- Top Product Lines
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

-- Profitability by Product
SELECT 
    product_line,
    SUM(gross_income) AS profit,
    SUM(total) AS revenue,
    ROUND(SUM(gross_income)/SUM(total)*100,2) AS profit_margin
FROM sales
GROUP BY product_line
ORDER BY profit_margin DESC;

-- =====================================================
-- 7. CUSTOMER ANALYSIS
-- =====================================================

-- Customer Type Contribution
SELECT 
    customer_type,
    SUM(total) AS revenue,
    ROUND(SUM(total)*100 / SUM(SUM(total)) OVER (),2) AS contribution_pct
FROM sales
GROUP BY customer_type;

-- Payment Behavior
SELECT 
    payment,
    COUNT(*) AS transactions,
    SUM(total) AS revenue,
    ROUND(AVG(total),2) AS avg_ticket_size
FROM sales
GROUP BY payment
ORDER BY revenue DESC;

-- Customer Segmentation
SELECT 
    customer_type,
    SUM(total) AS revenue,
    CASE 
        WHEN SUM(total) > 60000 THEN 'High Value'
        WHEN SUM(total) BETWEEN 30000 AND 60000 THEN 'Mid Value'
        ELSE 'Low Value'
    END AS segment
FROM sales
GROUP BY customer_type;

-- =====================================================
-- 8. LOCATION ANALYSIS
-- =====================================================

-- City Contribution
SELECT 
    city,
    SUM(total) AS revenue,
    ROUND(SUM(total)*100 / SUM(SUM(total)) OVER (),2) AS city_share_pct
FROM sales
GROUP BY city
ORDER BY revenue DESC;

-- Branch Performance
SELECT 
    branch,
    city,
    SUM(total) AS revenue,
    AVG(rating) AS avg_rating
FROM sales
GROUP BY branch, city
ORDER BY revenue DESC;

-- =====================================================
-- 9. FINAL INSIGHT VIEW (DASHBOARD TABLE)
-- =====================================================

SELECT 
    product_line,
    city,
    customer_type,
    SUM(total) AS revenue,
    SUM(gross_income) AS profit,
    AVG(rating) AS avg_rating,
    COUNT(*) AS transactions
FROM sales
GROUP BY product_line, city, customer_type
ORDER BY revenue DESC;
