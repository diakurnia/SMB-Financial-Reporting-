# Table: dataflow.raw.shopify

**Description:** Daily Shopify store performance per client.
One row per client × date.

**Primary Key:** `client_id + date`
**Update Frequency:** Near real-time (pulled daily)
**Clients:** C001 (Nusantara Batik Co.), C002 (Java Coffee Co.), C005 (Herbal Beauty Co.)
**Row Count (dummy):** 546 rows

## Key Columns

| Column | Type | Description | Example |
|---|---|---|---|
| `date` | DATE | Report date | 2024-01-15 |
| `client_id` | STRING | DataFlow client | C001 |
| `client_name` | STRING | Brand name | Nusantara Batik Co. |
| `sessions` | INT64 | Shopify store sessions | 1,850 |
| `orders` | INT64 | Completed orders | 32 |
| `revenue` | FLOAT64 | Gross revenue USD | 12,160.00 |
| `aov` | FLOAT64 | Average order value USD | 380.00 |
| `conversion_rate_pct` | FLOAT64 | orders/sessions*100 | 1.73 |
| `new_customers` | INT64 | First-time buyers | 17 |
| `returning_customers` | INT64 | Repeat buyers | 15 |
| `refunds` | INT64 | Number of refunded orders | 1 |

## Performance Context (DataFlow dummy data)
| Client | 6-Month Revenue | Avg AOV | Avg CVR |
|---|---|---|---|
| Nusantara Batik Co. | $98,700 | $25.27 | 2.80% |
| Herbal Beauty Co. | $88,650 | $19.21 | 2.78% |
| Java Coffee Co. | $47,080 | $6.42 | 2.71% |

## Critical: Shopify vs GA Sessions
Shopify sessions ≠ GA sessions. Never blend them. See gotchas.md #3.

## Common Query Patterns

### Weekly Shopify performance
```sql
SELECT
  DATE_TRUNC(date, WEEK(MONDAY)) AS week_start,
  SUM(orders)                    AS orders,
  SUM(revenue)                   AS revenue,
  ROUND(AVG(aov), 2)             AS avg_aov,
  ROUND(AVG(conversion_rate_pct), 2) AS avg_cvr,
  SUM(new_customers)             AS new_customers,
  SUM(returning_customers)       AS returning_customers
FROM `dataflow.raw.shopify`
WHERE client_id = '{{client_id}}'
  AND date >= DATE_SUB(CURRENT_DATE(), INTERVAL 12 WEEK)
GROUP BY 1
ORDER BY 1 DESC
```

### Revenue trend with WoW comparison
```sql
WITH weekly AS (
  SELECT
    DATE_TRUNC(date, WEEK(MONDAY)) AS week_start,
    SUM(revenue) AS revenue
  FROM `dataflow.raw.shopify`
  WHERE client_id = '{{client_id}}'
    AND date >= DATE_SUB(CURRENT_DATE(), INTERVAL 16 WEEK)
  GROUP BY 1
)
SELECT
  week_start,
  revenue,
  LAG(revenue) OVER (ORDER BY week_start) AS prev_week_revenue,
  ROUND(
    (revenue - LAG(revenue) OVER (ORDER BY week_start))
    / NULLIF(LAG(revenue) OVER (ORDER BY week_start), 0) * 100, 1
  ) AS wow_growth_pct
FROM weekly
ORDER BY 1 DESC
```
