# DataFlow Live Dashboard Project

## Context
Marketing analytics platform for small businesses.
Stack: BigQuery → dbt Core → GitHub Actions → Streamlit → Community Cloud

## Data Schema
- meta_ads: client_id, campaign_type, spend, impressions, clicks, conversions, roas
- google_ads: same structure, Search/Display/Shopping campaign types
- tiktok_ads: same + video_views column
- instagram_organic: post_type, reach, engagement_rate_pct, saves
- shopify: revenue, orders, aov, conversion_rate_pct
- google_analytics: channel, sessions, bounce_rate_pct

## Key Rules
- ROAS always = SUM(conversion_value) / SUM(spend) — never AVG(roas)
- Always LEFT JOIN when combining Shopify with paid ads (only 3 of 5 clients have Shopify)
- Filter by date partition in every query
- client_id values: C001–C005