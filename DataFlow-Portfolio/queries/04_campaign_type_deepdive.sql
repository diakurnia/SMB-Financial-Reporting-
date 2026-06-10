-- ============================================================
-- DataFlow | Query 04: Campaign Type Deep-Dive
-- Description : Compares Brand vs Retargeting vs Prospecting
--               performance on Meta Ads. Identifies the most
--               efficient campaign type per client and tracks
--               budget allocation vs ROAS contribution.
-- Dialect     : BigQuery
-- Granularity : Monthly per client per campaign type
-- ============================================================

DECLARE @client_id STRING DEFAULT 'ALL'; -- Set to specific client ID or 'ALL'
DECLARE @months    INT64  DEFAULT 6;

-- ── Step 1: Monthly aggregation by client + campaign type ────
WITH monthly_by_type AS (
  SELECT
    DATE_TRUNC(date, MONTH)           AS month,
    client_id,
    client_name,
    campaign_type,
    SUM(spend)                        AS spend,
    SUM(impressions)                  AS impressions,
    SUM(clicks)                       AS clicks,
    SUM(conversions)                  AS conversions,
    SUM(conversion_value)             AS conversion_value
  FROM `dataflow.raw.meta_ads`
  WHERE
    date >= DATE_TRUNC(
      DATE_SUB(CURRENT_DATE(), INTERVAL @months MONTH), MONTH
    )
    -- Filter by client if specified; otherwise include all
    AND (@client_id = 'ALL' OR client_id = @client_id)
  GROUP BY 1, 2, 3, 4
),

-- ── Step 2: Compute derived metrics per type ─────────────────
type_metrics AS (
  SELECT
    month,
    client_id,
    client_name,
    campaign_type,
    spend,
    impressions,
    clicks,
    conversions,
    conversion_value,

    ROUND(clicks / NULLIF(impressions, 0) * 100, 2)           AS ctr_pct,
    ROUND(spend / NULLIF(clicks, 0), 2)                       AS cpc,
    ROUND(spend / NULLIF(conversions, 0), 2)                  AS cpa,
    ROUND(conversion_value / NULLIF(spend, 0), 2)             AS roas,
    ROUND(conversions / NULLIF(clicks, 0) * 100, 2)           AS cvr_pct
  FROM monthly_by_type
),

-- ── Step 3: Total spend per client per month (for share %) ───
client_monthly_totals AS (
  SELECT
    month,
    client_id,
    SUM(spend)            AS total_spend,
    SUM(conversion_value) AS total_conv_value
  FROM monthly_by_type
  GROUP BY 1, 2
)

-- ── Final: Add spend share and revenue contribution ──────────
SELECT
  tm.month,
  tm.client_id,
  tm.client_name,
  tm.campaign_type,

  -- Volume
  ROUND(tm.spend, 2)                                          AS spend,
  tm.impressions,
  tm.clicks,
  tm.conversions,
  ROUND(tm.conversion_value, 2)                               AS conversion_value,

  -- Efficiency
  tm.ctr_pct,
  tm.cpc,
  tm.cpa,
  tm.roas,
  tm.cvr_pct,

  -- Budget allocation
  ROUND(tm.spend / NULLIF(ct.total_spend, 0) * 100, 1)       AS spend_share_pct,

  -- Revenue contribution
  ROUND(
    tm.conversion_value / NULLIF(ct.total_conv_value, 0) * 100, 1
  )                                                           AS revenue_share_pct,

  -- Efficiency gap: is this type punching above or below its spend share?
  ROUND(
    (tm.conversion_value / NULLIF(ct.total_conv_value, 0))
    - (tm.spend / NULLIF(ct.total_spend, 0)), 3
  )                                                           AS efficiency_gap
  -- Positive = type generates more revenue than its spend share (over-indexed)
  -- Negative = type generates less revenue than its spend share (under-indexed)

FROM type_metrics tm
JOIN client_monthly_totals ct
  ON tm.month = ct.month
  AND tm.client_id = ct.client_id

ORDER BY tm.client_id, tm.month DESC, tm.spend DESC;
