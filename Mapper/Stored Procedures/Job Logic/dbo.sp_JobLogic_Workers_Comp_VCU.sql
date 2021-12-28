CREATE PROCEDURE	stage.sp_JobLogic_Workers_Comp_VCU
						(  
							@intClientID	  	as int,   
							@intJobID    		as int
						)  


AS

/******************************************************************
Purpose :	This Proc will run job-logic for Workers Comp feeds for 
			VCU

Inputs  :   ClientID
			JobID

Returns :   None

Authors	:	Jeremy Gannaway			04/07/2011

History:	Jeremy Gannaway
			-Added keyfields DateLastWorked and ClaimStatus to archiving
			 process for wcVcuClaim table

Notes:		

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(500)

DECLARE @vcRegValue				varchar(255)  
DECLARE @intJobRunLogID			int

/*
	DECLARE	@intClientID		int
	DECLARE	@intJobID			int

	SET 	@intClientID		= 22021
	SET		@intJobID 			= 1506
*/


SET @varStoredProc	= 'sp_JobLogic_Workers_Comp_VCU'	

/******************************************************************
  Get CurrentJobRunLogID
*******************************************************************/

SET  @varLogMsg = 'Get CurrentJobRunLogID'  
  
EXEC sp_mapGetDBRegValue @intClientID,   
       @intJobID,   
       'CurrentJobRunLogID',  
       @vcRegValue OUTPUT  
         
SET  @intJobRunLogID = @vcRegValue  
  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  

/******************************************************************
  Archive wcVCU Tables
*******************************************************************/
	
SET @varLogMsg = 'Archive wcVCU Tables'

EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1543, 'SSN,ClaimNumber,DateLastWorked,ClaimStatus'
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1544, 'SSN,ClaimNumber,PaymentDate,NetAmountPaid,FromDate,ThroughDate'

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

RETURN

ERRORHANDLER:
	--Get the SP Name
	SELECT @varStoredProc = OBJECT_NAME(@@PROCID)
		
		

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varStoredProc + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN