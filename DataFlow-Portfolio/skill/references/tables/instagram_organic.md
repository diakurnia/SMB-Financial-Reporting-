# Table: dataflow.raw.instagram_organic

**Description:** Instagram organic post performance per client.
One row per client × post type × date. Approximately 4 posts per week per client.

**Primary Key:** `client_id + date + post_type` (approximate — no post_id in dummy data)
**Update Frequency:** Daily
**Row Count (dummy):** 520 rows

## Key Columns

| Column | Type | Description | Example |
|---|---|---|---|
| `date` | DATE | Post publish date | 2024-01-08 |
| `client_id` | STRING | DataFlow client | C001 |
| `post_type` | STRING | Carousel / Reel / Static / Story | Reel |
| `reach` | INT64 | Unique accounts reached | 4,200 |
| `impressions` | INT64 | Total times shown | 5,800 |
| `likes` | INT64 | Like count | 280 |
| `comments` | INT64 | Comment count | 32 |
| `shares` | INT64 | Share count | 18 |
| `saves` | INT64 | Save count | 95 |
| `profile_visits` | INT64 | Profile visits from this post | 156 |
| `engagement_rate_pct` | FLOAT64 | (likes+comments+shares+saves)/reach*100 | 10.12 |
| `followers_at_post` | INT64 | Follower count at time of post | 12,400 |

## Critical: Engagement Rate Formula
Always use REACH (not impressions) as the denominator. See gotchas.md #6.

## Performance Context (DataFlow dummy data)
- Average engagement rate: 7.45% (well above the 1–3% industry benchmark)
- Reel: best format (7.56%), Story: lowest (7.35%)
- All post types perform similarly — content quality matters more than format

## Common Query Patterns

### Best post type by engagement
```sql
SELECT
  post_type,
  COUNT(*)                               AS post_count,
  ROUND(AVG(engagement_rate_pct), 2)     AS avg_engagement_rate,
  ROUND(AVG(reach), 0)                   AS avg_reach,
  SUM(saves)                             AS total_saves
FROM `dataflow.raw.instagram_organic`
WHERE client_id = '{{client_id}}'
  AND date >= DATE_SUB(CURRENT_DATE(), INTERVAL 30 DAY)
GROUP BY 1
ORDER BY avg_engagement_rate DESC
```

## Known Issues
- Not all dates have posts — do not assume daily coverage when joining with other tables
- `post_type` is used as a grain proxy; in production, use a unique `post_id` from the API
