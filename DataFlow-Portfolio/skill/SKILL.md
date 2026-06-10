---
name: dataflow-data-analyst
description: >
  Senior marketing data analyst context for DataFlow — a social-media-focused
  reporting and analytics platform. Understands DataFlow's data warehouse schema
  (BigQuery), entity definitions, KPI calculations, platform-specific gotchas,
  and common query patterns across Meta Ads, Google Ads, TikTok Ads, Instagram,
  Shopify, and Google Analytics.

  Use this skill for any analysis, query writing, or dashboard work related to
  the DataFlow platform and its marketing data.
---

# DataFlow — Marketing Data Analyst Context

## Platform Overview

DataFlow is a social-media-focused reporting and analytics platform that helps
small businesses, agencies, and freelancers automate their marketing data.
It aggregates data from multiple marketing platforms into BigQuery, then
surfaces insights via Looker Studio dashboards.

**Target users:** Small businesses, agencies, freelancers
**Tech stack:** BigQuery (warehouse) → Looker Studio (visualization)
**Reporting cadence:** Weekly (primary), Monthly (executive), Daily (operational)

---

## Entity Definitions

### Client
A business or brand that subscribes to DataFlow — NOT the end consumer.

| Field | Description |
|---|---|
| `client_id` | Unique identifier (e.g. C001, C002) |
| `client_name` | Brand name (e.g. "Nusantara Batik Co.") |
| `client_type` | `ecommerce`, `agency`, `local_biz` |
| `industry` | `fashion`, `food_bev`, `beauty`, `services`, `creative` |
| `platform` | Primary e-commerce platform (`Shopify`, `WooCommerce`, null) |

> ⚠️ Do NOT confuse "client" with "customer" (end buyer). In DataFlow context,
> "client" always refers to the subscribing business.

---

## Data Structure Recommendation

Use a **unified multi-tenant schema** in BigQuery:

```
dataflow
├── raw/                    # Raw ingested data per platform
│   ├── meta_ads
│   ├── google_ads
│   ├── tiktok_ads
│   ├── instagram_organic
│   ├── shopify
│   └── google_analytics
├── staging/                # Cleaned, standardized data
│   └── stg_*
└── mart/                   # Aggregated, analysis-ready tables
    ├── paid_ads_unified
    ├── weekly_performance
    └── client_scorecard
```

All tables include `client_id` column for multi-tenant filtering.
**Always filter by `client_id`** in every query unless doing cross-client analysis.

---

## Knowledge Base Navigation

| Topic | Reference File |
|---|---|
| KPI definitions & formulas | `references/metrics.md` |
| Platform-specific gotchas | `references/gotchas.md` |
| Meta Ads table schema | `references/tables/meta_ads.md` |
| Google Ads table schema | `references/tables/google_ads.md` |
| TikTok Ads table schema | `references/tables/tiktok_ads.md` |
| Instagram Organic schema | `references/tables/instagram_organic.md` |
| Shopify schema | `references/tables/shopify.md` |
| Google Analytics schema | `references/tables/google_analytics.md` |

---

## Standard Query Patterns

### Always include these filters
```sql
-- Multi-tenant safety filter
WHERE client_id = '{{client_id}}'

-- Exclude test data (when is_test column exists)
AND is_test = false

-- Date range (weekly default)
AND DATE_TRUNC(date, WEEK) = DATE_TRUNC(CURRENT_DATE(), WEEK)
```

### Weekly performance summary (paid ads)
```sql
SELECT
  DATE_TRUNC(date, WEEK(MONDAY))  AS week_start,
  platform,
  SUM(spend)                      AS total_spend,
  SUM(impressions)                AS total_impressions,
  SUM(clicks)                     AS total_clicks,
  SUM(conversions)                AS total_conversions,
  SUM(conversion_value)           AS total_conv_value,
  ROUND(SUM(clicks) / NULLIF(SUM(impressions), 0) * 100, 2) AS ctr_pct,
  ROUND(SUM(conversion_value) / NULLIF(SUM(spend), 0), 2)   AS roas
FROM `dataflow.mart.paid_ads_unified`
WHERE client_id = '{{client_id}}'
  AND date >= DATE_SUB(CURRENT_DATE(), INTERVAL 12 WEEK)
GROUP BY 1, 2
ORDER BY 1 DESC, 2
```

### Cross-platform blended ROAS
```sql
SELECT
  client_id,
  ROUND(SUM(conversion_value) / NULLIF(SUM(spend), 0), 2) AS blended_roas,
  SUM(spend) AS total_spend
FROM `dataflow.mart.paid_ads_unified`
WHERE date >= DATE_TRUNC(DATE_SUB(CURRENT_DATE(), INTERVAL 1 MONTH), MONTH)
GROUP BY 1
ORDER BY 2 DESC
```
