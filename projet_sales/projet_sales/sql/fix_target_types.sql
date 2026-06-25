-- Script: fix_target_types.sql
-- Purpose: Align target database column types with SSIS package metadata to avoid DT_* type mismatches.
-- Run this against the Sales database. Test in a dev environment and take backups before applying to production.

/*
Notes:
- SSIS lookups and destinations expect many ID columns as DT_NUMERIC(18,0) (mapped to DECIMAL(18,0)/NUMERIC(18,0)).
- SSIS uses DT_WSTR for many textual columns (unicode); those should be NVARCHAR.
- Some pipeline columns are DT_STR (non-unicode) and should remain VARCHAR.
- If ALTER TABLE fails due to PK/constraints, drop constraints, run the ALTERs, then recreate constraints.
*/

PRINT '*** BEGIN: fix_target_types.sql ***';

-- CREDIT_CARD
PRINT 'Altering dbo.credit_card...';
ALTER TABLE dbo.credit_card ALTER COLUMN CreditCardID NUMERIC(18,0) NOT NULL;
ALTER TABLE dbo.credit_card ALTER COLUMN CardType NVARCHAR(50) NULL;
ALTER TABLE dbo.credit_card ALTER COLUMN CardNumber NVARCHAR(25) NULL;
ALTER TABLE dbo.credit_card ALTER COLUMN ExpMonth TINYINT NULL;
ALTER TABLE dbo.credit_card ALTER COLUMN ExpYear SMALLINT NULL;
ALTER TABLE dbo.credit_card ALTER COLUMN ModifiedDate DATETIME NULL;

-- CUSTOMER
PRINT 'Altering dbo.customer...';
ALTER TABLE dbo.customer ALTER COLUMN newCustomerID NUMERIC(18,0) NOT NULL;
ALTER TABLE dbo.customer ALTER COLUMN newBusinessEntityID NUMERIC(18,0) NULL;
ALTER TABLE dbo.customer ALTER COLUMN newTerritoryID NUMERIC(18,0) NULL;
ALTER TABLE dbo.customer ALTER COLUMN newPersonID NUMERIC(18,0) NULL;
ALTER TABLE dbo.customer ALTER COLUMN rowguid UNIQUEIDENTIFIER NULL;
ALTER TABLE dbo.customer ALTER COLUMN LastName NVARCHAR(50) NULL;
ALTER TABLE dbo.customer ALTER COLUMN FirstName NVARCHAR(50) NULL;
ALTER TABLE dbo.customer ALTER COLUMN Title NVARCHAR(8) NULL;
ALTER TABLE dbo.customer ALTER COLUMN NameStyle BIT NULL;
ALTER TABLE dbo.customer ALTER COLUMN AccountNumber VARCHAR(10) NULL; -- source is DT_STR (non-unicode)
ALTER TABLE dbo.customer ALTER COLUMN PersonType NVARCHAR(2) NULL;

-- DATEDIM
PRINT 'Altering dbo.DateDim...';
ALTER TABLE dbo.DateDim ALTER COLUMN FullDate DATETIME NOT NULL;
ALTER TABLE dbo.DateDim ALTER COLUMN [Year] INT NOT NULL;
ALTER TABLE dbo.DateDim ALTER COLUMN Quarter INT NOT NULL;
ALTER TABLE dbo.DateDim ALTER COLUMN QuarterName NVARCHAR(20) NULL;
ALTER TABLE dbo.DateDim ALTER COLUMN [Month] INT NOT NULL;
ALTER TABLE dbo.DateDim ALTER COLUMN MonthName NVARCHAR(20) NULL;
ALTER TABLE dbo.DateDim ALTER COLUMN [Week] INT NOT NULL;
ALTER TABLE dbo.DateDim ALTER COLUMN [Day] INT NOT NULL;
ALTER TABLE dbo.DateDim ALTER COLUMN DayName NVARCHAR(20) NULL;
ALTER TABLE dbo.DateDim ALTER COLUMN IsWeekend BIT NOT NULL;

-- PRODUIT (product)
PRINT 'Altering dbo.produit...';
ALTER TABLE dbo.produit ALTER COLUMN ProductID NUMERIC(18,0) NOT NULL;
ALTER TABLE dbo.produit ALTER COLUMN [Name] NVARCHAR(50) NULL;
ALTER TABLE dbo.produit ALTER COLUMN ProductNumber NVARCHAR(25) NULL;
ALTER TABLE dbo.produit ALTER COLUMN MakeFlag BIT NULL;
ALTER TABLE dbo.produit ALTER COLUMN FinishedGoodsFlag BIT NULL;
ALTER TABLE dbo.produit ALTER COLUMN Color NVARCHAR(15) NULL;
ALTER TABLE dbo.produit ALTER COLUMN SafetyStockLevel SMALLINT NULL;
ALTER TABLE dbo.produit ALTER COLUMN ReorderPoint SMALLINT NULL;
ALTER TABLE dbo.produit ALTER COLUMN StandardCost DECIMAL(18,2) NULL;
ALTER TABLE dbo.produit ALTER COLUMN ListPrice DECIMAL(18,2) NULL;
ALTER TABLE dbo.produit ALTER COLUMN Size NVARCHAR(5) NULL;
ALTER TABLE dbo.produit ALTER COLUMN SizeUnitMeasureCode NVARCHAR(3) NULL;
ALTER TABLE dbo.produit ALTER COLUMN WeightUnitMeasureCode NVARCHAR(3) NULL;
ALTER TABLE dbo.produit ALTER COLUMN Weight DECIMAL(10,2) NULL;
ALTER TABLE dbo.produit ALTER COLUMN DaysToManufacture INT NULL;
ALTER TABLE dbo.produit ALTER COLUMN ProductLine NVARCHAR(2) NULL;
ALTER TABLE dbo.produit ALTER COLUMN [Class] NVARCHAR(2) NULL;
ALTER TABLE dbo.produit ALTER COLUMN Style NVARCHAR(2) NULL;
ALTER TABLE dbo.produit ALTER COLUMN ProductSubcategoryID INT NULL;
ALTER TABLE dbo.produit ALTER COLUMN ProductModelID INT NULL;
ALTER TABLE dbo.produit ALTER COLUMN SellStartDate DATETIME NULL;
ALTER TABLE dbo.produit ALTER COLUMN SellEndDate DATETIME NULL;
ALTER TABLE dbo.produit ALTER COLUMN DiscontinuedDate DATETIME NULL;
ALTER TABLE dbo.produit ALTER COLUMN rowguid UNIQUEIDENTIFIER NULL;
ALTER TABLE dbo.produit ALTER COLUMN ModifiedDate DATETIME NULL;

-- TERRITORY
PRINT 'Altering dbo.territory...';
ALTER TABLE dbo.territory ALTER COLUMN TerritoryID NUMERIC(18,0) NOT NULL;
ALTER TABLE dbo.territory ALTER COLUMN [Name] NVARCHAR(50) NULL;
ALTER TABLE dbo.territory ALTER COLUMN CountryRegionCode NVARCHAR(3) NULL;
ALTER TABLE dbo.territory ALTER COLUMN [Group] NVARCHAR(50) NULL;
ALTER TABLE dbo.territory ALTER COLUMN SalesYTD DECIMAL(18,2) NULL;
ALTER TABLE dbo.territory ALTER COLUMN SalesLastYear DECIMAL(18,2) NULL;
ALTER TABLE dbo.territory ALTER COLUMN CostYTD DECIMAL(18,2) NULL;
ALTER TABLE dbo.territory ALTER COLUMN CostLastYear DECIMAL(18,2) NULL;
ALTER TABLE dbo.territory ALTER COLUMN rowguid UNIQUEIDENTIFIER NULL;
ALTER TABLE dbo.territory ALTER COLUMN ModifiedDate DATETIME NULL;

-- FACT_SALES
PRINT 'Altering dbo.Fact_sales...';
ALTER TABLE dbo.Fact_sales ALTER COLUMN newProductID NUMERIC(18,0) NULL;
ALTER TABLE dbo.Fact_sales ALTER COLUMN newSalesOrderDetailID NUMERIC(18,0) NULL;
ALTER TABLE dbo.Fact_sales ALTER COLUMN newSalesOrderID NUMERIC(18,0) NULL;
ALTER TABLE dbo.Fact_sales ALTER COLUMN newShipMethodID NUMERIC(18,0) NULL;
ALTER TABLE dbo.Fact_sales ALTER COLUMN newSalesPersonID NUMERIC(18,0) NULL;
ALTER TABLE dbo.Fact_sales ALTER COLUMN newTerritoryID NUMERIC(18,0) NULL;
ALTER TABLE dbo.Fact_sales ALTER COLUMN newCreditCardID NUMERIC(18,0) NULL;
ALTER TABLE dbo.Fact_sales ALTER COLUMN CarrierTrackingNumber NVARCHAR(25) NULL;
ALTER TABLE dbo.Fact_sales ALTER COLUMN OrderQty SMALLINT NULL;
ALTER TABLE dbo.Fact_sales ALTER COLUMN UnitPrice DECIMAL(18,2) NULL;
ALTER TABLE dbo.Fact_sales ALTER COLUMN UnitPriceDiscount DECIMAL(18,2) NULL;
ALTER TABLE dbo.Fact_sales ALTER COLUMN LineTotal DECIMAL(18,2) NULL;
ALTER TABLE dbo.Fact_sales ALTER COLUMN rowguid UNIQUEIDENTIFIER NULL;
ALTER TABLE dbo.Fact_sales ALTER COLUMN DueDate DATETIME NULL;
ALTER TABLE dbo.Fact_sales ALTER COLUMN ShipDate DATETIME NULL;
ALTER TABLE dbo.Fact_sales ALTER COLUMN OrderDate DATETIME NULL;

PRINT '*** END: fix_target_types.sql ***';

-- After running this script, open the SSIS package in SSDT and:
-- 1) Refresh metadata on OLE DB Destinations and Lookups (Advanced Editor -> Refresh).
-- 2) Re-map the lookup input to the converted columns if needed.
-- 3) Validate the package.

-- IMPORTANT: If ALTER TABLE fails due to constraints (PKs, FKs), you'll need to drop the constraint, run the ALTER, then recreate the constraint. Do this only if you understand the impact on your environment.
