CREATE procedure stage.sp_br_ChangeReport_OEBB_eEnroll2              
 (              
  @intEmployersID   int,              
  @intJobsID     int,              
  @intLogLoadID   int,          
  @varTableOne varchar(255),        
  @varTableTwo  varchar(255),        
  @varTableKey varchar(255),        
  @varExcludeFields  varchar(8000),                 
  @intPrintSQLOnly  int = 0                
 )              
                        
                    
/******************************************************************              
Purpose : This Proc creates a custom change report for OEBB eEnroll2        
                  
Author : Jeremy Gannaway  10/14/2010        
              
              
History: Gaye Finn 09/15/2011 - Change table from 'mapLogChanges' to 'mapLogOEBBChanges '     
            -- Exclude Archive records where ActionFlag='M'     
Notes:                
 varTableOne = Most Recent Data            
 varTableTwo = Archived Data             
 varExcludeFields = fields to exclude in the comparison                          
              
*******************************************************************/              
              
AS              
         
SET NOCOUNT ON              
              
DECLARE @varStoredProc    varchar(200)              
DECLARE @varLogMsg     varchar(200)              
              
DECLARE @intTotalFields    int              
DECLARE @intCurFields     int              
              
DECLARE @varSQLNew     varchar(8000)        
DECLARE @varSQLMul      varchar(8000)        
DECLARE @varSQL      varchar(8000)              
        
DECLARE @varTableNameCurrent   varchar(255)              
DECLARE @varTableNameArchive   varchar(255)              
DECLARE @varChangeLogTableName  varchar(255)              
DECLARE @varFieldName    varchar(255)              
DECLARE @varDataType    varchar(255)              
DECLARE @varDataTypeIsNULL   varchar(255)          
DECLARE @varUpdatesCoverage varchar(255)          
              
SET @varStoredProc = 'sp_br_ChangeReport_OEBB_eEnroll2'              
        
              
/*************************************************************************        
 Create Temp Table to Store Changes        
*************************************************************************/              
CREATE TABLE #Sync              
(              
 RecordID int identity(1,1) NOT NULL,              
 TableNameCurrent varchar(255),              
 TableNameArchive varchar(255),              
 ChangeLogTableName varchar(255),               
 FieldName varchar(255),              
 DataType varchar(255),              
 DataTypeIsNULL varchar(255)               
)              
        
/*************************************************************************        
 Load the Table fields into the Temp Table        
*************************************************************************/              
SET @varLogMsg = 'Load Table Fields into #Sync Table'              
        
DECLARE @varInsertStmt varchar(8000)        
        
SET @varInsertStmt = 'INSERT INTO #Sync        
SELECT ''' + @varTableOne + ''',''' + @varTableTwo + ''',''' + @varTableOne + ''', sc.name, st.name, ''0''              
FROM sys.objects so              
  INNER JOIN sys.columns sc              
   ON sc.object_id = so.object_id              
  INNER JOIN sys.types st              
   ON st.system_type_id = sc.system_type_id                 
WHERE so.type = ''u''              
AND  so.name = ''' + @varTableOne + '''        
AND  sc.name not in (' + @varExcludeFields + ')'        
        
EXEC (@varInsertStmt)              
        
/*************************************************************************        
 Set data type for IsNULL        
*************************************************************************/        
SET @varLogMsg = 'Set data type for IsNULL'              
              
UPDATE  s              
SET  DataTypeIsNULL = ''              
FROM #Sync s              
WHERE s.DataType IN ('varchar','nvarchar','char','nchar','text','ntext','uniqueidentifier', 'datetime', 'smalldatetime','RecordChangeDate','timestamp', 'sysname')            
          
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR                 
               
SELECT @intTotalFields = count(*)              
FROM #Sync              
        
/*************************************************************************        
 Loop Through Fields for Changed Records        
*************************************************************************/          
SET @intCurFields = 0          
              
WHILE(@intCurFields < @intTotalFields)              
BEGIN        
               
 SET @intCurFields = @intCurFields + 1                 
               
 SELECT              
  @varTableNameCurrent   =  TableNameCurrent  ,              
  @varTableNameArchive  = TableNameArchive  ,              
  @varChangeLogTableName = ChangeLogTableName ,              
  @varFieldName   = FieldName   ,              
  @varDataType   = DataType   ,              
  @varDataTypeIsNULL  = DataTypeIsNULL                
 FROM #Sync t              
 WHERE t.RecordID = @intCurFields              
               
 SET @varLogMsg = 'Execute Data Change Log for ' + @varTableNameCurrent + '.' + @varFieldName                 
        
 SET @varSQL = 'INSERT INTO mapLogOEBBChanges (mapEmployersID, mapJobsID, mapFileLoadLogID, TableID, TableName, FieldName, CurrentFieldValue, NewFieldValue)               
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
   ' FROM ' + @varTableNameArchive +               
   ' B INNER JOIN ' + @varTableNameCurrent +               
   ' A ON A.' + @varTableKey + ' = B.' + @varTableKey + '               
    AND ISNULL(A.' + @varFieldName + ',''' + @varDataTypeIsNULL + ''') != ISNULL(B.' + @varFieldName + ',''' + @varDataTypeIsNULL + ''')              
   WHERE A.mapJobsID = ' + Cast(@intJobsID as varchar) + ' AND A.ActionFlag = ''C'' AND A.ErrorFlag IS NULL AND ISNULL(B.ActionFlag,''A'')<>''M'' '              
              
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
        
/*************************************************************************        
 Insert New Record Info        
*************************************************************************/                
SET @varLogMsg = 'Set data type for IsNULL'          
        
 SET @varSQLNew = 'INSERT INTO mapLogOEBBChanges (mapEmployersID, mapJobsID, mapFileLoadLogID, TableID, TableName, FieldName, CurrentFieldValue, NewFieldValue)               
 SELECT '    
   + CAST(@intEmployersID as varchar) + ', '               
   + CAST(@intJobsID as varchar) + ', '              
   + CAST(@intLogLoadID as varchar) + ','               
   + @varTableKey + ', '''              
   + @varChangeLogTableName + ''',         
   ''New Employee'','  +              
   ''''',' +        
   '''''' +              
   ' FROM ' + @varTableOne +         
   ' WHERE mapJobsID = ' + Cast(@intJobsID as varchar) + ' AND ActionFlag IN (''N'') '          
         
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR        
        
 IF(@intPrintSQLOnly = 1)              
 BEGIN              
  PRINT @varSQLNew               
 END              
 ELSE              
 BEGIN         
  EXEC (@varSQLNew)              
 END        
        
/*************************************************************************        
 Insert Multiple Record Info        
*************************************************************************/                
SET @varLogMsg = 'Set data type for IsNULL'          
        
 SET @varSQLMul = 'INSERT INTO mapLogOEBBChanges (mapEmployersID, mapJobsID, mapFileLoadLogID, TableID, TableName, FieldName, CurrentFieldValue, NewFieldValue)               
SELECT '              
   + CAST(@intEmployersID as varchar) + ', '               
   + CAST(@intJobsID as varchar) + ', '              
   + CAST(@intLogLoadID as varchar) + ','        
   + @varTableKey + ', '''              
   + @varChangeLogTableName + ''',         
   ''Multiple Records'','  +              
   ''''',' +        
   '''''' +              
   ' FROM ' + @varTableOne +        
   ' WHERE mapJobsID = ' + Cast(@intJobsID as varchar) + ' AND ErrorFlag = 99 '          
         
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR        
        
 IF(@intPrintSQLOnly = 1)              
 BEGIN              
  PRINT @varSQLMul               
 END              
 ELSE              
 BEGIN              
  EXEC (@varSQLMul)              
 END        
              
DROP TABLE #Sync              
              
SET NOCOUNT OFF              

go
dba.stagetodbo
go
