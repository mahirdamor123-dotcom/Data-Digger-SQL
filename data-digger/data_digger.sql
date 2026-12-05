-- Data Digger: MySQL 8.0 e-commerce database project
-- Run this script in a MySQL client. It rebuilds the data_digger database.

DROP DATABASE IF EXISTS data_digger;
CREATE DATABASE data_digger CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE data_digger;

CREATE TABLE Customers (
    CustomerID INT UNSIGNED NOT NULL AUTO_INCREMENT,
    Name VARCHAR(120) NOT NULL,
    Email VARCHAR(254) NOT NULL,
    Address VARCHAR(255) NOT NULL,
    PRIMARY KEY (CustomerID),
    UNIQUE KEY uq_customers_email (Email)
) ENGINE=InnoDB;

CREATE TABLE Products (
    ProductID INT UNSIGNED NOT NULL AUTO_INCREMENT,
    ProductName VARCHAR(160) NOT NULL,
    Price DECIMAL(10,2) NOT NULL,
    Stock INT UNSIGNED NOT NULL DEFAULT 0,
    PRIMARY KEY (ProductID),
    CONSTRAINT chk_products_price_nonnegative CHECK (Price >= 0)
) ENGINE=InnoDB;

CREATE TABLE Orders (
    OrderID INT UNSIGNED NOT NULL AUTO_INCREMENT,
    CustomerID INT UNSIGNED NOT NULL,
    OrderDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    TotalAmount DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (OrderID),
    KEY ix_orders_customer_date (CustomerID, OrderDate),
    CONSTRAINT fk_orders_customer FOREIGN KEY (CustomerID)
        REFERENCES Customers (CustomerID)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_orders_total_nonnegative CHECK (TotalAmount >= 0)
) ENGINE=InnoDB;

CREATE TABLE OrderDetails (
    OrderDetailID INT UNSIGNED NOT NULL AUTO_INCREMENT,
    OrderID INT UNSIGNED NOT NULL,
    ProductID INT UNSIGNED NOT NULL,
    Quantity INT UNSIGNED NOT NULL,
    SubTotal DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (OrderDetailID),
    KEY ix_orderdetails_order (OrderID),
    KEY ix_orderdetails_product (ProductID),
    CONSTRAINT fk_orderdetails_order FOREIGN KEY (OrderID)
        REFERENCES Orders (OrderID)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_orderdetails_product FOREIGN KEY (ProductID)
        REFERENCES Products (ProductID)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_orderdetails_quantity_positive CHECK (Quantity > 0),
    CONSTRAINT chk_orderdetails_subtotal_nonnegative CHECK (SubTotal >= 0)
) ENGINE=InnoDB;

-- Five sample customers
INSERT INTO Customers (CustomerID, Name, Email, Address) VALUES
(1, 'Alice', 'alice@example.com', '12 Lake Road, Pune'),
(2, 'Rahul Sharma', 'rahul@example.com', '44 Park Street, Kolkata'),
(3, 'Maya Patel', 'maya@example.com', '8 Green Avenue, Ahmedabad'),
(4, 'Aarav Singh', 'aarav@example.com', '21 Hill View, Jaipur'),
(5, 'Noah Thomas', 'noah@example.com', '5 River Lane, Kochi');

-- Five sample products; prices are in INR
INSERT INTO Products (ProductID, ProductName, Price, Stock) VALUES
(1, 'Wireless Mouse', 799.00, 35),
(2, 'Mechanical Keyboard', 2499.00, 12),
(3, 'USB-C Hub', 1499.00, 20),
(4, 'Laptop Stand', 1199.00, 0),
(5, 'Notebook', 199.00, 80);

-- Five sample orders: recent dates are relative to execution date
INSERT INTO Orders (OrderID, CustomerID, OrderDate, TotalAmount) VALUES
(1, 1, CURRENT_TIMESTAMP - INTERVAL 2 DAY, 1598.00),
(2, 2, CURRENT_TIMESTAMP - INTERVAL 8 DAY, 2499.00),
(3, 3, CURRENT_TIMESTAMP - INTERVAL 18 DAY, 2697.00),
(4, 1, CURRENT_TIMESTAMP - INTERVAL 45 DAY, 1199.00),
(5, 4, CURRENT_TIMESTAMP - INTERVAL 1 DAY, 1698.00);

-- Sample order lines; each subtotal matches quantity times unit price
INSERT INTO OrderDetails (OrderDetailID, OrderID, ProductID, Quantity, SubTotal) VALUES
(1, 1, 1, 2, 1598.00),
(2, 2, 2, 1, 2499.00),
(3, 3, 3, 1, 1499.00),
(4, 3, 1, 1, 799.00),
(5, 3, 5, 2, 398.00),
(6, 4, 4, 1, 1199.00),
(7, 5, 1, 1, 799.00),
(8, 5, 3, 1, 899.00);

-- 1. Retrieve all customer details.
SELECT CustomerID, Name, Email, Address FROM Customers ORDER BY CustomerID;

-- 2. Display customers whose name is Alice.
SELECT CustomerID, Name, Email, Address
FROM Customers
WHERE Name = 'Alice';

-- 3. Retrieve all orders made by a specific customer (CustomerID 1).
SELECT OrderID, CustomerID, OrderDate, TotalAmount
FROM Orders
WHERE CustomerID = 1
ORDER BY OrderDate DESC;

-- 4. Retrieve orders placed in the last 30 days.
SELECT OrderID, CustomerID, OrderDate, TotalAmount
FROM Orders
WHERE OrderDate >= CURRENT_TIMESTAMP - INTERVAL 30 DAY
ORDER BY OrderDate DESC;

-- 5. Highest, lowest, and average order amount.
SELECT MAX(TotalAmount) AS HighestOrderAmount,
       MIN(TotalAmount) AS LowestOrderAmount,
       ROUND(AVG(TotalAmount), 2) AS AverageOrderAmount
FROM Orders;

-- 6. Retrieve all products sorted by descending price.
SELECT ProductID, ProductName, Price, Stock
FROM Products
ORDER BY Price DESC, ProductID;

-- 7. Retrieve products priced from ₹500 through ₹2000, inclusive.
SELECT ProductID, ProductName, Price, Stock
FROM Products
WHERE Price BETWEEN 500.00 AND 2000.00
ORDER BY Price;

-- 8. Most expensive and cheapest product using MAX() and MIN().
SELECT MAX(Price) AS HighestPrice, MIN(Price) AS LowestPrice
FROM Products;

-- 9. Retrieve order detail rows for a specific order (OrderID 3).
SELECT od.OrderDetailID, od.OrderID, od.ProductID, p.ProductName,
       od.Quantity, od.SubTotal
FROM OrderDetails AS od
JOIN Products AS p ON p.ProductID = od.ProductID
WHERE od.OrderID = 3
ORDER BY od.OrderDetailID;

-- 10. Total revenue across all orders using SUM().
SELECT SUM(TotalAmount) AS TotalRevenue FROM Orders;

-- 11. Top three products by total units ordered.
SELECT p.ProductID, p.ProductName, SUM(od.Quantity) AS UnitsOrdered
FROM OrderDetails AS od
JOIN Products AS p ON p.ProductID = od.ProductID
GROUP BY p.ProductID, p.ProductName
ORDER BY UnitsOrdered DESC, p.ProductID
LIMIT 3;

-- 12. Number of times a specific product was sold (count order lines).
-- ProductID 1; COUNT(*) counts sales line records, not units.
SELECT ProductID, COUNT(*) AS TimesSold
FROM OrderDetails
WHERE ProductID = 1
GROUP BY ProductID;

-- 13. Insert at least five sample customers (standalone example).
-- Use distinct emails if you uncomment and run this after the seed data.
-- INSERT INTO Customers (Name, Email, Address) VALUES
-- ('Isha Rao', 'isha@example.com', '7 Market Road, Indore'),
-- ('Dev Kumar', 'dev@example.com', '19 Garden Street, Delhi'),
-- ('Sara Khan', 'sara@example.com', '2 Ocean Drive, Mumbai'),
-- ('Kabir Das', 'kabir@example.com', '31 Central Avenue, Lucknow'),
-- ('Leah Joseph', 'leah@example.com', '10 Palm Road, Chennai');

-- 14. Insert at least five sample orders (standalone example).
-- Each customer ID must exist; amounts are in INR.
-- INSERT INTO Orders (CustomerID, OrderDate, TotalAmount) VALUES
-- (1, CURRENT_TIMESTAMP, 799.00),
-- (2, CURRENT_TIMESTAMP, 1499.00),
-- (3, CURRENT_TIMESTAMP, 199.00),
-- (4, CURRENT_TIMESTAMP, 1199.00),
-- (5, CURRENT_TIMESTAMP, 2499.00);

-- 15. Insert at least five sample products (standalone example).
-- INSERT INTO Products (ProductName, Price, Stock) VALUES
-- ('Webcam', 1899.00, 15),
-- ('Desk Lamp', 999.00, 25),
-- ('Headphones', 1799.00, 18),
-- ('Phone Charger', 699.00, 40),
-- ('Mouse Pad', 299.00, 50);

-- 16. Insert at least five sample order detail records (standalone example).
-- Referenced orders and products must exist; subtotals should match line values.
-- INSERT INTO OrderDetails (OrderID, ProductID, Quantity, SubTotal) VALUES
-- (1, 2, 1, 2499.00),
-- (2, 3, 2, 2998.00),
-- (3, 1, 1, 799.00),
-- (4, 5, 3, 597.00),
-- (5, 4, 1, 1199.00);

-- 17. Update a customer's address (CustomerID 2).
-- UPDATE Customers
-- SET Address = '100 New Market Road, Kolkata'
-- WHERE CustomerID = 2;

-- 18. Delete a customer by CustomerID (CustomerID 5 has no orders).
-- DELETE FROM Customers WHERE CustomerID = 5;

-- 19. Update an order total (OrderID 2).
-- UPDATE Orders SET TotalAmount = 2599.00 WHERE OrderID = 2;

-- 20. Delete an order using OrderID (its detail rows cascade with the order).
-- DELETE FROM Orders WHERE OrderID = 5;

-- 21. Update the price of a specific product (ProductID 3).
-- UPDATE Products SET Price = 1549.00 WHERE ProductID = 3;

-- 22. Delete a product if it is out of stock (ProductID 4 in the sample set).
-- This succeeds only if no order details reference that product.
-- DELETE FROM Products WHERE ProductID = 4 AND Stock = 0;
