CREATE PROCEDURE stage.sp_CustomTrackChange_StMarys_P01                                              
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
Purpose : This SP will update Field1 to mapActionCode and Field20 for new records for St Marys Health Systems P01                                       
                                              
Returns : None                                              
                                              
Authors : Patrick Killalea 11/January/2013                                              
                                              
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
                                              
 SET  @intClientID  = 7044                                              
 SET  @intJobID    = 2769                                              
 SET  @intJobRunLogID  = -1                                              
 SET  @intTestMode   = 0                                              
 SET  @intAuditMode  = 0                                              
 SET  @intTrackChanges = 1                                              
*/                                              
                                   
                                             
BEGIN TRY                                              
SET @varStoredProc = 'sp_CustomTrackChange_StMarys_P01'                                              
                                    
IF (@intTrackChanges=1)                                              
BEGIN                                   
                                  
                                  
--Field1 (BNB-FC) with mapActionCode                              
SET @varLogMsg = 'Field1 (BNB-FC) with mapActionCode'                                    
        
UPDATE DataIOGenericbSwift        
        
SET Field1 = CASE WHEN mapActionCode = 'A' THEN 'A'            
      WHEN Field17 IS NOT NULL THEN 'S'        
      WHEN mapActionCode = 'C' THEN 'C'          
    END        
FROM DataIOGenericbSwift        
        
WHERE mapJobID = @intJobID                            
                                          
                    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg             
        
    
--Field17 (BNB-STOP DATE) with MC.TerminationDate when Terming                              
SET @varLogMsg = 'Field17 (BNB-STOP DATE) with MC.TerminationDate when Terming'                                    
        
UPDATE DataIOGenericbSwift        
        
SET Field17 = CONVERT(VARCHAR(20),MC.TerminationDate,112)    
FROM DataIOGenericbSwift DI       
INNER JOIN DataIOMemberCoverage MC ON DI.KeyField1 = MC.MemberID AND DI.Keyfield2 = MC.BenefitID AND DI.mapJobID = MC.mapJobID    
        
WHERE DI.mapJobID = @intJobID AND DI.mapActionCode = 'T'                            
                                          
                    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg         
        
        
--Field20 (BNB-CREATION-DATE) with AssignmentDate for new records                             
SET @varLogMsg = 'Field20 (BNB-CREATION-DATE) with AssignmentDate for new records'                                    
        
UPDATE DI        
SET Field20 = CONVERT(VARCHAR(20),ISNULL(MC.AssignmentDate,GetDate()),112)        
FROM DataIOGenericbSwift DI        
INNER JOIN DataIOMemberCoverage MC        
ON DI.KeyField1 = MC.MemberID        
AND DI.KeyField2 = MC.PlanID        
AND DI.mapJobID = MC.mapJobID        
AND MC.mapErrorCode IS NULL        
        
WHERE DI.mapJobID = @intJobID AND DI.mapActionCode = 'A'                         
                                             
END                                              
                                              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg           
        
                                              
END TRY                                              
                                              
 BEGIN CATCH                                              
                                              
                                              
                                             
      --Get the SP Name                                              
   SELECT @varSPName = OBJECT_NAME(@@PROCID)                                              
                                              
   -- Store the Error Message in the var                                              
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                              
                                              
   --This will Raise the Error with the SP Name :: Error Message Set Above                                              
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                              
                                              
   /*************************************************************************                                              
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                 *************************************************************************/                                              
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                              
                                              
                                              
   RAISERROR(@varMessage, 16, 1)                                              
       
 END CATCH; 

go
dba.stagetodbo
go
