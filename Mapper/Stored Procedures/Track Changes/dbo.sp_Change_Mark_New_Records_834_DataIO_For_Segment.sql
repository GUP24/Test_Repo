CREATE procedure stage.sp_Change_Mark_New_Records_834_DataIO_For_Segment            
        (             
        @intClientID  int,            
        @intJobID    int,            
        @intJobRunLogID  int,            
        @intSegmentID  int,            
        @vcAdditionalClause varchar(500) = '',            
        @intDetectChange int,            
        @intAddBackTerm  int,            
        @intAddBackChange int,            
        @intAddBackAll  int = 0,            
        @intPrintSQLOnly int = 0,            
        @mapDirectionFlag INT=0          
        )            
                    
/******************************************************************            
Purpose :   This will mark the records in the table as I for the new ones.            
   We go through and mark all the records with an 'I' in the client specific table while comparing it to the client-specific Archive Table.            
            
   -- New Record              
    mapActionCode = N            
               
   -- Change Record            
    mapActionCode = C            
               
   -- Termed Record            
    mapActionCode = T            
               
   -- Termed Record Added back where there was a change            
    mapActionCode = TC            
            
Parameter Descriptions:              
            
   @intDetectChange           
     1 = Detect change            
     2 = Detect change and set IncludeInFile = 1            
   @intAddBackTerm            
     1 = Add back terms            
     2 = Add back terms and set IncludeInFile = 1            
   @intAddBackChange           
      1 = Add back terms when there is a change            
      2 = Add back terms when there is a change AND set IncludeInFile = 1            
   @intAddBackAll             
     this is just used for AddBackTerm and AddBackChange            
      0 = Only add records where Archive.IncludeInFile = 0 or 1            
      1 = Add back All records with 0, 1, or 99            
 DTP records will be errored when CoverageEndDate is not filled            
                     
Returns :   None            
            
Authors : Bobby Viall   10/11/2010            
            
History : Bobby Viall   03/25/2011            
    Replaced cursors with temp tables            
            
  Gaye Finn 07/20/2011          
   - Changed to use History Archive Tables (new Parameter)          
            
Notes :            
            
*******************************************************************/            
            
AS            
            
SET NOCOUNT ON            
            
DECLARE @intError    int            
DECLARE @varMessage    varchar(255)            
DECLARE @varSPName    varchar(50)            
DECLARE @varTableName   varchar(500)            
DECLARE @varArchiveTableName varchar(500)            
DECLARE @varArchiveHistoryTableName varchar(500)            
DECLARE @intMapFileFormatsID int            
DECLARE @varSQL     varchar(8000)            
DECLARE @varComp    varchar(8000)            
DECLARE @varFieldName   varchar(255)            
DECLARE @varIncludeInFile  varchar(255)            
            
DECLARE @varTempVal    varchar(500)            
            
DECLARE @numIsaRecordID   numeric(18,0)            
DECLARE @numGsRecordID   numeric(18,0)            
DECLARE @numStRecordID   numeric(18,0)            
DECLARE @mapJobRunLogID   numeric(18,0)            
DECLARE @numArchiveStRecordID numeric(18,0)            
DECLARE @intCount    INT            
DECLARE @intArchiveCount  INT          
DECLARE @intLoopCount   INT            
DECLARE @intArchiveLoadLogID INT          
DECLARE @varJoinTermAddBackOnAI varchar(20)            
            
DECLARE @varStoredProc   varchar(200)            
DECLARE @varLogMsg    varchar(500)            
DECLARE @vcRegValue     varchar(255)             
          
          
DECLARE @varSQLDel VARCHAR(MAX)          
DECLARE @varSQLIns VARCHAR(MAX)          
                      
DECLARE @varJoinFields    varchar(MAX)            
DECLARE @varJoinClause    varchar(MAX)            
DECLARE @varUpdateStatement1   varchar(MAX)            
DECLARE @varUpdateStatement2   varchar(MAX)       
DECLARE @varSelectStatement   varchar(MAX)           
DECLARE @varNewStatement varchar(MAX)           
DECLARE @varChangeStatement varchar(MAX)           
DECLARE @varTermStatement   varchar(MAX)            
DECLARE @varTermChangeStatement  varchar(MAX)            
DECLARE @varInsertStatement varchar(MAX)           
DECLARE @varInsertStatement2 varchar(MAX)             
          
DECLARE @varFieldList    varchar(MAX)            
DECLARE @varFieldChangeList   varchar(MAX)            
            
BEGIN          
          
         
         
BEGIN TRY        
          
SET @varStoredProc = 'CMNR Segment = ' + CAST(@intSegmentID as varchar)            
SET @varLogMsg = 'Starting sp_Change_Mark_New_Records_834_DataIO_For_Segment'            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1              
            
            
            
                 
   /*************************************************************************          
      Get Archive Load Log Id          
   *************************************************************************/          
          
EXEC sp_mapGetDBRegValue @intClientID,           
       @intJobID,           
       'RestoreArchiveFromLoadLogID',          
       @vcRegValue OUTPUT          
                 
SET  @intArchiveLoadLogID = ISNULL(@vcRegValue,-1)          
          
SET @varLogMsg = 'Get Job Parameters:RestoreArchiveFromLoadLogID:' + CAST(@intArchiveLoadLogID AS VARCHAR)          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1               
            
        
         
            
              
  /*************************************************************************          
      Get the Table Name and the Archive Table Name           
  *************************************************************************/          
            
          
SET @varLogMsg = 'Get Table Name, Archive Table Name and History Table Name'            
           
           
            
SELECT  DISTINCT            
  @varTableName    = TableName,             
  @varArchiveTableName  = ArchiveTableName,           
  @varArchiveHistoryTableName =  HistoryTableName,           
  @intMapFileFormatsID  = mapFileFormatsID            
FROM    mapSegment S            
INNER JOIN mapTables T            
 ON S.mapTablesID   = T.mapTablesID            
INNER JOIN mapFieldFormats FF            
 ON T.mapTablesID   = FF.mapTablesID            
WHERE   mapSegmentID   = @intSegmentID            
           
             
           
IF @varArchiveTableName IS NOT NULL            
 BEGIN            
           
           
   /**********************************************************************************************            
      Create a Temp table to hold the Unique Ids of the Compare Records          
    ***************************************************************************************************/            
           
            
              
  CREATE TABLE #AllRecords             
  (            
  DataIORecordID bigint,            
  ArchiveDataIORecordID bigint,            
  Match bit            
  )            
            
                     
           
           
           
   /*********************************************************            
      Begin Track Changes for Table/Segment          
     **********************************************************/            
               
  SET  @varLogMsg='Track Changes beginning for Table: ' + @varTableName           
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1            
             
          
          
           
  /**********************************************************************************************            
      Add the Archive Data to Compare against from the History Table to the Archive Table          
    ***************************************************************************************************/            
         
         
IF (@intArchiveLoadLogID<>-1 AND  NOT EXISTS(Select TOP 1 * FROM mapJobsLog WHERE mapFileLoadLogID= @intArchiveLoadLogID AND mapJobsId =@intJobID ) )        
 RAISERROR('The RestoreArchiveFromLoadLogId is invalid!',16,1)        
        
             
         
               
               
SET @varSQLDel = 'DELETE FROM ' + @varArchiveTableName + ' WHERE mapJobId=' + CAST(@intJobID as varchar) + ' AND mapDirectionFlag=' + CAST(@mapDirectionFlag as varchar) + ' AND mapSegmentID = ' + CAST(@intSegmentID AS VARCHAR)          
          
IF @intArchiveLoadLogID=-1           
 SET @varSQLIns = ''          
ELSE          
 SET @varSQLIns = 'INSERT INTO ' + @varArchiveTableName + ' SELECT * FROM ' + @varArchiveHistoryTableName + ' WHERE mapArchiveBeginLogID<=' + CAST(@intArchiveLoadLogID as varchar) + ' AND mapArchiveEndLogID>=' + CAST(@intArchiveLoadLogID as varchar) + '  
 
     
     
AND mapDirectionFlag=' + CAST(@mapDirectionFlag as varchar) + ' AND mapJobId=' + CAST(@intJobID as varchar) + ' AND mapSegmentID = ' + CAST(@intSegmentID AS VARCHAR)          
          
          
          
IF (@intPrintSQLOnly = 1)          
BEGIN          
  exec sp_PrintVarCharMax   ' CREATE TABLE #AllRecords   (   DataIORecordID bigint,    ArchiveDataIORecordID bigint,    Match bit    )  '            
  EXEC sp_PrintVarCharMax @varSQLDel          
  EXEC sp_PrintVarCharMax @varSQLIns          
END          
ELSE          
BEGIN          
  EXEC (@varSQLDel)          
  EXEC (@varSQLIns)          
END          
           
                    
                    
                    
   --Determine Join Clause            
   SET @varJoinFields=  'A.[MemberID] = B.[MemberID]'           
   SET @varJoinFields=  @varJoinFields + ' AND A.[mapSegmentID] = B.[mapSegmentID]'           
   SET @varJoinFields=  @varJoinFields + ' AND A.[mapDMTableID] = B.[mapDMTableID]'           
   SET @varJoinFields = @varJoinFields + ' AND ISNULL(A.[AdditionalInformation],'''') = ISNULL(B.[AdditionalInformation],'''')'           
   SET @varJoinFields = @varJoinFields + ' AND ISNULL(A.[OptionBAFFCode],'''') = ISNULL(B.[OptionBAFFCode],'''')'          
   SET @varJoinFields = @varJoinFields + ' AND A.[mapDirectionFlag] = B.[mapDirectionFlag]'             
   SET @varJoinFields = @varJoinFields + ' AND A.[mapJobId] = B.[mapJobId]'            
   SET @varJoinFields = @varJoinFields + ISNULL(@vcAdditionalClause, '')          
             
             
          
             
                 
                 
      /**********************************************************************************************            
                    Determine Fields to Track             
    ***************************************************************************************************/            
                 
             
          
   SELECT @varFieldList = COALESCE(@varFieldList + ', ', '') +  [Name] FROM  sys.columns  WHERE [object_id] = object_id(N'[dbo].[' + @varTableName + ']') AND Is_Identity=0 ORDER BY [column_id]            
            
            
   SELECT @varFieldChangeList = COALESCE(@varFieldChangeList + ' AND ', '') +              
        CASE WHEN  (SELECT system_type_id FROM sys.columns WHERE [object_id] = object_id(N'[dbo].[' + @varTableName + ']') AND Name = [FieldName]) <> 106             
          THEN 'ISNULL(A.' + [FieldName] + ','''')=ISNULL(B.' + [FieldName] + ','''')'             
          ELSE 'ISNULL(CONVERT(varchar, A.' + [FieldName] + '),'''')=ISNULL(CONVERT(varchar, B.' + [FieldName] + '),'''')'             
        END            
        FROM mapFieldFormats MFF             
        WHERE [CompareChanges] = 1             
         AND mapfileformatsid=@intMapFileFormatsID            
            
            
                   
      /**********************************************************************************************            
      DataIO and Archive Tables Full Outer Join Statement Generation           
    ***************************************************************************************************/            
            
             
   SET @varInsertStatement = 'INSERT INTO #AllRecords '            
   SET @varInsertStatement = @varInsertStatement + 'SELECT A.RecordID,B.RecordID,Match = CASE WHEN (' + ISNULL(@varFieldChangeList,'1=1') + ') THEN 1 ELSE 0 END'            
   SET @varInsertStatement = @varInsertStatement + ' FROM ' + @varTableName + ' AS A FULL OUTER JOIN ' + @varArchiveTableName + ' AS B'            
   SET @varInsertStatement = @varInsertStatement + ' ON ' + @varJoinFields            
   SET @varInsertStatement = @varInsertStatement + ' WHERE ISNULL(A.[mapDirectionFlag],' + CAST(@mapDirectionFlag AS VARCHAR) + ')=' + CAST(@mapDirectionFlag AS VARCHAR)            
   SET @varInsertStatement = @varInsertStatement + ' AND ISNULL(B.[mapDirectionFlag],' + CAST(@mapDirectionFlag AS VARCHAR) + ')=' + CAST(@mapDirectionFlag AS VARCHAR)            
   SET @varInsertStatement = @varInsertStatement + ' AND ISNULL(A.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)             
   SET @varInsertStatement = @varInsertStatement + ' AND ISNULL(B.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)             
   SET @varInsertStatement = @varInsertStatement + ' AND ISNULL(A.[mapSegmentID],' + CAST(@intSegmentID AS VARCHAR) + ') =' + CAST(@intSegmentID AS VARCHAR)             
   SET @varInsertStatement = @varInsertStatement + ' AND ISNULL(B.[mapSegmentID],' + CAST(@intSegmentID AS VARCHAR) + ') =' + CAST(@intSegmentID AS VARCHAR)            
       
           
       /**********************************************************************************************            
         --Mark all New Records --            
                
            
    ***************************************************************************************************/            
              
           
   SET @varNewStatement = 'UPDATE A SET IncludeInFile = CASE IncludeInFile WHEN 0 THEN 1 ELSE IncludeInFile END'             
   SET @varNewStatement = @varNewStatement + ',mapActionCode= ''N'' '          
   SET @varNewStatement = @varNewStatement + ' FROM ' + @varTableName + ' AS A '            
   SET @varNewStatement = @varNewStatement + ' INNER JOIN #AllRecords AS B ON A.RecordId = B.DataIORecordId '            
   SET @varNewStatement = @varNewStatement + ' WHERE A.[mapErrorCode] IS NULL AND ArchiveDataIORecordId IS NULL'            
             
             
     /**********************************************************************************************            
                  
      --Mark all Changed Records ---            
            
    ***************************************************************************************************/            
              
 IF @intDetectChange IN (1,2)          
 BEGIN          
   SET @varChangeStatement = 'UPDATE A SET IncludeInFile = ' + CASE @intDetectChange WHEN 2 THEN '1' ELSE 'IncludeInFile' END             
   SET @varChangeStatement = @varChangeStatement + ',mapActionCode=''C'''          
   SET @varChangeStatement = @varChangeStatement + ' FROM ' + @varTableName + ' AS A '            
   SET @varChangeStatement = @varChangeStatement + ' INNER JOIN #AllRecords AS B ON A.RecordId = B.DataIORecordId '            
   SET @varChangeStatement = @varChangeStatement + ' WHERE A.[mapErrorCode] IS NULL AND ArchiveDataIORecordId IS NOT NULL AND Match=0'            
 END          
           
           
           
           
           
           
 /****************************************************************************************************            
   Add back records from Archive where current record has changed            
   mapActionCode = TC            
  ****************************************************************************************************/            
  IF @intAddBackChange IN (1,2)            
   BEGIN                
    SET @varTempVal = ''            
                
    IF @intAddBackChange = 1            
     SET @varTempVal = '0 AS IncludeInFile'            
    IF @intAddBackChange = 2            
     SET @varTempVal = '1 AS IncludeInFile'            
                
                
    SET @varLogMsg = 'Temp Table: Archive table columns (AddBackChange IN (1,2))'            
              
              
                    
                   
   SET @varFieldList = REPLACE(@varFieldList,'IsaRecordID','B.IsaRecordID')               
   SET @varFieldList = REPLACE(@varFieldList,'GsRecordID','B.GsRecordID')               
   SET @varFieldList = REPLACE(@varFieldList,'StRecordID','B.StRecordID')                  
   SET @varFieldList = REPLACE(@varFieldList,'ParentRecordID','NULL')               
   SET @varFieldList = REPLACE(@varFieldList,'IncludeInFile',@varTempVal)             
   SET @varFieldList = REPLACE(@varFieldList,'ArchiveData','0')            
   SET @varFieldList = REPLACE(@varFieldList,'mapErrorCode','NULL')            
   SET @varFieldList = REPLACE(@varFieldList,'mapActionCode','TC')             
   SET @varFieldList = REPLACE(@varFieldList,'mapJobRunLogID',CAST(@intJobRunLogID AS Varchar))            
             
                  
   SET @varTermChangeStatement = 'INSERT INTO ' + @varTableName + ' SELECT ' + @varFieldList+  ' FROM ' + @varArchiveTableName + ' AS A INNER JOIN #AllRecords AS B ON A.RecordId = B.ArchiveDataIORecordId WHERE B.DataIORecordId IS NOT NULL AND Match=0 ' + 
  
    
      
        
@varIncludeInFile          
          
                 
                
                    
   END            
  /******************************************            
   End: IF @intAddBackChange IN (1,2)            
  ******************************************/            
           
           
IF (@intPrintSQLOnly = 1)          
BEGIN          
  EXEC sp_PrintVarCharMax @varInsertStatement          
  EXEC sp_PrintVarCharMax @varNewStatement          
  EXEC sp_PrintVarCharMax @varChangeStatement          
  EXEC sp_PrintVarCharMax @varTermChangeStatement          
  EXEC sp_PrintVarCharMax ' DROP Table #AllRecords'          
END          
ELSE          
BEGIN          
  EXEC (@varInsertStatement)          
        
        
        
      
      
      
  IF EXISTS(SELECT COUNT(archiveDataIORecordID)FROM #AllRecords GROUP BY DataIORecordID HAVING COUNT(DataIORecordID) > 1 )      
        
  RAISERROR('There are duplicate Key Fields!',16,1)        
        
  IF EXISTS(SELECT COUNT(archiveDataIORecordID)FROM #AllRecords GROUP BY archiveDataIORecordID HAVING COUNT(archiveDataIORecordID) > 1 )       
  RAISERROR('There are duplicate Key Fields!',16,1)          
        
        
  EXEC (@varNewStatement)          
  EXEC (@varChangeStatement)          
  EXEC (@varTermChangeStatement)          
  EXEC (' DROP Table #AllRecords')          
END          
            
            
          
                  
            
   END                  
           
           
           
              
             
/**************************************************            
 End: IF @varArchiveTableName IS NOT NULL            
**************************************************/            
            
               
         
          
          
END TRY        
          
  BEGIN CATCH        
             
                  
      --Get the SP name                  
   SELECT @varSPName = object_name(@@procid)                  
                  
   -- Store the Error Message in the var                  
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                  
                     
   --This will Raise the Error with the SP Name :: Error Message Set Above                  
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                  
                     
   /*************************************************************************                  
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                  
   *************************************************************************/                  
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                  
                     
                     
   RAISERROR(@varMessage, 16, 1)                
        
  END CATCH        
 END 

go
dba.stagetodbo
go
