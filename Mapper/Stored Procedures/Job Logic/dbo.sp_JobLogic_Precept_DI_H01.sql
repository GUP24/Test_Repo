CREATE PROCEDURE [Stage].[sp_JobLogic_Precept_DI_H01]	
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
Purpose :	This Proc will perform  Inbound Interface logic for Precept DI BAFF Demo files to Campus

Inputs  :   EmployersID
			JobID
			TestMode
			NextYearMode
			TrackChanges
			AuditMode
			mapFileLoadLogID
		
Returns :   None

Authors	:	Richard W Collins		04/17/2006

History:	Richard W Collins		04/17/2006	
				
			
Notes:		

Sample:

	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	

	SET 	@intEmployersID 	= 54
	SET 	@intJobsID 			= 210
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1

exec [sp_JobLogic_Precept_DI_H01]	@intEmployersID, @intJobsID, @intTestMode, @intNextYearMode, 
										@intTrackChanges, @intAuditMode, @intLogLoadID
*******************************************************************/
DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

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
	
	SET 	@intEmployersID 	= 54
	SET 	@intJobsID 			= 210
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Precept_DI_H01'


/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'BAFFInEmployees', 			'EmployersLocationName'
EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'DataInBAFFPremiumPayment', 	'EmployersLocationName'


EXEC sp_conversion_BAFF					@intEmployersID, @intJobsID, @intLogLoadID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/*************************************************************************
EDIT CHECKS
*************************************************************************/
DECLARE @dtFileDateTime 		smalldatetime
SET @varLogMsg = 'Edit Checks'

-- Get BAFFInHeader.FileCreationDateTime for job
SELECT	@dtFileDateTime = CAST(LEFT(FileCreationDateTime, 10) AS smalldatetime)
FROM	BAFFInHeader
WHERE	mapJobsID = @intJobsID

-- HTB CODECHANGE 05/03/2002
UPDATE	e
SET		ClassDate = @dtFileDateTime
FROM	BAFFInEmployees AS e
WHERE	mapJobsID = @intJobsID
AND		ClassDate IS NULL

-- MaritalStatusID
UPDATE	e
SET		MaritalStatusID = '0'
FROM	BAFFInEmployees AS e
WHERE	mapJobsID = @intJobsID
AND		MaritalStatusID IS NULL

-- Salary2Value
UPDATE	e
SET		Salary2Value = Salary1Value
FROM	BAFFInEmployees AS e
WHERE	mapJobsID = @intJobsID
AND		Salary2Value IS NULL

-- HTB CODECHANGE 20020510
UPDATE	e
SET		AddressChangeDate = @dtFileDateTime
FROM	BAFFInEmployees AS e
WHERE	mapJobsID = @intJobsID
AND		AddressChangeDate IS NULL

UPDATE	e
SET		LocationChangeDate = @dtFileDateTime
FROM	BAFFInEmployees AS e
WHERE	mapJobsID = @intJobsID
AND		LocationChangeDate IS NULL

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/*************************************************************************
		Default new hire ClassDate to HireDate
*************************************************************************/
SET @varLogMsg = 'New hire ClassDate to HireDate Logic'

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
		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 11
				GOTO 	ERRORHANDLER
			END

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Default new hire ClassDate to HireDate', 1

		-- 	Rehire
		UPDATE	E
		SET		[ClassDate] = E.[HireDate]
		FROM	BAFFInEmployees AS E
				INNER JOIN PersonsCampus AS P 	ON	P.[mapJobsID]	=	E.[mapJobsID]
												AND	P.[SSN]			=	E.[SSN]
												AND	P.[eePersonStatusID]	!=	14
												AND	E.[PersonStatusID]		=	'14'
		WHERE	E.[mapJobsID] = @intJobsID
		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 12
				GOTO 	ERRORHANDLER
			END

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Default rehire ClassDate to HireDate', 1
			
	END
	


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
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
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/*************************************************************************
BUSINESS RULES
*************************************************************************/
SET @varLogMsg = 'Business Rule Edit checks'


SET @dteMaxDate = GETDATE()

EXEC sp_ec_CoverageLevelCheck				@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate
EXEC sp_ec_ValidCoverageLevelCheck			@intEmployersID, @intJobsID
EXEC sp_ec_ZeroCoverageLevelCheck			@intEmployersID, @intJobsID

-- Clean out the table first
--	TRUNCATE TABLE DataOrphanRecord
DELETE
FROM	DataOrphanRecord
WHERE	[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Clear DataOrphanRecord Table',1	

EXEC sp_ec_DC_no_DP							@intEmployersID, @intJobsID, 'BAFFInDependents', 		'BAFFInDependentCoverage', 'DependentsID'
EXEC sp_ec_DC_no_EC							@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 	'ProductsID', 				'OptionsID', 	'SSN', 			'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID', 'ProductsID', 'OptionsID', 'EmployeeSSN'
EXEC sp_ec_DP_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 		'BAFFInDependents', 		'SSN', 			'EmployeeSSN'
EXEC sp_ec_EC_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 		'BAFFInEmployeeCoverage', 	'SSN'

EXEC sp_br_TaxFlag 							@intEmployersID, @intJobsID




IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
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
