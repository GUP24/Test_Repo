--Exec DBA.StageToDbo        
        
CREATE procedure [STAGE].[sp_ec_IllogicalDateCondition_CVSH04_PlanYearStartDate]                
 @intJobsId       int,                
 @varErrorType      char(1) = Null,
 @datePlanYear		varchar(10),                
 @intPrintSQLOnly     int = 0                
                      
/******************************************************************                
Purpose :   This will check to see if any of the Coverage Begin or End
			Dates are prior to 06/01/2009                   
                  
Inputs  :                      
                  
Returns :   None                
                
Author :	Jeremy Gannaway    08/16/2010	QC#91134            
                
History :                
              
Notes :                  
                
Sample :                
                
DECLARE @intJobsID    int                
DECLARE @varErrorType   as char(1)                
                
SET @intJobsID    = xxx                
SET @varErrorType   = Null                
                
EXEC  sp_ec_IllogicalDateCondition_CVSH04_PlanYearStartDate @intJobsID, @varErrorType, @intPrintSQLOnly               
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

/*************************************************************************        
 Get Error Code and Type
*************************************************************************/ 
SELECT  @intmapErrorCodesID   =  mapErrorCodesID,                
  @varErrorType   =  ErrorTypeDefault                 
FROM  mapErrorCodes                  
WHERE  LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_IllogicalDateCondition_CVSH04_PlanYearStartDate'                  

/*************************************************************************        
 Check to see if Coverage Begin or End Dates are prior to 06/01/2009
*************************************************************************/ 
SET @varSelect =                  
 '                
 UPDATE  tn                
 SET  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '                
 FROM  DataInCVSLOA tn          
 WHERE tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND (Convert(datetime, BasCovEndDt) < ''' + @datePlanYear + '''
	OR Convert(datetime, BasADDCovEndDt) < ''' + @datePlanYear + '''
	OR Convert(datetime, SupCovEndDt) < ''' + @datePlanYear + '''
	OR Convert(datetime, SuppADDCovEndDt) < ''' + @datePlanYear + '''
	OR Convert(datetime, SupSpCovEndDt) < ''' + @datePlanYear + '''
	OR Convert(datetime, SupChCovEndDt) < ''' + @datePlanYear + '''
	OR Convert(datetime, STD3ZEndDt) < ''' + @datePlanYear + '''
	OR Convert(datetime, STD30EndDt) < ''' + @datePlanYear + '''
	OR Convert(datetime, LTDEndDt) < ''' + @datePlanYear + '''
	OR Convert(datetime, BasCovEffDt) < ''' + @datePlanYear + '''
	OR Convert(datetime, BasADDCovEffDt) < ''' + @datePlanYear + '''
	OR Convert(datetime, SupCovEffDt) < ''' + @datePlanYear + '''
	OR Convert(datetime, SuppADDCovEffDt) < ''' + @datePlanYear + '''
	OR Convert(datetime, SupSpCovEffDt) < ''' + @datePlanYear + '''
	OR Convert(datetime, SupChCovEffDt) < ''' + @datePlanYear + '''
	OR Convert(datetime, STD3ZEffDt) < ''' + @datePlanYear + '''
	OR Convert(datetime, STD30EffDt) < ''' + @datePlanYear + '''
	OR Convert(datetime, LTDEffDt) < ''' + @datePlanYear + ''')
 AND tn.[ErrorFlag] IS NULL'                
                 
IF(@intPrintSQLOnly = 1)                
 PRINT @varSelect                
ELSE                
 EXEC(@varSelect)                
                
IF @@ERROR != 0                
 BEGIN                
  SET @iErrNo = 2                
  GOTO ERRORHANDLER                
 END
 
/*************************************************************************        
 Insert Errors where BasCovEndDt is prior to 06/01/2009
*************************************************************************/                
SET @varSelect =                  
 '                
 INSERT INTO mapErrors                
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''BasCovEndDt'', ''DataInCVSLOA'', Null,                 
   ''' + @varErrorType + ''', 0, 1                
 FROM  DataInCVSLOA AS tn                
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + ' 
 AND Convert(datetime, BasCovEndDt) < ''' + @datePlanYear + '''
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
 
/*************************************************************************        
 Insert Errors where BasADDCovEndDt is prior to 06/01/2009
*************************************************************************/  
 SET @varSelect =                  
 '                
 INSERT INTO mapErrors                
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''BasADDCovEndDt'', ''DataInCVSLOA'', Null,                 
   ''' + @varErrorType + ''', 0, 1                
 FROM  DataInCVSLOA AS tn                
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + ' 
 AND Convert(datetime, BasADDCovEndDt) < ''' + @datePlanYear + '''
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
 
/*************************************************************************        
 Insert Errors where SupCovEndDt is prior to 06/01/2009
*************************************************************************/  
 SET @varSelect =                  
 '                
 INSERT INTO mapErrors                
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''SupCovEndDt'', ''DataInCVSLOA'', Null,                 
   ''' + @varErrorType + ''', 0, 1                
 FROM  DataInCVSLOA AS tn                
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + ' 
 AND Convert(datetime, SupCovEndDt) < ''' + @datePlanYear + '''                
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
 
/*************************************************************************        
 Insert Errors where SuppADDCovEndDt is prior to 06/01/2009
*************************************************************************/  
 SET @varSelect =                  
 '                
 INSERT INTO mapErrors                
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''SuppADDCovEndDt'', ''DataInCVSLOA'', Null,                 
   ''' + @varErrorType + ''', 0, 1                
 FROM  DataInCVSLOA AS tn                
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + ' 
 AND Convert(datetime, SuppADDCovEndDt) < ''' + @datePlanYear + '''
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
 
/*************************************************************************        
 Insert Errors where SupSpCovEndDt is prior to 06/01/2009
*************************************************************************/   
 SET @varSelect =                  
 '                
 INSERT INTO mapErrors                
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''SupSpCovEndDt'', ''DataInCVSLOA'', Null,                 
   ''' + @varErrorType + ''', 0, 1                
 FROM  DataInCVSLOA AS tn                
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + ' 
 AND Convert(datetime, SupSpCovEndDt) < ''' + @datePlanYear + '''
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
 
/*************************************************************************        
 Insert Errors where SupChCovEndDt is prior to 06/01/2009
*************************************************************************/ 
 
 SET @varSelect =                  
 '                
 INSERT INTO mapErrors                
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''SupChCovEndDt'', ''DataInCVSLOA'', Null,                 
   ''' + @varErrorType + ''', 0, 1                
 FROM  DataInCVSLOA AS tn                
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + ' 
 AND Convert(datetime, SupChCovEndDt) < ''' + @datePlanYear + '''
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
 
/*************************************************************************        
 Insert Errors where STD3ZEndDt is prior to 06/01/2009
*************************************************************************/
 SET @varSelect =                  
 '                
 INSERT INTO mapErrors                
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''STD3ZEndDt'', ''DataInCVSLOA'', Null,                 
   ''' + @varErrorType + ''', 0, 1                
 FROM  DataInCVSLOA AS tn                
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + ' 
 AND Convert(datetime, STD3ZEndDt) < ''' + @datePlanYear + '''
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
 
/*************************************************************************        
 Insert Errors where STD30EndDt is prior to 06/01/2009
*************************************************************************/ 
 SET @varSelect =                  
 '                
 INSERT INTO mapErrors                
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''STD30EndDt'', ''DataInCVSLOA'', Null,                 
   ''' + @varErrorType + ''', 0, 1                
 FROM  DataInCVSLOA AS tn                
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + ' 
 AND Convert(datetime, STD30EndDt) < ''' + @datePlanYear + '''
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

/*************************************************************************        
 Insert Errors where LTDEndDt is prior to 06/01/2009
*************************************************************************/ 
 SET @varSelect =                  
 '                
 INSERT INTO mapErrors                
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''LTDEndDt'', ''DataInCVSLOA'', Null,                 
   ''' + @varErrorType + ''', 0, 1                
 FROM  DataInCVSLOA AS tn                
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + ' 
 AND Convert(datetime, LTDEndDt) < ''' + @datePlanYear + '''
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
        
/*---------------------------*/              

/*************************************************************************        
 Insert Errors where BasCovEffDt is prior to 06/01/2009
*************************************************************************/                
SET @varSelect =                  
 '                
 INSERT INTO mapErrors                
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''BasCovEffDt'', ''DataInCVSLOA'', Null,                 
   ''' + @varErrorType + ''', 0, 1                
 FROM  DataInCVSLOA AS tn                
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + ' 
 AND Convert(datetime, BasCovEffDt) < ''' + @datePlanYear + '''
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
 
/*************************************************************************        
 Insert Errors where BasADDCovEffDt is prior to 06/01/2009
*************************************************************************/  
 SET @varSelect =                  
 '                
 INSERT INTO mapErrors                
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''BasADDCovEffDt'', ''DataInCVSLOA'', Null,                 
   ''' + @varErrorType + ''', 0, 1                
 FROM  DataInCVSLOA AS tn                
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + ' 
 AND Convert(datetime, BasADDCovEffDt) < ''' + @datePlanYear + '''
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
 
/*************************************************************************        
 Insert Errors where SupCovEffDt is prior to 06/01/2009
*************************************************************************/  
 SET @varSelect =                  
 '                
 INSERT INTO mapErrors                
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''SupCovEffDt'', ''DataInCVSLOA'', Null,                 
   ''' + @varErrorType + ''', 0, 1                
 FROM  DataInCVSLOA AS tn                
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + ' 
 AND Convert(datetime, SupCovEffDt) < ''' + @datePlanYear + '''                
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
 
/*************************************************************************        
 Insert Errors where SuppADDCovEffDt is prior to 06/01/2009
*************************************************************************/  
 SET @varSelect =                  
 '                
 INSERT INTO mapErrors                
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''SuppADDCovEffDt'', ''DataInCVSLOA'', Null,                 
   ''' + @varErrorType + ''', 0, 1                
 FROM  DataInCVSLOA AS tn                
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + ' 
 AND Convert(datetime, SuppADDCovEffDt) < ''' + @datePlanYear + '''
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
 
/*************************************************************************        
 Insert Errors where SupSpCovEffDt is prior to 06/01/2009
*************************************************************************/   
 SET @varSelect =                  
 '                
 INSERT INTO mapErrors                
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''SupSpCovEffDt'', ''DataInCVSLOA'', Null,                 
   ''' + @varErrorType + ''', 0, 1                
 FROM  DataInCVSLOA AS tn                
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + ' 
 AND Convert(datetime, SupSpCovEffDt) < ''' + @datePlanYear + '''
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
 
/*************************************************************************        
 Insert Errors where SupChCovEffDt is prior to 06/01/2009
*************************************************************************/ 
 
 SET @varSelect =                  
 '                
 INSERT INTO mapErrors                
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''SupChCovEffDt'', ''DataInCVSLOA'', Null,                 
   ''' + @varErrorType + ''', 0, 1                
 FROM  DataInCVSLOA AS tn                
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + ' 
 AND Convert(datetime, SupChCovEffDt) < ''' + @datePlanYear + '''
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
 
/*************************************************************************        
 Insert Errors where STD3ZEffDt is prior to 06/01/2009
*************************************************************************/
 SET @varSelect =                  
 '                
 INSERT INTO mapErrors                
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''STD3ZEffDt'', ''DataInCVSLOA'', Null,                 
   ''' + @varErrorType + ''', 0, 1                
 FROM  DataInCVSLOA AS tn                
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + ' 
 AND Convert(datetime, STD3ZEffDt) < ''' + @datePlanYear + '''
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
 
/*************************************************************************        
 Insert Errors where STD30EffDt is prior to 06/01/2009
*************************************************************************/ 
 SET @varSelect =                  
 '                
 INSERT INTO mapErrors                
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''STD30EffDt'', ''DataInCVSLOA'', Null,                 
   ''' + @varErrorType + ''', 0, 1                
 FROM  DataInCVSLOA AS tn                
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + ' 
 AND Convert(datetime, STD30EffDt) < ''' + @datePlanYear + '''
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

/*************************************************************************        
 Insert Errors where LTDEffDt is prior to 06/01/2009
*************************************************************************/ 
 SET @varSelect =                  
 '                
 INSERT INTO mapErrors                
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''LTDEffDt'', ''DataInCVSLOA'', Null,                 
   ''' + @varErrorType + ''', 0, 1                
 FROM  DataInCVSLOA AS tn                
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '                
 AND  tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + ' 
 AND Convert(datetime, LTDEffDt) < ''' + @datePlanYear + '''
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
   WHEN 1 THEN 'sp_ec_IllogicalDateCondition_CVSH04_PlanYearStartDate :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect                
                
   WHEN 2 THEN 'sp_ec_IllogicalDateCondition_CVSH04_PlanYearStartDate :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect                
  END                
                
 RAISERROR(@vcMsg, 16, 1)                
                
 RETURN 