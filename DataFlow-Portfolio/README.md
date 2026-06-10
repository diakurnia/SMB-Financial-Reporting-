# DataFlow — Marketing Analytics Portfolio

**Role:** Marketing Data Analyst / Automation Specialist
**Platform:** DataFlow — Social Media Reporting & Analytics
**Period:** Jan–Jun 2024 · 5 clients · 6 platforms
**Stack:** BigQuery · Python · Meta Ads · Google Ads · TikTok Ads · Instagram · Shopify · GA4

---

## Project Overview

DataFlow is a social-media-focused reporting and analytics platform that helps
small businesses, agencies, and freelancers automate their marketing data.
This portfolio demonstrates end-to-end marketing analytics work across:
data modeling, SQL query development, statistical analysis, QA validation, and dashboard design.

---

## Folder Structure

```
DataFlow-Portfolio/
├── README.md
├── data/                   7 CSV files · 13,630 total rows
├── skill/                  Data context · BigQuery schema · KPI definitions · Gotchas
├── queries/                7 production-ready BigQuery SQL files + README
├── reports/                Validation report + Statistical analysis report
└── dashboard/              Interactive HTML dashboard (5 tabs · 19 charts)
```

---

## Key Findings

| Finding | Evidence |
|---|---|
| Google Ads ROAS (3.63×) is 2.7× better than Meta (1.33×) | Cohen's d = 4.53, Large effect |
| Weekday ROAS (1.95×) significantly exceeds weekend (1.74×) | t-test p<0.0001, d=0.90 |
| All ad spend and revenue trends are statistically significant uptrends | R²>0.66 across all 5 metrics |
| Retargeting vs Brand ROAS difference is NOT statistically significant | t-test p=0.149 — do not over-optimize |
| Ad spend and Shopify revenue are near-perfectly correlated | r=0.993, p=0.0001 |
| Instagram engagement (7.45%) is 3× industry benchmark of 1–3% | All post types consistently above 7% |

---

## Clients

| ID | Name | Industry | Platforms |
|---|---|---|---|
| C001 | Nusantara Batik Co. | Fashion | Meta · Google · TikTok · Shopify · IG · GA |
| C002 | Java Coffee Co. | F&B | Meta · Google · Shopify · IG · GA |
| C003 | Creative Studio Agency | Creative | Meta · Google · TikTok · IG · GA |
| C004 | Express Laundry | Local Services | Meta · Google · IG · GA |
| C005 | Herbal Beauty Co. | Beauty | Meta · TikTok · Shopify · IG · GA |

---

## How to Use

- **Dashboard:** Open `dashboard/dataflow_dashboard.html` in any browser — no server needed.
- **Queries:** Load CSVs into BigQuery or DuckDB, adjust `@client_id` parameter per query.
- **Reports:** Read validation report before presenting. Statistical report backs every key claim.
- **Skill:** Load `skill/SKILL.md` as AI context before any analysis session.

---

*All data is simulated for portfolio purposes.*

---

## Reports (Full List)

| File | Description |
|---|---|
| `reports/06_validation_report.md` | QA validation — methodology, calculation checks, issues found |
| `reports/07_statistical_analysis_report.md` | Statistical deep dive — regression, hypothesis testing, ANOVA, effect sizes |
| `reports/08_portfolio_writeup.docx` | Full portfolio write-up for recruiters — project overview, findings, deliverables |
| `reports/09_looker_studio_guide.docx` | Looker Studio integration guide — BigQuery setup, parameter handling, automation |
