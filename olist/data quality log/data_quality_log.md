# Data Quality Log: Olist Project

| # | Table | Finding | Evidence | Decision | Status |
|---|-------|---------|----------|----------|--------|
| 1 | order_reviews | review_id is not unique | 814 duplicate review_ids | Don't use review_id as a key; use review_pk | Done |
| 2 | order_reviews | Some orders have multiple reviews | 551 extra review rows | Reduce to one review per order before joining (final rule: average or latest, decide in week 2) | Open |
| 3 | orders, order_reviews | Some orders have no review | about 768 orders (derived; confirm with a query) | Use LEFT JOIN when review coverage matters | Open |
| 4 | orders | Data spans 2016-09-04 to 2018-10-17 | min/max purchase timestamp | Check monthly volume and set the analysis window (edges likely sparse) | Open |
| 5 | orders | Only 96,478 of 99,441 orders (97%) are delivered | status counts | Delivery analysis uses status = 'delivered' only; canceled (625) and unavailable (609) excluded from delivery and revenue analysis | Done |
| 6 | orders | 8 delivered orders have no delivery date | 8 | Exclude from delivery-time and late-rate analysis (96,470 remain) | Done |
| 7 | orders | Carrier pickup date earlier than purchase date | 166 orders | Exclude from stage-duration analysis (seller handling vs. carrier transit) | Done |
| 8 | orders | Customer delivery date earlier than carrier handoff | 23 orders | Same as row 7. Overlap with row 7 not yet checked, so don't add the counts | Done |
| 9 | orders | Orders with no items / no payments | 775 / 1 | Check their statuses; exclude from revenue and seller analysis | Open |
| 10 | customers | customer_id is per order: 99,441 rows but 96,096 unique people | unique-person query | Use customer_unique_id for retention and RFM. Repeat customers are rare (at most about 3.5%) | Done |
| 11 | products | 610 products have no category, 2 have no weight | null counts | Label missing category 'unknown'; impute or drop missing weight at modelling | Open |
| 12 | category_translation | 2 categories have no English name | pc_gamer, portateis_cozinha_e_preparadores_de_alimentos | Add manual translations | Open |
| 13 | geolocation | 1,000,163 rows for 19,015 zip prefixes | row and distinct counts | Collapse to one row per zip prefix (average lat/lng) before joining | Open |