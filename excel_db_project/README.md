# E-commerce Interactive Excel Dashboard

An interactive e-commerce sales and customer analysis dashboard built in Microsoft Excel.

The workbook brings together order-level data, calculated fields, PivotTables, PivotCharts and slicers to explore sales performance, customer purchasing behaviour, product demand, geography, shipping time and customer satisfaction.

## Dashboard overview

The workbook is organised around the following business questions and analysis areas:

| Analysis area | What the workbook explores |
|---|---|
| Key performance indicators | Total orders, total quantity, total amount, average customer rating and average delivery time |
| Sales trend | Sales quantity and amount across the last 13 weeks |
| Purchasing channels | How customers place orders, including the order mode |
| Order size | How many items customers purchase per transaction |
| Product performance | Popular products and quantity purchased by product |
| Customer demographics | Gender split and purchasing patterns by gender |
| Customer geography | Order quantity and amount by state and county |
| Shipping performance | Time taken to deliver orders |
| Customer satisfaction | Customer ratings over time, by month |

## Headline figures in the workbook

The workbook's displayed summary data shows:

| KPI | Value |
|---|---:|
| Orders | 569 |
| Quantity sold | 2,666 |
| Total amount | $152,796.40 |
| Average customer rating | 3.96 |
| Average days to deliver | 2.22 |

These are the workbook's current summary values. They may change if the underlying data or PivotTables are updated.

## Excel features used

- **PivotTables** to summarise order-level data across different dimensions.
- **PivotCharts and charts** to visualise trends, product performance, customer behaviour and satisfaction.
- **Slicers** to filter and explore the dashboard interactively.
- **Calculated columns** in the source data, including amount, days to deliver, week number and a normalised customer-gender field.
- **Supporting analysis sheets** for PivotTable outputs, calculations, data and dashboard resources.
- **KPI formatting** to present key figures in a compact dashboard-friendly format.

## Workbook contents

The workbook includes these sheets:

- `Viva Calif DashBoard` — main dashboard view.
- `Pivot` — KPI summary and supporting PivotTable analysis.
- `Sheet3` to `Sheet6`, `Sheet1` and `Sheet2` — supporting analysis and PivotTable outputs used by the dashboard.
- `Data` — order-level source data and calculated fields.
- `Questions & KPIs` — dashboard questions and KPI definitions.
- `Dashboard` — additional dashboard sheet.
- `Logo & Colors` — visual resources, colour palette, formatting codes and references.

Some sheets are intended to support the dashboard and may not be designed as standalone reports.

## How to use

1. Download `E-commerce interactive excel dashboard.xlsx` from this repository.
2. Open the workbook in desktop Microsoft Excel.
3. Go to the `Viva Calif DashBoard` sheet to view the main dashboard.
4. Use the available slicers and filters to interact with the analysis.
5. Explore the supporting sheets if you want to inspect the PivotTables and underlying data.

**Compatibility note:** For the most complete experience, use desktop Microsoft Excel. Slicers, PivotTables, PivotCharts and some workbook features may behave differently or have limited support in other spreadsheet applications and online viewers.

## Project files

- `E-commerce interactive excel dashboard.xlsx` — the complete interactive Excel workbook.

## Notes

This README describes the structure and analysis visible in the supplied workbook. The workbook does not, by itself, establish the original dataset's source, collection method or business context, so those details are intentionally not assumed here.
