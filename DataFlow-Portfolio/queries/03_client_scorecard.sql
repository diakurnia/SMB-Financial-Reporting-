-- ============================================================
-- DataFlow | Query 03: Client Scorecard
-- Description : One row per client summarising all KPIs across
--               paid ads, Shopify, Instagram, and GA for a
--               given period. Ideal for executive dashboards
--               and portfolio demos.
-- Dialect     : BigQuery
-- Granularity : Period-level (configurable; default last 30d)
-- ============================================================

DECLARE @period_start DATE DEFAULT DATE_SUB(CURRENT_DATE(), INTERVAL 30 DAY);
DECLARE @period_end   DATE DEFAULT CURRENT_DATE();

-- ── Paid ads summary per client ──────────────────────────────
WITH paid_summary AS (
  SELECT
    client_id,
    client_name,
    SUM(spend)                                              AS total_spend,
    SUM(impressions)                                        AS total_impressions,
    SUM(clicks)                                             AS total_clicks,
    SUM(conversions)                                        AS total_ad_conversions,
    SUM(conversion_value)                                   AS total_ad_conv_value,
    ROUND(SUM(clicks) / NULLIF(SUM(impressions), 0) * 100, 2) AS blended_ctr_pct,
    ROUND(SUM(conversion_value) / NULLIF(SUM(spend), 0), 2)   AS blended_roas,
    ROUND(SUM(spend) / NULLIF(SUM(conversions), 0), 2)        AS blended_cpa,

    -- Best performing platform
    (
      SELECT platform
      FROM `dataflow.raw.paid_ads_unified` sub
      WHERE sub.client_id = main.client_id
        AND sub.date BETWEEN @period_start AND @period_end
      GROUP BY platform
      ORDER BY SUM(conversion_value) / NULLIF(SUM(spend), 0) DESC
      LIMIT 1
    ) AS best_roas_platform

  FROM `dataflow.raw.paid_ads_unified` main
  WHERE date BETWEEN @period_start AND @period_end
  GROUP BY 1, 2
),

-- ── Shopify summary per client ───────────────────────────────
shopify_summary AS (
  SELECT
    client_id,
    SUM(revenue)                                            AS shopify_revenue,
    SUM(orders)                                             AS shopify_orders,
    ROUND(AVG(aov), 2)                                      AS avg_order_value,
    ROUND(AVG(conversion_rate_pct), 2)                      AS avg_cvr_pct,
    SUM(new_customers)                                      AS new_customers,
    SUM(returning_customers)                                AS returning_customers,
    ROUND(
      SUM(returning_customers) / NULLIF(SUM(orders), 0) * 100, 1
    )                                                       AS repeat_rate_pct
  FROM `dataflow.raw.shopify`
  WHERE date BETWEEN @period_start AND @period_end
  GROUP BY 1
),

-- ── Instagram summary per client ─────────────────────────────
ig_summary AS (
  SELECT
    client_id,
    COUNT(*)                                                AS post_count,
    ROUND(AVG(engagement_rate_pct), 2)                      AS avg_engagement_rate,
    SUM(reach)                                              AS total_reach,
    SUM(saves)                                              AS total_saves,

    -- Best post type
    (
      SELECT post_type
      FROM `dataflow.raw.instagram_organic` sub
      WHERE sub.client_id = main.client_id
        AND sub.date BETWEEN @period_start AND @period_end
      GROUP BY post_type
      ORDER BY AVG(engagement_rate_pct) DESC
      LIMIT 1
    ) AS best_post_type

  FROM `dataflow.raw.instagram_organic` main
  WHERE date BETWEEN @period_start AND @period_end
  GROUP BY 1
),

-- ── Google Analytics summary per client ──────────────────────
ga_summary AS (
  SELECT
    client_id,
    SUM(sessions)                                           AS total_sessions,
    SUM(new_users)                                          AS total_new_users,
    ROUND(AVG(bounce_rate_pct), 1)                          AS avg_bounce_rate,
    ROUND(AVG(avg_session_duration_sec) / 60, 1)            AS avg_session_min,

    -- Top traffic channel
    (
      SELECT channel
      FROM `dataflow.raw.google_analytics` sub
      WHERE sub.client_id = main.client_id
        AND sub.date BETWEEN @period_start AND @period_end
      GROUP BY channel
      ORDER BY SUM(sessions) DESC
      LIMIT 1
    ) AS top_traffic_channel

  FROM `dataflow.raw.google_analytics` main
  WHERE date BETWEEN @period_start AND @period_end
  GROUP BY 1
)

-- ── Final scorecard ──────────────────────────────────────────
SELECT
  ps.client_id,
  ps.client_name,
  @period_start                   AS period_start,
  @period_end                     AS period_end,

  -- Paid ads
  ROUND(ps.total_spend, 2)        AS total_ad_spend,
  ps.total_impressions,
  ps.total_clicks,
  ps.blended_ctr_pct,
  ps.blended_roas,
  ps.blended_cpa,
  ps.best_roas_platform,

  -- Shopify (NULL if client not on Shopify)
  ROUND(ss.shopify_revenue, 2)    AS shopify_revenue,
  ss.shopify_orders,
  ss.avg_order_value,
  ss.avg_cvr_pct                  AS shopify_cvr_pct,
  ss.repeat_rate_pct,

  -- Instagram organic
  ig.post_count,
  ig.avg_engagement_rate,
  ig.total_reach                  AS ig_total_reach,
  ig.best_post_type,

  -- Website traffic
  ga.total_sessions,
  ga.total_new_users,
  ga.avg_bounce_rate,
  ga.avg_session_min,
  ga.top_traffic_channel

FROM paid_summary ps
LEFT JOIN shopify_summary ss ON ps.client_id = ss.client_id
LEFT JOIN ig_summary       ig ON ps.client_id = ig.client_id
LEFT JOIN ga_summary       ga ON ps.client_id = ga.client_id

ORDER BY ps.total_spend DESC;
