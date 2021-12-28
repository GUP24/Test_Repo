SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_PLIC_C06_UHC_FSA    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_PLIC_C06_UHC_FSA]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_PLIC_C06_UHC_FSA]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_PLIC_C06_UHC_FSA] (	@intEmployersID as int,
														@intJobsID 		as int)

AS


DECLARE @dteTemp 	datetime

/*
	DECLARE @intEmployersID int
	DECLARE	@intJobsID as int
	
	SET @intEmployersID = 49
	SET @intJobsID = 101
*/						

--Get the Date of 1/1/CurrentYear
--SET @dteTemp = CAST('1/1/' + CAST(DATEPART(yyyy,GETDATE()) as varchar) as datetime)
SELECT	@dteTemp = MAX(ProductPlanStartDate)
FROM	camProducts
WHERE	EmployerKey IN ('17','18')


--Purge the data for the load
DELETE 	DataOutPLICC06UHCFSADetail
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID


/************************************************************
--Insert new PERSON Data for DataOutPLICC06UHCFSADetail
************************************************************/
INSERT INTO [DataOutPLICC06UHCFSADetail] (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[PersonsID],
	--[Filler1],
	[SSN],
	--[Filler3],
	[EmployeeLastName],
	[EmployeeFirstName],
	[EmployeeMiddleInitial],
	--[Filler7],
	--[Filler8],
	[EmployeeStreetAddress],
	[EmployeeStreetAddress2],
	[EmployeeCityAddress],
	[EmployeeState],
	--[Filler13],
	[EmployeeZip],
	--[Filler15],
	[Filler16],							-- HTB 20021007. Now contains DateOfBirth
	--[PolicyNumber],
	--[PlanCode],
	[PlanEffectiveDate]
	--[ReportingCode1],
	--[Filler21],
	--[ReportingCode2],
	--[Filler23],
	--[EnrollmentDate],
	--[Filler25],
	--[ContributionType1],
	--[ContributionSourceCode1],
	--[ContributionSign1],
	--[ContributionAmount1],
	--[ContributionType2],
	--[ContributionSourceCode2],
	--[ContributionSign2],
	--[ContributionAmount2],
	--[ContributionType3],
	--[ContributionSourceCode3],
	--[ContributionSign3],
	--[ContributionAmount3],
	--[ContributionType4],
	--[ContributionSourceCode4],
	--[ContributionSign4],
	--[ContributionAmount4],
	--[AutomaticSubmissionIndicator],
	--[Filler43],
	--[TerminationDate],
	--[ContinuationIndicator],
	--[HealthCareElectionAmount],
	--[HealthCareEffectiveDate]
	--[Filler48],
	--[EFTIndicator],
	--[BankRoutingNumber],
	--[BankAccountNumber],
	--[AccountType],
	--[Filler53],
	--[PrefundSign],
	--[PrefundAmount],
	--****[DependentCareTerminationDate],
	--****[DependentCareElectionEffectiveDate],
	--****[DependentCareElectionAmount]
	--[ErrorFlag],
	--[ActionFlag] 
	)
	(SELECT DISTINCT P.mapEmployersID,
		P.mapJobsID,
		P.mapFileLoadLogID,
		P.PersonsID,
		--
		P.SSN,
		--
		P.LastName,
		P.FirstName,
		P.MiddleName,
		--
		--
		P.Address,
		P.Address2,
		P.City,
		P.State,
		--
		P.Zip,
		--
		P.DateOfBirth,
		--
		--
		@dteTemp
		--
		--
		--
		--
		--PC.CoverageBeginDate,
		--
		--
		--
		--
		--
		--
		--
		--
		--
		--
		--
		--
		--
		--
		--
		--
		--
		--
		--
		--PC.CoverageEndDate,
		--
		--PC.GoalAmount,
		--PC.CoverageBeginDate
		--
		--
		--
		--
		--
		--
		--
		--
		--
		--
		--
		--
		--
	FROM 	Persons P 
			INNER JOIN PersonCoverage PC	
				ON P.PersonsID = PC.PersonsID
			INNER JOIN camProducts PROD 
				ON PC.ProductsID = PROD.ProductsID
			INNER JOIN camOptions OPT 
				ON PC.OptionsID = OPT.OptionsID
				AND PC.ProductsID = OPT.ProductsID
			INNER JOIN camEmployersLocation EL 
				ON P.EmployersLocationID = EL.EmployersLocationID
			INNER JOIN camOrgFieldsValues31 OFV3 
				ON P.OrgField3ID = OFV3.OrgFieldID
			INNER JOIN camOrgFieldsValues31 OFV1 
				ON P.OrgField1ID = OFV1.OrgFieldID
			INNER JOIN camPayCycle CPC 
				ON P.PayCycleID = CPC.PayCycleID
	WHERE 	(
			(
			PROD.EmployerKey = '17'						-- This is FSA Medical
			AND	OPT.OptOutFlag = '0'
			AND (
				PC.CoverageEndDate IS NULL OR
				PC.CoverageEndDate >= @dteTemp
				)
			)
		OR	(
			PROD.EmployerKey = '18'						-- This is FSA Dependent
			AND	OPT.OptOutFlag = '0'
			AND (
				PC.CoverageEndDate IS NULL OR
				PC.CoverageEndDate >= @dteTemp
				)
			)
			)
	--AND		OFV3.OrgFieldLabel = 'Accounting Code'
	AND 	OFV3.EmployerKey = '1'
	--AND		OFV1.OrgFieldLabel = 'Payroll System Code'
	AND		(	ISNUMERIC(OFV1.EmployerKey) = 1
			AND	CAST(OFV1.EmployerKey as int) < 100
			)
	AND 	CPC.EmployerKey = '2'
	AND 	CHARINDEX('-', EL.EmployerKey,1) = 0		-- Excluding test locations
	AND 	P.mapEmployersID = @intEmployersID
	AND 	P.mapJobsID = @intJobsID
	AND		PC.mapJobsID = @intJobsID)
	
	
/************************************************************
--UPDATE DataOutPLICC06UHCFSADetail to Get the Medical Care Coverages
************************************************************/
UPDATE 	UHC
SET 	[EnrollmentDate] = PC.CoverageBeginDate,
		[TerminationDate] = PC.CoverageEndDate,
		[HealthCareElectionAmount] = PC.GoalAmount,
		[HealthCareEffectiveDate] = PC.CoverageBeginDate
FROM 	DataOutPLICC06UHCFSADetail UHC
		INNER JOIN PersonCoverage PC ON UHC.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
					AND PC.ProductsID = OPT.ProductsID
WHERE 	PROD.EmployerKey = '17'	--This is FSA Medical
AND		OPT.OptOutFlag = '0'
AND 	(
		PC.CoverageEndDate IS NULL OR
		PC.CoverageEndDate >= @dteTemp
		)
AND 	UHC.mapEmployersID = @intEmployersID
AND 	UHC.mapJobsID = @intJobsID
AND 	PC.mapEmployersID = @intEmployersID
AND		PC.mapJobsID = @intJobsID
	

/************************************************************
--UPDATE DataOutPLICC06UHCFSADetail to Get the Dependent Care Coverages
************************************************************/

UPDATE UHC
SET 	DependentCareTerminationDate = PC.CoverageEndDate,
		DependentCareElectionEffectiveDate = PC.CoverageBeginDate,
		DependentCareElectionAmount = PC.GoalAmount
FROM 	DataOutPLICC06UHCFSADetail UHC
		INNER JOIN PersonCoverage PC ON UHC.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
					AND PC.ProductsID = OPT.ProductsID
WHERE 	PROD.EmployerKey = '18'	--This is FSA Dependent
AND		OPT.OptOutFlag = '0'
AND 	(
		PC.CoverageEndDate IS NULL OR
		PC.CoverageEndDate >= @dteTemp
		)
AND 	UHC.mapEmployersID = @intEmployersID
AND 	UHC.mapJobsID = @intJobsID
AND 	PC.mapEmployersID = @intEmployersID
AND		PC.mapJobsID = @intJobsID


/************************************************************
--UPDATE DataOutPLICC06UHCFSADetail to Get EnrollmentDate
************************************************************/
UPDATE 	UHC
SET 	[EnrollmentDate] = PC.CoverageBeginDate
FROM 	DataOutPLICC06UHCFSADetail UHC
		INNER JOIN PersonCoverage PC ON UHC.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
					AND PC.ProductsID = OPT.ProductsID
WHERE 	PROD.EmployerKey = '18'	--This is FSA Dependent
AND		OPT.OptOutFlag = '0'
AND		(
		UHC.EnrollmentDate IS NULL OR
		PC.CoverageBeginDate < UHC.EnrollmentDate
		)
AND		PC.CoverageBeginDate IS NOT NULL
AND 	(
		PC.CoverageEndDate IS NULL OR
		PC.CoverageEndDate >= @dteTemp
		)
AND 	UHC.mapEmployersID = @intEmployersID
AND 	UHC.mapJobsID = @intJobsID
AND 	PC.mapEmployersID = @intEmployersID
AND		PC.mapJobsID = @intJobsID


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

