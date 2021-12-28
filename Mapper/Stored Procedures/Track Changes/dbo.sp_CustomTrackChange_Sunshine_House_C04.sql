create procedure stage.sp_CustomTrackChange_Sunshine_House_C04                  
      (                      
       @intClientID    as int,                       
       @intJobID      as int,                    
       @intJobRunLogID  as int,                    
       @intTestMode    as int,                      
       @intAuditMode    as int,                      
       @intTrackChanges as int                      
      )                      
                    
                    
AS                    
                    
/******************************************************************                    
Purpose : This Proc will update Employers ActionCode to 'N' where there is a new Dependant on a plan for BSwift Sunshine House P04 (Job 1557)          
                  
Returns : None                    
                    
Authors : Patrick Killalea 22/04/2011                  
                    
History:                     
                    
Notes:                      
                    
*******************************************************************/                    
                    
                    
DECLARE @varStoredProc   varchar(200)                    
DECLARE @varLogMsg    varchar(500)                    
DECLARE @vcRegValue    varchar(255)                    
DECLARE @varSPName  varchar(200)                  
DECLARE @varMessage  varchar(200)                  
DECLARE @iRowCount INT                
/*                    
 DECLARE @intClientID  int                    
 DECLARE @intJobID   int                    
 DECLARE @intJobRunLogID  int                    
 DECLARE @intTestMode  int                    
 DECLARE @intAuditMode  int                    
 DECLARE @intTrackChanges int                    
                    
 SET  @intClientID  = 7002                   
 SET  @intJobID    = 1557                
 SET  @intJobRunLogID  = -1                    
 SET  @intTestMode   = 0                 
 SET  @intAuditMode  = 0                    
 SET  @intTrackChanges = 1                    
*/                    
                    
BEGIN TRY                     
SET @varStoredProc = 'sp_CustomTrackChange_Sunshine_House_C04'                    
                     
IF (@intTrackChanges=1)                
BEGIN                     
              
              
              
              
--Standard BATL Track Change Logic can only update 1 Field with the Coverage End Date - we need two fields updated - also include the latest Employee Personal Info.              
SET @varLogMsg = 'Update Employers ActionCode to N where there is a new Dependant on a plan'                     
                    
UPDATE                     
		DataIOGen    
		SET    
			mapActionCode ='N' 
		FROM   
			DataIOGeneric DataIOGen   
		WHERE         
			DataIOGen.Field11='self'  AND DataIOGen.mapJobID = @intJobID     
			AND
			DataIOGen.mapActionCode IS NULL 
			AND
			EXISTS (SELECT TOP 1 mapRecordID FROM DataIOGeneric 
					WHERE mapjobid=DataIOGen.mapJobID 
					AND Field11 IS NULL 
					AND mapActionCode='N' 
					AND Field19 = DataIOGen.Field19) 
					
					
SET @iRowCount = @@ROWCOUNT              
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'              
              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                       
                        
                
END                
                    
                  
END TRY                  
                  
 BEGIN CATCH                 
                  
                     
                  
      --Get the SP Name                  
   SELECT @varSPName = OBJECT_NAME(@@PROCID)                  
                  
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

go
dba.stagetodbo
go
