# Roadmap: Olist delivery and customer experience analysis

Last updated: 2026-12-24

## Goal

Investigate how delivery performance relates to customer satisfaction and repeat purchases, identify operational priorities, and propose improvements to test. Pipeline: MySQL (data and SQL analysis) -> Python (tests and model) -> Power BI (dashboard) -> written recommendations.

## Conventions

- **Files:** lowercase snake_case, `NN_topic.ext` (for example `04_delivery_kpis.sql`). Documents in `docs/` use the topic only.
- **Credentials:** the MySQL username and password are requested with `getpass`, never stored in code.
- **Late:** the delivery date is after the estimated date, compared at date level (log row 15).
- **Claims:** every finding cites its evidence (section, table or chart, numbers, definition, sample, caveat). Explain the business implication and propose a measurable action where appropriate. Observational associations are not causal estimates.

## Phases

| Phase | Deliverable | Status |
|---|---|---|
| 0. Define | Problem statement, business questions, tools | Done |
| 1. Data foundation | `sql schemas/tables.sql`, `notebooks/Olist Project.ipynb`, `docs/er_diagram.png`, `sql schemas/02_data_quality_checks.sql`, `data quality log/data_quality_log.md`, `sql schemas/sql03_clean_views.sql` | Done |
| 2. SQL analysis | `sql schemas/sql04_delivery_kpis.sql`, `sql schemas/sql05_customers_rfm.sql` | Done |
| | `sql schemas/06_geo_zip_median.sql` (median zip coordinates, distance per order) | Done |
| | `sql schemas/07_model_features.sql` (checkout-time features and target) | Done |
| | `sql schemas/08_seller_scorecard.sql` (late rate with a minimum volume, view for Power BI) | Next |
| 3. Python analysis | `notebooks/02_reconcile_and_eda.ipynb`, `notebooks/03_hypothesis_tests.ipynb` | Done |
| | `notebooks/04_late_delivery_model.ipynb` | Done |
| | `notebooks/05_review_drivers.ipynb` (delivery reliability, ratings and comment topics) | Done |
| | `notebooks/06_customer_segments.ipynb` | Optional |
| 4. Dashboard | `powerbi/olist_delivery_dashboard.pbix`: executive KPIs, delivery performance, sellers and customers | Planned |
| 5. Findings and documentation | `README.md`, `requirements.txt` | Done / maintain as project evolves |
| | `docs/findings.md` (recommendations with evidence), resume bullets, 2-minute interview story, final repository cleanup | Planned |
| 6. Separate project | Predictive maintenance analytics (after Olist) | Later |

Remaining effort to be reassessed after the seller scorecard scope is defined.

## Key decisions so far

| Decision | Where recorded |
|---|---|
| Analysis window: orders purchased 2017-01-01 to 2018-08-31 | Log row 4 |
| Delivered orders only | Log rows 5 and 6 |
| Late defined at date level | Log row 15 |
| Retain the latest review where available | Log row 2 |
| Customers identified by `customer_unique_id` | Log row 10 |
| Revenue = item price (freight excluded); payments filtered to value above 0 | Log row 14 |
| Zip coordinates: median per zip prefix | Log rows 13 and 16 |
| Model validated by time (train to 2018-03, test 2018-04 to 2018-08) | Notebook 04 |
| Route median delivery days (seller_state > customer_state, train orders only): routes with fewer than 30 train orders use the `customer_state` median, then the overall train median (2.86% of train and 3.44% of test orders) | Notebook 04 |

## Findings so far

- 6.79% of clean orders are late; 91.87% arrive before the estimated date.
- Late orders score about 2 points lower, and the gap holds within seller and within category.
- Late-rate spikes in Nov 2017, Feb 2018 and Mar 2018; the Feb-Mar 2018 spike was nationwide and largest in RJ.
- Average promised days fell from about 40 (2017-01) to about 16 (2018-08).
- Only about 3% of customers order again. Whether a late first order lowers repurchase is inconclusive (p = 0.084).
- Late-delivery model (notebook 04; test = 32,150 orders purchased 2018-04 to 2018-08, 1,421 late = 4.42%): the models show no meaningful overall improvement over the promise margin baseline on the pooled test set. ROC-AUC is 0.697 (promise margin alone), 0.699 (logistic regression) and 0.670 (gradient boosting). The riskiest 10% of orders (3,215) catch 26.1%, 24.2% and 24.8% of late orders respectively; random ranking catches 10%.
- The models lose ranking quality over the test months. Logistic regression ROC-AUC is 0.781 (April), 0.735 (May), 0.761 (June), 0.618 (July) and 0.524 (August 2018), while the promise margin alone stays between 0.625 and 0.757. The cause is not tested.
- For logistic regression, the late rate is 10.7% in the riskiest decile of test orders and 0.8% in each of the two lowest deciles.
- Review drivers ([notebook 05](../notebooks/05_review_drivers.ipynb), 95,560 reviewed orders): after accounting for actual delivery duration, late orders score 1.545 points lower (95% CI −1.596 to −1.494). Late orders score lower in all seven delivery-time bands. Separate within-seller and within-category gaps are −2.00 and −2.03 points.
- Late deliveries are 6.7% of reviewed orders but account for 32.6% of 1–2-star ratings. Low-rating rates are 62.4% for late and 9.2% for on-time orders (6.7× using unrounded rates). On-time orders account for the remaining 67.4%.
- In 9,194 written low-star reviews, delivery terms appear in 78.7% of late-order comments and 38.0% of on-time comments. Product terms appear in 3.0% and 26.5%, respectively. These are overlapping keyword matches.

## Next milestone: seller performance scorecard

- Define the seller-level order grain and handling of multi-seller orders; document denominators and minimum-volume rules.
- Compare late rate, delivery and dispatch performance, and customer ratings. Show sample sizes and flag sparse groups.
- Validate seller-level totals against the clean SQL views and prepare a view for Power BI.
- Use the findings to identify candidates for operational investigation, not to assign blame without supporting evidence.

## Open items and risks

- The model signal is modest and unstable over time. On the test period, the riskiest 10% of orders catch 24.2% (logistic regression) and 24.8% (gradient boosting) of late orders, against 26.1% for the promise margin alone. The models rank better than the promise margin alone in April to June 2018 but worse in July and August (August ROC-AUC: 0.524 logistic, 0.458 gradient boosting, 0.757 promise margin alone). Retraining on a rolling window was not tested. The model is a risk-ranking illustration, not a deployable predictor.
- The bootstrap intervals cover test-sample noise only (the models are not refitted). Some late-March 2018 train orders were delivered after the split date, so the route medians slightly use future delivery times.
- Orders with several sellers use the first item's seller for distance.
- The data covers Brazil, 2016 to 2018, so it is dated. The problem it illustrates is current.
- Retention analysis is limited by how few customers return.
- Review-driver results are associations. Delivery bands retain within-band variation and the seller and category comparisons are separate, with non-clustered standard errors. Only 1,201 of 2,922 sellers and 67 of 74 categories contribute both late and on-time orders to the respective within-group comparisons.
- Review keyword categories are not validated complaint labels. Manual sampling and review-timing checks are potential follow-up analyses.
- The requirements file records a Windows Python environment. Cross-platform installation has not been independently tested.

## How to use this roadmap

After each milestone, update the Status column and the date at the top, then commit with the message `Update roadmap`.


