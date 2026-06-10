Read CLAUDE.md and all files in this project first before doing anything.

You are building a live marketing analytics portfolio project end-to-end.
Execute all 4 phases completely. After each phase, confirm completion 
before moving to the next.

STACK: BigQuery (raw data) → dbt Core (transformation) → 
GitHub Actions (scheduler) → Streamlit (dashboard) → 
Streamlit Community Cloud (hosting)

All tools must be free.
BQ project ID placeholder: BQ_PROJECT_ID
BQ dataset name: dataflow

Reference files in this project:
- data/          → 7 CSV files (meta_ads, google_ads, tiktok_ads, 
                   instagram_organic, shopify, google_analytics, 
                   paid_ads_unified)
- sql/           → 7 BigQuery SQL queries (use as dbt model reference)
- dashboard/     → dataflow_dashboard.html (use as Streamlit UI reference)
- skill/         → schema docs and KPI definitions
- CLAUDE.md      → project context and rules

CRITICAL RULES (apply to all phases):
- ROAS always = SUM(conversion_value) / NULLIF(SUM(spend), 0) — never AVG(roas)
- Always LEFT JOIN when combining Shopify with paid ads
- Always filter by date partition in every query
- Use NULLIF for all division operations

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
PHASE 1 — PROJECT STRUCTURE + BIGQUERY SETUP
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Create this exact folder structure:

dataflow-live/
├── CLAUDE.md
├── .env.example
├── .gitignore
├── requirements.txt
├── Makefile
├── data/                          (CSV files already here, do not touch)
├── scripts/
│   └── upload_to_bq.py
├── dbt/
│   ├── dbt_project.yml
│   ├── profiles.yml
│   └── models/
│       ├── sources.yml
│       ├── schema.yml
│       ├── staging/
│       └── mart/
├── streamlit_app/
│   ├── app.py
│   ├── requirements.txt
│   ├── .streamlit/
│   │   └── config.toml
│   ├── pages/
│   └── utils/
├── .github/
│   └── workflows/
└── README.md

Task 1.1 — scripts/upload_to_bq.py:
- Read all 7 CSV files from data/ folder
- Upload each to BigQuery as dataflow.raw_{filename}
  (e.g. meta_ads.csv → dataflow.raw_meta_ads)
- Show upload progress per file with row count confirmation
- Handle errors gracefully with clear messages
- Load credentials from GOOGLE_APPLICATION_CREDENTIALS in .env

Task 1.2 — .env.example:
BQ_PROJECT_ID=your-project-id
BQ_DATASET=dataflow
GOOGLE_APPLICATION_CREDENTIALS=./credentials.json

Task 1.3 — .gitignore:
Exclude: credentials.json, .env, __pycache__, *.pyc,
.venv, venv, dbt/target/, dbt/logs/, dbt/dbt_packages/

Task 1.4 — requirements.txt (root):
Include: google-cloud-bigquery, dbt-bigquery, 
python-dotenv, pandas, streamlit, plotly

Task 1.5 — Makefile:
make upload-data   → python scripts/upload_to_bq.py
make dbt-run       → cd dbt && dbt run
make dbt-test      → cd dbt && dbt test
make dbt-all       → cd dbt && dbt run && dbt test
make streamlit     → streamlit run streamlit_app/app.py
make setup         → pip install -r requirements.txt

Confirm Phase 1 complete before continuing.

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
PHASE 2 — DBT CORE SETUP
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Use sql/ folder files as reference logic for all dbt models.

Task 2.1 — STAGING LAYER (dbt/models/staging/):
Create one file per source table. Each staging model must:
- Reference source using {{ source('raw', 'raw_tablename') }}
- Cast date column to DATE type
- Keep all original columns
- Add loaded_at = current_timestamp()

Files to create:
- stg_meta_ads.sql
- stg_google_ads.sql
- stg_tiktok_ads.sql
- stg_instagram_organic.sql
- stg_shopify.sql
- stg_google_analytics.sql

Task 2.2 — MART LAYER (dbt/models/mart/):
Adapt logic from sql/ folder into these mart models:

- mart_paid_ads_unified.sql
  (union stg_meta_ads + stg_google_ads + stg_tiktok_ads,
  reference: sql/02_cross_platform_attribution.sql)

- mart_weekly_performance.sql
  (weekly ROAS + spend + WoW delta per platform,
  reference: sql/01_weekly_performance_report.sql)

- mart_client_scorecard.sql
  (all KPIs per client across all platforms,
  reference: sql/03_client_scorecard.sql)

- mart_campaign_deepdive.sql
  (Brand vs Retargeting vs Prospecting on Meta,
  reference: sql/04_campaign_type_deepdive.sql)

- mart_shopify_performance.sql
  (revenue, orders, AOV, CVR, WoW comparison,
  reference: sql/02_cross_platform_attribution.sql)

- mart_ig_performance.sql
  (engagement rate by post_type per client per month,
  reference: sql/06_instagram_content_strategy.sql)

- mart_traffic_channels.sql
  (GA sessions + bounce rate by channel per client,
  reference: sql/07_traffic_channel_funnel.sql)

Task 2.3 — CONFIG FILES:
- dbt/dbt_project.yml:
  name: dataflow
  profile: dataflow
  model-paths: ["models"]
  models:
    dataflow:
      staging: { +materialized: view }
      mart: { +materialized: table }

- dbt/profiles.yml:
  dataflow:
    target: dev
    outputs:
      dev:
        type: bigquery
        method: service-account
        project: "{{ env_var('BQ_PROJECT_ID') }}"
        dataset: dataflow
        keyfile: "{{ env_var('GOOGLE_APPLICATION_CREDENTIALS') }}"
        threads: 4
        timeout_seconds: 300

- dbt/models/sources.yml:
  Define all 7 raw tables as sources under schema: dataflow

- dbt/models/schema.yml:
  Add column descriptions + tests for each mart model:
  - not_null tests on client_id, date, spend
  - unique test on primary key combinations
  - accepted_values test on platform column

Confirm Phase 2 complete before continuing.

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
PHASE 3 — STREAMLIT DASHBOARD
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Reference dashboard/dataflow_dashboard.html for layout and chart structure.
Reference skill/references/metrics.md for KPI definitions.

Task 3.1 — streamlit_app/utils/bigquery.py:
- Connect to BigQuery using google-cloud-bigquery + credentials from .env
- Use @st.cache_data(ttl=3600) on all query functions
- Create one function per mart table:
  get_weekly_performance(client_id, start_date, end_date)
  get_client_scorecard(client_id)
  get_paid_unified(client_id, start_date, end_date)
  get_campaign_deepdive(client_id)
  get_shopify_performance(client_id, start_date, end_date)
  get_ig_performance(client_id)
  get_traffic_channels(client_id)
- All functions accept client_id='ALL' to return all clients

Task 3.2 — streamlit_app/utils/charts.py:
Reusable Plotly chart functions with consistent color scheme:
- COLORS = {meta:#4f8ef7, google:#34d399, tiktok:#a78bfa, 
            amber:#f59e0b, red:#f87171}
- line_chart(df, x, y, color, title)
- bar_chart(df, x, y, color, title, horizontal=False)
- donut_chart(df, names, values, title)
- combo_chart(df, x, bar_col, line_col, title)
- kpi_card values for st.metric() with delta formatting

Task 3.3 — streamlit_app/.streamlit/config.toml:
[theme]
primaryColor = "#4f8ef7"
backgroundColor = "#0d1117"
secondaryBackgroundColor = "#161b27"
textColor = "#dde2ed"
font = "sans serif"

Task 3.4 — streamlit_app/app.py:
- Sidebar with: DataFlow logo text, client dropdown (All + 5 clients),
  date range picker (default: last 6 months)
- Page navigation using st.navigation() or st.page_link()
- Pass selected filters to all pages via st.session_state

Task 3.5 — streamlit_app/pages/ (5 page files):

pages/01_overview.py:
- 8 KPI metrics using st.metric() with WoW delta
  (Total Spend, Blended ROAS, Impressions, Conversions, 
   Conv Value, Avg CPA, Shopify Revenue, IG Engagement)
- Line chart: monthly spend by platform (Meta/Google/TikTok)
- Bar chart: ROAS by platform (horizontal)
- Donut chart: traffic channel distribution
- 4 insight cards using st.info() / st.success()

pages/02_paid_media.py:
- 3 platform stat cards (spend, ROAS, impressions, CTR, CPA per platform)
- Mixed chart: campaign type ROAS (bar) + CVR (line)
- Bar chart: day-of-week ROAS index
- Line chart: 26-week blended ROAS trend
- Donut: spend share by platform

pages/03_clients.py:
- Scorecard table using st.dataframe() with column config
  (color ROAS column: green if >2x, amber if >1.5x, red otherwise)
- Client selector tabs using st.tabs()
- Per-client drill-down: monthly spend vs ROAS combo chart,
  campaign breakdown, weekly ROAS trend, KPI summary grid

pages/04_ecommerce.py:
- 4 Shopify KPI metrics
- Line chart: monthly revenue by client (3 Shopify clients)
- Combo chart: ad spend + shopify revenue + blended ROAS by month
- Bar chart: AOV comparison + CVR line

pages/05_social_traffic.py:
- Bar chart: IG engagement rate by post type
- Line chart: monthly IG engagement trend per client
- Horizontal bar: GA sessions by channel
- Bar chart: bounce rate by channel (color-coded: green<45%, amber<55%, red>55%)

Task 3.6 — streamlit_app/requirements.txt:
Pin versions for Streamlit Community Cloud stability:
streamlit, plotly, pandas, google-cloud-bigquery, 
db-dtypes, python-dotenv (with specific versions)

Confirm Phase 3 complete before continuing.

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
PHASE 4 — GITHUB ACTIONS + DEPLOYMENT
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Task 4.1 — .github/workflows/dbt_daily_run.yml:
name: dbt Daily Run
on:
  schedule: cron(0 6 * * *)
  push: branches [main]
steps:
- checkout
- setup Python 3.11
- pip install dbt-bigquery
- create credentials.json from GitHub Secret GCP_CREDENTIALS
- cd dbt && dbt deps && dbt run && dbt test
- on failure: echo detailed error message

Task 4.2 — .github/workflows/dbt_pr_check.yml:
name: dbt PR Check
on: pull_request to main
steps:
- checkout
- setup Python 3.11
- pip install dbt-bigquery
- create credentials.json from secret
- cd dbt && dbt compile && dbt test

Task 4.3 — README.md with these sections:
# DataFlow Live — Marketing Analytics Portfolio

## Architecture
(ASCII diagram of full stack)

## Tech Stack & Why
(explain each tool choice)

## Quick Start
(5 commands to get running)

## Setup Guide
### 1. Google Cloud & BigQuery Setup
### 2. Upload Data to BigQuery
### 3. dbt Setup & Run
### 4. Run Streamlit Locally
### 5. GitHub Secrets Setup
### 6. Deploy to Streamlit Community Cloud

## Project Structure
(annotated folder tree)

## Key Design Decisions
- Why raw/staging/mart layers
- Why weighted ROAS not AVG(roas)
- Why LEFT JOIN for Shopify
- Why dbt tests matter
- Why GitHub Actions over Airflow

## Data Schema
(table descriptions and relationships)

Confirm Phase 4 complete.

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
FINAL VERIFICATION
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

After all 4 phases complete, do a final check:
1. List all created files with their paths
2. Verify no placeholder text left unfilled (except BQ_PROJECT_ID)
3. Verify ROAS formula is correct in all dbt models
4. Verify .gitignore includes credentials.json and .env
5. Confirm the execution order to run locally:
   pip install → upload data → dbt run → streamlit run