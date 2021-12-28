CREATE PROCEDURE [dbo].[sp_CustomTrackChange_SunshineHouse_C08] 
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
Purpose : This Proc will run job-specific Track Change Logic for BSwift Sunshine House C08 (Job 2903)                                          
                                                  
Returns : None                                                    
                                                    
Authors : Patrick Killalea 03/26/2013                                                  
                                                    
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
                                                    
 SET  @intClientID  = 7002                                                   
 SET  @intJobID    = 2903                                                
 SET  @intJobRunLogID  = -1                                                    
 SET  @intTestMode   = 0                                                 
 SET  @intAuditMode  = 0                                                    
 SET  @intTrackChanges = 0                                                    
*/                                                    
                                                    
BEGIN TRY                                                     
SET @varStoredProc = 'sp_CustomTrackChange_SunshineHouse_C08'                                                    
          
IF (@intTrackChanges=1)                                                
BEGIN                                    
                                              
      
--Update Field2 with Action Code                                           
SET @varLogMsg = 'Update Field2 with Action Code'                                                     
                                 
UPDATE DataIOGenericBSWIFT                 
                                                  
SET Field2 = CASE                    
    WHEN DI.mapActionCode = 'N' AND DI.Field11 = 'E'                    
    THEN '01'                    
    WHEN DI.mapActionCode = 'N' AND DI.Field11 != 'E'                    
    THEN '02'               
    WHEN DI.mapActionCode = 'T' AND DI.Field11 = 'E'                    
    THEN '03'                    
    WHEN DI.mapActionCode = 'T' AND DI.Field11 != 'E'                    
    THEN '06'                    
   END                  
                    
FROM DataIOGenericBSWIFT DI                    
WHERE DI.mapJobID = @intJobID                     
AND DI.mapActionCode IN ('N','T')                                     
                                              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                             
              
                     
--Update Field33 with Action Code for Terms                                           
SET @varLogMsg = 'Update Field33 with Action Code for Terms'                                                     
                                 
UPDATE DataIOGenericBSWIFT                      
                                                  
SET Field33 = '03'                 
               
FROM DataIOGenericBSWIFT DI                    
WHERE DI.mapJobID = @intJobID                     
AND DI.mapActionCode = 'T'                                    
                                              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                    
                  
                  
--Update Field44 with NULL where Field2 is not 03 or 04                                          
SET @varLogMsg = 'Update Field44 with NULL where Field2 is not 03 or 04'                                                     
                                 
UPDATE DataIOGenericBSWIFT                      
                                                  
SET Field44 = NULL                
              
FROM DataIOGenericBSWIFT DI                    
WHERE DI.mapJobID = @intJobID                     
AND DI.Field2 NOT IN ('03','04')                                  
                                              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                    
                  
                  
--Update Field52 with NULL where Field2 is not 03 or 04                                           
SET @varLogMsg = 'Update Field52 with NULL where Field2 is not 03 or 04'                                                     
                                 
UPDATE DataIOGenericBSWIFT                      
                                                  
SET Field52 = NULL                
              
FROM DataIOGenericBSWIFT DI                    
WHERE DI.mapJobID = @intJobID                     
AND DI.Field2 NOT IN ('03','04')                                   
                                              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                    
                  
                       
--Update Field60 with NULL where Field2 is not 03 or 04                                         
SET @varLogMsg = 'Update Field60 where Field2 is not 03 or 04'                                                     
            
UPDATE DataIOGenericBSWIFT                      
                                                  
SET Field60 = NULL                
              
FROM DataIOGenericBSWIFT DI                    
WHERE DI.mapJobID = @intJobID                     
AND DI.Field2 NOT IN ('03','04')                                    
                                              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg              
                     
                     
--Update Field100 to report Dependants when an Employee Terms                            
SET @varLogMsg = 'Update Field100 to report Dependants when an Employee Terms'                                                     
                      
UPDATE DEP           
                                                  
SET Field100 = 'REPORT'                    
                    
FROM DataIOGenericBSWIFT DEP                    
INNER JOIN DataIOGenericBSWIFT EE                    
ON EE.Keyfield1 = DEP.Keyfield1                    
AND EE.mapJobID = DEP.mapJobID                    
WHERE EE.mapJobID = @intJobID              
AND EE.Field2 = '03'                    
                                              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                       
                    
          
--Update Field2 to 06 ActionCode for Dependants when an Employee Terms                            
SET @varLogMsg = 'Update Field2 to 06 ActionCode for Dependants when an Employee Terms'                                                     
                                 
UPDATE DEP                    
                                                  
SET Field2 = '06'                    
                    
FROM DataIOGenericBSWIFT DEP                    
INNER JOIN DataIOGenericBSWIFT EE                    
ON EE.Keyfield1 = DEP.Keyfield1                    
AND EE.mapJobID = DEP.mapJobID                    
WHERE EE.mapJobID = @intJobID              
AND EE.Field2 = '03'           
AND DEP.mapRecordType = 'DEP'             
                                              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg           
          
                    
--Update Field100 to report Employee when a Dependant Terms                                           
SET @varLogMsg = 'Update Field100 to report Employee when a Dependant Terms'                                                     
                                 
UPDATE EE                      
                                                  
SET Field100 = 'REPORT'                    
                    
FROM DataIOGenericBSWIFT EE                    
INNER JOIN DataIOGenericBSWIFT DEP                    
ON DEP.Keyfield1 = EE.Keyfield1                    
AND DEP.mapJobID = EE.mapJobID                    
WHERE DEP.mapJobID = @intJobID                                        
AND DEP.Field2 = '06'                    
AND EE.Field11 = 'E'                    
                                              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg           
        
        
/*--------------------------------------------------------------------------------------        
This feed requires us to NULL fields when Field2 has a certain code. This is done here.        
--------------------------------------------------------------------------------------*/           
        
--Update Field7 to NULL where Field2 is not 06 (DEP Only)                           
SET @varLogMsg = 'Update Field7 to NULL where Field2 is not 06'                                                     
                                 
UPDATE DEP                    
                                                  
SET Field7 = NULL                   
         
FROM DataIOGenericBSWIFT DEP                             
WHERE DEP.mapJobID = @intJobID              
AND DEP.Field2 != '06'           
AND DEP.mapRecordType = 'DEP'          
    
        
--Update Fields 13,15,16,17,18,19 to NULL where Field2 = '02'                          
SET @varLogMsg = 'Update Fields 13,15,16,17,18,19 to NULL where Field2 = 02'                              
                                 
UPDATE DI                    
                                                  
SET Field13 = NULL,     
 Field15 = NULL,       
 Field16 = NULL,        
 Field17 = NULL,        
 Field18 = NULL,        
 Field19 = NULL             
                    
FROM DataIOGenericBSWIFT DI                             
WHERE DI.mapJobID = @intJobID       
AND DI.Field2 = '02'           
                 
                 
--Update Fields 28,29,31,32,33,44,45,46,47,52,53,54,55,60,61,62,63 to NULL where Field2 NOT IN (03,06)                          
SET @varLogMsg = 'Update Fields 28,29,31,32,33,44,45,46,47,52,53,54,55,60,61,62,63 to NULL where Field2 NOT IN (03,06)'                                                     
                                 
UPDATE DI                    
                                                  
SET Field28 = NULL,        
 Field29 = NULL,        
 Field31 = NULL,        
 Field32 = NULL,        
 Field33 = NULL,        
 Field44 = NULL,        
 Field45 = NULL,        
 Field46 = NULL,        
 Field47 = NULL,        
 Field52 = NULL,         
 Field53 = NULL,        
 Field54 = NULL,        
 Field55 = NULL,        
 Field60 = NULL,        
 Field61 = NULL,         
 Field62 = NULL,         
 Field63 = NULL                  
                    
FROM DataIOGenericBSWIFT DI                             
WHERE DI.mapJobID = @intJobID              
AND DI.Field2 NOT IN ('03','06')                    
                                  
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
