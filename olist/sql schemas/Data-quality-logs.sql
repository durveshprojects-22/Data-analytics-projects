USE olist;

-- 1. Date range and order status mix
SELECT MIN(order_purchase_timestamp) AS first_order,
       MAX(order_purchase_timestamp) AS last_order
FROM orders;

SELECT order_status, COUNT(*) AS orders
FROM orders
GROUP BY order_status
ORDER BY orders DESC;

-- 2. Delivered orders with no delivery date
SELECT COUNT(*) AS delivered_without_date
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NULL;

-- 3. Timestamps in an impossible order
SELECT
  SUM(order_delivered_customer_date < order_purchase_timestamp) AS delivered_before_purchase,
  SUM(order_delivered_carrier_date < order_purchase_timestamp) AS carrier_before_purchase,
  SUM(order_delivered_customer_date < order_delivered_carrier_date) AS customer_before_carrier
FROM orders;

-- 4. Customers: rows vs. real people
SELECT COUNT(*) AS customer_rows,
       COUNT(DISTINCT customer_unique_id) AS unique_people
FROM customers;

-- 5. Orders with no items or no payments
SELECT
  (SELECT COUNT(*) FROM orders o
   LEFT JOIN order_items i ON i.order_id = o.order_id
   WHERE i.order_id IS NULL) AS orders_without_items,
  (SELECT COUNT(*) FROM orders o
   LEFT JOIN order_payments p ON p.order_id = o.order_id
   WHERE p.order_id IS NULL) AS orders_without_payments;

-- 6. Products: missing values and categories without a translation
SELECT SUM(product_category_name IS NULL) AS no_category,
       SUM(product_weight_g IS NULL) AS no_weight
FROM products;

SELECT DISTINCT p.product_category_name
FROM products p
LEFT JOIN category_translation t
       ON t.product_category_name = p.product_category_name
WHERE p.product_category_name IS NOT NULL
  AND t.product_category_name IS NULL;

-- 7. Geolocation: rows vs. distinct zip prefixes
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT geolocation_zip_code_prefix) AS zip_prefixes
FROM geolocation;

-- 8. Payments: types and minimum values
SELECT payment_type, COUNT(*) AS n, MIN(payment_value) AS min_value
FROM order_payments
GROUP BY payment_type;