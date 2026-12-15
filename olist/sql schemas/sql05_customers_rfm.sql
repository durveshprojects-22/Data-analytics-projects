-- 05_customers_rfm.sql
-- Olist project: customer repeat purchase, cohort retention and RFM segments.
-- Reads from v_order_master (delivered orders, 2017-01 to 2018-08).
-- Customers are identified by customer_unique_id (log row 10).
-- Record each result in the "Result" comment after running.

USE olist;

-- ------------------------------------------------------------
-- Q1. How many orders does each customer place?
-- Business question: what is the repeat-purchase rate?
-- ------------------------------------------------------------
WITH per_customer AS (
  SELECT customer_unique_id, COUNT(*) AS orders
  FROM v_order_master
  GROUP BY customer_unique_id
)
SELECT CASE WHEN orders >= 3 THEN '3+' ELSE CAST(orders AS CHAR) END AS orders_placed,
       COUNT(*) AS customers,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_customers
FROM per_customer
GROUP BY orders_placed
ORDER BY orders_placed;
-- Result: (1 order: 90,307 customers (97.00%); 2 orders: 2,562 (2.75%); 3+ orders: 227 (0.24%))

-- ------------------------------------------------------------
-- Q2. Does a late first order reduce repurchase?
-- Business question: do customers whose first order was late come back less?
-- Only first orders placed by 2018-02-28 are used, so every customer has at
-- least 180 days to come back before the data ends (2018-08).
-- ------------------------------------------------------------
WITH ordered AS (
  SELECT customer_unique_id, order_id, purchase_ts, is_late,
         ROW_NUMBER() OVER (PARTITION BY customer_unique_id
                            ORDER BY purchase_ts, order_id) AS order_number,
         LEAD(purchase_ts) OVER (PARTITION BY customer_unique_id
                                 ORDER BY purchase_ts, order_id) AS next_purchase_ts
  FROM v_order_master
),
first_orders AS (
  SELECT is_late,
         (next_purchase_ts IS NOT NULL
          AND DATEDIFF(next_purchase_ts, purchase_ts) <= 180) AS repurchased_180d
  FROM ordered
  WHERE order_number = 1
    AND purchase_ts < '2018-03-01'
)
SELECT CASE WHEN is_late = 1 THEN 'First order late' ELSE 'First order on time' END AS first_order,
       COUNT(*) AS customers,
       SUM(repurchased_180d) AS repurchased,
       ROUND(100 * AVG(repurchased_180d), 2) AS repurchase_pct
FROM first_orders
GROUP BY first_order;
-- Result: (first order late: 3,671 customers, 97 repurchased within 180 days (2.64%); first order on time: 51,594 customers, 1,628 repurchased (3.16%); gap of 0.5 points, not statistically conclusive (p about 0.08))

-- ------------------------------------------------------------
-- Q3. Monthly cohort retention
-- Business question: of the customers who first bought in a month, what
-- share bought again 1, 2, 3 ... months later?
-- ------------------------------------------------------------
WITH firsts AS (
  SELECT customer_unique_id, MIN(purchase_ts) AS first_ts
  FROM v_order_master
  GROUP BY customer_unique_id
),
activity AS (
  SELECT f.customer_unique_id,
         DATE_FORMAT(f.first_ts, '%Y-%m') AS cohort_month,
         TIMESTAMPDIFF(MONTH,
                       DATE_FORMAT(f.first_ts, '%Y-%m-01'),
                       DATE_FORMAT(m.purchase_ts, '%Y-%m-01')) AS month_offset
  FROM firsts f
  JOIN v_order_master m ON m.customer_unique_id = f.customer_unique_id
),
cohort_counts AS (
  SELECT cohort_month, month_offset,
         COUNT(DISTINCT customer_unique_id) AS active_customers
  FROM activity
  GROUP BY cohort_month, month_offset
)
SELECT c.cohort_month,
       c.month_offset,
       c.active_customers,
       s.active_customers AS cohort_size,
       ROUND(100 * c.active_customers / s.active_customers, 2) AS retention_pct
FROM cohort_counts c
JOIN cohort_counts s
  ON s.cohort_month = c.cohort_month AND s.month_offset = 0
WHERE c.month_offset BETWEEN 1 AND 6
ORDER BY c.cohort_month, c.month_offset;
-- Result: (monthly retention is between 0.09% and 0.72% in every cohort; highest is 0.72% (2017-10, month 1); cohort sizes range from 718 to 7,060 customers)

-- ------------------------------------------------------------
-- Q4. RFM view: one row per customer with a segment
-- Almost every customer has frequency 1, so frequency is not scored in
-- tiers. Segments use frequency (repeat or not), recency (thirds) and
-- monetary value (thirds, from CUME_DIST so ties stay together).
-- Reference date: 2018-09-01.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_customer_rfm AS
WITH customer AS (
  SELECT customer_unique_id,
         COUNT(*)                           AS frequency,
         SUM(items_value)                   AS monetary,
         DATEDIFF('2018-09-01', MAX(purchase_ts)) AS recency_days,
         SUM(is_late)                       AS late_orders,
         AVG(review_score)                  AS avg_review
  FROM v_order_master
  GROUP BY customer_unique_id
),
ranked AS (
  -- CUME_DIST gives tied customers the same value, so ties always land in the
  -- same score (NTILE would split tied rows arbitrarily)
  SELECT customer.*,
         CUME_DIST() OVER (ORDER BY recency_days) AS r_cd,   -- low = most recent
         CUME_DIST() OVER (ORDER BY monetary)     AS m_cd    -- high = highest value
  FROM customer
),
scored AS (
  SELECT ranked.*,
         CASE WHEN r_cd <= 1/3 THEN 3 WHEN r_cd <= 2/3 THEN 2 ELSE 1 END AS r_score, -- 3 = most recent
         CASE WHEN m_cd >  2/3 THEN 3 WHEN m_cd >  1/3 THEN 2 ELSE 1 END AS m_score  -- 3 = highest value
  FROM ranked
)
SELECT scored.*,
       CASE WHEN frequency >= 2 THEN 'Repeat customer'
            WHEN m_score = 3 AND r_score = 3 THEN 'High-value, recent'
            WHEN m_score = 3 THEN 'High-value, older'
            ELSE 'Other one-time' END AS segment
FROM scored;

-- ------------------------------------------------------------
-- Q5. Segment summary
-- Business question: who are our customers, and how much revenue and
-- lateness does each segment carry?
-- ------------------------------------------------------------
SELECT segment,
       COUNT(*)                                           AS customers,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)   AS pct_customers,
       ROUND(SUM(monetary), 0)                            AS revenue,
       ROUND(100 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1) AS pct_revenue,
       ROUND(AVG(monetary), 2)                            AS avg_value,
       ROUND(AVG(avg_review), 2)                          AS avg_review,
       ROUND(100 * SUM(late_orders) / SUM(frequency), 2)  AS late_order_pct
FROM v_customer_rfm
GROUP BY segment
ORDER BY revenue DESC;
-- Result: (high-value older 19,422 customers (20.9%), 43.5% of revenue; other one-time 61,185 (65.7%), 28.6%; high-value recent 9,700 (10.4%), 22.3%; repeat 2,789 (3.0%), 5.5%)