# Table: dataflow.raw.tiktok_ads

**Description:** Daily TikTok Ads performance per campaign per client.
One row per client × campaign × date.

**Primary Key:** `client_id + campaign_name + date`
**Update Frequency:** Daily (24h lag)
**Clients:** C001 (fashion), C003 (creative), C005 (beauty) — verticals with strong TikTok audiences

## Key Columns

| Column | Type | Description | Example |
|---|---|---|---|
| `date` | DATE | Report date | 2024-01-15 |
| `client_id` | STRING | DataFlow client identifier | C005 |
| `campaign_name` | STRING | Campaign identifier | C005_TopView |
| `campaign_type` | STRING | TopView / InFeed / Spark | InFeed |
| `platform` | STRING | Always "TikTok Ads" | TikTok Ads |
| `impressions` | INT64 | Total impressions | 45,000 |
| `video_views` | INT64 | Total video views (2s+) | 28,000 |
| `clicks` | INT64 | Total clicks | 720 |
| `ctr_pct` | FLOAT64 | CTR % | 1.6 |
| `spend` | FLOAT64 | Spend in USD | 240.00 |
| `cpc` | FLOAT64 | Cost per click USD | 0.33 |
| `conversions` | INT64 | Total conversions | 21 |
| `conversion_value` | FLOAT64 | Conversion value USD | 280.00 |
| `roas` | FLOAT64 | ROAS | 1.17 |

## Unique Column: video_views
TikTok is the only platform with a `video_views` column.
Use for awareness reporting only. Note: 2-second view threshold (see gotchas.md #4).

## Performance Context
- Lowest ROAS (1.10x avg) but highest reach (29.7M impressions over 6 months)
- Best suited for awareness / top-of-funnel, not direct conversion
- Strongest in fashion, beauty, and creative verticals

## Common Query Patterns

### Awareness vs performance split
```sql
SELECT
  campaign_type,
  SUM(impressions)  AS impressions,
  SUM(video_views)  AS video_views,
  SUM(clicks)       AS clicks,
  SUM(conversions)  AS conversions,
  ROUND(SUM(video_views) / NULLIF(SUM(impressions), 0) * 100, 1) AS view_rate_pct,
  ROUND(SUM(conversion_value) / NULLIF(SUM(spend), 0), 2)        AS roas
FROM `dataflow.raw.tiktok_ads`
WHERE client_id = '{{client_id}}'
  AND date >= DATE_TRUNC(CURRENT_DATE(), MONTH)
GROUP BY 1
```

## Known Issues
- `video_views` uses a 2-second threshold (low bar) — see gotchas.md #4
- Attribution window: 7-day click only (no view-through) — see gotchas.md #1
- TikTok timezone defaults to UTC — normalize to client timezone — see gotchas.md #2
