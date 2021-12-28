CREATE PROCEDURE [STAGE].[sp_JobLogic_BAFF_EDL_Load]	
	(
			@intEmployersID  as int,   
        	@intJobsID    as int,  
        	@intLogLoadID  as int,  
        	@intTestMode  as int,  
        	@intAuditMode  as int,  
        	@intTrackChanges  as int  
	)

AS

/******************************************************************
Purpose :	This Proc will perform Inbound Interface logic for EDL
			BAFF Demo files to Campus

Inputs  :   EmployersID
			JobID
			TestMode
			NextYearMode
			TrackChanges
			AuditMode
			mapFileLoadLogID
		
Returns :   None

Authors	:	Richard W Collins		08/22/2006

History:	
			
				
			
Notes:		ActionFlag in the EDL Table will be
				SU 		- Record was Sync'd - Update Required
				SN 		- Record was Sync'd - No Action Required
				SIMC 	- SSN was in Multiple Companies with different BCN
				NPROD 	- No Product for the selcted Employee
				
			

Sample:

	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	

	SET 	@intEmployersID 	= 1000
	SET 	@intJobsID 			= 338
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1

exec [sp_JobLogic_BAFF_EDL_Load]	@intEmployersID, @intJobsID, @intTestMode, @intNextYearMode, 
										@intTrackChanges, @intAuditMode, @intLogLoadID
*******************************************************************/
DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@vcDefaultNHClassDateToHireDate	varchar(255)

DECLARE	@dteMaxDate				smalldatetime

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)
DECLARE @iAuditID				int

SET @iAuditID = -99


/*
	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	
	SET 	@intEmployersID 	= 1000
	SET 	@intJobsID 			= 338
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_BAFF_EDL_Load'

SET @varLogMsg = 'Exec sp_dt_MoveBAFFInECToEDLTable'

--Clear the Tables
EXEC sp_dt_MoveBAFFInECToEDLTable	@intEmployersID,
									@intJobsID
									
									
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
	
/*************************************************************************
EDIT CHECKS
*************************************************************************/

SET @varLogMsg = 'Exec sp_EditCheck_BAFF_EDL'

EXEC sp_EditCheck_BAFF_EDL						@intEmployersID, @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

-- Clean out the table first
DELETE FROM DataOrphanRecord


/*************************************************************************
CLEAN UP MAPLOGCHANGES TABLE
*************************************************************************/
EXEC sp_del_mapLogChanges	@intEmployersID, @intJobsID


	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	
/*
SET @varLogMsg = 'Populate Persons50'

-- Add new data for Persons50
DELETE FROM Persons50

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
		pc.mapEmployersID AS mapEmployersID,
		pc.mapJobsID AS mapJobsID,
		pc.mapFileLoadLogID AS mapFileLoadLogID,		
		RecordID AS PersonsID,
		Null AS CampusPersonsID,
		ce.EmployersID AS EmployersID,
		EmployersLocationName AS EmployersLocationID,
		Null AS MapperID,
		CAST(SalutationID AS int) AS eeSalutationID,
		e.FirstName AS FirstName,
		e.MiddleName AS MiddleName,
		e.LastName AS LastName,
		e.NameSuffix AS NameSuffix,
		CAST(e.GenderID AS int) AS eeGenderID,
		e.SSN AS SSN,
		Null AS TaxID,
		e.DateOfBirth AS DateOfBirth,
		ISNULL(e.BirthState, 'xx') AS BirthState,
		CAST(e.MaritalStatusID AS int) AS eeMaritalStatusID,
		e.Title AS Title,
		e.Department AS Department,
		e.Address AS Address,
		e.Address2 AS Address2,
		e.City AS City,
		e.State AS State,
		Zip =
			CASE
				WHEN e.ZipExt IS NOT NULL THEN LTRIM(RTRIM(e.Zip)) + '-' + LTRIM(RTRIM(e.ZipExt))
				ELSE e.Zip
			END,
		e.County AS County,
		e.Country AS Country,
		e.HomePhone AS HomePhone,
		e.WorkPhone AS WorkPhone,
		e.CellularPhone AS CellularPhone,
		e.Fax AS Fax,
		e.Email AS Email,
		e.OccupationCode AS OccupationCode,
		e.OverrideEligibilityFlag AS OverrideEligibilityFlag,
		e.OverrideZip AS OverrideZip,
		e.OverrideState AS OverrideState,
		0 AS HandiCapStatus,
		CAST(e.ClassID AS int) AS eeClassID,
		-- HTB CODECHANGE 20020814
		CAST(e.ClassID AS int) AS PreviouseeClassID,	
		CAST(e.PersonStatusID AS int) AS eePersonStatusID,
		e.PayCycleID AS PayCycleID,
		CAST(ISNULL(e.HoursWorkedPerWeek, 0) AS float) AS HoursWorkedPerWeek,
		CAST(ISNULL(e.PayCheckFreq, 0) AS int) AS PayCheckFreq,
		e.HireDate AS HireDate,
		e.LocationChangeDate AS LocationChangeDate,
		e.AddressChangeDate AS AddressChangeDate,
		e.AdjustedHireDate AS AdjustedHireDate,
		e.TerminationDate AS TerminationDate,
		Null AS LastTerminationDate,
		e.RetirementDate AS RetirementDate,
		e.LeaveofAbsenceDate AS LeaveofAbsenceDate,
		e.LeaveofAbsenceReturnDate AS LeaveofAbsenceReturnDate,
		e.LTDDate AS LTDDate,
		e.LTDReturnDate AS LTDReturnDate,
		e.DeathDate AS DeathDate,
		e.ClassDate AS ClassDate,
		Null AS UserName,
		Null AS LogonID,
		e.EmployerKey AS EmployerKey,
		e.LeaveOfAbsenceReason AS LeaveOfAbsenceReason,
		e.TerminationReason AS TerminationReason,
		e.MedicareABeginDate AS MedicareABeginDate,
		e.MedicareAEndDate AS MedicareAEndDate,
		e.MedicareBBegindate AS MedicareBBegindate,
		e.MedicareBEndDate AS MedicareBEndDate,
		e.MedicareNumber AS MedicareNumber,
		e.MedicareReason AS MedicareReason,
		0 AS HCEFlag,
		0 AS SSNFlag,
		e.IVRPin AS IVRPin,
		GETDATE() AS DataChangeDate,
		@iAuditID AS AuditLogonID,
		Null AS ChangeFlag,
		e.InitialUserName,
		e.InitialPassword
FROM	BAFFInEmployees AS e	
		INNER JOIN PersonsCampus pc
			ON pc.SSN = e.SSN
		INNER JOIN camEmployers AS ce	ON 	ce.EmployersID = pc.EmployersID
WHERE	e.mapJobsID = @intJobsID
AND		(e.ErrorFlag IS NULL)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
	

SET @varLogMsg = 'Populate PersonInfoValue50'

-- Add new data for PersonInfoValue50
DELETE FROM PersonInfoValue50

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
		INNER JOIN PersonsCampus pc
			ON pc.SSN = e.SSN
		INNER JOIN camEmployers AS ce	ON 	ce.EmployersID = pc.EmployersID
WHERE	e.mapJobsID = @intJobsID
AND		(e.ErrorFlag IS NULL)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
	
SET @varLogMsg = 'Populate PersonOrgDateValue50'

-- Add new data for PersonOrgDateValue50
DELETE FROM PersonOrgDateValue50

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
		INNER JOIN PersonsCampus pc
			ON pc.SSN = e.SSN
		INNER JOIN camEmployers AS ce	ON 	ce.EmployersID = pc.EmployersID
WHERE	e.mapJobsID = @intJobsID
AND		(e.ErrorFlag IS NULL)
AND		(
			e.[OrgDate1] IS NOT NULL	OR
			e.[OrgDate2] IS NOT NULL	OR
			e.[OrgDate3] IS NOT NULL	OR
			e.[OrgDate4] IS NOT NULL	OR
			e.[OrgDate5] IS NOT NULL	
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

SET @varLogMsg = 'Populate PersonOrgValue50'

-- Add new data for PersonOrgValue50
DELETE FROM PersonOrgValue50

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
		INNER JOIN PersonsCampus pc
			ON pc.SSN = e.SSN
		INNER JOIN camEmployers AS ce	ON 	ce.EmployersID = pc.EmployersID
WHERE	e.mapJobsID = @intJobsID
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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

SET @varLogMsg = 'Populate PersonSalaryValue50'

-- Add new data for PersonSalaryValue50
DELETE FROM PersonSalaryValue50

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
		INNER JOIN PersonsCampus pc
			ON pc.SSN = e.SSN
		INNER JOIN camEmployers AS ce	ON 	ce.EmployersID = pc.EmployersID
WHERE	e.mapJobsID = @intJobsID
AND		(e.ErrorFlag IS NULL)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				



SET @varLogMsg = 'Populate PersonSalaryIllustration50'

-- Add new data for PersonSalaryIllustration50
DELETE FROM PersonSalaryIllustration50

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
		INNER JOIN PersonsCampus pc
			ON pc.SSN = e.SSN
		INNER JOIN camEmployers AS ce	
			ON 	ce.EmployersID = pc.EmployersID
		INNER JOIN DataInBAFFSalaryIllustration AS SI	ON 	SI.mapJobsID	=	e.mapJobsID
														AND	SI.SSN 			= 	e.SSN
WHERE	e.mapJobsID = @intJobsID
AND		(e.ErrorFlag IS NULL)
AND		(SI.ErrorFlag IS NULL)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


SET @varLogMsg = 'Populate PersonAdditionalInfo50'



--Insert the PERSON Data into  -- PersonAdditionalInfo50 --



DELETE FROM PersonAdditionalInfo50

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
				@intEmployersID,                                               			-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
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
				INNER JOIN	BAFFInEmployees AS e 
					ON 	E.[mapJobsID] 		=	EA.[mapJobsID]
					AND	E.[SSN] 			= 	EA.[SSN]	
				INNER JOIN PersonsCampus pc
					ON pc.SSN = e.SSN
				INNER JOIN camEmployers AS ce	ON 	ce.EmployersID = pc.EmployersID
		WHERE	e.mapJobsID = @intJobsID
		AND		(EA.[ErrorFlag] IS NULL)
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


--Dependents

SET @varLogMsg = 'Populate Dependents50'



DELETE FROM Dependents50

INSERT 	INTO Dependents50

SELECT	d.mapEmployersID AS mapEmployersID,
		d.mapJobsID AS mapJobsID,
		d.mapFileLoadLogID AS mapFileLoadLogID,		
		CAST(d.DependentsID AS int) AS DependentsID,
		Null AS CampusDependentsID,
		e.RecordID AS PersonsID,
		Null AS CampusPersonsID,
		CE.[EmployersID] AS [EmployersID],
		d.[DependentGUID] AS [MapperID],
		CAST(d.DependentOrder AS tinyint) AS DependentOrder,
		CAST(d.IsBeneficiary AS tinyint) AS IsBeneficiary,
		d.FirstName AS FirstName,
		d.MiddleName AS MiddleName,
		d.LastName AS LastName,
		d.NameSuffix AS NameSuffix,
		d.Gender AS eeGenderID,
		d.SSN AS SSN,
		Null AS TaxID,
		d.DateOfBirth AS DateOfBirth,
		CAST(d.MaritalStatusID AS int) AS eeMaritalStatusID,
		d.Title AS Title,
		d.Email AS Email,
		CAST(d.SameAddressAsPerson AS tinyint) AS SameAddressAsPerson,
		d.Address AS Address,
		d.Address2 AS Address2,
		d.City AS City,
		d.State AS State,
		Zip =
			CASE
				WHEN d.ZipExt IS NOT NULL THEN LTRIM(RTRIM(d.Zip)) + '-' + LTRIM(RTRIM(d.ZipExt))
				ELSE d.Zip
			END,
		d.County AS County,
		d.Country AS Country,
		0 AS [HideUnhideFlag],
		d.HomePhone AS HomePhone,
		d.WorkPhone AS WorkPhone,
		d.[DeathDate] AS [DeathDate],
		d.MedicareABeginDate AS MedicareABeginDate,
		d.MedicareAEndDate AS MedicareAEndDate,
		d.MedicareBBeginDate AS MedicareBBeginDate,
		d.MedicareBEndDate AS MedicareBEndDate,
		d.MedicareNumber AS MedicareNumber,
		d.MedicareReason AS MedicareReason,
		CAST(d.DependentRelationID AS tinyint) AS eeDependentRelationID,
		CAST(d.DependentStatusID AS int) AS eeDependentStatusID,
		ISNULL(d.SalutationID, 0) AS eeSalutationID,
		d.EmployerKey AS EmployerKey,
		-- ISNULL(d.COBRAFlag, 0) AS COBRAFlag,
		GETDATE() AS DataChangeDate,
		@iAuditID AS AuditLogonID,
		Null AS ChangeFlag

FROM	BAFFInEmployees AS e	
		INNER JOIN PersonsCampus pc
			ON pc.SSN = e.SSN
		INNER JOIN camEmployers AS ce	
			ON 	ce.EmployersID = pc.EmployersID
		INNER JOIN BAFFInDependents AS d 
			ON e.SSN = d.EmployeeSSN

WHERE	e.mapJobsID = @intJobsID
AND		(e.ErrorFlag IS NULL)
AND		(d.ErrorFlag IS NULL)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

SET @varLogMsg = 'Populate DependentsAdditionalInfo50'

DELETE FROM DependentsAdditionalInfo50

		-- Add DependentsAdditionalInfo50 data
		INSERT 	INTO DependentsAdditionalInfo50

		SELECT	DA.[mapEmployersID] AS mapEmployersID,
				DA.[mapJobsID] AS mapJobsID,
				DA.[mapFileLoadLogID] AS mapFileLoadLogID,
				d.[DependentsID] AS DependentsID,
				Null AS CampusDependentsID,
				CE.[EmployersID] AS [EmployersID],
				DA.[BirthState] AS BirthState,
				CAST(DA.[GrossAnnualPay] AS float) AS GrossAnnualPay,
				CAST(DA.[HoursWorkedPerWeek] AS float) AS HoursWorkedPerWeek,
				DA.[JobTitle] AS JobTitle,
				CAST(DA.[HireDate] AS smalldatetime) AS HireDate,
				DA.[EmpName] AS EmpName,
				DA.[EmpAddress] AS EmpAddress,
				DA.[EmpAddress2] AS EmpAddress1,
				DA.[EmpCity] AS EmpCity,
				DA.[EmpState] AS EmpState,
				DA.[EmpZip] AS EmpZip,
				DA.[EmpPhone] AS [EmpPhone],
				DA.[EmpFTIN] AS [EmpFTID],
				CAST(DA.[CurrentlyWorking] AS tinyint) AS CurrentlyWorking,
				DA.[OccupationCode] AS OccupationCode,
				DA.[NamePrefix] AS [NamePrefix],
				DA.[HealthRelatedCode] AS [HealthRelatedCode],
				DA.[Height] AS [Height],
				DA.[Weight] AS [Weight],
				DA.[SameMailingAddressFlag] AS [SameMailingAddressFlag],
				DA.[MailAddress] AS [MailAddress],
				DA.[MailAddress1] AS [MailAddress1],
				DA.[MailCity] AS [MailCity],
				DA.[MailState] AS [MailState],
				DA.[MailZip] AS [MailZip],
				DA.[MailCounty] AS [MailCounty],
				DA.[MailCountry] AS [MailCountry],
				DA.[SchoolName] AS [SchoolName],
				DA.[SchoolAddress] AS [SchoolAddress],
				DA.[SchoolAddress1] AS [SchoolAddress1],
				DA.[SchoolCity] AS [SchoolCity],
				DA.[SchoolState] AS [SchoolState],
				DA.[SchoolZip] AS [SchoolZip],
				DA.[SchoolPhone] AS [SchoolPhone],
				DA.[CustodialFlag] AS [CustodialFlag],
				DA.[ResponsiblePersonCode] AS [ResponsiblePersonCode],
				DA.[CustodialFirstName] AS [CustodialFirstName],
				DA.[CustodialLastName] AS [CustodialLastName],
				DA.[CustodialAddress] AS [CustodialAddress],
				DA.[CustodialAddress1] AS [CustodialAddress1],
				DA.[CustodialCity] AS [CustodialCity],
				DA.[CustodialState] AS [CustodialState],
				DA.[CustodialZip] AS [CustodialZip],
				DA.[CustodialPhone] AS [CustodialPhone],
				DA.[EmployerKey] AS EmployerKey,
				GETDATE() AS DataChangeDate,
				@iAuditID AS AuditLogonID,
				Null AS ChangeFlag
FROM	BAFFInEmployees AS e	
		INNER JOIN PersonsCampus pc
			ON pc.SSN = e.SSN
		INNER JOIN camEmployers AS ce	
			ON 	ce.EmployersID = pc.EmployersID
		INNER JOIN BAFFInDependents AS d 
			ON e.SSN = d.EmployeeSSN
		INNER JOIN DataInBAFFDependentAdditionalInformation AS DA
			ON DA.DependentsID = d.DependentsID

WHERE	e.mapJobsID = @intJobsID
AND		(e.ErrorFlag IS NULL)
AND		(d.ErrorFlag IS NULL)
AND		(DA.ErrorFlag IS NULL)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
	
*/

SET @varLogMsg = 'Populate AppPersonCoverage50'

DELETE FROM AppPersonCoverage50

INSERT 	INTO AppPersonCoverage50

SELECT	ec.mapEmployersID AS mapEmployersID,
		ec.mapJobsID AS mapJobsID,
		ec.mapFileLoadLogID AS mapFileLoadLogID,		
		Null AS AppPersonRecordID,
		ec.RecordID AS PersonsCoverageID,
		Null AS CampusPersonsCoverageID,
		e.RecordID AS PersonsID,
		Null AS CampusPersonsID,
		CAST(ec.ProductsID AS int) AS ProductsID,
		CAST(ec.OptionsID AS int) AS OptionsID,
		ce.EmployersID AS EmployersID,
		-- CAST(HasCOB AS tinyint) AS HasCOB,
		CAST(ec.CoverageLevelsID AS int) AS eeCoverageLevelsID,
		ec.CoverageBeginDate AS CoverageBeginDate,
		ec.CoverageChangeDate AS CoverageChangeDate,
		ec.CoverageEndDate AS CoverageEndDate,
		ec.[TerminationAssignmentDate] AS [TerminationAssignmentDate],
		ec.ProductStartDate AS ProductStartDate,
		ec.CarrierStartDate AS CarrierStartDate,
		ec.CarrierTerminationDate AS CarrierTerminationDate,
		ec.ProdOptCovTerminationDate AS ProdOptCovTerminationDate,
		ec.CoverageCostChangeDate AS CoverageCostChangeDate,
		-- COBRABegin AS COBRABegin,
		-- COBRAEnd AS COBRAEnd,
		-- COBRAPaidThru AS COBRAPaidThru,
		ec.PseudoSSN AS PseudoSSN,
		2 AS eeElectionTypeID,						-- HTB Default for now
		35 AS eeEventID,							-- HTB Default for now
		GETDATE() AS EventDate,
		ec.PCPName1 AS PCPName1,
		ec.PCPName2 AS PCPName2,
		ec.[EstPCP1Patient] AS [EstPCP1Patient],
		ec.[EstPCP2Patient] AS [EstPCP2Patient],
		ec.[AssignmentDate] AS [AssignmentDate],
		CAST(ISNULL(ec.GoalAmount, 0) AS float) AS GoalAmount,
		CAST(ISNULL(ec.PayPeriodCost, 0) AS float) AS PayPeriodCostPre,
		CAST(ISNULL(ec.PayPeriodCostPosttax, 0) AS float) AS PayPeriodCostPost,
		CAST(ISNULL(ec.MonthlyCost, 0) AS float) AS MonthlyCostPre,
		CAST(ISNULL(ec.MonthlyCostPosttax, 0) AS float) AS MonthlyCostPost,
		CAST(ISNULL(ec.MonthlyPremium, 0) AS float) AS MonthlyPremium,
		CAST(ISNULL(ec.Volume, 0) AS float) AS Volume,
		ec.EmployerKey AS EmployerKey,
		1 AS eeApprovalFlagID,
		'-99' AS ApprovedBy,
		GETDATE() AS ApprovalDate,
		Null AS RejectionReason,
		Null AS ProofDocument,
		Null AS ProofSubmissionDate,
		Null AS ProofRequiredDate,
		0 AS Rate,
		0 AS [RatePer],
		0 AS PendingFlag,
		Null AS SaveOrder,
		ISNULL(ec.TaxFlag, PROD.TaxBasis) AS TaxFlag,
		ec.[BillingCode] AS [BillingCode],
		Null AS [ReasonID],
		Null AS [ReasonText],
		ec.[PriorMonthCoverage] AS [PriorCoverageMonth],
		GETDATE() AS DataChangeDate,
		@iAuditID AS AuditLogonID,
		Null AS ChangeFlag
FROM	BAFFInEmployees AS e	
		INNER JOIN PersonsCampus pc
			ON pc.SSN = e.SSN
		INNER JOIN camEmployers AS ce	
			ON 	ce.EmployersID = pc.EmployersID
		INNER JOIN BAFFInEmployeeCoverage AS ec 
			ON ec.SSN = e.SSN
		INNER JOIN camProducts AS PROD
			ON PROD.EmployersID = ce.EmployersID
			AND PROD.ProductsID = ec.ProductsID
WHERE	e.mapJobsID = @intJobsID
AND		(e.ErrorFlag IS NULL)
AND		(ec.ErrorFlag IS NULL)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				




-- Add new data
SET @varLogMsg = 'Populate AppDependentCoverage50'
	
DELETE FROM AppDependentCoverage50

INSERT 	INTO AppDependentCoverage50

SELECT	dc.mapEmployersID AS mapEmployersID,
		dc.mapJobsID AS mapJobsID,
		dc.mapFileLoadLogID AS mapFileLoadLogID,
		Null AS AppDepRecordID,
		dc.RecordID AS DependentCoveragesID,
		Null AS CampusDependentCoveragesID,
		d.DependentsID AS DependentsID,
		Null AS CampusDependentsID,
		ec.RecordID AS PersonsCoverageID,
		Null AS CampusPersonsCoverageID,
		CE.[EmployersID] AS [EmployersID],
		dc.ProductStartDate AS ProductStartDate,
		-- CAST(dc.HasCOB AS tinyint) AS HasCOB,
		dc.CoverageBeginDate AS CoverageBeginDate,
		dc.CoverageChangeDate AS CoverageChangeDate,
		dc.CoverageEndDate AS CoverageEndDate,
		dc.[TerminationAssignmentDate] AS [TerminationAssignmentDate],
		dc.PseudoSSN AS PseudoSSN,
		-- dc.COBRABegin AS COBRABegin,
		-- dc.COBRAEnd AS COBRAEnd,
		-- dc.COBRAPaidThru AS COBRAPaidThru,
		2 AS eeElectionTypeID,							-- HTB Default for now
		35 AS eeEventID,								-- HTB Default for now
		GETDATE() AS EventDate,
		dc.PCPName1 AS PCPName1,
		dc.PCPName2 AS PCPName2,
		dc.[EstPCP1Patient] AS [EstPCP1Patient],
		dc.[EstPCP2Patient] AS [EstPCP2Patient],
		dc.[AssignmentDate] AS [AssignmentDate],
		ISNULL(OverAgeFlag, 0) AS OverageCoverageFlag,
		dc.EmployerKey AS EmployerKey,
		1 AS eeApprovalFlagID,
		'-99' AS ApprovedBy,
		GETDATE() AS ApprovalDate,
		Null AS RejectionReason,
		Null AS ProofDocument,
		Null AS ProofSubmissionDate,
		Null AS SaveOrder,
		Null AS [PriorCoverageMonth],
		Null AS [ReasonID],
		Null AS [ReasonText],
		Null AS AppPersonRecordID,
		GETDATE() AS DataChangeDate,
		@iAuditID AS AuditLogonID,
		Null AS ChangeFlag

FROM	BAFFInEmployeeCoverage AS ec 
		INNER JOIN PersonsCampus pc
			ON pc.SSN = ec.SSN
		INNER JOIN camEmployers AS ce	
			ON 	ce.EmployersID = pc.EmployersID
		INNER JOIN BAFFInDependents AS d 
			ON d.EmployeeSSN = ec.SSN
		INNER JOIN BAFFInDependentCoverage AS dc 
			ON dc.DependentsID = d.DependentsID
			AND dc.ProductsID = ec.ProductsID 
			AND dc.OptionsID = ec.OptionsID

WHERE	ec.mapJobsID = @intJobsID
AND		(ec.ErrorFlag IS NULL)
AND		(d.ErrorFlag IS NULL)
AND		(dc.ErrorFlag IS NULL)

ORDER BY	
		d.DependentsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
		
SET @varLogMsg = 'Cascade Errors from EC down to DC '

-- Cascade Errors from EC down to DC (if DC records aren't already errored out)
UPDATE	dc
SET	ErrorFlag = 50017
FROM	BAFFInEmployeeCoverage AS ec 
		INNER JOIN camEmployers AS ce 
			ON ce.EmployerKey = CAST(ec.mapEmployersID AS VARCHAR)
		INNER JOIN BAFFInDependents AS d 
			ON d.EmployeeSSN = ec.SSN
		INNER JOIN BAFFInDependentCoverage AS dc 
			ON dc.DependentsID = d.DependentsID
			AND dc.ProductsID = ec.ProductsID 
			AND dc.OptionsID = ec.OptionsID
		WHERE	ec.mapJobsID = @intJobsID
		AND 	ec.ErrorFlag is not null


INSERT INTO 	mapErrors
(	mapJobsID,
	mapErrorCodesID,
	RecordID,
	ColumnName,
	TableName,
	CampusData,
	ErrorType,
	InternalReview,
	ExternalReview
)
	SELECT 	@intJobsID, 
		50017, 
		dc.RecordID,
		'ProductsID',
		'BAFFInDependentCoverage',
		null, 
		'E',
		0,
		1
	FROM 	BAFFInDependentCoverage dc 
	WHERE	dc.ErrorFlag = 50017

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID) 
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN