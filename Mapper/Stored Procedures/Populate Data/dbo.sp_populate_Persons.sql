SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_populate_Persons    Script Date: 4/5/2002 10:25:45 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_populate_Persons]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_populate_Persons]
GO



CREATE PROCEDURE [dbo].[sp_populate_Persons]
	@iEmpID	int,
	@iJobId	int


/******************************************************************
Purpose :   This stored procedure will populate data from the BAFFInEmployees table
			o the Persons table

Inputs  :	@iEmpID		Employers ID
			@iJobID		Job ID

Returns :   None

Authors :	Hung Bui	Created		08/16/2001
			Hung Bui	Modified	05/09/2002
									Added code for 4.0
			Hung Bui	Modified	05/10/2002
									Added code for SSNFlag, HandicapStatus, HCEFlag
			Hung Bui	Modified	07/17/2002
									Clean up for 4.5
			Hung Bui	Modified	08/14/2002
									Default PreviouseeClassID to eeClassID because there is now a DB constraint
									This will work for insert only. We turned off the flag to update 
									PreviouseeClassID.
			Hung Bui	Modified	03/12/2003
									Clean up for 5.0
			Hung Bui	Modified	04/11/2003
									Added code for NextYearSalaries50
			Thuy Bui	Modified	09/16/2003
									Correct PayCycleID bug in NextYearSalaries50 code
			Thuy Bui	07/11/2005	Added code to store initial user name & password in Persons50
			Thuy Bui	08/08/2005	Only populate PersonOrgDateValue50 & PersonOrgValue50 tables if there are at least
									one non null value existed.
			R.Collins	08/23/2005	Removed TRUNC. and Replaced with DELETE FROM
			Thuy Bui	12/05/2005	Populate [InitialUserName] & [InitialPassword]
			Thuy Bui	12/14/2005	PersonSalaryValue50 - Cannot convert .00 to money. We need to convert it to float first.
			
			R.Collins	10/16/2008	Added Persons66 Population
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @iErrNo	int
DECLARE @iAuditID	int

DECLARE	@vcMsg	varchar(255)

/*
DECLARE	@iEmpID	int,
		@iJobId	int

SELECT	@iEmpID	=	xxx,
		@iJobId	=	xxx
*/

SET @iAuditID = -99


-- Clean out old data
DELETE FROM Persons50
DELETE FROM Persons66
DELETE FROM PersonCOBCoverage50
DELETE FROM PersonInfoValue50
DELETE FROM PersonOrgDateValue50
DELETE FROM PersonOrgValue50
DELETE FROM PersonSalaryIllustration50
DELETE FROM PersonSalaryValue50
DELETE FROM PersonAdditionalInfo50
DELETE FROM NextYearSalaries50


IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1
		
		GOTO ERRORHANDLER
	END
	

BEGIN TRANSACTION Insert_Employee_Information


-- Add new data for Persons50
INSERT 	INTO Persons50
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		[CampusPersonsID],
		[EmployersID],
		[EmployersLocationID],
		[MapperID],
		[eeSalutationID],
		[FirstName],
		[MiddleName],
		[LastName],
		[NameSuffix],
		[eeGenderID],
		[SSN],
		[TaxID],
		[DateOfBirth],
		[BirthState],
		[eeMaritalStatusID],
		[Title],
		[Department],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[County],
		[Country],
		[HomePhone],
		[WorkPhone],
		[CellularPhone],
		[Fax],
		[Email],
		[OccupationCode],
		[OverrideEligibilityFlag],
		[OverrideZip],
		[OverrideState],
		[HandiCapStatus],
		[eeClassID],
		[PreviouseeClassID],
		[eePersonStatusID],
		[PayCycleID],
		[HoursWorkedPerWeek],
		[PayCheckFreq],
		[HireDate],
		[LocationChangeDate],
		[AddressChangeDate],
		[AdjustedHireDate],
		[TerminationDate],
		[LastTerminationDate],
		[RetirementDate],
		[LeaveofAbsenceDate],
		[LeaveofAbsenceReturnDate],
		[LTDDate],
		[LTDReturnDate],
		[DeathDate],
		[ClassDate],
		[UserName],
		[LogonID],
		[EmployerKey],
		[LeaveOfAbsenceReason],
		[TerminationReason],
		[MedicareABeginDate],
		[MedicareAEndDate],
		[MedicareBBegindate],
		[MedicareBEndDate],
		[MedicareNumber],
		[MedicareReason],
		[HCEFlag],
		[SSNFlag],
		[IVRPin],
		[DataChangeDate],
		[AuditLogonID],
		[ChangeFlag],
		[InitialUserName],
		[InitialPassword]
		)
SELECT	
		DISTINCT
		mapEmployersID AS mapEmployersID,
		mapJobsID AS mapJobsID,
		mapFileLoadLogID AS mapFileLoadLogID,		
		RecordID AS PersonsID,
		Null AS CampusPersonsID,
		ce.EmployersID AS EmployersID,
		CAST(EmployersLocationName AS int) AS EmployersLocationID,
		Null AS MapperID,
		CAST(SalutationID AS int) AS eeSalutationID,
		FirstName AS FirstName,
		MiddleName AS MiddleName,
		LastName AS LastName,
		NameSuffix AS NameSuffix,
		CAST(GenderID AS int) AS eeGenderID,
		SSN AS SSN,
		Null AS TaxID,
		DateOfBirth AS DateOfBirth,
		ISNULL(BirthState, 'xx') AS BirthState,
		CAST(MaritalStatusID AS int) AS eeMaritalStatusID,
		Title AS Title,
		Department AS Department,
		Address AS Address,
		Address2 AS Address2,
		City AS City,
		State AS State,
		Zip =
			CASE
				WHEN e.ZipExt IS NOT NULL THEN LTRIM(RTRIM(e.Zip)) + '-' + LTRIM(RTRIM(e.ZipExt))
				ELSE e.Zip
			END,
		County AS County,
		Country AS Country,
		HomePhone AS HomePhone,
		WorkPhone AS WorkPhone,
		CellularPhone AS CellularPhone,
		Fax AS Fax,
		Email AS Email,
		OccupationCode AS OccupationCode,
		OverrideEligibilityFlag AS OverrideEligibilityFlag,
		OverrideZip AS OverrideZip,
		OverrideState AS OverrideState,
		0 AS HandiCapStatus,
		CAST(ClassID AS int) AS eeClassID,
		-- HTB CODECHANGE 20020814
		CAST(ClassID AS int) AS PreviouseeClassID,	
		CAST(PersonStatusID AS int) AS eePersonStatusID,
		PayCycleID AS PayCycleID,
		CAST(ISNULL(HoursWorkedPerWeek, 0) AS float) AS HoursWorkedPerWeek,
		CAST(ISNULL(PayCheckFreq, 0) AS int) AS PayCheckFreq,
		HireDate AS HireDate,
		LocationChangeDate AS LocationChangeDate,
		AddressChangeDate AS AddressChangeDate,
		AdjustedHireDate AS AdjustedHireDate,
		TerminationDate AS TerminationDate,
		Null AS LastTerminationDate,
		RetirementDate AS RetirementDate,
		LeaveofAbsenceDate AS LeaveofAbsenceDate,
		LeaveofAbsenceReturnDate AS LeaveofAbsenceReturnDate,
		LTDDate AS LTDDate,
		LTDReturnDate AS LTDReturnDate,
		DeathDate AS DeathDate,
		ClassDate AS ClassDate,
		Null AS UserName,
		Null AS LogonID,
		e.EmployerKey AS EmployerKey,
		LeaveOfAbsenceReason AS LeaveOfAbsenceReason,
		TerminationReason AS TerminationReason,
		MedicareABeginDate AS MedicareABeginDate,
		MedicareAEndDate AS MedicareAEndDate,
		MedicareBBegindate AS MedicareBBegindate,
		MedicareBEndDate AS MedicareBEndDate,
		MedicareNumber AS MedicareNumber,
		MedicareReason AS MedicareReason,
		0 AS HCEFlag,
		0 AS SSNFlag,
		IVRPin AS IVRPin,
		GETDATE() AS DataChangeDate,
		@iAuditID AS AuditLogonID,
		Null AS ChangeFlag,
		InitialUserName,
		InitialPassword
FROM	BAFFInEmployees AS e	
		INNER JOIN camEmployers AS ce	ON 	ce.EmployerKey = CAST(e.mapEmployersID AS varchar)
WHERE	e.mapJobsID = @iJobID
AND		(e.ErrorFlag IS NULL)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2
		
		GOTO ERRORHANDLER
	END
	




-- Add new data for Persons66
INSERT 	INTO Persons66
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		[CampusPersonsID],
		[EmployersID],
		[EmployersLocationID],
		[MapperID],
		[eeSalutationID],
		[FirstName],
		[MiddleName],
		[LastName],
		[NameSuffix],
		[eeGenderID],
		[SSN],
		[TaxID],
		[DateOfBirth],
		[BirthState],
		[eeMaritalStatusID],
		[Title],
		[Department],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[County],
		[Country],
		[HomePhone],
		[WorkPhone],
		[CellularPhone],
		[Fax],
		[Email],
		[OccupationCode],
		[OverrideEligibilityFlag],
		[OverrideZip],
		[OverrideState],
		[HandiCapStatus],
		[eeClassID],
		[PreviouseeClassID],
		[eePersonStatusID],
		[PayCycleID],
		[HoursWorkedPerWeek],
		[PayCheckFreq],
		[HireDate],
		[LocationChangeDate],
		[AddressChangeDate],
		[AdjustedHireDate],
		[TerminationDate],
		[LastTerminationDate],
		[RetirementDate],
		[LeaveofAbsenceDate],
		[LeaveofAbsenceReturnDate],
		[LTDDate],
		[LTDReturnDate],
		[DeathDate],
		[ClassDate],
		[UserName],
		[LogonID],
		[EmployerKey],
		[LeaveOfAbsenceReason],
		[TerminationReason],
		[MedicareABeginDate],
		[MedicareAEndDate],
		[MedicareBBegindate],
		[MedicareBEndDate],
		[MedicareNumber],
		[MedicareReason],
		[HCEFlag],
		[SSNFlag],
		[IVRPin],
		[DataChangeDate],
		[AuditLogonID],
		[ChangeFlag],
		[InitialUserName],
		[InitialPassword],
		[EmployeeID]
		)
SELECT	
		DISTINCT
		mapEmployersID AS mapEmployersID,
		mapJobsID AS mapJobsID,
		mapFileLoadLogID AS mapFileLoadLogID,		
		RecordID AS PersonsID,
		Null AS CampusPersonsID,
		ce.EmployersID AS EmployersID,
		CAST(EmployersLocationName AS int) AS EmployersLocationID,
		Null AS MapperID,
		CAST(SalutationID AS int) AS eeSalutationID,
		FirstName AS FirstName,
		MiddleName AS MiddleName,
		LastName AS LastName,
		NameSuffix AS NameSuffix,
		CAST(GenderID AS int) AS eeGenderID,
		SSN AS SSN,
		Null AS TaxID,
		DateOfBirth AS DateOfBirth,
		ISNULL(BirthState, 'xx') AS BirthState,
		CAST(MaritalStatusID AS int) AS eeMaritalStatusID,
		Title AS Title,
		Department AS Department,
		Address AS Address,
		Address2 AS Address2,
		City AS City,
		State AS State,
		Zip =
			CASE
				WHEN e.ZipExt IS NOT NULL THEN LTRIM(RTRIM(e.Zip)) + '-' + LTRIM(RTRIM(e.ZipExt))
				ELSE e.Zip
			END,
		County AS County,
		Country AS Country,
		HomePhone AS HomePhone,
		WorkPhone AS WorkPhone,
		CellularPhone AS CellularPhone,
		Fax AS Fax,
		Email AS Email,
		OccupationCode AS OccupationCode,
		OverrideEligibilityFlag AS OverrideEligibilityFlag,
		OverrideZip AS OverrideZip,
		OverrideState AS OverrideState,
		0 AS HandiCapStatus,
		CAST(ClassID AS int) AS eeClassID,
		-- HTB CODECHANGE 20020814
		CAST(ClassID AS int) AS PreviouseeClassID,	
		CAST(PersonStatusID AS int) AS eePersonStatusID,
		PayCycleID AS PayCycleID,
		CAST(ISNULL(HoursWorkedPerWeek, 0) AS float) AS HoursWorkedPerWeek,
		CAST(ISNULL(PayCheckFreq, 0) AS int) AS PayCheckFreq,
		HireDate AS HireDate,
		LocationChangeDate AS LocationChangeDate,
		AddressChangeDate AS AddressChangeDate,
		AdjustedHireDate AS AdjustedHireDate,
		TerminationDate AS TerminationDate,
		Null AS LastTerminationDate,
		RetirementDate AS RetirementDate,
		LeaveofAbsenceDate AS LeaveofAbsenceDate,
		LeaveofAbsenceReturnDate AS LeaveofAbsenceReturnDate,
		LTDDate AS LTDDate,
		LTDReturnDate AS LTDReturnDate,
		DeathDate AS DeathDate,
		ClassDate AS ClassDate,
		Null AS UserName,
		Null AS LogonID,
		e.EmployerKey AS EmployerKey,
		LeaveOfAbsenceReason AS LeaveOfAbsenceReason,
		TerminationReason AS TerminationReason,
		MedicareABeginDate AS MedicareABeginDate,
		MedicareAEndDate AS MedicareAEndDate,
		MedicareBBegindate AS MedicareBBegindate,
		MedicareBEndDate AS MedicareBEndDate,
		MedicareNumber AS MedicareNumber,
		MedicareReason AS MedicareReason,
		0 AS HCEFlag,
		0 AS SSNFlag,
		IVRPin AS IVRPin,
		GETDATE() AS DataChangeDate,
		@iAuditID AS AuditLogonID,
		Null AS ChangeFlag,
		InitialUserName,
		InitialPassword,
		EmployeeID
FROM	BAFFInEmployees AS e	
		INNER JOIN camEmployers AS ce	ON 	ce.EmployerKey = CAST(e.mapEmployersID AS varchar)
WHERE	e.mapJobsID = @iJobID
AND		(e.ErrorFlag IS NULL)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2
		
		GOTO ERRORHANDLER
	END





-- Add new data for PersonCOBCoverage50
INSERT	INTO PersonCOBCoverage50
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonCOBCoverageID],
		[CampusPersonCOBCoverageID],
		[PersonsID],
		[CampusPersonsID],
		[EmployersID],
		[PHLastName],
		[PHFirstName],
		[PHMiddleName],
		[PHSSN],
		[OICompanyName],
		[OIInsuranceType],
		[OIPlanName],
		[OIPolicyNumber],
		[OIRefQualifierID],
		[OICoverageLevel],
		[OIEffectiveDate],
		[OITerminationDate],
		[OtherEmpProdInsurance],
		[ResponsiblePayerSequence],
		[EmployerKey],
		[DataChangeDate],
		[AuditLogonID],
		[ChangeFlag]
		)
SELECT	
		DISTINCT
		COB.[mapEmployersID] AS mapEmployersID,
		COB.[mapJobsID] AS mapJobsID,
		COB.[mapFileLoadLogID] AS mapFileLoadLogID,
		COB.[RecordID] AS PersonCOBCoverageID,
		Null AS CampusPersonCOBCoverageID,
		CAST(e.[RecordID] AS int) AS PersonsID,
		Null AS CampusPersonsID,
		ce.[EmployersID] AS EmployersID,
		COB.[PHLastName] AS PHLastName,
		COB.[PHFirstName] AS PHFirstName,
		COB.[PHMiddleName] AS PHMiddleName,
		COB.[PHSSN] AS PHSSN,
		COB.[OICompanyName] AS OICompanyName,
		CAST(COB.[OIInsuranceTypeID] AS int) AS OIInsuranceType,
		COB.[OIPlanName] AS OIPlanName,
		COB.[OIPolicyNumber] AS OIPolicyNumber,
		COB.[OIRefQualifierID] AS OIRefQualifierID,
		COB.[OICoverageLevel] AS OICoverageLevel,
		CAST(COB.[OIEffectiveDate] AS smalldatetime) AS OIEffectiveDate,
		CAST(COB.[OITerminationDate] AS smalldatetime) AS OITerminationDate,
		COB.[OtherEmpProdInsurance] AS OtherEmpProdInsurance,
		CAST(COB.[ResponsiblePayerSequenceID] AS int) AS ResponsiblePayerSequence,
		COB.[EmployerKey] AS EmployerKey,
		GETDATE() AS DataChangeDate,
		@iAuditID AS AuditLogonID,
		Null AS ChangeFlag 
FROM	BAFFInEmployees AS e
		INNER JOIN camEmployers AS ce				ON 	ce.EmployerKey 	= 	CAST(e.mapEmployersID AS varchar)
		INNER JOIN DataInBAFFCOBCoverage AS COB		ON 	COB.[mapJobsID]	=	e.[mapJobsID]
													AND	COB.SSN 		= 	e.SSN
WHERE	e.mapJobsID = @iJobID
AND		(e.ErrorFlag IS NULL)
AND		(COB.ErrorFlag IS NULL)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 3
		
		GOTO ERRORHANDLER
	END
	

-- Add new data for PersonInfoValue50
INSERT	INTO PersonInfoValue50
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		[CampusPersonsID],
		[EmployersID],
		[InfoField1],
		[InfoField2],
		[InfoField3],
		[InfoField4],
		[InfoField5],
		[InfoField6],
		[InfoField7],
		[InfoField8],
		[EmployerKey],
		[DataChangeDate],
		[AuditLogonID],
		[ChangeFlag]
		)
SELECT	
		DISTINCT
		e.[mapEmployersID] AS mapEmployersID,
		e.[mapJobsID] AS mapJobsID,
		e.[mapFileLoadLogID] AS mapFileLoadLogID,
		CAST(e.[RecordID] AS int) AS PersonsID,
		Null AS CampusPersonsID,
		ce.[EmployersID] AS EmployersID,
		e.[InfoField1] AS InfoField1,
		e.[InfoField2] AS InfoField2,
		e.[InfoField3] AS InfoField3,
		e.[InfoField4] AS InfoField4,
		e.[InfoField5] AS InfoField5,
		e.[InfoField6] AS InfoField6,
		e.[InfoField7] AS InfoField7,
		e.[InfoField8] AS InfoField8,
		Null AS EmployerKey,
		GETDATE() AS DataChangeDate,
		@iAuditID AS AuditLogonID,
		Null AS ChangeFlag 
FROM	BAFFInEmployees AS e
		INNER JOIN camEmployers AS ce	ON 	ce.EmployerKey = CAST(e.mapEmployersID AS varchar)
WHERE	e.mapJobsID = @iJobID
AND		(e.ErrorFlag IS NULL)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 4
		
		GOTO ERRORHANDLER
	END
	

-- Add new data for PersonOrgDateValue50
INSERT	INTO PersonOrgDateValue50
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		[CampusPersonsID],
		[EmployersID],
		[OrgDate1],
		[OrgDate2],
		[OrgDate3],
		[OrgDate4],
		[OrgDate5],
		[EmployerKey],
		[DataChangeDate],
		[AuditLogonID],
		[ChangeFlag]
		)
SELECT	
		DISTINCT
		e.[mapEmployersID] AS mapEmployersID,
		e.[mapJobsID] AS mapJobsID,
		e.[mapFileLoadLogID] AS mapFileLoadLogID,
		e.[RecordID] AS PersonsID,
		Null AS CampusPersonsID,
		ce.[EmployersID] AS EmployersID,
		CAST(e.[OrgDate1] AS smalldatetime) AS OrgDate1,
		CAST(e.[OrgDate2] AS smalldatetime) AS OrgDate2,
		CAST(e.[OrgDate3] AS smalldatetime) AS OrgDate3,
		CAST(e.[OrgDate4] AS smalldatetime) AS OrgDate4,
		CAST(e.[OrgDate5] AS smalldatetime) AS OrgDate5,
		Null AS EmployerKey,
		GETDATE() AS DataChangeDate,
		@iAuditID AS AuditLogonID,
		Null AS ChangeFlag 
FROM	BAFFInEmployees AS e
		INNER JOIN camEmployers AS ce 	ON 	ce.[EmployerKey] = CAST(e.[mapEmployersID] AS varchar)
WHERE	e.[mapJobsID] = @iJobID
AND		e.[ErrorFlag] IS NULL
AND		(
			e.[OrgDate1] IS NOT NULL	OR
			e.[OrgDate2] IS NOT NULL	OR
			e.[OrgDate3] IS NOT NULL	OR
			e.[OrgDate4] IS NOT NULL	OR
			e.[OrgDate5] IS NOT NULL	
		)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 5
		
		GOTO ERRORHANDLER
	END
	

-- Add new data for PersonOrgValue50
INSERT	INTO PersonOrgValue50
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		[CampusPersonsID],
		[EmployersID],
		[OrgField1ID],
		[OrgField2ID],
		[OrgField3ID],
		[OrgField4ID],
		[OrgField5ID],
		[OrgField6ID],
		[OrgField7ID],
		[OrgField8ID],
		[OrgField9ID],
		[EmployerKey],
		[DataChangeDate],
		[AuditLogonID],
		[ChangeFlag]
		)
SELECT	
		DISTINCT
		e.[mapEmployersID] AS mapEmployersID,
		e.[mapJobsID] AS mapJobsID,
		e.[mapFileLoadLogID] AS mapFileLoadLogID,
		e.[RecordID] AS PersonsID,
		Null AS CampusPersonsID,
		ce.[EmployersID] AS EmployersID,
		CAST(e.[OrgField1ID] AS int) AS OrgField1ID,
		CAST(e.[OrgField2ID] AS int) AS OrgField2ID,
		CAST(e.[OrgField3ID] AS int) AS OrgField3ID,
		CAST(e.[OrgField4ID] AS int) AS OrgField4ID,
		CAST(e.[OrgField5ID] AS int) AS OrgField5ID,
		CAST(e.[OrgField6ID] AS int) AS OrgField6ID,
		CAST(e.[OrgField7ID] AS int) AS OrgField7ID,
		CAST(e.[OrgField8ID] AS int) AS OrgField8ID,
		CAST(e.[OrgField9ID] AS int) AS OrgField9ID,
		Null AS EmployerKey,
		GETDATE() AS DataChangeDate,
		@iAuditID AS AuditLogonID,
		Null AS ChangeFlag 

FROM	BAFFInEmployees AS e
		INNER JOIN camEmployers AS ce	ON 	ce.[EmployerKey] 	= 	CAST(e.[mapEmployersID] AS varchar)
WHERE	e.[mapJobsID] = @iJobID
AND		e.[ErrorFlag] IS NULL
AND		(
			e.[OrgField1ID] IS NOT NULL	OR
			e.[OrgField2ID] IS NOT NULL	OR
			e.[OrgField3ID] IS NOT NULL	OR
			e.[OrgField4ID] IS NOT NULL	OR
			e.[OrgField5ID] IS NOT NULL	OR
			e.[OrgField6ID] IS NOT NULL	OR
			e.[OrgField7ID] IS NOT NULL	OR
			e.[OrgField8ID] IS NOT NULL	OR
			e.[OrgField9ID] IS NOT NULL	
		)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 6
		
		GOTO ERRORHANDLER
	END
	

-- Add new data for PersonSalaryIllustration50
INSERT	INTO PersonSalaryIllustration50
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		[CampusPersonsID],
		[EmployersID],
		[WithHoldingStateCode],
		[StateMaritalStatusID],
		[GrossAnnualPay],
		[LocalTaxPercent],
		[LocalTaxDollarAmount],
		[FederalExemptions],
		[StateExemptions],
		[OtherDeductions],
		[BenefitBankAmount],
		[FicaMedicareFlag],
		[FederalMaritalStatusID],
		[GrossPayPeriodSalary],
		[StateExceptions],
		[StateExceptions1],
		[StateExceptions2],
		[StateExceptions3],
		[EmployerKey],
		[DataChangeDate],
		[AuditLogonID],
		[ChangeFlag]
		)
SELECT	
		DISTINCT
		SI.[mapEmployersID] AS mapEmployersID,
		SI.[mapJobsID] AS mapJobsID,
		SI.[mapFileLoadLogID] AS mapFileLoadLogID,
		e.[RecordID] AS PersonsID,
		Null AS CampusPersonsID,
		ce.[EmployersID] AS EmployersID,
		SI.[WithHoldingStateCode] AS WithHoldingStateCode,
		CAST(ISNULL(SI.[StateMaritalStatusID], 0) AS int) AS StateMaritalStatusID,
		CAST(ISNULL(SI.[GrossAnnualPay], 0) AS float) AS GrossAnnualPay,
		CAST(ISNULL(SI.[LocalTaxPercent], 0) AS float) AS LocalTaxPercent,
		CAST(ISNULL(SI.[LocalTaxDollarAmount], 0) AS float)AS LocalTaxDollarAmount,
		CAST(ISNULL(SI.[FederalExemptions], 0) AS smallint) AS FederalExemptions,
		CAST(ISNULL(SI.[StateExemptions], 0) AS smallint) AS StateExemptions,
		CAST(ISNULL(SI.[OtherDeductions], 0) AS float) AS OtherDeductions,
		CAST(ISNULL(SI.[BenefitBankAmount], 0) AS float) AS BenefitBankAmount,
		CAST(ISNULL(SI.[FicaMedicareFlag], 0) AS tinyint) AS FicaMedicareFlag,
		CAST(ISNULL(SI.[FederalMaritalStatusID], 0) AS int) AS FederalMaritalStatusID,
		CAST(ISNULL(SI.[GrossPayPerPayPeriod], 0) AS float) AS GrossPayPeriodSalary,
		CAST(ISNULL(SI.[StateExceptions], 0) AS float) AS StateExceptions,
		CAST(ISNULL(SI.[StateExceptions1], 0) AS float) AS StateExceptions1,
		CAST(ISNULL(SI.[StateExceptions2], 0) AS float) AS StateExceptions2,
		CAST(ISNULL(SI.[StateExceptions3], 0) AS float) AS StateExceptions3,
		SI.[EmployerKey] AS EmployerKey,
		GETDATE() AS DataChangeDate,
		@iAuditID AS AuditLogonID,
		Null AS ChangeFlag 
FROM	BAFFInEmployees AS e
		INNER JOIN camEmployers AS ce 					ON 	ce.EmployerKey 	= 	CAST(e.mapEmployersID AS varchar)
		INNER JOIN DataInBAFFSalaryIllustration AS SI	ON 	SI.mapJobsID	=	e.mapJobsID
														AND	SI.SSN 			= 	e.SSN
WHERE	e.mapJobsID = @iJobID
AND		(e.ErrorFlag IS NULL)
AND		(SI.ErrorFlag IS NULL)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 7
		
		GOTO ERRORHANDLER
	END
	

-- Add new data for PersonSalaryValue50
INSERT	INTO PersonSalaryValue50
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		[CampusPersonsID],
		[EmployersID],
		[Salary1Value],
		[Salary2Value],
		[Salary3Value],
		[Salary4Value],
		[Salary5Value],
		[Salary6Value],
		[Salary7Value],
		[EmployerKey],
		[DataChangeDate],
		[AuditLogonID],
		[ChangeFlag]
		)
SELECT	
		DISTINCT
		e.[mapEmployersID] AS mapEmployersID,
		e.[mapJobsID] AS mapJobsID,
		e.[mapFileLoadLogID] AS mapFileLoadLogID,
		e.[RecordID] AS PersonsID,
		Null AS CampusPersonsID,
		ce.[EmployersID] AS EmployersID,
		CAST(CAST(e.[Salary1Value] AS float) AS decimal(18, 2)) AS Salary1Value,
		CAST(CAST(e.[Salary2Value] AS float) AS decimal(18, 2)) AS Salary2Value,
		CAST(CAST(e.[Salary3Value] AS float) AS decimal(18, 2)) AS Salary3Value,
		CAST(CAST(e.[Salary4Value] AS float) AS decimal(18, 2)) AS Salary4Value,
		CAST(CAST(e.[Salary5Value] AS float) AS decimal(18, 2)) AS Salary5Value,
		CAST(CAST(e.[Salary6Value] AS float) AS decimal(18, 2)) AS Salary6Value,
		CAST(CAST(e.[Salary7Value] AS float) AS decimal(18, 2)) AS Salary7Value,
		Null AS EmployerKey,
		GETDATE() AS DataChangeDate,
		@iAuditID AS AuditLogonID,
		Null AS ChangeFlag 
FROM	BAFFInEmployees AS e
		INNER JOIN camEmployers AS ce	ON 	ce.EmployerKey = CAST(e.mapEmployersID AS varchar)
WHERE	e.mapJobsID = @iJobID
AND		(e.ErrorFlag IS NULL)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 8
		
		GOTO ERRORHANDLER
	END
	

/************************************************************
--Insert the PERSON Data into  -- PersonAdditionalInfo50 --
************************************************************/
INSERT	INTO PersonAdditionalInfo50(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		[CampusPersonsID],
		[EmployersID],
		[EthnicCode],
		[CitizenshipStatus],
		[HealthRelatedCode],
		[Height],
		[Weight],
		[SameMailingAddressFlag],
		[MailingAddress],
		[MailingAddress1],
		[MailingCity],
		[MailingState],
		[MailingZip],
		[MailingCounty],
		[MailingCountry],
		[DataChangeDate],
		[AuditLogonID],
		[ChangeFlag]
		)
		(
		SELECT	
				DISTINCT
				@iEmpID,                                               			-- [mapEmployersID]
				@iJobID,                                                    	-- [mapJobsID]
				EA.[mapFileLoadLogID],                                          -- [mapFileLoadLogID]
				E.[RecordID],                                                 	-- [PersonsID]
				Null,                                            				-- [CampusPersonsID]
				CE.[EmployersID],                                               -- [EmployersID]
				EA.[EthnicCode],                                                -- [EthnicCode]
				EA.[CitizenshipStatus],                                         -- [CitizenshipStatus]
				EA.[HealthRelatedCode],                                         -- [HealthRelatedCode]
				EA.[Height],                                                    -- [Height]
				EA.[Weight],                                                    -- [Weight]
				EA.[SameMailingAddressFlag],                                    -- [SameMailingAddressFlag]
				EA.[MailingAddress],                                            -- [MailingAddress]
				EA.[MailingAddress1],                                           -- [MailingAddress1]
				EA.[MailingCity],                                               -- [MailingCity]
				EA.[MailingState],                                              -- [MailingState]
				EA.[MailingZip],                                                -- [MailingZip]
				EA.[MailingCounty],                                             -- [MailingCounty]
				EA.[MailingCountry],                                            -- [MailingCountry]
				GETDATE(),                                            			-- [DataChangeDate]
				@iAuditID,                                              		-- [AuditLogonID]
				Null                                                 			-- [ChangeFlag]
		FROM	DataInBAFFEmployeeAdditionalInformation AS EA
				INNER JOIN BAFFInEmployees AS E	ON 	E.[mapJobsID] 		=	EA.[mapJobsID]
												AND	E.[SSN] 			= 	EA.[SSN]
				INNER JOIN camEmployers AS CE	ON 	CE.[EmployerKey] 	= 	CAST(EA.[mapEmployersID] AS varchar)
		WHERE	EA.[mapJobsID] = @iJobID
		AND		(EA.[ErrorFlag] IS NULL)
		)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 9
		
		GOTO ERRORHANDLER
	END
	

-- Add new data for NextYearSalaries50
INSERT	INTO NextYearSalaries50
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		[CampusPersonsID],
		[PayCycleID],
		[EmployersID],
		[Salary1Value],
		[Salary2Value],
		[Salary3Value],
		[Salary4Value],
		[Salary5Value],
		[Salary6Value],
		[Salary7Value],
		[EmployerKey],
		[DataChangeDate],
		[AuditLogonID],
		[ChangeFlag]
		)
SELECT	
		DISTINCT
		e.[mapEmployersID] AS mapEmployersID,
		e.[mapJobsID] AS mapJobsID,
		e.[mapFileLoadLogID] AS mapFileLoadLogID,
		e.[RecordID] AS PersonsID,
		Null AS CampusPersonsID,
		NYSal.[PayCycleID] AS [PayCycleID],
		ce.[EmployersID] AS EmployersID,
		CAST(NYSal.[Salary1Value] AS money) AS Salary1Value,
		CAST(NYSal.[Salary2Value] AS money) AS Salary2Value,
		CAST(NYSal.[Salary3Value] AS money) AS Salary3Value,
		CAST(NYSal.[Salary4Value] AS money) AS Salary4Value,
		CAST(NYSal.[Salary5Value] AS money) AS Salary5Value,
		CAST(NYSal.[Salary6Value] AS money) AS Salary6Value,
		CAST(NYSal.[Salary7Value] AS money) AS Salary7Value,
		Null AS EmployerKey,
		GETDATE() AS DataChangeDate,
		@iAuditID AS AuditLogonID,
		Null AS ChangeFlag 
FROM	BAFFInEmployees AS e
		INNER JOIN camEmployers AS ce					ON 	ce.EmployerKey 		= 	CAST(e.mapEmployersID AS varchar)
		INNER JOIN DataInBAFFNextYearSalaries AS NYSal	ON 	NYSal.[mapJobsID] 	= 	e.[mapJobsID]
														AND	NYSal.[SSN] 		= 	e.[SSN]
WHERE	e.[mapJobsID] = @iJobID
AND		(e.[ErrorFlag] IS NULL)
AND		(NYSal.[ErrorFlag] IS NULL)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 10
		
		GOTO ERRORHANDLER
	END
	

COMMIT TRANSACTION Insert_Employee_Information


RETURN


ERRORHANDLER:
	SELECT @vcMsg =
		CASE @iErrNo
			WHEN 1 THEN 'Cannot DELETE Persons 50 tables.'
			
			WHEN 2 THEN 'Cannot INSERT records into Persons50 table.'
			
			WHEN 3 THEN 'Cannot INSERT records into PersonCOBCoverage50 table.'
			
			WHEN 4 THEN 'Cannot INSERT records into PersonInfoValue50 table.'
			
			WHEN 5 THEN 'Cannot INSERT records into PersonOrgDateValue50 table.'
			
			WHEN 6 THEN 'Cannot INSERT records into PersonOrgValue50 table.'
			
			WHEN 7 THEN 'Cannot INSERT records into PersonSalaryIllustration50 table.'
			
			WHEN 8 THEN 'Cannot INSERT records into PersonSalaryValue50 table.'
			
			WHEN 9 THEN 'Cannot INSERT records into PersonAdditionalInfo50 table.'
			
			WHEN 10 THEN 'Cannot INSERT records into NextYearSalaries50 table.'
			
			ELSE 'Encountered unknown error.'
		END

	ROLLBACK TRANSACTION Insert_Employee_Information
		
	RAISERROR(@vcMsg, 16, 1)
	
	RETURN










GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

