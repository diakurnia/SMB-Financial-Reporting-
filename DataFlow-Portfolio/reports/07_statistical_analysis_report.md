# DataFlow — Statistical Analysis Report
**Analysis Scope:** Full DataFlow Marketing Analytics (Jan–Jun 2024, 5 clients, 6 platforms)
**Methods Applied:** Descriptive stats, regression, hypothesis testing, correlation, outlier detection, ANOVA, effect size
**Skill:** `/data:statistical-analysis`
**Date:** 2024-07-01

---

## A. Descriptive Statistics — Key Metrics

### Paid Advertising — Daily Weighted ROAS

All ROAS figures below are computed as `SUM(conversion_value) / SUM(spend)` per day — the correct weighted form.

| Platform | n | Mean | Median | Std Dev | Skew | p5 | p95 | Max |
|---|---|---|---|---|---|---|---|---|
| Meta Ads | 182 days | 1.33× | 1.31× | 0.23 | 0.31 | 0.97× | 1.72× | 1.94× |
| Google Ads | 182 days | 3.63× | 3.54× | 0.68 | 0.45 | 2.60× | 4.91× | 5.44× |
| TikTok Ads | 182 days | 1.06× | 1.06× | 0.25 | 0.37 | 0.69× | 1.49× | 1.89× |

**Key observations:**
- All three ROAS distributions are slightly right-skewed (positive skew), meaning occasional high-performance days pull the mean up slightly. The mean and median are close, so the mean is a reliable central tendency measure here.
- Google Ads shows the highest variance (std=0.68), indicating more day-to-day ROAS fluctuation than Meta or TikTok.
- TikTok's p5 of 0.69× means 5% of days return less than $0.69 per $1 spent — below breakeven for most businesses.

### E-commerce — Shopify

| Metric | n | Mean | Median | Std Dev | Skew | p5 | p95 |
|---|---|---|---|---|---|---|---|
| Daily Revenue ($) | 182 | $1,288 | $1,274 | $218 | 0.44 | $975 | $1,714 |
| Conversion Rate (%) | 546 | 2.77% | 2.78% | 0.73 | ~0.00 | 1.67% | 3.88% |

**Key observations:**
- Daily revenue distribution is nearly symmetric (skew=0.44) — no extreme spike days. Revenue is stable and predictable.
- Conversion rate is normally distributed (skew≈0), centered at 2.77% — well within the healthy 1–4% e-commerce range.

### Social — Instagram Organic

| Metric | n | Mean | Median | Std Dev | Skew | p5 | p95 | Max |
|---|---|---|---|---|---|---|---|---|
| Engagement Rate (%) | 520 | 7.45% | 7.50% | 2.00 | ~0.00 | 4.25% | 10.58% | 11.61% |

**Key observations:**
- Engagement rate is symmetrically distributed around a high mean of 7.45% — significantly above industry benchmark of 1–3%. Even the p5 (4.25%) is above average industry performance.
- The 2% standard deviation means most posts land between 5.45% and 9.45% engagement — consistent quality across content.

---

## B. Trend Analysis — Linear Regression (Monthly)

All trends computed via OLS linear regression on 6 monthly data points.

| Metric | Slope (per month) | R² | p-value | Direction | Significance |
|---|---|---|---|---|---|
| Meta Ads Spend | +$1,688.63 | 0.848 | 0.0091 | ↑ Upward | ✅ Significant |
| Google Ads Spend | +$670.11 | 0.661 | 0.0490 | ↑ Upward | ✅ Significant |
| TikTok Ads Spend | +$1,375.92 | 0.860 | 0.0077 | ↑ Upward | ✅ Significant |
| Shopify Revenue | +$1,264.11 | 0.796 | 0.0168 | ↑ Upward | ✅ Significant |
| Shopify Orders | +91.26 orders | 0.678 | 0.0440 | ↑ Upward | ✅ Significant |

**Key findings:**
- All five metrics show statistically significant upward trends (p < 0.05) over the 6-month period.
- TikTok Ads spend growth (R²=0.860) is the most consistent linear trend — highly predictable monthly increases.
- Meta Ads spend growth is the largest in absolute terms (+$1,688/mo), confirming it as the primary budget driver.
- Shopify revenue growth closely tracks ad spend growth (R²=0.796), supporting the attribution hypothesis that paid ads are driving e-commerce growth.

**Caution:** With only 6 data points, regression R² values are less reliable. Trends should be treated as directional indicators, not precise forecasts.

---

## C. Hypothesis Testing

### H1: Retargeting ROAS > Brand ROAS (Meta Ads)
**Null hypothesis:** Retargeting and Brand campaigns have equal ROAS

| | Retargeting | Brand |
|---|---|---|
| Mean daily ROAS | 1.359× | 1.317× |
| Difference | +0.042× | |
| t-statistic | 1.044 | |
| p-value | 0.1487 | |
| **Result** | **⚠️ Fail to reject H0** | |

**Interpretation:** While Retargeting averages slightly higher ROAS (1.36× vs 1.32×), the difference is **not statistically significant** (p=0.149). The 0.042× gap is within normal day-to-day variance. This challenges the common assumption that Retargeting always outperforms Brand on ROAS for these clients.

**Recommendation:** Do not make budget allocation decisions based solely on campaign type ROAS for this dataset. Consider longer measurement windows or funnel-level analysis.

---

### H2: Reel Engagement > Story Engagement (Instagram)
**Null hypothesis:** Reel and Story have equal engagement rates

| | Reel | Story |
|---|---|---|
| Mean engagement | 7.56% | 7.35% |
| Difference | +0.21% | |
| t-statistic | 0.870 | |
| p-value | 0.1925 | |
| **Result** | **⚠️ Fail to reject H0** | |

**Interpretation:** The 0.21% difference in engagement between Reel and Story is **not statistically significant** (p=0.193). In practice, both formats perform similarly for this client set. Content quality appears to matter more than format choice.

**Recommendation:** Do not advise clients to shift entirely to Reels based on raw engagement averages alone. Test both formats with controlled content quality and measure over a longer period.

---

### H3: Weekday ROAS > Weekend ROAS (All Platforms)
**Null hypothesis:** Weekday and weekend ROAS are equal

| | Weekday | Weekend |
|---|---|---|
| Mean daily ROAS | 1.947× | 1.744× |
| Difference | +0.203× | |
| t-statistic | 5.434 | |
| p-value | < 0.0001 | |
| **Result** | **✅ Reject H0 — Weekdays significantly higher** | |

**Interpretation:** Weekday ROAS is significantly higher than weekend ROAS (p<0.0001). The 0.20× gap is consistent and reliable — not random noise. This is the most actionable statistical finding in the dataset.

**Recommendation:** Reduce weekend ad spend by 15–20% and reallocate to Thursday/Friday peak days. Estimated ROAS improvement: +0.05–0.10× on blended ROAS.

---

## D. Correlation Analysis

| Variables | r | p-value | Interpretation |
|---|---|---|---|
| Monthly Ad Spend vs Shopify Revenue | **+0.993** | 0.0001 | ✅ Very strong positive — spend drives revenue |
| Meta Daily CTR vs ROAS | **+0.420** | <0.0001 | ✅ Moderate positive — higher CTR predicts better ROAS |
| Instagram Reach vs Engagement Rate | **+0.089** | 0.0423 | ✅ Weak but significant — larger reach slightly boosts engagement |
| Shopify Monthly Revenue vs CVR | +0.489 | 0.3252 | ⚠️ Not significant — revenue growth not explained by CVR alone |

**Key findings:**

**Ad Spend → Revenue (r=0.993):** Near-perfect correlation between monthly ad spend and Shopify revenue across the 6-month period. This strongly supports the business case for paid media investment. However, correlation ≠ causation — this could also reflect external seasonality driving both metrics simultaneously.

**CTR → ROAS (r=0.420):** Moderate positive correlation on Meta — days with higher CTR tend to deliver better ROAS. This suggests that ad creative quality (which drives CTR) is a leading indicator of campaign efficiency.

**Reach ≠ Engagement dilution:** The slight positive correlation between reach and engagement rate (r=0.089) challenges the common assumption that larger audiences always dilute engagement. For these clients, broader reach slightly correlates with *higher* engagement.

---

## E. Outlier Detection (IQR × 1.5)

| Metric | High Outliers | Low Outliers | IQR | Range |
|---|---|---|---|---|
| Meta daily spend | 0 | 0 | $319.73 | [$1,169–$2,073] |
| Google daily spend | 0 | 0 | $260.38 | [$645–$1,161] |
| Shopify daily revenue | **6** | **1** | $258.20 | [$737–$1,911] |
| IG engagement rate | 0 | 0 | 3.30% | [3.57%–11.61%] |

**Key findings:**
- Paid ad spend is highly stable — no outlier days for Meta or Google. Budget pacing is consistent.
- Shopify has 6 high-revenue outlier days and 1 low-revenue day. These likely correspond to weekend spikes and one anomalous low-traffic day. Worth investigating in production for promotional campaign alignment.
- Instagram engagement has no outliers — content performance is remarkably consistent across all posts and clients.

---

## F. Day-of-Week ANOVA

**Test:** One-way ANOVA testing whether mean daily ROAS differs across 7 days of the week

| F-statistic | p-value | Result |
|---|---|---|
| 4.993 | 0.0001 | ✅ Day-of-week effect is statistically significant |

The day of the week is a statistically significant predictor of ROAS (p<0.0001). This validates the DoW optimization recommendation in the validation report — budget scheduling by day of week is a data-backed strategy, not just intuition.

---

## G. Effect Size — ROAS Platform Differences (Cohen's d)

Effect size measures how *practically meaningful* a difference is, independent of sample size.

| Comparison | Cohen's d | Magnitude |
|---|---|---|
| Google vs Meta ROAS | 4.53 | **Large** |
| Google vs TikTok ROAS | 5.01 | **Large** |
| Weekday vs Weekend ROAS | 0.90 | **Large** |

**Interpretation:**
- The Google Ads ROAS advantage over Meta (d=4.53) and TikTok (d=5.01) is not just statistically significant — it is **practically enormous**. This is a genuine, substantial performance difference that should drive budget allocation decisions.
- The weekday vs weekend ROAS gap (d=0.90) is also a large effect. The ~0.20× ROAS difference translates to real revenue at scale.

---

## Summary of Actionable Statistical Insights

| Insight | Statistical Support | Recommended Action |
|---|---|---|
| Weekday ROAS significantly higher than weekend | t-test p<0.0001, d=0.90 (Large) | Shift 15–20% weekend budget to Thu–Fri |
| Google Ads massively outperforms Meta & TikTok on ROAS | Cohen's d > 4.5 (Large) | Increase Google Ads budget allocation |
| Retargeting vs Brand ROAS difference is NOT significant | t-test p=0.149 | Don't over-optimize campaign type mix based on ROAS alone |
| Reel vs Story engagement difference is NOT significant | t-test p=0.193 | Prioritize content quality over format type |
| Ad spend and Shopify revenue are nearly perfectly correlated | r=0.993, p=0.0001 | Paid media is a strong revenue driver — justify budget increases |
| Higher CTR predicts better ROAS on Meta | r=0.420, p<0.0001 | Improve creative quality to lift both CTR and ROAS simultaneously |
| DoW effect on ROAS is statistically proven | ANOVA F=4.993, p=0.0001 | Implement dayparting/budget scheduling in all paid campaigns |
