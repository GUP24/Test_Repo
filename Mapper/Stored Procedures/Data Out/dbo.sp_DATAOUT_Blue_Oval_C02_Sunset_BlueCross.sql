   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_Blue_Oval_C02]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_Blue_Oval_C02]
GO



CREATE PROCEDURE dbo.sp_DATAOUT_Blue_Oval_C02 	
							(	
							@intEmployersID as int, 
							@intJobsID 	as int
							)

WITH ENCRYPTION

AS

/******************************************************************
Purpose :   This will Populate The Standard BAFF Tables with Blue
		Oval C02 Sunset Location for Blue Oval

Inputs  :   	EmployersID	@mapEmployersId 
		JobID		@mapJobsId 
		
Returns :   	None

Authors :	Christopher Richards	Created
*******************************************************************/



/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID = 55
	SET @intJobsID = 213
*/

SET NOCOUNT ON

--Purge the data for the load
DELETE  DataOutBAFF11Header
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutBAFF11Dependents
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutBAFF11Employees
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutBAFF11EmployeeCoverage
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutBAFF11EmployeePendingCoverage
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutBAFF11Trailer
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutBAFF11DependentCoverage
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID


DELETE 	DataOutBAFF11BeneficiaryCoveragePercents
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID



/************************************************************
-- Insert new PERSON Data for DataOutPLICH01HREmployees
************************************************************/
INSERT INTO DataOutBAFF11Employees(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- [RecordID],
	[PersonsID],
	[RecordType],
	[LocationName],
	[SalutationID],
	[FirstName],
	[MiddleName],
	[LastName],
	[Gender],
	[SSN],
	[DateOfBirth],
	[MaritalStatusID],
	[JobTitle],
	[Address],
	[Address2],
	[City],
	[State],
	[ZipCode],
	[ZipCodeExtension],
	[HomePhone],
	[WorkPhone],
	[CellularPhone],
	[Fax],
	[Email],
	[ClassID],
	[PersonStatusID],
	[PayCycleID],
	[HireDate],
	[AdjustedHireDate],
	[TerminationDate],
	[RetirementDate],
	[LOADate],
	[DeathDate],
	[ClassDate],
	[EmployerKey],
	[OrgField1],
	[OrgField2],
	[OrgField3],
	[OrgField4],
	[OrgField5],
	[OrgField6],
	[OrgField7],
	[OrgField8],
	[OrgField9],
	[Salary1Value],
	[Salary2Value],
	[Salary3Value],
	[OrgDate1],
	[OrgDate2],
	[OrgDate3],
	[OrgDate4],
	[OrgDate5],
	[COBRAFlag],
	[County],
	[Country],
	[HCEFlag],
	[TerminationReason],
	[HandiCapStatus],
	[AddressChangeDate],
	--[LOAReason],
	--[LOAReturnDate],
	[MedicareABeginDate],
	[MedicareAEndDate],
	[MedicareBBeginDate],
	[MedicareBEndDate],
	[MedicareNumber],
	[MedicareReason],
	[InfoField1],
	[InfoField2],
	[InfoField3],	
	[InfoField4],
	[InfoField5],
	[InfoField6],
	[InfoField7],
	[InfoField8],
	[IVRPin],
	[ErrorFlag],
	[ActionFlag])
		(SELECT DISTINCT
				P.[mapEmployersID],				--P.[mapEmployersID]
				P.[mapJobsID], 				--P.[mapJobsID]
				P.[mapFileLoadLogID],			--P.[mapFileLoadLogID]
				-- [RecordID],
				P.[PersonsID],				--P.[PersonsID]
				'EM',					-- P.[RecordType],
				CAST(P.[EmployersLocationID] AS VARCHAR),
				CAST(P.[eeSalutationID] AS VARCHAR),
				P.[FirstName],
				P.[MiddleName],
				P.[LastName],
				CAST(P.[eeGenderID] AS VARCHAR),
				P.[SSN],
				P.[DateOfBirth],
				CAST(P.[eeMaritalStatusID] AS VARCHAR),
				P.[Title],
				P.[Address],
				P.[Address2],
				P.[City],
				P.[State],
				ZipCode = 
					CASE LEN(P.[Zip])
						WHEN 5 THEN P.[Zip]
						ELSE LEFT(P.[Zip], 5)
					END,
				ZipCodeExtension = 
					CASE LEN(P.[Zip])
						WHEN 10 THEN RIGHT(P.[Zip], 4)
						ELSE Null
					END,
				P.[HomePhone],
				P.[WorkPhone],
				P.[CellularPhone],
				P.[Fax],
				P.[Email],
				CAST(P.[eeClassID] AS VARCHAR),
				CAST(P.[eePersonStatusID] AS VARCHAR),
				CAST(P.[PayCycleID] AS VARCHAR),
				P.[HireDate],
				P.[AdjustedHireDate],
				P.[TerminationDate],
				P.[RetirementDate],
				P.[LeaveOfAbsenceDate],
				P.[DeathDate],
				P.[ClassDate],
				P.[EmployerKey],
				CAST(P.[OrgField1ID] AS VARCHAR),
				CAST(P.[OrgField2ID] AS VARCHAR),
				CAST(P.[OrgField3ID] AS VARCHAR),
				CAST(P.[OrgField4ID] AS VARCHAR),
				CAST(P.[OrgField5ID] AS VARCHAR),
				CAST(P.[OrgField6ID] AS VARCHAR),
				CAST(P.[OrgField7ID] AS VARCHAR),
				CAST(P.[OrgField8ID] AS VARCHAR),
				CAST(P.[OrgField9ID] AS VARCHAR),
				CONVERT(VARCHAR, CAST(P.[Salary1Value] AS MONEY),0),
				CONVERT(VARCHAR, CAST(P.[Salary2Value] AS MONEY),0),
				CONVERT(VARCHAR, CAST(P.[Salary3Value] AS MONEY),0),
				P.[OrgDate1],
				P.[OrgDate2],
				P.[OrgDate3],
				P.[OrgDate4],
				P.[OrgDate5],
				CAST(P.[COBRAFlag] AS VARCHAR),
				P.[County],
				P.[Country],
				P.[HCEFlag],
				P.[HandiCapStatus],
				P.[TerminationReason],
				P.[AddressChangeDate],
				--P.[LOAReason],
				--P.[LOAReturnDate],
				P.[MedicareABeginDate],
				P.[MedicareAEndDate],
				P.[MedicareBBeginDate],
				P.[MedicareBEndDate],
				P.[MedicareNumber],
				P.[MedicareReason],
				P.[InfoField1],
				P.[InfoField2],
				P.[InfoField3],	
				P.[InfoField4],
				P.[InfoField5],
				P.[InfoField6],
				P.[InfoField7],
				P.[InfoField8],
				P.[IVRPin],
				Null,
				Null
			FROM 	Persons P
				INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
				INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
				INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
							AND PC.ProductsID = OPT.ProductsID
				INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
				INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersID = CE.EmployersID
					AND CEL.EmployersLocationID = P.EmployersLocationID
	WHERE 	P.mapEmployersID = @intEmployersID
	AND	P.mapJobsID = @intJobsID
	AND	(
			(
			PROD.EmployerKey = '1' 
			AND 
			OPT.EmployerKey = '3'
			)
		OR
			(
			PROD.EmployerKey = '2' 
			AND 
			OPT.EmployerKey = '4'
			)
		OR
			(
			P.SSN IN 
				(
				SELECT	DISTINCT SSN
				FROM	ArchiveDataOutBAFF11EmployeeCoverage
				WHERE	mapJobsID = @intJobsID
				)
			)
		)
	AND	CEL.EmployerKey = '171034001')
		

/************************************************************
-- Insert new PERSONCOVERAGE Data for DataOutPNMH01HREmployeeCoverage
************************************************************/
INSERT INTO DataOutBAFF11EmployeeCoverage(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- [RecordID],
	[PersonsID],
	[RecordType],
	[SSN],
	[ProductsID],
	[OptionsID],
	[HasCOB],
	[CoverageLevelsID],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[COBRABeginDate],
	[COBRAEndDate],
	[COBRAPaidThruDate],
	[EventDate],
	[PCPName1],
	[PCPName2],
	[PayPeriodCost],
	[GoalAmount],
	[MonthlyCost],
	[MonthlyPremium],
	[Volume],
	[EmployerKey],
	[ElectionTypeName],
	[EventName],
	[ErrorFlag],
	[ActionFlag])
		(SELECT	DISTINCT 
				PC.[mapEmployersID],
				PC.[mapJobsID],
				PC.[mapFileLoadLogID],
				-- PC.[RecordID],
				PC.[PersonsID],
				'EC',
				P.[SSN],
				PC.[ProductsID],
				PC.[OptionsID],
				CAST(PC.[HasCOB] AS VARCHAR),
				CAST(PC.[eeCoverageLevelsID] AS VARCHAR),
				PC.[CoverageBeginDate],
				PC.[CoverageChangeDate],
				PC.[CoverageEndDate],
				PC.[COBRABegin],
				PC.[COBRAEnd],
				PC.[COBRAPaidThru],
				PC.[EventDate],
				PC.[PCPName1],
				PC.[PCPName2],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[PayPeriodCost],0.0) AS MONEY),0),
				CONVERT(VARCHAR, CAST(ISNULL(PC.[GoalAmount],0.0) AS MONEY),0),
				CONVERT(VARCHAR, CAST(ISNULL(PC.[MonthlyCost],0.0) AS MONEY),0),
				CONVERT(VARCHAR, CAST(ISNULL(PC.[MonthlyPremuim],0.0) AS MONEY),0),
				CONVERT(VARCHAR, CAST(ISNULL(PC.[Volume],0.0) AS MONEY),0),
				PC.[EmployerKey],
				CET.[ElectionName],
				CEvnt.[EventName],
				Null,
				Null
		FROM	PersonCoverage AS PC
					INNER JOIN Persons AS P ON P.mapEmployersID = PC.mapEmployersID
								AND P.mapJobsID = PC.mapJobsID
								AND P.PersonsID = PC.PersonsID
					INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
					INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
								AND PC.ProductsID = OPT.ProductsID
					INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
					INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersID = CE.EmployersID
								AND CEL.EmployersLocationID = P.EmployersLocationID
					INNER JOIN cameeElectionType AS CET ON CET.eeElectionTypeID = PC.eeElectionTypeID
					INNER JOIN cameeEvents AS CEvnt ON CEvnt.eeEventsID = PC.eeEventID
		WHERE 	PC.mapEmployersID = @intEmployersID
		AND	PC.mapJobsID = @intJobsID
		AND	((PROD.EmployerKey = '1' AND OPT.EmployerKey = '3')
			OR
			(PROD.EmployerKey = '2' AND OPT.EmployerKey = '4'))
		AND	CEL.EmployerKey = '171034001')
		


/************************************************************
-- Insert new PERSONCOVERAGE Data for DataOutBAFF11EmployeePendingCoverage(
************************************************************/
INSERT INTO DataOutBAFF11EmployeePendingCoverage(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- [RecordID],
	[PersonsID],
	[RecordType],
	[SSN],
	[ProductsID],
	[OptionsID],
	[HasCOB],
	[CoverageLevelsID],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[COBRABeginDate],
	[COBRAEndDate],
	[COBRAPaidThruDate],
	[EventDate],
	[PCPName1],
	[PCPName2],
	[PayPeriodCost],
	[GoalAmount],
	[MonthlyCost],
	[MonthlyPremium],
	[Volume],
	[EmployerKey],
	[ElectionTypeName],
	[EventName],
	[ErrorFlag],
	[ActionFlag])		
		(SELECT	DISTINCT
				@intEmployersID,
				@intJobsID,
				PC.[mapFileLoadLogID],
				-- PC.[RecordID],
				PC.[PersonsID],
				'CP',
				P.[SSN],
				PC.[ProductsID],
				PC.[OptionsID],
				CAST(PC.[HasCOB] AS VARCHAR),
				CAST(PC.[eeCoverageLevelsID] AS VARCHAR),
				PC.[CoverageBeginDate],
				PC.[CoverageChangeDate],
				PC.[CoverageEndDate],
				PC.[COBRABegin],
				PC.[COBRAEnd],
				PC.[COBRAPaidThru],
				PC.[EventDate],
				PC.[PCPName1],
				PC.[PCPName2],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[PayPeriodCost],0.0) AS MONEY),0),
				CONVERT(VARCHAR, CAST(ISNULL(PC.[GoalAmount],0.0) AS MONEY),0),
				CONVERT(VARCHAR, CAST(ISNULL(PC.[MonthlyCost],0.0) AS MONEY),0),
				CONVERT(VARCHAR, CAST(ISNULL(PC.[MonthlyPremium],0.0) AS MONEY),0),
				CONVERT(VARCHAR, CAST(ISNULL(PC.[Volume],0.0) AS MONEY),0),
				PC.[EmployerKey],
				CET.[ElectionName],
				CEvnt.[EventName],
				Null,
				Null
		FROM	PendingPersCoverage AS PC
					INNER JOIN Persons AS P ON P.mapEmployersID = PC.mapEmployersID
								AND P.mapJobsID = PC.mapJobsID
								AND P.PersonsID = PC.PersonsID
					INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
					INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
								AND PC.ProductsID = OPT.ProductsID
					INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
					INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersID = CE.EmployersID
								AND CEL.EmployersLocationID = P.EmployersLocationID
					INNER JOIN cameeElectionType AS CET ON CET.eeElectionTypeID = PC.eeElectionTypeID
					INNER JOIN cameeEvents AS CEvnt ON CEvnt.eeEventsID = PC.eeEventID
		WHERE 	PC.mapEmployersID = @intEmployersID
		AND	PC.mapJobsID = @intJobsID
		AND	((PROD.EmployerKey = '1' AND OPT.EmployerKey = '3')
			OR
			(PROD.EmployerKey = '2' AND OPT.EmployerKey = '4'))
		AND	CEL.EmployerKey = '171034001')
	

/************************************************************
-- Insert new DEPENDENTS Data for DataOutPLICH01HRDependents
************************************************************/
INSERT INTO DataOutBAFF11Dependents(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- [RecordID],
	[PersonsID],
	[RecordType],
	[EmployeeSSN],
	[DependentsID],
	[DependentOrder],
	[IsBeneficiary],
	[FirstName],
	[MiddleName],
	[LastName],
	[Gender],
	[DependentSSN],
	[DateOfBirth],
	[MaritalStatusID],
	[JobTitle],
	[Email],
	[SameAddressAsEmployee],
	[Address],
	[Address2],
	[City],
	[State],
	[ZipCode],
	[ZipCodeExtension],
	[HomePhone],
	[WorkPhone],
	[DependentRelationID],
	[DependentStatusID],
	[EmployerKey],
	[COBRAFlag],
	[Country],
	[ErrorFlag],
	[ActionFlag])
		(SELECT	DISTINCT 
				D.[mapEmployersID],
				D.[mapJobsID],
				D.[mapFileLoadLogID],
				-- [RecordID],
				D.[PersonsID],
				'DE',
				P.[SSN],
				D.[DependentsID],
				CAST(D.[DependentOrder] AS VARCHAR),
				CAST(D.[IsBeneficiary] AS VARCHAR),
				D.[FirstName],
				D.[MiddleName],
				D.[LastName],
				CAST(D.[Gender] AS VARCHAR),
				D.[SSN],
				D.[DateOfBirth],
				CAST(D.[eeMaritalStatusID] AS VARCHAR),
				D.[Title],
				D.[Email],
				CAST(D.[SameAddressAsPerson] AS VARCHAR),
				D.[Address],
				D.[Address2],
				D.[City],
				D.[State],
				ZipCode = 
					CASE LEN(D.[Zip])
						WHEN 5 THEN D.[Zip]
						ELSE LEFT(D.[Zip], 5)
					END,
				ZipCodeExtension = 
					CASE LEN(D.[Zip])
						WHEN 10 THEN RIGHT(D.[Zip], 4)
						ELSE Null
					END,

				D.[HomePhone],
				D.[WorkPhone],
				CAST(D.[eeDependentRelationID] AS VARCHAR),
				CAST(D.[eeDependentStatusID] AS VARCHAR),
				D.[EmployerKey],
				CAST(D.[COBRAFlag] AS VARCHAR),
				'US',
				Null,
				Null
		FROM	Dependents AS D
					INNER JOIN DependentCoverage AS DC ON D.DependentsID = DC.DependentsID
					INNER JOIN PersonCoverage AS PC ON PC.PersonsCoverageID = DC.PersonsCoverageID
					INNER JOIN Persons AS P ON P.PersonsID = D.PersonsID
					INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
					INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
					INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
								AND PC.ProductsID = OPT.ProductsID
					INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersID = CE.EmployersID
						AND CEL.EmployersLocationID = P.EmployersLocationID
		WHERE 	D.mapEmployersID = @intEmployersID
		AND	D.mapJobsID = @intJobsID
		AND	((PROD.EmployerKey = '1' AND OPT.EmployerKey = '3')
			OR
			(PROD.EmployerKey = '2' AND OPT.EmployerKey = '4'))
		AND	CEL.EmployerKey = '171034001')


/************************************************************
-- Insert new DEPENDENTCOVERAGE Data for DataOutPNMH01HRDependentCoverage
************************************************************/
INSERT INTO DataOutBAFF11DependentCoverage(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- [RecordID],
	[PersonsID],
	[RecordType],
	[ProductsID],
	[OptionsID],
	[DependentsID],
	[HasCOB],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[COBRABeginDate],
	[COBRAEndDate],
	[COBRAPaidThruDate],
	[PCPName1],
	[PCPName2],
	[EmployerKey],
	[ElectionTypeName],
	[EventName],
	[ErrorFlag],
	[ActionFlag])
		(SELECT	DISTINCT 
				DC.[mapEmployersID],
				DC.[mapJobsID],
				DC.[mapFileLoadLogID],
				-- [RecordID],
				PC.[PersonsID],
				'DC',
				PC.[ProductsID],
				PC.[OptionsID],
				DC.[DependentsID],
				CAST(DC.[HasCOB] AS VARCHAR),
				DC.[CoverageBeginDate],
				DC.[CoverageChangeDate],
				DC.[CoverageEndDate],
				DC.[COBRABegin],
				DC.[COBRAEnd],
				DC.[COBRAPaidThru],
				DC.[PCPName1],
				DC.[PCPName2],
				DC.[EmployerKey],
				CET.[ElectionName],
				CEvnt.[EventName],
				Null,
				Null
		FROM	DependentCoverage AS DC
					INNER JOIN PersonCoverage AS PC ON PC.mapEmployersID = DC.mapEmployersID
						AND PC.mapJobsID = DC.mapJobsID
						AND PC.PersonsCoverageID = DC.PersonsCoverageID
					INNER JOIN Persons AS P ON P.mapEmployersID = PC.mapEmployersID
						AND P.mapJobsID = PC.mapJobsID
						AND P.PersonsID = PC.PersonsID
					INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
					INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
								AND PC.ProductsID = OPT.ProductsID
					INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
					INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersID = CE.EmployersID
						AND CEL.EmployersLocationID = P.EmployersLocationID
					INNER JOIN cameeElectionType AS CET ON CET.eeElectionTypeID = DC.eeElectionTypeID
					INNER JOIN cameeEvents AS CEvnt ON CEvnt.eeEventsID = DC.eeEventID
		WHERE 	DC.mapEmployersID = @intEmployersID
		AND	DC.mapJobsID = @intJobsID
		AND	((PROD.EmployerKey = '1' AND OPT.EmployerKey = '3')
			OR
			(PROD.EmployerKey = '2' AND OPT.EmployerKey = '4'))
		AND	CEL.EmployerKey = '171034001')


