CREATE PROCEDURE stage.sp_CustomTrackChange_VCU_CustomReport                                                    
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
Update the DataIOGenericFMLA table to exclude Closed BAS/FMLA Data Which has alredy been sent on the file   (Job Id# 2032)                                          
Update Record Count for Trailer                          
Error Closed Claims over 60 days old            
                                                   
Returns : None                                                    
                                                    
Authors : P Killalea 06/April/2012                               
                                                    
History:                                                    
                                                   
                                                    
Notes:                                                    
                                                    
*******************************************************************/                                                    
                                                    
                                                    
DECLARE @varStoredProc   varchar(200)                                                    
DECLARE @varLogMsg    varchar(500)                                                    
                                            
DECLARE @varSPName  varchar(200)                                                    
DECLARE @varMessage  varchar(200)                                                    
DECLARE @iRowCount INT                   
DECLARE @vcRegValue   varchar(255)              
DECLARE @BASFML_ReportClosedForNDays INT                                             
/*                                                    
 DECLARE @intClientID  int                                                    
 DECLARE @intJobID   int                                                    
 DECLARE @intJobRunLogID  int                                                    
 DECLARE @intTestMode  int                                                    
 DECLARE @intAuditMode  int                                                    
 DECLARE @intTrackChanges int                                                    
                                                    
 SET  @intClientID  = 22032                                                    
 SET  @intJobID    = 2032                                                 
 SET  @intJobRunLogID  = -1                                                    
 SET  @intTestMode   = 0                                                    
 SET  @intAuditMode  = 0                                                    
 SET  @intTrackChanges = 1                                                    
*/                                        
                                                    
BEGIN TRY                                   
SET @varStoredProc = 'sp_CustomTrackChange_VCU_CustomReport'                         
                                                    
IF (@intTrackChanges=1)                    
BEGIN                          
        
        
/******************************************************************                                          
  Update FML Closed Claims Dates from the Archive                  
*******************************************************************/         
        
SET @varLogMsg = 'Update FML Closed Claims Dates from the Archive '           
        
UPDATE DataIOGenericFMLA        
   SET         
EventClaimCloseDate= Arc.EventClaimCloseDate,                            
Field46  = REPLACE(CONVERT(VARCHAR(10), Arc.EventClaimCloseDate  ,101) ,'/','')                                                                           
FROM DataIOGenericFMLA GEN                                          
INNER JOIN ArchiveDataIOGenericFMLA ARC                                                      
  ON GEN.EventClaimID= ARC.EventClaimID        
  AND GEN.mapJobID = ARC.mapJobID        
WHERE GEN.mapJobID = @intJobID                                          
AND GEN.EventClaimStatus='Closed'        
AND ARC.EventClaimStatus='Closed'         
AND Gen.mapRecordType='FML'      
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg             
            
/******************************************************************                                          
  Update Closed Claims                    
*******************************************************************/                                                         
SET @varLogMsg = 'Error Closed Claims over 60 days old'                                                         
SET @vcRegValue = NULL            
                                                        
EXEC sp_mapGetDBRegValue @intClientID,                                          
       @intJobID,                                                         
       'BASFML_ReportClosedForNDays',                                                        
       @vcRegValue OUTPUT                                                        
                                     
IF (@vcRegValue IS NOT NULL)                                                    
                                         
BEGIN                                                        
  UPDATE DataIOGenericFMLA            
    SET           
  mapErrorCode =           
  CASE WHEN (DATEADD(day,CAST(@vcRegValue AS INT) , EventClaimCloseDate)<= GetDate()) THEN          
  99 ELSE NULL          
  END          
           
                                    
 FROM DataIOGenericFMLA           
 WHERE mapJobID = @intJobID                                            
 AND EventClaimStatus='Closed'          
          
          
END          
          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
          
          
/*****************************************************************                                                                                            
  Update Record Count                                                                                      
*******************************************************************/                       
                        
SET @varLogMsg = 'Update Record Count'                                   
                                   
UPDATE                             
 DataIOGenericFMLA                                        
SET                             
 Field2 = (SELECT COUNT(*) FROM DataIOGenericFMLA WHERE mapJobID = @intJobID AND mapRecordType IN ('BAS','FML'))                            
WHERE                             
 mapJobID=   @intJobID                                    
AND             
 mapRecordType = 'T'                         
                        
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
