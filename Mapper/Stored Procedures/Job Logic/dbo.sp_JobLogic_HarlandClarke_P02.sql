CREATE PROCEDURE [STAGE].[sp_JobLogic_HarlandClarke_P02]      
      (      
       @intClientID     as int,      
       @intJobID       as int,      
       @intSystemID   as int,      
       @intJobRunLogID  as int,      
       @intTestMode     as int,      
       @intAuditMode    as int,      
       @intTrackChanges as int       
      )      
AS      
      
/******************************************************************      
Purpose : This Proc will update Deduction Amount to be 0 for StopDates      
      
      
Returns : None      
      
Authors : P Killalea 07/May/2013      
      
History:     
        
Notes:        
      
Example: EXECUTE [sp_JobLogic_HarlandClarke_P02]   7046 ,2940  ,3  ,-1  ,0  ,0  ,1      
*******************************************************************/      
      
DECLARE @intError  int      
DECLARE @varMessage  varchar(255)      
DECLARE @varSPName  varchar(50)      
DECLARE @varStoredProc varchar(200)      
DECLARE @varLogMsg  varchar(500)      
DECLARE @vcRegValue  VARCHAR(255)      
      
      
BEGIN TRY      
      
 SET @varSPName = 'sp_JobLogic_HarlandClarke_P02'      
      
 /******************************************************************      
   Update Deduction Amount      
 *******************************************************************/      
              
 SET @varLogMsg = 'Update Deduction Amount'      
      
      
 UPDATE DI    
 SET DI.Field5 = '0.00'    
 FROM DataIOGenericBSWIFT DI    
 WHERE DI.mapJobID = @intJobID    
 AND DI.Field8 IS NOT NULL    
     
       
 -- Changed parameter @varStoredProc to @varSPName      
 EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg      
      
END TRY      
      
      
BEGIN CATCH      
      
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)     
      
 -- Store the Error Message in the var      
 SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)      
      
 --This will Raise the Error with the SP Name :: Error Message Set Above      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
      
 /*************************************************************************      
 Log Error and Conclude Job Logging to mapDataProcessorMonitor      
 *************************************************************************/      
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0      
      
      
 RAISERROR(@varMessage, 16, 1)      
       
END CATCH; 