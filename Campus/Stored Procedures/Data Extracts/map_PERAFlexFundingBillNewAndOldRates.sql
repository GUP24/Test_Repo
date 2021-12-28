IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[map_PERAFlexFundingBillNewAndOldRates]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[map_PERAFlexFundingBillNewAndOldRates]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.map_PERAFlexFundingBillNewAndOldRates

AS


/**********************************************************************************************************************************************
--ProcedureName	: map_PERAFlexFundingBillNewAndOldRates
	-- Purpose	: Created for CoPERA - DE-04
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 3/3/2005

	-- Modifications:
	
Date			Name			Description
6/24/2005		Carlis Knight		Include all where PTD is end of previous month and where PTD is prior
						to end of previous month and DataChangeDate is between 17th of previous
						month and 16th of current month.
2/21/2013		Subhash			Plan 1 Rate change QC#173624
3/15/2013		Subhash			Plan 1 Rate changes to consider Old and New Rates QC#174793
								Considered # allocations after the Billing engine.
								Replaces old DE04: map_PERAFlexFundingBill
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
	AgeBand varchar(5),
	Rate int,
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
	Age int,
	AgeBand varchar(5),
	PaidThroughDate smalldatetime,
	Rate int,
	CalculatedVolume int)



DECLARE @tblPlan6 Table(
	ProcessOrder int identity(1,1),
	ProductsID int,
	PersonsID int,
	OptionsID int,
	CoverageChangeDate smalldatetime,
	OrgFieldValue char(11),
	AllocationAmount decimal(18,2),
	Volume decimal(18,2),
	Age int,
	AgeBand varchar(5))

DECLARE @decOldPlan1Cost decimal(18,2),
	@decPlan1Cost decimal(18,2),
	@decPlan2Cost decimal(18,2),
	@decPlan3Cost decimal(18,2),
	@decPlan4Cost decimal(18,2),
	@decPlan5Cost decimal(18,2),
	@decPlan7Cost decimal(18,2)

DECLARE @intPlan1ID int,
	@intPlan2ID int,
	@intPlan3ID int,
	@intPlan4ID int,
	@intPlan5ID int,
	@intPlan6ID int,
	@intPlan7ID int

DECLARE @intEmployersID int, @strDirectBill char(11), @strPayrollBill char(11),
 	@intPersonsID int, @intOptionsID int, @dtEffDate smalldatetime, @intAge int,
	@intRecord int, @intCount int, @dtReferenceDate smalldatetime, @strAgeBand varchar(5)
DECLARE @dtPlan1ReferenceDate	smalldatetime, @dtPaidThroughDate smalldatetime, @Rate int
-- End Variable Declaration

-- Begin Variable Initilization
SET @decOldPlan1Cost = 6.5
SET @decPlan1Cost = 7.75 
SET @decPlan2Cost = 6
SET @decPlan3Cost = 6
SET @decPlan4Cost = 6
SET @decPlan5Cost = 6
SET @decPlan7Cost = 15.6

SET @intPlan1ID = 1245
SET @intPlan2ID = 1246
SET @intPlan3ID = 1247
SET @intPlan4ID = 1248
SET @intPlan5ID = 1249
SET @intPlan6ID = 1250
SET @intPlan7ID = 1251

SET @intEmployersID = 68
SET @strDirectBill = 'Direct Bill'
SET @strPayrollBill = 'Payroll Bil'
SET @intRecord = 1
SET @dtReferenceDate = getdate()
SET @dtPlan1ReferenceDate = '4/1/2013'

if (getdate() < @dtPlan1ReferenceDate)
	SET @dtPlan1ReferenceDate = dateadd(month,-1,@dtPlan1ReferenceDate) -- For RT Testing purpose
	
-- End Variable Initilization

BEGIN
	SET NOCOUNT ON

	INSERT INTO @tblFlexFundingSums
	SELECT 	pa.ProductsID,substring(ofv.OrgFieldValue,1,11),sum(AllocationAmount),count(*),sum(Volume),Null, 0, 0
	FROM 	Persons p
		INNER JOIN (PremiumAllocation pa INNER JOIN PersonCoverage pc 
				ON pa.PersonsID = pc.PersonsID AND pa.ProductsID = pc.ProductsID)
			ON p.PersonsID = pa.PersonsID
		INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
			ON p.PersonsID = pov.PersonsID
	WHERE	p.EmployersID = @intEmployersID
		-- Paid through date is end of previous month
		AND (pa.PaidThroughDate = DATEADD(dd,-1,DATEADD(mm,DATEDIFF(mm,0,getdate()),0))
			-- Paid through date is earlier than end of previous month and record was added between
			-- 17th of last month and 16th of current month
			OR (pa.PaidThroughDate < DATEADD(dd,-1,DATEADD(mm,DATEDIFF(mm,0,getdate()),0)) 
				AND convert(varchar,pa.DataChangeDate,101) BETWEEN 
					DATEADD(dd,16,DATEADD(mm,-1,DATEADD(mm,DATEDIFF(mm,0,getdate()),0)))
					AND DATEADD(dd,15,DATEADD(mm,DATEDIFF(mm,0,getdate()),0))))
		AND pa.ProductsID not in (@intPlan1ID, @intPlan6ID)

	GROUP BY pa.ProductsID,substring(ofv.OrgFieldValue,1,11)
	
	--Changed the dates to consider #allocations for Plan1
	INSERT 	INTO @tblPlan1 (ProductsID,PersonsID,OptionsID,CoverageChangeDate,OrgFieldValue,AllocationAmount,Volume, PaidThroughDate, CalculatedVolume)
	SELECT 	pa.ProductsID,p.PersonsID,pc.OptionsID,pc.CoverageChangeDate,substring(ofv.OrgFieldValue,1,11),
		AllocationAmount,Volume, pa.PaidThroughDate,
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

		-- lsh 2/15/17 - QC 207265 - Added requirement that PaidThroughDate <= 3/31/17 for plan 1
		and pa.PaidThroughDate <= '20170331'

		-- Paid through date is end of previous month
		AND (pa.PaidThroughDate = DATEADD(dd,-1,DATEADD(mm,DATEDIFF(mm,0,getdate()),0))
			-- Paid through date is earlier than end of previous month and record was added between
			-- 17th of last month and 16th of current month
			OR (pa.PaidThroughDate < DATEADD(dd,-1,DATEADD(mm,DATEDIFF(mm,0,getdate()),0)) 
				AND convert(varchar,pa.DataChangeDate,101) BETWEEN 
					DATEADD(dd,16,DATEADD(mm,-1,DATEADD(mm,DATEDIFF(mm,0,getdate()),0)))
					AND DATEADD(dd,15,DATEADD(mm,DATEDIFF(mm,0,getdate()),0))))
		AND pa.ProductsID = 1245

--select * from @tblPlan1 where Personsid = 371633
	SELECT @intCount = count(*) FROM @tblPlan1

	WHILE @intRecord <= @intCount
		BEGIN
			SET @strAgeBand = NULL

			SELECT 	@intPersonsID = PersonsID,
				@intOptionsID = OptionsID,
				@dtEffDate = CoverageChangeDate,
				@dtPaidThroughDate = PaidThroughDate
			FROM 	@tblPlan1
			WHERE	ProcessOrder = @intRecord

			EXEC Util_AgeCalculate 
				@intEmployersID, @intPersonsID, 1245, @intOptionsID, @dtPlan1ReferenceDate, 
				@dtEffDate, 0, 0,@intAge OUTPUT

			If @intAge < 60
				SET @strAgeBand = '<60'
			Else 
				SET @strAgeBand = '60+'
				
			If @dtPaidThroughDate < @dtPlan1ReferenceDate
				SET @Rate = 1
			Else
				SET @Rate = 2

			UPDATE 	@tblPlan1
			SET	Age = @intAge, AgeBand = @strAgeBand, Rate = @Rate
			WHERE	ProcessOrder = @intRecord

			SET @intRecord = @intRecord + 1
		END

	--INSERT Plan 1 INTO @tblFlexFundingSums
	INSERT INTO @tblFlexFundingSums
	SELECT 	ProductsID,OrgFieldValue,sum(AllocationAmount),count(*),sum(Volume),AgeBand, Rate, sum(CalculatedVolume)
	FROM 	@tblPlan1
	GROUP BY ProductsID,OrgFieldValue,AgeBand, Rate
	
	INSERT 	INTO @tblPlan6 (ProductsID,PersonsID,OptionsID,CoverageChangeDate,OrgFieldValue,AllocationAmount,Volume)
	SELECT 	pa.ProductsID,p.PersonsID,pc.OptionsID,pc.CoverageChangeDate,substring(ofv.OrgFieldValue,1,11),
		AllocationAmount,Volume
	FROM 	Persons p
		INNER JOIN (PremiumAllocation pa INNER JOIN PersonCoverage pc 
				ON pa.PersonsID = pc.PersonsID AND pa.ProductsID = pc.ProductsID)
			ON p.PersonsID = pa.PersonsID
		INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
			ON p.PersonsID = pov.PersonsID
	WHERE	p.EmployersID = @intEmployersID
		-- Paid through date is end of previous month
		AND (pa.PaidThroughDate = DATEADD(dd,-1,DATEADD(mm,DATEDIFF(mm,0,getdate()),0))
			-- Paid through date is earlier than end of previous month and record was added between
			-- 17th of last month and 16th of current month
			OR (pa.PaidThroughDate < DATEADD(dd,-1,DATEADD(mm,DATEDIFF(mm,0,getdate()),0)) 
				AND convert(varchar,pa.DataChangeDate,101) BETWEEN 
					DATEADD(dd,16,DATEADD(mm,-1,DATEADD(mm,DATEDIFF(mm,0,getdate()),0)))
					AND DATEADD(dd,15,DATEADD(mm,DATEDIFF(mm,0,getdate()),0))))
		AND pa.ProductsID = 1250

	set @intRecord = 1 --reset the record count
	SELECT @intCount = count(*) FROM @tblPlan6

	WHILE @intRecord <= @intCount
		BEGIN
			SET @strAgeBand = NULL

			SELECT 	@intPersonsID = PersonsID,
				@intOptionsID = OptionsID,
				@dtEffDate = CoverageChangeDate
			FROM 	@tblPlan6
			WHERE	ProcessOrder = @intRecord

			EXEC Util_AgeCalculate 
				@intEmployersID, @intPersonsID, 1250, @intOptionsID, @dtReferenceDate, 
				@dtEffDate, 0, 0,@intAge OUTPUT

			If @intAge < 50
				SET @strAgeBand = '<50'
			Else If @intAge BETWEEN 50 AND 54
				SET @strAgeBand = '50-54'
			Else If @intAge BETWEEN 55 AND 59
				SET @strAgeBand = '55-59'
			Else If @intAge BETWEEN 60 AND 64
				SET @strAgeBand = '60-64'
			Else
				SET @strAgeBand = '65+'

			UPDATE 	@tblPlan6
			SET	Age = @intAge, AgeBand = @strAgeBand
			WHERE	ProcessOrder = @intRecord

			SET @intRecord = @intRecord + 1
		END

	--INSERT Plan 6 INTO @tblFlexFundingSums
	INSERT INTO @tblFlexFundingSums
	SELECT 	ProductsID,OrgFieldValue,sum(AllocationAmount),count(*),sum(Volume),AgeBand,0, 0
	FROM 	@tblPlan6
	GROUP BY ProductsID,OrgFieldValue,AgeBand

	-- Add zero values for plan/orgFieldValue if there are no records with those values for plans 2 - 5
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan2ID and OrgFieldValue = @strPayrollBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan2ID,@strPayrollBill,0,0,0,Null,0,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan2ID and OrgFieldValue = @strDirectBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan2ID,@strDirectBill,0,0,0,Null,0,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan3ID and OrgFieldValue = @strPayrollBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan3ID,@strPayrollBill,0,0,0,Null,0,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan3ID and OrgFieldValue = @strDirectBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan3ID,@strDirectBill,0,0,0,Null,0,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan4ID and OrgFieldValue = @strPayrollBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan4ID,@strPayrollBill,0,0,0,Null,0,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan4ID and OrgFieldValue = @strDirectBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan4ID,@strDirectBill,0,0,0,Null,0,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan5ID and OrgFieldValue = @strPayrollBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan5ID,@strPayrollBill,0,0,0,Null,0,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan5ID and OrgFieldValue = @strDirectBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan5ID,@strDirectBill,0,0,0,Null,0,0)

	-- Add zero values for plan/orgFieldValue/AgeBand/Rate if there are no records with those values for plan 1
	-- Old Rate: 1,3,4,5,6; New Rate: 2,7,8,9,10
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan1ID and OrgFieldValue = @strPayrollBill and AgeBand = '<60' and Rate = 1)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan1ID,@strPayrollBill,0,0,0,'<60',3,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan1ID and OrgFieldValue = @strDirectBill and AgeBand = '<60' and Rate = 1)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan1ID,@strDirectBill,0,0,0,'<60',4,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan1ID and OrgFieldValue = @strPayrollBill and AgeBand = '60+' and Rate = 1)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan1ID,@strPayrollBill,0,0,0,'60+',5,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan1ID and OrgFieldValue = @strDirectBill and AgeBand = '60+' and Rate = 1)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan1ID,@strDirectBill,0,0,0,'60+',6,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan1ID and OrgFieldValue = @strPayrollBill and AgeBand = '<60' and Rate = 2)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan1ID,@strPayrollBill,0,0,0,'<60',7,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan1ID and OrgFieldValue = @strDirectBill and AgeBand = '<60' and Rate = 2)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan1ID,@strDirectBill,0,0,0,'<60',8,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan1ID and OrgFieldValue = @strPayrollBill and AgeBand = '60+' and Rate = 2)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan1ID,@strPayrollBill,0,0,0,'60+',9,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan1ID and OrgFieldValue = @strDirectBill and AgeBand = '60+' and Rate = 2)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan1ID,@strDirectBill,0,0,0,'60+',10,0)

	-- Add zero values for plan/orgFieldValue/AgeBand if there are no records with those values for plan 6
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strPayrollBill and AgeBand = '<50')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strPayrollBill,0,0,0,'<50',0,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strDirectBill and AgeBand = '<50')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strDirectBill,0,0,0,'<50',0,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strPayrollBill and AgeBand = '50-54')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strPayrollBill,0,0,0,'50-54',0,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strDirectBill and AgeBand = '50-54')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strDirectBill,0,0,0,'50-54',0,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strPayrollBill and AgeBand = '55-59')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strPayrollBill,0,0,0,'55-59',0,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strDirectBill and AgeBand = '55-59')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strDirectBill,0,0,0,'55-59',0,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strPayrollBill and AgeBand = '60-64')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strPayrollBill,0,0,0,'60-64',0,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strDirectBill and AgeBand = '60-64')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strDirectBill,0,0,0,'60-64',0,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strPayrollBill and AgeBand = '65+')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strPayrollBill,0,0,0,'65+',0,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strDirectBill and AgeBand = '65+')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strDirectBill,0,0,0,'65+',0,0)

	-- Add zero values for plan/orgFieldValue if there are no records with those values for plan 7
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan7ID and OrgFieldValue = @strPayrollBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan7ID,@strPayrollBill,0,0,0,Null,0,0)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan7ID and OrgFieldValue = @strDirectBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan7ID,@strDirectBill,0,0,0,Null,0,0)


	SELECT	T23.CalculatedVolume AS [Payroll Billed Plan 1 Total Units/6.50 for Age Band <60],
		T24.CalculatedVolume AS [Direct Billed Plan 1 Total Units/6.50 for Age Band <60],
		T25.CalculatedVolume AS [Payroll Billed Plan 1 Total Units/6.50 for Age Band 60+],
		T26.CalculatedVolume AS [Direct Billed Plan 1 Total Units/6.50 for Age Band 60+],
		T27.CalculatedVolume AS [Payroll Billed Plan 1 Total Units/7.75 for Age Band <60],
		T28.CalculatedVolume AS [Direct Billed Plan 1 Total Units/7.75 for Age Band <60],
		T29.CalculatedVolume AS [Payroll Billed Plan 1 Total Units/7.75 for Age Band 60+],
		T30.CalculatedVolume AS [Direct Billed Plan 1 Total Units/7.75 for Age Band 60+],

	--SELECT	cast(T23.AllocationAmount/@decOldPlan1Cost as int) AS [Payroll Billed Plan 1 Total Units/6.50 for Age Band <60],
	--	cast(T24.AllocationAmount/@decOldPlan1Cost as int) AS [Direct Billed Plan 1 Total Units/6.50 for Age Band <60],
	--	cast(T25.AllocationAmount/@decOldPlan1Cost as int) AS [Payroll Billed Plan 1 Total Units/6.50 for Age Band 60+],
	--	cast(T26.AllocationAmount/@decOldPlan1Cost as int) AS [Direct Billed Plan 1 Total Units/6.50 for Age Band 60+],
	--	cast(T27.AllocationAmount/@decPlan1Cost as int) AS [Payroll Billed Plan 1 Total Units/7.75 for Age Band <60],
	--	cast(T28.AllocationAmount/@decPlan1Cost as int) AS [Direct Billed Plan 1 Total Units/7.75 for Age Band <60],
	--	cast(T29.AllocationAmount/@decPlan1Cost as int) AS [Payroll Billed Plan 1 Total Units/7.75 for Age Band 60+],
	--	cast(T30.AllocationAmount/@decPlan1Cost as int) AS [Direct Billed Plan 1 Total Units/7.75 for Age Band 60+],
		
		cast(t3.AllocationAmount/@decPlan2Cost AS int) AS [Payroll Billed Plan 2 Total Units Allocated],
		cast(t4.AllocationAmount/@decPlan2Cost AS int) AS [Direct Billed Plan 2 Total Units Allocated],
		cast(t5.AllocationAmount/@decPlan3Cost AS int) AS [Payroll Billed Plan 3 Total Units Allocated],
		cast(t6.AllocationAmount/@decPlan3Cost AS int) AS [Direct Billed Plan 3 Total Units Allocated],
		cast(t7.AllocationAmount/@decPlan4Cost AS int) AS [Payroll Billed Plan 4 Total Units Allocated],
		cast(t8.AllocationAmount/@decPlan4Cost AS int) AS [Direct Billed Plan 4 Total Units Allocated],
		cast(t9.AllocationAmount/@decPlan5Cost AS int) AS [Payroll Billed Plan 5 Total Units Allocated],
		cast(t10.AllocationAmount/@decPlan5Cost AS int) AS [Direct Billed Plan 5 Total Units Allocated],
		t11.Lives AS [Payroll Billed Plan 6 Total # of Lives with Allocations for Age Band <50],
		t12.Lives AS [Direct Billed Plan 6 Total # of Lives with Allocations for Age Band <50],
		t11.Volume AS [Payroll Billed Plan 6 Total Volume for Age Band <50],
		t12.Volume AS [Direct Billed Plan 6 Total Volume for Age Band <50],
		t11.AllocationAmount AS [Payroll Billed Plan 6 Total Premium for Age Band <50],
		t12.AllocationAmount AS [Direct Billed Plan 6 Total Premium for Age Band <50],
		t15.Lives AS [Payroll Billed Plan 6 Total # of Lives with Allocations for Age Band 50-54],
		t16.Lives AS [Direct Billed Plan 6 Total # of Lives with Allocations for Age Band 50-54],
		t15.Volume AS [Payroll Billed Plan 6 Total Volume for Age Band 50-54],
		t16.Volume AS [Direct Billed Plan 6 Total Volume for Age Band 50-54],
		t15.AllocationAmount AS [Payroll Billed Plan 6 Total Premium for Age Band 50-54],
		t16.AllocationAmount AS [Direct Billed Plan 6 Total Premium for Age Band 50-54],
		t17.Lives AS [Payroll Billed Plan 6 Total # of Lives with Allocations for Age Band 55-59],
		t18.Lives AS [Direct Billed Plan 6 Total # of Lives with Allocations for Age Band 55-59],
		t17.Volume AS [Payroll Billed Plan 6 Total Volume for Age Band 55-59],
		t18.Volume AS [Direct Billed Plan 6 Total Volume for Age Band 55-59],
		t17.AllocationAmount AS [Payroll Billed Plan 6 Total Premium for Age Band 55-59],
		t18.AllocationAmount AS [Direct Billed Plan 6 Total Premium for Age Band 55-59],
		t19.Lives AS [Payroll Billed Plan 6 Total # of Lives with Allocations for Age Band 60-64],
		t20.Lives AS [Direct Billed Plan 6 Total # of Lives with Allocations for Age Band 60-64],
		t19.Volume AS [Payroll Billed Plan 6 Total Volume for Age Band 60-64],
		t20.Volume AS [Direct Billed Plan 6 Total Volume for Age Band 60-64],
		t19.AllocationAmount AS [Payroll Billed Plan 6 Total Premium for Age Band 60-64],
		t20.AllocationAmount AS [Direct Billed Plan 6 Total Premium for Age Band 60-64],
		t21.Lives AS [Payroll Billed Plan 6 Total # of Lives with Allocations for Age Band 65+],
		t22.Lives AS [Direct Billed Plan 6 Total # of Lives with Allocations for Age Band 65+],
		t21.Volume AS [Payroll Billed Plan 6 Total Volume for Age Band 65+],
		t22.Volume AS [Direct Billed Plan 6 Total Volume for Age Band 65+],
		t21.AllocationAmount AS [Payroll Billed Plan 6 Total Premium for Age Band 65+],
		t22.AllocationAmount AS [Direct Billed Plan 6 Total Premium for Age Band 65+],
		cast(t13.AllocationAmount/@decPlan7Cost AS int) AS [Payroll Billed Plan 7 Total Units Allocated],
		cast(t14.AllocationAmount/@decPlan7Cost AS int) AS [Direct Billed Plan 7 Total Units Allocated]
	FROM	
		@tblFlexFundingSums t3,
		@tblFlexFundingSums t4,
		@tblFlexFundingSums t5,
		@tblFlexFundingSums t6,
		@tblFlexFundingSums t7,
		@tblFlexFundingSums t8,
		@tblFlexFundingSums t9,
		@tblFlexFundingSums t10,
		@tblFlexFundingSums t11,
		@tblFlexFundingSums t12,
		@tblFlexFundingSums t13,
		@tblFlexFundingSums t14,
		@tblFlexFundingSums t15,
		@tblFlexFundingSums t16,
		@tblFlexFundingSums t17,
		@tblFlexFundingSums t18,
		@tblFlexFundingSums t19,
		@tblFlexFundingSums t20,
		@tblFlexFundingSums t21,
		@tblFlexFundingSums t22,
		
		@tblFlexFundingSums T23,
		@tblFlexFundingSums T24,
		@tblFlexFundingSums T25,
		@tblFlexFundingSums T26,
		
		@tblFlexFundingSums T27,
		@tblFlexFundingSums T28,
		@tblFlexFundingSums T29,
		@tblFlexFundingSums T30
		
	WHERE	
		t3.ProductsID = @intPlan2ID AND t3.OrgFieldValue = @strPayrollBill
		AND t4.ProductsID = @intPlan2ID AND t4.OrgFieldValue = @strDirectBill		
		AND t5.ProductsID = @intPlan3ID AND t5.OrgFieldValue = @strPayrollBill
		AND t6.ProductsID = @intPlan3ID AND t6.OrgFieldValue = @strDirectBill		
		AND t7.ProductsID = @intPlan4ID AND t7.OrgFieldValue = @strPayrollBill
		AND t8.ProductsID = @intPlan4ID AND t8.OrgFieldValue = @strDirectBill		
		AND t9.ProductsID = @intPlan5ID AND t9.OrgFieldValue = @strPayrollBill
		AND t10.ProductsID = @intPlan5ID AND t10.OrgFieldValue = @strDirectBill		
		AND t11.ProductsID = @intPlan6ID AND t11.OrgFieldValue = @strPayrollBill AND t11.AgeBand = '<50'
		AND t12.ProductsID = @intPlan6ID AND t12.OrgFieldValue = @strDirectBill	 AND t12.AgeBand = '<50'	
		AND t13.ProductsID = @intPlan7ID AND t13.OrgFieldValue = @strPayrollBill
		AND t14.ProductsID = @intPlan7ID AND t14.OrgFieldValue = @strDirectBill		
		AND t15.ProductsID = @intPlan6ID AND t15.OrgFieldValue = @strPayrollBill AND t15.AgeBand = '50-54'
		AND t16.ProductsID = @intPlan6ID AND t16.OrgFieldValue = @strDirectBill	 AND t16.AgeBand = '50-54'	
		AND t17.ProductsID = @intPlan6ID AND t17.OrgFieldValue = @strPayrollBill AND t17.AgeBand = '55-59'
		AND t18.ProductsID = @intPlan6ID AND t18.OrgFieldValue = @strDirectBill	 AND t18.AgeBand = '55-59'	
		AND t19.ProductsID = @intPlan6ID AND t19.OrgFieldValue = @strPayrollBill AND t19.AgeBand = '60-64'
		AND t20.ProductsID = @intPlan6ID AND t20.OrgFieldValue = @strDirectBill	 AND t20.AgeBand = '60-64'	
		AND t21.ProductsID = @intPlan6ID AND t21.OrgFieldValue = @strPayrollBill AND t21.AgeBand = '65+'
		AND t22.ProductsID = @intPlan6ID AND t22.OrgFieldValue = @strDirectBill	 AND t22.AgeBand = '65+'
		
		AND T23.ProductsID = @intPlan1ID AND T23.OrgFieldValue = @strPayrollBill AND T23.AgeBand = '<60' AND (T23.Rate = 1 OR T23.Rate=3)
		AND T24.ProductsID = @intPlan1ID AND T24.OrgFieldValue = @strDirectBill	 AND T24.AgeBand = '<60' AND (T24.Rate = 1 OR T24.Rate=4)
		AND T25.ProductsID = @intPlan1ID AND T25.OrgFieldValue = @strPayrollBill AND T25.AgeBand = '60+' AND (T25.Rate = 1 OR T25.Rate=5)
		AND T26.ProductsID = @intPlan1ID AND T26.OrgFieldValue = @strDirectBill	 AND T26.AgeBand = '60+' AND (T26.Rate = 1 OR T26.Rate=6)
		
		AND T27.ProductsID = @intPlan1ID AND T27.OrgFieldValue = @strPayrollBill AND T27.AgeBand = '<60' AND (T27.Rate = 2 OR T27.Rate=7)
		AND T28.ProductsID = @intPlan1ID AND T28.OrgFieldValue = @strDirectBill	 AND T28.AgeBand = '<60' AND (T28.Rate = 2 OR T28.Rate=8)
		AND T29.ProductsID = @intPlan1ID AND T29.OrgFieldValue = @strPayrollBill AND T29.AgeBand = '60+' AND (T29.Rate = 2 OR T29.Rate=9)
		AND T30.ProductsID = @intPlan1ID AND T30.OrgFieldValue = @strDirectBill	 AND T30.AgeBand = '60+' AND (T30.Rate = 2 OR T30.Rate=10)

			
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 

