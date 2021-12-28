CREATE PROCEDURE [STAGE].[sp_Archive]                                            
      (                                            
       @intClientID     int,                                            
       @intJobID      int,                                            
       @intJobsQueueID  INT,                                      
       @intPrintSQLOnly    int = 0                                            
      )                                            
                                            
AS                                            
                                            
/******************************************************************                                            
Purpose : This procedure will archive the Output tables                                            
                                     
                                            
Inputs  :         
   mapClientID                                            
   mapJobID                                            
   mapJobsQueueID                                            
                                         
                                              
Returns :   None                                            
                                            
Authors : G FINN    02/05/2013              
                                        
History :               
              
              
Notes :                                    
                                            
*******************************************************************/                                            
                                            
DECLARE @intError    int                                            
DECLARE @varMessage    varchar(2000)                                     
DECLARE @varSPName    varchar(100)                                            
                                            
DECLARE @varLogMsg    varchar(500)                                            
                                        
    
DECLARE @strOutputTablePrefix   VARCHAR(200)                                     
                                      
                                            
DECLARE @varTableId    int                           
DECLARE @varTableName   varchar(100)                                            
DECLARE @varArchiveTableName varchar(100)                                            
DECLARE @varHistoryTableName varchar(100)                                            
DECLARE @varTermedChangedFlag char(5)                                            
DECLARE @recordCount   int                                            
DECLARE @recordPosition   int                                            
DECLARE @recordColumnCount  int                                            
DECLARE @recordColumnPosition int                                            
DECLARE @recordIDCount   int                                            
DECLARE @recordIDPosition  int                                            
DECLARE @varIDField    varchar(100)                                            
DECLARE @varField    varchar(100)                                            
DECLARE @intxType    int                                            
DECLARE @varSQLInsUpd   varchar(MAX)                                            
DECLARE @varSQLSelect   varchar(MAX)                                            
DECLARE @varSQLFrom    varchar(MAX)                                            
DECLARE @varSQLWhere   varchar(MAX)                                            
DECLARE @varSQL     varchar(MAX)                                            
DECLARE @varSQLDel VARCHAR(MAX)                                       
DECLARE @varSQLIns VARCHAR(MAX)                                            
DECLARE @varJoinFields VARCHAR(MAX)                                            
DECLARE @varSelectStatement VARCHAR(MAX)                 
DECLARE @varFieldChangeList VARCHAR(MAX)                                            
                                            
BEGIN TRY              
              
SELECT @varSPName = OBJECT_NAME(@@PROCID)         
                            
/*************************************************************************                      
 GET JOB PARAMETERS                      
*************************************************************************/                      
SET @varLogMsg = 'Get Job Parameters'                      
                 
SELECT                   
@strOutputTablePrefix =  IT.OutputTablePrefix      
FROM       
mapJobs J      
INNER JOIN      
mapInterfaceTypes  IT  ON J.mapInterfaceTypeID=IT.mapInterfaceTypeID      
                  
                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, @varSPName, @varLogMsg                    
      
      
      
/*************************************************************************                      
GET THE LIST OF OUTPUT TABLES TO ARCHIVE                   
*************************************************************************/          
                                            
  SET @varLogMsg = 'Temp table: all Output tables'                                            
                                              
  CREATE TABLE #tmpTables (recordPosition int identity(1,1), TableId INT, TableName varchar(100), ArchiveTableName varchar(100), HistoryTableName varchar(100),TermedChangedFlag char(5))                                            
                                              
  INSERT INTO #tmpTables (TableId,TableName, ArchiveTableName, HistoryTableName,TermedChangedFlag)                               
   SELECT DISTINCT                                            
    mt.mapTablesId,mt.TableName,mt.ArchiveTableName,mt.HistoryTableName ,mjtc.TermedChangedFlag                                            
   FROM                                             
    mapTables mt                                            
   LEFT JOIN                                   
    mapJobsTrackChanges mjtc                                             
   ON                                            
    mt.mapTablesId = mjtc.mapTablesID AND mjtc.mapJobsId=@intJobID                                            
   WHERE                                             
    TableName LIKE @strOutputTablePrefix + '%'                                               
   ORDER BY                                             
    TableName                                            
                                            
  SELECT @recordCount = count(*), @recordPosition = 1 FROM #tmpTables                                             
                                   
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, @varSPName, @varLogMsg                                          
                                              
           
           
           
           
/*************************************************************************                      
LOOP THROUGH ALL THE TABLES             
*************************************************************************/            
                                           
                                           
  WHILE (@recordPosition <= @recordCount)                                            
   BEGIN                                            
                                         
    SET @varLogMsg = 'Get TableId,TableName, ArchiveTableName, HistoryTableName, and TermedChangedFlag'                              
                                                
    SELECT  @varTableId    = TableId,                                            
      @varTableName   = TableName,                                             
      @varArchiveTableName = ArchiveTableName,                                            
      @varHistoryTableName = HistoryTableName,                                            
      @varTermedChangedFlag = TermedChangedFlag                                            
    FROM  #tmpTables                                           
    WHERE  recordPosition   = @recordPosition                 
                                            
                                            
    IF @varArchiveTableName IS NOT NULL                                            
     BEGIN                                            
                                            
      SET  @varLogMsg = 'Starting Archive for Table:' + @varTableName                                            
      EXEC sp_dp_LogDataProcessorState   @intJobID, V, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                            
                                            
                                            
          
      CREATE TABLE #tmpColumns (recordPosition int identity(1,1), Name varchar(100), xType int)                                            
      CREATE TABLE #tmpIDFields (recordIDPosition int identity(1,1), IDField varchar(100))                                            
                                            
/*************************************************************************                      
GET THE LIST OF PRIMARY KEYS FOR THE TABLE           
*************************************************************************/                                                 
INSERT INTO #tmpIDFields (IDField)                               
SELECT     
FieldName      
FROM     
mapTablesPrimaryKeys      
WHERE      
mapTablesID=  @varTableId       
       
     
/*************************************************************************                      
GET THE LIST OF FIELDS FOR THE TABLE           
*************************************************************************/            
                                                   
-- Get field names and their datatypes for the current table                                            
INSERT INTO #tmpColumns (Name, xType)                                            
SELECT '[' + c.Name + ']', c.xtype                                            
FROM syscolumns c                                            
INNER JOIN sysobjects o                                            
ON c.ID = o.ID                                            
WHERE o.xtype = 'U'                                            
AND o.Name = @varTableName                                            
AND c.Name NOT IN ('mapRecordID', 'mapDataChangeDate', 'mapJobID', 'mapJobsQueueID',  'mapErrorCode')                                            
                                    
                                    
                                            
                                            
/**********************************************************************************                                            
UPDATE THE ARCHIVE TABLE WITH THE MOST CURRENT DATA IN THE HISTORIC ARCHIVE TABLE                                            
**********************************************************************************/                                            
                                       
                                        
                                              
SET @varSQLDel = 'DELETE FROM ' + @varArchiveTableName + ' WHERE mapJobId=' + CAST(@intJobID as varchar)                                          
SET @varSQLIns = 'INSERT INTO ' + @varArchiveTableName + ' SELECT * FROM ' + @varHistoryTableName + ' WHERE mapJobId=' + CAST(@intJobID as varchar) + ' AND mapArchiveIsCurrent=1'                  
        
                                           
IF (@intPrintSQLOnly = 1)                                            
BEGIN                                            
  EXEC sp_PrintVarCharMax @varSQLDel                          
  EXEC sp_PrintVarCharMax @varSQLIns                                          
END                                      
ELSE                                            
BEGIN                                            
                                         
  EXEC (@varSQLDel)                                            
  EXEC (@varSQLIns)            
END                                            
                                            
                                            
                                      
  /**********************************************************************************                                            
   CREATE A TEMPORARY TABLE AND JOIN THE CURRENT DATASET WITH THE ARCHIVE DATASET                     
  **********************************************************************************/                                            
                                            
CREATE TABLE #AllRecords                                             
  (                                        
  CurrentDataIORecordID bigint,                                            
  ArchiveDataIORecordID bigint,                                            
  Match bit                                            
  )                                            
                                            
                                         
                                              
 --Determine Join Clause                                            
 SET @varJoinFields=NULL                                            
 SELECT @varJoinFields = COALESCE(@varJoinFields + ' AND ', '') +  'ISNULL(A.' + [IDField] + ','''')=ISNULL(B.' + [IDField] + ','''')' FROM #tmpIDFields                                             
                                        
 SET @varJoinFields = @varJoinFields + ' AND ISNULL(A.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)                                             
 SET @varJoinFields = @varJoinFields + ' AND ISNULL(B.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)                                             
                                            
                                          
 SET @varFieldChangeList=NULL                                             
SELECT @varFieldChangeList = CASE                                            
 WHEN xType IN (106) THEN                                            
  COALESCE(@varFieldChangeList + ' AND ', '') +  'ISNULL(CONVERT(varchar, A.' + [Name] + '),'''')=ISNULL(CONVERT(varchar, B.' + [Name] + '),'''')'                                            
 ELSE                                            
  COALESCE(@varFieldChangeList + ' AND ', '') +  'ISNULL(A.' + [Name] + ','''')=ISNULL(B.' + [Name] + ','''')'                                            
 END                                            
 FROM #tmpColumns                                            
                                            
                                              
 --Perform full outer join on DataIO table and corresponding Archive Table and place in Temp Table         
 SET @varSelectStatement = 'INSERT INTO #AllRecords '                                            
 SET @varSelectStatement = @varSelectStatement + 'SELECT A.mapRecordID,B.mapRecordID,Match = CASE WHEN (' + ISNULL(@varFieldChangeList,'1=1') + ') THEN 1 ELSE 0 END'                                            
 SET @varSelectStatement = @varSelectStatement + ' FROM ' + @varTableName + ' AS A FULL OUTER JOIN ' + @varArchiveTableName + ' AS B'                                            
 SET @varSelectStatement = @varSelectStatement + ' ON ' + @varJoinFields                                            
                                       
 SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(A.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)      
 SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(B.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)                                               
 SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(A.mapActionCode,''A'') <> ''' + ISNULL(@varTermedChangedFlag,'TC') + ''''                                      
                                         
    IF (@intPrintSQLOnly = 0)                          
     BEGIN                                            
       EXEC (@varSelectStatement)                                  
                                       
   IF EXISTS(SELECT COUNT(CurrentDataIORecordID)FROM #AllRecords GROUP BY CurrentDataIORecordID HAVING COUNT(CurrentDataIORecordID) > 1 )                                
      RAISERROR('There are duplicate Key Fields - the Archiving process cannot be completed for duplicates!',16,1)                                  
  IF EXISTS(SELECT COUNT(ArchiveDataIORecordID)FROM #AllRecords GROUP BY ArchiveDataIORecordID HAVING COUNT(ArchiveDataIORecordID) > 1 )                                 
   RAISERROR('There are duplicate Key Fields - the Archiving process cannot be completed for duplicates!',16,1)                                    
                                         
     END                                            
    ELSE                                              
     BEGIN                                            
      PRINT ('CREATE TABLE #AllRecords (CurrentDataIORecordID bigint,ArchiveDataIORecordID bigint,Match bit)')                                            
      EXEC sp_PrintVarCharMax @varSelectStatement                                          
     END                                            
                                            
                             
                                      
/**********************************************************************************                                                      
PERFORM THE UPDATES TO THE HISTORY TABLE                                            
**********************************************************************************/                                            
                                            
                                            
DECLARE @varSQLUpdateDeletes VARCHAR(MAX)                                            
DECLARE @varSQLUpdateChanges VARCHAR(MAX)                                            
DECLARE @varSQLUpDateNoChange VARCHAR(MAX)                                            
DECLARE @varSQLInsertNewChanged VARCHAR(MAX)                                            
DECLARE @varSQLSelectNewChanged VARCHAR(MAX)                                            
DECLARE @varFieldSelectList VARCHAR(MAX)                                            
DECLARE @varFieldInsertList VARCHAR(MAX)                                            
                                            
SET @varSQLUpdateDeletes=NULL                     
SET @varSQLUpdateChanges=NULL                                            
SET @varSQLUpDateNoChange=NULL                                            
SET @varSQLInsertNewChanged=NULL                                            
SET @varSQLSelectNewChanged=NULL                                            
SET @varFieldSelectList=NULL                                            
SET @varFieldInsertList=NULL                                            
                                            
    --Update Deletes                                            
     SET @varSQLUpdateDeletes = ' UPDATE H  SET  H.mapArchiveEndDate = GetDate(),H.mapArchiveIsDeleted=1,H.mapArchiveIsCurrent=0,H.mapArchiveDeleteQueueID= '  + CAST(@intJobsQueueID AS VARCHAR(10))                                            
           + ' FROM ' + @varHistoryTableName + ' H                                              
     INNER JOIN #AllRecords A ON H.mapRecordId = A.ArchiveDataIORecordID                                            
    WHERE A.ArchiveDataIORecordID IS NOT NULL AND A.CurrentDataIORecordID IS NULL'                                            
                                            
                                            
    --Update Changes                                            
     SET @varSQLUpdateChanges = ' UPDATE H  SET  H.mapArchiveEndDate = GetDate(),H.mapArchiveIsCurrent=0 FROM ' + @varHistoryTableName + ' H                                              
     INNER JOIN #AllRecords A ON H.mapRecordId = A.ArchiveDataIORecordID                                        
     WHERE A.ArchiveDataIORecordID IS NOT NULL AND A.CurrentDataIORecordID IS NOT NULL AND A.Match=0'                                            
                                            
    --Update No Change                                            
     SET @varSQLUpDateNoChange = ' UPDATE H  SET  H.mapArchiveEndQueueID= '  + CAST(@intJobsQueueID AS VARCHAR(10))                                            
    + ' FROM ' + @varHistoryTableName + ' H                                              
     INNER JOIN #AllRecords A ON H.mapRecordId = A.ArchiveDataIORecordID                                            
     WHERE A.ArchiveDataIORecordID IS NOT NULL AND A.CurrentDataIORecordID IS NOT NULL AND A.Match=1'                                            
                               
                                            
    -- New/Changed Records Inserts                                    
    SELECT @varFieldInsertList = COALESCE(@varFieldInsertList + ',', '') +  [Name] FROM #tmpColumns                                             
    SELECT @varFieldSelectList = COALESCE(@varFieldSelectList + ',C.', '') +  [Name] FROM #tmpColumns                                             
                                            
                                            
   SET @varSQLInsertNewChanged = ' INSERT INTO ' + @varHistoryTableName +                                              
           ' (mapArchiveBeginDate, mapJobID, mapArchiveBeginQueueID,mapArchiveEndQueueID,mapArchiveIsCurrent,mapArchiveIsDeleted, mapErrorCode, '             
   +  @varFieldInsertList  + ') '                                            
                                 
   SET @varSQLSelectNewChanged = '                                               
            SELECT GetDate(), C.mapJobID, C.mapJobsQueueID,C.mapJobsQueueID,1,0,  C.mapErrorCode, '                                             
   + @varFieldSelectList                                            
   + ' FROM ' + @varTableName + ' C                                              
     INNER JOIN #AllRecords A ON C.mapRecordId = A.CurrentDataIORecordID                                        
     WHERE (A.ArchiveDataIORecordID IS NULL AND A.CurrentDataIORecordID IS NOT NULL) OR                                             
     (A.ArchiveDataIORecordID IS NOT NULL AND A.CurrentDataIORecordID IS NOT NULL AND A.Match=0)'                                           
                                             
                                            
                
                                            
                                            
    IF (@intPrintSQLOnly = 0)                                             
     BEGIN                                          
       BEGIN TRANSACTION                                           
      EXEC (@varSQLUpdateDeletes)                                            
      EXEC (@varSQLUpdateChanges)                                            
      EXEC (@varSQLUpDateNoChange)                                            
      EXEC (@varSQLInsertNewChanged + @varSQLSelectNewChanged )                                          
      COMMIT TRANSACTION                                    
      EXEC (@varSQLDel)                             
     END                                            
    ELSE                                              
     BEGIN    
      EXEC sp_PrintVarCharMax @varSQLUpdateDeletes                                          
      EXEC sp_PrintVarCharMax @varSQLUpdateChanges                                          
      EXEC sp_PrintVarCharMax @varSQLUpDateNoChange                                          
      EXEC sp_PrintVarCharMax @varSQLInsertNewChanged                                          
      EXEC sp_PrintVarCharMax @varSQLSelectNewChanged                                          
      PRINT (' DROP TABLE #AllRecords')                              
      EXEC sp_PrintVarCharMax  @varSQLDel                                        
     END                                       
                                            
                                            
   DROP TABLE #tmpColumns                   
   DROP TABLE #tmpIDFields                                            
   DROP TABLE #AllRecords                                            
                                            
END                                            
                                             
    SET  @recordPosition = @recordPosition + 1                                            
                                            
                                               
 END                                  
                                            
                                         
                                            
                    
END TRY                                            
   BEGIN CATCH                                            
                                            
   IF (@@TRANCOUNT>0 AND @intPrintSQLOnly = 0) ROLLBACK TRANSACTION                                            
                                            
      --Get the SP Name                                            
   SELECT @varSPName = OBJECT_NAME(@@PROCID)                                            
                                            
   -- Store the Error Message in the var                                            
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                            
                       
   --This will Raise the Error with the SP Name :: Error Message Set Above                                            
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                            
                                    
   /*************************************************************************                                
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                            
   *************************************************************************/                                            
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, 'Error', @varMessage, 0 ,0                                            
                                               
                                               
   RAISERROR(@varMessage, 16, 1)                                            
                                            
   END CATCH; 

go
dba.stagetodbo
go
