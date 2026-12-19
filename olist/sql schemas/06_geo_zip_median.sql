-- 06_geo_zip_median.sql
-- Olist project: median coordinates per zip prefix, and seller-to-customer
-- distance per order. Fixes data quality log row 16: averaging distorts zip
-- prefixes whose points are far apart, so the median is used instead.
-- Distance is used as a model feature in notebooks/04_late_delivery_model.ipynb.

USE olist;

-- ------------------------------------------------------------
-- 1. Median latitude and longitude per zip prefix
--    MySQL has no MEDIAN function: the median is the middle row (or the
--    average of the two middle rows) after ordering with ROW_NUMBER.
--    Points outside Brazil's bounding box are dropped first (log row 13).
-- ------------------------------------------------------------
DROP TABLE IF EXISTS geo_zip_median;
CREATE TABLE geo_zip_median (
  zip_prefix INT PRIMARY KEY,
  lat DECIMAL(10,7),
  lng DECIMAL(10,7),
  source_rows INT
);

INSERT INTO geo_zip_median (zip_prefix, lat, lng, source_rows)
SELECT a.zip_prefix, a.lat, b.lng, a.cnt
FROM (
  SELECT zip_prefix, AVG(lat) AS lat, MAX(cnt) AS cnt
  FROM (
    SELECT geolocation_zip_code_prefix AS zip_prefix,
           geolocation_lat AS lat,
           ROW_NUMBER() OVER (PARTITION BY geolocation_zip_code_prefix
                              ORDER BY geolocation_lat) AS rn,
           COUNT(*) OVER (PARTITION BY geolocation_zip_code_prefix) AS cnt
    FROM geolocation
    WHERE geolocation_lat BETWEEN -34 AND 6
      AND geolocation_lng BETWEEN -74 AND -34
  ) ranked_lat
  WHERE rn IN (FLOOR((cnt + 1) / 2), CEIL((cnt + 1) / 2))
  GROUP BY zip_prefix
) a
JOIN (
  SELECT zip_prefix, AVG(lng) AS lng
  FROM (
    SELECT geolocation_zip_code_prefix AS zip_prefix,
           geolocation_lng AS lng,
           ROW_NUMBER() OVER (PARTITION BY geolocation_zip_code_prefix
                              ORDER BY geolocation_lng) AS rn,
           COUNT(*) OVER (PARTITION BY geolocation_zip_code_prefix) AS cnt
    FROM geolocation
    WHERE geolocation_lat BETWEEN -34 AND 6
      AND geolocation_lng BETWEEN -74 AND -34
  ) ranked_lng
  WHERE rn IN (FLOOR((cnt + 1) / 2), CEIL((cnt + 1) / 2))
  GROUP BY zip_prefix
) b ON b.zip_prefix = a.zip_prefix;

-- ------------------------------------------------------------
-- 2. Seller-to-customer distance per order (haversine formula, km)
--    Primary seller = the seller of item 1. Orders with several sellers use
--    that seller only. Distance is NULL when a zip prefix has no coordinates.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_order_distance AS
SELECT i.order_id,
       i.seller_id,
       s.seller_state,
       c.customer_state,
       (s.seller_state = c.customer_state) AS same_state,
       6371 * 2 * ASIN(SQRT(
           POW(SIN(RADIANS(gc.lat - gs.lat) / 2), 2)
         + COS(RADIANS(gs.lat)) * COS(RADIANS(gc.lat))
           * POW(SIN(RADIANS(gc.lng - gs.lng) / 2), 2)
       )) AS distance_km
FROM order_items i
JOIN orders o     ON o.order_id = i.order_id
JOIN customers c  ON c.customer_id = o.customer_id
JOIN sellers s    ON s.seller_id = i.seller_id
LEFT JOIN geo_zip_median gs ON gs.zip_prefix = s.seller_zip_code_prefix
LEFT JOIN geo_zip_median gc ON gc.zip_prefix = c.customer_zip_code_prefix
WHERE i.order_item_id = 1;

-- ------------------------------------------------------------
-- 3. Validation
-- ------------------------------------------------------------
-- 3a. Same number of zip prefixes as geo_zip (expected 19,010)
SELECT (SELECT COUNT(*) FROM geo_zip_median) AS median_rows,
       (SELECT COUNT(*) FROM geo_zip)        AS mean_rows;
-- Result: (median_rows 19,010; mean_rows 19,010)



-- 3b. Zip prefixes where the mean and median centroids differ by more than 10 km
--     (expected 223, the figure in log row 16)
SELECT COUNT(*) AS zips_shifted_over_10km
FROM geo_zip g
JOIN geo_zip_median m ON m.zip_prefix = g.zip_prefix
WHERE SQRT(POW((g.lat - m.lat) * 111, 2)
         + POW((g.lng - m.lng) * 111 * COS(RADIANS(g.lat)), 2)) > 10;
-- Result: (223)

-- 3c. Distance summary and missing values over all orders
SELECT COUNT(*)                          AS orders,
       SUM(distance_km IS NULL)          AS missing_distance,
       ROUND(AVG(distance_km), 0)        AS avg_km,
       ROUND(MIN(distance_km), 0)        AS min_km,
       ROUND(MAX(distance_km), 0)        AS max_km,
       ROUND(100 * AVG(same_state), 1)   AS pct_same_state
FROM v_order_distance;
-- Result: ( 98,666 orders; 492 with missing distance; average 601 km; minimum 0 km; maximum 3,579 km; 36.0% in the same state)