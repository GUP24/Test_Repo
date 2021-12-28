CREATE PROCEDURE stage.sp_CustomTrackChange_bSwift_Oberweis_eEnroll2      
      (                                                        
       @intClientID    as int,                                                        
       @intJobID      as int,                                                        
       @intJobRunLogID  as int,                                                        
       @intTestMode    as int,                                                        
       @intAuditMode    as int,                                                        
       @intTrackChanges as int                                                        
      )                                                        
                                                        
                                                        
AS                                                      
                                                    
--EXEC DBA.STAGETODBO                                                        
                                                        
                             
/******************************************************************                                  
Purpose : This proc will update a records ActionCode where MemberID has changed from Archive              
   Update Term reason for DC          
   Error out new records where all their Plans have Term'd                         
                       
Inputs  :   ClientID                                  
   JobID                                  
   LoadLogID                                  
   TestMode                                  
   AuditMode                                  
   TrackChanges                                  
                                    
Returns :   None                                  
                                  
Authors : Patrick Killalea   12/15/2011                                  
                                  
History : P Killalea 02/21/2012        
   Added logic to error out new records where all their Plans have Term'd                               
                                  
Notes :                                  
                                  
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
                                                        
 SET  @intClientID  = 7006                                                        
 SET  @intJobID    = 1752                      
 SET  @intJobRunLogID  = -1                                                        
 SET  @intTestMode   = 0                                                        
 SET  @intAuditMode  = 0                               
 SET  @intTrackChanges = 1                                                        
*/                            
                                             
                                                       
BEGIN TRY                                                   
SET @varStoredProc = 'sp_CustomTrackChange_bSwift_Oberweis_eEnroll2'                                                        
                                              
IF (@intTrackChanges=1)                                                        
        
BEGIN                                             
                                            
                                            
--Update MemberID                              
                  
SET @varLogMsg = 'Update MemberID'                                  
                                  
Update DataIO                              
SET                              
mapActionCode = 'ECC',                            
DataIO.NewMemberID = Archive.EEMemberID                             
                              
FROM DataIOeEnroll DataIO                              
INNER JOIN ArchiveDataIOeEnroll Archive                              
ON DataIO.MemberID = Archive.MemberID                              
AND DataIO.MapJobID = Archive.MapJobID                                       
                              
WHERE DataIO.EEMemberID != Archive.EEMemberID                              
AND DataIO.MapJobID = @intJobID                             
               
          
--Error out new records where all their Plans have Term'd        
        
UPDATE DataIOeEnroll         
        
SET mapErrorCode = '75'        
        
FROM       
DataIOeEnroll DataIO        
       
WHERE NOT EXISTS (SELECT * FROM DataIOMemberCoverage WHERE PlanID IN (72095,72721,72096,72722,73032,72097)        
      AND MemberId = DataIO.MemberID AND  mapErrorCode IS NULL AND mapJobID = @intJobID         
      AND TERMINATIONDATE > DATEADD(DAY,10,GETDATE())        
      )        
AND DataIO.mapJobID = @intJobID         
AND DataIO.mapActionCode = 'N'          
AND DataIO.PolicyNumber = 209740        
       
          
                      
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
    Log Error and Conclude Job Logging to mapDataProcessorMonitor               *************************************************************************/                                                        
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                   
                                                        
                                                        
   RAISERROR(@varMessage, 16, 1)                                                        
                                                        
 END CATCH; 

go
dba.stagetodbo
go
