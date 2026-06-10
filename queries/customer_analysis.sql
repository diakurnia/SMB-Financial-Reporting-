-- ============================================================
-- CUSTOMER ANALYSIS
-- Purpose : Rank customers by revenue and assess payment
--           reliability to support credit and sales decisions.
-- ============================================================

WITH customer_metrics AS (
    SELECT
        c.CustomerID,
        c.CompanyName,
        c.Country,
        COUNT(DISTINCT o.OrderID)                                       AS TotalOrders,
        ROUND(
            SUM(od.UnitPrice * od.Quantity * (1 - od.Discount)), 2
        )                                                               AS TotalRevenue,
        ROUND(
            AVG(od.UnitPrice * od.Quantity * (1 - od.Discount)), 2
        )                                                               AS AvgOrderValue,
        -- Days to ship: proxy for payment / fulfillment speed
        ROUND(
            AVG(
                CASE WHEN o.ShippedDate IS NOT NULL
                THEN JULIANDAY(o.ShippedDate) - JULIANDAY(o.OrderDate)
                END
            ), 1
        )                                                               AS AvgDaysToShip,
        -- Outstanding invoice count
        SUM(CASE WHEN o.ShippedDate IS NULL THEN 1 ELSE 0 END)         AS OutstandingInvoices,
        ROUND(
            SUM(
                CASE WHEN o.ShippedDate IS NULL
                THEN od.UnitPrice * od.Quantity * (1 - od.Discount)
                ELSE 0 END
            ), 2
        )                                                               AS OutstandingAmount
    FROM Customers    c
    JOIN Orders       o  ON c.CustomerID = o.CustomerID
    JOIN "Order Details" od ON o.OrderID    = od.OrderID
    GROUP BY c.CustomerID, c.CompanyName, c.Country
),
ranked AS (
    SELECT
        *,
        ROUND(OutstandingAmount / NULLIF(TotalRevenue, 0) * 100, 1) AS OutstandingPct,
        RANK() OVER (ORDER BY TotalRevenue DESC)                     AS RevenueRank
    FROM customer_metrics
)
SELECT
    RevenueRank,
    CustomerID,
    CompanyName,
    Country,
    TotalOrders,
    TotalRevenue,
    AvgOrderValue,
    AvgDaysToShip,
    OutstandingInvoices,
    OutstandingAmount,
    OutstandingPct
FROM ranked
ORDER BY RevenueRank;
