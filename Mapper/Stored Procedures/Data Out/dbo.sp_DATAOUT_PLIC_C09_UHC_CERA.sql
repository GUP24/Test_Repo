SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_PLIC_C09_UHC_CERA    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_PLIC_C09_UHC_CERA]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_PLIC_C09_UHC_CERA]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_PLIC_C09_UHC_CERA] (		@intEmployersID int,
							@intJobsID as int)
AS

DECLARE @dteTemp	datetime

/*
	DECLARE @intEmployersID int
	DECLARE	@intJobsID int
	
	SET @intEmployersID = 49
	SET @intJobsID = 103
						
*/						


--Get the Date of 1/1/CurrentYear
--SET @dteTemp = CAST('1/1/' + CAST(DATEPART(yyyy,GETDATE()) as varchar) as datetime)
SELECT	@dteTemp = MAX(ProductPlanStartDate)
FROM	camProducts
WHERE	EmployerKey IN ('19','20')


--Purge the data for the load
DELETE 	DataOutPLICC08C09UHCCERADetail
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID


/************************************************************
--Insert new PERSON Data for DataOutPLICC08C09UHCCERADetail
************************************************************/
INSERT INTO [DataOutPLICC08C09UHCCERADetail] (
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
	[EmployeeStreetAddress1],
	[EmployeeStreetAddress2],
	[EmployeeCityAddress],
	[EmployeeState],
	--[Filler12],
	[EmployeeZip5],
	[EmployeeZip4],
	--[Filler15],
	--[TransportationPolicyNumber],
	--[PlanCode],
	[PlanEffectiveDate],
	--[ReportingCode1],
	--[ReportingCode2],
	--[EmployeeEnrollmentDate],
	[EmployeeTerminationDate]
	--[Filler23],
	--[ContributionType1],
	--[ContributionSourceCode1],
	--[ContributionSign1],
	--[ContributionAmount1],
	--[ContributionType2],
	--[ContributionSourceCode2],
	--[ContributionSign2],
	--[ContributionAmount2],
	--[Filler32],
	--[EFTIndicator],
	--[BankRoutingNumber],
	--[BankAccountNumber],
	--[AccountType],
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
		P.Address,
		P.Address2,
		P.City,
		P.State,
		--
		P.Zip,
		P.Zip,
		@dteTemp,
		P.TerminationDate
	FROM 	Persons P 
		INNER JOIN PersonCoverage PC	ON P.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
					AND PC.ProductsID = OPT.ProductsID
		INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
		INNER JOIN camOrgFieldsValues31 OFV3 ON P.OrgField3ID = OFV3.OrgFieldID
		INNER JOIN camOrgFieldsValues31 OFV1 ON P.OrgField1ID = OFV1.OrgFieldID
		INNER JOIN camPayCycle CPC ON P.PayCycleID = CPC.PayCycleID
	WHERE 	((PROD.EmployerKey = '19'	--This is FSA Medical
			AND	OPT.OptOutFlag = '0'
			AND 	(PC.CoverageEndDate IS NULL
				OR	PC.CoverageEndDate >= @dteTemp))
		OR	(PROD.EmployerKey = '20'	--This is FSA Dependent
			AND	OPT.OptOutFlag = '0'
			AND 	(PC.CoverageEndDate IS NULL
				OR	PC.CoverageEndDate >= @dteTemp)))	
	--AND	OFV3.OrgFieldLabel = 'Accounting Code'
	AND 	(OFV3.EmployerKey = '1'
			OR OFV3.EmployerKey = '2')
	--AND	OFV1.OrgFieldLabel = 'Payroll System Code'
	AND		(	ISNUMERIC(OFV1.EmployerKey) = 1
			AND CAST(OFV1.EmployerKey as int) > 99
			)
	AND 	CPC.EmployerKey = '3'	
	AND 	CHARINDEX('-',EL.EmployerKey,1) = 0
	AND 	P.mapEmployersID = @intEmployersID
	AND 	P.mapJobsID = @intJobsID
	AND	PC.mapJobsID = @intJobsID)
		

/************************************************************
--UPDATE DataOutPLICC08C09UHCCERADetail to Get the FSA Dates
************************************************************/


UPDATE UHC
SET 	[EmployeeEnrollmentDate] = PC.CoverageBeginDate,
	[ContributionType1] = 'PAR'
FROM 	DataOutPLICC08C09UHCCERADetail UHC
	INNER JOIN PersonCoverage PC ON UHC.PersonsID = PC.PersonsID
	INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
	INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
				AND PC.ProductsID = OPT.ProductsID
	WHERE 	PROD.EmployerKey = '19'	--This is FSA PAR
	AND	OPT.OptOutFlag = '0'
	AND	PC.CoverageBeginDate IS NOT NULL
	AND 	(PC.CoverageEndDate IS NULL
		OR	PC.CoverageEndDate >= @dteTemp)
	AND 	UHC.mapEmployersID = @intEmployersID
	AND 	UHC.mapJobsID = @intJobsID
	AND 	PC.mapEmployersID = @intEmployersID
	AND	PC.mapJobsID = @intJobsID


UPDATE UHC
SET 	[ContributionType1] = 'COM'
FROM 	DataOutPLICC08C09UHCCERADetail UHC
	INNER JOIN PersonCoverage PC ON UHC.PersonsID = PC.PersonsID
	INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
	INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
				AND PC.ProductsID = OPT.ProductsID
	WHERE 	PROD.EmployerKey = '20'	--This is FSA COM
	AND	OPT.OptOutFlag = '0'
	AND	PC.CoverageBeginDate IS NOT NULL
	AND 	(PC.CoverageEndDate IS NULL
		OR	PC.CoverageEndDate >= @dteTemp)
	AND 	UHC.mapEmployersID = @intEmployersID
	AND 	UHC.mapJobsID = @intJobsID
	AND 	PC.mapEmployersID = @intEmployersID
	AND	PC.mapJobsID = @intJobsID
	

UPDATE UHC
SET 	[EmployeeEnrollmentDate] = PC.CoverageBeginDate
FROM 	DataOutPLICC08C09UHCCERADetail UHC
	INNER JOIN PersonCoverage PC ON UHC.PersonsID = PC.PersonsID
	INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
	INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
				AND PC.ProductsID = OPT.ProductsID
	WHERE 	PROD.EmployerKey = '20'	--This is FSA Dependent
	AND	OPT.OptOutFlag = '0'
	AND	(UHC.EmployeeEnrollmentDate IS NULL
		OR	PC.CoverageBeginDate < UHC.EmployeeEnrollmentDate)
	AND	PC.CoverageBeginDate IS NOT NULL
	AND 	(PC.CoverageEndDate IS NULL
		OR	PC.CoverageEndDate >= @dteTemp)
	AND 	UHC.mapEmployersID = @intEmployersID
	AND 	UHC.mapJobsID = @intJobsID
	AND 	PC.mapEmployersID = @intEmployersID
	AND	PC.mapJobsID = @intJobsID



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

