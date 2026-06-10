-- ============================================================
-- AR AGING REPORT
-- Purpose : Identify outstanding invoices by age bucket
--           to support collections and cash flow monitoring.
-- Logic   : Orders with no ShippedDate are treated as unpaid.
--           Age is calculated from OrderDate to reference date.
-- ============================================================

WITH reference_date AS (
    -- Use the latest OrderDate in the dataset as "today"
    SELECT MAX(OrderDate) AS today FROM Orders
),
outstanding_invoices AS (
    SELECT
        o.OrderID,
        o.CustomerID,
        c.CompanyName,
        c.Country,
        o.OrderDate,
        o.RequiredDate,
        rd.today                                        AS ReferenceDate,
        CAST(JULIANDAY(rd.today) - JULIANDAY(o.OrderDate) AS INTEGER) AS DaysOutstanding,
        ROUND(SUM(od.UnitPrice * od.Quantity * (1 - od.Discount)), 2) AS InvoiceAmount
    FROM Orders o
    JOIN Customers    c  ON o.CustomerID  = c.CustomerID
    JOIN "Order Details" od ON o.OrderID     = od.OrderID
    JOIN reference_date rd ON 1=1
    WHERE o.ShippedDate IS NULL          -- unpaid / outstanding only
    GROUP BY o.OrderID, o.CustomerID, c.CompanyName, c.Country,
             o.OrderDate, o.RequiredDate, rd.today
)
SELECT
    OrderID,
    CustomerID,
    CompanyName,
    Country,
    OrderDate,
    RequiredDate,
    ReferenceDate,
    DaysOutstanding,
    InvoiceAmount,
    CASE
        WHEN DaysOutstanding <= 30  THEN '0-30 days'
        WHEN DaysOutstanding <= 60  THEN '31-60 days'
        WHEN DaysOutstanding <= 90  THEN '61-90 days'
        ELSE                             '90+ days'
    END AS AgingBucket
FROM outstanding_invoices
ORDER BY DaysOutstanding DESC;
