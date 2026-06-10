-- ============================================================
-- DataFlow | Query 07: Traffic Channel Funnel
-- Description : Maps the full funnel from GA traffic channels
--               down to Shopify orders and revenue. Identifies
--               which channels drive high-quality traffic that
--               actually converts to purchases.
-- Dialect     : BigQuery
-- Granularity : Monthly per client per channel
-- Note        : GA sessions ≠ Shopify sessions (different
--               tracking). Shopify CVR applied proportionally
--               to estimate channel-level conversions.
--               See gotchas.md #3.
-- ============================================================

DECLARE @client_id STRING DEFAULT 'ALL';
DECLARE @months    INT64  DEFAULT 6;

-- ── Step 1: GA monthly traffic per channel ───────────────────
WITH ga_monthly AS (
  SELECT
    DATE_TRUNC(date, MONTH)           AS month,
    client_id,
    client_name,
    channel,
    SUM(sessions)                     AS sessions,
    SUM(users)                        AS users,
    SUM(new_users)                    AS new_users,
    ROUND(AVG(bounce_rate_pct), 1)    AS avg_bounce_rate,
    ROUND(
      AVG(avg_session_duration_sec) / 60, 1
    )                                 AS avg_session_min,

    -- Session quality score (custom composite)
    -- Factors: low bounce, long duration, returning users
    ROUND(
      (1 - AVG(bounce_rate_pct) / 100)
      * (AVG(avg_session_duration_sec) / 300)  -- normalized to 5-min benchmark
      * 100, 1
    )                                 AS session_quality_score
  FROM `dataflow.raw.google_analytics`
  WHERE
    date >= DATE_TRUNC(
      DATE_SUB(CURRENT_DATE(), INTERVAL @months MONTH), MONTH
    )
    AND (@client_id = 'ALL' OR client_id = @client_id)
  GROUP BY 1, 2, 3, 4
),

-- ── Step 2: Total GA sessions per client per month ───────────
ga_client_totals AS (
  SELECT
    month,
    client_id,
    SUM(sessions)                     AS total_sessions
  FROM ga_monthly
  GROUP BY 1, 2
),

-- ── Step 3: Shopify monthly actuals ──────────────────────────
shopify_monthly AS (
  SELECT
    DATE_TRUNC(date, MONTH)           AS month,
    client_id,
    SUM(sessions)                     AS shopify_sessions,
    SUM(orders)                       AS orders,
    SUM(revenue)                      AS revenue,
    ROUND(AVG(aov), 2)                AS avg_order_value,
    ROUND(AVG(conversion_rate_pct), 2) AS shopify_cvr
  FROM `dataflow.raw.shopify`
  WHERE
    date >= DATE_TRUNC(
      DATE_SUB(CURRENT_DATE(), INTERVAL @months MONTH), MONTH
    )
    AND (@client_id = 'ALL' OR client_id = @client_id)
  GROUP BY 1, 2
),

-- ── Step 4: Paid ad spend per channel (for Paid Search cost) ─
paid_search_monthly AS (
  SELECT
    DATE_TRUNC(date, MONTH)           AS month,
    client_id,
    SUM(spend)                        AS paid_search_spend
  FROM `dataflow.raw.google_ads`
  WHERE
    date >= DATE_TRUNC(
      DATE_SUB(CURRENT_DATE(), INTERVAL @months MONTH), MONTH
    )
    AND (@client_id = 'ALL' OR client_id = @client_id)
    AND campaign_type = 'Search'
  GROUP BY 1, 2
),

-- ── Step 5: Funnel estimation per channel ────────────────────
-- NOTE: We proportionally attribute Shopify orders to GA channels
-- based on session share. This is an estimation — direct attribution
-- requires UTM tracking at the order level.
funnel AS (
  SELECT
    gm.month,
    gm.client_id,
    gm.client_name,
    gm.channel,
    gm.sessions,
    gm.users,
    gm.new_users,
    gm.avg_bounce_rate,
    gm.avg_session_min,
    gm.session_quality_score,

    -- Channel session share
    ROUND(gm.sessions / NULLIF(ct.total_sessions, 0) * 100, 1)
                                                              AS session_share_pct,

    -- Estimated orders (proportional attribution)
    ROUND(
      sm.orders * (gm.sessions / NULLIF(ct.total_sessions, 0)), 0
    )                                                         AS est_orders,

    -- Estimated revenue (proportional attribution)
    ROUND(
      sm.revenue * (gm.sessions / NULLIF(ct.total_sessions, 0)), 2
    )                                                         AS est_revenue,

    -- Shopify actuals for context
    sm.shopify_cvr,
    sm.avg_order_value,

    -- Cost per session (Paid Search only)
    CASE
      WHEN gm.channel = 'Paid Search'
        THEN ROUND(ps.paid_search_spend / NULLIF(gm.sessions, 0), 3)
      ELSE NULL
    END                                                       AS cost_per_session

  FROM ga_monthly gm
  JOIN ga_client_totals ct
    ON gm.month = ct.month AND gm.client_id = ct.client_id
  LEFT JOIN shopify_monthly sm
    ON gm.month = sm.month AND gm.client_id = sm.client_id
  LEFT JOIN paid_search_monthly ps
    ON gm.month = ps.month AND gm.client_id = ps.client_id
)

-- ── Final output ─────────────────────────────────────────────
SELECT
  month,
  client_id,
  client_name,
  channel,

  -- Top-of-funnel
  sessions,
  users,
  new_users,
  session_share_pct,

  -- Engagement quality
  avg_bounce_rate,
  avg_session_min,
  session_quality_score,

  -- Estimated conversion (proportional)
  est_orders,
  est_revenue,

  -- Efficiency
  cost_per_session,
  ROUND(
    est_revenue / NULLIF(cost_per_session * sessions, 0), 2
  )                                                           AS est_channel_roas
  -- est_channel_roas only meaningful for paid channels

FROM funnel
ORDER BY client_id, month DESC, sessions DESC;
