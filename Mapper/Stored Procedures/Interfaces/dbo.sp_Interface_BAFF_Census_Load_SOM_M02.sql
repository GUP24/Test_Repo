CREATE PROCEDURE stage.sp_Interface_BAFF_Census_Load_SOM_M02	
	(
		@intEmployersID 	as int,
		@intJobsID 			as int
	)

AS

/******************************************************************
Purpose :   This store procedure is use to load a standard BAFF Census inbound data.

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		02/08/2006

History:	Thuy Bui		02/08/2006		Created from a copy of sp_Interface_BAFF_Census_Load_SOM
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int
DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int

DECLARE @varLSPrefix			varchar(255)

DECLARE @varSQL					varchar(8000)

DECLARE	@dteMaxDate				smalldatetime

DECLARE	@varAllowTerms			varchar(255)

DECLARE	@vcDefaultNHClassDateToHireDate	varchar(255)

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	SET @intEmployersID = 	86		
	SET @intJobsID = 		836
*/

SET NOCOUNT ON

SELECT @varSPName = OBJECT_NAME(@@PROCID)




/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect @intEmployersID, @intJobsID, NULL, NULL, NULL, NULL


/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT
	

/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
									@intJobsID,
									@varLSPrefix,
									@intCampusEmployersID OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
EXEC sp_get_BAFF_Standard_Tables		@intEmployersID, 
										@intJobsID,
										@intLogLoadID,
										@varLSPrefix,
										@intNextYearMode,
										@intCampusEmployersID


EXEC sp_br_Delete_Duplicate_Pending_Coverage_Records		@intEmployersID, 
															@intJobsID


EXEC sp_br_Consolidate_PPC_And_PC_Tables_Inbound			@intEmployersID,
															@intJobsID


/*************************************************************************
		EmployersLocationName - default all to OFFICE OF THE GOVERNOR
*************************************************************************/
UPDATE	E
SET		[EmployersLocationName]		=	'0101'
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
		OrgField1ID, OrgField2ID
*************************************************************************/
UPDATE	E
SET		[OrgField1ID]	=	'AA',
		[OrgField2ID]	=	'S',
		[OrgDate1]		=	NULL,
		[OrgDate2]		=	NULL
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
		SSN
*************************************************************************/
UPDATE	E
SET		[SSN]	=	RIGHT('000000000' + [SSN], 9)
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([SSN]) < 9


UPDATE	E
SET		[SSN]	=	LEFT([SSN], 3) + '-' + SUBSTRING([SSN], 4, 2) + '-' + RIGHT([SSN], 4)
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([SSN]) = 9


UPDATE	E
SET		[SSN]	=	RIGHT('000000000' + [SSN], 9)
FROM	ArchiveBAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([SSN]) < 9


UPDATE	E
SET		[SSN]	=	LEFT([SSN], 3) + '-' + SUBSTRING([SSN], 4, 2) + '-' + RIGHT([SSN], 4)
FROM	ArchiveBAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([SSN]) = 9


UPDATE	E
SET		[SSN]	=	RIGHT('000000000' + [SSN], 9)
FROM	BAFFInEmployeeCoverage AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([SSN]) < 9


UPDATE	E
SET		[SSN]	=	LEFT([SSN], 3) + '-' + SUBSTRING([SSN], 4, 2) + '-' + RIGHT([SSN], 4)
FROM	BAFFInEmployeeCoverage AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([SSN]) = 9


UPDATE	E
SET		[SSN]	=	RIGHT('000000000' + [SSN], 9)
FROM	ArchiveBAFFInEmployeeCoverage AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([SSN]) < 9


UPDATE	E
SET		[SSN]	=	LEFT([SSN], 3) + '-' + SUBSTRING([SSN], 4, 2) + '-' + RIGHT([SSN], 4)
FROM	ArchiveBAFFInEmployeeCoverage AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([SSN]) = 9


UPDATE	E
SET		[SSN]	=	RIGHT('000000000' + [SSN], 9)
FROM	BAFFInPendingEmployeeCoverage AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([SSN]) < 9


UPDATE	E
SET		[SSN]	=	LEFT([SSN], 3) + '-' + SUBSTRING([SSN], 4, 2) + '-' + RIGHT([SSN], 4)
FROM	BAFFInPendingEmployeeCoverage AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([SSN]) = 9


UPDATE	E
SET		[SSN]	=	RIGHT('000000000' + [SSN], 9)
FROM	ArchiveBAFFInPendingEmployeeCoverage AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([SSN]) < 9


UPDATE	E
SET		[SSN]	=	LEFT([SSN], 3) + '-' + SUBSTRING([SSN], 4, 2) + '-' + RIGHT([SSN], 4)
FROM	ArchiveBAFFInPendingEmployeeCoverage AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([SSN]) = 9


UPDATE	E
SET		[SSN]	=	RIGHT('000000000' + [SSN], 9)
FROM	BAFFInDependents AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([SSN]) < 9


UPDATE	E
SET		[SSN]	=	LEFT([SSN], 3) + '-' + SUBSTRING([SSN], 4, 2) + '-' + RIGHT([SSN], 4)
FROM	BAFFInDependents AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([SSN]) = 9


UPDATE	E
SET		[SSN]	=	RIGHT('000000000' + [SSN], 9)
FROM	ArchiveBAFFInDependents AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([SSN]) < 9


UPDATE	E
SET		[SSN]	=	LEFT([SSN], 3) + '-' + SUBSTRING([SSN], 4, 2) + '-' + RIGHT([SSN], 4)
FROM	ArchiveBAFFInDependents AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([SSN]) = 9


UPDATE	E
SET		[EmployeeSSN]	=	RIGHT('000000000' + [EmployeeSSN], 9)
FROM	BAFFInDependents AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([EmployeeSSN]) < 9


UPDATE	E
SET		[EmployeeSSN]	=	LEFT([EmployeeSSN], 3) + '-' + SUBSTRING([EmployeeSSN], 4, 2) + '-' + RIGHT([EmployeeSSN], 4)
FROM	BAFFInDependents AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([EmployeeSSN]) = 9


UPDATE	E
SET		[EmployeeSSN]	=	RIGHT('000000000' + [EmployeeSSN], 9)
FROM	ArchiveBAFFInDependents AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([EmployeeSSN]) < 9


UPDATE	E
SET		[EmployeeSSN]	=	LEFT([EmployeeSSN], 3) + '-' + SUBSTRING([EmployeeSSN], 4, 2) + '-' + RIGHT([EmployeeSSN], 4)
FROM	ArchiveBAFFInDependents AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN([EmployeeSSN]) = 9


/*************************************************************************
		Sharon, per our conversation, Mapper will update all EM fields, 
		except for InfoField2, w/ data from Campus DB.
*************************************************************************/
DELETE	E
FROM	BAFFInEmployees AS E
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]	=	E.[mapJobsID]
										AND	PC.[SSN]		=	E.[SSN]
WHERE	E.[mapJobsID] = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- BAFFInEmployees --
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
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				'EM',                                                   -- [RecordType]
				'0101',                                        -- [EmployersLocationName]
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
				CASE
					WHEN LEN(P.[Zip]) = 10 THEN LEFT(P.[Zip], 5)
					ELSE P.[Zip]
				END,                                                       -- [Zip]
				CASE
					WHEN LEN(P.[Zip]) = 10 THEN RIGHT(P.[Zip], 4)
					ELSE NULL
				END,                                                       -- [ZipExt]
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
				P.[ClassDate],                                                    -- [ClassDate]
				P.[EmployerKey],                                                  -- [EmployerKey]
				'AA',                                                  -- [OrgField1ID]
				'S',                                                  -- [OrgField2ID]
				NULL,                                                  -- [OrgField3ID]
				NULL,                                                  -- [OrgField4ID]
				NULL,                                                  -- [OrgField5ID]
				NULL,                                                  -- [OrgField6ID]
				NULL,                                                  -- [OrgField7ID]
				NULL,                                                  -- [OrgField8ID]
				NULL,                                                  -- [OrgField9ID]
				Sal.[Salary1Value],                                                 -- [Salary1Value]
				Sal.[Salary2Value],                                                 -- [Salary2Value]
				Sal.[Salary3Value],                                                 -- [Salary3Value]
				ODV.[OrgDate1],                                                     -- [OrgDate1]
				ODV.[OrgDate2],                                                     -- [OrgDate2]
				ODV.[OrgDate3],                                                     -- [OrgDate3]
				ODV.[OrgDate4],                                                     -- [OrgDate4]
				ODV.[OrgDate5],                                                     -- [OrgDate5]
				AE.[COBRAFlag],                                                    -- [COBRAFlag]
				P.[County],                                                       -- [County]
				P.[Country],                                                      -- [Country]
				P.[HCEFlag],                  -- [HCEFlag]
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
				IV.[InfoField1],                                                   -- [InfoField1]
				AE.[InfoField2],                                                   -- [InfoField2]
				IV.[InfoField3],                                                   -- [InfoField3]
				IV.[InfoField4],                                                   -- [InfoField4]
				IV.[InfoField5],                                                   -- [InfoField5]
				IV.[InfoField6],                                                   -- [InfoField6]
				IV.[InfoField7],                                                   -- [InfoField7]
				IV.[InfoField8],                                                   -- [InfoField8]
				P.[IVRPin],                                                       -- [IVRPin]
				P.[LocationChangeDate],                                           -- [LocationChangeDate]
				P.[LTDDate],                                                      -- [LTDDate]
				P.[LTDReturnDate],                                                -- [LTDReturnDate]
				P.[OverrideEligibilityFlag],                                      -- [OverrideEligibilityFlag]
				P.[OverrideZip],                                                  -- [OverrideZip]
				P.[OverrideState],                                                -- [OverrideState]
				P.[DataChangeDate],                                               -- [DataChangeDate]
				AE.[InitialUserName],                                              -- [InitialUserName]
				AE.[InitialPassword],                                              -- [InitialPassword]
				P.[NameSuffix],                                                   -- [NameSuffix]
				P.[BirthState],                                                   -- [BirthState]
				P.[Department],                                                   -- [Department]
				P.[OccupationCode],                                               -- [OccupationCode]
				P.[HoursWorkedPerWeek],                                           -- [HoursWorkedPerWeek]
				P.[PayCheckFreq],                                                 -- [PayCheckFreq]
				Sal.[Salary4Value],                                                 -- [Salary4Value]
				Sal.[Salary5Value],                                                 -- [Salary5Value]
				Sal.[Salary6Value],                                                 -- [Salary6Value]
				Sal.[Salary7Value],                                                 -- [Salary7Value]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	PersonsCampus AS P 
				INNER JOIN ArchiveBAFFInEmployees AS AE		ON	AE.[mapJobsID]				=	P.[mapJobsID]
															AND	AE.[SSN]					=	P.[SSN]
				INNER JOIN camEmployersLocation AS EL		ON	EL.[EmployersID]			=	P.[EmployersID]
															AND	EL.[EmployersLocationID]	=	P.[EmployersLocationID]
				LEFT JOIN PersonSalaryValueCampus AS Sal	ON	Sal.[mapJobsID]				=	P.[mapJobsID]
															AND	Sal.[EmployersID]			=	P.[EmployersID]
															AND	Sal.[PersonsID]				=	P.[PersonsID]
				LEFT JOIN PersonOrgDateValueCampus AS ODV	ON	ODV.[mapJobsID]				=	P.[mapJobsID]
															AND	ODV.[EmployersID]			=	P.[EmployersID]
															AND	ODV.[PersonsID]				=	P.[PersonsID]
				LEFT JOIN PersonInfoValueCampus AS IV		ON	IV.[mapJobsID]				=	P.[mapJobsID]
															AND	IV.[EmployersID]			=	P.[EmployersID]
															AND	IV.[PersonsID]				=	P.[PersonsID]
		WHERE	P.[mapJobsID] = @intJobsID
		)


/*************************************************************************
CONVERSION	
*************************************************************************/
--	EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'BAFFInEmployees', 			'EmployersLocationName'
--	EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'DataInBAFFPremiumPayment', 	'EmployersLocationName'


EXEC sp_conversion_BAFF						@intEmployersID, @intJobsID, @intLogLoadID


/*************************************************************************
		Default new hire ClassDate to HireDate
*************************************************************************/
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DefaultNHClassDateToHireDate', @vcDefaultNHClassDateToHireDate OUTPUT

IF 	ISNULL(@vcDefaultNHClassDateToHireDate, '0') = '1'
	BEGIN
		--	New Hire
		UPDATE	E
		SET		[ClassDate] = E.[HireDate]
		FROM	BAFFInEmployees AS E
				LEFT JOIN PersonsCampus AS P 	ON	P.[mapJobsID]	=	E.[mapJobsID]
												AND	P.[SSN]			=	E.[SSN]
		WHERE	E.[mapJobsID] = @intJobsID
		AND		P.[SSN] IS Null


		-- 	Rehire
		UPDATE	E
		SET		[ClassDate] = E.[HireDate]
		FROM	BAFFInEmployees AS E
				INNER JOIN PersonsCampus AS P 	ON	P.[mapJobsID]	=	E.[mapJobsID]
												AND	P.[SSN]			=	E.[SSN]
												AND	P.[eePersonStatusID]	!=	14
												AND	E.[PersonStatusID]		=	'14'
		WHERE	E.[mapJobsID] = @intJobsID
	END
	

/*************************************************************************
EDIT CHECKS
*************************************************************************/
--2/25/2003 -CCR - Paramatarized the Exclusion of Terms
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'AllowTermsToBeLoaded',  	@varAllowTerms OUTPUT
IF		(@varAllowTerms IS NULL OR @varAllowTerms = '0')
		EXEC	sp_ec_TermStatusOnCensus	@intEmployersID, @intJobsID


EXEC sp_EditCheck_BAFF					@intEmployersID, @intJobsID
EXEC sp_ec_SOM_M02						@intEmployersID, @intJobsID

EXEC [dbo].[sp_ec_DC_WO_EC]				@intJobsId 			=	@intJobsID,
										@varErrorType 		= 	Null,
										@intInternalReview 	= 	Null,
										@intExternalReview 	= 	Null,
										@intPrintSQLOnly 	= 	0


/*************************************************************************
BUSINESS RULES
*************************************************************************/
SET @dteMaxDate = GETDATE()

EXEC sp_ec_CoverageLevelCheck				@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate
EXEC sp_ec_ValidCoverageLevelCheck			@intEmployersID, @intJobsID
EXEC sp_ec_ZeroCoverageLevelCheck			@intEmployersID, @intJobsID


-- Clean out the table first
-- TRUNCATE TABLE DataOrphanRecord
DELETE
FROM	DataOrphanRecord
WHERE	[mapJobsID] = @intJobsID


EXEC sp_ec_DC_no_DP							@intEmployersID, @intJobsID, 'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID'
EXEC sp_ec_DC_no_EC							@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'ProductsID', 'OptionsID', 'SSN', 'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID', 'ProductsID', 'OptionsID', 'EmployeeSSN'
EXEC sp_ec_DP_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 'BAFFInDependents', 'SSN', 'EmployeeSSN'
EXEC sp_ec_EC_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 'BAFFInEmployeeCoverage', 'SSN'

EXEC sp_br_TaxFlag 							@intEmployersID, @intJobsID

-- Update CoverageLevelsID field with '0' if it is null
-- EXEC sp_br_SetFieldValueToDefaultValue 		@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'CoverageLevelsID', '0'

-- Update CoverageLevelsID field with '0' if it is null
-- EXEC sp_br_SetFieldValueToDefaultValue 		@intEmployersID, @intJobsID, 'BAFFInPendingEmployeeCoverage', 'CoverageLevelsID', '0'


/*************************************************************************
POPULATE MAPPER TABLES
*************************************************************************/
exec sp_populate_Persons 					@intEmployersID, @intJobsID
exec sp_populate_PersonCoverage				@intEmployersID, @intJobsID
exec sp_populate_PendingPersonCoverage		@intEmployersID, @intJobsID
exec sp_populate_Dependents 				@intEmployersID, @intJobsID
exec sp_populate_DependentCoverage 			@intEmployersID, @intJobsID
exec sp_populate_BeneficiaryPercentage		@intEmployersID, @intJobsID
exec sp_populate_PremiumPayment				@intEmployersID, @intJobsID
exec sp_populate_EOI						@intEmployersID, @intJobsID


EXEC sp_update_MapperData					@intEmployersID, @intJobsID


/*************************************************************************
UPDATE ERROR TABLE NAME
*************************************************************************/
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
	

/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error getting mapJob Pref Information'
			WHEN 3 THEN 'Error getting the Log Log ID'
			WHEN 4 THEN 'Error Deleting the Error Table'
			WHEN 5 THEN 'Error getting the Linked Server Information'
			WHEN 6 THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 11 THEN 'Error updating the Trailer Record'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
