create procedure [dbo].[sp_CustomTrackChange_Schuylkill_C04]                    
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
	This Proc will update the Employee and Benefit Status Codes/Dates for BSwift Schuylkill C04 FSA C04 (Job 1763)     
	Also Terms dates which are no longer > run date are removed from the file    
                    
Returns : None                      
                      
Authors : G Finn  11/17/2011                  
                      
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
                      
 SET  @intClientID  = 7021                   
 SET  @intJobID    = 1763                 
 SET  @intJobRunLogID  = -1                      
 SET  @intTestMode   = 0                   
 SET  @intAuditMode  = 0                      
 SET  @intTrackChanges = 1                      
*/                      
                      
BEGIN TRY                       
SET @varStoredProc = 'sp_CustomTrackChange_Schuylkill_C04'                      
                       
IF (@intTrackChanges=1)                  
  
BEGIN                       
                


						/**************************************************  
							 Update Employee Status Codes/Change Dates
						******************************************************/
                     
SET @varLogMsg = 'Update Employee Status Codes/Change Dates'                       
                      
  UPDATE                       
   Gen      
  SET      
   Gen.Field25 =  
      CASE   
       WHEN Gen.mapActionCode='N' THEN 'N'   
       WHEN (Gen.mapActionCode='A' AND Gen.Field39='1' AND Arc.Field39='0') THEN 'A'   
       ELSE Gen.Field25   
      END ,  
   Gen.Field26 =  
      CASE   
       WHEN Gen.mapActionCode='N' THEN CONVERT(VARCHAR(8),ME.HireDate,112)  
       WHEN Gen.mapActionCode='A' AND Gen.Field39='1' AND Arc.Field39='0' THEN CONVERT(VARCHAR(8),[dbo].[mapMax3Date](ME.HireDate,ME.ReHireDate, ME.LOAEndDate),112)  
       ELSE Gen.Field26 END   
  FROM     
   DataIOGenericBSWIFT Gen     
  LEFT JOIN  
   ArchiveDataIOGenericBSWIFT Arc   ON Gen.KeyField1=Arc.KeyField1 AND Gen.KeyField2=Arc.KeyField2 AND Gen.KeyField3=Arc.KeyField3 AND Gen.mapJobID=Arc.mapJobID   
  INNER JOIN   
   DataIOMember ME  ON ME.MemberId=Gen.KeyField1 AND ME.mapJobID=Gen.mapJobID   
  WHERE           
   Gen.mapJobID = @intJobID       
  AND  
   Gen.mapActionCode IS NOT NULL   
     
       
SET @iRowCount = @@ROWCOUNT                
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                
                
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                          
     
     					/**************************************************  
							 Update Benefit Status Codes/Effective Dates
						******************************************************/
     
SET @varLogMsg = 'Update Benefit Status Codes/Effective Dates'                       
                      
  UPDATE                       
   Gen      
  SET      
   Gen.Field31 =  
      CASE   
       WHEN  Gen.mapActionCode='N' THEN 'N'   
       WHEN (Gen.mapActionCode='A' AND Gen.Field39='1' AND (Gen.Field40 <> Arc.Field40 OR Gen.Field41 <> Arc.Field41) ) THEN 'A'   
       ELSE Gen.Field31  
      END ,  
   Gen.Field32 =  
      CASE   
       WHEN Gen.mapActionCode='N' AND Gen.Field39='1' THEN CONVERT(VARCHAR(8),MC.CoverageBeginDate,112)  
       WHEN (Gen.mapActionCode='A' AND Gen.Field39='1' AND (Gen.Field40 <> Arc.Field40 OR Gen.Field41 <> Arc.Field41) ) THEN CONVERT(VARCHAR(8),MC.CoverageChangeDate,112)  
       ELSE Gen.Field32 END   
  FROM     
   DataIOGenericBSWIFT Gen     
  LEFT JOIN  
   ArchiveDataIOGenericBSWIFT Arc   ON Gen.KeyField1=Arc.KeyField1 AND Gen.KeyField2=Arc.KeyField2 AND Gen.KeyField3=Arc.KeyField3 AND Gen.mapJobID=Arc.mapJobID   
  INNER JOIN   
   DataIOMemberCoverage MC  ON MC.MemberId=Gen.KeyField1 AND MC.mapJobID=Gen.mapJobID AND MC.PlanId=Gen.KeyField2 AND MC.mapJobID=Gen.mapJobID and MC.mapErrorCode IS NULL  
  WHERE           
   Gen.mapJobID = @intJobID       
  AND  
   Gen.mapActionCode IS NOT NULL   
     
       
SET @iRowCount = @@ROWCOUNT                
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                
                
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                             
						 /**************************************************  
							 Remove terms which are no longer  > run date
						******************************************************/
     
     
SET @varLogMsg = 'Remove terms which are no longer  > run date (and not the first time it is on the file)'                       
                      
UPDATE                       
	Gen      
SET      
	mapErrorCode=99
FROM     
	DataIOGenericBSWIFT Gen     
WHERE           
	Gen.mapJobID = @intJobID       
AND  
	CAST(ISNULL(Gen.Field42,'31/12/9999') AS DATETIME) <= GetDate()  
AND
	Gen.mapActionCode <> 'N'   
       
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
