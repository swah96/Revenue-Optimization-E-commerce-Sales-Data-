-- ============================================
-- E-COMMERCE DATA CLEANING & EDA - MySQL
-- ============================================

-- Create database
CREATE DATABASE IF NOT EXISTS ecommerce_analysis;
USE ecommerce_analysis;

-- ============================================
-- 1. CREATE TABLES
-- ============================================

-- Customers table
CREATE TABLE IF NOT EXISTS customers (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100),
    city VARCHAR(100),
    signup_date DATE
);

-- Products table
CREATE TABLE IF NOT EXISTS products (
    product_id INT PRIMARY KEY,
    name VARCHAR(100),
    category VARCHAR(50),
    price DECIMAL(10, 2)
);

-- Orders table
CREATE TABLE IF NOT EXISTS orders (
    order_id INT PRIMARY KEY,
    customer_id INT,
    order_date DATE,
    status VARCHAR(20),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

-- Order items table
CREATE TABLE IF NOT EXISTS order_items (
    item_id INT PRIMARY KEY,
    order_id INT,
    product_id INT,
    quantity INT,
    FOREIGN KEY (order_id) REFERENCES orders(order_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

-- Payments table
CREATE TABLE IF NOT EXISTS payments (
    payment_id INT PRIMARY KEY,
    order_id INT,
    amount DECIMAL(10, 2),
    payment_method VARCHAR(50),
    payment_date DATE,
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

-- ============================================
-- 2. DATA CLEANING CHECKS
-- ============================================

-- Check for duplicate customers by email
SELECT 
    email,
    COUNT(*) as count
FROM customers
GROUP BY email
HAVING COUNT(*) > 1;

-- Check for missing/null values in customers
SELECT 
    'customers' as table_name,
    SUM(CASE WHEN customer_id IS NULL THEN 1 ELSE 0 END) as null_customer_id,
    SUM(CASE WHEN name IS NULL OR name = '' THEN 1 ELSE 0 END) as null_name,
    SUM(CASE WHEN email IS NULL OR email = '' THEN 1 ELSE 0 END) as null_email,
    SUM(CASE WHEN city IS NULL OR city = '' THEN 1 ELSE 0 END) as null_city,
    SUM(CASE WHEN signup_date IS NULL THEN 1 ELSE 0 END) as null_signup_date
FROM customers;

-- Check for invalid prices in products
SELECT 
    product_id,
    name,
    price
FROM products
WHERE price < 0 OR price IS NULL;

-- Check for orphaned records (orders without customers)
SELECT 
    o.order_id,
    o.customer_id
FROM orders o
LEFT JOIN customers c ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL;

-- Check for orphaned order items
SELECT 
    oi.item_id,
    oi.order_id,
    oi.product_id
FROM order_items oi
LEFT JOIN orders o ON oi.order_id = o.order_id
LEFT JOIN products p ON oi.product_id = p.product_id
WHERE o.order_id IS NULL OR p.product_id IS NULL;

-- Check for orders without payments
SELECT 
    o.order_id,
    o.status
FROM orders o
LEFT JOIN payments p ON o.order_id = p.order_id
WHERE p.payment_id IS NULL AND o.status = 'Completed';

-- Check for negative quantities
SELECT 
    item_id,
    order_id,
    product_id,
    quantity
FROM order_items
WHERE quantity <= 0;

-- ============================================
-- 3. DATA QUALITY SUMMARY REPORT
-- ============================================

SELECT 'Data Quality Summary' as report_type;

SELECT 
    'Total Customers' as metric,
    COUNT(*) as value
FROM customers
UNION ALL
SELECT 
    'Total Products',
    COUNT(*)
FROM products
UNION ALL
SELECT 
    'Total Orders',
    COUNT(*)
FROM orders
UNION ALL
SELECT 
    'Total Order Items',
    COUNT(*)
FROM order_items
UNION ALL
SELECT 
    'Total Payments',
    COUNT(*)
FROM payments;

-- ============================================
-- 4. EXPLORATORY DATA ANALYSIS (EDA)
-- ============================================

-- A. CUSTOMER ANALYSIS
-- --------------------

-- Customer signup trends by month
SELECT 
    DATE_FORMAT(signup_date, '%Y-%m') as signup_month,
    COUNT(*) as new_customers
FROM customers
GROUP BY signup_month
ORDER BY signup_month;

-- Top 10 cities by customer count
SELECT 
    city,
    COUNT(*) as customer_count
FROM customers
GROUP BY city
ORDER BY customer_count DESC
LIMIT 10;

-- Customer lifetime value (CLV)
SELECT 
    c.customer_id,
    c.name,
    c.email,
    COUNT(DISTINCT o.order_id) as total_orders,
    COALESCE(SUM(p.amount), 0) as lifetime_value
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
LEFT JOIN payments p ON o.order_id = p.order_id
GROUP BY c.customer_id, c.name, c.email
ORDER BY lifetime_value DESC
LIMIT 20;

-- B. PRODUCT ANALYSIS
-- --------------------

-- Product sales summary
SELECT 
    p.product_id,
    p.name,
    p.category,
    p.price,
    COUNT(DISTINCT oi.order_id) as times_ordered,
    SUM(oi.quantity) as total_quantity_sold,
    SUM(oi.quantity * p.price) as total_revenue
FROM products p
LEFT JOIN order_items oi ON p.product_id = oi.product_id
GROUP BY p.product_id, p.name, p.category, p.price
ORDER BY total_revenue DESC;

-- Top 10 best-selling products by quantity
SELECT 
    p.product_id,
    p.name,
    p.category,
    SUM(oi.quantity) as total_quantity_sold
FROM products p
INNER JOIN order_items oi ON p.product_id = oi.product_id
GROUP BY p.product_id, p.name, p.category
ORDER BY total_quantity_sold DESC
LIMIT 10;

-- Top 10 highest revenue products
SELECT 
    p.product_id,
    p.name,
    p.category,
    p.price,
    SUM(oi.quantity) as total_quantity,
    SUM(oi.quantity * p.price) as total_revenue
FROM products p
INNER JOIN order_items oi ON p.product_id = oi.product_id
GROUP BY p.product_id, p.name, p.category, p.price
ORDER BY total_revenue DESC
LIMIT 10;

-- Category performance analysis
SELECT 
    p.category,
    COUNT(DISTINCT p.product_id) as product_count,
    SUM(oi.quantity) as total_quantity_sold,
    SUM(oi.quantity * p.price) as total_revenue,
    AVG(p.price) as avg_price
FROM products p
LEFT JOIN order_items oi ON p.product_id = oi.product_id
GROUP BY p.category
ORDER BY total_revenue DESC;

-- C. ORDER ANALYSIS
-- ------------------

-- Order status distribution
SELECT 
    status,
    COUNT(*) as order_count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM orders), 2) as percentage
FROM orders
GROUP BY status
ORDER BY order_count DESC;

-- Monthly order trends
SELECT 
    DATE_FORMAT(order_date, '%Y-%m') as order_month,
    COUNT(*) as total_orders,
    COUNT(CASE WHEN status = 'Completed' THEN 1 END) as completed_orders,
    COUNT(CASE WHEN status = 'Cancelled' THEN 1 END) as cancelled_orders,
    COUNT(CASE WHEN status = 'Shipped' THEN 1 END) as shipped_orders
FROM orders
GROUP BY order_month
ORDER BY order_month;

-- Average order value by status
SELECT 
    o.status,
    COUNT(DISTINCT o.order_id) as order_count,
    AVG(p.amount) as avg_order_value,
    SUM(p.amount) as total_revenue
FROM orders o
INNER JOIN payments p ON o.order_id = p.order_id
GROUP BY o.status;

-- Order size distribution (items per order)
SELECT 
    items_per_order,
    COUNT(*) as order_count
FROM (
    SELECT 
        order_id,
        COUNT(*) as items_per_order
    FROM order_items
    GROUP BY order_id
) as order_sizes
GROUP BY items_per_order
ORDER BY items_per_order;

-- D. REVENUE ANALYSIS
-- --------------------

-- Total revenue by payment method
SELECT 
    payment_method,
    COUNT(*) as transaction_count,
    SUM(amount) as total_revenue,
    AVG(amount) as avg_transaction_value,
    MIN(amount) as min_transaction,
    MAX(amount) as max_transaction
FROM payments
GROUP BY payment_method
ORDER BY total_revenue DESC;

-- Monthly revenue trends
SELECT 
    DATE_FORMAT(payment_date, '%Y-%m') as payment_month,
    COUNT(*) as transaction_count,
    SUM(amount) as total_revenue,
    AVG(amount) as avg_transaction
FROM payments
GROUP BY payment_month
ORDER BY payment_month;

-- Daily revenue (last 30 days)
SELECT 
    payment_date,
    COUNT(*) as transactions,
    SUM(amount) as daily_revenue
FROM payments
WHERE payment_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY)
GROUP BY payment_date
ORDER BY payment_date DESC;

-- Revenue by customer segment
SELECT 
    CASE 
        WHEN lifetime_value >= 10000 THEN 'High Value'
        WHEN lifetime_value >= 5000 THEN 'Medium Value'
        ELSE 'Low Value'
    END as customer_segment,
    COUNT(*) as customer_count,
    SUM(lifetime_value) as total_revenue,
    AVG(lifetime_value) as avg_lifetime_value
FROM (
    SELECT 
        c.customer_id,
        COALESCE(SUM(p.amount), 0) as lifetime_value
    FROM customers c
    LEFT JOIN orders o ON c.customer_id = o.customer_id
    LEFT JOIN payments p ON o.order_id = p.order_id
    GROUP BY c.customer_id
) as customer_values
GROUP BY customer_segment
ORDER BY avg_lifetime_value DESC;

-- E. ADVANCED INSIGHTS
-- ---------------------

-- Customer retention: repeat purchase rate
SELECT 
    'Customers with 1 order' as customer_type,
    COUNT(*) as customer_count
FROM (
    SELECT customer_id, COUNT(*) as order_count
    FROM orders
    GROUP BY customer_id
    HAVING order_count = 1
) as single_order
UNION ALL
SELECT 
    'Customers with 2+ orders',
    COUNT(*)
FROM (
    SELECT customer_id, COUNT(*) as order_count
    FROM orders
    GROUP BY customer_id
    HAVING order_count >= 2
) as repeat_customers;

-- Product affinity: products frequently bought together
SELECT 
    p1.name as product_1,
    p2.name as product_2,
    COUNT(*) as times_bought_together
FROM order_items oi1
INNER JOIN order_items oi2 ON oi1.order_id = oi2.order_id AND oi1.product_id < oi2.product_id
INNER JOIN products p1 ON oi1.product_id = p1.product_id
INNER JOIN products p2 ON oi2.product_id = p2.product_id
GROUP BY p1.name, p2.name
ORDER BY times_bought_together DESC
LIMIT 20;

-- Cancellation rate by customer
SELECT 
    c.customer_id,
    c.name,
    COUNT(o.order_id) as total_orders,
    SUM(CASE WHEN o.status = 'Cancelled' THEN 1 ELSE 0 END) as cancelled_orders,
    ROUND(SUM(CASE WHEN o.status = 'Cancelled' THEN 1 ELSE 0 END) * 100.0 / COUNT(o.order_id), 2) as cancellation_rate
FROM customers c
INNER JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.name
HAVING COUNT(o.order_id) >= 3 AND cancellation_rate > 30
ORDER BY cancellation_rate DESC;

-- ============================================
-- 6. CREATE SUMMARY VIEWS FOR REPORTING
-- ============================================

-- Customer summary view
CREATE OR REPLACE VIEW v_customer_summary AS
SELECT 
    c.customer_id,
    c.name,
    c.email,
    c.city,
    c.signup_date,
    COUNT(DISTINCT o.order_id) as total_orders,
    COALESCE(SUM(p.amount), 0) as lifetime_value,
    MAX(o.order_date) as last_order_date,
    DATEDIFF(CURDATE(), MAX(o.order_date)) as days_since_last_order
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
LEFT JOIN payments p ON o.order_id = p.order_id
GROUP BY c.customer_id, c.name, c.email, c.city, c.signup_date;

-- Product performance view
CREATE OR REPLACE VIEW v_product_performance AS
SELECT 
    p.product_id,
    p.name,
    p.category,
    p.price,
    COALESCE(SUM(oi.quantity), 0) as total_quantity_sold,
    COALESCE(COUNT(DISTINCT oi.order_id), 0) as times_ordered,
    COALESCE(SUM(oi.quantity * p.price), 0) as total_revenue
FROM products p
LEFT JOIN order_items oi ON p.product_id = oi.product_id
GROUP BY p.product_id, p.name, p.category, p.price;

-- Monthly metrics view
CREATE OR REPLACE VIEW v_monthly_metrics AS
SELECT 
    DATE_FORMAT(o.order_date, '%Y-%m') as month,
    COUNT(DISTINCT o.order_id) as total_orders,
    COUNT(DISTINCT o.customer_id) as unique_customers,
    COALESCE(SUM(p.amount), 0) as total_revenue,
    COALESCE(AVG(p.amount), 0) as avg_order_value
FROM orders o
LEFT JOIN payments p ON o.order_id = p.order_id
GROUP BY month;

-- Query the summary views
SELECT * FROM v_customer_summary ORDER BY lifetime_value DESC LIMIT 10;
SELECT * FROM v_product_performance ORDER BY total_revenue DESC LIMIT 10;
SELECT * FROM v_monthly_metrics ORDER BY month DESC;

-- ============================================
-- END OF SCRIPT
-- ============================================