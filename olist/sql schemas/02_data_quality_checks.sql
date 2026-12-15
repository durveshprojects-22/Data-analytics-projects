-- 02_data_quality_checks.sql
-- Olist project: data-quality checks run after loading all nine tables.
-- Results are recorded as comments. Decisions are in docs/data_quality_log.md.

USE olist;

-- 1. Date range of orders
SELECT MIN(order_purchase_timestamp) AS first_order,
       MAX(order_purchase_timestamp) AS last_order
FROM orders;
-- Result: 2016-09-04 to 2018-10-17

-- 2. Order status mix
SELECT order_status, COUNT(*) AS orders
FROM orders
GROUP BY order_status
ORDER BY orders DESC;
-- Result: delivered 96,478 | shipped 1,107 | canceled 625 | unavailable 609
--         invoiced 314 | processing 301 | created 5 | approved 2

-- 3. Delivered orders with no delivery date
SELECT COUNT(*) AS delivered_without_date
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NULL;
-- Result: 8

-- 4. Timestamps in an impossible order
SELECT
  SUM(order_delivered_customer_date < order_purchase_timestamp) AS delivered_before_purchase,
  SUM(order_delivered_carrier_date < order_purchase_timestamp) AS carrier_before_purchase,
  SUM(order_delivered_customer_date < order_delivered_carrier_date) AS customer_before_carrier
FROM orders;
-- Result: 0 | 166 | 23

-- 5. Customer rows vs. real people (customer_id is per order)
SELECT COUNT(*) AS customer_rows,
       COUNT(DISTINCT customer_unique_id) AS unique_people
FROM customers;
-- Result: 99,441 rows, 96,096 unique people

-- 6. Orders with no items or no payments
SELECT
  (SELECT COUNT(*) FROM orders o
   LEFT JOIN order_items i ON i.order_id = o.order_id
   WHERE i.order_id IS NULL) AS orders_without_items,
  (SELECT COUNT(*) FROM orders o
   LEFT JOIN order_payments p ON p.order_id = o.order_id
   WHERE p.order_id IS NULL) AS orders_without_payments;
-- Result: 775 | 1

-- 7. Products: missing category and weight
SELECT SUM(product_category_name IS NULL) AS no_category,
       SUM(product_weight_g IS NULL) AS no_weight
FROM products;
-- Result: 610 | 2

-- 8. Product categories with no English translation
SELECT DISTINCT p.product_category_name
FROM products p
LEFT JOIN category_translation t
       ON t.product_category_name = p.product_category_name
WHERE p.product_category_name IS NOT NULL
  AND t.product_category_name IS NULL;
-- Result: pc_gamer, portateis_cozinha_e_preparadores_de_alimentos

-- 9. Geolocation: rows vs. distinct zip prefixes
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT geolocation_zip_code_prefix) AS zip_prefixes
FROM geolocation;
-- Result: 1,000,163 rows, 19,015 zip prefixes

-- 10. Payment types and minimum values
SELECT payment_type, COUNT(*) AS n, MIN(payment_value) AS min_value
FROM order_payments
GROUP BY payment_type;
-- Result: credit_card 76,795 (min 0.01) | boleto 19,784 (min 11.62)
--         voucher 5,775 (min 0.00) | debit_card 1,529 (min 13.38)
--         not_defined 3 (min 0.00)

-- 11. Monthly order volume (sets the analysis window)
SELECT DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS ym, COUNT(*) AS orders
FROM orders
GROUP BY ym
ORDER BY ym;
-- Result: 2016 has only 329 orders (no orders in 2016-11);
--         2017-01 to 2018-08 has 99,092 orders;
--         2018-09 and 2018-10 have 20 orders. Peak month: 2017-11 (7,544).

-- 12. Status of orders that have no items
SELECT o.order_status, COUNT(*) AS orders
FROM orders o
LEFT JOIN order_items i ON i.order_id = o.order_id
WHERE i.order_id IS NULL
GROUP BY o.order_status
ORDER BY orders DESC;
-- Result: unavailable 603 | canceled 164 | created 5 | invoiced 2 | shipped 1
--         (none are delivered)

-- 13. Orders with no review (expected about 768; confirm)
SELECT COUNT(*) AS orders_without_review
FROM orders o
LEFT JOIN order_reviews r ON r.order_id = o.order_id
WHERE r.order_id IS NULL;
-- Result: (768)

-- 14. Zero-value payments by type
SELECT payment_type, COUNT(*) AS zero_value_rows
FROM order_payments
WHERE payment_value = 0
GROUP BY payment_type;
-- Result: [not_defined	3 | voucher	6 (9 rows in total)]

-- DATA FIX: add the two missing category translations (rerunnable)
INSERT IGNORE INTO category_translation
  (product_category_name, product_category_name_english)
VALUES ('pc_gamer', 'pc_gamer'),
       ('portateis_cozinha_e_preparadores_de_alimentos',
        'portable_kitchen_and_food_preparers');

-- Verify the fix: should return no rows
SELECT DISTINCT p.product_category_name
FROM products p
LEFT JOIN category_translation t
       ON t.product_category_name = p.product_category_name
WHERE p.product_category_name IS NOT NULL
  AND t.product_category_name IS NULL;