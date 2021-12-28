                              
    --EXEC DBA.STAGETODBO                               
CREATE PROCEDURE [stage].sp_CustomTrackChange_NYLife_Payroll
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
Update the DataIOGeneric table to exclude Changed Claims which are already closed   (Job Id# 1634)                        
                                  
Returns : None                                  
                                  
Authors : Gaye Finn 01/04/2012              
                                  
History:                                  
                                 
                                  
Notes:                                  
                                  
*******************************************************************/                                  
                                  
                                  
DECLARE @varStoredProc   varchar(200)                                  
DECLARE @varLogMsg    varchar(500)                                  
                          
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
                                  
 SET  @intClientID  = 22034                                  
 SET  @intJobID    = 1634                               
 SET  @intJobRunLogID  = -1                                  
 SET  @intTestMode   = 0                                  
 SET  @intAuditMode  = 0                                  
 SET  @intTrackChanges = 1                                  
*/                                  
                                  
BEGIN TRY                                  
SET @varStoredProc = 'sp_CustomTrackChange_NYLife_Payroll'                                  
                                  
IF (@intTrackChanges=1)                                  
BEGIN                                  
                                  
                
                                  
SET @varLogMsg = 'Error Closed Claims which have a changed status.'                                  
                                     
UPDATE GenBAS      
SET           
 GenBAS.mapErrorCode=99           
FROM       
DataIOGeneric GenBAS                      
WHERE           
 GenBAS.mapJobID=   @intJobID                  
AND           
 GenBAS.mapActionCode='C'           
AND           
 GenBAS.mapRecordType='D'              
AND EXISTS (SELECT TOP 1 * from DataIOGeneric WHERE mapJobID=@intJobID AND KeyField2=GenBAS.KeyField2 AND KeyField3='ZH')      
                 
SET @iRowCount = @@ROWCOUNT                                  
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                     
          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                     
       
              
              

    
                
END              
                                  
END TRY                                  
                                  
BEGIN CATCH                                  
                                  
                                  
                          
   -- Store the Error Message in the var                              
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                
                                  
   --This will Raise the Error with the SP Name :: Error Message Set Above                                  
   SET @varMessage = @varStoredProc + ' :: ' + ISNULL(@varMessage,'')                                  
                                  
   /*************************************************************************                                  
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                 *************************************************************************/                                  
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                  
                                  
                                  
   RAISERROR(@varMessage, 16, 1)                                  
                                  
 END CATCH; 
go
dba.stagetodbo
go
