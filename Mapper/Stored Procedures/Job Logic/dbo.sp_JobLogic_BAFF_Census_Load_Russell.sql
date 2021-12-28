CREATE PROCEDURE [STAGE].[sp_JobLogic_BAFF_Census_Load_Russell]	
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
				
			Thuy Bui			09/25/2006		Added special OrgField9ID conversion
			
Notes:		

Sample:

	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	

	SET 	@intEmployersID 	= 94
	SET 	@intJobsID 			= 931
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1

exec sp_JobLogic_BAFF_Census_Load_Russell	@intEmployersID, @intJobsID, @intTestMode, @intNextYearMode, 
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
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE @intTestMode 		int
    DECLARE	@intNextYearMode  	int
	DECLARE @intTrackChanges    int
	DECLARE @intAuditMode 		int
	DECLARE @intLogLoadID 		int
	
	SET 	@intEmployersID 	= 94
	SET 	@intJobsID 			= 931
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_BAFF_Census_Load_Russell'


/*************************************************************************
		OrgField9ID
*************************************************************************/
SET @varLogMsg = 'OrgField9ID, Null LocationID'

UPDATE	tn
SET		[OrgField9ID]	=	car.[OrgField9ID]
FROM	BAFFInEmployees AS tn
		INNER JOIN carRussellCorpOrgField9ID AS car	ON	car.[PayCycleID]	=	tn.[PayCycleID]
													AND	car.[LocationID]	IS	NULL
WHERE	tn.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


SET @varLogMsg = 'OrgField9ID, LocationID IS NOT NULL'

UPDATE	tn
SET		[OrgField9ID]	=	car.[OrgField9ID]
FROM	BAFFInEmployees AS tn
		INNER JOIN carRussellCorpOrgField9ID AS car	ON	car.[PayCycleID]	=	tn.[PayCycleID]
													AND	car.[LocationID]	=	tn.[EmployersLocationName]
													AND	car.[LocationID]	IS	NOT NULL
WHERE	tn.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_conversion_BAFF					@intEmployersID, @intJobsID, @intLogLoadID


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

IF	(@varAllowTerms IS NULL OR @varAllowTerms = '0')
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

EXEC sp_ec_CoverageLevelCheck		@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate

EXEC sp_dp_LogDataProcessorState 	@intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_CoverageLevelCheck', 1, -1, @@ERROR

EXEC sp_ec_ValidCoverageLevelCheck	@intEmployersID, @intJobsID

EXEC sp_dp_LogDataProcessorState 	@intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_ValidCoverageLevelCheck', 1, -1, @@ERROR

EXEC sp_ec_ZeroCoverageLevelCheck	@intEmployersID, @intJobsID

EXEC sp_dp_LogDataProcessorState 	@intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_ZeroCoverageLevelCheck', 1, -1, @@ERROR

-- Clean out the table first
--	TRUNCATE TABLE DataOrphanRecord
DELETE
FROM	DataOrphanRecord
WHERE	[mapJobsID] = @intJobsID


EXEC sp_ec_DC_no_DP					@intEmployersID, @intJobsID, 'BAFFInDependents', 		'BAFFInDependentCoverage', 'DependentsID'

EXEC sp_dp_LogDataProcessorState 	@intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_DC_no_DP', 1, -1, @@ERROR

EXEC sp_ec_DC_no_EC					@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 	'ProductsID', 				'OptionsID', 	'SSN', 			'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID', 'ProductsID', 'OptionsID', 'EmployeeSSN'

EXEC sp_dp_LogDataProcessorState 	@intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_DC_no_EC', 1, -1, @@ERROR

EXEC sp_ec_DP_no_EM					@intEmployersID, @intJobsID, 'BAFFInEmployees', 		'BAFFInDependents', 		'SSN', 			'EmployeeSSN'

EXEC sp_dp_LogDataProcessorState 	@intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_DP_no_EM', 1, -1, @@ERROR

EXEC sp_ec_EC_no_EM					@intEmployersID, @intJobsID, 'BAFFInEmployees', 		'BAFFInEmployeeCoverage', 	'SSN'

EXEC sp_dp_LogDataProcessorState 	@intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_DP_no_EM', 1, -1, @@ERROR

EXEC sp_br_TaxFlag 					@intEmployersID, @intJobsID

EXEC sp_dp_LogDataProcessorState 	@intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_br_TaxFlag', 1, -1, @@ERROR


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


RETURN


ERRORHANDLER:
--Get the SP Name
Select @varSPName = OBJECT_NAME(@@PROCID)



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
