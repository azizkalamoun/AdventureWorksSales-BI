-- Script: create_sales_schema.sql
-- Purpose: Create a clean Sales schema with types aligned to SSIS package metadata.
-- WARNING: This script drops the tables if they exist. Run on a dev DB or after taking backups.

SET NOCOUNT ON;
PRINT '*** BEGIN create_sales_schema.sql ***';

-- Drop Fact first, then dimension tables to avoid FK conflicts
IF OBJECT_ID('dbo.Fact_sales','U') IS NOT NULL DROP TABLE dbo.Fact_sales;
IF OBJECT_ID('dbo.credit_card','U') IS NOT NULL DROP TABLE dbo.credit_card;
IF OBJECT_ID('dbo.customer','U') IS NOT NULL DROP TABLE dbo.customer;
IF OBJECT_ID('dbo.produit','U') IS NOT NULL DROP TABLE dbo.produit;
IF OBJECT_ID('dbo.territory','U') IS NOT NULL DROP TABLE dbo.territory;
IF OBJECT_ID('dbo.DateDim','U') IS NOT NULL DROP TABLE dbo.DateDim;

-- Create dimension tables
PRINT 'Creating dbo.credit_card...';
CREATE TABLE dbo.credit_card (
    CreditCardID NUMERIC(18,0) NOT NULL PRIMARY KEY,
    CardType NVARCHAR(50) NULL,
    CardNumber NVARCHAR(25) NULL,
    ExpMonth TINYINT NULL,
    ExpYear SMALLINT NULL,
    ModifiedDate DATETIME NULL
);

PRINT 'Creating dbo.customer...';
CREATE TABLE dbo.customer (
    newCustomerID NUMERIC(18,0) NOT NULL PRIMARY KEY,
    newBusinessEntityID NUMERIC(18,0) NULL,
    newTerritoryID NUMERIC(18,0) NULL,
    newPersonID NUMERIC(18,0) NULL,
    rowguid UNIQUEIDENTIFIER NULL,
    LastName NVARCHAR(50) NULL,
    FirstName NVARCHAR(50) NULL,
    Title NVARCHAR(8) NULL,
    NameStyle BIT NULL,
    AccountNumber VARCHAR(10) NULL,
    PersonType NVARCHAR(2) NULL
);

PRINT 'Creating dbo.DateDim...';
CREATE TABLE dbo.DateDim (
    FullDate DATETIME NOT NULL PRIMARY KEY,
    [Year] INT NOT NULL,
    Quarter INT NOT NULL,
    QuarterName NVARCHAR(20) NULL,
    [Month] INT NOT NULL,
    MonthName NVARCHAR(20) NULL,
    [Week] INT NOT NULL,
    [Day] INT NOT NULL,
    DayName NVARCHAR(20) NULL,
    IsWeekend BIT NOT NULL
);

PRINT 'Creating dbo.produit...';
CREATE TABLE dbo.produit (
    ProductID NUMERIC(18,0) NOT NULL PRIMARY KEY,
    [Name] NVARCHAR(50) NULL,
    ProductNumber NVARCHAR(25) NULL,
    MakeFlag BIT NULL,
    FinishedGoodsFlag BIT NULL,
    Color NVARCHAR(15) NULL,
    SafetyStockLevel SMALLINT NULL,
    ReorderPoint SMALLINT NULL,
    StandardCost DECIMAL(18,2) NULL,
    ListPrice DECIMAL(18,2) NULL,
    Size NVARCHAR(5) NULL,
    SizeUnitMeasureCode NVARCHAR(3) NULL,
    WeightUnitMeasureCode NVARCHAR(3) NULL,
    Weight DECIMAL(10,2) NULL,
    DaysToManufacture INT NULL,
    ProductLine NVARCHAR(2) NULL,
    [Class] NVARCHAR(2) NULL,
    Style NVARCHAR(2) NULL,
    ProductSubcategoryID INT NULL,
    ProductModelID INT NULL,
    SellStartDate DATETIME NULL,
    SellEndDate DATETIME NULL,
    DiscontinuedDate DATETIME NULL,
    rowguid UNIQUEIDENTIFIER NULL,
    ModifiedDate DATETIME NULL
);

PRINT 'Creating dbo.territory...';
CREATE TABLE dbo.territory (
    TerritoryID NUMERIC(18,0) NOT NULL PRIMARY KEY,
    [Name] NVARCHAR(50) NULL,
    CountryRegionCode NVARCHAR(3) NULL,
    [Group] NVARCHAR(50) NULL,
    SalesYTD DECIMAL(18,2) NULL,
    SalesLastYear DECIMAL(18,2) NULL,
    CostYTD DECIMAL(18,2) NULL,
    CostLastYear DECIMAL(18,2) NULL,
    rowguid UNIQUEIDENTIFIER NULL,
    ModifiedDate DATETIME NULL
);

-- Create Fact table (with PK and FKs referencing dimensions)
PRINT 'Creating dbo.Fact_sales...';
CREATE TABLE dbo.Fact_sales (
    newProductID NUMERIC(18,0) NULL,
    newSalesOrderDetailID NUMERIC(18,0) NOT NULL,
    newSalesOrderID NUMERIC(18,0) NOT NULL,
    newShipMethodID NUMERIC(18,0) NULL,
    newSalesPersonID NUMERIC(18,0) NULL,
    newTerritoryID NUMERIC(18,0) NULL,
    newCreditCardID NUMERIC(18,0) NULL,
    CarrierTrackingNumber NVARCHAR(25) NULL,
    OrderQty SMALLINT NULL,
    UnitPrice DECIMAL(18,2) NULL,
    UnitPriceDiscount DECIMAL(18,2) NULL,
    LineTotal DECIMAL(18,2) NULL,
    rowguid UNIQUEIDENTIFIER NULL,
    DueDate DATETIME NULL,
    ShipDate DATETIME NULL,
    OrderDate DATETIME NULL,
    CONSTRAINT PK_Fact_sales PRIMARY KEY (newSalesOrderID, newSalesOrderDetailID),
    CONSTRAINT FK_Fact_sales_produit FOREIGN KEY (newProductID) REFERENCES dbo.produit(ProductID),
    CONSTRAINT FK_Fact_sales_credit_card FOREIGN KEY (newCreditCardID) REFERENCES dbo.credit_card(CreditCardID),
    CONSTRAINT FK_Fact_sales_territory FOREIGN KEY (newTerritoryID) REFERENCES dbo.territory(TerritoryID),
    CONSTRAINT FK_Fact_sales_customer FOREIGN KEY (newSalesPersonID) REFERENCES dbo.customer(newCustomerID),
    CONSTRAINT FK_Fact_sales_DateDim FOREIGN KEY (OrderDate) REFERENCES dbo.DateDim(FullDate)
);

-- Additional FK: customer.newTerritoryID -> territory.TerritoryID
ALTER TABLE dbo.customer
    ADD CONSTRAINT FK_customer_territory FOREIGN KEY (newTerritoryID) REFERENCES dbo.territory(TerritoryID);

PRINT '*** END create_sales_schema.sql ***';
