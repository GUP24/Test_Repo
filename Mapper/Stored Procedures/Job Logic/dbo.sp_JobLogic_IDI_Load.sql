CREATE PROCEDURE stage.sp_JobLogic_IDI_Load	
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
Purpose :	This Proc will perform Inbound Interface logic for loading
			IDI files to Campus

Inputs  :   EmployersID
			JobID
			TestMode
			NextYearMode
			TrackChanges
			AuditMode
			mapFileLoadLogID
		
Returns :   None

Authors	:	Gopala			09/11/2007	TD #2422 (BAEDI)

History:	
				
			
Notes:		

Sample:

	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	

	SET 	@intEmployersID 	= 111
	SET 	@intJobsID 			= 1176
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1

exec [sp_JobLogic_IDI_Load]	@intEmployersID, @intJobsID, @intTestMode, @intNextYearMode, 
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
	
	SET 	@intEmployersID 	= 111
	SET 	@intJobsID 			= 1176
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_IDI_Load'




/*************************************************************************
		Transfer data from DataInIDIDeduction to BAFFInEmployeeCoverage
*************************************************************************/
SET @varLogMsg = 'Transfer data from DataInVWBCCP to BAFFInEmployeeCoverage'

EXEC sp_DATAIN_IDI_Load			@intEmployersID, 
									@intJobsID,
									@intLogLoadID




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
Convert ProductsID for Data In Table
*************************************************************************/
/*
SET @varLogMsg = 'Convert ProductsID for DataInVWBLife70 Table'

EXEC sp_conversion_ProductsID @intEmployersID, @intJobsID, 'DataInIDIDeduction', 'ProductTypePlanCode'  
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
*/  
/*************************************************************************
EDIT CHECKS
*************************************************************************/

SET @varLogMsg = 'Edit Check IDI'

EXEC sp_EditCheck_IDI						@intEmployersID, @intJobsID,@intLogLoadID




IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/******************************************************************
	 Update BAFFIN Tables with error message from the DataInIDI 
	 table so it will be printed in the error report.
******************************************************************/
SET @varLogMsg = 'Update BAFFIN Employee Error msg for error reporting'

UPDATE	BAFFEM
SET		[ErrorFlag]	= DI.[ErrorFlag]
FROM	BAFFInEmployees AS BAFFEM 
	LEFT JOIN DataInIDIDeduction DI
		ON BAFFEM.mapJobsID 	= DI.mapJobsID
		AND BAFFEM.SSN 			= DI.EmployeeSSN
WHERE	BAFFEM.[mapJobsID] 		= @intJobsID
AND DI.ErrorFlag IS NOT NULL

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

SET @varLogMsg = 'Update BAFFIN EmployeeCoverage Error msg for error reporting'

UPDATE	BAFFEM
SET		[ErrorFlag]	= BAFFEM.[ErrorFlag]
FROM	BAFFInEmployeeCoverage AS BAFFEC 
	LEFT JOIN BAFFInEmployees AS BAFFEM 
		ON BAFFEM.mapJobsID 	= BAFFEC.mapJobsID
		AND BAFFEM.SSN 			= BAFFEC.SSN
WHERE	BAFFEC.[mapJobsID] 		= @intJobsID
AND BAFFEM.ErrorFlag IS NOT NULL

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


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
