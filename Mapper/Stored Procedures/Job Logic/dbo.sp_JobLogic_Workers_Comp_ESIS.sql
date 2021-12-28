CREATE PROCEDURE	stage.sp_JobLogic_Workers_Comp_ESIS
						(  
							@intClientID	  	as int,   
							@intJobID    		as int
						)  


AS

/******************************************************************
Purpose :	This Proc will run standard job-logic for Workers Comp
			feeds that have use ESIS-formatted files

Inputs  :   ClientID
			JobID

Returns :   None

Authors	:	Jeremy Gannaway			04/07/2011

History:	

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


SET @varStoredProc	= 'sp_JobLogic_Workers_Comp_ESIS'	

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
  Archive ESIS Tables
*******************************************************************/
	
SET @varLogMsg = 'Archive ESIS Tables'

EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1533, 'ClientID,CarrierCode'
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1534, 'ClientID,ClaimNumber'
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1535, 'ClientID,ControlRankOrder'
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1536, 'ClientID,RecordType,AccountName'
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1537, 'ClientID,CoverageGroupCode,CoverageCode'
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1538, 'ClientID,ClaimNumber,DisabilityCycleNumber'
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1539, 'ClaimNumber,LDSID,OmniClaimNumber,ClaimKeyID'
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1540, 'ClientID,PlantDivisionLocationCode,SiteCode'
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1541, 'ClientID,ClaimNumber,PaymentDate,PaymentSequenceNumber'
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1542, 'ClientID,PolicyNumber'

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
