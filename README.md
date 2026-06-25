# AdventureWorks Sales BI

End-to-end business intelligence solution for AdventureWorks sales analytics, built on the Microsoft BI stack (SSIS + SSAS Multidimensional + Power BI).

## Project Overview

This solution delivers sales performance analytics by extracting, transforming, and loading data from the **AdventureWorks2022** transactional database into a dedicated **Sales** data warehouse, serving an **SSAS Multidimensional OLAP cube** queried by **Power BI**.

## Power BI Demo

https://github.com/user-attachments/assets/fd300920-f47b-4343-8f57-944daca55c95

**Layers:**

- **SSIS (ETL Layer)** — `projet_sales/` — Extracts from `AdventureWorks2022`, transforms (data conversion, lookup, merge join), and loads dimension/fact tables into the `Sales` data warehouse.
- **SSAS (Semantic / OLAP Layer)** — `projet_sales_cube/` — Multidimensional cube (MOLAP) defining dimensions, measure groups, hierarchies, and MDX calculated members for analytical queries.
- **Power BI (Reporting Layer)** — `AdventureWorks.pbix` — Report connected to the SSAS cube for sales analysis.

## Data Architecture Overview

```
AdventureWorks2022 (Source)
    │
    ▼
SSIS Package (Package.dtsx)
    │
    ├── DFT_CreditCard_Dimension ──────┐
    ├── DFT_Customer_Dimension  ───────┤
    ├── DFT_Product_Dimension   ───────┤ (parallel dimension loads)
    ├── DFT_Territory_Dimension ───────┤
    │                                  │
    │        ▼ (precedence: all dimensions succeed)
    │
    ├── DFT_Sales_Fact (depends on dimension loads)
    │
    ▼
Sales Database (dbo schema)
    │
    ▼
SSAS Multidimensional Cube (AdventureWorks Sales Cube)
    │
    ▼
Power BI (AdventureWorks.pbix)
```

### Source System

**AdventureWorks2022** on `AFFECTUM\MSSQLSERVER2`, accessed via OLE DB (`AW_Source` connection). Tables used:

| Source Schema | Tables |
|---|---|
| `Sales` | `CreditCard`, `Customer`, `SalesTerritory`, `SalesOrderHeader`, `SalesOrderDetail` |
| `Person` | `Person` |
| `Production` | `Product` |

### Target Data Warehouse

**Database:** `Sales` on `AFFECTUM\MSSQLSERVER2` (connection `Sales_Dest`).

Schema defined in `/projet_sales/projet_sales/sql/create_sales_schema.sql` and type-aligned in `/projet_sales/projet_sales/sql/fix_target_types.sql`.

### ETL Flow

SSIS package (`Package.dtsx`) contains a **single Control Flow** with **5 parallel Data Flow Tasks** for dimension tables and **1 sequential Data Flow Task** for the fact table:

| Data Flow Task | Precedence | Source | Destination | Key Transformations |
|---|---|---|---|---|
| `DFT_CreditCard_Dimension` | → Sales_Fact | `Sales.CreditCard` | `dbo.credit_card` | Data Conversion (int→numeric), Lookup (dedup via `SELECT CreditCardID FROM dbo.credit_card`) |
| `DFT_Customer_Dimension` | → Sales_Fact | `Sales.Customer` + `Person.Person` | `dbo.customer` | Data Conversions, Sort (×2), Merge Join (INNER on BusinessEntityID) |
| `DFT_Product_Dimension` | → Sales_Fact | `Production.Product` | `dbo.produit` | Data Conversion |
| `DFT_Territory_Dimension` | → Sales_Fact | `Sales.SalesTerritory` | `dbo.territory` | Data Conversion, Lookup (dedup via `SELECT TerritoryID FROM dbo.territory`) |
| `DFT_Sales_Fact` | — | `Sales.SalesOrderHeader` + `Sales.SalesOrderDetail` | `dbo.Fact_sales` | Merge Join (order header + detail), Derived Column (OrderDateKey, DueDateKey, ShipDateKey), Data Conversions |

**Control Flow constraints:** All dimension tasks (`DFT_CreditCard_Dimension`, `DFT_Customer_Dimension`, `DFT_Product_Dimension`, `DFT_Territory_Dimension`) run in parallel. `DFT_Sales_Fact` waits for all four to complete (AND constraint).

**Load strategy:** Full load (no incremental load logic visible). Fast Load with `TABLOCK, CHECK_CONSTRAINTS` on OLE DB destinations. No explicit error handling or logging beyond component-level error outputs (`FailComponent` on error).

### SSAS Cube Structure

**Cube:** `AdventureWorks Sales Cube` — Multidimensional, MOLAP storage, Regular processing.

#### Dimensions (6)

| Dimension | Source Table | Key Attribute | Attributes | Hierarchy |
|---|---|---|---|---|
| Dim Date | `dbo_DimDate` (view, filter: `YearNum BETWEEN 2010 AND 2015`) | `DateKey` (int) | `FullDate`, `YearNum`, `QuarterNum`, `MonthNum`, `MonthName`, `DayOfMonth`, `DayName` | `YearNum` → `QuarterNum` → `MonthNum` → `MonthName` → `FullDate` |
| Customer | `dbo.customer` | `newCustomerID` (numeric) | `FirstName`, `LastName`, `PersonType`, `AccountNumber`, `newTerritoryID` | — |
| Produit | `dbo.produit` | `ProductID` (numeric) | `Name` (Product Category), `Color`, `Size`, `Class`, `ProductSubcategoryID`, `Name 1` | `Name` → `ProductSubcategoryID` → `ProductID` |
| Territory | `dbo.territory` | `TerritoryID` (numeric) | `Name`, `CountryRegionCode`, `Group` | — |
| Credit Card | `dbo.credit_card` | `CreditCardID` (numeric) | `CardType`, `CardNumber` | — |
| Fact Sales (degenerate) | `dbo.Fact_sales` | `newSalesOrderID` + `newSalesOrderDetailID` | Foreign key attributes (OrderDateKey, NewProductID, etc.) hidden | — |

**Date dimension roles** (3 role-playing dimensions, all from Dim Date): `Order Date`, `Ship Date`, `Due Date`.

#### Measure Group: Fact Sales

| Measure | Source Column | Data Type |
|---|---|---|
| New Sales Person ID | `newSalesPersonID` | Double |
| Order Qty | `OrderQty` | Integer |
| Unit Price | `UnitPrice` | Double |
| Line Total | `LineTotal` | Double |

#### MDX Calculated Members

Defined in the cube's MdxScript (`AdventureWorks Sales Cube.cube`):

| Calculated Member | Formula | Format |
|---|---|---|
| `Total_Quantity` | `SUM(NONEMPTY([Fact Sales].[New Sales Order ID].Members, [Measures].[Order Qty]))` | #,# |
| `Order_Count` | `COUNT(NONEMPTY([Fact Sales].[New Sales Order ID].Members, [Measures].[Order Qty]))` | #,# |
| `Avg_Order_Value` | `[Line Total] / [Order_Count]` | Currency |
| `Previous_Year_Sales` | `ParallelPeriod([Order Date].[Hierarchy].[Year Num], 1)` on `[Line Total]` | Currency |
| `YoY_Growth` | `IIF([Previous_Year_Sales] = 0, NULL, ([Line Total] - [Previous_Year_Sales]) / [Previous_Year_Sales])` | Percent |
| `YTD_Sales_Order_Date` | `PeriodsToDate([Order Date].[Year Num])` on `[Line Total]` | Currency |
| `YTD_Sales_Ship_Date` | `PeriodsToDate([Ship Date].[Year Num])` on `[Line Total]` | Currency |
| `YTD_Sales_Monthly` | `PeriodsToDate([Order Date].[Year Num])` on `[Line Total]` | Currency |
| `Avg_Unit_Price` | `[Unit Price] / [Order_Count]` | Currency |

No KPIs are defined in the cube. No explicit aggregations or partition strategy beyond a single default partition.

### Power BI

`AdventureWorks.pbix` — file present at repository root. Internal report structure (pages, visuals, measures, connection mode) not inspectable from available metadata.

## Technologies and Dependencies

| Technology | Version Evidence | Role |
|---|---|---|
| **SQL Server Integration Services** | `LastModifiedProductVersion="16.0.5467.0"` (SSIS 2019 / VS 2019) | ETL orchestration |
| **SQL Server Analysis Services (Multidimensional)** | `ProductVersion="15.0.19623.0"` (VS 2017 SSDT) | OLAP cube |
| **SQL Server** | Instance `AFFECTUM\MSSQLSERVER2` | Source + data warehouse |
| **Power BI** | File: `AdventureWorks.pbix` | Reporting |
| **MDX** | `AdventureWorks Sales Cube.cube` — 9 calculated members | Cube calculations |
| **DAX** | Not found in inspected files | — |
| **Visual Studio SSDT** | `.dtproj` / `.dwproj` project files | Development |

- [SSIS Documentation](https://learn.microsoft.com/en-us/sql/integration-services/sql-server-integration-services)
- [SSAS Multidimensional Documentation](https://learn.microsoft.com/en-us/analysis-services/multidimensional-models/ssas-multidimensional-models)
- [Power BI Documentation](https://learn.microsoft.com/en-us/power-bi/)
- [SQL Server Documentation](https://learn.microsoft.com/en-us/sql/)

## Notable Implementation Techniques

- **ETL Pipeline Orchestration** — SSIS Control Flow with parallel dimension loads and sequential fact load via precedence constraints (`LogicalAnd="True"`).
- **Data Type Alignment** — Data Conversion transformations convert source `int` columns to `DT_NUMERIC(18,0)` to match target schema. Script `/projet_sales/projet_sales/sql/fix_target_types.sql` documents the type alignment strategy.
- **Lookup for SCD-style Deduplication** — `DFT_CreditCard_Dimension` and `DFT_Territory_Dimension` use Lookup transformations against the target dimension tables to skip already-loaded records (no-match output feeds the destination).
- **Merge Join for Customer** — `DFT_Customer_Dimension` merges `Sales.Customer` (filtered: `PersonID IS NOT NULL`) with `Person.Person` (filtered: `PersonType IN ('SC', 'IN', 'SP')`) using INNER Merge Join, producing the denormalized `dbo.customer` dimension.
- **Merge Join for Fact Table** — `DFT_Sales_Fact` joins `Sales.SalesOrderHeader` and `Sales.SalesOrderDetail` via Merge Join, derives date keys (`OrderDateKey`, `DueDateKey`, `ShipDateKey`) via Derived Column transformation, and loads into `dbo.Fact_sales`.
- **Star Schema** — Fact table with foreign keys to dimensions: `produit`, `credit_card`, `territory`, `customer`, `DateDim`. Defined in `/projet_sales/projet_sales/sql/create_sales_schema.sql`.
- **Role-Playing Date Dimension** — Single Dim Date table used as 3 separate dimensions in the cube: Order Date, Ship Date, Due Date.
- **MDX Calculated Members** — 9 calculated members in the cube providing order metrics, YoY growth, and YTD aggregation without requiring client-side DAX.
- **Product Hierarchy** — `Produit` dimension defines a user hierarchy: `Product Category` → `Product Subcategory ID` → `Product ID`.

## Project Structure

```
/
├── AdventureWorks.pbix                          # Power BI report
├── projet_sales_cube/                           # SSAS Multidimensional project
│   ├── AdventureWorks_Cube.sln                  # Solution file
│   └── projet_sales_cube/
│       ├── AdventureWorks_Cube.dwproj           # SSAS project file (VS 2017)
│       ├── AdventureWorks Sales Cube.cube       # Cube definition (dimensions, measures, MDX)
│       ├── AdventureWorks Sales Cube.partitions # Single partition definition
│       ├── AdventureWorks_DSV.dsv               # Data source view (6 tables/views)
│       ├── AdventureWorks_Sales.ds              # Data source (Sales database)
│       ├── projet_sales_cube.database           # Database definition
│       ├── Dim Date.dim                         # Broken dimension file
│       ├── Dim Date 1.dim                       # Valid Dim Date dimension
│       ├── Customer.dim                         # Customer dimension
│       ├── Produit.dim                          # Product dimension with hierarchy
│       ├── Territory.dim                        # Broken dimension file
│       ├── Territory 1.dim                      # Valid Territory dimension
│       ├── Credit Card.dim                      # Broken dimension file
│       ├── Credit Card 1.dim                    # Valid Credit Card dimension
│       └── Fact Sales.dim                       # Degenerate dimension (Sales Order)
├── projet_sales/                                # SSIS ETL project
│   ├── AdventureWorks_ETL.sln                   # Solution file
│   └── projet_sales/
│       ├── AdventureWorks_ETL.dtproj            # SSIS project file (VS 2019)
│       ├── Package.dtsx                         # Single package (5 DFTs + control flow)
│       ├── Project.params                       # Empty project parameters
│       ├── projet_sales.database                # SSISDB deployment file
│       └── sql/
│           ├── create_sales_schema.sql          # Target schema DDL (tables + FKs)
│           └── fix_target_types.sql             # ALTER scripts for type alignment
```

## Development Notes

- **SSIS Deployment** — Deploy `Package.dtsx` to SSISDB catalog or execute via `dtExec`. Connection managers `AW_Source` and `Sales_Dest` target `AFFECTUM\MSSQLSERVER2`. Update connection strings for non-development environments.
- **SSAS Deployment** — Deploy `AdventureWorks_Cube.dwproj` from Visual Studio SSDT (2017) to the target Analysis Services instance. Process the cube (ProcessFull or ProcessDefault) after data warehouse load. Cube state is `Unprocessed`.
- **Database Setup** — Run `/projet_sales/projet_sales/sql/create_sales_schema.sql` on the `Sales` database. Run `/projet_sales/projet_sales/sql/fix_target_types.sql` to align column types with SSIS metadata.
- **Power BI** — Open `AdventureWorks.pbix` in Power BI Desktop. Connection mode and live connection details are embedded in the `.pbix` file.
- **SQL Server Instance** — All connections reference `AFFECTUM\MSSQLSERVER2` with Integrated Security (`SSPI`). Impersonation account: `Aziz`.
