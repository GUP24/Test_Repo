Create Procedure [stage].[sp_CustomJobLogic_USM_S01]                                                                                              
      (                                                                                                  
       @intClientID    as int,                                                                                                   
       @intJobID      as int,                                                                                                
       @intSystemID  as int,                                                                                                
       @intJobRunLogID  as int,                                                                                                
       @intTestMode    as int,                                                                                                  
       @intAuditMode    as int,                                                                                                  
       @intTrackChanges as int                                                                                                  
      )                                                                                                  
                                                                                                
As Begin                                                 
                                                  
/******************************************************************                                                  
Purpose :                       
Update Field26, Field29, Field32 Amount for USM S01 (Job 1645)                
                                                
Returns : None                                                  
                                                  
Authors : Patrick Killalea 23/August/2011                                                
                                                  
History:          
03/07/17  S.Powell   Check for Nulls in amt fields 26,29,32 calcs  QC207193                                         
            
                                               
Notes:                                                    
                                                  
*******************************************************************/                                                  
                                                  
                                                  
 Declare @intError int                                                                                              
 Declare @varMessage varchar(255)                                                                                                
 Declare @varSPName varchar(50)                                                                                                
                                                                                                 
 Declare @varStoredProc varchar(200)                                                                                                
 Declare @varLogMsg  varchar(500)                                                                                                
 Declare @varDWGroupID varchar(20)                                                                                                
 Declare @key   varchar(30)                                             
 Declare @DetailRecords int                          
 DECLARE @iRowCount INT                                                
/*                                                  
 DECLARE @intClientID  int                                                  
 DECLARE @intJobID   int                                                  
 DECLARE @intJobRunLogID  int                                                  
 DECLARE @intTestMode  int                                                  
 DECLARE @intAuditMode  int                                                  
 DECLARE @intTrackChanges int                                                  
                 
 SET  @intClientID  = 7006                                                 
 SET  @intJobID    = 1595                                              
 SET  @intJobRunLogID  = -1                                   
 SET  @intTestMode   = 0                                               
 SET  @intAuditMode  = 0                                                  
 SET  @intTrackChanges = 1                                     
*/                                                  
                                                                                      
                                                
SET @varStoredProc = 'sp_CustomJobLogic_USM_S01'                                                                                              
                                                       
--Update Fields                                         
                                                            
SET @varLogMsg = 'Update Fields to new Amount'                               
                                                  
UPDATE                                                   
  DataIOGeneric                                  
  SET                                  
               
   Field26 = CAST(ISNULL(Field25,0) AS DECIMAL(18,0)) - CAST(ISNULL(Field24,0) AS DECIMAL(18,0)),                         
   Field29 = CAST(ISNULL(Field28,0) AS DECIMAL(18,0)) - CAST(ISNULL(Field27,0) AS DECIMAL(18,0)),                         
   Field32 = CAST(ISNULL(Field31,0) AS DECIMAL(18,0)) - CAST(ISNULL(Field30,0) AS DECIMAL(18,0))                         
FROM                            
   DataIOGeneric                         
                     
WHERE       
MapJobID = @intJobID                        
                         
SET @iRowCount = @@ROWCOUNT                                            
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                                              
                                              
                                                                                                 
 Return                                                                                              
                                                                                                
ErrorHandler:                                              
                                                
                                                   
                                                
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)                                         
                                                
   -- Store the Error Message in the var                                                
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                                
                                                   
   --This will Raise the Error with the SP Name :: Error Message Set Above                                       
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                                
                                                   
   /*************************************************************************                                                
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                 *************************************************************************/                                                
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                                
                             
                                                   
   RAISERROR(@varMessage, 16, 1)               
                                                
 Return                                          
End