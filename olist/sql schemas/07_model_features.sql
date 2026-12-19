-- 07_model_features.sql
-- Olist project: one row per clean order with only the information that is
-- known AT CHECKOUT, plus the target. Used by notebooks/04_late_delivery_model.ipynb.
--
-- Included: promised days (the estimated date is shown at purchase), purchase
-- time, states, distance, freight, order value, item counts, weight, volume,
-- first item's category.
-- Excluded on purpose (they exist only after purchase and would leak the answer):
-- approval, carrier and delivery dates, stage days, delivery_days, review score.

USE olist;

CREATE OR REPLACE VIEW v_order_features AS
WITH item_totals AS (
  SELECT i.order_id,
         COUNT(*)                    AS item_count,
         COUNT(DISTINCT i.seller_id) AS seller_count,
         SUM(i.price)                AS items_value,
         SUM(i.freight_value)        AS freight_value,
         SUM(p.product_weight_g)     AS total_weight_g,
         SUM(p.volume_cm3)           AS total_volume_cm3
  FROM order_items i
  JOIN v_products_clean p ON p.product_id = i.product_id
  GROUP BY i.order_id
),
first_item AS (
  SELECT i.order_id, p.category
  FROM order_items i
  JOIN v_products_clean p ON p.product_id = i.product_id
  WHERE i.order_item_id = 1
)
SELECT o.order_id,
       o.purchase_ts,
       DATE_FORMAT(o.purchase_ts, '%Y-%m') AS purchase_month,
       DAYOFWEEK(o.purchase_ts)            AS purchase_dow,
       HOUR(o.purchase_ts)                 AS purchase_hour,
       o.promised_days,
       o.customer_state,
       d.seller_state,
       d.same_state,
       d.distance_km,
       t.item_count,
       t.seller_count,
       t.items_value,
       t.freight_value,
       t.total_weight_g,
       t.total_volume_cm3,
       f.category,
       o.is_late AS target_is_late
FROM v_orders_clean o
JOIN item_totals t   ON t.order_id = o.order_id
JOIN first_item f    ON f.order_id = o.order_id
LEFT JOIN v_order_distance d ON d.order_id = o.order_id;

-- ------------------------------------------------------------
-- Validation
-- ------------------------------------------------------------
-- 1. One row per clean order (the two numbers must match: 96,203)
SELECT COUNT(*) AS rows_, COUNT(DISTINCT order_id) AS distinct_orders
FROM v_order_features;
-- Result: (96,203 rows; 96,203 distinct orders)

-- 2. Missing values per feature
SELECT SUM(distance_km IS NULL)      AS no_distance,
       SUM(seller_state IS NULL)     AS no_seller_state,
       SUM(total_weight_g IS NULL)   AS no_weight,
       SUM(total_volume_cm3 IS NULL) AS no_volume
FROM v_order_features;
-- Result: (479 without distance; 0 without seller state; 16 without weight; 16 without volume)


-- 3. Late rate by train and test period (the split used in the model)
SELECT CASE WHEN purchase_ts < '2018-04-01' THEN 'train' ELSE 'test' END AS period,
       COUNT(*) AS orders,
       SUM(target_is_late) AS late_orders,
       ROUND(100 * AVG(target_is_late), 2) AS late_pct
FROM v_order_features
GROUP BY period;
-- Result: ( train (before 2018-04): 64,053 orders, 5,110 late (7.98%); test (2018-04 onward): 32,150 orders, 1,421 late (4.42%))

