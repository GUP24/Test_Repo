CREATE PROCEDURE stage.sp_Interface_Sprint_Demo_Load_H02	
	(
		@intEmployersID as int,
		@intJobsID 		as int
	)

AS

/******************************************************************
Purpose :   This store procedure is use to load a standard BAFF Demograpic changes inbound data

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		05/25/2006

History:	Thuy Bui		05/25/2006	Created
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
DECLARE	@varStaticErrorFileName	varchar(255)
DECLARE	@vcDefaultNHClassDateToHireDate	varchar(255)

DECLARE	@dteMaxDate				smalldatetime

DECLARE @varLogMsg				varchar(200)

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	
	SET @intEmployersID = 	42	
	SET @intJobsID = 		906
*/

SET NOCOUNT ON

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
exec sp_get_BAFF_CampusConfigTables		@intEmployersID, 
										@intJobsID,
										@varLSPrefix,
										@intCampusEmployersID OUTPUT

	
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


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information from CLIENT SPECIFIC TABLES to BAFF TABLES
*************************************************************************/
EXEC sp_br_DynamicMapping 		@intEmployersID, @intJobsID, @intLogLoadID, 1


SET @varLogMsg = 'sp_br_DynamicMapping'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		Customized CONVERSION
*************************************************************************/
--	SSN
UPDATE	DI
SET		[SSN]	=	LEFT(DI.[SSN], 3) + '-' + SUBSTRING(DI.[SSN], 4, 2) + '-' + RIGHT(DI.[SSN], 4)
FROM	BAFFInEmployees AS DI
WHERE	DI.[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM(DI.[SSN]))) = 9


--	Zip
UPDATE	DI
SET		[Zip]	=	LEFT(DI.[Zip], 5)
FROM	BAFFInEmployees AS DI
WHERE	DI.[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM(DI.[Zip]))) > 5


--	ZipExt
UPDATE	DI
SET		[ZipExt]	=	
			CASE
				WHEN LEN(LTRIM(RTRIM(DI.[ZipExt]))) >= 9 THEN RIGHT(DI.[ZipExt], 4)
				ELSE NULL
			END
FROM	BAFFInEmployees AS DI
WHERE	DI.[mapJobsID] = @intJobsID


--	HireDate
UPDATE	DI
SET		[HireDate]	=	CONVERT(varchar, PC.[HireDate], 101)
FROM	BAFFInEmployees AS DI
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]	=	DI.[mapJobsID]
										AND	PC.[SSN]		=	DI.[SSN]
WHERE	DI.[mapJobsID] = @intJobsID


--	ClassDate
UPDATE	DI
SET		[ClassDate]	=	
			CASE
				WHEN PC.[eeClassID]	!=	DI.[ClassID] THEN CONVERT(
																	varchar,
																	[dbo].[mapMaxDate] (
																						CAST(PC.[HireDate] AS datetime),
																						GETDATE()
																						),
																	101
																	)
				ELSE CONVERT(varchar, PC.[HireDate], 101)
			END
FROM	BAFFInEmployees AS DI
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]	=	DI.[mapJobsID]
										AND	PC.[SSN]		=	DI.[SSN]
WHERE	DI.[mapJobsID] = @intJobsID


--	AddressChangeDate
UPDATE	DI
SET		[AddressChangeDate]	=	
			CASE
				WHEN PC.[Zip]	!=	DI.[Zip] THEN CONVERT(
															varchar,
															[dbo].[mapMaxDate] (
																				CAST(PC.[HireDate] AS datetime),
																				GETDATE()
																				),
															101
															)
				ELSE CONVERT(varchar, PC.[AddressChangeDate], 101)
			END
FROM	BAFFInEmployees AS DI
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]	=	DI.[mapJobsID]
										AND	PC.[SSN]		=	DI.[SSN]
WHERE	DI.[mapJobsID] = @intJobsID


--	LocationChangeDate
UPDATE	DI
SET		[AddressChangeDate]	=	
			CASE
				WHEN PC.[EmployersLocationID]	!=	DI.[EmployersLocationName] THEN CONVERT(varchar, GETDATE(), 101)
				ELSE PC.[LocationChangeDate]
			END
FROM	BAFFInEmployees AS DI
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]	=	DI.[mapJobsID]
										AND	PC.[SSN]		=	DI.[SSN]
WHERE	DI.[mapJobsID] = @intJobsID


SET @varLogMsg = 'Customized Conversions'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

UPDATE	E
SET		[DateOfBirth]	=	LEFT(E.[DateOfBirth], 2) + '/' + SUBSTRING(E.[DateOfBirth], 3, 2) + '/' + RIGHT(E.[DateOfBirth], 4)
FROM	BAFFInEmployees AS E
WHERE	E.[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM(E.[DateOfBirth]))) = 8


UPDATE	E
SET		[HireDate]	=	LEFT(E.[HireDate], 2) + '/' + SUBSTRING(E.[HireDate], 3, 2) + '/' + RIGHT(E.[HireDate], 4)
FROM	BAFFInEmployees AS E
WHERE	E.[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM(E.[HireDate]))) = 8


UPDATE	E
SET		[AdjustedHireDate]	=	LEFT(E.[AdjustedHireDate], 2) + '/' + SUBSTRING(E.[AdjustedHireDate], 3, 2) + '/' + RIGHT(E.[AdjustedHireDate], 4)
FROM	BAFFInEmployees AS E
WHERE	E.[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM(E.[AdjustedHireDate]))) = 8


UPDATE	E
SET		[ClassDate]	=	LEFT(E.[ClassDate], 2) + '/' + SUBSTRING(E.[ClassDate], 3, 2) + '/' + RIGHT(E.[ClassDate], 4)
FROM	BAFFInEmployees AS E
WHERE	E.[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM(E.[ClassDate]))) = 8


UPDATE	E
SET		[AddressChangeDate]	=	LEFT(E.[AddressChangeDate], 2) + '/' + SUBSTRING(E.[AddressChangeDate], 3, 2) + '/' + RIGHT(E.[AddressChangeDate], 4)
FROM	BAFFInEmployees AS E
WHERE	E.[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM(E.[AddressChangeDate]))) = 8


UPDATE	E
SET		[LocationChangeDate]	=	LEFT(E.[LocationChangeDate], 2) + '/' + SUBSTRING(E.[LocationChangeDate], 3, 2) + '/' + RIGHT(E.[LocationChangeDate], 4)
FROM	BAFFInEmployees AS E
WHERE	E.[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM(E.[LocationChangeDate]))) = 8


SET @varLogMsg = 'sp_br_ChangeDateFormat'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

/*************************************************************************
Copy Data From BAFFIn Tables To Error Tables
*************************************************************************/
EXEC sp_copy_BAFFIn40_Tables 	@intEmployersID, @intJobsID


SET @varLogMsg = 'sp_copy_BAFFIn40_Tables'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'BAFFInEmployees', 			'EmployersLocationName'
EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'DataInBAFFPremiumPayment', 	'EmployersLocationName'


SET @varLogMsg = 'sp_ec_codecheck_EmployersLocationname_Prior_Conversion'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_conversion_BAFF					@intEmployersID, @intJobsID, @intLogLoadID

SET @varLogMsg = 'Conversions'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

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
	
SET @varLogMsg = 'New hire ClassDate to HireDate Logic'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

/*************************************************************************
EDIT CHECKS
*************************************************************************/
EXEC sp_EditCheck_BAFF						@intEmployersID, @intJobsID


SET @varLogMsg = 'Edit Check BAFF'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

/*************************************************************************
BUSINESS RULES
*************************************************************************/
SET @dteMaxDate = GETDATE()

EXEC sp_ec_CoverageLevelCheck				@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate
EXEC sp_ec_ValidCoverageLevelCheck			@intEmployersID, @intJobsID
EXEC sp_ec_ZeroCoverageLevelCheck			@intEmployersID, @intJobsID

-- Clean out the table first
--	TRUNCATE TABLE DataOrphanRecord
DELETE
FROM	DataOrphanRecord
WHERE	[mapJobsID] = @intJobsID
	
	
EXEC sp_ec_DC_no_DP							@intEmployersID, @intJobsID, 'BAFFInDependents', 		'BAFFInDependentCoverage', 'DependentsID'
EXEC sp_ec_DC_no_EC							@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 	'ProductsID', 				'OptionsID', 	'SSN', 			'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID', 'ProductsID', 'OptionsID', 'EmployeeSSN'
EXEC sp_ec_DP_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 		'BAFFInDependents', 		'SSN', 			'EmployeeSSN'
EXEC sp_ec_EC_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 		'BAFFInEmployeeCoverage', 	'SSN'

EXEC sp_br_TaxFlag 							@intEmployersID, @intJobsID


SET @varLogMsg = 'Business Rule Edit checks'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

/*************************************************************************
POPULATE MAPPER TABLES
*************************************************************************/
exec sp_populate_Persons 					@intEmployersID, @intJobsID
exec sp_populate_PersonCoverage				@intEmployersID, @intJobsID, 0
exec sp_populate_PendingPersonCoverage		@intEmployersID, @intJobsID, 0
exec sp_populate_Dependents 				@intEmployersID, @intJobsID, 0
exec sp_populate_DependentCoverage 			@intEmployersID, @intJobsID, 0
exec sp_populate_BeneficiaryPercentage		@intEmployersID, @intJobsID, 0
exec sp_populate_PremiumPayment				@intEmployersID, @intJobsID, 0
exec sp_populate_EOI						@intEmployersID, @intJobsID, 0


SET @varLogMsg = 'Populate Tables'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_update_MapperData					@intEmployersID, @intJobsID


SET @varLogMsg = 'sp_update_MapperData'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

/*************************************************************************
UPDATE ERROR TABLE NAME
*************************************************************************/
--Update ErrorTableName
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'StaticErrorFileName', @varStaticErrorFileName OUTPUT

IF 	ISNULL(@varStaticErrorFileName,0) != 1
	BEGIN
		UPDATE 	mapErrorReport
		SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
		WHERE 	mapJobsID = @intJobsID
	END	


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


/*************************************************************************
CLEAN UP MAPLOGCHANGES TABLE
*************************************************************************/
EXEC sp_del_mapLogChanges	@intEmployersID, @intJobsID


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
