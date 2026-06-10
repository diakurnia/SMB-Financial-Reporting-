# Table: dataflow.raw.google_ads

**Description:** Daily Google Ads performance per campaign per client.
One row per client × campaign × date.

**Primary Key:** `client_id + campaign_name + date`
**Update Frequency:** Daily (24h lag)
**Clients:** C001, C002, C003, C004 (4 of 5 clients use Google Ads)

## Key Columns

| Column | Type | Description | Example |
|---|---|---|---|
| `date` | DATE | Report date | 2024-01-15 |
| `client_id` | STRING | DataFlow client identifier | C002 |
| `campaign_name` | STRING | Campaign identifier | C002_Search |
| `campaign_type` | STRING | Search / Display / Shopping | Search |
| `platform` | STRING | Always "Google Ads" | Google Ads |
| `impressions` | INT64 | Total impressions | 25,000 |
| `clicks` | INT64 | Total clicks | 875 |
| `ctr_pct` | FLOAT64 | CTR % | 3.5 |
| `spend` | FLOAT64 | Spend in USD | 280.00 |
| `cpc` | FLOAT64 | Cost per click USD | 0.32 |
| `conversions` | INT64 | Total conversions | 52 |
| `conversion_value` | FLOAT64 | Conversion value USD | 1,200.00 |
| `roas` | FLOAT64 | ROAS | 4.28 |

## Performance Context
- Google Ads has the highest ROAS (3.55x avg) in DataFlow dummy data
- Search campaigns significantly outperform Display
- Strongest performance on weekdays (high-intent behavior)

## Common Query Patterns

### Campaign type breakdown
```sql
SELECT
  campaign_type,
  SUM(spend)       AS spend,
  SUM(conversions) AS conversions,
  ROUND(SUM(conversion_value) / NULLIF(SUM(spend), 0), 2) AS roas
FROM `dataflow.raw.google_ads`
WHERE client_id = '{{client_id}}'
  AND date >= DATE_TRUNC(CURRENT_DATE(), MONTH)
GROUP BY 1
ORDER BY roas DESC
```

## Known Issues
- Attribution window: 30-day click (longer than Meta/TikTok — see gotchas.md #1)
- Search vs Display ROAS should never be compared directly (see gotchas.md #8)
