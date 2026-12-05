-- CREATE DATABASE IF NOT EXISTS Ecommerce_Amazon;
USE ecommerce_Amazon;

DROP TABLE IF EXISTS Orders;

CREATE TABLE Orders (
    OrderDate DATE,
    OrderID INT,
    DeliveryDate DATE,
    CustomerID INT,
    Location VARCHAR(100),
    Zone VARCHAR(20),
    DeliveryType VARCHAR(50),
    ProductCategory VARCHAR(100),
    ProductSubcategory VARCHAR(100),
    Product VARCHAR(200),
    UnitPrice DECIMAL(10,2),
    ShippingFee DECIMAL(10,2),
    OrderQuantity INT,
    SalePrice DECIMAL(12,2),
    OrderStatus VARCHAR(50),
    ReturnReason VARCHAR(200),
    AvgRating DECIMAL(3,2)
);


-- ---------------------------------------

USE Ecommerce_Amazon;

TRUNCATE TABLE Orders;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/Ecommerce Dataset clean.csv'
INTO TABLE Orders
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(@OrderDate, @OrderID, @DeliveryDate, @CustomerID, Location, Zone, DeliveryType,
 ProductCategory, ProductSubcategory, Product,
 @UnitPrice, @ShippingFee, @OrderQuantity, @SalePrice,
 OrderStatus, ReturnReason, @AvgRating,
 @dummy, @dummy2, @dummy3, @dummy4, @dummy5)
SET
 OrderDate = NULLIF(@OrderDate, ''),
 OrderID = NULLIF(@OrderID, ''),
 DeliveryDate = NULLIF(@DeliveryDate, ''),
 CustomerID = NULLIF(@CustomerID, ''),
 UnitPrice = NULLIF(@UnitPrice, ''),
 ShippingFee = NULLIF(@ShippingFee, ''),
 OrderQuantity = NULLIF(@OrderQuantity, ''),
 SalePrice = NULLIF(@SalePrice, ''),
 AvgRating = NULLIF(@AvgRating, '');
 
 
 -- -------------------------------------
 
 
 
SELECT COUNT(*) AS TotalRows FROM Orders;
SELECT * FROM Orders LIMIT 5;
SELECT * FROM Orders WHERE OrderDate IS NULL LIMIT 5;

USE Ecommerce_Amazon;

-- First, count how many blank rows there are
SELECT COUNT(*) AS BlankRows FROM Orders WHERE OrderDate IS NULL AND OrderID IS NULL;

-- Then delete them
DELETE FROM Orders WHERE OrderDate IS NULL AND OrderID IS NULL;

-- Check total now
SELECT COUNT(*) AS TotalRows_AfterBlankDelete FROM orders;


SELECT OrderID, COUNT(*) AS DupCount
FROM orders
GROUP BY OrderID
HAVING COUNT(*) > 1
ORDER BY DupCount DESC
LIMIT 10;



-- -----------------------------------



-- -----------------------------------


-- Q 4 TOTAL REVENUE

SELECT 
    COUNT(*) AS TotalOrders,
    SUM(SalePrice) AS TotalRevenue,
    AVG(AvgRating) AS AvgRating,
    COUNT(DISTINCT CustomerID) AS UniqueCustomers
FROM Orders;


-- Q 8 TOP PRODUCT

SELECT 
    Product,
    ProductCategory,
    COUNT(*) AS TotalOrders,
    SUM(SalePrice) AS TotalRevenue,
    AVG(AvgRating) AS AvgRating
FROM Orders
GROUP BY Product, ProductCategory
ORDER BY TotalRevenue DESC
LIMIT 5;

-- OrderStatus

SELECT 
    OrderStatus,
    COUNT(*) AS Orders,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM Orders), 2) AS Pct
FROM Orders
GROUP BY OrderStatus
ORDER BY Orders DESC;

--  Revenue by category

SELECT 
    ProductCategory,
    COUNT(*) AS TotalOrders,
    SUM(SalePrice) AS TotalRevenue,
    ROUND(AVG(AvgRating), 2) AS AvgRating,
    ROUND(SUM(CASE WHEN OrderStatus = 'Returned' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS ReturnRate_Pct
FROM Orders
WHERE ProductCategory IS NOT NULL 
  AND ProductCategory != ''
GROUP BY ProductCategory
ORDER BY TotalRevenue DESC;

-- month trend 
SELECT 
    DATE_FORMAT(OrderDate, '%Y-%m') AS Month,
    COUNT(*) AS TotalOrders,
    SUM(SalePrice) AS TotalRevenue
FROM Orders
WHERE OrderDate IS NOT NULL
GROUP BY DATE_FORMAT(OrderDate, '%Y-%m')
ORDER BY Month;

-- Q5 Unique customers each year

SELECT YEAR(OrderDate) AS Year, COUNT(DISTINCT CustomerID) AS UniqueCustomers
FROM Orders WHERE OrderDate IS NOT NULL
GROUP BY YEAR(OrderDate) ORDER BY Year;

-- Q6 Unique products

SELECT COUNT(DISTINCT Product) AS UniqueProducts FROM Orders;

-- Q7 Avg delivery days 

SELECT ROUND(AVG(DATEDIFF(DeliveryDate, OrderDate)), 2) AS AvgDeliveryDays
FROM Orders
WHERE OrderStatus = 'Delivered' AND DeliveryDate IS NOT NULL AND OrderDate IS NOT NULL;


-- Q9 

SELECT 
    Product,
    YEAR(OrderDate) AS Year,
    SUM(SalePrice) AS Revenue
FROM Orders
WHERE OrderDate IS NOT NULL
GROUP BY Product, YEAR(OrderDate)
ORDER BY Product, Year;

-- Q14 

SELECT 
    CustomerID,
    SUM(SalePrice) AS TotalRevenue,
    COUNT(*) AS OrderFrequency,
    AVG(SalePrice) AS AvgOrderValue,
    ROUND(
        (SUM(SalePrice) * 0.50) + 
        (COUNT(*) * 0.30) + 
        (AVG(SalePrice) * 0.20)
    , 2) AS CompositeScore
FROM Orders
WHERE OrderDate IS NOT NULL
GROUP BY CustomerID
ORDER BY CompositeScore DESC
LIMIT 5;

-- Q 15 month over month growth rate


SELECT 
    DATE_FORMAT(OrderDate, '%Y-%m') AS Month,
    SUM(SalePrice) AS TotalRevenue,
    LAG(SUM(SalePrice)) OVER (ORDER BY DATE_FORMAT(OrderDate, '%Y-%m')) AS PrevMonthRevenue,
    ROUND(
        (SUM(SalePrice) - LAG(SUM(SalePrice)) OVER (ORDER BY DATE_FORMAT(OrderDate, '%Y-%m'))) 
        / LAG(SUM(SalePrice)) OVER (ORDER BY DATE_FORMAT(OrderDate, '%Y-%m')) * 100
    , 2) AS MoM_Growth_Pct
FROM Orders
WHERE OrderDate IS NOT NULL
GROUP BY DATE_FORMAT(OrderDate, '%Y-%m')
ORDER BY Month;

-- Q 16 Rolling 3 month avg

SELECT 
    ProductCategory,
    DATE_FORMAT(OrderDate, '%Y-%m') AS Month,
    SUM(SalePrice) AS MonthlyRevenue,
    ROUND(
        AVG(SUM(SalePrice)) OVER (
            PARTITION BY ProductCategory 
            ORDER BY DATE_FORMAT(OrderDate, '%Y-%m')
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ), 2
    ) AS Rolling3MonthAvg
FROM Orders
WHERE OrderDate IS NOT NULL
GROUP BY ProductCategory, DATE_FORMAT(OrderDate, '%Y-%m')
ORDER BY ProductCategory, Month
LIMIT 15;





-- Q 18 Avg Days Between Consecutive Orders (Customers ≥5 Orders)

WITH OrderedOrders AS (
    SELECT 
        CustomerID,
        OrderDate,
        LAG(OrderDate) OVER (PARTITION BY CustomerID ORDER BY OrderDate) AS PrevOrderDate
    FROM Orders
    WHERE OrderDate IS NOT NULL
),
Gaps AS (
    SELECT 
        CustomerID,
        DATEDIFF(OrderDate, PrevOrderDate) AS DaysBetween
    FROM OrderedOrders
    WHERE PrevOrderDate IS NOT NULL
)
SELECT 
    ROUND(AVG(DaysBetween), 2) AS AvgDaysBetweenOrders
FROM Gaps
WHERE CustomerID IN (
    SELECT CustomerID
    FROM Orders
    GROUP BY CustomerID
    HAVING COUNT(*) >= 5
);


-- Q 19  Customers With Revenue >30% Higher Than Avg Revenue Per Customer

WITH CustomerRevenue AS (
    SELECT 
        CustomerID,
        SUM(SalePrice) AS TotalRevenue
    FROM Orders
    GROUP BY CustomerID
),
AvgRevenue AS (
    SELECT AVG(TotalRevenue) AS AvgRevPerCustomer
    FROM CustomerRevenue
)
SELECT 
    cr.CustomerID,
    cr.TotalRevenue,
    ar.AvgRevPerCustomer,
    ROUND(cr.TotalRevenue / ar.AvgRevPerCustomer * 100 - 100, 2) AS PctAboveAvg
FROM CustomerRevenue cr, AvgRevenue ar
WHERE cr.TotalRevenue > ar.AvgRevPerCustomer * 1.30
ORDER BY cr.TotalRevenue DESC
LIMIT 10;

-- Q 20 Top 3 Categories With Highest Increase Past Year vs Previous Year

WITH YearlyRevenue AS (
    SELECT 
        ProductCategory,
        YEAR(OrderDate) AS Year,
        SUM(SalePrice) AS Revenue
    FROM Orders
    WHERE OrderDate IS NOT NULL
      AND YEAR(OrderDate) IN (2019, 2020)
      AND ProductCategory != ''
    GROUP BY ProductCategory, YEAR(OrderDate)
),
Pivoted AS (
    SELECT 
        ProductCategory,
        MAX(CASE WHEN Year = 2019 THEN Revenue END) AS Revenue2019,
        MAX(CASE WHEN Year = 2020 THEN Revenue END) AS Revenue2020
    FROM YearlyRevenue
    GROUP BY ProductCategory
)
SELECT 
    ProductCategory,
    Revenue2019,
    Revenue2020,
    ROUND((Revenue2020 - Revenue2019) / Revenue2019 * 100, 2) AS GrowthPct,
    ROUND(Revenue2020 - Revenue2019, 2) AS IncreaseAmount
FROM Pivoted
WHERE Revenue2019 IS NOT NULL AND Revenue2020 IS NOT NULL
ORDER BY GrowthPct DESC
LIMIT 3;

-- ---------------------------------------------------------------------------

USE Ecommerce_Amazon;

DROP TABLE IF EXISTS Customers;

CREATE TABLE Customers (
    CustomerID INT,
    CustomerAge INT,
    CustomerGender VARCHAR(10)
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/Customer.csv'
INTO TABLE Customers
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(CustomerID, @CustomerAge, @CustomerGender)
SET
 CustomerAge = NULLIF(@CustomerAge, ''),
 CustomerGender = NULLIF(@CustomerGender, '');

SELECT COUNT(*) AS TotalCustomers FROM Customers;
SELECT * FROM Customers LIMIT 5;


-- Q 2


SELECT 
    o.OrderID,
    o.Product,
    o.SalePrice,
    c.CustomerAge,
    c.CustomerGender
FROM Orders o
JOIN Customers c ON o.CustomerID = c.CustomerID
LIMIT 5;

-- =====================================
-- Q17: Update orders table to apply 15% discount
-- for customers who have made at least 10 orders
-- =====================================
-- Note: In this dataset, each CustomerID has only 1 order,
-- so no customer has >=10 orders. This UPDATE would affect 0 rows.
-- Query is correct for a real dataset. DO NOT run on real Orders table
-- as it would permanently change SalePrice.

UPDATE Orders
SET SalePrice = SalePrice * 0.85
WHERE CustomerID IN (
    SELECT CustomerID
    FROM Orders
    GROUP BY CustomerID
    HAVING COUNT(*) >= 10
);

