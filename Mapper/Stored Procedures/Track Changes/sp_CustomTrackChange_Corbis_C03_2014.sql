CREATE PROCEDURE [dbo].[sp_CustomTrackChange_Corbis_C03_2014]   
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
Purpose :                                                                               
                                                  
Returns : None                                                  
                                                  
Authors : Patrick Killalea 08/21/2013                                                
                                                  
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
                                                  
 SET  @intClientID  = 7049                                                  
 SET  @intJobID    = 3042                                                  
 SET  @intJobRunLogID  = -1                                                  
 SET  @intTestMode   = 0                                                  
 SET  @intAuditMode  = 0                                                  
 SET  @intTrackChanges = 1                                                  
*/                                                  
                                       
                                                 
BEGIN TRY                                                  
SET @varStoredProc = 'sp_CustomTrackChange_Corbis_C03_2014'                                                  
                                        
IF (@intTrackChanges=1)                                                  
BEGIN                  
                                      
                                      
--Update Term Dates                                
SET @varLogMsg = 'Update field1 with 1 and first 3 chars of StatusCode to TRX if their coverage is termed'                                        
                                      
UPDATE        
 DataIOGen                                      
 SET                                 
 Field19 = CASE WHEN MC.PlanID = 107768 AND MC.TerminationDate < '02/01/2014 ' --CONVERT(VARCHAR(20),DATEADD(MILLISECOND, -3,DATEADD(YEAR, DATEDIFF(YEAR, 0, GETDATE()) + 1, 0)),101)            
   THEN CONVERT(VARCHAR(20),MC.TerminationDate,101)          
  END,                                     
 Field25 = CASE WHEN MC.PlanID = 107767 AND MC.TerminationDate < '02/01/2014 ' --CONVERT(VARCHAR(20),DATEADD(MILLISECOND, -3,DATEADD(YEAR, DATEDIFF(YEAR, 0, GETDATE()) + 1, 0)),101)            
   THEN CONVERT(VARCHAR(20),MC.TerminationDate,101)           
  END                                    
FROM DataIOGenericBSWIFT DataIOGen           
INNER JOIN DataIOMemberCoverage MC ON DataIOGen.Keyfield1 = MC.MemberID AND DataIOGen.KeyField2 = MC.PlanID AND DataIOGen.mapJobID = MC.mapJobID          
WHERE                                                  
DataIOGen.mapActionCode = 'T'           
AND DataIOGen.mapJobID = @intJobID                                                                          
                                     
                                         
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
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                 *************************************************************************/                                                  
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                                  
                                                  

   RAISERROR(@varMessage, 16, 1)                                                  
                                                  
 END CATCH;   

go
dba.stagetodbo
go
