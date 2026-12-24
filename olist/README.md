# Olist — E-commerce Delivery & Customer Experience Analytics

An end-to-end analytical study of the Brazilian Olist e-commerce marketplace, investigating delivery performance, customer satisfaction, customer retention and the predictability of late deliveries.

**Project status:** In active development.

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
| Late delivery model test population | 32,150 |

The dataset includes orders, order items, customers, sellers, products, payments, reviews, geolocation and product category translations.

[Original dataset — Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

## Analytical Framework

| Stage | Methodology |
|---|---|
| Data engineering | MySQL relational schema, data quality checks and analytical views |
| Exploratory analysis | Delivery distributions, geographical patterns and customer behaviour |
| Statistical analysis | Hypothesis testing and investigation of customer satisfaction |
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

Late orders received approximately two points lower customer review scores. The relationship remained observable within seller and product category groups.

![Customer reviews by delivery performance](docs/figures/review_distribution_late_vs_on_time.png)

Approximately 3% of customers purchased again. Evidence linking late first deliveries to reduced repeat purchasing remains statistically inconclusive.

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
| [notebooks/](notebooks/) | Data loading, exploratory analysis, hypothesis testing and predictive modelling |
| [docs/](docs/) | Entity-relationship diagram, project roadmap and analytical visualisations |
| [data quality log/](data%20quality%20log/) | Documented data quality findings, evidence and cleaning decisions |

## Reproducibility

1. Download the original Olist dataset from Kaggle.
2. Configure a local MySQL database using the supplied SQL schema.
3. Load and validate the source data.
4. Execute the analytical SQL scripts and Jupyter notebooks in dependency order.

Raw datasets and local credentials are excluded from version control.

## Limitations

- The dataset represents historical Brazilian marketplace transactions and may not reflect current conditions.
- The main delivery analysis is restricted to delivered orders.
- Customer retention analysis is constrained by the low repeat-purchase rate.
- Predictive performance is unstable over time.
- Historical route calculations contain a small temporal leakage risk around the train-test boundary.

## Development Status

- [x] Business problem definition
- [x] Database design and data validation
- [x] SQL business analysis
- [x] Exploratory data analysis
- [x] Statistical hypothesis testing
- [x] Late-delivery predictive modelling
- [ ] Customer review drivers analysis
- [ ] Seller performance scorecard
- [ ] Power BI dashboard
- [ ] Final business recommendations

See the [project roadmap](docs/roadmap.md) and [data quality log](data%20quality%20log/data_quality_log.md) for detailed methodological decisions and ongoing development.
