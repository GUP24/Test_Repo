CREATE PROCEDURE stage.sp_JobLogic_BAFF_Census_Load_SDCC_M01	
	(
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)

AS

/******************************************************************
Purpose :	This Proc will perform standard Inbound Interface logic for BAFF Census files to Campus

Inputs  :   EmployersID
			JobID
			TestMode
			NextYearMode
			TrackChanges
			AuditMode
			mapFileLoadLogID
		
Returns :   None

Authors	:	Hung Bui			06/04/2002

History:	Hung Bui			06/04/2002		Created		
			Hung Bui			06/24/2002		Modified	Added code to pull data Campus for
															Gender, MaritalStatus, and Salutation
			Hung Bui			07/22/2002		Modified
												Change code to not loading Terminated people
			Hung Bui			09/17/2002		Modified
												Added code for TaxFlag
			Chris Richards		02/25/2003		Added Param and ec sp for Term Status
			
			R.Collins			08/24/2005		Removed TRUNC. and replaced with DELETE FROM
			
			Richard W Collins	05/31/2006		Converted to DP.NET
			
			Gopala				06/28/2006		Removed sp_ec_CoverageLevelCheck 
												TD# 1276
				
			Thuy Bui			07/20/2006		TD #1276
												Remove duplicate EC records
												
			Richard W Collins	12/10/2008		TD #9629 (Campus) 
												Modified old Census interface to reload RT from Production
												OrgField9 logic
Notes:		

Sample:

	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	

	SET 	@intEmployersID 	= 92
	SET 	@intJobsID 			= 907
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1

exec sp_JobLogic_BAFF_Census_Load_SDCC_M01	@intEmployersID, @intJobsID, @intTestMode, @intNextYearMode, 
											@intTrackChanges, @intAuditMode, @intLogLoadID
*******************************************************************/
DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@varAllowTerms			varchar(255)
DECLARE	@vcDefaultNHClassDateToHireDate	varchar(255)

DECLARE	@dteMaxDate				smalldatetime

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

/*
	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	
	SET 	@intEmployersID 	= 92
	SET 	@intJobsID 			= 907
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_BAFF_Census_Load_SDCC_M01'


/*************************************************************************
		Mark duplicated EC records as error
*************************************************************************/
UPDATE	ECD
SET		[ErrorFlag] = 1
FROM	BAFFInEmployeeCoverage AS ECD
		INNER JOIN BAFFInEmployeeCoverage AS ECM	ON	ECM.[mapJobsID]		= 	ECD.[mapJobsID]
													AND	ECM.[SSN]			=	ECD.[SSN]
													AND	ECM.[ProductsID]	=	ECD.[ProductsID]
													AND	ECM.[OptionsID]		=	ECD.[OptionsID]
													AND	ECM.[EmployerKey]	IN	('25002', '25003', '25004', '25005', '25006', '25007')
WHERE	ECD.[mapJobsID] = @intJobsID
AND		ECD.[ProductsID] = '48'
AND		ECD.[OptionsID] = '1'
AND		ECD.[EmployerKey] = '25001'


UPDATE	ECD
SET		[ErrorFlag] = 2
FROM	BAFFInEmployeeCoverage AS ECD
		INNER JOIN BAFFInEmployeeCoverage AS ECM	ON	ECM.[mapJobsID]		= 	ECD.[mapJobsID]
													AND	ECM.[SSN]			=	ECD.[SSN]
													AND	ECM.[ProductsID]	=	ECD.[ProductsID]
													AND	ECM.[OptionsID]		=	ECD.[OptionsID]
													AND	ECM.[EmployerKey]	IN	('22005', '22006', '22015', '22016', '22025', '22026', '22035', '22036')
WHERE	ECD.[mapJobsID] = @intJobsID
AND		ECD.[ProductsID] = '1'
AND		ECD.[OptionsID] = '1'
AND		ECD.[EmployerKey] IN ('22007', '22017', '22027', '22037')


UPDATE	ECD
SET		[ErrorFlag] = 3
FROM	BAFFInEmployeeCoverage AS ECD
		INNER JOIN BAFFInEmployeeCoverage AS ECM	ON	ECM.[mapJobsID]		= 	ECD.[mapJobsID]
													AND	ECM.[SSN]			=	ECD.[SSN]
													AND	ECM.[ProductsID]	=	ECD.[ProductsID]
													AND	ECM.[OptionsID]		=	ECD.[OptionsID]
													AND	ECM.[EmployerKey]	IN	('22001', '22002', '22011', '22012', '22021', '22022', '22031', '22032')
WHERE	ECD.[mapJobsID] = @intJobsID
AND		ECD.[ProductsID] = '1'
AND		ECD.[OptionsID] = '2'
AND		ECD.[EmployerKey] IN ('22003', '22013', '22023', '22033')


UPDATE	ECD
SET		[ErrorFlag] = 4
FROM	BAFFInEmployeeCoverage AS ECD
		INNER JOIN BAFFInEmployeeCoverage AS ECM	ON	ECM.[mapJobsID]		= 	ECD.[mapJobsID]
													AND	ECM.[SSN]			=	ECD.[SSN]
													AND	ECM.[ProductsID]	=	ECD.[ProductsID]
													AND	ECM.[OptionsID]		=	ECD.[OptionsID]
													AND	ECM.[EmployerKey]	IN	('21001', '21002', '21011', '21012', '21021', '21022', '21031', '21032')
WHERE	ECD.[mapJobsID] = @intJobsID
AND		ECD.[ProductsID] = '1'
AND		ECD.[OptionsID] = '3'
AND		ECD.[EmployerKey] IN ('21003', '21013', '21023', '21033')


UPDATE	ECD
SET		[ErrorFlag] = 5
FROM	BAFFInEmployeeCoverage AS ECD
		INNER JOIN BAFFInEmployeeCoverage AS ECM	ON	ECM.[mapJobsID]		= 	ECD.[mapJobsID]
													AND	ECM.[SSN]			=	ECD.[SSN]
													AND	ECM.[ProductsID]	=	ECD.[ProductsID]
													AND	ECM.[OptionsID]		=	ECD.[OptionsID]
													AND	ECM.[EmployerKey]	IN	('21041', '21042', '21051', '21052')
WHERE	ECD.[mapJobsID] = @intJobsID
AND		ECD.[ProductsID] = '1'
AND		ECD.[OptionsID] = '4'
AND		ECD.[EmployerKey] IN ('21043', '21053')


UPDATE	ECD
SET		[ErrorFlag] = 6
FROM	BAFFInEmployeeCoverage AS ECD
		INNER JOIN BAFFInEmployeeCoverage AS ECM	ON	ECM.[mapJobsID]		= 	ECD.[mapJobsID]
													AND	ECM.[SSN]			=	ECD.[SSN]
													AND	ECM.[ProductsID]	=	ECD.[ProductsID]
													AND	ECM.[OptionsID]		=	ECD.[OptionsID]
													AND	ECM.[EmployerKey]	IN	('22045', '22046', '22055', '22056')
WHERE	ECD.[mapJobsID] = @intJobsID
AND		ECD.[ProductsID] = '1'
AND		ECD.[OptionsID] = '5'
AND		ECD.[EmployerKey] IN ('22047', '22057')


UPDATE	ECD
SET		[ErrorFlag] = 7
FROM	BAFFInEmployeeCoverage AS ECD
		INNER JOIN BAFFInEmployeeCoverage AS ECM	ON	ECM.[mapJobsID]		= 	ECD.[mapJobsID]
													AND	ECM.[SSN]			=	ECD.[SSN]
													AND	ECM.[ProductsID]	=	ECD.[ProductsID]
													AND	ECM.[OptionsID]		=	ECD.[OptionsID]
													AND	ECM.[EmployerKey]	IN	('22041', '22042', '22051', '22052')
WHERE	ECD.[mapJobsID] = @intJobsID
AND		ECD.[ProductsID] = '1'
AND		ECD.[OptionsID] = '7'
AND		ECD.[EmployerKey] IN ('22043', '22053')


UPDATE	ECD
SET		[ErrorFlag] = 8
FROM	BAFFInEmployeeCoverage AS ECD
		INNER JOIN BAFFInEmployeeCoverage AS ECM	ON	ECM.[mapJobsID]		= 	ECD.[mapJobsID]
													AND	ECM.[SSN]			=	ECD.[SSN]
													AND	ECM.[ProductsID]	=	ECD.[ProductsID]
													AND	ECM.[OptionsID]		=	ECD.[OptionsID]
													AND	ECM.[EmployerKey]	IN	('28021', '28022', '28023', '28024')
WHERE	ECD.[mapJobsID] = @intJobsID
AND		ECD.[ProductsID] = '2'
AND		ECD.[OptionsID] = '3'
AND		ECD.[EmployerKey] = '28020'


UPDATE	ECD
SET		[ErrorFlag] = 9
FROM	BAFFInEmployeeCoverage AS ECD
		INNER JOIN BAFFInEmployeeCoverage AS ECM	ON	ECM.[mapJobsID]		= 	ECD.[mapJobsID]
													AND	ECM.[SSN]			=	ECD.[SSN]
													AND	ECM.[ProductsID]	=	ECD.[ProductsID]
													AND	ECM.[OptionsID]		=	ECD.[OptionsID]
													AND	ECM.[EmployerKey]	IN	('28031', '28032', '28033', '28034')
WHERE	ECD.[mapJobsID] = @intJobsID
AND		ECD.[ProductsID] = '2'
AND		ECD.[OptionsID] = '4'
AND		ECD.[EmployerKey] = '28030'


UPDATE	ECD
SET		[ErrorFlag] = 10
FROM	BAFFInEmployeeCoverage AS ECD
		INNER JOIN BAFFInEmployeeCoverage AS ECM	ON	ECM.[mapJobsID]		= 	ECD.[mapJobsID]
													AND	ECM.[SSN]			=	ECD.[SSN]
													AND	ECM.[ProductsID]	=	ECD.[ProductsID]
													AND	ECM.[OptionsID]		=	ECD.[OptionsID]
													AND	ECM.[EmployerKey]	IN	('26012', '26013')
WHERE	ECD.[mapJobsID] = @intJobsID
AND		ECD.[ProductsID] = '3'
AND		ECD.[OptionsID] = '2'
AND		ECD.[EmployerKey] = '26011'


UPDATE	EC
SET		[ErrorFlag] = 11
FROM	BAFFInEmployeeCoverage AS EC
		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]	=	EC.[mapJobsID]
										AND	E.[SSN]			=	EC.[SSN]
										AND	E.[ClassID]		=	'50'
WHERE	EC.[mapJobsID] = @intJobsID
AND		EC.[ProductsID] = '1'


DELETE
FROM	BAFFInEmployeeCoverage
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NOT NULL


/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_conversion_BAFF					@intEmployersID, @intJobsID, @intLogLoadID

/*************************************************************************
Org Field 9 Update
*************************************************************************/

UPDATE	EM
SET		OrgField9ID = 
			CASE 
				WHEN ClassID IN ('1', '2', '3', '15', '18', '19', '20', '22', '47', '48', '49', '50') THEN '1'
				WHEN ClassID IN ('5','6','7','10') THEN '2'
				WHEN ClassID IN ('30', '45') THEN '99'
			END
FROM	BAFFInEmployees AS EM
WHERE	EM.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
2/25/2003 -CCR - Paramatarized the Exclusion of Terms
*************************************************************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'AllowTermsToBeLoaded',  	@varAllowTerms OUTPUT

SET @varLogMsg = 'Allow Terms to be Loaded = ' + ISNULL(@varAllowTerms, '0')

IF		(@varAllowTerms IS NULL OR @varAllowTerms = '0')
		EXEC	sp_ec_TermStatusOnCensus	@intEmployersID, @intJobsID
		


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		


/*************************************************************************
EDIT CHECKS
*************************************************************************/
SET @varLogMsg = 'Edit Check BAFF'

EXEC sp_EditCheck_BAFF						@intEmployersID, @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULES
*************************************************************************/
SET @varLogMsg = 'Business Rule Edit checks'

SET @dteMaxDate = GETDATE()

/* TD # 1276 - Do not check coverage level
EXEC sp_ec_CoverageLevelCheck				@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_CoverageLevelCheck', 1, -1, @@ERROR
*/

EXEC sp_ec_ValidCoverageLevelCheck			@intEmployersID, @intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_ValidCoverageLevelCheck', 1, -1, @@ERROR

EXEC sp_ec_ZeroCoverageLevelCheck			@intEmployersID, @intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_ZeroCoverageLevelCheck', 1, -1, @@ERROR

-- Clean out the table first
--	TRUNCATE TABLE DataOrphanRecord
DELETE
FROM	DataOrphanRecord
WHERE	[mapJobsID] = @intJobsID


EXEC sp_ec_DC_no_DP							@intEmployersID, @intJobsID, 'BAFFInDependents', 		'BAFFInDependentCoverage', 'DependentsID'
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_DC_no_DP', 1, -1, @@ERROR

EXEC sp_ec_DC_no_EC							@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 	'ProductsID', 				'OptionsID', 	'SSN', 			'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID', 'ProductsID', 'OptionsID', 'EmployeeSSN'
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_DC_no_EC', 1, -1, @@ERROR

EXEC sp_ec_DP_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 		'BAFFInDependents', 		'SSN', 			'EmployeeSSN'
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_DP_no_EM', 1, -1, @@ERROR

EXEC sp_ec_EC_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 		'BAFFInEmployeeCoverage', 	'SSN'
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_DP_no_EM', 1, -1, @@ERROR

EXEC sp_br_TaxFlag 							@intEmployersID, @intJobsID
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_br_TaxFlag', 1, -1, @@ERROR


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error at ' + @varLogMsg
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

go
dba.stagetodbo
go
