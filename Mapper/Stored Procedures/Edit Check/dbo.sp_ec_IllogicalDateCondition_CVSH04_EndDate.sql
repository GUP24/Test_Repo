--Exec DBA.StageToDbo          
          
CREATE procedure [STAGE].[sp_ec_IllogicalDateCondition_CVSH04_EndDate]                  
 @intJobsId       int,                  
 @varErrorType      char(1) = Null,                  
 @intPrintSQLOnly     int = 0                  
                        
/******************************************************************                  
Purpose :   This will check to see if any of the end dates in DataInCVSLOA  
   are future effective.                     
                    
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
                  
EXEC  sp_ec_IllogicalDateCondition_CVSH04_EndDate @intJobsID, @varErrorType, @intPrintSQLOnly                 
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
WHERE  LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_IllogicalDateCondition_CVSH04_EndDate'                    
SET @varSelect =                    
 '                  
 UPDATE  tn                  
 SET  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '                  
 FROM  DataInCVSLOA tn            
 WHERE tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                  
 AND (Convert(datetime, BasCovEndDt) > getDate()  
	OR Convert(datetime, BasADDCovEndDt) > getDate()  
	OR Convert(datetime, SupCovEndDt) > getDate()  
	OR Convert(datetime, SuppADDCovEndDt) > getDate()  
	OR Convert(datetime, SupSpCovEndDt) > getDate()  
	OR Convert(datetime, SupChCovEndDt) > getDate()  
	OR Convert(datetime, STD3ZEndDt) > getDate()  
	OR Convert(datetime, STD30EndDt) > getDate()  
	OR Convert(datetime, LTDEndDt) > getDate())
 AND tn.[ErrorFlag] IS NULL'                  
                   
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
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''BasCovEndDt'', ''DataInCVSLOA'', Null,                   
   ''' + @varErrorType + ''', 0, 1                  
 FROM  DataInCVSLOA AS tn                  
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                  
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '   
 AND Convert(datetime, BasCovEndDt) > getDate()                  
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
   
   
 SET @varSelect =                    
 '                  
 INSERT INTO mapErrors                  
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''BasADDCovEndDt'', ''DataInCVSLOA'', Null,                   
   ''' + @varErrorType + ''', 0, 1                  
 FROM  DataInCVSLOA AS tn                  
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                  
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '   
 AND Convert(datetime, BasADDCovEndDt) > getDate()                  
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
   
   
 SET @varSelect =                    
 '                  
 INSERT INTO mapErrors                  
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''SupCovEndDt'', ''DataInCVSLOA'', Null,                   
   ''' + @varErrorType + ''', 0, 1                  
 FROM  DataInCVSLOA AS tn                  
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                  
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '   
 AND Convert(datetime, SupCovEndDt) > getDate()                  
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
   
   
 SET @varSelect =                    
 '                  
 INSERT INTO mapErrors                  
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''SuppADDCovEndDt'', ''DataInCVSLOA'', Null,                   
   ''' + @varErrorType + ''', 0, 1                  
 FROM  DataInCVSLOA AS tn                  
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                  
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '   
 AND Convert(datetime, SuppADDCovEndDt) > getDate()                  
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
   
   
 SET @varSelect =                    
 '                  
 INSERT INTO mapErrors                  
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''SupSpCovEndDt'', ''DataInCVSLOA'', Null,                   
   ''' + @varErrorType + ''', 0, 1                  
 FROM  DataInCVSLOA AS tn                  
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                  
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '   
 AND Convert(datetime, SupSpCovEndDt) > getDate()                  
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
   
   
 SET @varSelect =                    
 '                  
 INSERT INTO mapErrors                  
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''SupChCovEndDt'', ''DataInCVSLOA'', Null,                   
   ''' + @varErrorType + ''', 0, 1                  
 FROM  DataInCVSLOA AS tn                  
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                  
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '   
 AND Convert(datetime, SupChCovEndDt) > getDate()                  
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
   
   
 SET @varSelect =                    
 '                  
 INSERT INTO mapErrors                  
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''STD3ZEndDt'', ''DataInCVSLOA'', Null,                   
   ''' + @varErrorType + ''', 0, 1                  
 FROM  DataInCVSLOA AS tn                  
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                  
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '   
 AND Convert(datetime, STD3ZEndDt) > getDate()                  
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
   
   
 SET @varSelect =                    
 '                  
 INSERT INTO mapErrors                  
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''STD30EndDt'', ''DataInCVSLOA'', Null,                   
   ''' + @varErrorType + ''', 0, 1                  
 FROM  DataInCVSLOA AS tn                  
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                  
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '   
 AND Convert(datetime, STD30EndDt) > getDate()                  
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
   
   
 SET @varSelect =                    
 '                  
 INSERT INTO mapErrors                  
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''LTDEndDt'', ''DataInCVSLOA'', Null,                   
   ''' + @varErrorType + ''', 0, 1                  
 FROM  DataInCVSLOA AS tn                  
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                  
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '   
 AND Convert(datetime, LTDEndDt) > getDate()                  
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
  
  
          
RETURN                  
                  
ERRORHANDLER:                  
 SELECT @vcMsg =                   
  CASE @iErrNo                  
   WHEN 1 THEN 'sp_ec_IllogicalDateCondition_CVSH04_EndDate :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect                  
                  
   WHEN 2 THEN 'sp_ec_IllogicalDateCondition_CVSH04_EndDate :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect                  
  END                  
                  
 RAISERROR(@vcMsg, 16, 1)                  
                  
 RETURN 