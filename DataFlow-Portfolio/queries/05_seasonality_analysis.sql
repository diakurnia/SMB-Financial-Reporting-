-- ============================================================
-- DataFlow | Query 05: Seasonality Analysis
-- Description : Identifies day-of-week and monthly patterns
--               in ad spend, ROAS, and Shopify revenue.
--               Helps clients understand when to increase or
--               decrease budget for maximum efficiency.
-- Dialect     : BigQuery
-- Output      : Two result sets — DoW patterns + monthly trends
-- ============================================================

DECLARE @client_id STRING DEFAULT 'ALL';

-- ════════════════════════════════════════════════════════════
-- PART A: Day-of-Week Patterns (paid ads)
-- ════════════════════════════════════════════════════════════
WITH dow_paid AS (
  SELECT
    FORMAT_DATE('%A', date)                                   AS day_name,
    EXTRACT(DAYOFWEEK FROM date)                              AS day_num,  -- 1=Sun, 7=Sat
    platform,
    AVG(spend)                                                AS avg_daily_spend,
    AVG(impressions)                                          AS avg_impressions,
    AVG(clicks)                                               AS avg_clicks,
    AVG(conversions)                                          AS avg_conversions,
    AVG(conversion_value / NULLIF(spend, 0))                  AS avg_roas
  FROM `dataflow.raw.paid_ads_unified`
  WHERE @client_id = 'ALL' OR client_id = @client_id
  GROUP BY 1, 2, 3
),

-- Day-of-week for Shopify
dow_shopify AS (
  SELECT
    FORMAT_DATE('%A', date)                                   AS day_name,
    EXTRACT(DAYOFWEEK FROM date)                              AS day_num,
    AVG(revenue)                                              AS avg_daily_revenue,
    AVG(orders)                                               AS avg_orders,
    AVG(conversion_rate_pct)                                  AS avg_cvr
  FROM `dataflow.raw.shopify`
  WHERE @client_id = 'ALL' OR client_id = @client_id
  GROUP BY 1, 2
),

-- Index each day vs weekly average (>1 = above average)
dow_index AS (
  SELECT
    dp.day_name,
    dp.day_num,
    dp.platform,
    ROUND(dp.avg_daily_spend, 2)                              AS avg_spend,
    ROUND(dp.avg_roas, 2)                                     AS avg_roas,
    ROUND(dp.avg_roas / AVG(dp.avg_roas) OVER (PARTITION BY dp.platform), 2)
                                                              AS roas_index,
    ROUND(dp.avg_daily_spend / AVG(dp.avg_daily_spend) OVER (PARTITION BY dp.platform), 2)
                                                              AS spend_index,
    ROUND(ds.avg_daily_revenue, 2)                            AS avg_shopify_revenue,
    ROUND(ds.avg_daily_revenue / AVG(ds.avg_daily_revenue) OVER (), 2)
                                                              AS revenue_index
  FROM dow_paid dp
  LEFT JOIN dow_shopify ds USING (day_name, day_num)
)

-- ── Part A output ─────────────────────────────────────────────
SELECT
  day_name,
  day_num,
  platform,
  avg_spend,
  avg_roas,
  roas_index,     -- >1.0 means this day outperforms weekly avg ROAS
  spend_index,    -- >1.0 means more budget allocated on this day
  avg_shopify_revenue,
  revenue_index   -- >1.0 means more revenue on this day
FROM dow_index
ORDER BY platform, day_num;


-- ════════════════════════════════════════════════════════════
-- PART B: Monthly Trend (paid ads + Shopify)
-- ════════════════════════════════════════════════════════════
WITH monthly_paid AS (
  SELECT
    DATE_TRUNC(date, MONTH)                                   AS month,
    SUM(spend)                                                AS total_spend,
    SUM(impressions)                                          AS total_impressions,
    SUM(conversions)                                          AS total_conversions,
    ROUND(SUM(conversion_value) / NULLIF(SUM(spend), 0), 2)  AS blended_roas
  FROM `dataflow.raw.paid_ads_unified`
  WHERE @client_id = 'ALL' OR client_id = @client_id
  GROUP BY 1
),

monthly_shopify AS (
  SELECT
    DATE_TRUNC(date, MONTH)                                   AS month,
    SUM(revenue)                                              AS shopify_revenue,
    SUM(orders)                                               AS total_orders,
    ROUND(AVG(conversion_rate_pct), 2)                        AS avg_cvr
  FROM `dataflow.raw.shopify`
  WHERE @client_id = 'ALL' OR client_id = @client_id
  GROUP BY 1
),

monthly_combined AS (
  SELECT
    mp.month,
    mp.total_spend,
    mp.total_impressions,
    mp.total_conversions,
    mp.blended_roas,
    ms.shopify_revenue,
    ms.total_orders,
    ms.avg_cvr,

    -- MoM growth
    LAG(mp.total_spend)       OVER (ORDER BY mp.month)        AS prev_spend,
    LAG(mp.blended_roas)      OVER (ORDER BY mp.month)        AS prev_roas,
    LAG(ms.shopify_revenue)   OVER (ORDER BY mp.month)        AS prev_revenue
  FROM monthly_paid mp
  LEFT JOIN monthly_shopify ms USING (month)
)

-- ── Part B output ─────────────────────────────────────────────
SELECT
  month,
  ROUND(total_spend, 2)                                       AS total_spend,
  total_impressions,
  total_conversions,
  blended_roas,
  ROUND(shopify_revenue, 2)                                   AS shopify_revenue,
  total_orders,
  avg_cvr,

  -- MoM % changes
  ROUND((total_spend - prev_spend) / NULLIF(prev_spend, 0) * 100, 1)       AS spend_mom_pct,
  ROUND((blended_roas - prev_roas) / NULLIF(prev_roas, 0) * 100, 1)        AS roas_mom_pct,
  ROUND((shopify_revenue - prev_revenue) / NULLIF(prev_revenue, 0) * 100, 1) AS revenue_mom_pct

FROM monthly_combined
ORDER BY month;
