-- ============================================================
-- DataFlow | Query 01: Weekly Performance Report
-- Description : Spend, ROAS, CTR, and conversions per platform
--               per week. Includes WoW change for key metrics.
-- Dialect     : BigQuery
-- Granularity : Weekly (Monday–Sunday)
-- Parameters  : Set @client_id and @lookback_weeks as needed
-- ============================================================

DECLARE @client_id      STRING DEFAULT 'C001';
DECLARE @lookback_weeks INT64  DEFAULT 12;

-- ── Step 1: Raw weekly aggregation per platform ─────────────
WITH weekly_raw AS (
  SELECT
    DATE_TRUNC(date, WEEK(MONDAY))           AS week_start,
    platform,
    SUM(spend)                               AS spend,
    SUM(impressions)                         AS impressions,
    SUM(clicks)                              AS clicks,
    SUM(conversions)                         AS conversions,
    SUM(conversion_value)                    AS conversion_value
  FROM `dataflow.raw.paid_ads_unified`
  WHERE client_id = @client_id
    AND date >= DATE_SUB(CURRENT_DATE(), INTERVAL @lookback_weeks WEEK)
  GROUP BY 1, 2
),

-- ── Step 2: Compute derived metrics ─────────────────────────
weekly_metrics AS (
  SELECT
    week_start,
    platform,
    spend,
    impressions,
    clicks,
    conversions,
    conversion_value,

    -- Efficiency metrics
    ROUND(clicks / NULLIF(impressions, 0) * 100, 2)      AS ctr_pct,
    ROUND(spend / NULLIF(clicks, 0), 2)                  AS cpc,
    ROUND(spend / NULLIF(conversions, 0), 2)             AS cpa,
    ROUND(conversion_value / NULLIF(spend, 0), 2)        AS roas
  FROM weekly_raw
),

-- ── Step 3: Add WoW comparison using LAG ────────────────────
weekly_with_wow AS (
  SELECT
    week_start,
    platform,
    spend,
    impressions,
    clicks,
    conversions,
    conversion_value,
    ctr_pct,
    cpc,
    cpa,
    roas,

    -- Week-over-week deltas
    LAG(spend)      OVER (PARTITION BY platform ORDER BY week_start) AS prev_spend,
    LAG(roas)       OVER (PARTITION BY platform ORDER BY week_start) AS prev_roas,
    LAG(ctr_pct)    OVER (PARTITION BY platform ORDER BY week_start) AS prev_ctr_pct,
    LAG(conversions) OVER (PARTITION BY platform ORDER BY week_start) AS prev_conversions
  FROM weekly_metrics
)

-- ── Final output ─────────────────────────────────────────────
SELECT
  week_start,
  platform,

  -- Volume
  ROUND(spend, 2)                                         AS spend,
  impressions,
  clicks,
  conversions,
  ROUND(conversion_value, 2)                              AS conversion_value,

  -- Efficiency
  ctr_pct,
  cpc,
  cpa,
  roas,

  -- WoW changes (%)
  ROUND((spend - prev_spend) / NULLIF(prev_spend, 0) * 100, 1)            AS spend_wow_pct,
  ROUND((roas - prev_roas) / NULLIF(prev_roas, 0) * 100, 1)               AS roas_wow_pct,
  ROUND((conversions - prev_conversions) / NULLIF(prev_conversions, 0) * 100, 1) AS conv_wow_pct

FROM weekly_with_wow
ORDER BY week_start DESC, spend DESC;
