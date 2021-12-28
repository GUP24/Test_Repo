CREATE PROCEDURE [stage].[sp_JobLogic_CVS_Caremark_P01]                              
      (                                  
       @intClientID    as int,                                   
       @intJobID      as int,   
       @intSystemID  as int,                                
       @intJobRunLogID  as int,                                
       @intTestMode    as int,                                  
       @intAuditMode    as int,                                  
       @intTrackChanges as int                                  
      )                                  
                                
                                
AS                                
                                
/******************************************************************                                
Purpose : This Proc will add spouse data for BSwift CVS Caremark P01 where PlanID = 65973 (Job 1603)                      
                              
Returns : None                                
                                
Authors : Patrick Killalea 13/June/2011                              
                                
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
                                
 SET  @intClientID  = 7007                               
 SET  @intJobID    = 1603                            
 SET  @intJobRunLogID  = -1                                
 SET  @intTestMode   = 0                             
 SET  @intAuditMode  = 0                                
 SET  @intTrackChanges = 1                                
*/                                
                                
BEGIN TRY                                 
SET @varStoredProc = 'sp_JobLogic_CVS_Caremark_P01'                                
                                 
IF (@intTrackChanges=1)                            
BEGIN                                 
                          
                          
                          
                                          
SET @varLogMsg = 'Add spouse data for BSwift CVS Caremark P01 where PlanID = 65973'                                 
                                
UPDATE                               
  DataIOGen              
  SET            
 Field15 =       
 CASE       
  WHEN MA.TobaccoUserFlag = 1 THEN 'Y'       
  WHEN MA.TobaccoUserFlag = 0 THEN 'N'      
  ELSE ''       
 END,      
       
 Field16 = ISNULL(CONVERT(VARCHAR(20),ME.BirthDate,101),'00/00/0000'),     
      
 Field24 = REPLACE(ME.SSN,'-',''),      
      
 Field25 = ME.NameLast,      
      
 Field26 = ME.NameFirst,      
       
 Field27 = UPPER(LEFT(ME.NameMiddle,1))       
      
  FROM        
   DataIOGeneric DataIOGen      
            
    INNER JOIN DataIOMember ME      
    ON ME.SubscriberID=DataIOGen.KeyField1        
    AND ME.RelationCode IN (7,8)          
 AND ME.mapJobID = DataIOGen.mapJobID      
 INNER JOIN DataIOMemberAdditionalInfo MA      
 ON ME.MemberID = MA.MemberID      
  WHERE        
   DataIOGen.mapJobID = 1603        
   AND DataIOGen.KeyField2 = 65973      
   AND ME.RelationCode IN (7,8)       
         
SET @iRowCount = @@ROWCOUNT                          
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                          
                          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                   
                                    
                            
END                            
                                
                              
END TRY                              
                              
 BEGIN CATCH                             
                              
                                 
                              
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
                             
                              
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