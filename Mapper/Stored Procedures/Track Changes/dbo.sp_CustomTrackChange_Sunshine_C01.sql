create procedure stage.sp_CustomTrackChange_Sunshine_C01      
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
Purpose : This Proc will run job-specific Track Change Logic for Sunshine C01      
      
Returns :   None        
        
Authors : Gaye Finn 03/22/2011      
        
History:  P Killalea 04/02/2012
			Added Logic to Update Field45 where Plan is Term'd but Member is receiving new Plan       
        
Notes:          
        
*******************************************************************/        
        
        
DECLARE @varStoredProc   varchar(200)        
DECLARE @varLogMsg    varchar(500)        
DECLARE @vcRegValue    varchar(255)        
DECLARE @varSPName  varchar(200)      
DECLARE @varMessage  varchar(200)      
    
/*        
 DECLARE @intClientID  int        
 DECLARE @intJobID   int        
 DECLARE @intJobRunLogID  int        
 DECLARE @intTestMode  int        
 DECLARE @intAuditMode  int        
 DECLARE @intTrackChanges int        
        
 SET  @intClientID  = 7002        
 SET  @intJobID    = 1499        
 SET  @intJobRunLogID  = -1        
 SET  @intTestMode   = 0     
 SET  @intAuditMode  = 0        
 SET  @intTrackChanges = 0        
*/        
        
 BEGIN TRY         
SET @varStoredProc = 'sp_CustomTrackChange_Sunshine_C01'        
         
IF (@intTrackChanges=1)    
BEGIN         
SET @varLogMsg = 'Update Coverage Start Date for Tier Changes based on Termed Dependants'         
        
--First check for Termed Dependants      
UPDATE DataIOGeneric_1     
SET     
 DataIOGeneric_1.Field44 =  CONVERT(VARCHAR(10), DATEADD(day,1,CAST(GenTermed.Field45 AS DATETIME)),112)     
FROM DataIOGeneric_1     
INNER JOIN    
  DataIOGeneric_1 GenTermed    
ON GenTermed.KeyField2 = DataIOGeneric_1.KeyField2 AND GenTermed.KeyField3=DataIOGeneric_1.KeyField3 AND GenTermed.Field9=DataIOGeneric_1.Field9 AND GenTermed.mapJobID = DataIOGeneric_1.mapJobID    
WHERE    
 DataIOGeneric_1.mapActionCode='C'    
AND    
 GenTermed.mapActionCode='T'    
AND    
 GenTermed.Field8='D'    
AND    
 DataIOGeneric_1.mapJobID = 1499    
    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg          
        
        
          
SET @varLogMsg = 'Update Coverage Start Date for Tier Changes based on New Dependants'         
        
--Check for New Dependants      
UPDATE DataIOGeneric_1     
SET     
 DataIOGeneric_1.Field44 = GenAdded.Field44    
FROM DataIOGeneric_1     
INNER JOIN    
  DataIOGeneric_1 GenAdded    
ON GenAdded.KeyField2 = DataIOGeneric_1.KeyField2 AND GenAdded.KeyField3=DataIOGeneric_1.KeyField3 AND GenAdded.Field9=DataIOGeneric_1.Field9 AND GenAdded.mapJobID = DataIOGeneric_1.mapJobID    
WHERE    
 DataIOGeneric_1.mapActionCode='C'    
AND    
 GenAdded.mapActionCode='N'    
AND    
 GenAdded.Field8='D'    
AND    
 DataIOGeneric_1.mapJobID = 1499    
    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg             


SET @varLogMsg = 'Update Coverage Start Date for Tier Changes based on New Dependants'         
        
--Update Field45 where Plan is Term'd but Member is receiving new Plan   
UPDATE TERM     
SET         
TERM.Field45 = DATEADD(DAY,-1,NEW.Field45) 
FROM DataIOGeneric_1  TERM 
INNER JOIN   DataIOGeneric_1  NEW 
ON NEW.KeyField1=TERM.KeyField1 AND NEW.KeyField3 = TERM.KeyField3 AND NEW.mapJobID <> TERM.mapJobID AND NEW.mapActionCode='N'

WHERE        
 TERM.mapActionCode='T'   
AND        
 TERM.mapJobID = 1499   
 AND
TERM.Field45 IS NULL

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
