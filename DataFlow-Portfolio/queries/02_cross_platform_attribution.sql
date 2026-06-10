-- ============================================================
-- DataFlow | Query 02: Cross-Platform Attribution
-- Description : Correlates paid ad spend per platform with
--               Shopify revenue. Calculates true blended ROAS
--               and estimated revenue contribution per channel.
-- Dialect     : BigQuery
-- Granularity : Weekly per client
-- Note        : Shopify data only available for C001, C002, C005
--               Use LEFT JOIN to retain all ad-spend clients
-- ============================================================

DECLARE @lookback_weeks INT64 DEFAULT 12;

-- ── Step 1: Weekly paid spend per client per platform ────────
WITH paid_weekly AS (
  SELECT
    DATE_TRUNC(date, WEEK(MONDAY))    AS week_start,
    client_id,
    client_name,
    platform,
    SUM(spend)                        AS spend,
    SUM(conversions)                  AS ad_conversions,
    SUM(conversion_value)             AS ad_conv_value,
    ROUND(
      SUM(conversion_value) / NULLIF(SUM(spend), 0), 2
    )                                 AS platform_roas
  FROM `dataflow.raw.paid_ads_unified`
  WHERE date >= DATE_SUB(CURRENT_DATE(), INTERVAL @lookback_weeks WEEK)
  GROUP BY 1, 2, 3, 4
),

-- ── Step 2: Total weekly spend per client (all platforms) ────
client_total_spend AS (
  SELECT
    DATE_TRUNC(date, WEEK(MONDAY))    AS week_start,
    client_id,
    SUM(spend)                        AS total_spend
  FROM `dataflow.raw.paid_ads_unified`
  WHERE date >= DATE_SUB(CURRENT_DATE(), INTERVAL @lookback_weeks WEEK)
  GROUP BY 1, 2
),

-- ── Step 3: Shopify weekly revenue ───────────────────────────
shopify_weekly AS (
  SELECT
    DATE_TRUNC(date, WEEK(MONDAY))    AS week_start,
    client_id,
    SUM(revenue)                      AS shopify_revenue,
    SUM(orders)                       AS shopify_orders,
    ROUND(AVG(aov), 2)                AS avg_order_value
  FROM `dataflow.raw.shopify`
  WHERE date >= DATE_SUB(CURRENT_DATE(), INTERVAL @lookback_weeks WEEK)
  GROUP BY 1, 2
)

-- ── Final: Join and compute blended attribution ───────────────
SELECT
  pw.week_start,
  pw.client_id,
  pw.client_name,
  pw.platform,

  -- Ad spend and in-platform metrics
  ROUND(pw.spend, 2)                                          AS platform_spend,
  pw.ad_conversions,
  ROUND(pw.ad_conv_value, 2)                                  AS ad_conv_value,
  pw.platform_roas,

  -- Shopify actuals (NULL for non-Shopify clients)
  ROUND(sw.shopify_revenue, 2)                                AS shopify_revenue,
  sw.shopify_orders,
  sw.avg_order_value,

  -- Blended ROAS: actual Shopify revenue / total ad spend
  ROUND(
    sw.shopify_revenue / NULLIF(ct.total_spend, 0), 2
  )                                                           AS blended_roas,

  -- Platform spend share
  ROUND(pw.spend / NULLIF(ct.total_spend, 0) * 100, 1)       AS spend_share_pct,

  -- Revenue per dollar spent (efficiency across platforms)
  ROUND(
    sw.shopify_revenue * (pw.spend / NULLIF(ct.total_spend, 0))
    / NULLIF(pw.spend, 0), 2
  )                                                           AS est_revenue_per_spend

FROM paid_weekly pw
LEFT JOIN client_total_spend ct
  ON pw.week_start = ct.week_start
  AND pw.client_id = ct.client_id
LEFT JOIN shopify_weekly sw
  ON pw.week_start = sw.week_start
  AND pw.client_id = sw.client_id

ORDER BY pw.week_start DESC, pw.client_id, pw.spend DESC;
