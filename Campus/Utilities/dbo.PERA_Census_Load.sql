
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

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


DECLARE	@intEmployersID as int, 
		@intJobsID 		as int

SELECT	@intEmployersID = 68, 
		@intJobsID 		= 577


/******************************************************************
		Update ChangeFlag in Persons50 for records that have not
		already inserted into Campus
*******************************************************************/
UPDATE 	MP
SET		[ChangeFlag]	=	'S'
FROM	Persons50 AS MP
WHERE	MP.[mapJobsID] = @intJobsID


PRINT	'Update ChangeFlag'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
		Add MAX(PersonsID) to CampusPersonsID in Persons50 for records 
		that are going to be inserted
*******************************************************************/
DECLARE	@iMaxPersonID	int


SELECT	@iMaxPersonID = MAX(PersonsID)
FROM	Persons


PRINT	'Get MAX(PersonsID)'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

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
ORDER BY	
		MP.[SSN]


UPDATE 	MP
SET		[CampusPersonsID]	=	t.[id_num] + @iMaxPersonID
FROM	Persons50 AS MP
		INNER JOIN #tmp AS t	ON	t.[PersonsID]	=	MP.[PersonsID]
WHERE	MP.[mapJobsID] = @intJobsID


DROP TABLE #tmp


PRINT	'Set up CampusPersonsID'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


/******************************************************************
		Disable all trigger on Persons
*******************************************************************/
ALTER TABLE Persons 
	DISABLE TRIGGER 
        ALL
        
        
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
		AND		(
					P.[ChangeFlag] IS NULL OR
					P.[ChangeFlag] = 'S'
				)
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


PRINT	'Inserted Persons'


/******************************************************************
		Enable all trigger on Persons
*******************************************************************/
ALTER TABLE Persons 
	ENABLE TRIGGER 
        ALL
        
PRINT	'Enable all trigger on Persons'

        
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


PRINT	'Update Person50.ChangeFlag to insert'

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


PRINT	'Update CampusPersonsID PersonInfoValue50'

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


PRINT	'Update CampusPersonsID PersonOrgDateValue50'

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


PRINT	'Update CampusPersonsID PersonOrgValue50'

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


PRINT	'Update CampusPersonsID PersonSalaryValue50'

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
				GETDATE(),                                               			-- [DataChangeDate]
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


PRINT	'Inserted PersonInfoValue'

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
											AND	PIV.[PersonsID]		=	ISNULL(tn.[CampusPersonsID], 0)
WHERE	[mapJobsID] = @intJobsID
AND		ISNULL([ChangeFlag], '') != 'I'


PRINT	'Update PersonInfoValue50.ChangeFlag to insert'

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
				GETDATE(),                                               			-- [DataChangeDate]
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


PRINT	'Inserted PersonOrgDateValue'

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
												AND	PODV.[PersonsID]	=	ISNULL(tn.[CampusPersonsID], 0)
WHERE	[mapJobsID] = @intJobsID
AND		ISNULL([ChangeFlag], '') != 'I'


PRINT	'Update PersonOrgDateValue50.ChangeFlag to insert'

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
				GETDATE(),                                               			-- [DataChangeDate]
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


PRINT	'Inserted PersonOrgValue'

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
											AND	POV.[PersonsID]		=	ISNULL(tn.[CampusPersonsID], 0)
WHERE	[mapJobsID] = @intJobsID
AND		ISNULL([ChangeFlag], '') != 'I'


PRINT	'Update PersonOrgValue50.ChangeFlag to insert'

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
				GETDATE(),                                               			-- [DataChangeDate]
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


PRINT	'Inserted PersonSalaryValue'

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
											AND	PSV.[PersonsID]		=	ISNULL(tn.[CampusPersonsID], 0)
WHERE	[mapJobsID] = @intJobsID
AND		ISNULL([ChangeFlag], '') != 'I'


PRINT	'Update PersonSalaryValue50.ChangeFlag to insert'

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

PRINT	'Get UpdateNumber value'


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


PRINT	'Inserted PersonsHistory'

UPDATE	dual
SET		dual	=	@mUpdateNumber + .0001

PRINT	'Inserted PersonInfoValue'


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


PRINT	'Update APPPERSONCOVERAGE CampusPersonsID'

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


PRINT	'create table #tmp1'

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


PRINT	'INSERT	INTO #tmp1'

DECLARE	@iMaxPCID		int
DECLARE	@iMaxAppPCID	int


SELECT 	@iMaxAppPCID = MAX(AppPersonRecordID) + 1
FROM 	AppPersonCoverage			

EXEC [stp_MaxPersonCoverageID_CYSave] @iMaxPCID OUTPUT


PRINT	'stp_MaxPersonCoverageID_CYSave'

UPDATE	APC
SET		[AppPersonRecordID] 		= 	t.[id_num] + @iMaxAppPCID,
		[CampusPersonsCoverageID] 	= 	t.[id_num] + @iMaxPCID,
		[ChangeFlag]				=	'S'
FROM	AppPersonCoverage50 AS APC
		INNER JOIN #tmp1 AS t	ON	t.[CampusPersonsID]		=	APC.[CampusPersonsID]
								AND	t.[ProductsID]			=	APC.[ProductsID]
WHERE	APC.[mapJobsID] = @intJobsID


PRINT	'Update MaxPersonCoverageID'

DROP TABLE #tmp1


PRINT	'DROP TABLE #tmp1'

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
        
PRINT	'Disable all trigger on AppPersonCoverage'

        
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

PRINT	'Inserted AppPersonCoverage'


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

PRINT	'Mark AppPersonCoverage50 record as inserted'


Declare @intPersonsID int

select top 1 @intPersonsID = PersonsID from appPersonCoverage where productsID = 1245

CREATE TABLE [#AppPersonCoverage] (
	[AppPersonRecordID] [int] identity (0,1)NOT NULL ,
	[PersonsCoverageID] [int] NULL ,
	[PersonsID] [int] NOT NULL ,
	[ProductsID] [int] NOT NULL ,
	[OptionsID] [int] NOT NULL ,
	[EmployersID] [int] NOT NULL ,
	[eeCoverageLevelsID] [int] NULL ,
	[CoverageBeginDate] [smalldatetime] NOT NULL ,
	[CoverageChangeDate] [smalldatetime] NOT NULL ,
	[CoverageEndDate] [smalldatetime] NULL ,
	[TerminationAssignmentDate] [smalldatetime] NULL ,
	[ProductStartDate] [smalldatetime] NULL ,
	[CarrierStartDate] [smalldatetime] NULL ,
	[CarrierTerminationDate] [smalldatetime] NULL ,
	[ProdOptCovTerminationDate] [smalldatetime] NULL ,
	[CoverageCostChangeDate] [smalldatetime] NULL ,
	[PseudoSSN] [varchar] (15) NULL ,
	[eeElectionTypeID] [int] NOT NULL ,
	[eeEventID] [int] NOT NULL ,
	[EventDate] [smalldatetime] NOT NULL ,
	[PCPName1] [varchar] (100) NULL ,
	[PCPName2] [varchar] (100) NULL ,
	[EstPCP1Patient] [tinyint] NOT NULL ,
	[EstPCP2Patient] [tinyint] NOT NULL ,
	[AssignmentDate] [smalldatetime] NOT NULL ,
	[GoalAmount] [decimal](18, 2) NOT NULL ,
	[PayPeriodCostPre] [decimal](18, 2) NOT NULL ,
	[PayPeriodCostPost] [decimal](18, 2) NOT NULL ,
	[MonthlyCostPre] [decimal](18, 2) NOT NULL ,
	[MonthlyCostPost] [decimal](18, 2) NOT NULL ,
	[MonthlyPremium] [decimal](18, 2) NOT NULL ,
	[Volume] [decimal](18, 2) NOT NULL ,
	[EmployerKey] [varchar] (30) NULL ,
	[eeApprovalFlagID] [int] NOT NULL ,
	[ApprovedBy] [varchar] (50) NULL ,
	[ApprovalDate] [smalldatetime] NULL ,
	[RejectionReason] [varchar] (255) NULL ,
	[ProofDocument] [varchar] (100) NULL ,
	[ProofSubmissionDate] [smalldatetime] NULL ,
	[ProofRequiredDate] [smalldatetime] NULL ,
	[Rate] [decimal](18, 4) NOT NULL ,
	[RatePer] [decimal](18, 2) NOT NULL ,
	[PendingFlag] [tinyint] NOT NULL ,
	[SaveOrder] [int] NOT NULL ,
	[TaxFlag] [tinyint] NOT NULL ,
	[BillingCode] [varchar] (50) NULL ,
	[ReasonID] [int] NULL ,
	[ReasonText] [varchar] (256) NULL ,
	[PriorCoverageMonth] [int] NULL ,
	[DataChangeDate] [smalldatetime] NOT NULL ,
	[AuditLogonID] [int] NOT NULL ,
	[FlexCreditRecordID] [int] NULL ,
	[ExcessCreditRecordID] [int] NULL ,
	[Credits] [decimal](18, 4) NULL ,
	[OriginalVolume] [decimal](18, 4) NULL ,
	[VolumeAge] [int] NULL)

Print 'Temp Table Created'

insert into #AppPersonCoverage (
	PersonsID,
	ProductsID,
	OptionsID,
	p.EmployersID,
	eeCoverageLevelsID,
	CoverageBeginDate,
	CoverageChangeDate,
	CoverageEndDate,
	TerminationAssignmentDate,
	ProductStartDate,
	CarrierStartDate,
	CarrierTerminationDate,
	ProdOptCovTerminationDate,
	CoverageCostChangeDate,
	PseudoSSN,
	eeElectionTypeID,
	eeEventID,
	EventDate,
	PCPName1,
	PCPName2,
	EstPCP1Patient,
	EstPCP2Patient,
	AssignmentDate,
	PayPeriodCostPre,
	PayPeriodCostPost,
	GoalAmount,
	MonthlyCostPre,
	MonthlyCostPost,
	MonthlyPremium,
	Volume,
	EmployerKey,
	Rate,
	RatePer,
	TaxFlag,
	BillingCode,
	ReasonID,
	ReasonText,
	PriorCoverageMonth,
	DataChangeDate,
	AuditLogonID,
	Credits,
	OriginalVolume,
	VolumeAge,
	ApprovalDate,
	ApprovedBy,
	eeApprovalFlagID,
	PendingFlag,
	SaveOrder
)
select 	p.PersonsID,
	ProductsID,
	OptionsID,
	p.EmployersID,
	eeCoverageLevelsID,
	CoverageBeginDate,
	CoverageChangeDate,
	CoverageEndDate,
	TerminationAssignmentDate,
	ProductStartDate,
	CarrierStartDate,
	CarrierTerminationDate,
	ProdOptCovTerminationDate,
	CoverageCostChangeDate,
	PseudoSSN,
	eeElectionTypeID,
	eeEventID,
	EventDate,
	PCPName1,
	PCPName2,
	EstPCP1Patient,
	EstPCP2Patient,
	AssignmentDate,
	PayPeriodCostPre,
	PayPeriodCostPost,
	GoalAmount,
	MonthlyCostPre,
	MonthlyCostPost,
	MonthlyPremium,
	Volume,
	p.EmployerKey,
	Rate,
	RatePer,
	TaxFlag,
	BillingCode,
	ReasonID,
	ReasonText,
	PriorCoverageMonth,
	p.DataChangeDate,
	p.AuditLogonID,
	Credits,
	OriginalVolume,
	VolumeAge,
	getdate(),
	-2,
	eeApprovalFlagID,
	PendingFlag,
	SaveOrder
from 	persons p ,apppersoncoverage pc
where 	pc.personsID = @intPersonsID 
and 	p.employersID = 68
and 	pc.productsID = 1245 
and 	p.personsID not in
		(
			select personsID 
			from apppersoncoverage 
			where productsID=1245
		) 

Update #AppPersonCoverage Set PersonsCoverageID=AppPersonRecordID

Print 'Temp Table Populated'

----------------------------------------------------------------------------------
declare @intMaxID int
exec stp_MaxPersonCoverageID_CYSave @intMaxID output

Print 'MaxID Complete'

declare @intMaxAppPersonRecordID int

select @intMaxAppPersonRecordID = max(AppPersonRecordID) + 1 From AppPersonCoverage
----------------------------------------------------------------------------------

insert into apppersoncoverage 
select 	
	@intMaxAppPersonRecordID + AppPersonRecordID,
	@intMaxID + personscoverageID,
	PersonsID,
	1245,
	5062,
	68,
	0,
	CoverageBeginDate,
	CoverageChangeDate,
	CoverageEndDate,
	TerminationAssignmentDate,
	ProductStartDate,
	CarrierStartDate,
	CarrierTerminationDate,
	ProdOptCovTerminationDate,
	CoverageCostChangeDate,
	PseudoSSN,
	12 ,
	1 ,
	getdate(),
	PCPName1,
	PCPName2,
	EstPCP1Patient,
	EstPCP2Patient,
	getdate() ,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	EmployerKey,
	eeApprovalFlagID,
	ApprovedBy	,
	ApprovalDate,
	NULL,
	NULL,
	NULL,
	NULL,
	0,
	0,
	PendingFlag,
	SaveOrder,
	TaxFlag,
	BillingCode,
	ReasonID,
	ReasonText,
	PriorCoverageMonth,
	getdate(),
	-2,
	NULL,
	NULL,
	Credits,
	OriginalVolume,
	VolumeAge
from 	#apppersoncoverage

Print 'Defaults Complete'

--Update Rate Information----------------------------------------------------------------
update 	a
set	a.GoalAmount=p.GoalAmount,
	a.MonthlyCostPost=p.MonthlyCostPost,
	a.MonthlyCostPre=p.MonthlyCostPre,
	a.MonthlyPremium=p.MonthlyPremium,
	a.PayPeriodCostPost=p.PayPeriodCostPost,
	a.PayPeriodCostPre=p.PayPeriodCostPre,
	a.Rate=p.Rate,
	a.RatePer=p.RatePer,
	a.Volume=p.Volume,
	a.AuditLogonID=-2
from apppersoncoverage a join perarates p on a.optionsID=p.optionsID

Print 'Rate Update Complete'
--End Update Rate Information------------------------------------------------------------

drop table #apppersoncoverage


/******************************************************************
		Enable all trigger on AppPersonCoverage
*******************************************************************/
ALTER TABLE AppPersonCoverage
	ENABLE TRIGGER 
        ALL
        
        
PRINT	'Inserted PersonInfoValue'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 22

		GOTO ERRORHANDLER
	END


/******************************************************************
		Disable all trigger on Logon
*******************************************************************/
ALTER TABLE V60_Campus_Inc.dbo.Logon 
	DISABLE TRIGGER 
        ALL
        
        
/******************************************************************
		Logon Table
*******************************************************************/
DECLARE @iMaxLogonID	int

create table #tmp2
      (
		[id_num] 			int 	IDENTITY(1, 1),
		[CampusPersonsID]	int,
      )


PRINT	'create table #tmp2'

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


PRINT	'INSERT	INTO #tmp2'

CREATE TABLE #Logon 
	(
		[CampusPersonsID]	int NOT NULL ,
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


PRINT	'CREATE TABLE #Logon'

select  @iMaxLogonID  = max(LogonID) + 1 
from 	V60_Campus_Inc.dbo.Logon


PRINT	'select  @iMaxLogonID'

INSERT	INTO #Logon
		(
		[CampusPersonsID],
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
		P.[CampusPersonsID],
		t.[id_num] + @iMaxLogonID, 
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

PRINT	'Inserted #Logon'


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
		DataChangeDate,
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
		GETDATE(),
		-99
FROM	#Logon AS t

PRINT	'Insert 	into V60_Campus_Inc.dbo.Logon'


/******************************************************************
		Disable all trigger on Persons
*******************************************************************/
ALTER TABLE Persons 
	DISABLE TRIGGER 
        ALL
        
        
UPDATE	P
SET		[LogonID] = L.[LogonID]
FROM	Persons AS P
		INNER JOIN #Logon AS L	ON	L.[CampusPersonsID]	=	P.[PersonsID]
WHERE	P.[EmployersID] = @intEmployersID

PRINT	'UPDATE LogonID'


/******************************************************************
		Disable all trigger on Persons
*******************************************************************/
ALTER TABLE Persons 
	ENABLE TRIGGER 
        ALL
        
        
/******************************************************************
		Enable all trigger on Logon
*******************************************************************/
ALTER TABLE V60_Campus_Inc.dbo.Logon 
	ENABLE TRIGGER 
        ALL
        
        
DROP TABLE #tmp2
DROP TABLE #Logon


IF @@ERROR != 0 
	BEGIN
		SET @intError = 23

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	/*
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID
	*/
	SET	@varSPName = 'Update PERA Census Data'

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
			WHEN 20 THEN 'Error! There was a Problem Update APPPERSONCOVERAGE CampusPersonsID.'
			WHEN 21 THEN 'Error! There was a Problem Set up AppPersonRecordID,  CampusPersonsCoverageID.'
			WHEN 22 THEN 'Error! There was a Problem enable AppPersonCoverage trigger.'
			WHEN 23 THEN 'Error! There was a Problem Inserting Logon data.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

