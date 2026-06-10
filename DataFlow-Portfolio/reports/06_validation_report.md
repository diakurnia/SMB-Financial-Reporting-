# DataFlow — Validation Report
**Analysis Reviewed:** Full DataFlow Marketing Analytics (Jan–Jun 2024)
**Validated by:** `/data:validate-data` skill
**Date:** 2024-07-01
**Analyst:** DataFlow Portfolio Project

---

## Overall Assessment: ✅ Share with Noted Caveats

The analysis is methodologically sound, key calculations are verified, and data quality is clean. Two important caveats must be communicated to stakeholders before sharing.

---

## Methodology Review

**Question framing:** All five analyses (weekly performance, attribution, scorecard, campaign deep-dive, seasonality) are correctly scoped to the available 6-month dataset. Questions are answerable from the data without over-extrapolating.

**Data selection:** The right tables are used for each analysis. Paid ads analyses use `paid_ads_unified` (correct union of Meta + Google + TikTok). Shopify analyses correctly restrict to the 3 clients with e-commerce data.

**Metric definitions:** All metrics match documented definitions in `references/metrics.md`. ROAS is consistently calculated as `SUM(conversion_value) / SUM(spend)` — the weighted form, not an average of averages.

**Time period:** All tables cover Jan 1 – Jun 30, 2024 (182 days complete). No partial months.

---

## Issues Found

### 1. [HIGH] Average of Averages Trap in Row-Level ROAS
**Issue:** If row-level `roas` column is averaged naively (e.g., `AVG(roas)` in SQL or `.mean()` in pandas), the result is severely distorted.

| Method | Result |
|---|---|
| `AVG(roas)` on raw rows | **+8,298×** overstatement |
| `SUM(conversion_value) / SUM(spend)` | **1.89×** — correct |

**Root cause:** Rows with very small spend but non-zero conversion_value produce extreme ROAS values (e.g., $0.01 spend → $5.00 value = 500× ROAS).

**Fix applied:** All reported ROAS figures use the weighted formula. SQL queries use `SUM(conversion_value) / NULLIF(SUM(spend), 0)`. The raw `roas` column should **never** be used with `AVG()`.

**Recommendation:** Remove or rename the pre-computed `roas` column from the raw tables in production to prevent accidental misuse.

---

### 2. [MEDIUM] Instagram Date Gaps — Not a Daily Table
**Issue:** `instagram_organic` has 78 date gaps (days with no posts). This is expected behavior (not all days have posts), but analysts must not treat this as a daily coverage table.

**Impact:** JOINing Instagram data with other daily tables using `date` as key will drop rows for non-posting days.

**Fix:** Always use a `LEFT JOIN` with Instagram data, or aggregate to weekly/monthly before joining.

---

### 3. [MEDIUM] Platform Coverage Asymmetry
**Issue:** Not all clients use all platforms:
- Google Ads: C001–C004 only (missing C005 — Herbal Beauty Co.)
- TikTok Ads: C001, C003, C005 only (missing C002, C004)
- Shopify: C001, C002, C005 only (missing C003, C004)

**Impact:** Cross-client blended metrics underrepresent some clients. Any query using `INNER JOIN` across platforms will silently exclude clients.

**Fix applied:** All multi-table queries use `LEFT JOIN`. Dashboard notes platform coverage per client in the scorecard.

---

### 4. [LOW] TikTok CTR Above Benchmark
**Issue:** TikTok blended CTR = 1.75%, slightly above the typical benchmark of 0.5–1.5%.

**Likely cause:** Dummy data generation used a slightly elevated click-rate parameter. In production TikTok data, CTR tends to be lower due to the video-first, scroll-based format.

**Impact on conclusions:** Minor. Does not affect ROAS or spend analysis.

---

## Calculation Spot-Checks

| Metric | Reported | Recalculated | Status |
|---|---|---|---|
| Blended ROAS (all platforms) | 1.89× | 1.89× | ✅ Match |
| Total Ad Spend | $622,834.91 | $622,834.91 | ✅ Match |
| IG Engagement Rate formula | Uses reach | Verified (max diff: 0.0005%) | ✅ Correct |
| Shopify CVR formula | Uses sessions | Verified (max diff: 0.0005%) | ✅ Correct |
| Paid unified row count | 6,552 | 6,552 (meta 2,730 + google 2,184 + tiktok 1,638) | ✅ Match |
| Duplicate PKs in unified | 0 | 0 | ✅ No join explosion |
| Meta CTR | 2.63% | In benchmark range (1–3%) | ✅ Reasonable |
| Google CTR | 3.56% | In benchmark range (3–6%) | ✅ Reasonable |
| Shopify CVR | 2.55% | In benchmark range (1–4%) | ✅ Reasonable |

---

## Visualization Review

**Bar charts:** All bar charts start at appropriate baselines (y-axis min set to a value close to the data range, not always zero — this is acceptable for ROAS charts where 0 is not a meaningful comparison point, but is noted).

**ROAS trend chart:** Y-axis starts at 1.4×, not 0. This is intentional to show variance, but should be labeled clearly to avoid misleading stakeholders into thinking performance is near zero.

**TikTok color:** TikTok uses purple (#a78bfa) which is distinguishable from Meta blue and Google green. Accessible for color-blind users when combined with shape/label encoding.

**Platform ROAS chart:** Horizontal bar chart clearly shows magnitude differences. Google 3.63× vs TikTok 1.06× — the visual gap is proportional to the data.

---

## Suggested Improvements

1. **Add confidence intervals to ROAS trends.** Given daily variance, a shaded ±1 SD band around the weekly ROAS line would help stakeholders understand natural fluctuation vs. meaningful change.

2. **Include a "last 7 days" KPI comparison.** The current dashboard shows 6-month totals. Adding a current-week vs. prior-week delta on KPI cards would make it more actionable for operational use.

3. **Add a "missing platform" indicator in the scorecard.** Currently, C005 (Herbal Beauty) has no Google Ads data, but this isn't visually obvious in the client scorecard. An icon indicating which platforms each client uses would improve interpretability.

4. **Attribution caveat on cross-platform analysis.** Query 07 (Traffic Channel Funnel) uses proportional session-based attribution, not true UTM-level attribution. This limitation should be stated in any stakeholder presentation of that analysis.

5. **Normalize spend to per-day for fair monthly comparison.** Months have different numbers of days (Jan=31, Feb=29 in 2024). Monthly spend comparisons should use `spend / days_in_month` for a fair rate comparison.

---

## Required Caveats for Stakeholders

- **Weighted ROAS only:** Never use `AVG(roas)` from raw row data. All reported ROAS figures use `SUM(conversion_value) / SUM(spend)`.
- **Platform coverage:** Google Ads excludes C005; TikTok Ads excludes C002 and C004. Cross-platform comparisons are not apples-to-apples across all clients.
- **Attribution model:** Conversion values are based on each platform's own attribution (Meta 7-day click+1-day view, Google 30-day, TikTok 7-day). Direct cross-platform ROAS comparison requires attribution window alignment.
- **Instagram not daily:** The Instagram table is event-based (per post), not daily. Date-based joins with this table must use LEFT JOIN.
- **Dummy data:** All figures are simulated. Trends, seasonality, and magnitudes are realistic but not from a real business.
