# Olist — E-commerce Delivery & Customer Experience Analytics

An end-to-end analytical study of the Brazilian Olist e-commerce marketplace, investigating delivery performance, customer satisfaction, customer retention and the predictability of late deliveries.

**Project status:** Review-driver analysis complete. Next milestone: SQL seller performance scorecard.

## Business Objective

Delivery performance is a critical component of the e-commerce customer experience. This project investigates where delivery failures occur, how they relate to customer satisfaction, and whether at-risk orders can be identified before delivery.

## Business Questions

- How frequently do orders arrive after their promised delivery date?
- Which regions and periods experience the highest delivery delays?
- How do delivery delays relate to customer review scores?
- Are customers who experience late deliveries less likely to purchase again?
- Can checkout-time information identify orders at risk of late delivery?
- Which operational improvements should be prioritised?

## Dataset

The project uses the Brazilian E-Commerce Public Dataset by Olist, which contains historical marketplace transactions from 2016 to 2018.

| Attribute | Value |
|---|---:|
| Original orders | 99,441 |
| Clean delivery analysis population | 96,203 |
| Analysis period | January 2017 – August 2018 |
| Orders with a review score | 95,560 |
| Late delivery model test population | 32,150 |

The dataset includes orders, order items, customers, sellers, products, payments, reviews, geolocation and product category translations.

[Original dataset — Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

## Analytical Framework

| Stage | Methodology |
|---|---|
| Data engineering | MySQL relational schema, data quality checks and analytical views |
| Exploratory analysis | Delivery distributions, geographical patterns and customer behaviour |
| Statistical analysis | Hypothesis testing and investigation of customer satisfaction |
| Customer review drivers | Rating regressions, delivery-time bands, separate within-seller and within-category comparisons, Portuguese keyword analysis |
| Feature engineering | Delivery promise margin, historical route estimates and geographical distance |
| Predictive modelling | Logistic regression and gradient boosting |
| Business intelligence | Interactive Power BI dashboard — planned |

## Key Findings

### Delivery performance

- 6.79% of clean orders arrived after their estimated delivery date.
- 91.87% arrived before their estimated delivery date.
- Delivery performance deteriorated during November 2017 and February–March 2018.
- Average promised delivery time decreased from approximately 40 days in January 2017 to 16 days in August 2018.

### Customer experience

Among 95,560 reviewed orders, late deliveries received an average of 2.27 stars, compared with 4.29 for on-time deliveries. The review-score gap is associated with lateness even after accounting for actual delivery duration.

| Metric (reviewed orders) | Result |
|---|---:|
| Share of orders delivered late | 6.7% |
| 1–2-star rating rate among late orders | 62.4% |
| 1–2-star rating rate among on-time orders | 9.2% |
| Relative low-rating rate (late / on time, unrounded data) | 6.7× |
| Share of all 1–2-star ratings from late orders | 32.6% |
| Share of all 1–2-star ratings from on-time orders | 67.4% |
| Adjusted rating gap (late minus on time) | −1.545 points |

The adjusted gap has a 95% HC1 confidence interval of −1.596 to −1.494. Late orders received 0.7–1.7 points lower average ratings across seven delivery-time bands. Separate within-seller and within-category comparisons also show gaps of approximately two points.

![Average review scores across actual delivery-time bands](docs/figures/review_by_delivery_band.png)

In 9,194 written 1–2-star reviews, delivery-related terms appeared in 78.7% of comments on late orders versus 38.0% on on-time orders. Product-related terms appeared in 3.0% and 26.5%, respectively. The keyword categories can overlap and do not establish the actual cause or sentiment of a complaint.

![Keyword matches in low-rated customer comments](docs/figures/review_comment_topics.png)

**Business implications**

- Pilot proactive communication for orders at risk of delay and measure low-rating rates and support contacts against a comparison group.
- Track actual delivery speed and promised-date reliability together. Investigate high-volume sellers and routes with persistent delays.
- Investigate poor ratings among on-time orders separately, using manual review of sampled comments before prioritising product or fulfilment interventions.

These are proposed interventions for evaluation. The observational results do not establish their effectiveness. Approximately 3% of customers purchased again. Evidence linking late first deliveries to reduced repeat purchasing remains statistically inconclusive.

See [notebook 05](notebooks/05_review_drivers.ipynb) for the full analysis.

### Predictive modelling

The models were evaluated using a chronological train-test split. The test set covers April–August 2018 and contains 1,421 late orders.

| Model | Test ROC-AUC | Late orders captured in highest-risk 10% |
|---|---:|---:|
| Promise margin baseline | 0.697 | 26.1% |
| Logistic regression | 0.699 | 24.2% |
| Gradient boosting | 0.670 | 24.8% |

![Late delivery model lift](docs/figures/late_model_lift.png)

Neither machine learning model demonstrated a meaningful overall improvement over the promise margin baseline. Model performance also deteriorated across the later test months, limiting its suitability for production deployment.

## Project Structure

| Directory | Contents |
|---|---|
| [sql schemas/](sql%20schemas/) | Database schemas, cleaning views, quality checks, delivery KPIs and model features |
| [notebooks/](notebooks/) | Data loading, exploratory analysis, hypothesis testing, predictive modelling and review-driver analysis |
| [docs/](docs/) | Entity-relationship diagram, project roadmap and analytical visualisations |
| [data quality log/](data%20quality%20log/) | Documented data quality findings, evidence and cleaning decisions |

## Reproducibility

1. Download the original Olist dataset from Kaggle.
2. Create an isolated Python environment and install the [recorded dependencies](requirements.txt) from the `olist/` directory:

   ```bash
   python -m pip install -r requirements.txt
   ```

   The notebook was executed with Python 3.14.7. The requirements file is a pinned Windows environment snapshot and may require platform-specific adjustments on other systems. A clean installation has not been independently verified.
3. Configure a local MySQL database using the supplied SQL schema. **Warning:** `tables.sql` drops and recreates the `olist` database. Use a dedicated database and back up any existing data before running it.
4. Adjust the local CSV paths in the loading and reconciliation notebooks, load the data and run the SQL validation and analytical scripts in dependency order.
5. Run the notebooks from their `notebooks/` directory so the figures are saved in `docs/figures/`. Enter database credentials when prompted.

Raw datasets and local credentials are excluded from version control.

## Limitations

- The dataset represents historical Brazilian marketplace transactions and may not reflect current conditions.
- The main delivery analysis is restricted to delivered orders.
- Customer retention analysis is constrained by the low repeat-purchase rate.
- Review comparisons are observational. Delivery duration varies within bands, within-group intervals are not clustered, and only customers who submitted a rating or comment enter the relevant review analysis.
- Keyword matching identifies possible topics. Manual review is needed to validate actual complaint categories.
- Predictive performance is unstable over time.
- Historical route calculations contain a small temporal leakage risk around the train-test boundary.

## Development Status

- [x] Business problem definition
- [x] Database design and data validation
- [x] SQL business analysis
- [x] Exploratory data analysis
- [x] Statistical hypothesis testing
- [x] Late-delivery predictive modelling
- [x] Customer review drivers analysis
- [ ] Seller performance scorecard
- [ ] Power BI dashboard
- [ ] Final business recommendations

See the [project roadmap](docs/roadmap.md) and [data quality log](data%20quality%20log/data_quality_log.md) for detailed methodological decisions and ongoing development.
