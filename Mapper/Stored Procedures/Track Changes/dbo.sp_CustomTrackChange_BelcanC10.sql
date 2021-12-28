CREATE PROCEDURE stage.sp_CustomTrackChange_BelcanC10   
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
Purpose : This Proc will run update the Termination Date for Field15 of the Belcan C10    
    Error a specific employee per Dawns request                         
                                      
Returns :   None                                        
                                        
Authors : Patrick Killalea 03/Jan/2014                                    
                                        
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
                                        
 SET  @intClientID  = 7006                                       
 SET  @intJobID    = 3189                                    
 SET  @intJobRunLogID  = -1                                        
 SET  @intTestMode   = 0                                     
 SET  @intAuditMode  = 0                                        
 SET  @intTrackChanges = 0                                        
*/                                        
                                        
BEGIN TRY                                         
SET @varStoredProc = 'sp_CustomTrackChange_BelcanC10'                                        
                                         
IF (@intTrackChanges=1)                                    
BEGIN                                         
                                  
                                  
                                  
                                  
--Update Term Date                             
SET @varLogMsg = 'Update Term Date'                                         
                                        
UPDATE                                   
 DataIOGEN                              
SET                                   
  Field15= CASE WHEN MC.CoverageEndDate < DATEADD(d,30,Getdate())      
    THEN CONVERT(VARCHAR(20),MC.CoverageEndDate,101)                
    ELSE NULL      
     END      
        
FROM DataIOGenericBSwift DataIOGEN                              
INNER JOIN DataIOMemberCoverage MC                       
ON DataIOGEN.mapJobId = MC.mapJobId AND DataIOGEN.KeyField1 = MC.MemberId AND DataIOGEN.Keyfield2 = MC.PlanID        
WHERE                                   
DataIOGEN.mapJobID = @intJobID AND MC.mapErrorCode IS NULL                                                               
                                  
                                  
SET @iRowCount = @@ROWCOUNT                                  
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                        
                                  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg              
  
  
  
--Error a specific employee per Dawns request                             
SET @varLogMsg = 'Error a specific employee per Dawns request'                                         
                                        
UPDATE                                   
 DataIOGEN                              
SET                                   
  mapErrorCode = 72   
                           
FROM DataIOGenericBSwift DataIOGEN                                 
WHERE                                   
DataIOGEN.mapJobID = @intJobID AND DataIOGEN.mapErrorCode IS NULL  AND DataIOGEN.KeyField1 = 3455954  
                                                             
                                  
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
