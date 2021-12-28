alter PROCEDURE dbo.map_OverPaidContributions
	@intEmployersID int
AS


/**********************************************************************************************************************************************
--ProcedureName	: map_OverPaidContributions
	-- Purpose	: Created for CoPERA - DE-03
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 2/28/2005

	-- Modifications:
	
Date			Name			Description
06/24/2005		Carlis Knight		TD #4150 - exclude records that have a coverage termination date month = to the paid through date month.
07/25/2005		Carlis Knight		TD #4450 - Spec 05 - Include records that have a balace and option is opt out.
12/13/2005		Richard Collins		TD #739 (BAEDI) - Replaced Table variables with Temporary Tables for improved performance.
4/22/2010		Carlis				QC #10625 - Add Location EmployerKey and PersonComment
10/15/2015		Justin Watts		PBI #26042 - Included records that have the same paid through month as coverage end month.
10/29/2015		Justin Watts		PBI #33803 - Include records that have previously been opted out, THIS CHANGE HELD FROM JAN15 RELEASE
**********************************************************************************************************************************************/

-- Begin Test Data
--DECLARE @intEmployersID int
--SET @intEmployersID = 68
-- End Test Data

-- Begin Variable Declaration
DECLARE @i int
-- End Variable Declaration

-- Begin Temporary Table Definitions
CREATE TABLE #tblPremiumPayment(
	intLoop int,
	PremiumPaymentID int,
	PersonsID int)

CREATE TABLE #tblPremiumPaymentWithDetails(
	intLoop int,
	PremiumPaymentID int,
	PersonsID int,
	EmployerLocationName varchar(50),
	PaymentType varchar(50),
	PaymentAmount decimal(18,2),
	PaymentDate smalldatetime,
	PaymentLoadDate smalldatetime)

CREATE TABLE #tblPersons(
	PersonsID int)

CREATE TABLE #tblPersonCoverage(
	PersonsCoverageID int,
	PersonsID int,
	OptionsID int,
	PaidThroughDate smalldatetime,
	MonthlyCostPost decimal(18,2),
	CoverageEndDate smalldatetime)

CREATE TABLE #tblOptOutsWithPreviousCoverage(
	PersonsCoverageID int)

CREATE TABLE #tblOverPaid(
	PersonsID int,
	SSN char(11),
	LastName varchar(50),
	FirstName varchar(50),
	Address varchar(50),
	Address2 varchar(50),
	City varchar(40),
	State char(2),
	Zip varchar(10),
	Description varchar(40),
	HireDate smalldatetime,
	TerminationDate smalldatetime,
	RetirementDate smalldatetime,
	LocationName varchar(50),
	LocationChangeDate smalldatetime,
	ClassName varchar(50),
	ClassDate smalldatetime,
	OrgFieldValue varchar(100),
	PaidThroughDate smalldatetime,
	Balance decimal(18,2),
	MonthlyCostPost decimal(18,2),
	PersonsCoverageID int,
	OptionName varchar(255),
	OptionsID int,
	OptOutFlag tinyint,  
	CoverageEndDate smalldatetime,
	PaymentType1 varchar(50),
	LocationName1 varchar(50),
	PaymentAmount1 decimal(18,2),
	PaymentDate1 smalldatetime,
	PaymentLoadDate1 smalldatetime,
	PaymentType2 varchar(50),
	LocationName2 varchar(50),
	PaymentAmount2 decimal(18,2),
	PaymentDate2 smalldatetime,
	PaymentLoadDate2 smalldatetime,
	PaymentType3 varchar(50),
	LocationName3 varchar(50),
	PaymentAmount3 decimal(18,2),
	PaymentDate3 smalldatetime,
	PaymentLoadDate3 smalldatetime,
	PaymentType4 varchar(50),
	LocationName4 varchar(50),
	PaymentAmount4 decimal(18,2),
	PaymentDate4 smalldatetime,
	PaymentLoadDate4 smalldatetime,
	PaymentType5 varchar(50),
	LocationName5 varchar(50),
	PaymentAmount5 decimal(18,2),
	PaymentDate5 smalldatetime,
	PaymentLoadDate5 smalldatetime,
	EmployerKey varchar(30),
	Comment varchar(500),
	DataChangeDate smalldatetime)
-- End Temporary Table Definitions

-- Begin Variable Initilization
SET @i = 1
-- End Variable Initilization

BEGIN
	SET NOCOUNT ON

	declare @LastMonthDayDate datetime

	select @LastMonthDayDate = dbo.LastMonthDay(getdate())

	-- Get the persons with PTD end of current month who has a positive balance
	INSERT INTO #tblPersons
	SELECT	pc.PersonsID
	FROM	PersonCoverage pc
		INNER JOIN PremiumPersonProductBalance pppb ON pc.PersonsID = pppb.PersonsID
	WHERE 	EmployersID = @intEmployersID
		AND pppb.ProductsID = 0
		AND pppb.Balance > 0
		AND (DATEPART(mm,CoverageEndDate) != DATEPART(mm,PaidThroughDate)
			OR CoverageEndDate IS Null)
	GROUP BY pc.PersonsID
	HAVING MIN(PaidThroughDate) = @LastMonthDayDate

	-- Get the persons whose has only opt out coverage and a positive balance
	INSERT INTO #tblPersons
	SELECT	pc.PersonsID
	FROM	PersonCoverage pc
		INNER JOIN PremiumPersonProductBalance pppb ON pc.PersonsID = pppb.PersonsID
		INNER JOIN Options o on pc.OptionsID = o.OptionsID
		LEFT OUTER JOIN #tblPersons tP on pc.PersonsID = tP.PersonsID
	WHERE 	pc.EmployersID = @intEmployersID
		AND pppb.ProductsID = 0
		AND pppb.Balance > 0
		AND tP.PersonsID IS Null
		--AND o.OptOutFlag = 1 -- PBI #33803 - uncomment to activate
-- This logic is not capturing all results it needs because OptOutFlag is not part of grouping
	GROUP BY pc.PersonsID -- PBI #33803 - comment out to activate
	HAVING MIN(OptOutFlag) = 1	-- PBI #33803 - comment out to activate
	
	-- Get the 5 most recent payments
	While @i <= 5
		BEGIN
			INSERT INTO #tblPremiumPayment
			SELECT 	@i, MAX(PremiumPaymentID), ppp.PersonsID 
			FROM	PremiumPaymentProcessed ppp 
				INNER JOIN #tblPersons tp ON ppp.PersonsID = tp.PersonsID
			WHERE	PremiumPaymentID NOT IN (SELECT PremiumPaymentID FROM #tblPremiumPayment)
			GROUP BY ppp.PersonsID
	
			SET @i = @i + 1
		END

	SELECT	pc.PersonsID, MAX(PersonsCommentID)[PersonsCommentID]
	INTO	#tblCommentID
	FROM	#tblPersons p
			INNER JOIN PersonsComment pc ON p.PersonsID = pc.PersonsID
	GROUP BY pc.PersonsID

	insert into #tblPremiumPaymentWithDetails
	select #tblPremiumPayment.intLoop, 
		#tblPremiumPayment.PremiumPaymentID, 
		#tblPremiumPayment.PersonsID,
		EmployersLocation.Name,
		eePaymentType.PaymentType,
		PremiumPaymentProcessed.PaymentAmount,
		PaymentDate,
		PaymentLoadDate
	from #tblPremiumPayment
		inner join PremiumPaymentProcessed
			on #tblPremiumPayment.PremiumPaymentID = PremiumPaymentProcessed.PremiumPaymentID
		inner join EmployersLocation 
			ON PremiumPaymentProcessed.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN eePaymentType 
			ON PremiumPaymentProcessed.eePaymentTypeID = eePaymentType.eePaymentTypeID


	INSERT INTO #tblOverPaid
	SELECT	DISTINCT p.PersonsID,
		p.SSN,
		p.LastName,
		p.FirstName,
		p.Address,
		p.Address2,
		p.City,
		p.State,
		p.Zip,
		ee.Description,
		p.HireDate,
		p.TerminationDate,
		p.RetirementDate,
		el.Name,
		p.LocationChangeDate,
		c.ClassName,
		p.ClassDate,
		ofv.OrgFieldValue,
		pc.PaidThroughDate,
		pppb.Balance,
		pc.MonthlyCostPost,
		pc.PersonsCoverageID,
		o.OptionName,
		o.OptionsID,
		o.OptOutFlag,
		pc.CoverageEndDate,
		ppp1.PaymentType,
		ppp1.EmployerLocationName,
		ppp1.PaymentAmount,
		ppp1.PaymentDate,
		ppp1.PaymentLoadDate,
		ppp2.PaymentType,
		ppp2.EmployerLocationName,
		ppp2.PaymentAmount,
		ppp2.PaymentDate,
		ppp2.PaymentLoadDate,
		ppp3.PaymentType,
		ppp3.EmployerLocationName,
		ppp3.PaymentAmount,
		ppp3.PaymentDate,
		ppp3.PaymentLoadDate,
		ppp4.PaymentType,
		ppp4.EmployerLocationName,
		ppp4.PaymentAmount,
		ppp4.PaymentDate,
		ppp4.PaymentLoadDate,
		ppp5.PaymentType,
		ppp5.EmployerLocationName,
		ppp5.PaymentAmount,
		ppp5.PaymentDate,
		ppp5.PaymentLoadDate,
		el.EmployerKey,
		comment.Comment,
		pppb.DataChangeDate
	FROM	Persons p
		INNER JOIN #tblPersons tp on p.PersonsID = tp.PersonsID
		INNER JOIN eePersonStatus ee ON p.eePersonStatusID = ee.eePersonStatusID
		INNER JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID
		INNER JOIN Classes c ON p.eeClassID = c.eeClassID AND p.EmployersID = c.EmployersID
		INNER JOIN PremiumPersonProductBalance pppb on p.PersonsID = pppb.PersonsID
		INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
			ON p.PersonsID = pov.PersonsID
		INNER JOIN (PersonCoverage pc INNER JOIN Options o ON pc.OptionsID = o.OptionsID)
			ON p.PersonsID = pc.PersonsID
		LEFT OUTER JOIN (#tblCommentID tcID INNER JOIN PersonsComment comment ON tcID.PersonsCommentID = comment.PersonsCommentID) 
			ON p.PersonsID = tcID.PersonsID
		LEFT OUTER JOIN #tblPremiumPaymentWithDetails ppp1
			on p.PersonsID = ppp1.PersonsID and ppp1.intLoop = 1
		LEFT OUTER JOIN #tblPremiumPaymentWithDetails ppp2
			on p.PersonsID = ppp2.PersonsID and ppp2.intLoop = 2
		LEFT OUTER JOIN #tblPremiumPaymentWithDetails ppp3
			on p.PersonsID = ppp3.PersonsID and ppp3.intLoop = 3
		LEFT OUTER JOIN #tblPremiumPaymentWithDetails ppp4
			on p.PersonsID = ppp4.PersonsID and ppp4.intLoop = 4
		LEFT OUTER JOIN #tblPremiumPaymentWithDetails ppp5
			on p.PersonsID = ppp5.PersonsID and ppp5.intLoop = 5

		--LEFT OUTER JOIN (PremiumPaymentProcessed ppp1
		--	INNER JOIN #tblPremiumPayment t1 ON ppp1.PremiumPaymentID = t1.PremiumPaymentID
		--	INNER JOIN EmployersLocation el1 ON ppp1.EmployersLocationID = el1.EmployersLocationID
		--	INNER JOIN eePaymentType ee1 ON ppp1.eePaymentTypeID = ee1.eePaymentTypeID)
		--	ON p.PersonsID = ppp1.PersonsID AND t1.intLoop = 1
		--LEFT OUTER JOIN (PremiumPaymentProcessed ppp2
		--	INNER JOIN #tblPremiumPayment t2 ON ppp2.PremiumPaymentID = t2.PremiumPaymentID
		--	INNER JOIN EmployersLocation el2 ON ppp2.EmployersLocationID = el2.EmployersLocationID
		--	INNER JOIN eePaymentType ee2 ON ppp2.eePaymentTypeID = ee2.eePaymentTypeID)
		--	ON p.PersonsID = ppp2.PersonsID AND t2.intLoop = 2
		--LEFT OUTER JOIN (PremiumPaymentProcessed ppp3
		--	INNER JOIN #tblPremiumPayment t3 ON ppp3.PremiumPaymentID = t3.PremiumPaymentID
		--	INNER JOIN EmployersLocation el3 ON ppp3.EmployersLocationID = el3.EmployersLocationID
		--	INNER JOIN eePaymentType ee3 ON ppp3.eePaymentTypeID = ee3.eePaymentTypeID)
		--	ON p.PersonsID = ppp3.PersonsID AND t3.intLoop = 3
		--LEFT OUTER JOIN (PremiumPaymentProcessed ppp4
		--	INNER JOIN #tblPremiumPayment t4 ON ppp4.PremiumPaymentID = t4.PremiumPaymentID
		--	INNER JOIN EmployersLocation el4 ON ppp4.EmployersLocationID = el4.EmployersLocationID
		--	INNER JOIN eePaymentType ee4 ON ppp4.eePaymentTypeID = ee4.eePaymentTypeID)
		--	ON p.PersonsID = ppp4.PersonsID AND t4.intLoop = 4
		--LEFT OUTER JOIN (PremiumPaymentProcessed ppp5
		--	INNER JOIN #tblPremiumPayment t5 ON ppp5.PremiumPaymentID = t5.PremiumPaymentID
		--	INNER JOIN EmployersLocation el5 ON ppp5.EmployersLocationID = el5.EmployersLocationID
		--	INNER JOIN eePaymentType ee5 ON ppp5.eePaymentTypeID = ee5.eePaymentTypeID)
		--	ON p.PersonsID = ppp5.PersonsID AND t5.intLoop = 5
	WHERE	p.EmployersID = @intEmployersID
		AND pppb.ProductsID = 0
		AND ofv.OrgFieldLabel = 'Pay Type'
-- PBI #26042 - REMOVED check for Coverage End month != Paid Through month
		--AND (DATEPART(mm,pc.CoverageEndDate) != DATEPART(mm,pc.PaidThroughDate)
		--	OR CoverageEndDate IS Null)

	-- Get the coverage records where the PTD is greater than the CED
	INSERT INTO #tblPersonCoverage
	SELECT	PersonsCoverageID, PersonsID, OptionsID, PaidThroughDate, MonthlyCostPost, CoverageEndDate
	FROM	PersonCoverage  
	WHERE	EmployersID = @intEmployersID
		AND PaidThroughDate > CoverageEndDate
		--AND DATEPART(mm,CoverageEndDate) != DATEPART(mm,PaidThroughDate) -- PBI #26042 - excluding term/cancelled in current month
	-- Get the 5 most recent payments
	DELETE #tblPremiumPayment
	SET @i = 1
	While @i <= 5
		BEGIN
			INSERT INTO #tblPremiumPayment
			SELECT 	@i, MAX(PremiumPaymentID), ppp.PersonsID 
			FROM	PremiumPaymentProcessed ppp 
				INNER JOIN #tblPersonCoverage tp ON ppp.PersonsID = tp.PersonsID
			WHERE	PremiumPaymentID NOT IN (SELECT PremiumPaymentID FROM #tblPremiumPayment)
			GROUP BY ppp.PersonsID
	
			SET @i = @i + 1
		END

	delete
	from #tblPremiumPaymentWithDetails

	insert into #tblPremiumPaymentWithDetails
	select #tblPremiumPayment.intLoop, 
		#tblPremiumPayment.PremiumPaymentID, 
		#tblPremiumPayment.PersonsID,
		EmployersLocation.Name,
		eePaymentType.PaymentType,
		PremiumPaymentProcessed.PaymentAmount,
		PaymentDate,
		PaymentLoadDate
	from #tblPremiumPayment
		inner join PremiumPaymentProcessed
			on #tblPremiumPayment.PremiumPaymentID = PremiumPaymentProcessed.PremiumPaymentID
		inner join EmployersLocation 
			ON PremiumPaymentProcessed.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN eePaymentType 
			ON PremiumPaymentProcessed.eePaymentTypeID = eePaymentType.eePaymentTypeID


	INSERT INTO #tblOverPaid
	SELECT	DISTINCT p.PersonsID,
		p.SSN,
		p.LastName,
		p.FirstName,
		p.Address,
		p.Address2,
		p.City,
		p.State,
		p.Zip,
		ee.Description,
		p.HireDate,
		p.TerminationDate,
		p.RetirementDate,
		el.Name,
		p.LocationChangeDate,
		c.ClassName,
		p.ClassDate,
		ofv.OrgFieldValue,
		pc.PaidThroughDate,
		pppb.Balance,
		pc.MonthlyCostPost,
		pc.PersonsCoverageID,
		o.OptionName,
		o.OptionsID,
		o.OptOutFlag,
		pc.CoverageEndDate,
		ppp1.PaymentType,
		ppp1.EmployerLocationName,
		ppp1.PaymentAmount,
		ppp1.PaymentDate,
		ppp1.PaymentLoadDate,
		ppp2.PaymentType,
		ppp2.EmployerLocationName,
		ppp2.PaymentAmount,
		ppp2.PaymentDate,
		ppp2.PaymentLoadDate,
		ppp3.PaymentType,
		ppp3.EmployerLocationName,
		ppp3.PaymentAmount,
		ppp3.PaymentDate,
		ppp3.PaymentLoadDate,
		ppp4.PaymentType,
		ppp4.EmployerLocationName,
		ppp4.PaymentAmount,
		ppp4.PaymentDate,
		ppp4.PaymentLoadDate,
		ppp5.PaymentType,
		ppp5.EmployerLocationName,
		ppp5.PaymentAmount,
		ppp5.PaymentDate,
		ppp5.PaymentLoadDate,
		el.EmployerKey,
		comment.Comment,
		pppb.DataChangeDate
	FROM	Persons p
		INNER JOIN eePersonStatus ee ON p.eePersonStatusID = ee.eePersonStatusID
		INNER JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID
		INNER JOIN Classes c ON p.eeClassID = c.eeClassID AND p.EmployersID = c.EmployersID
		INNER JOIN PremiumPersonProductBalance pppb on p.PersonsID = pppb.PersonsID
		INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
			ON p.PersonsID = pov.PersonsID
		INNER JOIN (#tblPersonCoverage pc INNER JOIN Options o ON pc.OptionsID = o.OptionsID)
			ON p.PersonsID = pc.PersonsID
		LEFT OUTER JOIN (#tblCommentID tcID INNER JOIN PersonsComment comment ON tcID.PersonsCommentID = comment.PersonsCommentID) 
			ON p.PersonsID = tcID.PersonsID

		LEFT OUTER JOIN #tblPremiumPaymentWithDetails ppp1
			on p.PersonsID = ppp1.PersonsID and ppp1.intLoop = 1
		LEFT OUTER JOIN #tblPremiumPaymentWithDetails ppp2
			on p.PersonsID = ppp2.PersonsID and ppp2.intLoop = 2
		LEFT OUTER JOIN #tblPremiumPaymentWithDetails ppp3
			on p.PersonsID = ppp3.PersonsID and ppp3.intLoop = 3
		LEFT OUTER JOIN #tblPremiumPaymentWithDetails ppp4
			on p.PersonsID = ppp4.PersonsID and ppp4.intLoop = 4
		LEFT OUTER JOIN #tblPremiumPaymentWithDetails ppp5
			on p.PersonsID = ppp5.PersonsID and ppp5.intLoop = 5

		--LEFT OUTER JOIN (PremiumPaymentProcessed ppp1
		--	INNER JOIN #tblPremiumPayment t1 ON ppp1.PremiumPaymentID = t1.PremiumPaymentID
		--	INNER JOIN EmployersLocation el1 ON ppp1.EmployersLocationID = el1.EmployersLocationID
		--	INNER JOIN eePaymentType ee1 ON ppp1.eePaymentTypeID = ee1.eePaymentTypeID)
		--	ON p.PersonsID = ppp1.PersonsID AND t1.intLoop = 1
		--LEFT OUTER JOIN (PremiumPaymentProcessed ppp2
		--	INNER JOIN #tblPremiumPayment t2 ON ppp2.PremiumPaymentID = t2.PremiumPaymentID
		--	INNER JOIN EmployersLocation el2 ON ppp2.EmployersLocationID = el2.EmployersLocationID
		--	INNER JOIN eePaymentType ee2 ON ppp2.eePaymentTypeID = ee2.eePaymentTypeID)
		--	ON p.PersonsID = ppp2.PersonsID AND t2.intLoop = 2
		--LEFT OUTER JOIN (PremiumPaymentProcessed ppp3
		--	INNER JOIN #tblPremiumPayment t3 ON ppp3.PremiumPaymentID = t3.PremiumPaymentID
		--	INNER JOIN EmployersLocation el3 ON ppp3.EmployersLocationID = el3.EmployersLocationID
		--	INNER JOIN eePaymentType ee3 ON ppp3.eePaymentTypeID = ee3.eePaymentTypeID)
		--	ON p.PersonsID = ppp3.PersonsID AND t3.intLoop = 3
		--LEFT OUTER JOIN (PremiumPaymentProcessed ppp4
		--	INNER JOIN #tblPremiumPayment t4 ON ppp4.PremiumPaymentID = t4.PremiumPaymentID
		--	INNER JOIN EmployersLocation el4 ON ppp4.EmployersLocationID = el4.EmployersLocationID
		--	INNER JOIN eePaymentType ee4 ON ppp4.eePaymentTypeID = ee4.eePaymentTypeID)
		--	ON p.PersonsID = ppp4.PersonsID AND t4.intLoop = 4
		--LEFT OUTER JOIN (PremiumPaymentProcessed ppp5
		--	INNER JOIN #tblPremiumPayment t5 ON ppp5.PremiumPaymentID = t5.PremiumPaymentID
		--	INNER JOIN EmployersLocation el5 ON ppp5.EmployersLocationID = el5.EmployersLocationID
		--	INNER JOIN eePaymentType ee5 ON ppp5.eePaymentTypeID = ee5.eePaymentTypeID)
		--	ON p.PersonsID = ppp5.PersonsID AND t5.intLoop = 5
	WHERE	p.EmployersID = @intEmployersID
		AND pppb.ProductsID = 0
		AND ofv.OrgFieldLabel = 'Pay Type'

	INSERT INTO #tblOptOutsWithPreviousCoverage
	SELECT	DISTINCT t.PersonsCoverageID
	FROM	#tblOverPaid t
		INNER JOIN (PersonCoverageHistory pch 
			INNER JOIN Options o on pch.OptionsID = o.OptionsID)
			ON t.PersonsCoverageID = pch.PersonsCoverageID
	WHERE	t.OptOutFlag = 1 
		AND o.OptOutFlag = 0
	-- PBI #33803 - Remove records that were previously opted out, unless they have positive balance
	DELETE 	#tblOverPaid
	WHERE	OptOutFlag = 1 
		AND PersonsCoverageID NOT IN (SELECT PersonsCoverageID FROM #tblOptOutsWithPreviousCoverage)
		--AND Balance <= 0 -- PBI #33803 - Keep members that have history optoutflag=1 and positive balance
	-- PBI #26042 - Remove records where paid date is in the same month and the balance is zero
	DELETE #tblOverPaid
	WHERE DateDiff(month,CoverageEndDate,PaidThroughDate) = 0
		AND balance = 0


	INSERT INTO #tblOverPaid
	SELECT	DISTINCT p.PersonsID,
		p.SSN,
		p.LastName,
		p.FirstName,
		p.Address,
		p.Address2,
		p.City,
		p.State,
		p.Zip,
		ee.Description,
		p.HireDate,
		p.TerminationDate,
		p.RetirementDate,
		el.Name,
		p.LocationChangeDate,
		c.ClassName,
		p.ClassDate,
		ofv.OrgFieldValue,
		pc.PaidThroughDate,
		pppb.Balance,
		pc.MonthlyCostPost,
		pc.PersonsCoverageID,
		o.OptionName,
		o.OptionsID,
		o.OptOutFlag,
		pc.CoverageEndDate,
		ppp1.PaymentType,
		ppp1.EmployerLocationName,
		ppp1.PaymentAmount,
		ppp1.PaymentDate,
		ppp1.PaymentLoadDate,
		ppp2.PaymentType,
		ppp2.EmployerLocationName,
		ppp2.PaymentAmount,
		ppp2.PaymentDate,
		ppp2.PaymentLoadDate,
		ppp3.PaymentType,
		ppp3.EmployerLocationName,
		ppp3.PaymentAmount,
		ppp3.PaymentDate,
		ppp3.PaymentLoadDate,
		ppp4.PaymentType,
		ppp4.EmployerLocationName,
		ppp4.PaymentAmount,
		ppp4.PaymentDate,
		ppp4.PaymentLoadDate,
		ppp5.PaymentType,
		ppp5.EmployerLocationName,
		ppp5.PaymentAmount,
		ppp5.PaymentDate,
		ppp5.PaymentLoadDate,
		el.EmployerKey,
		comment.Comment,
		pppb.DataChangeDate
	FROM	Persons p 
		INNER JOIN PremiumPersonProductBalance pppb on p.PersonsID = pppb.PersonsID
		left JOIN eePersonStatus ee ON p.eePersonStatusID = ee.eePersonStatusID
		left JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID
		left JOIN Classes c ON p.eeClassID = c.eeClassID AND p.EmployersID = c.EmployersID
		left JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID AND ofv.OrgFieldLabel = 'Pay Type')
			ON p.PersonsID = pov.PersonsID
		left JOIN (PersonCoverage pc INNER JOIN Options o ON pc.OptionsID = o.OptionsID)
			ON p.PersonsID = pc.PersonsID
				and pc.EmployersID = @intEmployersID
		LEFT OUTER JOIN (#tblCommentID tcID INNER JOIN PersonsComment comment ON tcID.PersonsCommentID = comment.PersonsCommentID) 
			ON p.PersonsID = tcID.PersonsID
		LEFT OUTER JOIN #tblPremiumPaymentWithDetails ppp1
			on p.PersonsID = ppp1.PersonsID and ppp1.intLoop = 1
		LEFT OUTER JOIN #tblPremiumPaymentWithDetails ppp2
			on p.PersonsID = ppp2.PersonsID and ppp2.intLoop = 2
		LEFT OUTER JOIN #tblPremiumPaymentWithDetails ppp3
			on p.PersonsID = ppp3.PersonsID and ppp3.intLoop = 3
		LEFT OUTER JOIN #tblPremiumPaymentWithDetails ppp4
			on p.PersonsID = ppp4.PersonsID and ppp4.intLoop = 4
		LEFT OUTER JOIN #tblPremiumPaymentWithDetails ppp5
			on p.PersonsID = ppp5.PersonsID and ppp5.intLoop = 5
	WHERE	p.EmployersID = @intEmployersID
		AND pppb.ProductsID = 0
		--and pc.PersonsID is null
		and pppb.Balance > 0
		--and not exists (select *
		--				from PersonCoverage
		--				where PersonCoverage.PersonsID = p.PersonsID)
		and not exists (select *
						from #tblOverPaid
						where p.PersonsID = #tblOverPaid.PersonsID)




	-- Finally select the results set
	SELECT	DISTINCT SSN AS [SSN],
		LastName AS [Last Name],
		FirstName AS [First Name],
		Address AS [Address Line 1],
		Address2 AS [Address Line 2],
		City AS [City],
		State AS [State],
		Zip AS [Zip],
		Description AS [Status],
		convert(varchar,HireDate,101) AS [1st PERA Membership Contribution],
		convert(varchar,TerminationDate,101) AS [Terminated PERA Membership],
		convert(varchar,RetirementDate,101) AS [Retirement Date],
		LocationName AS [Location Name],
		EmployerKey AS [Location Number],
		convert(varchar,LocationChangeDate,101) AS [Location Change Date],
		ClassName AS [Class],
		convert(varchar,ClassDate,101) AS [Class Change Date],
		OrgFieldValue AS [Pay Type],
		convert(varchar,PaidThroughDate,101) AS [Paid Through Date],
		Balance AS [Premium Balance],
		MonthlyCostPost AS [Monthly Amt Due],
		OptionName AS [Option],
		convert(varchar,CoverageEndDate,101) AS [Option Term Date],
		PaymentType1 AS [1)Premium Payment Type],
		LocationName1 AS [1)Premium Payment Location],
		PaymentAmount1 AS [1)Premium Payment Amount],
		convert(varchar,PaymentDate1,101) AS [1)Date of Paycheck],
		convert(varchar,PaymentLoadDate1,101) AS [1)Date UP Received Payment],
		PaymentType2 AS [2)Premium Payment Type],
		LocationName2 AS [2)Premium Payment Location],
		PaymentAmount2 AS [2)Premium Payment Amount],
		convert(varchar,PaymentDate2,101) AS [2)Date of Paycheck],
		convert(varchar,PaymentLoadDate2,101) AS [2)Date UP Received Payment],
		PaymentType3 AS [3)Premium Payment Type],
		LocationName3 AS [3)Premium Payment Location],
		PaymentAmount3 AS [3)Premium Payment Amount],
		convert(varchar,PaymentDate3,101) AS [3)Date of Paycheck],
		convert(varchar,PaymentLoadDate3,101) AS [3)Date UP Received Payment],
		PaymentType4 AS [4)Premium Payment Type],
		LocationName4 AS [4)Premium Payment Location],
		PaymentAmount4 AS [4)Premium Payment Amount],
		convert(varchar,PaymentDate4,101) AS [4)Date of Paycheck],
		convert(varchar,PaymentLoadDate4,101) AS [4)Date UP Received Payment],
		PaymentType5 AS [5)Premium Payment Type],
		LocationName5 AS [5)Premium Payment Location],
		PaymentAmount5 AS [5)Premium Payment Amount],
		convert(varchar,PaymentDate5,101) AS [5)Date of Paycheck],
		convert(varchar,PaymentLoadDate5,101) AS [5)Date UP Received Payment],
		Comment
	FROM	#tblOverPaid
	ORDER BY Description, SSN
END

DROP TABLE #tblPremiumPayment
DROP TABLE #tblPersons
DROP TABLE #tblPersonCoverage
DROP TABLE #tblOptOutsWithPreviousCoverage
DROP TABLE #tblOverPaid
DROP TABLE #tblCommentID
drop table #tblPremiumPaymentWithDetails
