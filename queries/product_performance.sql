-- ============================================================
-- PRODUCT PERFORMANCE BY CATEGORY
-- Purpose : Identify which product categories drive revenue,
--           volume, and margin to support inventory decisions.
-- ============================================================

WITH product_sales AS (
    SELECT
        p.ProductID,
        p.ProductName,
        cat.CategoryID,
        cat.CategoryName,
        COUNT(DISTINCT o.OrderID)                                       AS OrderCount,
        SUM(od.Quantity)                                                AS UnitsSold,
        ROUND(
            SUM(od.UnitPrice * od.Quantity * (1 - od.Discount)), 2
        )                                                               AS Revenue,
        ROUND(AVG(od.Discount) * 100, 1)                               AS AvgDiscountPct
    FROM "Order Details" od
    JOIN Orders    o   ON od.OrderID   = o.OrderID
    JOIN Products  p   ON od.ProductID = p.ProductID
    JOIN Categories cat ON p.CategoryID = cat.CategoryID
    WHERE o.ShippedDate IS NOT NULL
    GROUP BY p.ProductID, p.ProductName, cat.CategoryID, cat.CategoryName
),
category_totals AS (
    SELECT
        CategoryID,
        CategoryName,
        COUNT(DISTINCT ProductID)   AS ProductCount,
        SUM(OrderCount)             AS TotalOrders,
        SUM(UnitsSold)              AS TotalUnitsSold,
        ROUND(SUM(Revenue), 2)      AS TotalRevenue,
        ROUND(AVG(AvgDiscountPct),1)AS AvgDiscountPct
    FROM product_sales
    GROUP BY CategoryID, CategoryName
),
grand_total AS (
    SELECT SUM(TotalRevenue) AS GrandTotal FROM category_totals
)
SELECT
    ct.CategoryName,
    ct.ProductCount,
    ct.TotalOrders,
    ct.TotalUnitsSold,
    ct.TotalRevenue,
    ct.AvgDiscountPct,
    ROUND(ct.TotalRevenue / gt.GrandTotal * 100, 1) AS RevenueSharePct,
    RANK() OVER (ORDER BY ct.TotalRevenue DESC)      AS RevenueRank
FROM category_totals ct
JOIN grand_total gt ON 1=1
ORDER BY ct.TotalRevenue DESC;
