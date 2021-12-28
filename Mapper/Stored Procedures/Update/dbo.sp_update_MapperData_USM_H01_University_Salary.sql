CREATE PROCEDURE stage.sp_update_MapperData_USM_H01_University_Salary
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)

AS

/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui			08/04/2006

History:	

Notes:		

Sample:

exec 	sp_update_MapperData_USM_H01_University_Salary 84, 925
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET @intEmployersID 		= 84
	SET @intJobsID 				= 925
*/


DECLARE @iRuleID				int

DECLARE @vcTableName 			varchar(255)
DECLARE @vcFieldName 			varchar(255)

DECLARE @intLogLoadID				int


SELECT	@intLogLoadID = [mapFileLoadLogID]
FROM	DataInUSMH01UniversitySalary
WHERE	[mapJobsID] = @intJobsID


EXEC sp_dt_Out_MapperCampusToMapper55	@intEmployersID,
										@intJobsID,
										@intPersons 						= 1,
										@intPersonCoverage 					= 0,
										@intDependents 						= 0,
										@intDependentCoverage 				= 0,
										@intBeneficiaryCoveragePercents 	= 0,
										@intPendingPersonCoverage 			= 0,
										@intPersonDependentCobraCoverage	= 0

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 11
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'sp_update_MapperData_USM_H01_University_Salary', 'sp_dt_Out_MapperCampusToMapper55'


UPDATE tn SET [ChangeFlag] = 'P' FROM Persons50 AS tn WHERE [mapJobsID] = @intJobsID


UPDATE 	tn 
SET 	[CampusPersonsID] = tn.[PersonsID]
FROM 	Persons50 AS tn 
WHERE 	[mapJobsID] = @intJobsID
AND		[CampusPersonsID] IS NULL


UPDATE tn SET [ChangeFlag] = 'P' FROM PersonCOBCoverage50 AS tn WHERE [mapJobsID] = @intJobsID
UPDATE tn SET [ChangeFlag] = 'P' FROM PersonInfoValue50 AS tn WHERE [mapJobsID] = @intJobsID
UPDATE tn SET [ChangeFlag] = 'P' FROM PersonOrgDateValue50 AS tn WHERE [mapJobsID] = @intJobsID
UPDATE tn SET [ChangeFlag] = 'P' FROM PersonOrgValue50 AS tn WHERE [mapJobsID] = @intJobsID
UPDATE tn SET [ChangeFlag] = 'P' FROM PersonSalaryIllustration50 AS tn WHERE [mapJobsID] = @intJobsID
--	UPDATE tn SET [ChangeFlag] = 'P' FROM PersonSalaryValue50 WHERE [mapJobsID] = @intJobsID
UPDATE tn SET [ChangeFlag] = 'P' FROM PersonAdditionalInfo50 AS tn WHERE [mapJobsID] = @intJobsID
UPDATE tn SET [ChangeFlag] = 'P' FROM NextYearSalaries50 AS tn WHERE [mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 12
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'sp_update_MapperData_USM_H01_University_Salary', 'update ChangeFlag'


UPDATE	DI
SET		[SSN] = RIGHT(REPLICATE ( '0' , 9 ) + DI.[SSN], 9)
FROM	DataInUSMH01UniversitySalary AS DI
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM(DI.[SSN]))) < 9


IF @@ERROR != 0 
	BEGIN
		SET @intError = 9

		GOTO ERRORHANDLER
	END


UPDATE	DI
SET		[SSN] = LEFT(DI.[SSN], 3) + '-' + SUBSTRING(DI.[SSN], 4, 2) + '-' + RIGHT(DI.[SSN], 4)
FROM	DataInUSMH01UniversitySalary AS DI
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM(DI.[SSN]))) = 9

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END


--	Purge the data for the load
DELETE
FROM	BAFFInEmployees
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/************************************************************
		Insert the Data into BAFFInEmployees
************************************************************/
INSERT	INTO BAFFInEmployees
		(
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
		SELECT 	--	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				'EM',                                                   -- [RecordType]
				P.[EmployersLocationID],                                        -- [EmployersLocationName]
				P.[eeSalutationID],                                                 -- [SalutationID]
				P.[FirstName],                                                    -- [FirstName]
				P.[MiddleName],                                                   -- [MiddleName]
				P.[LastName],                                                     -- [LastName]
				P.[eeGenderID],                                                     -- [GenderID]
				P.[SSN],                                                          -- [SSN]
				P.[DateOfBirth],                                                  -- [DateOfBirth]
				P.[eeMaritalStatusID],                                              -- [MaritalStatusID]
				P.[Title],                                                        -- [Title]
				P.[Address],                                                      -- [Address]
				P.[Address2],                                                     -- [Address2]
				P.[City],                                                         -- [City]
				P.[State],                                                        -- [State]
				P.[Zip],                                                          -- [Zip]
				P.[Zip],                                                       -- [ZipExt]
				P.[HomePhone],                                                    -- [HomePhone]
				P.[WorkPhone],                                                    -- [WorkPhone]
				P.[CellularPhone],                                                -- [CellularPhone]
				P.[Fax],                                                -- [Fax]
				P.[Email],                                                        -- [Email]
				P.[eeClassID],                                                      -- [ClassID]
				P.[eePersonStatusID],                                               -- [PersonStatusID]
				P.[PayCycleID],                                                   -- [PayCycleID]
				P.[HireDate],                                                     -- [HireDate]
				P.[AdjustedHireDate],                                             -- [AdjustedHireDate]
				P.[TerminationDate],                                              -- [TerminationDate]
				P.[RetirementDate],                                               -- [RetirementDate]
				P.[LeaveofAbsenceDate],                                           -- [LeaveofAbsenceDate]
				P.[DeathDate],                                                    -- [DeathDate]
				P.[ClassDate],                                                    -- [ClassDate]
				P.[EmployerKey],                                                  -- [EmployerKey]
				NULL,                                                  -- [OrgField1ID]
				NULL,                                                  -- [OrgField2ID]
				NULL,                                                  -- [OrgField3ID]
				NULL,                                                  -- [OrgField4ID]
				NULL,                                                  -- [OrgField5ID]
				NULL,                                                  -- [OrgField6ID]
				NULL,                                                  -- [OrgField7ID]
				NULL,                                                  -- [OrgField8ID]
				NULL,                                                  -- [OrgField9ID]
				NULL,                                                 -- [Salary1Value]
				NULL,                                                 -- [Salary2Value]
				NULL,                                                 -- [Salary3Value]
				NULL,                                                     -- [OrgDate1]
				NULL,                                                     -- [OrgDate2]
				NULL,                                                     -- [OrgDate3]
				NULL,                                                     -- [OrgDate4]
				NULL,                                                     -- [OrgDate5]
				NULL,                                                    -- [COBRAFlag]
				P.[County],                                                       -- [County]
				P.[Country],                                                      -- [Country]
				P.[HCEFlag],                                                      -- [HCEFlag]
				P.[TerminationReason],                                            -- [TerminationReason]
				P.[HandicapStatus],                                               -- [HandicapStatus]
				P.[AddressChangeDate],                                            -- [AddressChangeDate]
				P.[LeaveOfAbsenceReason],                                         -- [LeaveOfAbsenceReason]
				P.[LeaveOfAbsenceReturnDate],                                     -- [LeaveOfAbsenceReturnDate]
				P.[MedicareABeginDate],                                           -- [MedicareABeginDate]
				P.[MedicareAEndDate],                                             -- [MedicareAEndDate]
				P.[MedicareBBeginDate],                                           -- [MedicareBBeginDate]
				P.[MedicareBEndDate],                                             -- [MedicareBEndDate]
				P.[MedicareNumber],                                               -- [MedicareNumber]
				P.[MedicareReason],                                               -- [MedicareReason]
				NULL,                                                   -- [InfoField1]
				NULL,                                                   -- [InfoField2]
				NULL,        -- [InfoField3]
				NULL,                                                   -- [InfoField4]
				NULL,                                                   -- [InfoField5]
				NULL,                                                   -- [InfoField6]
				NULL,                                                   -- [InfoField7]
				NULL,                                                   -- [InfoField8]
				P.[IVRPin],                                                       -- [IVRPin]
				P.[LocationChangeDate],                                           -- [LocationChangeDate]
				P.[LTDDate],                                                      -- [LTDDate]
				P.[LTDReturnDate],                                                -- [LTDReturnDate]
				P.[OverrideEligibilityFlag],                                      -- [OverrideEligibilityFlag]
				P.[OverrideZip],                                                  -- [OverrideZip]
				P.[OverrideState],                                                -- [OverrideState]
				P.[DataChangeDate],                                               -- [DataChangeDate]
				NULL,                                              -- [InitialUserName]
				NULL,                                              -- [InitialPassword]
				P.[NameSuffix],                                                   -- [NameSuffix]
				P.[BirthState],                                                   -- [BirthState]
				P.[Department],                                                   -- [Department]
				P.[OccupationCode],                                               -- [OccupationCode]
				P.[HoursWorkedPerWeek],                                           -- [HoursWorkedPerWeek]
				P.[PayCheckFreq],                                                 -- [PayCheckFreq]
				NULL,                                                 -- [Salary4Value]
				NULL,                                                 -- [Salary5Value]
				NULL,                                                 -- [Salary6Value]
				NULL,                                                 -- [Salary7Value]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	PersonsCampus P
				INNER JOIN DataInUSMH01UniversitySalary	AS DI	ON 	DI.[mapJobsID] 	= 	P.[mapJobsID]
																AND	DI.[SSN]		=	P.[SSN]
		WHERE	P.[mapJobsID] = @intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/************************************************************
		Insert the Data into BAFFInEmployees
************************************************************/
INSERT	INTO BAFFInEmployees
		(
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
		SELECT 	--	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				'EM',                                                   -- [RecordType]
				P.[EmployersLocationID],                                        -- [EmployersLocationName]
				P.[eeSalutationID],                                                 -- [SalutationID]
				DI.[ColumnF],                                                    -- [FirstName]
				P.[MiddleName],                                                   -- [MiddleName]
				DI.[ColumnF],                                                     -- [LastName]
				P.[eeGenderID],                                                     -- [GenderID]
				DI.[SSN],                                                          -- [SSN]
				P.[DateOfBirth],                                                  -- [DateOfBirth]
				P.[eeMaritalStatusID],                                              -- [MaritalStatusID]
				P.[Title],                                                        -- [Title]
				P.[Address],                                                      -- [Address]
				P.[Address2],                                                     -- [Address2]
				P.[City],                                                         -- [City]
				P.[State],                                                        -- [State]
				P.[Zip],                                                          -- [Zip]
				P.[Zip],                                                       -- [ZipExt]
				P.[HomePhone],                                                    -- [HomePhone]
				P.[WorkPhone],                                                    -- [WorkPhone]
				P.[CellularPhone],                                                -- [CellularPhone]
				P.[Fax],                                                          -- [Fax]
				P.[Email],                                                        -- [Email]
				P.[eeClassID],                                                      -- [ClassID]
				P.[eePersonStatusID],                                               -- [PersonStatusID]
				P.[PayCycleID],                                                   -- [PayCycleID]
				P.[HireDate],                                                     -- [HireDate]
				P.[AdjustedHireDate],                                             -- [AdjustedHireDate]
				P.[TerminationDate],                                              -- [TerminationDate]
				P.[RetirementDate],                                               -- [RetirementDate]
				P.[LeaveofAbsenceDate],                                           -- [LeaveofAbsenceDate]
				P.[DeathDate],                                                    -- [DeathDate]
				P.[ClassDate],                   -- [ClassDate]
				P.[EmployerKey],                                                  -- [EmployerKey]
				NULL,                                                  -- [OrgField1ID]
				NULL,                                                  -- [OrgField2ID]
				NULL,                                                  -- [OrgField3ID]
				NULL,                                                  -- [OrgField4ID]
				NULL,                                                  -- [OrgField5ID]
				NULL,                                                  -- [OrgField6ID]
				NULL,                                                  -- [OrgField7ID]
				NULL,                                                  -- [OrgField8ID]
				NULL,                                                  -- [OrgField9ID]
				NULL,                                                 -- [Salary1Value]
				NULL,                                                 -- [Salary2Value]
				NULL,                                                 -- [Salary3Value]
				NULL,                                                     -- [OrgDate1]
				NULL,                                                     -- [OrgDate2]
				NULL,                                                     -- [OrgDate3]
				NULL,                                                     -- [OrgDate4]
				NULL,                                                     -- [OrgDate5]
				NULL,                                                    -- [COBRAFlag]
				P.[County],                                                       -- [County]
				P.[Country],                                                      -- [Country]
				P.[HCEFlag],                                                      -- [HCEFlag]
				P.[TerminationReason],                                            -- [TerminationReason]
				P.[HandicapStatus],                                               -- [HandicapStatus]
				P.[AddressChangeDate],                                            -- [AddressChangeDate]
				P.[LeaveOfAbsenceReason],                                         -- [LeaveOfAbsenceReason]
				P.[LeaveOfAbsenceReturnDate],                                     -- [LeaveOfAbsenceReturnDate]
				P.[MedicareABeginDate],                                           -- [MedicareABeginDate]
				P.[MedicareAEndDate],                                             -- [MedicareAEndDate]
				P.[MedicareBBeginDate],                                           -- [MedicareBBeginDate]
				P.[MedicareBEndDate],                                             -- [MedicareBEndDate]
				P.[MedicareNumber],                                               -- [MedicareNumber]
				P.[MedicareReason],                                               -- [MedicareReason]
				NULL,                                                   -- [InfoField1]
				NULL,                                                   -- [InfoField2]
				NULL,                                                   -- [InfoField3]
				NULL,                                                   -- [InfoField4]
				NULL,                                                   -- [InfoField5]
				NULL,                                                   -- [InfoField6]
				NULL,                                                   -- [InfoField7]
				NULL,                                                   -- [InfoField8]
				P.[IVRPin],                                                       -- [IVRPin]
				P.[LocationChangeDate],                                           -- [LocationChangeDate]
				P.[LTDDate],                                                      -- [LTDDate]
				P.[LTDReturnDate],                                                -- [LTDReturnDate]
				P.[OverrideEligibilityFlag],                                      -- [OverrideEligibilityFlag]
				P.[OverrideZip],                                                  -- [OverrideZip]
				P.[OverrideState],                     -- [OverrideState]
				P.[DataChangeDate],                                               -- [DataChangeDate]
				NULL,                                              -- [InitialUserName]
				NULL,                                              -- [InitialPassword]
				P.[NameSuffix],                                                   -- [NameSuffix]
				P.[BirthState],                                                   -- [BirthState]
				P.[Department],                                                   -- [Department]
				P.[OccupationCode],                                               -- [OccupationCode]
				P.[HoursWorkedPerWeek],                                           -- [HoursWorkedPerWeek]
				P.[PayCheckFreq],                                                 -- [PayCheckFreq]
				NULL,                                                 -- [Salary4Value]
				NULL,                                                 -- [Salary5Value]
				NULL,                                                 -- [Salary6Value]
				NULL,                                                 -- [Salary7Value]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	DataInUSMH01UniversitySalary AS DI
				LEFT JOIN PersonsCampus	AS P	ON 	P.[mapJobsID] 	= 	DI.[mapJobsID]
												AND	P.[SSN]			=	DI.[SSN]
		WHERE	DI.[mapJobsID] = @intJobsID
		AND		P.[SSN] IS NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


DELETE
FROM	ArchiveBAFFInEmployees
WHERE	[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


INSERT	INTO ArchiveBAFFInEmployees
SELECT	*
FROM	BAFFInEmployees
WHERE	[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


/*
		'DataInUSMH01UniversitySalary'
*/
SET @vcTableName = 'DataInUSMH01UniversitySalary'

/*
-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FAST_FORWARD FOR 
	SELECT	DISTINCT
			a.FieldName, 
			d.mapRulesID
	FROM	mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	WHERE	d.mapJobsID IN (-1, @intJobsID)
	AND		b.TableName = @vcTableName
	AND		a.mapTablesID = b.mapTablesID
	AND		a.mapFieldFormatsID = d.mapFieldFormatsID
	ORDER BY	d.mapRulesID

-- Open Cursor --
OPEN  mapFieldFormats_Cursor

FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID

WHILE @@FETCH_STATUS = 0
	BEGIN
		-- Null Check
		IF @iRuleID = 2
			EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, @vcFieldName

		-- Numeric Check
		IF @iRuleID = 3
			EXEC sp_ec_isnumeric 			@intJobsID, @vcTableName, @vcFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century 		@intJobsID, @vcTableName, @vcFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck 			@intEmployersID, @intJobsID, @vcTableName, @vcFieldName

		FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID
	END

-- Close Cursor --
CLOSE  mapFieldFormats_Cursor
DEALLOCATE mapFieldFormats_Cursor
*/

EXEC sp_EditCheck_Rules 					@intEmployersID, @intJobsID, @intLogLoadID, @vcTableName

EXEC sp_ec_ssn 								@intJobsID, @vcTableName, 'SSN'
EXEC sp_ec_dup_ssn 							@intJobsID, @vcTableName, 'SSN'


/************************************************************
		Err records that are not on Campus
************************************************************/
EXEC	sp_ec_Employee_Not_in_Campus		@intJobsID, @vcTableName, 'SSN'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END


UPDATE	E
SET		[ErrorFlag] = DI.[ErrorFlag]
FROM 	DataInUSMH01UniversitySalary AS DI 
		INNER JOIN BAFFInEmployees AS E				ON	E.[mapJobsID]		=	DI.[mapJobsID] 
													AND	E.[SSN]				=	DI.[SSN]
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[ErrorFlag] IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END


--	Purge the data for the load
DELETE
FROM	PersonSalaryValue50
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END


/************************************************************
		Insert the Salary1 Data into PersonSalaryValue50
************************************************************/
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
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				DI.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				DI.[RecordID],                                                    -- [PersonsID]
				PC.[PersonsID],                                              -- [CampusPersonsID]
				PC.[EmployersID],                                                  -- [EmployersID]
				DI.[Salary],                                                 -- [Salary1Value]
				SalC.[Salary2Value],                                                 -- [Salary2Value]
				SalC.[Salary3Value],                                                 -- [Salary3Value]
				SalC.[Salary4Value],                                                 -- [Salary4Value]
				SalC.[Salary5Value],                                                 -- [Salary5Value]
				SalC.[Salary6Value],                                                 -- [Salary6Value]
				SalC.[Salary7Value],                                                 -- [Salary7Value]
				SalC.[EmployerKey],                                                  -- [EmployerKey]
				GETDATE(),                                               -- [DataChangeDate]
				-99,                                                 -- [AuditLogonID]
				CASE
					WHEN CAST(DI.[Salary] AS decimal(18, 2)) <= 0 THEN 'P'
					ELSE 'S'                                                   -- [ChangeFlag]
				END
		FROM 	DataInUSMH01UniversitySalary AS DI 
				INNER JOIN camEmployers AS E				ON	E.[EmployerKey]		=	CAST(DI.[mapEmployersID] AS varchar)
				INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]		=	DI.[mapJobsID]
															AND	PC.[EmployersID]	=	E.[EmployersID]
															AND	PC.[SSN]			=	DI.[SSN]
				LEFT JOIN PersonSalaryValueCampus AS SalC	ON	SalC.[mapJobsID]	=	PC.[mapJobsID]
															AND	SalC.[EmployersID]	=	PC.[EmployersID]
															AND	SalC.[PersonsID]	=	PC.[PersonsID]
		WHERE	DI.[mapJobsID] = @intJobsID
		AND		DI.[ErrorFlag] IS NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem deleting BAFFInEmployees.'
			WHEN 2 	THEN 'Error There was a Problem inserting data into BAFFInEmployees.'
			WHEN 3 	THEN 'Error There was a Problem deleting ArchiveBAFFInEmployees.'
			WHEN 4 	THEN 'Error There was a Problem inserting data into ArchhiveBAFFInEmployees.'
			WHEN 5 	THEN 'Error There was a Problem Err records that are not on Campus - DataInUSMH01UniversitySalary.'
			WHEN 6 	THEN 'Error There was a Problem Err records that are not on Campus - BAFFInEmployees.'
			WHEN 7 	THEN 'Error There was a Problem deleting PersonSalaryValue50.'
			WHEN 8 	THEN 'Error There was a Problem inserting data into PersonSalaryValue50.'
			WHEN 9 	THEN 'Error There was a Problem prefixing SSN field w/ zero.'
			WHEN 10	THEN 'Error There was a Problem inserting dashes into SSN field.'
			WHEN 11	THEN 'Error There was a Problem sp_dt_Out_MapperCampusToMapper55.'
			WHEN 12	THEN 'Error There was a Problem updating change flag.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
