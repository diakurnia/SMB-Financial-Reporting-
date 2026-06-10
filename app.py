import sys
from pathlib import Path
sys.path.append(str(Path(__file__).parent))

import streamlit as st
import plotly.express as px
import plotly.graph_objects as go
import pandas as pd
from utils.db import run_sql_file, run_query

# ── Page config ──────────────────────────────────────────────────────────────
st.set_page_config(
    page_title="SMB Financial Reporting Suite",
    page_icon="📊",
    layout="wide",
)

# ── Styling ───────────────────────────────────────────────────────────────────
st.markdown("""
<style>
    .metric-card {
        background: #f8f9fa;
        border-left: 4px solid #2E75B6;
        padding: 16px 20px;
        border-radius: 6px;
        margin-bottom: 8px;
    }
    .metric-label { font-size: 13px; color: #555; font-weight: 600; }
    .metric-value { font-size: 28px; font-weight: 700; color: #1E3A5F; margin-top: 4px; }
    .metric-sub   { font-size: 12px; color: #888; margin-top: 2px; }
    .section-note { font-size: 13px; color: #666; margin-bottom: 16px; }
    .stTabs [data-baseweb="tab"] { font-size: 14px; font-weight: 600; }
</style>
""", unsafe_allow_html=True)

# ── Header ────────────────────────────────────────────────────────────────────
st.title("📊 SMB Financial Reporting Suite")
st.markdown(
    "Financial reporting dashboard built on the **Northwind** dataset — "
    "simulating the kind of reports a Data & Reporting Analyst delivers "
    "to SMB clients using accounting software."
)
st.divider()


# ── Helper: KPI card ─────────────────────────────────────────────────────────
def kpi(label, value, sub=""):
    st.markdown(f"""
    <div class="metric-card">
        <div class="metric-label">{label}</div>
        <div class="metric-value">{value}</div>
        <div class="metric-sub">{sub}</div>
    </div>
    """, unsafe_allow_html=True)


# ── Load data (cached) ────────────────────────────────────────────────────────
@st.cache_data
def load_ar():       return run_sql_file("ar_aging.sql")
@st.cache_data
def load_revenue():  return run_sql_file("revenue_trend.sql")
@st.cache_data
def load_customers():return run_sql_file("customer_analysis.sql")
@st.cache_data
def load_products(): return run_sql_file("product_performance.sql")
@st.cache_data
def load_overview():
    return run_query("""
        SELECT
            COUNT(DISTINCT o.OrderID)                                        AS total_orders,
            COUNT(DISTINCT o.CustomerID)                                     AS total_customers,
            ROUND(SUM(od.UnitPrice * od.Quantity * (1-od.Discount)), 2)      AS total_revenue,
            ROUND(AVG(od.UnitPrice * od.Quantity * (1-od.Discount)), 2)      AS avg_order_value,
            SUM(CASE WHEN o.ShippedDate IS NULL THEN 1 ELSE 0 END)           AS outstanding_invoices,
            ROUND(SUM(CASE WHEN o.ShippedDate IS NULL
                THEN od.UnitPrice * od.Quantity * (1-od.Discount) ELSE 0 END), 2) AS outstanding_amount
        FROM Orders o
        JOIN "Order Details" od ON o.OrderID = od.OrderID
    """)

df_ar   = load_ar()
df_rev  = load_revenue()
df_cust = load_customers()
df_prod = load_products()
ov      = load_overview().iloc[0]


# ═══════════════════════════════════════════════════════════════════════════════
# TABS
# ═══════════════════════════════════════════════════════════════════════════════
tab1, tab2, tab3, tab4 = st.tabs([
    "📌 Overview",
    "⏳ AR Aging",
    "📈 Revenue Trend",
    "👥 Customer & Product",
])


# ── TAB 1: OVERVIEW ───────────────────────────────────────────────────────────
with tab1:
    st.subheader("Business Overview")
    st.markdown('<p class="section-note">High-level snapshot of financial health across all periods.</p>',
                unsafe_allow_html=True)

    c1, c2, c3 = st.columns(3)
    with c1:
        kpi("Total Revenue", f"${ov.total_revenue:,.0f}", "All shipped orders")
        kpi("Total Orders", f"{int(ov.total_orders):,}", "Invoices issued")
    with c2:
        kpi("Active Customers", f"{int(ov.total_customers):,}", "Unique buyers")
        kpi("Avg Order Value", f"${ov.avg_order_value:,.0f}", "Per invoice")
    with c3:
        kpi("Outstanding Invoices", f"{int(ov.outstanding_invoices):,}", "Unpaid / unshipped")
        kpi("Outstanding AR", f"${ov.outstanding_amount:,.0f}",
            f"{ov.outstanding_amount / (ov.total_revenue + ov.outstanding_amount) * 100:.1f}% of total billed")

    st.divider()

    # Revenue by year bar
    df_yr = df_rev.groupby("Year")["Revenue"].sum().reset_index()
    fig = px.bar(df_yr, x="Year", y="Revenue", text_auto=".2s",
                 color_discrete_sequence=["#2E75B6"],
                 title="Total Revenue by Year")
    fig.update_layout(showlegend=False, plot_bgcolor="white", yaxis_title="Revenue (USD)")
    st.plotly_chart(fig, use_container_width=True)


# ── TAB 2: AR AGING ───────────────────────────────────────────────────────────
with tab2:
    st.subheader("Accounts Receivable Aging Report")
    st.markdown(
        '<p class="section-note">'
        "Outstanding invoices grouped by how long they have been unpaid. "
        "Older buckets indicate higher collection risk."
        "</p>", unsafe_allow_html=True
    )

    # Sidebar-style filters inside tab
    col_f1, col_f2 = st.columns([2, 2])
    with col_f1:
        countries = ["All"] + sorted(df_ar["Country"].unique().tolist())
        sel_country = st.selectbox("Filter by Country", countries)
    with col_f2:
        buckets = ["All"] + ["0-30 days", "31-60 days", "61-90 days", "90+ days"]
        sel_bucket = st.selectbox("Filter by Aging Bucket", buckets)

    df_ar_f = df_ar.copy()
    if sel_country != "All":
        df_ar_f = df_ar_f[df_ar_f["Country"] == sel_country]
    if sel_bucket != "All":
        df_ar_f = df_ar_f[df_ar_f["AgingBucket"] == sel_bucket]

    # KPIs
    k1, k2, k3 = st.columns(3)
    with k1: kpi("Outstanding Invoices", f"{len(df_ar_f):,}")
    with k2: kpi("Total Outstanding AR", f"${df_ar_f['InvoiceAmount'].sum():,.0f}")
    with k3:
        overdue = df_ar_f[df_ar_f["AgingBucket"] == "90+ days"]["InvoiceAmount"].sum()
        kpi("90+ Days (High Risk)", f"${overdue:,.0f}")

    # Donut chart by bucket
    bucket_order = ["0-30 days", "31-60 days", "61-90 days", "90+ days"]
    bucket_colors = ["#4CAF50", "#FFC107", "#FF9800", "#F44336"]
    agg = df_ar_f.groupby("AgingBucket")["InvoiceAmount"].sum().reindex(bucket_order).dropna().reset_index()

    col_chart, col_table = st.columns([1, 1])
    with col_chart:
        fig2 = px.pie(agg, names="AgingBucket", values="InvoiceAmount",
                      color="AgingBucket",
                      color_discrete_map=dict(zip(bucket_order, bucket_colors)),
                      hole=0.45, title="AR by Aging Bucket")
        fig2.update_traces(textinfo="percent+label")
        st.plotly_chart(fig2, use_container_width=True)

    with col_table:
        st.markdown("**Summary by Bucket**")
        tbl = agg.copy()
        tbl.columns = ["Aging Bucket", "Amount (USD)"]
        tbl["Amount (USD)"] = tbl["Amount (USD)"].map("${:,.0f}".format)
        st.dataframe(tbl, use_container_width=True, hide_index=True)

    st.markdown("**Invoice Detail**")
    display_cols = ["OrderID","CompanyName","Country","OrderDate","RequiredDate","DaysOutstanding","InvoiceAmount","AgingBucket"]
    st.dataframe(
        df_ar_f[display_cols].rename(columns={
            "OrderID":"Invoice","CompanyName":"Customer","OrderDate":"Invoice Date",
            "RequiredDate":"Due Date","DaysOutstanding":"Days Outstanding",
            "InvoiceAmount":"Amount (USD)","AgingBucket":"Aging Bucket"
        }),
        use_container_width=True, hide_index=True
    )


# ── TAB 3: REVENUE TREND ──────────────────────────────────────────────────────
with tab3:
    st.subheader("Monthly Revenue Trend")
    st.markdown(
        '<p class="section-note">'
        "Month-on-month revenue from shipped orders, with growth rate and active customer count."
        "</p>", unsafe_allow_html=True
    )

    years = sorted(df_rev["Year"].unique().tolist())
    sel_years = st.multiselect("Filter by Year", years, default=years)
    df_rev_f = df_rev[df_rev["Year"].isin(sel_years)]

    # Line chart
    fig3 = go.Figure()
    fig3.add_trace(go.Scatter(
        x=df_rev_f["YearMonth"], y=df_rev_f["Revenue"],
        mode="lines+markers", name="Revenue",
        line=dict(color="#2E75B6", width=2.5),
        marker=dict(size=5)
    ))
    fig3.update_layout(
        title="Monthly Revenue (Shipped Orders)",
        xaxis_title="Month", yaxis_title="Revenue (USD)",
        plot_bgcolor="white", hovermode="x unified"
    )
    st.plotly_chart(fig3, use_container_width=True)

    # MoM growth bar
    df_growth = df_rev_f.dropna(subset=["MoM_GrowthPct"])
    fig4 = px.bar(
        df_growth, x="YearMonth", y="MoM_GrowthPct",
        color=df_growth["MoM_GrowthPct"].apply(lambda x: "Positive" if x >= 0 else "Negative"),
        color_discrete_map={"Positive": "#4CAF50", "Negative": "#F44336"},
        title="Month-on-Month Growth (%)"
    )
    fig4.update_layout(showlegend=False, plot_bgcolor="white", yaxis_title="Growth (%)")
    st.plotly_chart(fig4, use_container_width=True)

    # Summary table
    st.markdown("**Monthly Detail**")
    st.dataframe(
        df_rev_f[["YearMonth","Revenue","InvoiceCount","ActiveCustomers","MoM_GrowthPct"]].rename(columns={
            "YearMonth":"Month","Revenue":"Revenue (USD)","InvoiceCount":"Invoices",
            "ActiveCustomers":"Active Customers","MoM_GrowthPct":"MoM Growth (%)"
        }),
        use_container_width=True, hide_index=True
    )


# ── TAB 4: CUSTOMER & PRODUCT ─────────────────────────────────────────────────
with tab4:
    st.subheader("Customer & Product Performance")

    col_left, col_right = st.columns(2)

    # Customer ranking
    with col_left:
        st.markdown("**Top Customers by Revenue**")
        st.markdown('<p class="section-note">Ranked by total shipped order value.</p>',
                    unsafe_allow_html=True)
        top_n = st.slider("Show top N customers", 5, 30, 10)
        df_top = df_cust.head(top_n)
        fig5 = px.bar(
            df_top.sort_values("TotalRevenue"),
            x="TotalRevenue", y="CompanyName",
            orientation="h", text_auto=".2s",
            color_discrete_sequence=["#2E75B6"],
            title=f"Top {top_n} Customers — Revenue"
        )
        fig5.update_layout(plot_bgcolor="white", yaxis_title="", xaxis_title="Revenue (USD)")
        st.plotly_chart(fig5, use_container_width=True)

    # Product category
    with col_right:
        st.markdown("**Revenue by Product Category**")
        st.markdown('<p class="section-note">Revenue share across all shipped orders.</p>',
                    unsafe_allow_html=True)
        fig6 = px.pie(
            df_prod, names="CategoryName", values="TotalRevenue",
            hole=0.4, title="Category Revenue Share",
            color_discrete_sequence=px.colors.qualitative.Set2
        )
        fig6.update_traces(textinfo="percent+label")
        st.plotly_chart(fig6, use_container_width=True)

    # Customer table with outstanding
    st.markdown("**Customer Detail — Revenue & Outstanding AR**")
    df_cust_display = df_cust[[
        "RevenueRank","CompanyName","Country","TotalOrders",
        "TotalRevenue","AvgOrderValue","OutstandingInvoices","OutstandingAmount","OutstandingPct"
    ]].rename(columns={
        "RevenueRank":"Rank","CompanyName":"Customer","TotalOrders":"Orders",
        "TotalRevenue":"Revenue (USD)","AvgOrderValue":"Avg Order (USD)",
        "OutstandingInvoices":"Open Invoices","OutstandingAmount":"Outstanding (USD)",
        "OutstandingPct":"Outstanding %"
    })
    st.dataframe(df_cust_display, use_container_width=True, hide_index=True)

    st.divider()

    # Product table
    st.markdown("**Product Category Detail**")
    st.dataframe(
        df_prod[[
            "RevenueRank","CategoryName","ProductCount","TotalOrders",
            "TotalUnitsSold","TotalRevenue","RevenueSharePct","AvgDiscountPct"
        ]].rename(columns={
            "RevenueRank":"Rank","CategoryName":"Category","ProductCount":"Products",
            "TotalOrders":"Orders","TotalUnitsSold":"Units Sold",
            "TotalRevenue":"Revenue (USD)","RevenueSharePct":"Revenue Share %",
            "AvgDiscountPct":"Avg Discount %"
        }),
        use_container_width=True, hide_index=True
    )

st.divider()
st.caption("Built by Dia Kurnia Dewi  ·  Dataset: Northwind (simulated)  ·  Stack: Python · SQLite · Streamlit · Plotly")
