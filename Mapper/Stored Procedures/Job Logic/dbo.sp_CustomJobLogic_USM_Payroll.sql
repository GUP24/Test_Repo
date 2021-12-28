Create Procedure [stage].[sp_CustomJobLogic_USM_Payroll]                                                                                                                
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
Update Field6 Deduction Amount format for USM P01 and P02 (Jobs 1641 & 1644)                                  
                                                                  
Returns : None                                                                    
                                                                    
Authors : Patrick Killalea 18/August/2011                                                                  
                                                                    
History:                                                                     
                              
          G FINN 12/06/11 Modified to remove part of the where claus   (QC# 147034)                                                      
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
                                                                                                        
                                                                  
SET @varStoredProc = 'sp_CustomJobLogic_USM_Payroll'                                                                                                                
                                                                         
--Update Field6                                                            
                                                                              
SET @varLogMsg = 'Update Field6 to new Deduction Amount format'                                                 
                                                                    
UPDATE                                                                     
  DataIOGen                                                    
  SET                                                    
                                 
Field6 =                                   
 RIGHT('0000000'+REPLACE(CAST(Field6 AS DECIMAL (7,2)),'.',''),7)                                  
                                  
FROM                                              
   DataIOGeneric DataIOGen                                                                
                         
WHERE                                          
   DataIOGen.mapJobID = @intJobID                                              
        
                   
         
                                           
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