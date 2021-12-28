CREATE PROCEDURE stage.sp_Update_Mapper_Data_Sprint
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int
								)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

AuthORs	:	Hung Bui			Created		06/18/2003

History:	Hung Bui			Created		06/18/2003
			Hung Bui			Modified	07/24/2003
											5.6	If the employee is present in the file and has a 
											`Terminated' status in Campus then update the employee 
											status from `Terminated' to `Active'.  Update Campus
											'Adjust Hire Date to the file's Employment Date 
											(position 85-92). Update Campus' Termination Date to null. 
											DO NOT update Campus Hire Date, Class Date, Address Change 
											Date and Location Change Date.
										
			Richard W Collins	Modified	05/30/2006	TD #1379 (BAEDI) and ITG #38250							
											Added code to only update Sprint (BAFF Class != 03)
											to support addition of Nextel whose employees
											have BAFF Class = 03

Notes:		

Sample:

exec 	sp_Update_Mapper_Data_Sprint 42, 382
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE @intLogLoadID	int

DECLARE	@intTotalEmp	int
DECLARE	@intTotalTrmEmp	int

DECLARE @varMaxTermPct	varchar(255)

DECLARE @varStoredProc	varchar(200)
DECLARE @varLogMsg		varchar(200)


SET @varStoredProc = 'sp_Update_Mapper_Data_Sprint'

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 42
	SET @intJobsID 				= 382
*/


/*************************************************************************
	Get current Load Log ID for this job
*************************************************************************/
EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT



EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Start'

/************************************************************
		Add term record from PersonsCampus if a record does
		not exist on the feed
************************************************************/
INSERT	INTO Persons50(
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
		[ChangeFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                        -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[PersonsID],                                            		-- [CampusPersonsID]
				P.[EmployersID],                                                -- [EmployersID]
				P.[EmployersLocationID],                                        -- [EmployersLocationID]
				P.[MapperID],                                                   -- [MapperID]
				P.[eeSalutationID],                                             -- [eeSalutationID]
				P.[FirstName],                                                  -- [FirstName]
				P.[MiddleName],                                                 -- [MiddleName]
				P.[LastName],                                                   -- [LastName]
				P.[NameSuffix],                                                 -- [NameSuffix]
				P.[eeGenderID],                                                 -- [eeGenderID]
				P.[SSN],                                                        -- [SSN]
				P.[TaxID],                                                      -- [TaxID]
				P.[DateOfBirth],                                                -- [DateOfBirth]
				P.[BirthState],                                                 -- [BirthState]
				P.[eeMaritalStatusID],                                          -- [eeMaritalStatusID]
				P.[Title],                                                      -- [Title]
				P.[Department],                                                 -- [Department]
				P.[Address],                                                    -- [Address]
				P.[Address2],                                                   -- [Address2]
				P.[City],                                                       -- [City]
				P.[State],                                                      -- [State]
				P.[Zip],                                                        -- [Zip]
				P.[County],                                                     -- [County]
				P.[Country],                                                    -- [Country]
				P.[HomePhone],                                                  -- [HomePhone]
				P.[WorkPhone],                                                  -- [WorkPhone]
				P.[CellularPhone],                                              -- [CellularPhone]
				P.[Fax],                                                        -- [Fax]
				P.[Email],                                                      -- [Email]
				P.[OccupationCode],                                             -- [OccupationCode]
				P.[OverrideEligibilityFlag],                                    -- [OverrideEligibilityFlag]
				P.[OverrideZip],                                                -- [OverrideZip]
				P.[OverrideState],                                              -- [OverrideState]
				P.[HandiCapStatus],                                             -- [HandiCapStatus]
				P.[eeClassID],                                                  -- [eeClassID]
				P.[PreviouseeClassID],                                          -- [PreviouseeClassID]
				1,                                             					-- [eePersonStatusID]
				P.[PayCycleID],                                                 -- [PayCycleID]
				P.[HoursWorkedPerWeek],                                         -- [HoursWorkedPerWeek]
				P.[PayCheckFreq],                                               -- [PayCheckFreq]
				P.[HireDate],                                                   -- [HireDate]
				P.[LocationChangeDate],                                         -- [LocationChangeDate]
				P.[AddressChangeDate],                                          -- [AddressChangeDate]
				P.[AdjustedHireDate],                                           -- [AdjustedHireDate]
				GETDATE(),                           			-- [TerminationDate]
				P.[LastTerminationDate],                                        -- [LastTerminationDate]
				P.[RetirementDate],                                             -- [RetirementDate]
				P.[LeaveofAbsenceDate],                                         -- [LeaveofAbsenceDate]
				P.[LeaveofAbsenceReturnDate],                                   -- [LeaveofAbsenceReturnDate]
				P.[LTDDate],                                                    -- [LTDDate]
				P.[LTDReturnDate],                                              -- [LTDReturnDate]
				P.[DeathDate],                                                  -- [DeathDate]
				P.[ClassDate],                                                  -- [ClassDate]
				P.[UserName],                                                   -- [UserName]
				P.[LogonID],                                                    -- [LogonID]
				P.[EmployerKey],                                                -- [EmployerKey]
				P.[LeaveOfAbsenceReason],                                       -- [LeaveOfAbsenceReason]
				P.[TerminationReason],                                          -- [TerminationReason]
				P.[MedicareABeginDate],                                         -- [MedicareABeginDate]
				P.[MedicareAEndDate],                                           -- [MedicareAEndDate]
				P.[MedicareBBegindate],                                         -- [MedicareBBegindate]
				P.[MedicareBEndDate],                                           -- [MedicareBEndDate]
				P.[MedicareNumber],                                             -- [MedicareNumber]
				P.[MedicareReason],                                             -- [MedicareReason]
				P.[HCEFlag],                                                    -- [HCEFlag]
				P.[SSNFlag],                                                    -- [SSNFlag]
				P.[IVRPin],                                                     -- [IVRPin]
				P.[DataChangeDate],                                             -- [DataChangeDate]
				P.[AuditLogonID],                                               -- [AuditLogonID]
				'T'                                                 			-- [ChangeFlag]
		FROM	Persons50 AS PM
				RIGHT JOIN PersonsCampus AS P
					ON 	P.[mapJobsID]			=	PM.[mapJobsID]
					AND	P.[SSN] 				= 	PM.[SSN]
					AND	P.[eePersonStatusID]	!=	1
				INNER JOIN camClasses AS CC
					ON	CC.[EmployersID]	=	P.[EmployersID]
					AND	CC.[eeClassID]		=	P.[eeClassID]
					--	Sprint Employees Have BAFF Class != 03
					AND	CC.[EmployerKey]	!= 	'03'
		WHERE	P.[mapJobsID] = @intJobsID
		AND		PM.[SSN] IS NULL
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Add term record from PersonsCampus', 1, -1, @@ERROR

/******************************************************************
		Delete Term records from Persons50 if it is already existed
		in the BAFFInEmployees table
*******************************************************************/
DELETE	P
FROM	Persons50 AS P
		INNER JOIN BAFFInEmployees AS B
			ON B.[SSN] = P.[SSN]
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[ChangeFlag] = 'T'
AND		P.[eePersonStatusID] = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Delete Term Records from Persons50', 1, -1, @@ERROR

/************************************************************
		Add term record to BAFFInEmployees 
************************************************************/
INSERT	INTO BAFFInEmployees(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[RecordType],
		[EmployersLocationName],
		[SalutationID],
		[FirstName],
		[MiddleName],
		[LastName],
		[GenderID],
		[SSN],
		[DateOfBirth],
		[MaritalStatusID],
		[Title],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[ZipExt],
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
		[LeaveofAbsenceDate],
		[DeathDate],
		[ClassDate],
		[EmployerKey],
		[OrgField1ID],
		[OrgField2ID],
		[OrgField3ID],
		[OrgField4ID],
		[OrgField5ID],
		[OrgField6ID],
		[OrgField7ID],
		[OrgField8ID],
		[OrgField9ID],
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
		[LeaveOfAbsenceReason],
		[LeaveOfAbsenceReturnDate],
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
		[LocationChangeDate],
		[LTDDate],
		[LTDReturnDate],
		[OverrideEligibilityFlag],
		[OverrideZip],
		[OverrideState],
		[DataChangeDate],
		[InitialUserName],
		[InitialPassword],
		[NameSuffix],
		[BirthState],
		[Department],
		[OccupationCode],
		[HoursWorkedPerWeek],
		[PayCheckFreq],
		[Salary4Value],
		[Salary5Value],
		[Salary6Value],
		[Salary7Value],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				P.[mapFileLoadLogID],                                        	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                            		-- [PersonsMapperID]
				Null,                                         					-- [DependentsMapperID]
				'EM',                                                 			-- [RecordType]
				Null,															-- [EmployersLocationName]
				P.[eeSalutationID],                                             -- [SalutationID]
				P.[FirstName],                                                  -- [FirstName]
				P.[MiddleName],                                                 -- [MiddleName]
				P.[LastName],                                                   -- [LastName]
				P.[eeGenderID],                                                 -- [GenderID]
				P.[SSN],                                                        -- [SSN]
				P.[DateOfBirth],                                                -- [DateOfBirth]
				P.[eeMaritalStatusID],                                          -- [MaritalStatusID]
				P.[Title],                                                      -- [Title]
				P.[Address],                                                    -- [Address]
				P.[Address2],                                                   -- [Address2]
				P.[City],                                                       -- [City]
				P.[State],                                                      -- [State]
				P.[Zip],                                                        -- [Zip]
				P.[Zip],                                                     	-- [ZipExt]
				P.[HomePhone],                                                  -- [HomePhone]
				P.[WorkPhone],                                                  -- [WorkPhone]
				P.[CellularPhone],                                              -- [CellularPhone]
				P.[Fax],                                                        -- [Fax]
				P.[Email],                                                      -- [Email]
				P.[eeClassID],                                                  -- [ClassID]
				P.[eePersonStatusID],                                           -- [PersonStatusID]
				P.[PayCycleID],                                                 -- [PayCycleID]
				P.[HireDate],                                                   -- [HireDate]
				P.[AdjustedHireDate],                                           -- [AdjustedHireDate]
				P.[TerminationDate],                                            -- [TerminationDate]
				P.[RetirementDate],                                             -- [RetirementDate]
				P.[LeaveofAbsenceDate],                                         -- [LeaveofAbsenceDate]
				P.[DeathDate],                                                  -- [DeathDate]
				P.[ClassDate],                                                  -- [ClassDate]
				P.[EmployerKey],                                                -- [EmployerKey]
				Null,															-- [OrgField1ID]
				Null,															-- [OrgField2ID]
				Null,															-- [OrgField3ID]
				Null,															-- [OrgField4ID]
				Null,															-- [OrgField5ID]
				Null,															-- [OrgField6ID]
				Null,															-- [OrgField7ID]
				Null,															-- [OrgField8ID]
				Null,															-- [OrgField9ID]
				Null,															-- [Salary1Value]
				Null,															-- [Salary2Value]
				Null,															-- [Salary3Value]
				Null,															-- [OrgDate1]
				Null,															-- [OrgDate2]
				Null,															-- [OrgDate3]
				Null,															-- [OrgDate4]
				Null,															-- [OrgDate5]
				Null,                                                  			-- [COBRAFlag]
				P.[County],                                                     -- [County]
				P.[Country],                                                    -- [Country]
				P.[HCEFlag],                                                    -- [HCEFlag]
				P.[TerminationReason],                                          -- [TerminationReason]
				P.[HandicapStatus],                                             -- [HandicapStatus]
				P.[AddressChangeDate],                                          -- [AddressChangeDate]
				P.[LeaveOfAbsenceReason],                                       -- [LeaveOfAbsenceReason]
				P.[LeaveOfAbsenceReturnDate],                                   -- [LeaveOfAbsenceReturnDate]
				P.[MedicareABeginDate],                                         -- [MedicareABeginDate]
				P.[MedicareAEndDate],                                           -- [MedicareAEndDate]
				P.[MedicareBBeginDate],                                         -- [MedicareBBeginDate]
				P.[MedicareBEndDate],                                           -- [MedicareBEndDate]
				P.[MedicareNumber],                                             -- [MedicareNumber]
				P.[MedicareReason],                                             -- [MedicareReason]
				Null,															-- [InfoField1]
				Null,															-- [InfoField2]
				Null,															-- [InfoField3]
				Null,															-- [InfoField4]
				Null,															-- [InfoField5]
				Null,															-- [InfoField6]
				Null,															-- [InfoField7]
				Null,															-- [InfoField8]
				P.[IVRPin],                                                     -- [IVRPin]
				P.[LocationChangeDate],                                         -- [LocationChangeDate]
				P.[LTDDate],                                                    -- [LTDDate]
				P.[LTDReturnDate],                                              -- [LTDReturnDate]
				P.[OverrideEligibilityFlag],                                    -- [OverrideEligibilityFlag]
				P.[OverrideZip],                                                -- [OverrideZip]
				P.[OverrideState],                                              -- [OverrideState]
				P.[DataChangeDate],                                             -- [DataChangeDate]
				Null,                                            				-- [InitialUserName]
				Null,  				-- [InitialPassword]
				P.[NameSuffix],                                                 -- [NameSuffix]
				P.[BirthState],                                                 -- [BirthState]
				P.[Department],                                                 -- [Department]
				P.[OccupationCode],                                             -- [OccupationCode]
				P.[HoursWorkedPerWeek],                                         -- [HoursWorkedPerWeek]
				P.[PayCheckFreq],                                               -- [PayCheckFreq]
				Null,															-- [Salary4Value]
				Null,															-- [Salary5Value]
				Null,															-- [Salary6Value]
				Null,															-- [Salary7Value]
				NULL,                                                           -- [ErrorFlag]
				P.[ChangeFlag]                                                  -- [ActionFlag]

		FROM 	Persons50 P 
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[ChangeFlag] = 'T'
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Add term record to BAFFInEmployees ', 1, -1, @@ERROR

/************************************************************
		Add term record to ArchiveBAFFInEmployees 
************************************************************/
INSERT	INTO ArchiveBAFFInEmployees
SELECT 	*
FROM 	BAFFInEmployees E
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[ActionFlag] = 'T'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Add term record to ArchiveBAFFInEmployees', 1, -1, @@ERROR

/******************************************************************
		Does Number of Term records exceed specified limit?
*******************************************************************/
SELECT	@intTotalTrmEmp = COUNT(*)
FROM	Persons50 AS P
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[ChangeFlag] = 'T'


SELECT	@intTotalEmp = COUNT(*)
FROM	BAFFInEmployees AS B
WHERE	B.[mapJobsID] = @intJobsID


EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'Max_Term_Percent', @varMaxTermPct OUTPUT

SET @varLogMsg = 'Max Term Percent'

IF CAST((@intTotalTrmEmp / @intTotalEmp) * 100 AS int) >= CAST(@varMaxTermPct AS int)
	BEGIN
		SET @intError = 13

		GOTO ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg




/******************************************************************
		Set HireDate of non new hire and rehires to campus HireDate
*******************************************************************/
UPDATE	PM
SET		[HireDate] = PC.[HireDate]
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC
			ON ISNULL(PM.[CampusPersonsID], 0) = ISNULL(PC.[PersonsID], 0)
		LEFT JOIN [dbo].[mapGetRehires](@intEmployersID, @intJobsID) AS R
			ON ISNULL(PM.[CampusPersonsID], 0) = ISNULL(R.[PersonsID], 0)
WHERE	PM.[mapJobsID] = @intJobsID
AND		R.[PersonsID] IS NULL

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set HireDate of non new hire and rehires to campus HireDate', 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 14

		GOTO ERRORHANDLER
	END

/******************************************************************
		Set ClassDate of non change ClassID records to Campus value
		Do not touch the new hires and rehires
*******************************************************************/
UPDATE	PM
SET		[ClassDate] = PC.[ClassDate]
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC
			ON PC.[PersonsID] = PM.[CampusPersonsID]
		LEFT JOIN [dbo].[mapGetRehires](@intEmployersID, @intJobsID) AS R
			ON ISNULL(PM.[CampusPersonsID], 0) = ISNULL(R.[PersonsID], 0)
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL
AND		PM.[eeClassID] = PC.[eeClassID]
AND		R.[PersonsID] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set ClassDate of non change ClassID records to Campus value - do not touch New / Rehires', 1, -1, @@ERROR
	
/******************************************************************
		Set ClassDate of changed ClassID records to the greater
		of Campus HireDate and today date
*******************************************************************/
UPDATE	PM
SET		[ClassDate] = [dbo].[mapMaxDate](PC.[HireDate], GETDATE())
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC
			ON ISNULL(PC.[PersonsID], 0) = ISNULL(PM.[CampusPersonsID], 0)
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL
AND		PM.[eeClassID]  != PC.[eeClassID]
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set ClassDate of changed ClassID records to the greater	of Campus HireDate and today date', 1, -1, @@ERROR
	
/******************************************************************
		Set AddressChangeDate to Campus value.
		Do not touch the new hires and rehires.
*******************************************************************/
UPDATE	PM
SET		[AddressChangeDate] = PC.[AddressChangeDate]
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC
			ON ISNULL(PC.[PersonsID], 0) = ISNULL(PM.[CampusPersonsID], 0)
		LEFT JOIN [dbo].[mapGetRehires](@intEmployersID, @intJobsID) AS R
			ON ISNULL(PM.[CampusPersonsID], 0) = ISNULL(R.[PersonsID], 0)
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL
AND		PM.[Zip] = PC.[Zip]
AND		R.[PersonsID] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set AddressChangeDate to Campus value. Do not touch the new hires and rehires.', 1, -1, @@ERROR

/******************************************************************
		Set AddressChangeDate to the greater of Campus HireDate or
		today date.
*******************************************************************/
UPDATE	PM
SET		[AddressChangeDate] = [dbo].[mapMaxDate](PC.[HireDate], GETDATE())
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC
			ON ISNULL(PC.[PersonsID], 0) = ISNULL(PM.[CampusPersonsID], 0)
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL
AND		PM.[Zip] != PC.[Zip]
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set AddressChangeDate to the greater of Campus HireDate or today date.', 1, -1, @@ERROR

/******************************************************************
		Set LocationChangeDate to Campus value
		Do not touch the new hires and rehires.
*******************************************************************/
UPDATE	PM
SET		[LocationChangeDate] = PC.[LocationChangeDate]
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC
			ON ISNULL(PC.[PersonsID], 0) = ISNULL(PM.[CampusPersonsID], 0)
		LEFT JOIN [dbo].[mapGetRehires](@intEmployersID, @intJobsID) AS R
			ON ISNULL(PM.[CampusPersonsID], 0) = ISNULL(R.[PersonsID], 0)
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL
AND		PM.[EmployersLocationID]  != PC.[EmployersLocationID]
AND		R.[PersonsID] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set LocationChangeDate to Campus value, Do not touch the new hires and rehires.', 1, -1, @@ERROR

/******************************************************************
		Set LocationChangeDate to the greater of Campus HireDate or
		today date
*******************************************************************/
UPDATE	PM
SET		[LocationChangeDate] = [dbo].[mapMaxDate](PC.[HireDate], GETDATE())
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC
			ON ISNULL(PC.[PersonsID], 0) = ISNULL(PM.[CampusPersonsID], 0)
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL
AND		PM.[EmployersLocationID]  != PC.[EmployersLocationID]
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set LocationChangeDate to the greater of Campus HireDate or today date.', 1, -1, @@ERROR

/******************************************************************
		5.6	If the employee is present in the file and has a 
		`Terminated' status in Campus then update the employee 
		status from `Terminated' to `Active'.  Update Campus
		'Adjust Hire Date to the file's Employment Date 
		(position 85-92). Update Campus' Termination Date to null. 
		DO NOT update Campus Hire Date, Class Date, Address Change 
		Date and Location Change Date.
*******************************************************************/
UPDATE	PM
SET		[HireDate] = PC.[HireDate],
		[ClassDate] = PC.[ClassDate],
		[AddressChangeDate] = PC.[AddressChangeDate],
		[LocationChangeDate] = PC.[LocationChangeDate]
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC
			ON ISNULL(PC.[PersonsID], 0) = ISNULL(PM.[CampusPersonsID], 0)
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL
AND		PM.[eePersonStatusID] = 14
AND		PC.[eePersonStatusID] = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, '5.6 Term Logic', 1, -1, @@ERROR


/****************************************************************** 
  Set TerminationDate of non change termination status records to Campus value 
  Do not touch the new hires and rehires 
*******************************************************************/ 
UPDATE 	PM 
SET  	[TerminationDate] = CONVERT(varchar, PC.[TerminationDate], 101) 
FROM 	Persons50 AS PM 
  		INNER JOIN PersonsCampus AS PC 
  			ON  PC.[mapJobsID]   		= 	PM.[mapJobsID] 
          	AND PC.[PersonsID]    		=  	ISNULL(PM.[CampusPersonsID], 0) 
          	AND PC.[eePersonStatusID]  	=  	PM.[eePersonStatusID] 
WHERE 	PM.[mapJobsID] = @intJobsID 
AND  	PM.[eePersonStatusID] = 1 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set TerminationDate of non change termination status records to Campus value ', 1, -1, @@ERROR
 

/******************************************************************
		Info field 8 will only be updated for new hires and rehires 
		for ongoing file feeds.  For the first load to RT and production, 
		Info field 8 will need to be populated for all employees in the file.
*******************************************************************/
UPDATE	PMI
SET		[InfoField8] = PCI.[InfoField8]
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC			ON 	PC.[mapJobsID]	=	PM.[mapJobsID]
												AND	PC.[PersonsID] 	= 	ISNULL(PM.[CampusPersonsID], 0)
												AND PC.[eePersonStatusID] = PM.[eePersonStatusID] 
		INNER JOIN PersonInfoValue50 AS PMI		ON 	PMI.[mapJobsID]	=	PM.[mapJobsID]
												AND	PMI.[PersonsID] = 	PM.[PersonsID]
		INNER JOIN PersonInfoValueCampus AS PCI	ON 	PCI.[mapJobsID]	=	PC.[mapJobsID]
												AND	PCI.[PersonsID] = 	PC.[PersonsID]
												AND	PCI.[PersonsID] = 	ISNULL(PMI.[CampusPersonsID], 0)
WHERE	PM.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Info field 8 Update', 1, -1, @@ERROR 


/******************************************************************
		Persons50
*******************************************************************/
UPDATE	PM
SET		[ChangeFlag] = 'P'
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC
			ON ISNULL(PC.[PersonsID], 0) = ISNULL(PM.[CampusPersonsID], 0)
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL
AND		(
			PM.[FirstName] 		= PC.[FirstName] AND
			ISNULL(PM.[MiddleName], '')	= ISNULL(PC.[MiddleName], '') AND
			PM.[LastName]		= PC.[LastName] AND
			PM.[SSN]			= PC.[SSN] AND
			PM.[DateOfBirth]	= PC.[DateOfBirth] AND 
			PM.[Address]		= PC.[Address] AND 
			ISNULL(PM.[Address2], '') = ISNULL(PC.[Address2], '') AND 
			PM.[City]			= PC.[City] AND 
			PM.[State]			= PC.[State] AND 
			PM.[Zip]			= PC.[Zip] AND 
			ISNULL(PM.[Email], '') = ISNULL(PC.[Email], '') AND 
			PM.[eeClassID]		= PC.[eeClassID] AND 
			ISNULL(CONVERT(varchar, PM.[HireDate], 101), '') = ISNULL(CONVERT(varchar, PC.[HireDate], 101), '') AND 
			ISNULL(CONVERT(varchar, PM.[AdjustedHireDate], 101), '') = ISNULL(CONVERT(varchar, PC.[AdjustedHireDate], 101), '') AND 
			ISNULL(CONVERT(varchar, PM.[ClassDate], 101), '') = ISNULL(CONVERT(varchar, PC.[ClassDate], 101), '') AND 
			ISNULL(CONVERT(varchar, PM.[AddressChangeDate], 101), '') = ISNULL(CONVERT(varchar, PC.[AddressChangeDate], 101), '') AND 
			--ISNULL(PM.[LocationChangeDate], '') = ISNULL(PC.[LocationChangeDate], '') AND 
			ISNULL(PM.[Department], '') = ISNULL(PC.[Department], '') AND
			ISNULL(PM.[eePersonStatusID], 0) = ISNULL(PC.[eePersonStatusID], 0) AND
			ISNULL(CONVERT(varchar, PM.[TerminationDate], 101), '') = ISNULL(CONVERT(varchar, PC.[TerminationDate], 101), '') 
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Persons50 Update', 1, -1, @@ERROR


/******************************************************************
		PersonInfoValue50
*******************************************************************/
UPDATE	PM
SET		[ChangeFlag] = 'P'
FROM	PersonInfoValue50 AS PM
		INNER JOIN PersonInfoValueCampus AS PC
			ON PC.[PersonsID] = PM.[CampusPersonsID]
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL
AND		(
			ISNULL(PM.[InfoField1], '')	= ISNULL(PC.[InfoField1], '') AND 
			ISNULL(PM.[InfoField2], '')	= ISNULL(PC.[InfoField2], '') AND 
			ISNULL(PM.[InfoField3], '')	= ISNULL(PC.[InfoField3], '') AND 
			ISNULL(PM.[InfoField4], '')	= ISNULL(PC.[InfoField4], '') AND 
			ISNULL(PM.[InfoField5], '')	= ISNULL(PC.[InfoField5], '') AND 
			ISNULL(PM.[InfoField6], '')	= ISNULL(PC.[InfoField6], '') AND 
			ISNULL(PM.[InfoField7], '')	= ISNULL(PC.[InfoField7], '') AND 
			ISNULL(PM.[InfoField8], '')	= ISNULL(PC.[InfoField8], '') 
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'PersonInfoValue50 Update', 1, -1, @@ERROR


/******************************************************************
		PersonOrgDateValue50
*******************************************************************/
UPDATE	PM
SET		[ChangeFlag] = 'P'
FROM	PersonOrgDateValue50 AS PM
		INNER JOIN PersonOrgDateValueCampus AS PC
			ON PC.[PersonsID] = PM.[CampusPersonsID]
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL
AND		(
			ISNULL(PM.[OrgDate1], '')	= ISNULL(PC.[OrgDate1], '') AND 
			ISNULL(PM.[OrgDate2], '')	= ISNULL(PC.[OrgDate2], '') AND 
			ISNULL(PM.[OrgDate3], '')	= ISNULL(PC.[OrgDate3], '') AND 
			ISNULL(PM.[OrgDate4], '')	= ISNULL(PC.[OrgDate4], '') AND 
			ISNULL(PM.[OrgDate5], '')	= ISNULL(PC.[OrgDate5], '') 
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'PersonOrgDateValue50 Update', 1, -1, @@ERROR
	

/******************************************************************
		PersonSalaryValue50
*******************************************************************/
UPDATE	PM
SET		[ChangeFlag] = 'P'
FROM	PersonSalaryValue50 AS PM
		INNER JOIN PersonSalaryValueCampus AS PC
			ON PC.[PersonsID] = PM.[CampusPersonsID]
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL
AND		(
			ISNULL(PM.[Salary1Value], 0)	= ISNULL(PC.[Salary1Value], 0) AND 
			ISNULL(PM.[Salary2Value], 0)	= ISNULL(PC.[Salary2Value], 0) AND 
			ISNULL(PM.[Salary3Value], 0)	= ISNULL(PC.[Salary3Value], 0) AND 
			ISNULL(PM.[Salary4Value], 0)	= ISNULL(PC.[Salary4Value], 0) AND 
			ISNULL(PM.[Salary5Value], 0)	= ISNULL(PC.[Salary5Value], 0) AND 
			ISNULL(PM.[Salary6Value], 0)	= ISNULL(PC.[Salary6Value], 0) AND 
			ISNULL(PM.[Salary7Value], 0)	= ISNULL(PC.[Salary7Value], 0) 
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'PersonSalaryValue50 Update', 1, -1, @@ERROR


/******************************************************************
		PersonAdditionalInfo50
*******************************************************************/
UPDATE	PM
SET		[ChangeFlag] = 'P'
FROM	PersonAdditionalInfo50 AS PM
		INNER JOIN PersonAdditionalInfoCampus AS PC
			ON PC.[PersonsID] = PM.[CampusPersonsID]
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL
AND		(
			ISNULL(PM.[EthnicCode], '')	= ISNULL(PC.[EthnicCode], '') AND 
			ISNULL(PM.[CitizenshipStatus], '')	= ISNULL(PC.[CitizenshipStatus], '') AND 
			ISNULL(PM.[HealthRelatedCode], '')	= ISNULL(PC.[HealthRelatedCode], '') AND 
			ISNULL(PM.[Height], 0)	= ISNULL(PC.[Height], 0) AND 
			ISNULL(PM.[Weight], 0)	= ISNULL(PC.[Weight], 0) AND 
			ISNULL(PM.[SameMailingAddressFlag], 0)	= ISNULL(PC.[SameMailingAddressFlag], 0) AND 
			ISNULL(PM.[MailingAddress], '')	= ISNULL(PC.[MailingAddress], '') AND 
			ISNULL(PM.[MailingAddress1], '')	= ISNULL(PC.[MailingAddress1], '') AND 
			ISNULL(PM.[MailingCity], '')	= ISNULL(PC.[MailingCity], '') AND 
			ISNULL(PM.[MailingState], '')	= ISNULL(PC.[MailingState], '') AND 
			ISNULL(PM.[MailingZip], '')	= ISNULL(PC.[MailingZip], '') AND 
			ISNULL(PM.[MailingCounty], '')	= ISNULL(PC.[MailingCounty], '') AND 
			ISNULL(PM.[MailingCountry], '')	= ISNULL(PC.[MailingCountry], '') 
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'PersonAdditionalInfo50 Update', 1, -1, @@ERROR


/******************************************************************
		PersonOrgValue50
*******************************************************************/
UPDATE	PM
SET		[ChangeFlag] = 'P'
FROM	PersonOrgValue50 AS PM
		INNER JOIN PersonOrgValueCampus AS PC
			ON PC.[PersonsID] = PM.[CampusPersonsID]
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL
AND		(
			ISNULL(PM.[OrgField1ID], 0)	= ISNULL(PC.[OrgField1ID], 0) AND 
			ISNULL(PM.[OrgField2ID], 0)	= ISNULL(PC.[OrgField2ID], 0) AND 
			ISNULL(PM.[OrgField3ID], 0)	= ISNULL(PC.[OrgField3ID], 0) AND 
			ISNULL(PM.[OrgField4ID], 0)	= ISNULL(PC.[OrgField4ID], 0) AND 
			ISNULL(PM.[OrgField5ID], 0)	= ISNULL(PC.[OrgField5ID], 0) AND 
			ISNULL(PM.[OrgField6ID], 0)	= ISNULL(PC.[OrgField6ID], 0) AND 
			ISNULL(PM.[OrgField7ID], 0)	= ISNULL(PC.[OrgField7ID], 0) AND 
			ISNULL(PM.[OrgField8ID], 0)	= ISNULL(PC.[OrgField8ID], 0) AND 
			ISNULL(PM.[OrgField9ID], 0)	= ISNULL(PC.[OrgField9ID], 0) 
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'PersonOrgValue50 Update', 1, -1, @@ERROR





 

/******************************************************************
  Set ChangeFlag of Term record to 'S', 
  otherwise sp_get_MapperPersonsInfo will not process it
*******************************************************************/
SET @varLogMsg = 'Set ChangeFlag of Term record to "S".'

UPDATE P
SET  [ChangeFlag] = 'S'
FROM Persons50 AS P
WHERE P.[mapJobsID] = @intJobsID
AND  ISNULL(P.[ChangeFlag], '') = 'T'
 	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set ChangeFlag of Term record to S', 1, -1, @@ERROR


 

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the ERROR Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'ERROR There was a Problem Updating Persons50 ChangeFlag.'
			WHEN 2 THEN 'ERROR There was a Problem Deleting Persons50 records that have not changed.'
			WHEN 3 THEN 'ERROR There was a Problem Updating PersonInfoValue50 ChangeFlag.'
			WHEN 4 THEN 'ERROR There was a Problem Deleting PersonInfoValue50 records that have not changed.'
			WHEN 5 THEN 'ERROR There was a Problem Updating PersonOrgDateValue50 ChangeFlag.'
			WHEN 6 THEN 'ERROR There was a Problem Deleting PersonOrgDateValue50 records that have not changed.'
			WHEN 7 THEN 'ERROR There was a Problem Updating PersonSalaryValue50 ChangeFlag.'
			WHEN 8 THEN 'ERROR There was a Problem Deleting PersonSalaryValue50 records that have not changed.'
			WHEN 9 THEN 'ERROR There was a Problem Updating PersonSalaryValue50 ChangeFlag.'
			WHEN 10 THEN 'ERROR There was a Problem Deleting PersonSalaryValue50 records that have not changed.'
			WHEN 11 THEN 'ERROR There was a Problem Updating PersonOrgValue50 ChangeFlag.'
			WHEN 12 THEN 'ERROR There was a Problem Deleting PersonOrgValue50 records that have not changed.'
			WHEN 13 THEN 'ERROR Number of Term records exceed specified limit.'
			WHEN 14 THEN 'ERROR Set HireDate of non new hire and rehires to campus HireDate.'
			WHEN 15 THEN 'ERROR Set InfoField8 of non NH & Rehire records.'
			WHEN 99 THEN 'Error at ' + @varLogMsg
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)


	RETURN

go
dba.stagetodbo
go
