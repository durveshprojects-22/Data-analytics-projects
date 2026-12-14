# Data Quality Log: Olist Project

| # | Table | Finding | Evidence | Decision | Status |
|---|-------|---------|----------|----------|--------|
| 1 | order_reviews | review_id is not unique | 814 duplicate review_ids | Don't use review_id as a key; use review_pk | Done |
| 2 | order_reviews | Some orders have multiple reviews | 551 extra review rows | Keep one review per order: the latest by review_answer_timestamp (ties broken by review_pk), so scores stay whole numbers | Done |
| 3 | orders, order_reviews | Some orders have no review | about 768 orders (derived; confirm with a query) | Use LEFT JOIN when review coverage matters; exclude from review-score analysis | Open |
| 4 | orders | Data is dense only from 2017-01 to 2018-08 | 99,092 of 99,441 orders fall in that window; 329 orders in 2016 (none in 2016-11); 20 orders in 2018-09 and 2018-10 | Analysis window: orders purchased 2017-01-01 to 2018-08-31 | Done |
| 5 | orders | Only 96,478 of 99,441 orders (97%) are delivered | delivered 96,478; shipped 1,107; canceled 625; unavailable 609; invoiced 314; processing 301; created 5; approved 2 | Delivery analysis uses status = 'delivered' only; canceled (625) and unavailable (609) excluded from delivery and revenue analysis | Done |
| 6 | orders | 8 delivered orders have no delivery date | 8 | Exclude from delivery-time and late-rate analysis (96,470 delivered orders remain before the window filter) | Done |
| 7 | orders | Carrier pickup date earlier than purchase date | 166 orders | Exclude from stage-duration analysis (seller handling vs. carrier transit) | Done |
| 8 | orders | Customer delivery date earlier than carrier handoff | 23 orders | Same as row 7. Overlap with row 7 not yet checked, so don't add the counts | Done |
| 9 | orders, order_items, order_payments | Orders with no items / no payments | 775 without items (unavailable 603, canceled 164, created 5, invoiced 2, shipped 1); 1 without payment | None of the 775 are delivered, so delivery analysis is unaffected. Exclude them and the unpaid order from revenue and seller analysis | Done |
| 10 | customers | customer_id is per order: 99,441 rows but 96,096 unique people | unique-person query | Use customer_unique_id for retention and RFM. Repeat customers are rare (at most about 3.5%) | Done |
| 11 | products | 610 products have no category, 2 have no weight | null counts | Label missing category 'unknown'; impute or drop missing weight at modelling | Open |
| 12 | category_translation | 2 categories have no English name | pc_gamer, portateis_cozinha_e_preparadores_de_alimentos | Add manual translations (INSERT in 02_data_quality_checks.sql) | Done |
| 13 | geolocation | Many rows per zip prefix | 1,000,163 rows for 19,015 zip prefixes | Collapse to one row per zip prefix (average lat/lng) before joining | Open |
| 14   | order_payments            | Zero-value payments and an undefined type                         | 103,886 rows: credit_card 76,795; boleto 19,784; voucher 5,775; debit_card 1,529; not_defined 3. Minimum value is 0.00 for voucher and not_defined                                       | Filter payment_value > 0 for revenue; count zero-value rows with check 14                                                                    | open     |
| 15 | orders | Estimated delivery dates are at midnight, so comparing timestamps counts same-day deliveries as late | Counts under both definitions (section 0 of 03_clean_views.sql) | Define is_late as delivery date > estimated date (date level) | Done after check |