CREATE PROCEDURE [dbo].[sp_CustomTrackChange_Belcan_P01_Payroll_2015_OLD]                                                                        
      (                                                                        
       @intClientID    as int,                                                                        
       @intJobID      as int,                                                                        
       @intJobRunLogID  as int,                                                                        
       @intTestMode    as int,                                                                        
       @intAuditMode    as int,                                                                        
       @intTrackChanges as int                                                                        
      )                                                                        
                                                                        
                                                                        
AS                                                                      
                                                                    
--EXEC                                                                         
                                                                        
/******************************************************************                                                                        
Purpose : Error records which have a ChoiceAmt and SubscriberCost of 0           
    Update term date on STOP (TC) records         
                                                                        
Returns : None                                                                        
                                                                        
Authors : Patrick Killalea 12/15/2014                                                                       
                                                                        
History:  Updated to error records who have a CoverageEndDate > 31 days in the future                                                                 
                                                                        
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
 SET  @intJobID    = 3645                                              
 SET  @intJobRunLogID  = -1                                                                        
 SET  @intTestMode   = 0                                                                        
 SET  @intAuditMode  = 0                                                 
 SET  @intTrackChanges = 1                                                    
*/                                  
                                                             
                                                                       
BEGIN TRY                                                                  
SET @varStoredProc = 'sp_CustomTrackChange_Belcan_P01_Payroll_2015'                                                   
                                                              
IF (@intTrackChanges=1)                                                                        
BEGIN                                                    
        
--Update term date on STOP (TC) records                                                  
SET @varLogMsg = 'Update term date on STOP (TC) records '                                                              
                                                            
UPDATE DataIOGen                                                            
SET Field4 = CONVERT(VARCHAR(20),DATEADD(DAY,-1,MC.CoverageChangeDate),112)       
FROM DataIOGenericBSWIFT DataIOGen          
INNER JOIN DataIOMemberCoverage MC ON DataIOGen.Keyfield1 = MC.MemberID AND DataIOGen.Keyfield2 = MC.PlanID AND DataIOGen.mapJobID = MC.mapJobID AND MC.mapErrorCode IS NULL                                                
WHERE DataIOGen.Field4 IS NULL        
 AND DataIOGen.mapActionCode = 'TC'            
 AND DataIOGen.mapJobID = @intJobID          
 AND ISNULL(MC.CoverageEndDate,'01/01/9999') > GETDATE()       
            
SET @iRowCount = @@ROWCOUNT                                                                        
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                               
                  
                                                            
--Error records which have a ChoiceAmt and SubscriberCost of 0                                                  
SET @varLogMsg = 'Error records which have a ChoiceAmt and SubscriberCost of 0'                                                              
                                                            
UPDATE DataIOGen                                                            
SET mapErrorCode = '49'              
FROM DataIOGenericBSWIFT DataIOGen                                                            
WHERE ISNULL(DataIOGen.Field62,'0.00') IN ('0','0.00') AND ISNULL(DataIOGen.Field63,'0.00') IN ('0','0.00')            
 AND DataIOGen.Field50 IN ('84634','84636','84637','84638','84639','84632','84631','84642','84643','84641','84645','84646','84644','84384')            
 --AND DataIOGen.mapActionCode NOT IN ('T','TC')    PK 1/5/2015          
 AND DataIOGen.mapActionCode IS NOT NULL              
 AND DataIOGen.mapJobID = @intJobID            
            
SET @iRowCount = @@ROWCOUNT                                                                        
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                   
    
    
--Error records which have a CoverageEndDate > 31 days into the future                                                 
SET @varLogMsg = 'Error records which have a CoverageEndDate > 31 days into the future'                                                              
                       
UPDATE DataIOGenericBSWIFT     
SET mapErrorCode = '18'    
WHERE ISNULL(CAST (Field4 AS DATE),GETDATE()) > DATEADD(DAY,31,GETDATE())    
 AND KeyField2 NOT IN ('142700','142699')    
 AND mapActionCode IS NOT NULL              
 AND mapJobID = @intJobID            
            
SET @iRowCount = @@ROWCOUNT                                                                        
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                 
                                    
END                                                                        
                                                                        
END TRY                                                                        
                                                                        
 BEGIN CATCH                                                                        
                                                                        
                                                
      --Get the SP name                                                                        
   SELECT @varSPName = object_name(@@procid)                       
                                                                        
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
