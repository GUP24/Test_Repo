--EXEC DBA.StageToDBO      
      
      
CREATE procedure [STAGE].[sp_Merge_GenerateMapLogChanges]      
 (      
  @intEmployersID   int,      
  @intJobsID     int,      
  @intLogLoadID   int,      
  @intPrintSQLOnly  int = 0        
 )      
                
            
/******************************************************************      
Purpose :   Insert record into mapLogChanges table which will represent each data element      
   changed as a result of the demo load for the BAMerge object      
         
      
Inputs  :   EmployersID        
   JobID      
   LogLoadID       
          
Author : Richard W Collins   04/23/2008 TD# 3457 (BAEDI) and ITG #102768      
      
History: Jeremy Gannaway     07/27/2010 QC#91134 Added Coverage Tables    
      
Notes:        
 TableNameCampus = Campus version of table in Mapper  (PersonsCampus)      
 TableNameSync   = Campus Sync version of Table in mapper (PersonsSync)      
 FieldName  = Field to compare      
       
       
Sample:      
      
DECLARE @intEmployersID  int      
DECLARE @intJobsID   int      
DECLARE @intLogLoadID  int      
DECLARE @intPrintSQLOnly int      
      
      
SET @intEmployersID   = 131      
SET @intJobsID     = 1305      
SET @intLogLoadID    = -1      
SET @intPrintSQLOnly  = 1      
      
EXEC  sp_Merge_GenerateMapLogChanges  @intEmployersID, @intJobsID,@intLogLoadID, @intPrintSQLOnly      
      
      
*******************************************************************/      
      
AS      
      
/*      
      
DECLARE @intEmployersID  int      
DECLARE @intJobsID   int      
DECLARE @intLogLoadID  int      
DECLARE @intPrintSQLOnly int      
      
SET @intEmployersID   = 131      
SET @intJobsID     = 1303      
SET @intLogLoadID    = -1      
SET @intPrintSQLOnly  = 1      
      
      
*/      
      
SET NOCOUNT ON      
      
DECLARE @varStoredProc    varchar(200)      
DECLARE @varLogMsg     varchar(200)      
      
DECLARE @intTotalFields    int      
DECLARE @intCurFields     int      
      
DECLARE @varSQL      varchar(8000)      
      
DECLARE @varTableNameSync   varchar(255)      
DECLARE @varTableNameCampus   varchar(255)      
DECLARE @varChangeLogTableName  varchar(255)      
DECLARE @varFieldName    varchar(255)      
DECLARE @varDataType    varchar(255)      
DECLARE @varDataTypeIsNULL   varchar(255)  
DECLARE @varTableKey varchar(255)					--QC#91134
DECLARE @varUpdatesCoverage varchar(255)				--QC#91134
      
SET @varStoredProc = 'sp_Merge_GenerateMapLogChanges'      
      
      
      
CREATE TABLE #Sync      
(      
 RecordID int identity(1,1) NOT NULL,      
 TableNameSync varchar(255),      
 TableNameCampus varchar(255),      
 ChangeLogTableName varchar(255),       
 FieldName varchar(255),      
 DataType varchar(255),      
 DataTypeIsNULL varchar(255),      
       
)      
      
      
SET @varLogMsg = 'Load Persons Fields into tmp table'      
      
INSERT INTO #Sync      
SELECT  'PersonsSync','PersonsCampus', 'Persons', sc.name, st.name, '0'      
FROM sys.objects so      
  INNER JOIN sys.columns sc      
   ON sc.object_id = so.object_id      
  INNER JOIN sys.types st      
   ON st.system_type_id = sc.system_type_id         
WHERE so.type = 'u'      
AND  so.name = 'PersonsSync'      
AND  sc.name not in ('PersonsID','EmployersID','mapEmployersID','mapJobsID', 'mapFileLoadLogID', 'ChangeFlag','CampusPersonsID','RecordID', 'MapperID','DataChangeDate','AuditLogonID')      
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR         
      
      
SET @varLogMsg = 'Load PersonInfoValue Fields into tmp table'      
      
INSERT INTO #Sync      
SELECT  'PersonInfoValueSync','PersonInfoValueCampus', 'PersonInfoValue', sc.name, st.name, '0'      
FROM sys.objects so      
  INNER JOIN sys.columns sc      
   ON sc.object_id = so.object_id      
  INNER JOIN sys.types st      
   ON st.system_type_id = sc.system_type_id         
WHERE so.type = 'u'      
AND  so.name = 'PersonInfoValueSync'      
AND  sc.name not in ('PersonsID','EmployersID','mapEmployersID','mapJobsID', 'mapFileLoadLogID', 'ChangeFlag','CampusPersonsID','RecordID', 'MapperID','DataChangeDate','AuditLogonID')      
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR         
      
SET @varLogMsg = 'Load PersonSalaryValue Fields into tmp table'      
      
INSERT INTO #Sync      
SELECT  'PersonSalaryValueSync','PersonSalaryValueCampus', 'PersonSalaryValue', sc.name, st.name, '0'      
FROM sys.objects so      
  INNER JOIN sys.columns sc      
   ON sc.object_id = so.object_id      
  INNER JOIN sys.types st      
   ON st.system_type_id = sc.system_type_id         
WHERE so.type = 'u'      
AND  so.name = 'PersonSalaryValueSync'      
AND  sc.name not in ('PersonsID','EmployersID','mapEmployersID','mapJobsID', 'mapFileLoadLogID', 'ChangeFlag','CampusPersonsID','RecordID', 'MapperID','DataChangeDate','AuditLogonID')      
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR         
      
      
SET @varLogMsg = 'Load PersonOrgDateValue Fields into tmp table'      
      
INSERT INTO #Sync      
SELECT  'PersonOrgDateValueSync','PersonOrgDateValueCampus', 'PersonOrgDateValue', sc.name, st.name, '0'      
FROM sys.objects so      
  INNER JOIN sys.columns sc      
   ON sc.object_id = so.object_id      
  INNER JOIN sys.types st      
   ON st.system_type_id = sc.system_type_id         
WHERE so.type = 'u'      
AND  so.name = 'PersonOrgDateValueSync'      
AND  sc.name not in ('PersonsID','EmployersID','mapEmployersID','mapJobsID', 'mapFileLoadLogID', 'ChangeFlag','CampusPersonsID','RecordID', 'MapperID','DataChangeDate','AuditLogonID')      
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR         
      
      
SET @varLogMsg = 'Load PersonOrgValue Fields into tmp table'      
      
INSERT INTO #Sync      
SELECT  'PersonOrgValueSync','PersonOrgValueCampus', 'PersonOrgValue', sc.name, st.name, '0'      
FROM sys.objects so      
  INNER JOIN sys.columns sc      
   ON sc.object_id = so.object_id      
  INNER JOIN sys.types st      
   ON st.system_type_id = sc.system_type_id         
WHERE so.type = 'u'      
AND  so.name = 'PersonOrgValueSync'      
AND  sc.name not in ('PersonsID','EmployersID','mapEmployersID','mapJobsID', 'mapFileLoadLogID', 'ChangeFlag','CampusPersonsID','RecordID', 'MapperID','DataChangeDate','AuditLogonID')      
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR         
      

/*************************************************************************    
 Check registry to see if we should worry about coverage tables - QC#91134    
*************************************************************************/    
SET @varLogMsg = 'sp_mapGetDBRegValue UpdatesCoverageTables'      

EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'UpdatesCoverageTables', @varUpdatesCoverage out

IF(CONVERT(int,@varUpdatesCoverage) = 1)    
BEGIN  
	/*************************************************************************    
	 Added PersonCoverage - QC#91134    
	*************************************************************************/    
	    
	SET @varLogMsg = 'Load PersonCoverage Fields into tmp table'      
	    
	INSERT INTO #Sync      
	SELECT  'PersonCoverageSync','PersonCoverageCampus', 'PersonCoverage', sc.name, st.name, '0'      
	FROM sys.objects so      
	  INNER JOIN sys.columns sc      
	   ON sc.object_id = so.object_id      
	  INNER JOIN sys.types st      
	   ON st.system_type_id = sc.system_type_id         
	WHERE so.type = 'u'      
	AND  so.name = 'PersonCoverageSync'      
	AND  sc.name not in ('PersonsID','EmployersID','mapEmployersID','mapJobsID', 'mapFileLoadLogID', 'ChangeFlag','CampusPersonsID','RecordID', 'MapperID','DataChangeDate','AuditLogonID', 'FastAppStatusFlag', 'ChangeComment')      
	    
	/*************************************************************************    
	 Added PendingPersCoverage - QC#91134    
	*************************************************************************/    
	    
	SET @varLogMsg = 'Load PendingPersCoverage Fields into tmp table'      
	    
	INSERT INTO #Sync      
	SELECT  'PendingPersCoverageSync','PendingPersCoverageCampus', 'PendingPersCoverage', sc.name, st.name, '0'      
	FROM sys.objects so      
	  INNER JOIN sys.columns sc      
	   ON sc.object_id = so.object_id      
	  INNER JOIN sys.types st      
	   ON st.system_type_id = sc.system_type_id         
	WHERE so.type = 'u'      
	AND  so.name = 'PendingPersCoverageSync'      
	AND  sc.name not in ('PersonsID','EmployersID','mapEmployersID','mapJobsID', 'mapFileLoadLogID', 'ChangeFlag','CampusPersonsID','RecordID', 'MapperID','DataChangeDate','AuditLogonID', 'FastAppStatusFlag', 'ChangeComment')      
	    
	/*************************************************************************    
	 Added AppPersonCoverage - QC#91134    
	*************************************************************************/    
	    
	SET @varLogMsg = 'Load AppPersonCoverage Fields into tmp table'      
	    
	INSERT INTO #Sync      
	SELECT  'AppPersonCoverageSync','AppPersonCoverageCampus', 'AppPersonCoverage', sc.name, st.name, '0'      
	FROM sys.objects so      
	  INNER JOIN sys.columns sc      
	   ON sc.object_id = so.object_id      
	  INNER JOIN sys.types st      
	   ON st.system_type_id = sc.system_type_id         
	WHERE so.type = 'u'      
	AND  so.name = 'AppPersonCoverageSync'      
	AND  sc.name not in ('PersonsID','EmployersID','mapEmployersID','mapJobsID', 'mapFileLoadLogID', 'ChangeFlag','CampusPersonsID','RecordID', 'MapperID','DataChangeDate','AuditLogonID', 'FastAppStatusFlag', 'ChangeComment')      
END

SET @varLogMsg = 'Set data type for IsNULL'      
      
UPDATE  s      
SET  DataTypeIsNULL = ''      
FROM #Sync s      
WHERE s.DataType IN ('varchar','nvarchar','char','nchar','text','ntext','uniqueidentifier', 'datetime', 'smalldatetime','RecordChangeDate','timestamp', 'sysname')      
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR         
       
SELECT @intTotalFields = count(*)      
FROM #Sync      
      
SET @intCurFields = 0      
      
      
      
WHILE(@intCurFields < @intTotalFields)      
BEGIN      
      
       
 SET @intCurFields = @intCurFields + 1      
       
       
 SELECT      
  @varTableNameSync   =  TableNameSync  ,      
  @varTableNameCampus  = TableNameCampus  ,      
  @varChangeLogTableName = ChangeLogTableName ,      
  @varFieldName   = FieldName   ,      
  @varDataType   = DataType   ,      
  @varDataTypeIsNULL  = DataTypeIsNULL        
 FROM #Sync t      
 WHERE t.RecordID = @intCurFields      
       
 SET @varLogMsg = 'Execute Data Change Log for ' + @varTableNameSync + '.' + @varFieldName      
 
 /*************************************************************************    
  Use PersonsCoverageID when using coverage tables - QC#91134   
 *************************************************************************/
 SET @varTableKey = 
	CASE
		WHEN @varTableNameSync IN ('PersonCoverageSync', 'AppPersonCoverageSync', 'PendingPersCoverageSync') AND
			@varTableNameCampus IN ('PersonCoverageCampus', 'AppPersonCoverageCampus', 'PendingPersCoverageCampus')
		THEN 'PersonsCoverageID'
		ELSE 'PersonsID'
	END     
       
 SET @varSQL = 'INSERT INTO mapLogChanges (mapEmployersID, mapJobsID, mapFileLoadLogID, TableID, TableName, FieldName, CurrentFieldValue, NewFieldValue)       
 SELECT '      
   + CAST(@intEmployersID as varchar) + ', '       
   + CAST(@intJobsID as varchar) + ', '      
   + CAST(@intLogLoadID as varchar) + ',       
   A.' + @varTableKey + ', '''      
   + @varChangeLogTableName + ''', '''      
   + @varFieldName + ''','  +      
    CASE      
     WHEN @varDataType IN ('smalldatetime','RecordChangeDate')      
      THEN      
       'CONVERT(Varchar(25), A.' + @varFieldName + ',101)'      
        + ',' +           
       'CONVERT(Varchar(25), B.' + @varFieldName + ',101)'      
      ELSE      
       'A.' + @varFieldName      
       + ',' +      
       'B.' + @varFieldName      
    END      
   +      
   ' FROM ' + @varTableNameSync +       
   ' B INNER JOIN ' + @varTableNameCampus +       
   ' A ON A.' + @varTableKey + ' = B.' + @varTableKey + '       
    AND ISNULL(A.' + @varFieldName + ',''' + @varDataTypeIsNULL + ''') != ISNULL(B.' + @varFieldName + ',''' + @varDataTypeIsNULL + ''')      
   WHERE A.mapJobsID = ' + Cast(@intJobsID as varchar) + ' AND B.ChangeFlag in (''IS'',''US'') '      
      
      
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR         
      
      
      
 IF(@intPrintSQLOnly = 1)      
 BEGIN      
  PRINT @varSQL       
 END      
 ELSE      
 BEGIN      
  EXEC (@varSQL)      
 END      
       
       
END      
      
      
--- LOG to mapSyncTable      
      
DECLARE @intInsertCount as int      
DECLARE @intUpdateCount as int      
      
      
IF(@intPrintSQLOnly = 1)      
BEGIN      
      
 SELECT  COUNT(*) as Inserted,'PersonsSyncInsert'      
 FROM PersonsSync      
 WHERE ChangeFlag = 'IS'      
      
 SELECT  COUNT(*) as Updated,'PersonsSyncUpdated'      
 FROM PersonsSync      
 WHERE ChangeFlag = 'US'      
      
END      
ELSE      
BEGIN      
      
 SELECT  @intInsertCount = COUNT(*)      
 FROM PersonsSync      
 WHERE ChangeFlag = 'IS'      
      
 SELECT  @intUpdateCount = COUNT(*)      
 FROM PersonsSync      
 WHERE ChangeFlag = 'US'      
      
 INSERT INTO mapSyncLog (mapJobsID, mapFileLoadLogID, SyncTable, Inserts, Updates, Totalrecords)      
 SELECT @intJobsID, @intLogLoadID, 'PersonsSync',@intInsertCount, @intUpdateCount, @intInsertCount + @intUpdateCount      
      
      
 SELECT  @intInsertCount = COUNT(*)      
 FROM PersonInfoValueSync      
 WHERE ChangeFlag = 'IS'      
      
 SELECT  @intUpdateCount = COUNT(*)      
 FROM PersonInfoValueSync      
 WHERE ChangeFlag = 'US'      
      
 INSERT INTO mapSyncLog (mapJobsID, mapFileLoadLogID, SyncTable, Inserts, Updates, Totalrecords)      
 SELECT @intJobsID, @intLogLoadID, 'PersonInfoValueSync',@intInsertCount, @intUpdateCount, @intInsertCount + @intUpdateCount      
      
      
      
 SELECT  @intInsertCount = COUNT(*)      
 FROM PersonSalaryValueSync      
 WHERE ChangeFlag = 'IS'      
      
 SELECT  @intUpdateCount = COUNT(*)      
 FROM PersonSalaryValueSync      
 WHERE ChangeFlag = 'US'      
      
 INSERT INTO mapSyncLog (mapJobsID, mapFileLoadLogID, SyncTable, Inserts, Updates, Totalrecords)      
 SELECT @intJobsID, @intLogLoadID, 'PersonSalaryValueSync',@intInsertCount, @intUpdateCount, @intInsertCount + @intUpdateCount      
      
      
      
 SELECT  @intInsertCount = COUNT(*)      
 FROM PersonOrgDateValueSync      
 WHERE ChangeFlag = 'IS'      
      
 SELECT  @intUpdateCount = COUNT(*)      
 FROM PersonOrgDateValueSync      
 WHERE ChangeFlag = 'US'      
      
 INSERT INTO mapSyncLog (mapJobsID, mapFileLoadLogID, SyncTable, Inserts, Updates, Totalrecords)      
 SELECT @intJobsID, @intLogLoadID, 'PersonOrgDateValueSync',@intInsertCount, @intUpdateCount, @intInsertCount + @intUpdateCount      
      
      
      
 SELECT  @intInsertCount = COUNT(*)      
 FROM PersonOrgValueSync      
 WHERE ChangeFlag = 'IS'      
      
 SELECT  @intUpdateCount = COUNT(*)      
 FROM PersonOrgValueSync      
 WHERE ChangeFlag = 'US'      
      
 INSERT INTO mapSyncLog (mapJobsID, mapFileLoadLogID, SyncTable, Inserts, Updates, Totalrecords)      
 SELECT @intJobsID, @intLogLoadID, 'PersonOrgValueSync',@intInsertCount, @intUpdateCount, @intInsertCount + @intUpdateCount      

 
 /*************************************************************************    
  Added PersonCoverage - QC#91134    
 *************************************************************************/ 
 SELECT  @intInsertCount = COUNT(*)      
 FROM PersonCoverageSync      
 WHERE ChangeFlag = 'IS'      
      
 SELECT  @intUpdateCount = COUNT(*)      
 FROM PersonCoverageSync      
 WHERE ChangeFlag = 'US'      
      
 INSERT INTO mapSyncLog (mapJobsID, mapFileLoadLogID, SyncTable, Inserts, Updates, Totalrecords)      
 SELECT @intJobsID, @intLogLoadID, 'PersonCoverageSync',@intInsertCount, @intUpdateCount, @intInsertCount + @intUpdateCount      
      

 /*************************************************************************    
  Added AppPersonCoverage - QC#91134    
 *************************************************************************/ 
 SELECT  @intInsertCount = COUNT(*)      
 FROM AppPersonCoverageSync      
 WHERE ChangeFlag = 'IS'      
      
 SELECT  @intUpdateCount = COUNT(*)      
 FROM AppPersonCoverageSync      
 WHERE ChangeFlag = 'US'      
      
 INSERT INTO mapSyncLog (mapJobsID, mapFileLoadLogID, SyncTable, Inserts, Updates, Totalrecords)      
 SELECT @intJobsID, @intLogLoadID, 'AppPersonCoverageSync',@intInsertCount, @intUpdateCount, @intInsertCount + @intUpdateCount      
 
 
 /*************************************************************************    
  Added PendingPersCoverage - QC#91134    
 *************************************************************************/ 
 SELECT  @intInsertCount = COUNT(*)      
 FROM PendingPersCoverageSync      
 WHERE ChangeFlag = 'IS'      
      
 SELECT  @intUpdateCount = COUNT(*)      
 FROM PendingPersCoverageSync      
 WHERE ChangeFlag = 'US'      
      
 INSERT INTO mapSyncLog (mapJobsID, mapFileLoadLogID, SyncTable, Inserts, Updates, Totalrecords)      
 SELECT @intJobsID, @intLogLoadID, 'PendingPersCoverageSync',@intInsertCount, @intUpdateCount, @intInsertCount + @intUpdateCount      

END      
      
      
DROP TABLE #Sync      
      
SET NOCOUNT OFF      
      
--EXEC DBA.StageToDBO