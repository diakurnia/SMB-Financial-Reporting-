# DataFlow — Platform Gotchas & Common Mistakes

## 1. Attribution Window Mismatch

**Problem:** Meta, Google, and TikTok each use different default attribution windows.
- Meta Ads: 7-day click + 1-day view
- Google Ads: 30-day click
- TikTok Ads: 7-day click only

**Impact:** Comparing ROAS across platforms without aligning attribution windows
overstates Meta performance (view-through conversions) and understates TikTok.

**Fix:** When doing cross-platform ROAS comparison, note the attribution window in the report.
Use `blended_roas` from `paid_ads_unified` for high-level comparison only.

---

## 2. Timezone Inconsistency

**Problem:** Each platform defaults to a different timezone:
- Meta Ads: Ad account timezone (set per account)
- Google Ads: Ad account timezone
- TikTok Ads: UTC by default
- Shopify: Store timezone
- Google Analytics: Property timezone

**Impact:** Daily data for the same "day" can differ by up to 24 hours across platforms.
A Monday spike on one platform may appear as Sunday on another.

**Fix in BigQuery:**
```sql
-- Normalize to client's local timezone
DATETIME(date, 'America/New_York') AS date_local
```

**Rule:** Always document timezone in dashboard descriptions. Use weekly aggregation
(not daily) when comparing across platforms to minimize timezone mismatch impact.

---

## 3. Shopify Sessions ≠ Google Analytics Sessions

**Problem:** Shopify reports sessions from its own tracking; GA4 has separate tracking.
Numbers will never match exactly (typically 10–20% discrepancy).

**Impact:** Conversion rate calculated from Shopify data ≠ conversion rate from GA data.

**Fix:** Always state the source when reporting conversion rate:
- "Shopify conversion rate: 2.8%" (orders / shopify_sessions)
- "GA4 conversion rate: X%" (purchases / ga_sessions)
Never blend the two in the same calculation.

---

## 4. TikTok Ads: Video Views ≠ Engaged Users

**Problem:** TikTok counts a "video view" after just 2 seconds of playback. This inflates
view counts significantly compared to meaningful engagement.

**Fix:** Use `clicks` and `conversions` for performance analysis.
Use `video_views` only for awareness/reach reporting with an explicit caveat.

---

## 5. Meta Ads: Campaign Name Inconsistency

**Problem:** Different clients name campaigns differently. Some use:
- `Brand_Retargeting_2024`
- `RT - Brand - Jan24`
- `[RET] Brand Campaign`

**Impact:** Campaign type analysis breaks if relying on name string parsing.

**Fix:** DataFlow dummy data uses standardized format: `{client_id}_{Type}`
e.g. `C001_Retargeting`. In production, enforce a naming convention OR use
the campaign objective/type field from the API (not the name string).

---

## 6. Instagram Organic: Reach vs Impressions

**Problem:** Beginners often confuse reach and impressions.
- **Reach** = unique accounts who saw the post (use as engagement rate denominator)
- **Impressions** = total times the post was shown (includes repeat views)

**Fix:** Engagement rate MUST use reach as the denominator, not impressions.
`(likes + comments + shares + saves) / reach * 100` ✓
`(likes + comments + shares + saves) / impressions * 100` ✗ (always lower, misleading)

---

## 7. BigQuery: Avoid SELECT * on Large Tables

**Problem:** `paid_ads_unified` can grow to millions of rows across all clients.
`SELECT *` without a partition filter scans the entire table — expensive and slow.

**Fix:** Always filter on `date` (partition key) and `client_id`:
```sql
-- Good: uses partition pruning
WHERE date >= DATE_SUB(CURRENT_DATE(), INTERVAL 30 DAY)
  AND client_id = 'C001'

-- Bad: full table scan
WHERE client_id = 'C001'
```

---

## 8. Google Ads: Search vs Display vs Shopping ROAS

**Problem:** Mixing campaign types in ROAS calculations distorts results.
- Search: high intent, high ROAS
- Display: low intent, low ROAS
- Shopping: mid intent, mid ROAS

**Fix:** Always segment ROAS by `campaign_type` when diagnosing Google Ads performance.
Blended Google ROAS is only meaningful for budget-level decisions.

---

## 9. Data Freshness Lag

**Problem:** Marketing APIs have inherent data delays:
- Meta Ads: up to 48–72 hours for final conversion data
- Google Ads: up to 24 hours
- TikTok Ads: up to 24 hours
- Shopify: near real-time
- GA4: 24–48 hours for standard reports

**Fix:** Always show a "Data as of: {last_updated}" timestamp in dashboards.
For weekly reports, use data that is at least 3 days old to ensure completeness.
Add a "Preliminary — subject to change" warning label on the last 2 days of data.

---

## 10. Portfolio Note

This skill is built for a **portfolio project** using dummy data.
All client names, spend figures, and metrics are simulated.
In a production DataFlow environment, additional considerations would include:
- OAuth token management per client per platform
- API rate limiting and retry logic for data ingestion
- Data deletion compliance (GDPR/CCPA) when a client churns
- Incremental loading vs full refresh strategy per platform
