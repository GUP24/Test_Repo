if exists (SELECT * FROM sysobjects WHERE id = object_id(N'[dbo].[task_DI_CalculateUnivLifeChild]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[task_DI_CalculateUnivLifeChild]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE Procedure dbo.task_DI_CalculateUnivLifeChild

AS
/***********************************************************************************
MODIFICATION HISTORY

    02/20/2002    kbeke    Calculate Rollup Costs of Universal Life for Children Product

    04/03/2002    kbeke    updating for Campus v4.0

    06/19/2002    kbeke    ttweb 1763: "Please update the DI Universal Life for Child script to run nightly. 
        So calc child age, calc cost for ea child, etc. nightly so that correct costs based on costs table show on Campus."
    
    08/26/2002    kbeke    V4.5
    04/03/2003    kbeke    v5.0

exec DI_stp_CalculateUnivLifeChild
***********************************************************************************/
SET NOCOUNT ON

-- Begin variable declaration section
DECLARE @tblDI Table(
	TableName varchar(50),
	TableKey int)

DECLARE @intEmployersID int, @intProductsID int, @intOptionsID int, @intTaxFlag int
-- End variable declaration section

SELECT @intEmployersID = EmployersID FROM Employers WHERE EmployerKey = '54'
SELECT @intProductsID = ProductsID, @intTaxFlag = TaxBasis FROM Products WHERE EmployersID = @intEmployersID and EmployerKey = '19'
SELECT @intOptionsID = OptionsID FROM Options WHERE EmployersID = @intEmployersID and ProductsID = @intProductsID and EmployerKey = '1'

INSERT 	INTO @tblDI (TableName, TableKey)
SELECT 	'PersonCoverage', PersonsCoverageID 
FROM 	PersonCoverage 
WHERE 	OptionsID = @intOptionsID 
        AND (CoverageEndDate IS Null OR datediff(day, CoverageEndDate, getdate()) < 0)
        AND ((@intTaxFlag in (0,2) and PayPeriodCostPost = 0.0)
		OR (@intTaxFlag in (1) and PayPeriodCostPre = 0.0))

INSERT 	INTO @tblDI (TableName, TableKey)
SELECT 	'AppPersonCoverage', AppPersonRecordID 
FROM 	AppPersonCoverage
WHERE 	OptionsID = @intOptionsID 
        AND (CoverageEndDate IS Null OR datediff(day, CoverageEndDate, getdate()) < 0)
        AND ((@intTaxFlag in (0,2) and PayPeriodCostPost = 0.0)
		OR (@intTaxFlag in (1) and PayPeriodCostPre = 0.0))

INSERT 	INTO @tblDI (TableName, TableKey)
SELECT 	'PendingPersCoverage', PendingPersRecordID 
FROM 	PendingPersCoverage
WHERE 	OptionsID = @intOptionsID 
        AND (CoverageEndDate IS Null OR datediff(day, CoverageEndDate, getdate()) < 0)
        AND ((@intTaxFlag in (0,2) and PayPeriodCostPost = 0.0)
		OR (@intTaxFlag in (1) and PayPeriodCostPre = 0.0))

-- Only do this on the Last Day of Annual Enrollment 
If exists (SELECT * FROM OESchedules WHERE EmployersID =  @intEmployersID  and datediff (day, BeginDate, getdate()) >= 0 )   -- Annual Enrollment is open 
	BEGIN
		INSERT 	INTO @tblDI (TableName, TableKey)
		SELECT 	'NextYearPersonCoverage', PersonsCoverageID 
		FROM 	NextYearPersonCoverage
		WHERE 	OptionsID = @intOptionsID 
		        AND (CoverageEndDate IS Null OR datediff(day, CoverageEndDate, getdate()) < 0)
		        AND ((@intTaxFlag in (0,2) and PayPeriodCostPost = 0.0)
				OR (@intTaxFlag in (1) and PayPeriodCostPre = 0.0))

		INSERT 	INTO @tblDI (TableName, TableKey)
        	SELECT 	'NextYearPendingPersCoverage', PersonsCoverageID 
		FROM 	NextYearPendingPersCoverage
		WHERE 	OptionsID = @intOptionsID 
		        AND (CoverageEndDate IS Null OR datediff(day, CoverageEndDate, getdate()) < 0)
		        AND ((@intTaxFlag in (0,2) and PayPeriodCostPost = 0.0)
				OR (@intTaxFlag in (1) and PayPeriodCostPre = 0.0))

	END

SELECT TableName, TableKey FROM @tblDI

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO