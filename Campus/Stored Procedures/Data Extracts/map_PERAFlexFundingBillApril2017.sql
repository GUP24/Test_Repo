IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[map_PERAFlexFundingBillApril2017]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].map_PERAFlexFundingBillApril2017
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.map_PERAFlexFundingBillApril2017

AS


/**********************************************************************************************************************************************
--ProcedureName	: map_PERAFlexFundingBillNewAndOldRates
	-- Purpose	: Created for CoPERA - DE-04
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 3/3/2005

	-- Modifications:
	
Date			Name			Description

2/15/17			Larry Huse		Created new one from copy of map_PERAFlexFundingBillNewAndOldRates

**********************************************************************************************************************************************/

-- Begin Test Data
-- End Test Data

-- Begin Variable Declaration
DECLARE @tblFlexFundingSums Table(
	ProductsID int,
	OrgFieldValue char(11),
	AllocationAmount decimal(18,2),
	Lives int,
	Volume decimal(18,2),
	eeClassID int,
	CalculatedVolume int)

DECLARE @tblPlan1 Table(
	ProcessOrder int identity(1,1),
	ProductsID int,
	PersonsID int,
	OptionsID int,
	CoverageChangeDate smalldatetime,
	OrgFieldValue char(11),
	AllocationAmount decimal(18,2),
	Volume decimal(18,2),
	eeClassID int,
	PaidThroughDate smalldatetime,
	CalculatedVolume int)

declare @activeAndInactiveCost decimal(18,2)
declare @retireeCost decimal(18,2)

DECLARE @intPlan1ID int

DECLARE @intEmployersID int, @strDirectBill char(11), @strPayrollBill char(11),
 	@intPersonsID int, @intOptionsID int, @dtEffDate smalldatetime, @intAge int,
	@intRecord int, @intCount int, @dtReferenceDate smalldatetime, @strAgeBand varchar(5)
DECLARE @dtPlan1ReferenceDate	smalldatetime, @dtPaidThroughDate smalldatetime, @Rate int
-- End Variable Declaration

-- Begin Variable Initilization

select @activeAndInactiveCost = 7.75
select @retireeCost = 10.28

SET @intPlan1ID = 1245


SET @intEmployersID = 68
SET @strDirectBill = 'Direct Bill'
SET @strPayrollBill = 'Payroll Bil'
SET @intRecord = 1
SET @dtReferenceDate = getdate()
SET @dtPlan1ReferenceDate = '4/1/2017'

if (getdate() < @dtPlan1ReferenceDate)
	SET @dtPlan1ReferenceDate = dateadd(month,-1,@dtPlan1ReferenceDate) -- For RT Testing purpose
	
-- End Variable Initilization

BEGIN
	SET NOCOUNT ON
	
	--Changed the dates to consider #allocations for Plan1
	INSERT 	INTO @tblPlan1 (ProductsID,PersonsID,OptionsID,CoverageChangeDate,OrgFieldValue,AllocationAmount,Volume, eeClassID, PaidThroughDate, CalculatedVolume)
	SELECT 	pa.ProductsID,p.PersonsID,pc.OptionsID,pc.CoverageChangeDate,substring(ofv.OrgFieldValue,1,11),
		AllocationAmount,Volume, p.eeClassID, pa.PaidThroughDate,
			case
				when AllocationAmount in (6.50, 7.75, 10.28)
					then 1
				when AllocationAmount in (13, 15.50, 20.56)
					then 2
				when AllocationAmount in (19.50, 23.25, 30.84)
					then 3
				when AllocationAmount in (26, 31, 41.12)
					then 4
			end
	FROM 	Persons p
		INNER JOIN (PremiumAllocation pa INNER JOIN PersonCoverage pc 
				ON pa.PersonsID = pc.PersonsID AND pa.ProductsID = pc.ProductsID)
			ON p.PersonsID = pa.PersonsID
		INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
			ON p.PersonsID = pov.PersonsID
	WHERE	p.EmployersID = @intEmployersID

		and pa.PaidThroughDate > '20170331'
		-- Paid through date is end of previous month
		AND (pa.PaidThroughDate = DATEADD(dd,-1,DATEADD(mm,DATEDIFF(mm,0,getdate()),0))
			-- Paid through date is earlier than end of previous month and record was added between
			-- 17th of last month and 16th of current month
			OR (pa.PaidThroughDate < DATEADD(dd,-1,DATEADD(mm,DATEDIFF(mm,0,getdate()),0)) 
				AND convert(varchar,pa.DataChangeDate,101) BETWEEN 
					DATEADD(dd,16,DATEADD(mm,-1,DATEADD(mm,DATEDIFF(mm,0,getdate()),0)))
					AND DATEADD(dd,15,DATEADD(mm,DATEDIFF(mm,0,getdate()),0))))
		AND pa.ProductsID = 1245

	--INSERT Plan 1 INTO @tblFlexFundingSums
	INSERT INTO @tblFlexFundingSums
	SELECT 	ProductsID,OrgFieldValue,sum(AllocationAmount),count(*),sum(Volume),	eeClassID, sum(CalculatedVolume)
	FROM 	@tblPlan1
	GROUP BY ProductsID,OrgFieldValue,eeClassID
	
	-- Add zero values for plan/orgFieldValue/AgeBand/Rate if there are no records with those values for plan 1
	-- Old Rate: 1,3,4,5,6; New Rate: 2,7,8,9,10
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan1ID and OrgFieldValue = @strPayrollBill and eeClassID = 1)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan1ID,@strPayrollBill,0,0,0,1,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan1ID and OrgFieldValue = @strDirectBill and eeClassID = 21)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan1ID,@strDirectBill,0,0,0,21,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan1ID and OrgFieldValue = @strPayrollBill and eeClassID = 22)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan1ID,@strPayrollBill,0,0,0,22,0)

	SELECT	activePayroll.CalculatedVolume AS [Payroll Billed Plan 1 Total Units/7.75 for Active],
		inactivePayroll.CalculatedVolume AS [Payroll Billed Plan 1 Total Units/7.75 for Inactive],
		retireePayroll.CalculatedVolume AS [Payroll Billed Plan 1 Total Units/10.28 for Retiree],
		activeDirect.CalculatedVolume AS [Direct Billed Plan 1 Total Units/7.75 for Active],
		inactiveDirect.CalculatedVolume AS [Direct Billed Plan 1 Total Units/7.75 for Inactive],
		retireeDirect.CalculatedVolume AS [Direct Billed Plan 1 Total Units/10.28 for Retiree]

	--SELECT	cast(activePayroll.AllocationAmount/@activeAndInactiveCost as int) AS [Payroll Billed Plan 1 Total Units/7.75 for Active],
	--	cast(inactivePayroll.AllocationAmount/@activeAndInactiveCost as int) AS [Payroll Billed Plan 1 Total Units/7.75 for Inactive],
	--	cast(retireePayroll.AllocationAmount/@retireeCost as int) AS [Payroll Billed Plan 1 Total Units/10.28 for Retiree],
	--	cast(activeDirect.AllocationAmount/@activeAndInactiveCost as int) AS [Direct Billed Plan 1 Total Units/7.75 for Active],
	--	cast(inactiveDirect.AllocationAmount/@activeAndInactiveCost as int) AS [Direct Billed Plan 1 Total Units/7.75 for Inactive],
	--	cast(retireeDirect.AllocationAmount/@retireeCost as int) AS [Direct Billed Plan 1 Total Units/10.28 for Retiree]
		
	FROM	
		@tblFlexFundingSums inactivePayroll,
		@tblFlexFundingSums retireePayroll,
		@tblFlexFundingSums activePayroll,
				
		@tblFlexFundingSums inactiveDirect,
		@tblFlexFundingSums retireeDirect,
		@tblFlexFundingSums activeDirect

	WHERE	
		inactivePayroll.ProductsID = @intPlan1ID and inactivePayroll.OrgFieldValue = @strPayrollBill and inactivePayroll.eeClassID = 22
		and retireePayroll.ProductsID = @intPlan1ID and retireePayroll.OrgFieldValue = @strPayrollBill and retireePayroll.eeClassID = 21
		and activePayroll.ProductsID = @intPlan1ID and activePayroll.OrgFieldValue = @strPayrollBill and activePayroll.eeClassID = 1

		and inactiveDirect.ProductsID = @intPlan1ID and inactiveDirect.OrgFieldValue = @strDirectBill and inactiveDirect.eeClassID = 22
		and retireeDirect.ProductsID = @intPlan1ID and retireeDirect.OrgFieldValue = @strDirectBill and retireeDirect.eeClassID = 21
		and activeDirect.ProductsID = @intPlan1ID and activeDirect.OrgFieldValue = @strDirectBill and activeDirect.eeClassID = 1
		
END





SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 

