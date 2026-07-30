-- =========================================================
-- إنشاء قاعدة بيانات وهمية متكاملة لـ Power BI (مخطط النجمة)
-- =========================================================

-- 1. إنشاء قاعدة البيانات
IF NOT EXISTS (SELECT * FROM sys.databases WHERE name = 'PowerBIDemoDB')
BEGIN
    CREATE DATABASE PowerBIDemoDB;
END
GO

USE PowerBIDemoDB;
GO

-- حذف الجداول إذا كانت موجودة مسبقاً (لإعادة تشغيل الكود بأمان)
IF OBJECT_ID('Fact_Sales', 'U') IS NOT NULL DROP TABLE Fact_Sales;
IF OBJECT_ID('Dim_Date', 'U') IS NOT NULL DROP TABLE Dim_Date;
IF OBJECT_ID('Dim_Customer', 'U') IS NOT NULL DROP TABLE Dim_Customer;
IF OBJECT_ID('Dim_Location', 'U') IS NOT NULL DROP TABLE Dim_Location;
IF OBJECT_ID('Dim_Product', 'U') IS NOT NULL DROP TABLE Dim_Product;
GO

-- 2. إنشاء الجداول (Schema Creation)
CREATE TABLE Dim_Product (
    ProductID INT IDENTITY(1,1) PRIMARY KEY,
    ProductName NVARCHAR(100),
    Category NVARCHAR(50),
    SubCategory NVARCHAR(50),
    UnitCost DECIMAL(10,2),
    UnitPrice DECIMAL(10,2)
);

CREATE TABLE Dim_Location (
    LocationID INT IDENTITY(1,1) PRIMARY KEY,
    City NVARCHAR(50),
    Region NVARCHAR(50),
    StoreType NVARCHAR(50)
);

CREATE TABLE Dim_Customer (
    CustomerID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerName NVARCHAR(100),
    CustomerSegment NVARCHAR(50),
    RegistrationDate DATE
);

CREATE TABLE Dim_Date (
    DateKey INT PRIMARY KEY,
    FullDate DATE,
    Year INT,
    Quarter INT,
    Month INT,
    MonthName NVARCHAR(20),
    DayOfWeek NVARCHAR(20)
);

CREATE TABLE Fact_Sales (
    SalesID INT IDENTITY(1,1) PRIMARY KEY,
    DateKey INT FOREIGN KEY REFERENCES Dim_Date(DateKey),
    ProductID INT FOREIGN KEY REFERENCES Dim_Product(ProductID),
    LocationID INT FOREIGN KEY REFERENCES Dim_Location(LocationID),
    CustomerID INT FOREIGN KEY REFERENCES Dim_Customer(CustomerID),
    Quantity INT,
    TotalCost DECIMAL(18,2),
    TotalSales DECIMAL(18,2),
    DiscountAmount DECIMAL(18,2)
);
GO

-- =========================================================
-- إدخال وتوليد البيانات (Data Generation)
-- =========================================================

-- 3. إدخال بيانات المنتجات والفروع
INSERT INTO Dim_Location (City, Region, StoreType) VALUES 
('Riyadh', 'Central', 'Flagship'),
('Abha', 'Southern', 'Standard'),
('Jeddah', 'Western', 'Flagship'),
('Dammam', 'Eastern', 'Standard');

INSERT INTO Dim_Product (ProductName, Category, SubCategory, UnitCost, UnitPrice) VALUES 
('High-End Server', 'Technology', 'Hardware', 2000.00, 3500.00),
('Smart Irrigation System', 'Agriculture', 'IoT', 150.00, 300.00),
('Cloud Storage 1TB', 'Technology', 'Software', 20.00, 50.00),
('Organic Fertilizer Bulk', 'Agriculture', 'Supplies', 10.00, 25.00),
('Cybersecurity Audit', 'Services', 'Consulting', 500.00, 1200.00);
GO

-- 4. توليد بيانات العملاء، التواريخ، والمبيعات العشوائية
SET NOCOUNT ON;

-- أ. توليد 50 عميل عشوائي
DECLARE @c INT = 1;
WHILE @c <= 50
BEGIN
    INSERT INTO Dim_Customer (CustomerName, CustomerSegment, RegistrationDate)
    VALUES (
        'Customer_' + CAST(@c AS NVARCHAR),
        CHOOSE(CAST(RAND() * 3 + 1 AS INT), 'Corporate', 'SME', 'Individual'),
        DATEADD(DAY, -CAST(RAND() * 1000 AS INT), GETDATE())
    );
    SET @c = @c + 1;
END;

-- ب. توليد التواريخ (من بداية 2023 إلى نهاية 2025)
DECLARE @StartDate DATE = '2023-01-01';
DECLARE @EndDate DATE = '2025-12-31';

WHILE @StartDate <= @EndDate
BEGIN
    INSERT INTO Dim_Date (DateKey, FullDate, Year, Quarter, Month, MonthName, DayOfWeek)
    VALUES (
        CAST(FORMAT(@StartDate, 'yyyyMMdd') AS INT),
        @StartDate,
        YEAR(@StartDate),
        DATEPART(QUARTER, @StartDate),
        MONTH(@StartDate),
        DATENAME(MONTH, @StartDate),
        DATENAME(WEEKDAY, @StartDate)
    );
    SET @StartDate = DATEADD(DAY, 1, @StartDate);
END;

-- ج. توليد 10,000 عملية بيع (Fact Data)
DECLARE @i INT = 1;
DECLARE @RandomDateKey INT;
DECLARE @RandomProduct INT;
DECLARE @RandomLocation INT;
DECLARE @RandomCustomer INT;
DECLARE @Qty INT;
DECLARE @UnitCost DECIMAL(10,2);
DECLARE @UnitPrice DECIMAL(10,2);
DECLARE @Discount DECIMAL(18,2);

WHILE @i <= 10000
BEGIN
    -- استخراج قيم عشوائية من الأبعاد
    SELECT TOP 1 @RandomDateKey = DateKey FROM Dim_Date ORDER BY NEWID();
    SELECT TOP 1 @RandomProduct = ProductID, @UnitCost = UnitCost, @UnitPrice = UnitPrice FROM Dim_Product ORDER BY NEWID();
    SELECT TOP 1 @RandomLocation = LocationID FROM Dim_Location ORDER BY NEWID();
    SELECT TOP 1 @RandomCustomer = CustomerID FROM Dim_Customer ORDER BY NEWID();
    
    -- توليد كمية وخصم
    SET @Qty = CAST(RAND() * 50 + 1 AS INT);
    SET @Discount = (@Qty * @UnitPrice) * (CAST(RAND() * 15 AS INT) / 100.0);

    -- الإدراج في جدول الحقائق
    INSERT INTO Fact_Sales (DateKey, ProductID, LocationID, CustomerID, Quantity, TotalCost, TotalSales, DiscountAmount)
    VALUES (
        @RandomDateKey,
        @RandomProduct,
        @RandomLocation,
        @RandomCustomer,
        @Qty,
        @Qty * @UnitCost,
        (@Qty * @UnitPrice) - @Discount,
        @Discount
    );

    SET @i = @i + 1;
END;

SET NOCOUNT OFF;
PRINT 'تم إنشاء قاعدة البيانات وتوليد 10,000 صف بنجاح! قاعدة البيانات جاهزة للربط مع Power BI.';
GO