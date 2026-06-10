# Table: dataflow.raw.meta_ads

**Description:** Daily Meta Ads performance data per campaign per client.
One row per client × campaign × date.

**Primary Key:** `client_id + campaign_name + date`
**Update Frequency:** Daily (48–72h lag for final conversion data)
**Date Range:** 2024-01-01 onwards
**Row Count (dummy):** 2,730 rows (6 months, 5 clients, 3 campaigns each)

## Key Columns

| Column | Type | Description | Example |
|---|---|---|---|
| `date` | DATE | Report date | 2024-01-15 |
| `client_id` | STRING | DataFlow client identifier | C001 |
| `client_name` | STRING | Brand name | Nusantara Batik Co. |
| `campaign_name` | STRING | Campaign identifier | C001_Brand |
| `campaign_type` | STRING | Brand / Retargeting / Prospecting | Retargeting |
| `platform` | STRING | Always "Meta Ads" | Meta Ads |
| `impressions` | INT64 | Total ad impressions | 18,500 |
| `clicks` | INT64 | Total link clicks | 420 |
| `ctr_pct` | FLOAT64 | Click-through rate % | 2.27 |
| `spend` | FLOAT64 | Total spend in USD | 250.00 |
| `cpc` | FLOAT64 | Cost per click USD | 0.60 |
| `conversions` | INT64 | Total conversions (purchases) | 18 |
| `conversion_value` | FLOAT64 | Total conversion value USD | 480.00 |
| `roas` | FLOAT64 | Return on ad spend | 1.92 |

## Relationships
- Joins to `clients` on `client_id`
- Unions with `google_ads` and `tiktok_ads` in `paid_ads_unified`

## Common Query Patterns

### Weekly Meta performance per client
```sql
SELECT
  DATE_TRUNC(date, WEEK(MONDAY)) AS week_start,
  client_id,
  campaign_type,
  SUM(spend)                     AS total_spend,
  SUM(impressions)               AS impressions,
  SUM(clicks)                    AS clicks,
  SUM(conversions)               AS conversions,
  ROUND(SUM(clicks) / NULLIF(SUM(impressions), 0) * 100, 2) AS ctr_pct,
  ROUND(SUM(conversion_value) / NULLIF(SUM(spend), 0), 2)   AS roas
FROM `dataflow.raw.meta_ads`
WHERE client_id = '{{client_id}}'
  AND date >= DATE_SUB(CURRENT_DATE(), INTERVAL 8 WEEK)
GROUP BY 1, 2, 3
ORDER BY 1 DESC, 4 DESC
```

### Best campaign type by ROAS
```sql
SELECT
  campaign_type,
  ROUND(AVG(roas), 2)        AS avg_roas,
  ROUND(SUM(spend), 2)       AS total_spend,
  SUM(conversions)           AS total_conversions
FROM `dataflow.raw.meta_ads`
WHERE client_id = '{{client_id}}'
  AND date >= DATE_TRUNC(DATE_SUB(CURRENT_DATE(), INTERVAL 1 MONTH), MONTH)
GROUP BY 1
ORDER BY avg_roas DESC
```

## Known Issues
- Attribution window: 7-day click + 1-day view (see gotchas.md #1)
- Data may be preliminary for the last 2–3 days (see gotchas.md #9)
- `campaign_type` is derived from the campaign name suffix — enforce naming convention in production
