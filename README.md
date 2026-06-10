# SMB Financial Reporting Suite

A financial reporting dashboard that simulates the kind of reports a Data & Reporting Analyst delivers to small and medium-sized business (SMB) clients using accounting software.

Built using the **Northwind** dataset — a standard sample database representing a trading company with customers, orders, and products. Orders are treated as invoices to simulate a real accounting software environment.

Dashboard Link: https://smb-reporting.streamlit.app/

---

## Business Context

SMB clients using accounting software typically need answers to four recurring questions:

1. **Who owes us money, and for how long?** — AR Aging
2. **Is our revenue growing?** — Monthly Revenue Trend
3. **Which customers are most valuable?** — Customer Analysis
4. **Which products actually drive the business?** — Product Performance

This dashboard answers all four from a single SQL-backed data source.

---

## Reports

### 1. AR Aging Report
Identifies outstanding invoices by aging bucket (0–30, 31–60, 61–90, 90+ days). Supports collections prioritisation and cash flow planning. Filterable by country and aging bucket.

**Key SQL technique:** CTE with `JULIANDAY()` date arithmetic, `CASE WHEN` bucket classification, `GROUP BY` aggregation on invoice-level data.

### 2. Monthly Revenue Trend
Month-on-month revenue from shipped orders, with growth rate and active customer count per period. Reveals seasonal patterns and growth trajectory.

**Key SQL technique:** `STRFTIME()` for date grouping, `LAG()` window function for period-over-period growth calculation.

### 3. Customer Analysis
Ranks customers by total revenue and surfaces outstanding AR exposure per customer. Helps sales and credit teams identify high-value clients and collection risk simultaneously.

**Key SQL technique:** Multi-metric aggregation, `RANK()` window function, conditional `SUM()` for outstanding balance calculation.

### 4. Product Performance
Revenue contribution by product category with discount analysis and revenue share percentage. Supports inventory and pricing decisions.

**Key SQL technique:** Multi-table JOIN across four tables, `ROUND()` and percentage calculation, `RANK()` window function.

---

## Tech Stack

| Layer        | Tool                          |
|--------------|-------------------------------|
| Database     | SQLite (Northwind schema)     |
| Query layer  | SQL (compatible with T-SQL)   |
| Data wrangling | Python, Pandas              |
| Dashboard    | Streamlit                     |
| Charts       | Plotly Express                |

---

## Project Structure

```
smb-reporting/
├── app.py                      # Streamlit dashboard (main entry point)
├── requirements.txt
├── data/
│   └── northwind.db            # SQLite database
├── queries/
│   ├── ar_aging.sql            # AR Aging Report
│   ├── revenue_trend.sql       # Monthly Revenue Trend
│   ├── customer_analysis.sql   # Customer Ranking & AR Exposure
│   └── product_performance.sql # Product Category Performance
└── utils/
    └── db.py                   # Database connection helper
```

---

## How to Run

```bash
# 1. Clone the repository
git clone https://github.com/diakurnia/smb-financial-reporting.git
cd smb-financial-reporting

# 2. Install dependencies
pip install -r requirements.txt

# 3. Run the dashboard
streamlit run app.py
```

---

## Key Findings (Sample Data)

- Outstanding AR represents roughly 18% of total billed revenue, with the 90+ days bucket carrying the highest collection risk
- Revenue shows a consistent upward trend across the 3-year period with Q4 peaks
- Top 5 customers account for approximately 35% of total revenue
- Beverages and Meat/Poultry are the highest-revenue categories, while Seafood has the lowest average discount rate

---

## About

Built by **Dia Kurnia Dewi** as a portfolio project demonstrating SQL-based financial reporting for SMB accounting software environments.

Background: 3 years as a Data Analyst at PT Bank Rakyat Indonesia, working with UMKM loan portfolio data, NPL monitoring, and OJK regulatory reporting for Indonesia's largest SMB lender.

[Portfolio](https://diakurnia.github.io) · [LinkedIn](https://linkedin.com/in/dia-kurnia-dewi) · [GitHub](https://github.com/diakurnia)
