SELECT * FROM customer_churn;

SET SQL_SAFE_UPDATES = 0;

--  Fill missing values using mean

UPDATE customer_churn c
JOIN (
    SELECT
        ROUND(AVG(WarehouseToHome)) AS w,
        ROUND(AVG(HourSpendOnApp)) AS h,
        ROUND(AVG(OrderAmountHikeFromlastYear)) AS o,
        ROUND(AVG(DaySinceLastOrder)) AS d
    FROM customer_churn
) a ON 1 = 1
SET
    c.WarehouseToHome = IFNULL(c.WarehouseToHome, a.w),
    c.HourSpendOnApp = IFNULL(c.HourSpendOnApp, a.h),
    c.OrderAmountHikeFromlastYear = IFNULL(c.OrderAmountHikeFromlastYear, a.o),
    c.DaySinceLastOrder = IFNULL(c.DaySinceLastOrder, a.d)
WHERE c.WarehouseToHome IS NULL
   OR c.HourSpendOnApp IS NULL
   OR c.OrderAmountHikeFromlastYear IS NULL
   OR c.DaySinceLastOrder IS NULL;


--  Fill missing Tenure using mode

UPDATE customer_churn c
JOIN (
    SELECT Tenure
    FROM customer_churn
    WHERE Tenure IS NOT NULL
    GROUP BY Tenure
    ORDER BY COUNT(*) DESC, Tenure
    LIMIT 1
) a ON 1 = 1
SET c.Tenure = a.Tenure
WHERE c.Tenure IS NULL;


--  Fill missing CouponUsed using mode

UPDATE customer_churn c
JOIN (
    SELECT CouponUsed
    FROM customer_churn
    WHERE CouponUsed IS NOT NULL
    GROUP BY CouponUsed
    ORDER BY COUNT(*) DESC, CouponUsed
    LIMIT 1
) a ON 1 = 1
SET c.CouponUsed = a.CouponUsed
WHERE c.CouponUsed IS NULL;


--  Fill missing OrderCount using mode

UPDATE customer_churn c
JOIN (
    SELECT OrderCount
    FROM customer_churn
    WHERE OrderCount IS NOT NULL
    GROUP BY OrderCount
    ORDER BY COUNT(*) DESC, OrderCount
    LIMIT 1
) a ON 1 = 1
SET c.OrderCount = a.OrderCount
WHERE c.OrderCount IS NULL;


--  Delete outliers

DELETE FROM customer_churn
WHERE WarehouseToHome > 100;

SET SQL_SAFE_UPDATES = 1;
SELECT
    COUNT(*) - COUNT(Tenure) AS missing_tenure,
    COUNT(*) - COUNT(CouponUsed) AS missing_coupon,
    COUNT(*) - COUNT(OrderCount) AS missing_orders
FROM customer_churn;

SET SQL_SAFE_UPDATES = 0;


-- Dealing with Inconsistencies:

-- Replace Phone with Mobile Phone
UPDATE customer_churn
SET PreferredLoginDevice = 'Mobile Phone'
WHERE PreferredLoginDevice = 'Phone';

-- Replace Mobile with Mobile Phone
UPDATE customer_churn
SET PreferedOrderCat = 'Mobile Phone'
WHERE PreferedOrderCat = 'Mobile';

-- Replace COD with Cash on Delivery
UPDATE customer_churn
SET PreferredPaymentMode = 'Cash on Delivery'
WHERE PreferredPaymentMode = 'COD';

-- Replace CC with Credit Card
UPDATE customer_churn
SET PreferredPaymentMode = 'Credit Card'
WHERE PreferredPaymentMode = 'CC';

SET SQL_SAFE_UPDATES = 1;

SELECT DISTINCT PreferredLoginDevice FROM customer_churn;

SELECT DISTINCT PreferedOrderCat FROM customer_churn;

SELECT DISTINCT PreferredPaymentMode FROM customer_churn;

-- Data Transformation:

-- Rename columns
ALTER TABLE customer_churn
RENAME COLUMN PreferedOrderCat TO PreferredOrderCat,
RENAME COLUMN HourSpendOnApp TO HoursSpentOnApp;
DESC customer_churn;

-- Create new column
ALTER TABLE customer_churn
ADD COLUMN ComplaintReceived VARCHAR(3);

-- Fill the column
SET SQL_SAFE_UPDATES = 0;

UPDATE customer_churn
SET ComplaintReceived = CASE
    WHEN Complain = 1 THEN 'Yes'
    ELSE 'No'
END;

SET SQL_SAFE_UPDATES = 1;

-- Create new column
ALTER TABLE customer_churn
ADD COLUMN ChurnStatus VARCHAR(10);

-- Fill the column
SET SQL_SAFE_UPDATES = 0;

UPDATE customer_churn
SET ChurnStatus = CASE
    WHEN Churn = 1 THEN 'Churned'
    ELSE 'Active'
END;

SET SQL_SAFE_UPDATES = 1;

-- droping columns

ALTER TABLE customer_churn
DROP COLUMN Churn,
DROP COLUMN Complain;

-- Data Exploration and Analysis

-- Count churned and active customers

SELECT ChurnStatus, COUNT(*) AS total_customers
FROM customer_churn
GROUP BY ChurnStatus;

-- Average tenure and total cashback of churned customers

SELECT
    AVG(Tenure) AS average_tenure,
    SUM(CashbackAmount) AS total_cashback
FROM customer_churn
WHERE ChurnStatus = 'Churned';

-- Percentage of churned customers who complained

SELECT
    ROUND(
        COUNT(CASE WHEN ComplaintReceived = 'Yes' THEN 1 END)
        * 100.0 / NULLIF(COUNT(*), 0), 2
    ) AS complaint_percentage
FROM customer_churn
WHERE ChurnStatus = 'Churned';

-- City tier with the most churned customers

SELECT CityTier, COUNT(*) AS total_churned
FROM customer_churn
WHERE ChurnStatus = 'Churned'
  AND PreferredOrderCat = 'Laptop & Accessory'
GROUP BY CityTier
ORDER BY total_churned DESC
LIMIT 1;

-- Most preferred payment mode among active customers

SELECT PreferredPaymentMode, COUNT(*) AS total_customers
FROM customer_churn
WHERE ChurnStatus = 'Active'
GROUP BY PreferredPaymentMode
ORDER BY total_customers DESC
LIMIT 1;

-- Total order amount hike for single customers who prefer Mobile Phone

SELECT SUM(OrderAmountHikeFromlastYear) AS total_hike
FROM customer_churn
WHERE MaritalStatus = 'Single'
  AND PreferredOrderCat = 'Mobile Phone';
  
  -- Average number of devices registered by UPI customers
  
  SELECT AVG(NumberOfDeviceRegistered) AS average_devices
FROM customer_churn
WHERE PreferredPaymentMode = 'UPI';

-- City tier with the highest number of customers

SELECT CityTier, COUNT(*) AS total_customers
FROM customer_churn
GROUP BY CityTier
ORDER BY total_customers DESC
LIMIT 1;

-- Gender that used the highest number of coupons

SELECT Gender, SUM(CouponUsed) AS total_coupons
FROM customer_churn
GROUP BY Gender
ORDER BY total_coupons DESC
LIMIT 1;

-- Customer count and maximum app hours in each order category

SELECT PreferredOrderCat,
       COUNT(*) AS total_customers,
       MAX(HoursSpentOnApp) AS max_hours
FROM customer_churn
GROUP BY PreferredOrderCat;

-- Total orders for credit card customers with maximum satisfaction score

SELECT SUM(OrderCount) AS total_orders
FROM customer_churn
WHERE PreferredPaymentMode = 'Credit Card'
  AND SatisfactionScore = (
      SELECT MAX(SatisfactionScore)
      FROM customer_churn
  );
  
  -- average satisfaction score of customers who complained
  
  SELECT AVG(SatisfactionScore) AS average_satisfaction
FROM customer_churn
WHERE ComplaintReceived = 'Yes';

-- Preferred order categories of customers who used more than 5 coupons

SELECT DISTINCT PreferredOrderCat
FROM customer_churn
WHERE CouponUsed > 5;

-- Top 3 preferred order categories with highest average cashback

SELECT PreferredOrderCat, AVG(CashbackAmount) AS avg_cashback
FROM customer_churn
GROUP BY PreferredOrderCat
ORDER BY avg_cashback DESC
LIMIT 3;

-- Payment modes with average tenure of 10 months and more than 500 orders

SELECT PreferredPaymentMode,
       AVG(Tenure) AS avg_tenure,
       SUM(OrderCount) AS total_orders
FROM customer_churn
GROUP BY PreferredPaymentMode
HAVING AVG(Tenure) = 10
   AND SUM(OrderCount) > 500;
   
   -- Churn breakdown by distance category
   
   SELECT
    CASE
        WHEN WarehouseToHome <= 5 THEN 'Very Close Distance'
        WHEN WarehouseToHome <= 10 THEN 'Close Distance'
        WHEN WarehouseToHome <= 15 THEN 'Moderate Distance'
        ELSE 'Far Distance'
    END AS distance_category,
    ChurnStatus,
    COUNT(*) AS total_customers
FROM customer_churn
WHERE WarehouseToHome IS NOT NULL
GROUP BY distance_category, ChurnStatus;

-- Married customers in City Tier 1 with above-average order counts

SELECT *
FROM customer_churn
WHERE MaritalStatus = 'Married'
  AND CityTier = 1
  AND OrderCount > (
      SELECT AVG(OrderCount)
      FROM customer_churn
  );
  
  -- create table customer_returns table
  
  USE ecomm;

CREATE TABLE customer_returns (
    ReturnID INT PRIMARY KEY,
    CustomerID INT,
    ReturnDate DATE,
    RefundAmount DECIMAL(10,2)
);
INSERT INTO customer_returns
(ReturnID, CustomerID, ReturnDate, RefundAmount)
VALUES
(1001, 50022, '2023-01-01', 2130),
(1002, 50316, '2023-01-23', 2000),
(1003, 51099, '2023-02-14', 2290),
(1004, 52321, '2023-03-08', 2510),
(1005, 52928, '2023-03-20', 3000),
(1006, 53749, '2023-04-17', 1740),
(1007, 54206, '2023-04-21', 3250),
(1008, 54838, '2023-04-30', 1990);

SELECT * FROM customer_returns;

-- Return details of churned customers who complained

SELECT c.*, r.ReturnID, r.ReturnDate, r.RefundAmount
FROM customer_churn c
JOIN customer_returns r ON c.CustomerID = r.CustomerID
WHERE c.ChurnStatus = 'Churned'
  AND c.ComplaintReceived = 'Yes';
