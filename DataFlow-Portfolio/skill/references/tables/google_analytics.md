# Table: dataflow.raw.google_analytics

**Description:** Daily Google Analytics traffic data per channel per client.
One row per client × channel × date.

**Primary Key:** `client_id + channel + date`
**Update Frequency:** Daily (24–48h lag)
**Row Count (dummy):** 5,460 rows (6 channels × 5 clients × 182 days)

## Key Columns

| Column | Type | Description | Example |
|---|---|---|---|
| `date` | DATE | Report date | 2024-01-15 |
| `client_id` | STRING | DataFlow client | C003 |
| `channel` | STRING | Traffic channel | Organic Search |
| `platform` | STRING | Always "Google Analytics" | Google Analytics |
| `sessions` | INT64 | Total sessions | 820 |
| `users` | INT64 | Total users | 690 |
| `new_users` | INT64 | First-time users | 380 |
| `pageviews` | INT64 | Total pageviews | 2,870 |
| `bounce_rate_pct` | FLOAT64 | Bounce rate % | 48.2 |
| `avg_session_duration_sec` | FLOAT64 | Avg session duration (seconds) | 142 |

## Channel Values
- `Organic Search` — SEO traffic
- `Paid Search` — Google Ads, Bing Ads
- `Social` — Facebook, Instagram, TikTok, Twitter/X
- `Direct` — Direct URL entry, bookmarks, dark social
- `Email` — Email marketing campaigns
- `Referral` — Other websites linking to the client

## Traffic Distribution (DataFlow dummy data)
| Channel | Sessions | Share |
|---|---|---|
| Organic Search | 232,289 | 30.2% |
| Paid Search | 192,420 | 25.0% |
| Social | 154,134 | 20.0% |
| Direct | 114,675 | 14.9% |
| Email | 38,746 | 5.0% |
| Referral | 37,800 | 4.9% |

## Common Query Patterns

### Channel performance comparison
```sql
SELECT
  channel,
  SUM(sessions)                                              AS sessions,
  ROUND(SUM(sessions) / SUM(SUM(sessions)) OVER () * 100, 1) AS share_pct,
  ROUND(AVG(bounce_rate_pct), 1)                             AS avg_bounce_rate,
  ROUND(AVG(avg_session_duration_sec) / 60, 1)              AS avg_duration_min
FROM `dataflow.raw.google_analytics`
WHERE client_id = '{{client_id}}'
  AND date >= DATE_TRUNC(CURRENT_DATE(), MONTH)
GROUP BY 1
ORDER BY sessions DESC
```

### Weekly traffic trend
```sql
SELECT
  DATE_TRUNC(date, WEEK(MONDAY)) AS week_start,
  SUM(sessions)                  AS total_sessions,
  SUM(new_users)                 AS new_users,
  ROUND(AVG(bounce_rate_pct), 1) AS avg_bounce_rate
FROM `dataflow.raw.google_analytics`
WHERE client_id = '{{client_id}}'
  AND date >= DATE_SUB(CURRENT_DATE(), INTERVAL 12 WEEK)
GROUP BY 1
ORDER BY 1 DESC
```

## Known Issues
- GA sessions ≠ Shopify sessions — see gotchas.md #3
- Timezone set per GA4 property — normalize when comparing with other platforms — see gotchas.md #2
- "Direct" channel often contains dark social (WhatsApp, iMessage links) that cannot be attributed
