CREATE PROCEDURE [STAGE].[sp_CustomTrackChange_Schuylkill_P01]                        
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
Purpose :     
 This Proc will update the Term Date for coverages which have a term date < effective date
Returns : None                          
                          
Authors : G Finn  12/13/2011                      
                          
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
                          
 SET  @intClientID  = 7021                       
 SET  @intJobID    = 1755                    
 SET  @intJobRunLogID  = -1                          
 SET  @intTestMode   = 0                       
 SET  @intAuditMode  = 0                          
 SET  @intTrackChanges = 1                          
*/                          
                          
BEGIN TRY                           
SET @varStoredProc = 'sp_CustomTrackChange_Schuylkill_P01'                          
                           
IF (@intTrackChanges=1)                      
      
BEGIN                           
                    
    
    
      /**************************************************      
        Update Coverage Term Dates  
      ******************************************************/    
                         
SET @varLogMsg = 'Update Coverage Term Dates for those which have term dates < effective dates'                           
                          
UPDATE                           
	Gen          
SET          
	Gen.Field6 =    Gen.Field4  
FROM         
	DataIOGenericBSWIFT Gen         
WHERE               
	Gen.mapJobID = @intJobID           
AND      
	Gen.mapActionCode ='D'  
AND 
   CAST(Gen.Field6 AS DATETIME) <     CAST(Gen.Field4 AS DATETIME) 
           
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
