CREATE PROCEDURE stage.sp_JobLogic_Sapient_C08_GroupDynamics_COBRA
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
Purpose :	This Proc will run Job specific logic for the COBRA data 
			feed from Sapient to Group Dynamics

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui			08/30/2004

History:	Thuy Bui			08/30/2004		Created			

			Richard W Collins	08/03/2006		Modified
			Converted to DP.NET

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 18
SET		@intJobsID 			= 599
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Sapient_C08_GroupDynamics_COBRA] 	@intEmployersID, 
																@intJobsID,
																@intLogLoadID,
																@intTestMode,
																@intAuditMode,
																@intTrackChanges
												
												
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 18
	SET		@intJobsID 			= 599
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Sapient_C08_GroupDynamics_COBRA'
/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_Sapient_C08_GroupDynamics_COBRA'

exec sp_DATAOUT_Sapient_C08_GroupDynamics_COBRA	@intEmployersID, 
												@intJobsID,
												@intLogLoadID

						

						
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID



								
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutSapientC08GroupDynamicsCOBRA', 'SSN'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC08GroupDynamicsCOBRA', 'Date_of_Hire',101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC08GroupDynamicsCOBRA', 'Date_of_Birth',101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC08GroupDynamicsCOBRA', 'Product_Begin_Date',101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC08GroupDynamicsCOBRA', 'Product_End_Date',101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC08GroupDynamicsCOBRA', 'Qualifying_Event_Date',101



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/***********************************************************
		UPDATE THE CAMPUS with People that have been sent to COBRA
		Do Not Update the Campus if We are in TEST MODE
***********************************************************/

/**********************************************************************************************	
		Update COBRA Flags in Campus by Population of mapExecuteStatements table
		if we are not running in TEST mode
**********************************************************************************************/
IF(@intTestMode = 0)
	BEGIN
		SET @varLogMsg = 'Set COBRA Flags Logic'
	
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID,
									@intJobsID,
									@varDOTableName 				= 'DataOutSapientC08GroupDynamicsCOBRA',
									@intCOBRAProducts 				= 3, -- # of COBRA Products
									@varAryCOBRARecordIDFieldNames 	= 'TableRecordIDMed,TableRecordIDDent,TableRecordIDFSA',
									@varErrorFlagFieldName 			= 'ErrorFlag'
	


		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
		
	END
	
	
/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/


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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
