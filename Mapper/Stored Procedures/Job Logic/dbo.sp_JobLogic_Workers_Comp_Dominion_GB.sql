CREATE PROCEDURE stage.sp_JobLogic_Workers_Comp_Dominion_GB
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
  
  
SET @varStoredProc = 'sp_JobLogic_Workers_Comp_Dominion_GB'   
  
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
  
exec sp_JobLogic_Dominion_DataParse @intClientID, @intJobID, 'wcDomGBSnapshotHeader', 'HS', 1648, 35
exec sp_JobLogic_Dominion_DataParse @intClientID, @intJobID, 'wcDomGBClaimDetail', 'CS', 1649, 35
exec sp_JobLogic_Dominion_DataParse @intClientID, @intJobID, 'wcDomGBFinancialData', 'FS', 1650, 35
exec sp_JobLogic_Dominion_DataParse @intClientID, @intJobID, 'wcDomGBSnapshotTrailer', 'TS', 1651, 35
exec sp_JobLogic_Dominion_DataParse @intClientID, @intJobID, 'wcDomGBTransactionHeader', 'HT', 1652, 35
exec sp_JobLogic_Dominion_DataParse @intClientID, @intJobID, 'wcDomGBClaimSetupChange', 'CT', 1653, 35
exec sp_JobLogic_Dominion_DataParse @intClientID, @intJobID, 'wcDomGBExperienceSetupChange', 'ET', 1654, 35
exec sp_JobLogic_Dominion_DataParse @intClientID, @intJobID, 'wcDomGBThirdPartyTrans', 'RT', 1655, 35
exec sp_JobLogic_Dominion_DataParse @intClientID, @intJobID, 'wcDomGBSpecificExcessRecovery', 'XT', 1656, 35
exec sp_JobLogic_Dominion_DataParse @intClientID, @intJobID, 'wcDomGBPayment', 'PT', 1657, 35
exec sp_JobLogic_Dominion_DataParse @intClientID, @intJobID, 'wcDomGBTransactionTrailer', 'TT', 1658, 35

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

/******************************************************************  
  Archive ESIS Tables  
*******************************************************************/  
   
SET @varLogMsg = 'Archive Dominion Tables'  

EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1557, 'mapClientID,mapRecordId'
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1558, 'mapClientID,ClaimNumber'
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1559, 'mapClientID,ClaimNumber'
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1560, 'mapClientID,mapRecordId'

EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1561, 'mapClientID,mapRecordId'
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1562, 'mapClientID,ClaimNumber,mapRecordID'  
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1563, 'mapClientID,ClaimNumber,mapRecordID'  
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1564, 'mapClientID,mapRecordId'  
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1565, 'mapClientID,ClaimNumber'  
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1566, 'mapClientID,ClaimNumber,mapRecordID'  
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1567, 'mapClientID,,mapRecordId'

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