CREATE PROCEDURE stage.sp_Interface_Brevard_C07_UniPsych
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do the interface for CUTX P01 Payroll

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				11/12/2003

History:	Thuy Bui				11/12/2003	Created
			
			Thuy Bui				01/16/2004	Modified
												Version 2004.1
												Added Dependent record for 
													product 1 
													option 1, 2, 3, 4 (non opt out)
			
			Thuy Bui				02/10/2006	Take out product 1, option 10
			
			Thuy Bui				03/08/2006	Missing dependents record
			
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 43
SET		@intJobsID 		= 445

exec 	dbo.sp_Interface_Brevard_C07_UniPsych 	@intEmployersID, 
												@intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

DECLARE	@varTableName			varchar(100)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 43
	SET 	@intJobsID 			= 445
*/

SET NOCOUNT ON

SET	@varTableName = 'DataOutBrevardC07Unipsych'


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
EXEC @intLogLoadID = sp_LogLoad_NoSelect	@intEmployersID, 
											@intJobsID, 
											NULL, 
											NULL, 
											NULL, 
											NULL
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLEAR MAP ERROR'S TABLE
This will delete the Data Out Tables, and the mapError's Table
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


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
exec sp_get_BAFF_Standard_Tables	@intEmployersID, 
									@intJobsID,
									@intLogLoadID,
									@varLSPrefix,
									@intNextYearMode,
									@intCampusEmployersID,
									0	--Include Pending Records from the App Table


--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutBrevardC07Unipsych --
************************************************************/
INSERT	INTO DataOutBrevardC07Unipsych(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[CardHolderSSN],
		[CardHolderLastName],
		[CardHolderFirstName],
		[CardHolderMI],
		[CardHolderDOB],
		[MemberSSN],
		[MemberLastName],
		[MemberFirstName],
		[MemberMI],
		[CardHolderAddress1],
		[CardHolderAddress2],
		[CardHolderCity],
		[CardHolderState],
		[CardHolderZip],
		[MemberDOB],
		[RelationshipCode],
		[MemberSex],
		[CardHolderEffectiveDate],
		[CardHolderEndDate],
		[CardHolderPlan],
		[CardHolderStatus],
		[HomePhone],
		[CardHolderDateHired],
		[CardHolderDepartment],
		[SpouseSSN],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                                -- [mapEmployersID]
				@intJobsID,                                                     -- [mapJobsID]
				@intLogLoadID,                                              	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                           		-- [SubscriberMapperID]
				0,                                               				-- [IsSubscriber]
				P.[MapperID],                                            		-- [PersonsMapperID]
				D.[MapperID],                                         			-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				P.[SSN],                                              			-- [CardHolderSSN]
				P.[LastName],                                         			-- [CardHolderLastName]
				P.[FirstName],                                        			-- [CardHolderFirstName]
				P.[MiddleName],                                               	-- [CardHolderMI]
				P.[DateOfBirth],                                              	-- [CardHolderDOB]
				D.[SSN],                                                  		-- [MemberSSN]
				D.[LastName],                                             		-- [MemberLastName]
				D.[FirstName],                                            		-- [MemberFirstName]
				D.[MiddleName],                                                 -- [MemberMI]
				P.[Address],                                         			-- [CardHolderAddress1]
				P.[Address2],            			-- [CardHolderAddress2]
				P.[City],                                             			-- [CardHolderCity]
				P.[State],                                            			-- [CardHolderState]
				P.[Zip],                                              			-- [CardHolderZip]
				D.[DateOfBirth],                                                  -- [MemberDOB]
				[RelationshipCode] = 
					CASE
						WHEN D.[eeDependentRelationID] = 2 THEN 'Spouse'
						ELSE 'Dependent'
					END,                                           				-- [RelationshipCode]
				D.[eeGenderID],                                                 -- [MemberSex]
				PC.[CoverageBeginDate],                                    		-- [CardHolderEffectiveDate]
				PC.[CoverageEndDate],                                          	-- [CardHolderEndDate]
				Null,                                             				-- [CardHolderPlan]
				Null,                                           				-- [CardHolderStatus]
				P.[HomePhone],                                                  -- [HomePhone]
				P.[HireDate],                                        			-- [CardHolderDateHired]
				EL.[Name],                                       				-- [CardHolderDepartment]
				[SpouseSSN] = 
					CASE
						WHEN D.[eeDependentRelationID] = 2 THEN D.[SSN]
						ELSE Null
					END,                                                  		-- [SpouseSSN]
				PROD.[EmployerKey],                                             -- [ProductBAFFCode]
				OPT.[EmployerKey],                                              -- [OptionBAFFCode]
				PC.[eeCoverageLevelsID],                                      	-- [CoverageLevelBAFFCode]
				Null,                                      						-- [AdditionalInformation]
				PC.[ProductsID],                                           		-- [CampusProductsID]
				PC.[OptionsID],                                            		-- [CampusOptionsID]
				PC.[eeCoverageLevelsID],                                   		-- [CampuseeCoverageLevelsID]
				Null,                                               			-- [ProcessOrder]
				1,                                              				-- [IncludeInFile]
				1,                                                				-- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]

		FROM 	Persons50 AS P
				INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
														AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
														AND EL.[LocationFlag] 			= 	0
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														AND	PC.[EmployersID] 			= 	P.[EmployersID]
														AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
														AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
														AND	PROD.[EmployerKey]			=	'1'
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
														AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
														AND	OPT.[EmployerKey]			IN	('1', '2', '3', '4')
				INNER JOIN Dependents50 AS D			ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
														AND	D.[EmployersID] 			= 	P.[EmployersID]
														AND	D.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN DependentCoverage50 AS DC	ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
														AND	DC.[EmployersID] 			= 	D.[EmployersID]
														AND	DC.[DependentsID] 			= 	D.[DependentsID]
														AND	DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
		WHERE	P.[mapJobsID] = @intJobsID 
		)


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CardHolderDOB', 			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'MemberDOB', 				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CardHolderDateHired',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CardHolderEffectiveDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CardHolderEndDate',		101


EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'CardHolderDOB', 			'/', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'MemberDOB', 				'/', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'CardHolderDateHired', 		'/', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'CardHolderEffectiveDate', 	'/', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'CardHolderEndDate', 		'/', ''


EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'CardHolderSSN', 		'-', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'MemberSSN', 			'-', ''


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
/*
IF @intTrackChanges = 1 
	exec sp_TrackChanges_Northside_C12_Humana_BasicLife	@intEmployersID, 
														@intJobsID, 
														@intTestMode, 
														@intLogLoadID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
*/


/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END

/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID

/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID
*/


--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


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
