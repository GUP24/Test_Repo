SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_BAFF11_PLIC_C02_BCBSMA_Interface    Script Date: 4/5/2002 10:25:32 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_BAFF11_PLIC_C02_BCBSMA_Interface]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_BAFF11_PLIC_C02_BCBSMA_Interface]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_BAFF11_PLIC_C02_BCBSMA_Interface](	@intEmployersID as int,
															@intJobsID 		as int)

AS

/*
	DECLARE @intEmployersID int
	DECLARE	@intJobsID as int
	
	SET @intEmployersID = 49
	SET @intJobsID = 207
*/						

SET NOCOUNT ON

--Purge the data for the load
DELETE 	DataOutBAFF11Header
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutBAFF11BeneficiaryCoveragePercents
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutBAFF11DependentCoverage
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutBAFF11Dependents
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutBAFF11EmployeeCoverage
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutBAFF11Employees
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID


/************************************************************
-- Insert new PERSON Data for DataOutBAFF11Employees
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
	[HandicapStatus],
	[AddressChangeDate],
	[LOAReason],
	[LOAReturnDate],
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
		(SELECT P.[mapEmployersID],
				P.[mapJobsID],
				P.[mapFileLoadLogID],
				-- [RecordID],
				P.[PersonsID],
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
				CAST(P.[Salary1Value] AS VARCHAR),
				CAST(P.[Salary2Value] AS VARCHAR),
				CAST(P.[Salary3Value] AS VARCHAR),
				P.[OrgDate1],
				P.[OrgDate2],
				P.[OrgDate3],
				P.[OrgDate4],
				P.[OrgDate5],
				CAST(P.[COBRAFlag] AS VARCHAR),
				P.[County],
				P.[Country],
				P.[HCEFlag],
				P.[TerminationReason],
				P.[HandicapStatus],
				P.[AddressChangeDate],
				P.[LeaveOfAbsenceReason],
				P.[LeaveOfAbsenceReturnDate],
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
				INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
				INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersID = CE.EmployersID
					AND CEL.EmployersLocationID = P.EmployersLocationID
	WHERE 	P.mapEmployersID = @intEmployersID
	AND		P.mapJobsID = @intJobsID
	AND		(CHARINDEX('-', CEL.EmployerKey, 1) = 0))
		

/************************************************************
-- Insert new PERSONCOVERAGE Data for DataOutBAFF11EmployeeCoverage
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
	[ErrorFlag],
	[ActionFlag])
		(SELECT	PC.[mapEmployersID],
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
				CAST(PC.[PayPeriodCost] AS VARCHAR),
				CAST(PC.[GoalAmount] AS VARCHAR),
				CAST(PC.[MonthlyCost] AS VARCHAR),
				CAST(PC.[MonthlyPremuim] AS VARCHAR),
				CAST(PC.[Volume] AS VARCHAR),
				PC.[EmployerKey],
				Null,
				Null
		FROM	PersonCoverage AS PC
					INNER JOIN Persons AS P ON P.mapEmployersID = PC.mapEmployersID
						AND P.mapJobsID = PC.mapJobsID
						AND P.PersonsID = PC.PersonsID
				INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
				INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersID = CE.EmployersID
					AND CEL.EmployersLocationID = P.EmployersLocationID
		WHERE 	PC.mapEmployersID = @intEmployersID
		AND		PC.mapJobsID = @intJobsID
		AND		(CHARINDEX('-', CEL.EmployerKey, 1) = 0))
		

/************************************************************
-- Insert new DEPENDENTS Data for DataOutBAFF11Dependents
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
	[County],
	[Country],
	[MedicareABeginDate],
	[MedicareAEndDate],
	[MedicareBBeginDate],
	[MedicareBEndDate],
	[MedicareNumber],
	[MedicareReason],
	[SchoolName],
	[ErrorFlag],
	[ActionFlag])
		(SELECT	D.[mapEmployersID],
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
				D.[County],
				D.[Country],
				D.[MedicareABeginDate],
				D.[MedicareAEndDate],
				D.[MedicareBBeginDate],
				D.[MedicareBEndDate],
				D.[MedicareNumber],
				D.[MedicareReason],
				D.[SchoolName],
				Null,
				Null
		FROM	Dependents AS D
					INNER JOIN Persons AS P ON P.mapEmployersID = D.mapEmployersID
						AND P.mapJobsID = D.mapJobsID
						AND P.PersonsID = D.PersonsID
					INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
					INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersID = CE.EmployersID
						AND CEL.EmployersLocationID = P.EmployersLocationID
		WHERE 	D.mapEmployersID = @intEmployersID
		AND		D.mapJobsID = @intJobsID
		AND		(CHARINDEX('-', CEL.EmployerKey, 1) = 0))


/************************************************************
-- Insert new DEPENDENTCOVERAGE Data for DataOutBAFF11DependentCoverage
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
	[ErrorFlag],
	[ActionFlag])
		(SELECT	DC.[mapEmployersID],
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
				Null,
				Null
		FROM	DependentCoverage AS DC
					INNER JOIN PersonCoverage AS PC ON PC.mapEmployersID = DC.mapEmployersID
						AND PC.mapJobsID = DC.mapJobsID
						AND PC.PersonsCoverageID = DC.PersonsCoverageID
					INNER JOIN Persons AS P ON P.mapEmployersID = PC.mapEmployersID
						AND P.mapJobsID = PC.mapJobsID
						AND P.PersonsID = PC.PersonsID
					INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
					INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersID = CE.EmployersID
						AND CEL.EmployersLocationID = P.EmployersLocationID
		WHERE 	DC.mapEmployersID = @intEmployersID
		AND		DC.mapJobsID = @intJobsID
		AND		(CHARINDEX('-', CEL.EmployerKey, 1) = 0))


/************************************************************
-- Insert new BENEFICIARYCOVERAGEPERCENTS Data for DataOutBAFF11BeneficiaryCoveragePercents
************************************************************/
INSERT INTO DataOutBAFF11BeneficiaryCoveragePercents(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- [RecordID],
	[PersonsID],
	[RecordType],
	[DependentsID],
	[ProductsID],
	[OptionsID],
	[PrimaryFlag],
	[Percentage],
	[ErrorFlag],
	[ActionFlag])
		(SELECT	BCP.[mapEmployersID],
				BCP.[mapJobsID],
				BCP.[mapFileLoadLogID],
				-- [RecordID],
				PC.[PersonsID],
				'BP',
				BCP.[DependentsID],
				PC.[ProductsID],
				PC.[OptionsID],
				CAST(BCP.[IsPrimary] AS VARCHAR),
				CAST(BCP.[Percentage] AS VARCHAR),
				Null,
				Null
		FROM	BeneficiaryCoveragePercents AS BCP
					INNER JOIN PersonCoverage AS PC ON PC.mapEmployersID = BCP.mapEmployersID
						AND PC.mapJobsID = BCP.mapJobsID
						AND PC.PersonsCoverageID = BCP.PersonsCoverageID
					INNER JOIN Persons AS P ON P.mapEmployersID = PC.mapEmployersID
						AND P.mapJobsID = PC.mapJobsID
						AND P.PersonsID = PC.PersonsID
					INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
					INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersID = CE.EmployersID
						AND CEL.EmployersLocationID = P.EmployersLocationID
		WHERE 	BCP.mapEmployersID = @intEmployersID
		AND		BCP.mapJobsID = @intJobsID
		AND		(CHARINDEX('-', CEL.EmployerKey, 1) = 0))



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

