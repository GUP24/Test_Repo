-- EXEC DBA.StageToDBO            
Create Procedure stage.sp_ListTablesWithData_TEST (@intJobID as int)              
As Begin               
 SET NOCOUNT ON          
 /*             
 Select * From mapJobsRegistry where mapJobsID = @intJobID            
 */          
             
 -- EXEC DBA.StageToDBO               
 DECLARE @StingValue  nvarChar(500) = '';                
 DECLARE @intCurrentId int = 1                  
 DECLARE @CurrentTable varChar(100)                
 DECLARE @CurrentField varChar(50)                
 -- Remapping            
 DECLARE @iJobID  int = @intJobID;              
                
 DECLARE @varSPName   varchar(200)        
 DECLARE @varLogMsg    varchar(500)     
     
 SET @varSPName = 'sp_ListTablesWithData_TEST'      
 SET @varLogMsg = 'Comarison macro spreadsheet, ' + CURRENT_USER + ', JobID: ' + CAST(@iJobID AS char(5))     
        
 SELECT Distinct                 
                   
  c.name AS ColName,                 
  t.name AS TableName,             
  Null as DEV_Count,          
  Null as RT_Count,          
  Null as ACC_Count,          
  Null as PROD_Count,          
  Null as NotMatching,          
                     
  ROW_NUMBER() OVER (PARTITION BY '' order by t.name ASC) AS RowNumber,                
  Null as HasData                
                   
 Into #TempTableList                
               
 FROM               
  sys.columns c JOIN sys.tables t ON c.object_id = t.object_id                 
 WHERE           
   ((c.name = 'mapjobid' or c.name = 'mapjobsid')       
 or (c.name = 'mapFileFormatsID' AND (t.name = 'mapFileFormats' or t.name = 'mapFieldFormats')))                 
  AND (t.name Like 'map%' OR t.name Like 'car%' OR t.name = 'Conversion')                 
  AND t.name not Like '%History'                 
  AND t.name not Like '%Bak'           
 /*          
  (c.name LIKE 'mapjobid' or c.name LIKE 'mapjobsid')                 
  AND (t.name Like 'map%' OR t.name Like 'car%' OR t.name LIKE 'Conversion')                 
  AND t.name not Like '%History'                 
  AND t.name not Like '%Bak'                    
   */              
  AND                 
  t.name NOT IN                 
  ( 'mapJobsTableRecordCount', 'mapJobChecks', 'mapJobsQueue', 'mapJobsLog', 'mapDataProcessorMonitor',                 
  'mapSyncLog', 'mapJobsRecent', 'mapSyncErrorRules', 'mapSSISLogs', 'mapFileCreatorTmp', 'mapLogChanges',                 
  'mapJobsRunPrefs', 'mapJobsManualSteps', 'mapExecuteStatements', 'mapErrors', 'mapBusinessRulePerf',                 
  'mapJobsArchiveLog', 'mapFileLoadLog', 'mapJobsEmailRequests', 'mapAutoLoadConfig', 'mapBAJobAutomationErrorLog',                 
  'mapBAJobAutomationEventLog', 'mapErrorCodes', 'mapErrorReport', 'mapESOFileAuditLog', 'mapESOFileErrorLog',                 
  'mapFileValidationSummaryLog', 'mapJobsEmailErrorCodes', 'mapJobsQueueDWC', 'mapJobsQueueLog', 'mapJobSSISPackageError',                 
  'mapTCSAuditLog', 'mapTCSErrorLog', 'mapJobCurrentProcessOrder', 'mapJobsEmailAttachment ', 'mapArchiveHistoryLog',                 
  'mapJobsSyncTableRecordCount', 'mapJobBASPolicy1','CARSunshineHouseRebeccaImportCode','CARSunshineHouseRebeccaPayCycle',          
  'mapJobTableCommandLog')                 
                 
 Order by                 
  TableName                
                 
 CREATE UNIQUE CLUSTERED INDEX IX_RowNumber ON #TempTableList(RowNumber)                
                 
 DECLARE @intMaxId int = (SELECT Count(RowNumber) FROM #TempTableList)                
 DECLARE @HasRecords as int                
               
 WHILE(@intCurrentId <= @intMaxId)                   
 BEGIN                
  Select @CurrentField = ColName From #TempTableList where RowNumber = @intCurrentId                
  Select @CurrentTable = TableName From #TempTableList where RowNumber = @intCurrentId                
                   
  If @CurrentField like 'mapjob%id'            
 Set @StingValue = N'Select @HasRecords = Count(1) From ' +        
 @CurrentTable + ' Where ' + @CurrentField + ' = @1'      
  ELSE Begin       
 If @CurrentTable = 'mapFileFormats'      
  Set @StingValue = N'Select @HasRecords = Count(1) From mapFileFormats       join mapJobsFileFormats on mapJobsFileFormats.mapFileFormatsID = mapFileFormats.mapFileFormatsID       
  Where mapJobsFileFormats.mapJobsID = @1'      
 ELSE       
  Set @StingValue = N'Select @HasRecords = Count(1) From mapFieldFormats       
  join mapJobsFileFormats on mapFieldFormats.mapFileFormatsID = mapJobsFileFormats.mapFileFormatsID       
  Where mapJobsFileFormats.mapJobsID = @1'      
  End       
               
  exec sp_executesql @StingValue,N'@1 int, @HasRecords int output',@iJobID , @HasRecords output;                
                 
  If @HasRecords > 0                 
            
   UPDATE #TempTableList           
  SET HasData = 1           
  WHERE RowNumber = @intCurrentId                
           
   UPDATE #TempTableList           
  SET DEV_Count = @HasRecords          
  WHERE RowNumber = @intCurrentId            
                     
  SET @intCurrentId = @intCurrentId + 1                   
 END                 
                                   
 Select ColName, TableName, DEV_Count as DEV, RT_Count as RT, ACC_Count as ACC, PROD_Count as PROD FROM #TempTableList Where HasData = 1                
                
 Drop Table #TempTableList                
     
 EXEC sp_dp_LogDataProcessorState 2,Null,0,@varSPName,@varLogMsg        
              
End 

go
dba.stagetodbo
go
