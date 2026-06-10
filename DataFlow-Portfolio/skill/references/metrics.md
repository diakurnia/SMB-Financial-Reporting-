# DataFlow — KPI Definitions & Formulas

## Paid Advertising Metrics

### ROAS (Return on Ad Spend)
- **Definition:** Revenue generated per dollar spent on ads
- **Formula:** `conversion_value / spend`
- **Benchmark:** >2x good, >4x excellent for e-commerce
- **Source tables:** `meta_ads`, `google_ads`, `tiktok_ads`, `paid_ads_unified`
- **Caveat:** Each platform uses different attribution windows. Meta default = 7-day click + 1-day view. Google = 30-day click. TikTok = 7-day click. Always align attribution windows when comparing platforms.

### CPA (Cost Per Acquisition)
- **Definition:** Average cost to acquire one conversion
- **Formula:** `spend / conversions`
- **Source tables:** `meta_ads`, `google_ads`, `tiktok_ads`
- **Caveat:** "Conversion" definition varies per campaign — can be purchase, lead, or add-to-cart. Confirm campaign objective before reporting.

### CTR (Click-Through Rate)
- **Definition:** Percentage of impressions that resulted in a click
- **Formula:** `clicks / impressions * 100`
- **Benchmark:** Meta 1–3%, Google Search 3–6%, TikTok 0.5–1.5%
- **Caveat:** TikTok CTR is naturally lower due to video-first format. Never compare CTR across platforms directly.

### CPM (Cost Per Mille)
- **Definition:** Cost per 1,000 impressions
- **Formula:** `spend / impressions * 1000`
- **Use case:** Comparing brand awareness efficiency across platforms

### Blended ROAS
- **Definition:** ROAS calculated across ALL paid platforms combined
- **Formula:** `SUM(conversion_value) / SUM(spend)` across Meta + Google + TikTok
- **Use case:** Client-level executive summary. More meaningful than per-platform ROAS for budget allocation decisions.

---

## E-commerce Metrics (Shopify)

### AOV (Average Order Value)
- **Definition:** Average revenue per order
- **Formula:** `revenue / orders`
- **Source table:** `shopify`
- **Benchmark:** Varies by industry. Fashion $25–40, F&B $8–15, Beauty $20–35.

### Conversion Rate
- **Definition:** Percentage of sessions that resulted in a purchase
- **Formula:** `orders / sessions * 100`
- **Source table:** `shopify`
- **Benchmark:** 1–4% for e-commerce. Above 3% is strong.
- **Caveat:** Shopify sessions ≠ GA sessions. Shopify counts store sessions only; GA may include blog/landing page traffic.

### Repeat Customer Rate
- **Definition:** Percentage of orders from returning customers
- **Formula:** `returning_customers / orders * 100`
- **Source table:** `shopify`
- **Use case:** Indicator of loyalty and LTV potential.

---

## Social Media Organic Metrics (Instagram)

### Engagement Rate
- **Definition:** Total interactions as a percentage of reach
- **Formula:** `(likes + comments + shares + saves) / reach * 100`
- **Source table:** `instagram_organic`
- **Benchmark:** 1–3% average, >5% excellent, >7% viral
- **Note:** DataFlow dummy data shows 7.45% avg — above benchmark, realistic for niche/engaged audiences.

### Best Post Type by Engagement (DataFlow data)
| Post Type | Avg Engagement Rate |
|---|---|
| Reel | 7.56% |
| Static | 7.45% |
| Carousel | 7.43% |
| Story | 7.35% |

---

## Traffic Metrics (Google Analytics)

### Session Quality Score (custom)
- **Definition:** Composite score combining bounce rate, session duration, and pages/session
- **Formula:** `(1 - bounce_rate/100) * (avg_session_duration_sec/300) * 100`
- **Use case:** Compare traffic quality across channels without needing conversion data

### Channel Mix Benchmark
Healthy distribution targets:
| Channel | Healthy Range |
|---|---|
| Organic Search | 25–40% |
| Paid Search | 15–30% |
| Social | 15–25% |
| Direct | 10–20% |
| Email | 5–10% |
| Referral | 3–8% |

---

## Weekly Reporting KPI Set

For a standard weekly client report, always include:

**Paid Performance:**
- Total spend vs prior week (% change)
- Blended ROAS vs prior week
- Platform with best/worst ROAS this week
- Top performing campaign

**E-commerce (if Shopify connected):**
- Revenue vs prior week
- Orders vs prior week
- AOV vs prior week
- Conversion rate vs prior week

**Organic Social:**
- Best performing post this week (by engagement rate)
- Follower growth

**Traffic:**
- Total sessions vs prior week
- Top traffic channel
