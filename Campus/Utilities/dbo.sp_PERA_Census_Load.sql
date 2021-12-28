   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_PERA_Census_Load]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_PERA_Census_Load]
GO



CREATE PROCEDURE [dbo].[sp_PERA_Census_Load]
						(
							@intEmployersID as int, 
							@intJobsID 		as int
						)

AS


/******************************************************************
Purpose :	This Proc will load PERA census data into Campus using Bulk update

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui			02/09/2005

History:	

Notes:		

Sample:
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/******************************************************************
DECLARE	@intEmployersID as int, 
		@intJobsID 		as int

SELECT	@intEmployersID = xxx, 
		@intJobsID 		= xxx
*******************************************************************/


/******************************************************************
		Disable all trigger on Persons
*******************************************************************/
ALTER TABLE Persons 
	DISABLE TRIGGER 
        ALL
        
        
/******************************************************************
		Update ChangeFlag in Persons50 for records that have not
		already inserted into Campus
*******************************************************************/
UPDATE 	MP
SET		[ChangeFlag]	=	'S'
FROM	Persons50 AS MP
WHERE	MP.[mapJobsID] = @intJobsID
AND		MP.[ChangeFlag] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
		Set up CampusPersonsID in Persons50 for records that are
		going to be inserted starting with 1.
*******************************************************************/
create table #tmp
      (
		[id_num] 	int 	IDENTITY(1, 1),
		[PersonsID]	int
      )


INSERT	INTO #tmp
		(
			[PersonsID]
		)
SELECT	MP.[PersonsID]
FROM	Persons50 AS MP
WHERE	MP.[mapJobsID] = @intJobsID
AND		MP.[CampusPersonsID] IS NULL
ORDER BY	
		MP.[SSN]


UPDATE 	MP
SET		[CampusPersonsID]	=	t.[id_num]
FROM	Persons50 AS MP
		INNER JOIN #tmp AS t	ON	t.[PersonsID]	=	MP.[PersonsID]
WHERE	MP.[mapJobsID] = @intJobsID
AND		MP.[CampusPersonsID] IS NULL


SELECT	MP.[CampusPersonsID],
		t.[id_num]
FROM	Persons50 AS MP
		INNER JOIN #tmp AS t	ON	t.[PersonsID]	=	MP.[PersonsID]
WHERE	MP.[mapJobsID] = @intJobsID
ORDER BY	
		MP.[SSN]


DROP TABLE #tmp


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


/******************************************************************
		Add MAX(PersonsID) to CampusPersonsID in Persons50 for records 
		that are going to be inserted
*******************************************************************/
DECLARE	@iMaxPersonID	int


SELECT	@iMaxPersonID = MAX(PersonsID)
FROM	Persons


UPDATE 	MP
SET		[CampusPersonsID]	=	[CampusPersonsID] + @iMaxPersonID
FROM	Persons50 AS MP
WHERE	MP.[mapJobsID] = @intJobsID
AND		ISNULL(MP.[ChangeFlag], '') != 'I'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


/************************************************************
		Insert the PERSON Data into Campus
************************************************************/
BEGIN TRANSACTION LoadPersons

INSERT	INTO Persons(
		[PersonsID],
		[EmployersID],
		[EmployersLocationID],
		-- [MapperID],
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
		[AuditLogonID]
		)
		(
		SELECT 	DISTINCT
				P.[CampusPersonsID],                                              -- [CampusPersonsID]
				P.[EmployersID],                                                  -- [EmployersID]
				P.[EmployersLocationID],                                          -- [EmployersLocationID]
				-- P.[MapperID],                                                     -- [MapperID]
				P.[eeSalutationID],                                               -- [eeSalutationID]
				P.[FirstName],                                                    -- [FirstName]
				P.[MiddleName],                                                   -- [MiddleName]
				P.[LastName],                                                     -- [LastName]
				P.[NameSuffix],                                                   -- [NameSuffix]
				P.[eeGenderID],                                                   -- [eeGenderID]
				P.[SSN],                                                          -- [SSN]
				P.[TaxID],                                                        -- [TaxID]
				P.[DateOfBirth],                                                  -- [DateOfBirth]
				P.[BirthState],                                                   -- [BirthState]
				P.[eeMaritalStatusID],                                            -- [eeMaritalStatusID]
				P.[Title],                                                        -- [Title]
				P.[Department],                                                   -- [Department]
				P.[Address],                                                      -- [Address]
				P.[Address2],                                                     -- [Address2]
				P.[City],                                                         -- [City]
				P.[State],                                                        -- [State]
				P.[Zip],                                                          -- [Zip]
				P.[County],                                                       -- [County]
				P.[Country],                                                      -- [Country]
				P.[HomePhone],                                                    -- [HomePhone]
				P.[WorkPhone],                                                    -- [WorkPhone]
				P.[CellularPhone],                                                -- [CellularPhone]
				P.[Fax],                                                          -- [Fax]
				P.[Email],                                                        -- [Email]
				P.[OccupationCode],                                               -- [OccupationCode]
				P.[OverrideEligibilityFlag],                                      -- [OverrideEligibilityFlag]
				P.[OverrideZip],                                                  -- [OverrideZip]
				P.[OverrideState],                                                -- [OverrideState]
				P.[HandiCapStatus],                                               -- [HandiCapStatus]
				P.[eeClassID],                                                    -- [eeClassID]
				P.[PreviouseeClassID],                                            -- [PreviouseeClassID]
				P.[eePersonStatusID],                                             -- [eePersonStatusID]
				P.[PayCycleID],                                                   -- [PayCycleID]
				P.[HoursWorkedPerWeek],                                           -- [HoursWorkedPerWeek]
				P.[PayCheckFreq],                                                 -- [PayCheckFreq]
				P.[HireDate],                                                     -- [HireDate]
				P.[LocationChangeDate],                                           -- [LocationChangeDate]
				P.[AddressChangeDate],                                            -- [AddressChangeDate]
				P.[AdjustedHireDate],                                             -- [AdjustedHireDate]
				P.[TerminationDate],                                              -- [TerminationDate]
				P.[LastTerminationDate],                                          -- [LastTerminationDate]
				P.[RetirementDate],                                               -- [RetirementDate]
				P.[LeaveofAbsenceDate],                                           -- [LeaveofAbsenceDate]
				P.[LeaveofAbsenceReturnDate],                                     -- [LeaveofAbsenceReturnDate]
				P.[LTDDate],                                                      -- [LTDDate]
				P.[LTDReturnDate],                                                -- [LTDReturnDate]
				P.[DeathDate],                                                    -- [DeathDate]
				P.[ClassDate],                                                    -- [ClassDate]
				P.[UserName],                                                     -- [UserName]
				P.[LogonID],                                                      -- [LogonID]
				P.[EmployerKey],                                                  -- [EmployerKey]
				P.[LeaveOfAbsenceReason],                                         -- [LeaveOfAbsenceReason]
				P.[TerminationReason],                                            -- [TerminationReason]
				P.[MedicareABeginDate],                                           -- [MedicareABeginDate]
				P.[MedicareAEndDate],                                             -- [MedicareAEndDate]
				P.[MedicareBBegindate],                                           -- [MedicareBBegindate]
				P.[MedicareBEndDate],                                             -- [MedicareBEndDate]
				P.[MedicareNumber],                                               -- [MedicareNumber]
				P.[MedicareReason],                                               -- [MedicareReason]
				P.[HCEFlag],                                                      -- [HCEFlag]
				P.[SSNFlag],                                                      -- [SSNFlag]
				P.[IVRPin],                                                       -- [IVRPin]
				GETDATE(),                                               		-- [DataChangeDate]
				P.[AuditLogonID]                                                 -- [AuditLogonID]
		FROM 	Persons50 P 
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[ChangeFlag] IS NULL
		)
		ORDER BY
				P.[SSN]


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		ROLLBACK TRANSACTION LoadPersons
					
		GOTO ERRORHANDLER
	END


COMMIT TRANSACTION LoadPersons


/******************************************************************
		Enable all trigger on Persons
*******************************************************************/
ALTER TABLE Persons 
	ENABLE TRIGGER 
        ALL
        
        
/******************************************************************
		Update Person50.ChangeFlag to insert
*******************************************************************/
UPDATE	MP
SET		[ChangeFlag] = 'I'
FROM	Persons50 AS MP
		INNER JOIN Persons AS CP	ON	CP.[EmployersID]	=	MP.[EmployersID]
									AND	CP.[SSN]			=	MP.[SSN]
									AND	CP.[PersonsID]		=	ISNULL(MP.[CampusPersonsID], 0)
WHERE	MP.[mapJobsID] = @intJobsID
AND		ISNULL(MP.[ChangeFlag], '') != 'I'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END


/******************************************************************
		Update CampusPersonsID in other Person related table
*******************************************************************/
-- PersonInfoValue50
UPDATE 	tn
SET		[CampusPersonsID]	=	MP.[CampusPersonsID],
		[ChangeFlag]		=	'S'
FROM	Persons50 AS MP
		INNER JOIN PersonInfoValue50 AS tn	ON	tn.[mapJobsID]		=	MP.[mapJobsID]
											AND	tn.[EmployersID]	=	MP.[EmployersID]
											AND	tn.[PersonsID]		=	MP.[PersonsID]
WHERE	MP.[mapJobsID] = @intJobsID
AND		MP.[ChangeFlag] = 'I'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END


-- PersonOrgDateValue50
UPDATE 	tn
SET		[CampusPersonsID]	=	MP.[CampusPersonsID],
		[ChangeFlag]		=	'S'
FROM	Persons50 AS MP
		INNER JOIN PersonOrgDateValue50 AS tn	ON	tn.[mapJobsID]		=	MP.[mapJobsID]
												AND	tn.[EmployersID]	=	MP.[EmployersID]
												AND	tn.[PersonsID]		=	MP.[PersonsID]
WHERE	MP.[mapJobsID] = @intJobsID
AND		MP.[ChangeFlag] = 'I'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END


-- PersonOrgValue50
UPDATE 	tn
SET		[CampusPersonsID]	=	MP.[CampusPersonsID],
		[ChangeFlag]		=	'S'
FROM	Persons50 AS MP
		INNER JOIN PersonOrgValue50 AS tn	ON	tn.[mapJobsID]		=	MP.[mapJobsID]
											AND	tn.[EmployersID]	=	MP.[EmployersID]
											AND	tn.[PersonsID]		=	MP.[PersonsID]
WHERE	MP.[mapJobsID] = @intJobsID
AND		MP.[ChangeFlag] = 'I'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 9

		GOTO ERRORHANDLER
	END


-- PersonSalaryValue50
UPDATE 	tn
SET		[CampusPersonsID]	=	MP.[CampusPersonsID],
		[ChangeFlag]		=	'S'
FROM	Persons50 AS MP
		INNER JOIN PersonSalaryValue50 AS tn	ON	tn.[mapJobsID]		=	MP.[mapJobsID]
												AND	tn.[EmployersID]	=	MP.[EmployersID]
												AND	tn.[PersonsID]		=	MP.[PersonsID]
WHERE	MP.[mapJobsID] = @intJobsID
AND		MP.[ChangeFlag] = 'I'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END


/************************************************************
		Insert the Data into  PersonInfoValue Campus
************************************************************/
INSERT	INTO PersonInfoValue
		(
		[PersonsID],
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
		[AuditLogonID]
		)
		(
		SELECT 	DISTINCT
				PIV.[CampusPersonsID],                                              -- [CampusPersonsID]
				PIV.[EmployersID],                                                  -- [EmployersID]
				PIV.[InfoField1],                                                   -- [InfoField1]
				PIV.[InfoField2],                                                   -- [InfoField2]
				PIV.[InfoField3],                                                   -- [InfoField3]
				PIV.[InfoField4],                                                   -- [InfoField4]
				PIV.[InfoField5],                                                   -- [InfoField5]
				PIV.[InfoField6],                                                   -- [InfoField6]
				PIV.[InfoField7],                                                   -- [InfoField7]
				PIV.[InfoField8],                                                   -- [InfoField8]
				PIV.[EmployerKey],                                                  -- [EmployerKey]
				GETDATE(),                                               -- [DataChangeDate]
				PIV.[AuditLogonID]                                                 -- [AuditLogonID]
		FROM 	PersonInfoValue50 AS PIV
				INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	PIV.[mapJobsID]
											AND	P.[EmployersID]	=	PIV.[EmployersID]
											AND	P.[PersonsID]	=	PIV.[PersonsID]
											AND	P.[ChangeFlag]	=	'I'
		WHERE	PIV.[mapJobsID] = @intJobsID
		AND		PIV.[CampusPersonsID] IS NOT NULL
		AND		ISNULL(PIV.[ChangeFlag], '') != 'I'
		)
		ORDER BY
				PIV.[CampusPersonsID]


IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END


/******************************************************************
		Update PersonInfoValue50.ChangeFlag to insert
*******************************************************************/
UPDATE	tn
SET		[ChangeFlag] = 'I'
FROM	PersonInfoValue50 AS tn
		INNER JOIN PersonInfoValue AS PIV	ON	PIV.[EmployersID]	=	tn.[EmployersID]
											AND	PIV.[PersonsID]		=	tn.[CampusPersonsID]
WHERE	[mapJobsID] = @intJobsID
AND		ISNULL([ChangeFlag], '') != 'I'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12

		GOTO ERRORHANDLER
	END


/************************************************************
		Insert the Data into  PersonOrgDateValue
************************************************************/
INSERT	INTO PersonOrgDateValue
		(
		[PersonsID],
		[EmployersID],
		[OrgDate1],
		[OrgDate2],
		[OrgDate3],
		[OrgDate4],
		[OrgDate5],
		[EmployerKey],
		[DataChangeDate],
		[AuditLogonID]
		)
		(
		SELECT DISTINCT
				PODV.[CampusPersonsID],                                              -- [CampusPersonsID]
				PODV.[EmployersID],                                                  -- [EmployersID]
				PODV.[OrgDate1],                                                     -- [OrgDate1]
				PODV.[OrgDate2],                                                     -- [OrgDate2]
				PODV.[OrgDate3],                                                     -- [OrgDate3]
				PODV.[OrgDate4],                                                     -- [OrgDate4]
				PODV.[OrgDate5],                                                     -- [OrgDate5]
				PODV.[EmployerKey],                                                  -- [EmployerKey]
				GETDATE(),                                               -- [DataChangeDate]
				PODV.[AuditLogonID]                                                 -- [AuditLogonID]
		FROM 	PersonOrgDateValue50 AS PODV
				INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	PODV.[mapJobsID]
											AND	P.[EmployersID]	=	PODV.[EmployersID]
											AND	P.[PersonsID]	=	PODV.[PersonsID]
											AND	P.[ChangeFlag]	=	'I'
		WHERE	PODV.[mapJobsID] = @intJobsID
		AND		PODV.[CampusPersonsID] IS NOT NULL
		AND		ISNULL(PODV.[ChangeFlag], '') != 'I'
		)
		ORDER BY
				PODV.[CampusPersonsID]


IF @@ERROR != 0 
	BEGIN
		SET @intError = 13

		GOTO ERRORHANDLER
	END


/******************************************************************
		Update PersonOrgDateValue50.ChangeFlag to insert
*******************************************************************/
UPDATE	tn
SET		[ChangeFlag] = 'I'
FROM	PersonOrgDateValue50 AS tn
		INNER JOIN PersonOrgDateValue AS PODV	ON	PODV.[EmployersID]	=	tn.[EmployersID]
												AND	PODV.[PersonsID]	=	tn.[CampusPersonsID]
WHERE	[mapJobsID] = @intJobsID
AND		ISNULL([ChangeFlag], '') != 'I'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 14

		GOTO ERRORHANDLER
	END


/************************************************************
		Insert the Data into  PersonOrgValue
************************************************************/
INSERT	INTO PersonOrgValue(
		[PersonsID],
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
		[AuditLogonID]
		)
		(
		SELECT DISTINCT
				POV.[CampusPersonsID],                                              -- [CampusPersonsID]
				POV.[EmployersID],                                                  -- [EmployersID]
				POV.[OrgField1ID],                                                  -- [OrgField1ID]
				POV.[OrgField2ID],                                                  -- [OrgField2ID]
				POV.[OrgField3ID],                                                  -- [OrgField3ID]
				POV.[OrgField4ID],                                                  -- [OrgField4ID]
				POV.[OrgField5ID],                                                  -- [OrgField5ID]
				POV.[OrgField6ID],                                                  -- [OrgField6ID]
				POV.[OrgField7ID],                                                  -- [OrgField7ID]
				POV.[OrgField8ID],                                                  -- [OrgField8ID]
				POV.[OrgField9ID],                                                  -- [OrgField9ID]
				POV.[EmployerKey],                                                  -- [EmployerKey]
				GETDATE(),                                               -- [DataChangeDate]
				P.[AuditLogonID]                                                 -- [AuditLogonID]
		FROM 	PersonOrgValue50 AS POV
				INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	POV.[mapJobsID]
											AND	P.[EmployersID]	=	POV.[EmployersID]
											AND	P.[PersonsID]	=	POV.[PersonsID]
											AND	P.[ChangeFlag]	=	'I'
		WHERE	POV.[mapJobsID] = @intJobsID
		AND		POV.[CampusPersonsID] IS NOT NULL
		AND		ISNULL(POV.[ChangeFlag], '') != 'I'
		)
		ORDER BY
				POV.[CampusPersonsID]


IF @@ERROR != 0 
	BEGIN
		SET @intError = 15

		GOTO ERRORHANDLER
	END


/******************************************************************
		Update PersonOrgValue50.ChangeFlag to insert
*******************************************************************/
UPDATE	tn
SET		[ChangeFlag] = 'I'
FROM	PersonOrgValue50 AS tn
		INNER JOIN PersonOrgValue AS POV	ON	POV.[EmployersID]	=	tn.[EmployersID]
											AND	POV.[PersonsID]		=	tn.[CampusPersonsID]
WHERE	[mapJobsID] = @intJobsID
AND		ISNULL([ChangeFlag], '') != 'I'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 16

		GOTO ERRORHANDLER
	END


/************************************************************
		Insert the Data into  PersonSalaryValue
************************************************************/
INSERT	INTO PersonSalaryValue(
		[PersonsID],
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
		[AuditLogonID]
		)
		(
		SELECT DISTINCT
				PSV.[CampusPersonsID],                                              -- [CampusPersonsID]
				PSV.[EmployersID],                                                  -- [EmployersID]
				PSV.[Salary1Value],                                                 -- [Salary1Value]
				PSV.[Salary2Value],                                                 -- [Salary2Value]
				PSV.[Salary3Value],                                                 -- [Salary3Value]
				PSV.[Salary4Value],                                                 -- [Salary4Value]
				PSV.[Salary5Value],                                                 -- [Salary5Value]
				PSV.[Salary6Value],                                                 -- [Salary6Value]
				PSV.[Salary7Value],                                                 -- [Salary7Value]
				PSV.[EmployerKey],                                                  -- [EmployerKey]
				GETDATE(),                                               -- [DataChangeDate]
				PSV.[AuditLogonID]                                                 -- [AuditLogonID]
		FROM 	PersonSalaryValue50 AS PSV
				INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	PSV.[mapJobsID]
											AND	P.[EmployersID]	=	PSV.[EmployersID]
											AND	P.[PersonsID]	=	PSV.[PersonsID]
											AND	P.[ChangeFlag]	=	'I'
		WHERE	PSV.[mapJobsID] = @intJobsID
		AND		PSV.[CampusPersonsID] IS NOT NULL
		AND		ISNULL(PSV.[ChangeFlag], '') != 'I'
		)
		ORDER BY
				PSV.[CampusPersonsID]


IF @@ERROR != 0 
	BEGIN
		SET @intError = 17

		GOTO ERRORHANDLER
	END


/******************************************************************
		Update PersonSalaryValue50.ChangeFlag to insert
*******************************************************************/
UPDATE	tn
SET		[ChangeFlag] = 'I'
FROM	PersonSalaryValue50 AS tn
		INNER JOIN PersonSalaryValue AS PSV	ON	PSV.[EmployersID]	=	tn.[EmployersID]
											AND	PSV.[PersonsID]		=	tn.[CampusPersonsID]
WHERE	[mapJobsID] = @intJobsID
AND		ISNULL([ChangeFlag], '') != 'I'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 18

		GOTO ERRORHANDLER
	END


/************************************************************
		Get UpdateNumber value
************************************************************/
DECLARE	@mUpdateNumber	money


SELECT	@mUpdateNumber = dual
FROM	dual


/************************************************************
		Insert the PERSONHISTORY Data into Campus
************************************************************/
INSERT	INTO PersonsHistory(
		[PersonsID],
		[EmployersID],
		[EmployersLocationID],
		-- [MapperID],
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
		[UpdateNumber],
		[HistoryDataChangeDate]
		)
		(
		SELECT 	DISTINCT
				P.[PersonsID],                                              -- [PersonsID]
				P.[EmployersID],                                                  -- [EmployersID]
				P.[EmployersLocationID],                                          -- [EmployersLocationID]
				-- P.[MapperID],                                                     -- [MapperID]
				P.[eeSalutationID],                                               -- [eeSalutationID]
				P.[FirstName],                                                    -- [FirstName]
				P.[MiddleName],                                                   -- [MiddleName]
				P.[LastName],                                                     -- [LastName]
				P.[NameSuffix],                                                   -- [NameSuffix]
				P.[eeGenderID],                                                   -- [eeGenderID]
				P.[SSN],                                                          -- [SSN]
				P.[TaxID],                                                        -- [TaxID]
				P.[DateOfBirth],                                                  -- [DateOfBirth]
				P.[BirthState],                                                   -- [BirthState]
				P.[eeMaritalStatusID],                                            -- [eeMaritalStatusID]
				P.[Title],                                                        -- [Title]
				P.[Department],                                                   -- [Department]
				P.[Address],                                                      -- [Address]
				P.[Address2],                                                     -- [Address2]
				P.[City],                                                         -- [City]
				P.[State],                                                        -- [State]
				P.[Zip],                                                          -- [Zip]
				P.[County],                                                       -- [County]
				P.[Country],                                                      -- [Country]
				P.[HomePhone],                                                    -- [HomePhone]
				P.[WorkPhone],                                                    -- [WorkPhone]
				P.[CellularPhone],                                                -- [CellularPhone]
				P.[Fax],                                                          -- [Fax]
				P.[Email],                                                        -- [Email]
				P.[OccupationCode],                                               -- [OccupationCode]
				P.[OverrideEligibilityFlag],                                      -- [OverrideEligibilityFlag]
				P.[OverrideZip],                                                  -- [OverrideZip]
				P.[OverrideState],                                                -- [OverrideState]
				P.[HandiCapStatus],                                               -- [HandiCapStatus]
				P.[eeClassID],                                                    -- [eeClassID]
				P.[PreviouseeClassID],                                            -- [PreviouseeClassID]
				P.[eePersonStatusID],                                             -- [eePersonStatusID]
				P.[PayCycleID],                                                   -- [PayCycleID]
				P.[HoursWorkedPerWeek],                                           -- [HoursWorkedPerWeek]
				P.[PayCheckFreq],                                                 -- [PayCheckFreq]
				P.[HireDate],                                                     -- [HireDate]
				P.[LocationChangeDate],                                           -- [LocationChangeDate]
				P.[AddressChangeDate],                                            -- [AddressChangeDate]
				P.[AdjustedHireDate],                                             -- [AdjustedHireDate]
				P.[TerminationDate],                                              -- [TerminationDate]
				P.[LastTerminationDate],                                          -- [LastTerminationDate]
				P.[RetirementDate],                                               -- [RetirementDate]
				P.[LeaveofAbsenceDate],                                           -- [LeaveofAbsenceDate]
				P.[LeaveofAbsenceReturnDate],                                     -- [LeaveofAbsenceReturnDate]
				P.[LTDDate],                                                      -- [LTDDate]
				P.[LTDReturnDate],                                                -- [LTDReturnDate]
				P.[DeathDate],                                                    -- [DeathDate]
				P.[ClassDate],                                                    -- [ClassDate]
				P.[UserName],                                                     -- [UserName]
				P.[LogonID],                                                      -- [LogonID]
				P.[EmployerKey],                                                  -- [EmployerKey]
				P.[LeaveOfAbsenceReason],                                         -- [LeaveOfAbsenceReason]
				P.[TerminationReason],                                            -- [TerminationReason]
				P.[MedicareABeginDate],                                           -- [MedicareABeginDate]
				P.[MedicareAEndDate],                                             -- [MedicareAEndDate]
				P.[MedicareBBegindate],                                           -- [MedicareBBegindate]
				P.[MedicareBEndDate],                                             -- [MedicareBEndDate]
				P.[MedicareNumber],                                               -- [MedicareNumber]
				P.[MedicareReason],                                               -- [MedicareReason]
				P.[HCEFlag],                                                      -- [HCEFlag]
				P.[SSNFlag],                                                      -- [SSNFlag]
				P.[IVRPin],                                                       -- [IVRPin]
				P.[DataChangeDate],                                               -- [DataChangeDate]
				P.[AuditLogonID],                                                 -- [AuditLogonID]
				@mUpdateNumber,
				GETDATE()
		FROM 	Persons P 
		WHERE	P.[EmployersID] = @intEmployersID
		)
		ORDER BY
				P.[PersonsID]


UPDATE	dual
SET		dual	=	@mUpdateNumber + .0001


IF @@ERROR != 0 
	BEGIN
		SET @intError = 19

		GOTO ERRORHANDLER
	END


/************************************************************
		Update APPPERSONCOVERAGE CampusPersonsID
************************************************************/
UPDATE	APC
SET		[CampusPersonsID] = P.[CampusPersonsID]
FROM	AppPersonCoverage50 AS APC
		INNER JOIN Persons50 AS P	ON 	P.[mapJobsID]	=	APC.[mapJobsID]
									AND	P.[EmployersID]	=	APC.[EmployersID]
									AND	P.[PersonsID]	=	APC.[PersonsID]
									AND	ISNULL(P.[ChangeFlag], '')	=	'I'
WHERE	APC.[mapJobsID]	=	@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 20

		GOTO ERRORHANDLER
	END


/******************************************************************
		Set up AppPersonRecordID,  CampusPersonsCoverageID in 
		AppPersonCoverage50 for records that are going to be inserted 
		starting with 1.
*******************************************************************/
create table #tmp1
      (
		[id_num] 			int 	IDENTITY(1, 1),
		[CampusPersonsID]	int,
		[ProductsID]		int
      )


INSERT	INTO #tmp1
		(
			[CampusPersonsID],
			[ProductsID]
		)

SELECT	APC.[CampusPersonsID],
		APC.[ProductsID]
FROM	AppPersonCoverage50 AS APC
WHERE	APC.[mapJobsID] = @intJobsID
ORDER BY
		[CampusPersonsID],
		[ProductsID]


DECLARE	@iMaxPCID		int
DECLARE	@iMaxAppPCID	int


SELECT 	@iMaxAppPCID = MAX(AppPersonRecordID) + 1
FROM 	AppPersonCoverage			

EXEC [stp_MaxPersonCoverageID_CYSave] @iMaxPCID OUTPUT


UPDATE	APC
SET		[AppPersonRecordID] 		= 	t.[id_num] + @iMaxAppPCID,
		[CampusPersonsCoverageID] 	= 	t.[id_num] + @iMaxPCID,
		[ChangeFlag]				=	'S'
FROM	AppPersonCoverage50 AS APC
		INNER JOIN #tmp1 AS t	ON	t.[CampusPersonsID]		=	APC.[CampusPersonsID]
								AND	t.[ProductsID]			=	APC.[ProductsID]
WHERE	APC.[mapJobsID] = @intJobsID


DROP TABLE #tmp1


IF @@ERROR != 0 
	BEGIN
		SET @intError = 21

		GOTO ERRORHANDLER
	END


/************************************************************
		Insert the APPPERSONCOVERAGE Data into Campus
************************************************************/
/******************************************************************
		Disable all trigger on AppPersonCoverage
*******************************************************************/
ALTER TABLE AppPersonCoverage
	DISABLE TRIGGER 
        ALL
        
        
/************************************************************
		Insert Data into  AppPersonCoverage
************************************************************/
INSERT	INTO AppPersonCoverage(
		[AppPersonRecordID],
		[PersonsCoverageID],
		[PersonsID],
		[ProductsID],
		[OptionsID],
		[EmployersID],
		[eeCoverageLevelsID],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[TerminationAssignmentDate],
		[ProductStartDate],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate],
		[CoverageCostChangeDate],
		[PseudoSSN],
		[eeElectionTypeID],
		[eeEventID],
		[EventDate],
		[PCPName1],
		[PCPName2],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[GoalAmount],
		[PayPeriodCostPre],
		[PayPeriodCostPost],
		[MonthlyCostPre],
		[MonthlyCostPost],
		[MonthlyPremium],
		[Volume],
		[EmployerKey],
		[eeApprovalFlagID],
		[ApprovedBy],
		[ApprovalDate],
		[RejectionReason],
		[ProofDocument],
		[ProofSubmissionDate],
		[ProofRequiredDate],
		[Rate],
		[RatePer],
		[PendingFlag],
		[SaveOrder],
		[TaxFlag],
		[BillingCode],
		[ReasonID],
		[ReasonText],
		[PriorCoverageMonth],
		[DataChangeDate],
		[AuditLogonID]
	)
	(
SELECT  DISTINCT
		APC.[AppPersonRecordID],                                            -- [AppPersonRecordID]
		APC.[CampusPersonsCoverageID],                                      -- [PersonsCoverageID]
		APC.[CampusPersonsID],                                              -- [CampusPersonsID]
		APC.[ProductsID],                                                   -- [ProductsID]
		APC.[OptionsID],                                                    -- [OptionsID]
		APC.[EmployersID],                                                  -- [EmployersID]
		APC.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
		APC.[CoverageBeginDate],                                            -- [CoverageBeginDate]
		APC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
		APC.[CoverageEndDate],                                              -- [CoverageEndDate]
		APC.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
		APC.[ProductStartDate],                                             -- [ProductStartDate]
		APC.[CarrierStartDate],                                             -- [CarrierStartDate]
		APC.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
		APC.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
		APC.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
		APC.[PseudoSSN],                                                    -- [PseudoSSN]
		APC.[eeElectionTypeID],                                             -- [eeElectionTypeID]
		APC.[eeEventID],                                                    -- [eeEventID]
		APC.[EventDate],                                                    -- [EventDate]
		APC.[PCPName1],                                                     -- [PCPName1]
		APC.[PCPName2],                                                     -- [PCPName2]
		APC.[EstPCP1Patient],                                               -- [EstPCP1Patient]
		APC.[EstPCP2Patient],                                               -- [EstPCP2Patient]
		APC.[AssignmentDate],                                               -- [AssignmentDate]
		APC.[GoalAmount],                                                   -- [GoalAmount]
		APC.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
		APC.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
		APC.[MonthlyCostPre],                                               -- [MonthlyCostPre]
		APC.[MonthlyCostPost],                                              -- [MonthlyCostPost]
		APC.[MonthlyPremium],                                               -- [MonthlyPremium]
		APC.[Volume],                                                       -- [Volume]
		APC.[EmployerKey],                                                  -- [EmployerKey]
		APC.[eeApprovalFlagID],                                             -- [eeApprovalFlagID]
		APC.[ApprovedBy],                                                   -- [ApprovedBy]
		APC.[ApprovalDate],                                                 -- [ApprovalDate]
		APC.[RejectionReason],                                              -- [RejectionReason]
		APC.[ProofDocument],                                                -- [ProofDocument]
		APC.[ProofSubmissionDate],                                          -- [ProofSubmissionDate]
		APC.[ProofRequiredDate],                                            -- [ProofRequiredDate]
		APC.[Rate],                                                         -- [Rate]
		APC.[RatePer],                                                      -- [RatePer]
		APC.[PendingFlag],                                                  -- [PendingFlag]
		1,                                                    -- [SaveOrder]
		APC.[TaxFlag],                                                      -- [TaxFlag]
		APC.[BillingCode],                                                  -- [BillingCode]
		APC.[ReasonID],                                                     -- [ReasonID]
		APC.[ReasonText],                                                   -- [ReasonText]
		APC.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
		GETDATE(),                                               -- [DataChangeDate]
		APC.[AuditLogonID]                                                 -- [AuditLogonID]
FROM 	AppPersonCoverage50 AS APC
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	APC.[mapJobsID]
									AND	P.[EmployersID]	=	APC.[EmployersID]
									AND	P.[PersonsID]	=	APC.[PersonsID]
									AND	P.[ChangeFlag]	=	'I'
WHERE   APC.[mapJobsID] = @intJobsID
)


/************************************************************
		Mark AppPersonCoverage50 record as inserted
************************************************************/
UPDATE	APC
SET		[ChangeFlag] = 'I'
FROM	AppPersonCoverage50 AS APC
		INNER JOIN AppPersonCoverage AS PC	ON 	PC.[EmployersID]		=	APC.[EmployersID]
											AND	PC.[PersonsID]			=	APC.[CampusPersonsID]
											AND	PC.[AppPersonRecordID]	=	APC.[AppPersonRecordID]
											AND	PC.[PersonsCoverageID]	=	APC.[CampusPersonsCoverageID]
WHERE   APC.[mapJobsID] = @intJobsID
AND		ISNULL(APC.[ChangeFlag], '') != 'I'


/******************************************************************
		Enable all trigger on AppPersonCoverage
*******************************************************************/
ALTER TABLE AppPersonCoverage
	ENABLE TRIGGER 
        ALL
        
        
IF @@ERROR != 0 
	BEGIN
		SET @intError = 22

		GOTO ERRORHANDLER
	END


/******************************************************************
		Logon Table
*******************************************************************/
DECLARE @iMaxLogonID	int

create table #tmp2
      (
		[id_num] 			int 	IDENTITY(1, 1),
		[CampusPersonsID]	int,
      )


INSERT	INTO #tmp2
		(
			[CampusPersonsID]
		)

SELECT	P.[CampusPersonsID]
FROM	Persons50 AS P
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[CampusPersonsID] IS NOT NULL
AND		P.[ChangeFlag] = 'I'
ORDER BY
		[CampusPersonsID]


CREATE TABLE #Logon 
	(
		[LogonID] [int] NOT NULL ,
		[UserName] [varchar] (50) ,
		[Password] [varchar] (50) ,
		[PassLevel] [int] NOT NULL ,
		[DBConfigID] [int] NOT NULL ,
		[FirstLogon] [tinyint] NOT NULL ,
		[LogonType] [tinyint] NOT NULL ,
		[ePassword] [varbinary] (256) NULL ,
		[DataChangeDate] [smalldatetime] NULL ,
		[AuditLogonID] [int] NOT NULL ,
		[ClientID] [int] NULL ,
		[ClientUserKey] [varchar] (255) NULL 
	) 


INSERT	INTO #Logon
		(
		LogonID, 
		UserName, 
		Password, 
		PassLevel, 
		DBConfigId, 
		FirstLogon, 
		LogonType, 
		ePassword, 
		AuditLogonID
		)
SELECT	
		t.[id_num], 
		P.[UserName], 
		P.[UserName], 
		3, 
		1, 
		1, 
		1, 
		NULL, 
		-99
FROM	Persons50 AS P
		INNER JOIN #tmp2 AS t 	ON 	t.[CampusPersonsID]	=	P.[CampusPersonsID]
WHERE	P.[mapJobsID] = @intJobsID
ORDER BY
		P.[CampusPersonsID]


select  @iMaxLogonID  = max(LogonID) + 1 
from 	V60_Campus_Inc.dbo.Logon


UPDATE	t
SET		LogonID = LogonID + @iMaxLogonID
FROM	#Logon AS t


-- Insert record into the logon table in the inc database
Insert 	into V60_Campus_Inc.dbo.Logon 
		(
		LogonID, 
		UserName, 
		Password, 
		PassLevel, 
		DBConfigId, 
		FirstLogon, 
		LogonType, 
		ePassword, 
		AuditLogonID
		) 
SELECT	
		t.LogonID, 
		t.UserName, 
		t.UserName, 
		3, 
		1, 
		1, 
		1, 
		NULL, 
		-99
FROM	#Logon AS t


DROP TABLE #tmp2
DROP TABLE #Logon


RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error! There was a Problem Updating CampusPersonsID for records that have already inserted.'
			WHEN 2 	THEN 'Error! There was a Problem Update ChangeFlag in Persons50 for records that have already inserted'
			WHEN 3 	THEN 'Error! There was a Problem Set up CampusPersonsID in Persons50 for records that are going to be inserted starting with 1.'
			WHEN 4 	THEN 'Error! There was a Problem Add MAX(PersonsID) to CampusPersonsID in Persons50 for records that are going to be inserted.'
			WHEN 5 	THEN 'Error! There was a Problem Insert the PERSON Data into Campus'
			WHEN 6 	THEN 'Error! There was a Problem Update Person50.ChangeFlag to insert'
			WHEN 7 	THEN 'Error! There was a Problem Update CampusPersonsID in other Person related table - PersonInfoValue50'
			WHEN 8 	THEN 'Error! There was a Problem Update CampusPersonsID in other Person related table - PersonOrgDateValue50'
			WHEN 9 	THEN 'Error! There was a Problem Update CampusPersonsID in other Person related table - PersonOrgValue50'
			WHEN 10	THEN 'Error! There was a Problem Update CampusPersonsID in other Person related table - PersonSalaryValue50'
			WHEN 11 THEN 'Error! There was a Problem Insert the Data into  PersonInfoValue Campus'
			WHEN 12 THEN 'Error! There was a Problem Update PersonInfoValue50.ChangeFlag to insert'
			WHEN 13	THEN 'Error! There was a Problem Insert the Data into  PersonOrgDateValue Campus'
			WHEN 14	THEN 'Error! There was a Problem Update PersonOrgDateValue.ChangeFlag to insert'
			WHEN 15 THEN 'Error! There was a Problem Insert the Data into  PersonOrgValue50 Campus'
			WHEN 16 THEN 'Error! There was a Problem Update PersonOrgValue50.ChangeFlag to insert'
			WHEN 17 THEN 'Error! There was a Problem Insert the Data into  PersonSalaryValue50 Campus'
			WHEN 18 THEN 'Error! There was a Problem Update PersonSalaryValue50.ChangeFlag to insert'
			WHEN 19 THEN 'Error! There was a Problem Inserting PersonHistory data.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

