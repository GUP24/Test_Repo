--Exec DBA.StageToDbo        
        
CREATE procedure [STAGE].[sp_ec_MisMatchCondition_CVSH04_eePersonStatusID]                
 @intJobsId       int,                
 @varErrorType      char(1) = Null,                
 @intPrintSQLOnly     int = 0                
                      
/******************************************************************                
Purpose :   This will check to see if the PersonStatusID is 4 or 14                
                   
                  
Inputs  :                      
                  
Returns :   None                
                
Author : Jeremy Gannaway                
                
History :                
              
Notes :                  
                
Sample :                
                
DECLARE @intJobsID    int                
DECLARE @varErrorType   as char(1)                
                
SET @intJobsID    = xxx                
SET @varErrorType   = Null                
                
EXEC  sp_ec_MisMatchCondition_CVSH04_eePersonStatusID @intJobsID, @varErrorType, @intPrintSQLOnly               
*******************************************************************/                
                
AS                
                
DECLARE @intmapErrorCodesID  int                
DECLARE @iErrNo     int                
DECLARE @iInternalReviewDflt int                
DECLARE @iExternalReviewDflt int                
                
DECLARE @cErrorTypeDflt   char(1)                
DECLARE @varSelect     varchar(8000)                
DECLARE @vcMsg      varchar(1000)                
                
SET NOCOUNT ON                
                
SELECT  @intmapErrorCodesID   =  mapErrorCodesID,                
  @varErrorType   =  ErrorTypeDefault                 
FROM  mapErrorCodes                  
WHERE  LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_MisMatchCondition_CVSH04_eePersonStatusID'                  
SET @varSelect =                  
 '                
 UPDATE  tn                
 SET  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '                
 FROM  DataInCVSLOA tn               
 INNER JOIN  dbo.PersonsCampus pc              
 ON tn.[SSN] = pc.[SSN]              
 WHERE tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND ((CAST(tn.[EmpStatus] AS INT) = 14 AND pc.[eePersonStatusID] <> 14) OR (CAST(tn.[EmpStatus] AS INT) = 4 AND pc.[eePersonStatusID] <> 4))        
 '                
                 
IF(@intPrintSQLOnly = 1)                
 PRINT @varSelect                
ELSE                
 EXEC(@varSelect)                
                
                 
IF @@ERROR != 0                
 BEGIN                
  SET @iErrNo = 1                
  GOTO ERRORHANDLER                
 END                
                
                
SET @varSelect =                  
 '                
 INSERT INTO mapErrors                
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''EmpStatus'', ''DataInCVSLOA'', Null,                 
   ''' + @varErrorType + ''', 0, 1                
 FROM  DataInCVSLOA AS tn                
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '                 
 '            
                  
IF(@intPrintSQLOnly = 1)                
 PRINT @varSelect                
ELSE                
 EXEC(@varSelect)                
                
IF @@ERROR != 0                
 BEGIN                
  SET @iErrNo = 2                
                
  GOTO ERRORHANDLER                
 END                
        
RETURN                
                
ERRORHANDLER:                
 SELECT @vcMsg =                 
  CASE @iErrNo                
   WHEN 1 THEN 'sp_ec_MisMatchCondition_CVSH04_eePersonStatusID :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect                
                
   WHEN 2 THEN 'sp_ec_MisMatchCondition_CVSH04_eePersonStatusID :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect                
  END                
                
 RAISERROR(@vcMsg, 16, 1)                
                
 RETURN 