# DataFlow — BigQuery Query Library

A production-ready SQL query library for the DataFlow marketing analytics platform.
All queries are written for **BigQuery** and follow the schema documented in
`dataflow-data-analyst/SKILL.md`.

## Query Index

| File | Query | Tables Used |
|---|---|---|
| `01_weekly_performance_report.sql` | Spend + ROAS + CTR + WoW change per platform | `paid_ads_unified` |
| `02_cross_platform_attribution.sql` | Ad spend vs Shopify revenue correlation | `paid_ads_unified`, `shopify` |
| `03_client_scorecard.sql` | All KPIs per client in one view | All 6 tables |
| `04_campaign_type_deepdive.sql` | Brand vs Retargeting vs Prospecting on Meta | `meta_ads` |
| `05_seasonality_analysis.sql` | Day-of-week + monthly trend patterns | `paid_ads_unified`, `shopify` |
| `06_instagram_content_strategy.sql` | Best post types, virality score, optimal day | `instagram_organic` |
| `07_traffic_channel_funnel.sql` | GA channels → Shopify orders funnel | `google_analytics`, `shopify`, `google_ads` |

## How to Use

### Parameters
All queries use `DECLARE` statements at the top for easy parameterization:

```sql
DECLARE @client_id STRING DEFAULT 'C001'; -- specific client or 'ALL'
DECLARE @lookback_weeks INT64 DEFAULT 12; -- time window
```

Change these values before running, or replace with Looker Studio parameters
using `@DS_START_DATE` and `@DS_END_DATE` for dashboard integration.

### Looker Studio Integration
To use these queries in Looker Studio as a BigQuery data source:
1. Strip the `DECLARE` statements
2. Replace parameter variables with Looker Studio date parameters:
   - `@period_start` → `@DS_START_DATE`
   - `@period_end` → `@DS_END_DATE`
3. Add `client_id` as a Looker Studio filter dimension

### Table References
All queries assume this BigQuery project structure:
```
dataflow.raw.meta_ads
dataflow.raw.google_ads
dataflow.raw.tiktok_ads
dataflow.raw.instagram_organic
dataflow.raw.shopify
dataflow.raw.google_analytics
dataflow.mart.paid_ads_unified
```

Adjust project/dataset names to match your actual BigQuery environment.

## Key Design Decisions

**CTEs over subqueries** — every query uses named CTEs for readability and
easier debugging. Each CTE represents one logical step.

**LEFT JOINs for cross-table queries** — Shopify data only exists for 3 of 5
clients. Using LEFT JOIN ensures all clients appear in reports even without
Shopify data (NULL values instead of missing rows).

**NULLIF for safe division** — all division operations use `NULLIF(denominator, 0)`
to prevent division-by-zero errors returning NULL instead of crashing.

**Proportional attribution (Query 07)** — GA-to-Shopify attribution uses session
share as a proxy. This is an estimation; production systems should implement
UTM-based order-level attribution for accuracy.
