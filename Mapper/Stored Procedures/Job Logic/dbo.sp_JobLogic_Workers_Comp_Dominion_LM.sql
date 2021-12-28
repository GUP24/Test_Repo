CREATE PROCEDURE stage.sp_JobLogic_Workers_Comp_Dominion_LM
      (    
       @intClientID    as int,     
       @intJobID      as int  
      )    
  
  
AS  
  
/******************************************************************  
Purpose : This Proc will run standard job-logic for Workers Comp  
   feeds for Dominion Liberty Mutual
  
Inputs  :	ClientID  
			JobID  
  
Returns :	None  
  
Authors :	Sean Macklin   28-Apr-2011
  
History:   
  
Notes:    
  
*******************************************************************/  
  
DECLARE @intError    int  
DECLARE @varMessage    varchar(255)  
  
DECLARE @varStoredProc   varchar(200)  
DECLARE @varLogMsg    varchar(500)  
  
DECLARE @vcRegValue    varchar(255)    
DECLARE @intJobRunLogID   int  
  
/*  
 DECLARE @intClientID  int  
 DECLARE @intJobID   int  
  
 SET  @intClientID  = 20031  
 SET  @intJobID    = 1576  
*/  
  
  
SET @varStoredProc = 'sp_JobLogic_Workers_Comp_Dominion_LM'   
  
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
  Parse DataIn
*******************************************************************/  
   
SET @varLogMsg = 'Parse DataIn'  
  
exec sp_JobLogic_Dominion_DataParse @intClientID, @intJobID,'wcDomLibClaimSummary', '01', 1636, 29	

exec sp_JobLogic_Dominion_DataParse @intClientID, @intJobID,'wcDomLibPriorAdministrator','02',1637, 29	

exec sp_JobLogic_Dominion_DataParse @intClientID, @intJobID,'wcDomLibTransactionRecord','03',1638, 29	

exec sp_JobLogic_Dominion_DataParse @intClientID, @intJobID,'wcDomLibUserDefinedFields','05',1639, 29	

exec sp_JobLogic_Dominion_DataParse @intClientID, @intJobID,'wcDomLibDCIRecord','06',1640, 29	
  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
/******************************************************************  
  Archive ESIS Tables  
*******************************************************************/  
   
SET @varLogMsg = 'Archive Dominion Tables'  
  
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1551, 'mapClientID,ClaimNumber'  
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1552, 'mapClientID,ClaimNumber'  
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1553, 'mapClientID,ClaimNumber,mapRecordID'  
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1554, 'mapClientID,ClaimNumber'  
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1555, 'mapClientID,ClaimNumber'  
  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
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
 SET @varMessage = @varStoredProc + ' :: ' + ISNULL(@varMessage,'')  
   
 /*************************************************************************  
  Log Error and Conclude Job Logging to mapDataProcessorMonitor  
 *************************************************************************/  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0  
   
   
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN