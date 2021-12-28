IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[map_PERAFlexFundingBillNew]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[map_PERAFlexFundingBillNew]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.map_PERAFlexFundingBillNew

AS


/**********************************************************************************************************************************************
--ProcedureName	: map_PERAFlexFundingBillNew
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
	AgeBand varchar(5))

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

DECLARE @decPlan1Cost decimal(18,2),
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
-- End Variable Declaration

-- Begin Variable Initilization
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
-- End Variable Initilization

BEGIN
	SET NOCOUNT ON

	INSERT INTO @tblFlexFundingSums
	SELECT 	pa.ProductsID,substring(ofv.OrgFieldValue,1,11),sum(AllocationAmount),count(*),sum(Volume),Null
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
		AND pa.ProductsID != @intPlan6ID
	GROUP BY pa.ProductsID,substring(ofv.OrgFieldValue,1,11)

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
	SELECT 	ProductsID,OrgFieldValue,sum(AllocationAmount),count(*),sum(Volume),AgeBand
	FROM 	@tblPlan6
	GROUP BY ProductsID,OrgFieldValue,AgeBand

	-- Add zero values for plan/orgFieldValue if there are no records with those values for plans 1 - 5
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan1ID and OrgFieldValue = @strPayrollBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan1ID,@strPayrollBill,0,0,0,Null)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan1ID and OrgFieldValue = @strDirectBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan1ID,@strDirectBill,0,0,0,Null)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan2ID and OrgFieldValue = @strPayrollBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan2ID,@strPayrollBill,0,0,0,Null)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan2ID and OrgFieldValue = @strDirectBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan2ID,@strDirectBill,0,0,0,Null)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan3ID and OrgFieldValue = @strPayrollBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan3ID,@strPayrollBill,0,0,0,Null)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan3ID and OrgFieldValue = @strDirectBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan3ID,@strDirectBill,0,0,0,Null)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan4ID and OrgFieldValue = @strPayrollBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan4ID,@strPayrollBill,0,0,0,Null)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan4ID and OrgFieldValue = @strDirectBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan4ID,@strDirectBill,0,0,0,Null)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan5ID and OrgFieldValue = @strPayrollBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan5ID,@strPayrollBill,0,0,0,Null)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan5ID and OrgFieldValue = @strDirectBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan5ID,@strDirectBill,0,0,0,Null)

	-- Add zero values for plan/orgFieldValue/AgeBand if there are no records with those values for plan 6
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strPayrollBill and AgeBand = '<50')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strPayrollBill,0,0,0,'<50')
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strDirectBill and AgeBand = '<50')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strDirectBill,0,0,0,'<50')
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strPayrollBill and AgeBand = '50-54')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strPayrollBill,0,0,0,'50-54')
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strDirectBill and AgeBand = '50-54')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strDirectBill,0,0,0,'50-54')
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strPayrollBill and AgeBand = '55-59')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strPayrollBill,0,0,0,'55-59')
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strDirectBill and AgeBand = '55-59')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strDirectBill,0,0,0,'55-59')
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strPayrollBill and AgeBand = '60-64')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strPayrollBill,0,0,0,'60-64')
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strDirectBill and AgeBand = '60-64')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strDirectBill,0,0,0,'60-64')
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strPayrollBill and AgeBand = '65+')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strPayrollBill,0,0,0,'65+')
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan6ID and OrgFieldValue = @strDirectBill and AgeBand = '65+')
		INSERT INTO @tblFlexFundingSums	Values (@intPlan6ID,@strDirectBill,0,0,0,'65+')

	-- Add zero values for plan/orgFieldValue if there are no records with those values for plan 7
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan7ID and OrgFieldValue = @strPayrollBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan7ID,@strPayrollBill,0,0,0,Null)
	If Not Exists(SELECT * FROM @tblFlexFundingSums WHERE ProductsID = @intPlan7ID and OrgFieldValue = @strDirectBill)
		INSERT INTO @tblFlexFundingSums	Values (@intPlan7ID,@strDirectBill,0,0,0,Null)

	SELECT	cast(t1.AllocationAmount/@decPlan1Cost AS int) AS [Payroll Billed Plan 1 Total Units Allocated], 
		cast(t2.AllocationAmount/@decPlan1Cost AS int) AS [Direct Billed Plan 1 Total Units Allocated],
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
	FROM	@tblFlexFundingSums t1, 
		@tblFlexFundingSums t2,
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
		@tblFlexFundingSums t22
	WHERE	t1.ProductsID = @intPlan1ID AND t1.OrgFieldValue = @strPayrollBill
		AND t2.ProductsID = @intPlan1ID AND t2.OrgFieldValue = @strDirectBill
		AND t3.ProductsID = @intPlan2ID AND t3.OrgFieldValue = @strPayrollBill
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
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
