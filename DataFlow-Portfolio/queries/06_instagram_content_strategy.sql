-- ============================================================
-- DataFlow | Query 06: Instagram Content Strategy
-- Description : Analyzes organic Instagram performance by post
--               type, posting frequency, and engagement trends.
--               Surfaces the optimal content mix per client.
-- Dialect     : BigQuery
-- Granularity : Monthly per client per post type
-- ============================================================

DECLARE @client_id STRING DEFAULT 'ALL';
DECLARE @months    INT64  DEFAULT 6;

-- ── Step 1: Post-level enrichment ────────────────────────────
WITH posts_enriched AS (
  SELECT
    date,
    DATE_TRUNC(date, MONTH)           AS month,
    FORMAT_DATE('%A', date)           AS day_name,
    EXTRACT(DAYOFWEEK FROM date)      AS day_num,
    client_id,
    client_name,
    post_type,
    reach,
    impressions,
    likes,
    comments,
    shares,
    saves,
    profile_visits,
    engagement_rate_pct,
    followers_at_post,

    -- Virality score: shares + saves weighted (passive signal = high intent)
    ROUND((saves * 2 + shares * 1.5 + comments * 1 + likes * 0.5) / NULLIF(reach, 0) * 100, 3)
                                      AS virality_score
  FROM `dataflow.raw.instagram_organic`
  WHERE
    date >= DATE_TRUNC(
      DATE_SUB(CURRENT_DATE(), INTERVAL @months MONTH), MONTH
    )
    AND (@client_id = 'ALL' OR client_id = @client_id)
),

-- ── Step 2: Monthly summary by client + post type ────────────
monthly_by_type AS (
  SELECT
    month,
    client_id,
    client_name,
    post_type,
    COUNT(*)                                                  AS post_count,
    ROUND(AVG(reach), 0)                                      AS avg_reach,
    ROUND(AVG(impressions), 0)                                AS avg_impressions,
    ROUND(AVG(engagement_rate_pct), 2)                        AS avg_engagement_rate,
    ROUND(AVG(virality_score), 3)                             AS avg_virality_score,
    SUM(saves)                                                AS total_saves,
    SUM(profile_visits)                                       AS total_profile_visits,
    ROUND(AVG(followers_at_post), 0)                          AS avg_followers
  FROM posts_enriched
  GROUP BY 1, 2, 3, 4
),

-- ── Step 3: Best posting day per client ──────────────────────
best_day AS (
  SELECT
    client_id,
    day_name,
    day_num,
    ROUND(AVG(engagement_rate_pct), 2)                        AS avg_engagement,
    ROW_NUMBER() OVER (
      PARTITION BY client_id ORDER BY AVG(engagement_rate_pct) DESC
    )                                                         AS day_rank
  FROM posts_enriched
  GROUP BY 1, 2, 3
),

-- ── Step 4: Posting frequency per client per month ───────────
posting_frequency AS (
  SELECT
    month,
    client_id,
    COUNT(*)                                                  AS total_posts,
    COUNT(DISTINCT post_type)                                 AS post_types_used,
    ROUND(COUNT(*) / 4.3, 1)                                  AS posts_per_week
  FROM posts_enriched
  GROUP BY 1, 2
),

-- ── Step 5: Engagement trend (MoM) per client per type ───────
engagement_trend AS (
  SELECT
    month,
    client_id,
    post_type,
    avg_engagement_rate,
    LAG(avg_engagement_rate) OVER (
      PARTITION BY client_id, post_type ORDER BY month
    )                                                         AS prev_engagement_rate
  FROM monthly_by_type
)

-- ── Final output ─────────────────────────────────────────────
SELECT
  mbt.month,
  mbt.client_id,
  mbt.client_name,
  mbt.post_type,

  -- Volume & reach
  mbt.post_count,
  mbt.avg_reach,
  mbt.avg_impressions,

  -- Engagement quality
  mbt.avg_engagement_rate,
  mbt.avg_virality_score,
  mbt.total_saves,
  mbt.total_profile_visits,

  -- MoM engagement change
  ROUND(
    (et.avg_engagement_rate - et.prev_engagement_rate)
    / NULLIF(et.prev_engagement_rate, 0) * 100, 1
  )                                                           AS engagement_mom_pct,

  -- Posting frequency context
  pf.total_posts,
  pf.posts_per_week,

  -- Best day to post (for reference)
  bd.day_name                                                 AS best_posting_day,
  bd.avg_engagement                                           AS best_day_avg_engagement

FROM monthly_by_type mbt
JOIN engagement_trend et
  ON mbt.month = et.month
  AND mbt.client_id = et.client_id
  AND mbt.post_type = et.post_type
JOIN posting_frequency pf
  ON mbt.month = pf.month
  AND mbt.client_id = pf.client_id
LEFT JOIN best_day bd
  ON mbt.client_id = bd.client_id
  AND bd.day_rank = 1

ORDER BY mbt.client_id, mbt.month DESC, mbt.avg_engagement_rate DESC;
