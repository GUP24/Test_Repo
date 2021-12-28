CREATE PROCEDURE stage.sp_CustomTrackChange_BelcanC03                              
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
Purpose : This Proc will run job-specific Track Change Logic for BSwift Belcan C03 (Job 1570/1616)                      
                              
Returns :   None                                
                                
Authors : Patrick Killalea 14/July/2011                              
                                
History:  Patrick Killalea 05/January/2012
			Update records with 2012 date for field 19                               
                                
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
                                
 SET  @intClientID  = 7004                               
 SET  @intJobID    = 1546                            
 SET  @intJobRunLogID  = -1                                
 SET  @intTestMode   = 0                             
 SET  @intAuditMode  = 0                                
 SET  @intTrackChanges = 0                                
*/                                
                                
BEGIN TRY                                 
SET @varStoredProc = 'sp_CustomTrackChange_BelcanC03'                                
                                 
IF (@intTrackChanges=1)                            
BEGIN                                 
                          
--Update records with 2012                       
SET @varLogMsg = 'Update records with 2012'                                 
                                
UPDATE                           
 DataIOGEN                      
SET                      
  Field19  = '2012' 
FROM DataIOGeneric DataIOGEN                         
WHERE                           
mapJobID = @intJobID                            
                          
--Update records which are termed with real time data rather than old archived data                       
SET @varLogMsg = 'Update Terminated Employee Data'                                 
                                
UPDATE                           
 DataIOGEN                      
SET                      
  Field3  = ME.[NameFirst]      
  ,Field4  = ME.[NameMiddle]                     
  ,Field5  = ME.[NameLast]                                             
  ,Field6  = ME.[Address1]                        
  ,Field7  = ME.[Address2]                        
  ,Field8  = ME.[City]                         
  ,Field9  = ME.[State]                       
  ,Field10  = REPLACE(ME.[Zip],'-','')               
  ,Field11 = ME.[HomePhone]       
  ,Field12  = REPLACE(ME.[SSN] ,'-','')        
  ,Field17=CONVERT(VARCHAR(20),ME.TerminationDate,101)        
                   
FROM DataIOGeneric DataIOGEN                      
INNER JOIN vw_DataIOMember_TerminationDates ME               
ON DataIOGEN.mapJobId = ME.mapJobId AND DataIOGEN.KeyField1 = ME.MemberId                      
WHERE                           
 DataIOGEN.mapActionCode='T' AND DataIOGEN.mapJobID = @intJobID                          
                            
                          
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
