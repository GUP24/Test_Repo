CREATE PROCEDURE stage.sp_JobLogic_VWB_CCP_Load	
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
			VWB CCP files from the Datawarehouse to Campus

Inputs  :   EmployersID
			JobID
			TestMode
			NextYearMode
			TrackChanges
			AuditMode
			mapFileLoadLogID
		
Returns :   None

Authors	:	Richard W Collins		11/07/2006	TD #1662 (BAEDI) and ITG #44941

History:	   Ben Knox  9/9/2011 Added custom load logic for Sprint job 1352.  File Format Changed. QC 136878
				
			
Notes:		

Sample:

	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	

	SET 	@intEmployersID 	= 80
	SET 	@intJobsID 			= 966
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1

exec [sp_JobLogic_VWB_CCP_Load]	@intEmployersID, @intJobsID, @intTestMode, @intNextYearMode, 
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
	
	SET 	@intEmployersID 	= 80
	SET 	@intJobsID 			= 966
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_VWB_CCP_Load'




/*************************************************************************
		Transfer data from DataInVWBLife70 to BAFFInEmployeeCoverage
*************************************************************************/
SET @varLogMsg = 'Transfer data from DataInVWBCCP to BAFFInEmployeeCoverage'

IF(@intJobsID = 1352)
BEGIN
   EXEC sp_Datain_Sprint_VWB_CCP_Load @intEmployersID, @intJobsID, @intLogLoadID
END
ELSE
BEGIN
   EXEC sp_DATAIN_VWB_CCP_Load @intEmployersID, @intJobsID,	@intLogLoadID
END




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
SET @varLogMsg = 'Convert ProductsID for DataInVWBLife70 Table'

EXEC sp_conversion_ProductsID @intEmployersID, @intJobsID, 'DataInVWBLife70', 'ProductTypePlanCode'  
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
  
/*************************************************************************
EDIT CHECKS
*************************************************************************/
SET @varLogMsg = 'Edit Check VWB Life70'

EXEC sp_EditCheck_VWB_Life70						@intEmployersID, @intJobsID,@intLogLoadID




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
