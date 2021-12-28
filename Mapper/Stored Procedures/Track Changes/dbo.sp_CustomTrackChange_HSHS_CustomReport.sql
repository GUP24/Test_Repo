                            
    --EXEC DBA.STAGETODBO                             
CREATE PROCEDURE [stage].sp_CustomTrackChange_HSHS_CustomReport                                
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
Update the DataIOGenericFMLA table to exclude Closed BAS/FMLA Data Which has alredy been sent on the file   (Job Id# 1635)                      
                                
Returns : None                                
                                
Authors : Gaye Finn 09/28/2011            
                                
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
                                
 SET  @intClientID  = 22035                                
 SET  @intJobID    = 1635                             
 SET  @intJobRunLogID  = -1                                
 SET  @intTestMode   = 0                                
 SET  @intAuditMode  = 0                                
 SET  @intTrackChanges = 1                                
*/                                
                                
BEGIN TRY                                
SET @varStoredProc = 'sp_CustomTrackChange_HSHS_CustomReport'                                
                                
IF (@intTrackChanges=1)                                
BEGIN                                
                                
              
                                
SET @varLogMsg = 'Error Closed Claims which have already been reported.'                                
                                   
UPDATE GenBAS    
SET         
 GenBAS.mapErrorCode=99         
FROM     
DataIOGenericFMLA GenBAS                    
WHERE         
 GenBAS.mapJobID=   @intJobID                
AND         
 GenBAS.Field10='Closed'         
AND         
 GenBAS.mapRecordType='BAS'            
AND EXISTS (SELECT mapRecordID from ArchiveDataIOGenericFMLA WHERE mapJobID=@intJobID AND KeyField1=GenBAS.KeyField1 AND Field10='Closed')    
               
SET @iRowCount = @@ROWCOUNT                                
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                
        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                   
     
            
            
SET @varLogMsg = 'Error Closed Leaves which have already been reported.'               
               
UPDATE GenFMLA    
SET         
 GenFMLA.mapErrorCode=99         
FROM     
DataIOGenericFMLA GenFMLA                    
WHERE         
 GenFMLA.mapJobID=   @intJobID       
AND         
 GenFMLA.Field16='Closed'         
AND         
 GenFMLA.mapRecordType='FML'            
AND EXISTS (SELECT mapRecordID from ArchiveDataIOGenericFMLA WHERE mapJobID=@intJobID AND KeyField1=GenFMLA.KeyField1 AND Field16='Closed')    
           
             
             
SET @iRowCount = @@ROWCOUNT                                
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                   
  
  
  
  
SET @varLogMsg = 'Error Open, Cancelled Leaves which have had a status other than cancelled in the past.'     
  
              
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