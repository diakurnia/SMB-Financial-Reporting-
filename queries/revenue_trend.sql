-- ============================================================
-- MONTHLY REVENUE TREND
-- Purpose : Show revenue over time with month-on-month growth
--           to identify seasonal patterns and growth trajectory.
-- Scope   : Shipped orders only (recognised revenue).
-- ============================================================

WITH monthly_revenue AS (
    SELECT
        STRFTIME('%Y', o.OrderDate)           AS Year,
        STRFTIME('%m', o.OrderDate)           AS Month,
        STRFTIME('%Y-%m', o.OrderDate)        AS YearMonth,
        ROUND(
            SUM(od.UnitPrice * od.Quantity * (1 - od.Discount)), 2
        )                                     AS Revenue,
        COUNT(DISTINCT o.OrderID)             AS InvoiceCount,
        COUNT(DISTINCT o.CustomerID)          AS ActiveCustomers
    FROM Orders       o
    JOIN "Order Details" od ON o.OrderID = od.OrderID
    WHERE o.ShippedDate IS NOT NULL           -- recognised revenue only
    GROUP BY STRFTIME('%Y-%m', o.OrderDate)
),
with_growth AS (
    SELECT
        Year,
        Month,
        YearMonth,
        Revenue,
        InvoiceCount,
        ActiveCustomers,
        LAG(Revenue) OVER (ORDER BY YearMonth) AS PrevMonthRevenue,
        ROUND(
            (Revenue - LAG(Revenue) OVER (ORDER BY YearMonth))
            / NULLIF(LAG(Revenue) OVER (ORDER BY YearMonth), 0) * 100, 1
        )                                       AS MoM_GrowthPct
    FROM monthly_revenue
)
SELECT
    YearMonth,
    Year,
    Month,
    Revenue,
    InvoiceCount,
    ActiveCustomers,
    PrevMonthRevenue,
    MoM_GrowthPct
FROM with_growth
ORDER BY YearMonth;
