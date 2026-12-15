-- 04_delivery_kpis.sql
-- Olist project: delivery and customer-experience KPIs.
-- All queries read from the clean views in 03_clean_views.sql.
-- Late = delivery DATE later than the estimated DATE (see log row 15).
-- Record each result in the "Result" comment after running.

USE olist;

-- ------------------------------------------------------------
-- Q1. Overall KPIs
-- Business question: how often are orders late, and how big is the gap
-- between promised and actual delivery?
-- ------------------------------------------------------------
SELECT COUNT(*)                        AS orders,
       SUM(is_late)                    AS late_orders,
       ROUND(100 * AVG(is_late), 2)    AS late_pct,
       ROUND(AVG(delivery_days), 1)    AS avg_delivery_days,
       ROUND(AVG(promised_days), 1)    AS avg_promised_days,
       ROUND(AVG(days_vs_estimate), 1) AS avg_days_vs_estimate,
       ROUND(AVG(review_score), 2)     AS avg_review
FROM v_order_master;
-- Result: (	orders	late_orders	late_pct	avg_delivery_days	avg_promised_days	avg_days_vs_estimate	avg_review
--            	96203	 6531	    6.79	    12.5	            24.3	            -11.8	                 4.16)

-- ------------------------------------------------------------
-- Q2. Monthly volume and late rate
-- Business question: does lateness rise in high-volume months?
-- ------------------------------------------------------------
SELECT DATE_FORMAT(purchase_ts, '%Y-%m') AS ym,
       COUNT(*)                          AS orders,
       SUM(is_late)                      AS late_orders,
       ROUND(100 * AVG(is_late), 2)      AS late_pct,
       ROUND(AVG(review_score), 2)       AS avg_review
FROM v_order_master
GROUP BY ym
ORDER BY ym;
-- Result: (late rate 1-7% in most months; spikes in 2017-11 (12.40%), 2018-02 (14.13%), 2018-03 (18.96%))

-- ------------------------------------------------------------
-- Q3. Late orders by customer state: rate, count, share, running total
-- Business question: which states drive the most late orders?
-- ------------------------------------------------------------
WITH state_stats AS (
  SELECT customer_state,
         COUNT(*)     AS orders,
         SUM(is_late) AS late_orders
  FROM v_order_master
  GROUP BY customer_state
)
SELECT customer_state,
       orders,
       late_orders,
       ROUND(100 * late_orders / orders, 2) AS late_pct,
       ROUND(100 * late_orders / SUM(late_orders) OVER (), 1) AS share_of_all_late,
       ROUND(100 * SUM(late_orders) OVER (
                ORDER BY late_orders DESC, customer_state
                ROWS UNBOUNDED PRECEDING)
             / SUM(late_orders) OVER (), 1) AS cum_share
FROM state_stats
ORDER BY late_orders DESC;
-- Result: (SP 1,817 late orders (4.50%); RJ 1,495 (12.14%); MG 519 (4.59%); BA 396 (12.17%); top 5 states = 69.7% of late orders)

-- ------------------------------------------------------------
-- Q4. Where does the time go: seller handling vs. carrier transit
-- Business question: is lateness a seller problem or a carrier problem?
-- Uses only orders with valid stage timestamps (log rows 7 and 8).
-- ------------------------------------------------------------
SELECT CASE WHEN is_late = 1 THEN 'Late' ELSE 'On time' END AS delivery_status,
       COUNT(*)                      AS orders,
       ROUND(AVG(seller_days), 1)    AS avg_seller_days,
       ROUND(AVG(carrier_days), 1)   AS avg_carrier_days
FROM v_order_master
WHERE is_stage_valid = 1
GROUP BY delivery_status;
-- Result: ( on time: seller 2.5 days, carrier 7.9 days; late: seller 5.4 days, carrier 27.9 days)

-- ------------------------------------------------------------
-- Q5. Review score by how early or late the order arrived
-- Business question: how many days late before reviews drop sharply?
-- ------------------------------------------------------------
SELECT CASE
         WHEN days_vs_estimate <= -8 THEN '1) 8+ days early'
         WHEN days_vs_estimate < 0   THEN '2) 1-7 days early'
         WHEN days_vs_estimate = 0   THEN '3) on promised day'
         WHEN days_vs_estimate <= 3  THEN '4) 1-3 days late'
         WHEN days_vs_estimate <= 7  THEN '5) 4-7 days late'
         ELSE '6) 8+ days late'
       END AS delay_bucket,
       COUNT(*)                          AS orders,
       ROUND(AVG(review_score), 2)       AS avg_review,
       ROUND(100 * AVG(review_score <= 2), 1) AS pct_low_review
FROM v_order_master
WHERE review_score IS NOT NULL
GROUP BY delay_bucket
ORDER BY delay_bucket;
-- Result: (avg review 4.32 (8+ days early), 4.03 (on promised day), 3.29 (1-3 days late), 2.10 (4-7 days late), 1.70 (8+ days late))

-- ------------------------------------------------------------
-- Q6. Revenue on late vs. on-time orders
-- Business question: how much revenue is tied to late orders?
-- Revenue here = item price (excludes freight).
-- ------------------------------------------------------------
SELECT CASE WHEN is_late = 1 THEN 'Late' ELSE 'On time' END AS delivery_status,
       COUNT(*)                      AS orders,
       ROUND(SUM(items_value), 0)    AS items_revenue,
       ROUND(AVG(items_value), 2)    AS avg_order_value
FROM v_order_master
GROUP BY delivery_status;
-- Result: (on time 89,672 orders, R$12,194,159; late 6,531 orders, R$985,618)

-- ------------------------------------------------------------
-- Q7. Seller concentration of late orders
-- Business question: do a few sellers cause a large share of late orders?
-- Orders with several sellers count once for each seller, so shares are
-- approximate. Only distinct order-seller pairs are used to avoid
-- double counting multi-item orders.
-- ------------------------------------------------------------
WITH seller_orders AS (
  SELECT p.seller_id, m.order_id, m.is_late, m.review_score
  FROM (SELECT DISTINCT order_id, seller_id FROM v_order_items_clean) p
  JOIN v_order_master m ON m.order_id = p.order_id
),
seller_stats AS (
  SELECT seller_id,
         COUNT(*)                     AS orders,
         SUM(is_late)                 AS late_orders,
         ROUND(100 * AVG(is_late), 1) AS late_pct,
         ROUND(AVG(review_score), 2)  AS avg_review
  FROM seller_orders
  GROUP BY seller_id
)
SELECT seller_id, orders, late_orders, late_pct, avg_review,
       ROUND(100 * late_orders / SUM(late_orders) OVER (), 1) AS share_of_all_late,
       RANK() OVER (ORDER BY late_orders DESC) AS rank_by_late_orders
FROM seller_stats
ORDER BY late_orders DESC
LIMIT 15;
-- Result: (top seller 4a3ca9315b744ce9f8e9374361493884 with 172 late orders (9.7% late rate); late orders are spread across many sellers)