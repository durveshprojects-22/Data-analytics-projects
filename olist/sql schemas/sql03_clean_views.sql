-- 03_clean_views.sql
-- Olist project: clean analysis layer. Applies the cleaning rules in
-- docs/data_quality_log.md. All KPI, Python and Power BI work reads from
-- these views, not from the raw tables.
--
-- Layers: raw tables -> clean views (this file) -> analysis queries.

USE olist;

-- ------------------------------------------------------------
-- 0. Definition check: estimated delivery dates should be at midnight,
--    so delivery dates must be compared as DATES, not timestamps.
--    Otherwise a delivery on the promised day (after 00:00) counts as late.
-- ------------------------------------------------------------
-- Expected: 0
SELECT COUNT(*) AS non_midnight_estimates
FROM orders
WHERE TIME(order_estimated_delivery_date) <> '00:00:00';

-- How much does the definition matter?
SELECT COUNT(*) AS delivered_orders,
       SUM(order_delivered_customer_date > order_estimated_delivery_date)
         AS late_by_timestamp,
       SUM(DATE(order_delivered_customer_date) > DATE(order_estimated_delivery_date))
         AS late_by_date
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL;

-- ------------------------------------------------------------
-- 1. Geography: one row per zip prefix (log row 13)
--    Points outside Brazil's bounding box are dropped before averaging.
-- ------------------------------------------------------------
DROP TABLE IF EXISTS geo_zip;
CREATE TABLE geo_zip (
  zip_prefix INT PRIMARY KEY,
  lat DECIMAL(10,7),
  lng DECIMAL(10,7),
  source_rows INT
);

INSERT INTO geo_zip (zip_prefix, lat, lng, source_rows)
SELECT geolocation_zip_code_prefix,
       AVG(geolocation_lat),
       AVG(geolocation_lng),
       COUNT(*)
FROM geolocation
WHERE geolocation_lat BETWEEN -34 AND 6
  AND geolocation_lng BETWEEN -74 AND -34
GROUP BY geolocation_zip_code_prefix;

-- ------------------------------------------------------------
-- 2. Reviews: one per order, the latest (log row 2)
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_order_review AS
SELECT order_id, review_score, review_creation_date, review_answer_timestamp
FROM (
  SELECT r.*,
         ROW_NUMBER() OVER (
           PARTITION BY r.order_id
           ORDER BY r.review_answer_timestamp DESC, r.review_pk DESC
         ) AS rn
  FROM order_reviews r
) ranked
WHERE rn = 1;

-- ------------------------------------------------------------
-- 3. Orders: delivered, in the analysis window (log rows 4-8, 10)
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_orders_clean AS
WITH base AS (
  SELECT o.order_id,
         o.customer_id,
         c.customer_unique_id,
         c.customer_state,
         c.customer_zip_code_prefix,
         o.order_purchase_timestamp       AS purchase_ts,
         o.order_approved_at              AS approved_ts,
         o.order_delivered_carrier_date   AS carrier_ts,
         o.order_delivered_customer_date  AS delivered_ts,
         o.order_estimated_delivery_date  AS estimated_ts,
         (o.order_delivered_carrier_date IS NOT NULL
          AND o.order_delivered_carrier_date >= o.order_purchase_timestamp
          AND o.order_delivered_customer_date >= o.order_delivered_carrier_date
         ) AS is_stage_valid
  FROM orders o
  JOIN customers c ON c.customer_id = o.customer_id
  WHERE o.order_status = 'delivered'
    AND o.order_delivered_customer_date IS NOT NULL
    AND o.order_purchase_timestamp >= '2017-01-01'
    AND o.order_purchase_timestamp <  '2018-09-01'
)
SELECT order_id, customer_id, customer_unique_id, customer_state,
       customer_zip_code_prefix,
       purchase_ts, approved_ts, carrier_ts, delivered_ts, estimated_ts,
       DATEDIFF(delivered_ts, purchase_ts)       AS delivery_days,
       DATEDIFF(estimated_ts, purchase_ts)       AS promised_days,
       DATEDIFF(delivered_ts, estimated_ts)      AS days_vs_estimate,
       (DATE(delivered_ts) > DATE(estimated_ts)) AS is_late,
       is_stage_valid,
       CASE WHEN is_stage_valid THEN DATEDIFF(carrier_ts, approved_ts) END
         AS seller_days,
       CASE WHEN is_stage_valid THEN DATEDIFF(delivered_ts, carrier_ts) END
         AS carrier_days
FROM base;

-- ------------------------------------------------------------
-- 4. One-row-per-order summaries of items and payments (log rows 9, 14)
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_order_items_agg AS
SELECT order_id,
       COUNT(*)                  AS item_count,
       SUM(price)                AS items_value,
       SUM(freight_value)        AS freight_value,
       COUNT(DISTINCT seller_id) AS seller_count
FROM order_items
GROUP BY order_id;

CREATE OR REPLACE VIEW v_order_payments_agg AS
SELECT order_id, SUM(payment_value) AS paid_value
FROM order_payments
WHERE payment_value > 0
GROUP BY order_id;

-- ------------------------------------------------------------
-- 5. Order master: one row per clean order, with review, items and payment
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_order_master AS
SELECT o.*,
       r.review_score,
       i.item_count, i.items_value, i.freight_value, i.seller_count,
       p.paid_value
FROM v_orders_clean o
LEFT JOIN v_order_review       r ON r.order_id = o.order_id
LEFT JOIN v_order_items_agg    i ON i.order_id = o.order_id
LEFT JOIN v_order_payments_agg p ON p.order_id = o.order_id;

-- ------------------------------------------------------------
-- 6. Products: English category with fallbacks (log rows 11, 12)
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_products_clean AS
SELECT p.product_id,
       COALESCE(t.product_category_name_english,
                p.product_category_name,
                'unknown') AS category,
       p.product_weight_g,
       p.product_length_cm * p.product_height_cm * p.product_width_cm
         AS volume_cm3,
       p.product_photos_qty
FROM products p
LEFT JOIN category_translation t
       ON t.product_category_name = p.product_category_name;

-- ------------------------------------------------------------
-- 7. Item level: for seller and category analysis (clean orders only)
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_order_items_clean AS
SELECT i.order_id, i.order_item_id, i.product_id, p.category,
       i.seller_id, s.seller_state, s.seller_zip_code_prefix,
       i.price, i.freight_value, p.product_weight_g, p.volume_cm3
FROM order_items i
JOIN v_orders_clean    o ON o.order_id = i.order_id
JOIN sellers           s ON s.seller_id = i.seller_id
JOIN v_products_clean  p ON p.product_id = i.product_id;

-- ------------------------------------------------------------
-- 8. Validation
-- ------------------------------------------------------------
-- 8a. v_order_master must have exactly one row per order (the two numbers match)
SELECT COUNT(*) AS rows_, COUNT(DISTINCT order_id) AS distinct_orders
FROM v_order_master;

-- 8b. Size of each layer
SELECT 'v_orders_clean' AS view_name, COUNT(*) AS n FROM v_orders_clean
UNION ALL SELECT 'v_order_master', COUNT(*) FROM v_order_master
UNION ALL SELECT 'v_order_items_clean', COUNT(*) FROM v_order_items_clean
UNION ALL SELECT 'geo_zip', COUNT(*) FROM geo_zip;

-- 8c. Smoke test again, on the clean layer: late vs. on-time review score
SELECT CASE WHEN is_late = 1 THEN 'Late' ELSE 'On time' END AS delivery_status,
       COUNT(*) AS orders,
       ROUND(AVG(review_score), 2) AS avg_review
FROM v_order_master
WHERE review_score IS NOT NULL
GROUP BY delivery_status;