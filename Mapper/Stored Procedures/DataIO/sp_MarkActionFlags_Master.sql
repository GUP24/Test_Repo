CREATE PROCEDURE [STAGE].[sp_MarkActionFlags_Master] 
  ( 
	@intClientID INT, 
	@intJobID    INT,
	@intJobsQueueID  INT, 
	@intmapTableId    int, 
	@intFileFormatID   int, 
	@varmapRecordType   varchar(10), 
	@varTableName     varchar(100), 
	@varArchiveTableName  varchar(100), 
	@varNewFlag     char(5), 
	@varChangedFlag    char(5), 
	@varTermedFlag    char(5), 
	@varTermedChangedFlag  char(5), 
	@bAddBackTerm    bit, 
	@bAddBackTermChange   bit, 
	@varJoinClause    varchar(300), 
	@intPrintSQLOnly   int=0 
 
  ) 
/****************************************************************** 
Purpose :   This will: 
   Mark the Records in the Table as 'N' for the new ones. 
   Mark the Records in the Table as 'C' for the changed ones 
   Mark the Records in the Table as 'T' for the termed ones 
   Mark the Records in the Table as 'TC' for the termed ones because of change 
 
Inputs  : 
	EmployersId 
	JobID 
	Map Table Id 
	File Format Id 
	map Record Type Value 
	DataIO Table Name 
	DataIO Archive Table Name 
	Flag to use to identify New Records 
	Flag to use to identify Changed Records 
	Flag to use to identify Termed Records 
	Flag to use to identify Termed Changed Records 
	Add Back Term 
	Add Back Term Change 
	Join Clause 
	Print Dynamic SQL do not execute 
 
Returns :   None 
 
Authors : Gaye Finn  04/02/2013 
 

 
Example: 
 
*******************************************************************/ 
AS 
 
SET NOCOUNT ON 
 
DECLARE @intLogLoadID    int 
DECLARE @intError     int 
DECLARE @varMessage     varchar(255) 
DECLARE @varSPName     varchar(50) 
DECLARE @varStoredProc    varchar(200) 
DECLARE @varLogMsg     varchar(200) 
 
 
DECLARE @iLogRowCount  int 
DECLARE @iLogRowIncrement int 
 
 
DECLARE @varUpdateStatement   varchar(MAX) 
DECLARE @varSelectStatement   varchar(MAX) 
DECLARE @varTermStatement   varchar(MAX) 
DECLARE @varTermChangeStatement  varchar(MAX) 
DECLARE @varJoinFields    varchar(MAX) 
DECLARE @varFieldList    varchar(MAX) 
DECLARE @varFieldChangeList   varchar(MAX) 
 
 
BEGIN 
 
 
/* 
DECLARE 
@intClient int, 
@intJobId      int, 
@intmapTableId    int, 
@intFileFormatID   int, 
@varmapRecordType   varchar(10), 
@varTableName     varchar(100), 
@varArchiveTableName  varchar(100), 
@varNewFlag     char(5), 
@varChangedFlag    char(5), 
@varTermedFlag    char(5), 
@varTermEdChangedFlag  char(5), 
@bAddBackTerm    bit, 
@bAddBackTermChange   bit, 
@varJoinClause    varchar(500), 
@intPrintSQLOnly   int 
 
SELECT 
	@intEmployersId = 22023 
	,@intJobId   =1467 
	,@intmapTableId=1504 
	,@intFileFormatID= 1531 
	,@varmapRecordType='D' 
	,@varTableName = 'DataIOGeneric' 
	,@varArchiveTableName='ArchiveDataIOGeneric' 
	,@varNewFlag='N' 
	,@varChangedFlag='C' 
	,@varTermedFlag='T' 
	,@varTermedChangedFlag='TC' 
	,@bAddBackTerm=1 
	,@bAddBackTermChange=1 
	,@varJoinClause='A.KeyField1=B.KeyField1' 
	,@intPrintSQLOnly=1 
*/ 
 
BEGIN TRY 
 
SET @varStoredProc = 'sp_MarkActionFlags_Master' 
 
 
 
 
 IF @varArchiveTableName IS NOT NULL AND EXISTS(select sc.* from sysobjects so inner join syscolumns sc on so.[id] = sc.[id] where so.xtype = 'u' 
     and so.name = @varArchiveTableName) 
  BEGIN 
 
 
 
   --Determine Full Field List to extract from Archive table for 'T'/'TC' Records 
   SELECT @varFieldList = COALESCE(@varFieldList + ', ', '') +   '[' + [Name] + ']' FROM  sys.columns  WHERE [object_id] = object_id(N'[dbo].[' + @varTableName + ']') AND Is_Identity=0 ORDER BY [column_id] 
 
   --Determine Fields to Track 


   SELECT @varFieldChangeList = COALESCE(@varFieldChangeList + ' OR ', '') + 
        CASE WHEN  (SELECT system_type_id FROM sys.columns WHERE [object_id] = object_id(N'[dbo].[' + @varTableName + ']') AND Name = [FieldName]) <> 106 
          THEN 'ISNULL(A.[' + [FieldName] + '],'''')!=ISNULL(B.[' + [FieldName] + '],'''')' 
          ELSE 'ISNULL(CONVERT(varchar, A.[' + [FieldName] + ']),'''')!=ISNULL(CONVERT(varchar, B.[' + [FieldName] + ']),'''')' 
        END 
        FROM mapFieldFormats MFF 
        WHERE [CompareChanges] = 1 
        AND [mapTablesID] = @intmapTableId 
        AND mapfileformatsid=@intFileFormatID 
 
 
   --Determine Join Clause 
   SET @varJoinFields=  @varJoinClause 
   SET @varJoinFields = @varJoinFields + ' AND A.[mapJobId] = B.[mapJobId]' 
 
   /*
   --Synchronize source data with target
   Declare @varMergeStatement VARCHAR(MAX)
   Set @varMergeStatement = 
		'MERGE INTO ' + @varArchiveTableName + ' AS t ' + 
		'USING ' + @varTableName + ' AS s '    +
        'ON ' + @varJoinFields  + 
     WHEN MATCHED THEN
        --Row exists and data is different
        UPDATE SET s.mapArchiveRecordID = t.mapRecordID,s.mapActionCode=CASE WHEN (' + ISNULL(@varFieldChangeList,'1=1') + ') THEN' + ISNULL(RTRIM(@varChangedFlag),'C') + 'ELSE NULL END)
    WHEN NOT MATCHED THEN 
		 UPDATE SET s.mapActionCode=' + ISNULL(RTRIM(@varNewFlag),'N') +
    'WHEN SOURCE NOT MATCHED THEN 
        --Row exists in target but not in source
        DELETE OUTPUT$action, inserted.id, deleted.id'
 
   */
 
 
 
--Synchronize source data with target
Declare @varMergeStatement VARCHAR(MAX)
Set @varMergeStatement = 
'MERGE varTableName AS A
USING (varArchiveTableName) AS B
ON ' + @varJoinFields  + 
'WHEN MATCHED THEN 
UPDATE SET s.mapArchiveRecordID = t.mapRecordID,s.mapActionCode=CASE WHEN (' + ISNULL(@varFieldChangeList,'''1=1''') + ') THEN' + ISNULL(RTRIM(@varChangedFlag),'''C''') + 'ELSE NULL END)
WHEN NOT MATCHED BY SOURCE THEN
 UPDATE SET A.mapActionCode=' + ISNULL(RTRIM(@varNewFlag),'N') +
'WHEN NOT MATCHED BY TARGET AND (@bAddBackTerm=1) 
INSERT (' + @varFieldList + ') VALUES (' + @varFieldList + ');'
 


 




 
 
 
   --Perform full outer join on DataIO table and corresponding Archive Table and place in Temp Table 
   SET @varSelectStatement = 'INSERT INTO #AllRecords ' 
   SET @varSelectStatement = @varSelectStatement + 'SELECT A.mapRecordID,B.mapRecordID,Match = CASE WHEN (' + ISNULL(@varFieldChangeList,'1=1') + ') THEN 1 ELSE 0 END' 
   SET @varSelectStatement = @varSelectStatement + ' FROM ' + @varTableName + ' AS A FULL OUTER JOIN ' + @varArchiveTableName + ' AS B' 
   SET @varSelectStatement = @varSelectStatement + ' ON ' + @varJoinFields 
 
   SET @varSelectStatement = @varSelectStatement + ' WHERE ISNULL(A.[mapJobId],' + CAST(@intJobId AS VARCHAR) + ') =' + CAST(@intJobId AS VARCHAR) 
   SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(B.[mapJobId],' + CAST(@intJobId AS VARCHAR) + ') =' + CAST(@intJobId AS VARCHAR) 
   IF (ISNULL(@varmapRecordType,'') <> '') SET @varSelectStatement = @varSelectStatement + ' AND (A.mapRecordType=''' + @varmapRecordType + ''' OR B.mapRecordType=''' +  @varmapRecordType + ''')' 

 
 
   --Mark all New Records -- 
   --Mark all Changed Records --- 
 
   SET @varUpdateStatement = 'UPDATE A SET mapActionCode= ' 
   SET @varUpdateStatement = @varUpdateStatement + ' CASE WHEN ArchiveDataIORecordId IS NULL THEN ''' + ISNULL(RTRIM(@varNewFlag),'N') + ''' WHEN ArchiveDataIORecordId IS NOT NULL AND Match=0 THEN ''' + ISNULL(RTRIM(@varChangedFlag),'N') +  ''' ELSE NULL'

   SET @varUpdateStatement = @varUpdateStatement + ' END FROM ' + @varTableName + ' AS A ' 
   SET @varUpdateStatement = @varUpdateStatement + ' INNER JOIN #AllRecords AS B ON A.mapRecordId = B.DataIORecordId ' 
   SET @varUpdateStatement = @varUpdateStatement + ' WHERE A.[mapErrorCode] IS NULL ' 
 

 
   SET @varFieldList = REPLACE(@varFieldList,'[mapErrorCode]','NULL') 
   SET @varFieldList = REPLACE(@varFieldList,'[mapActionCode]','''' + ISNULL(RTRIM(@varTermedFlag) + '''','T')) 
   SET @varFieldList = REPLACE(@varFieldList,'[mapJobRunLogID]',CAST(@intLogLoadID AS Varchar)) 
 
 
   --Add Back Termed Records from Archive Table-- 
 
   IF (@bAddBackTerm=1) 
   BEGIN 
 
    SET @varTermStatement = 'INSERT INTO ' + @varTableName + ' SELECT ' + @varFieldList+  ' FROM ' + @varArchiveTableName + ' AS A INNER JOIN #AllRecords AS B ON A.mapRecordId = B.ArchiveDataIORecordId WHERE B.DataIORecordId IS NULL' 
 
 
   END 
 
 
   --Add Back Termed Changed Records from Archive Table -- 
 
   IF (@bAddBackTermChange=1) 
   BEGIN 
 
    SET @varFieldList = REPLACE(@varFieldList,ISNULL('''' + RTRIM(@varTermedFlag) + ''',','''T'','),ISNULL('''' + RTRIM(@varTermedChangedFlag) + ''',','''TC'',')) 
 
    SET @varTermChangeStatement = 'INSERT INTO ' + @varTableName + ' SELECT ' + @varFieldList+  ' FROM ' + 
		@varArchiveTableName + ' AS A INNER JOIN #AllRecords AS B ON A.mapRecordId = B.ArchiveDataIORecordId WHERE B.DataIORecordId IS NOT NULL AND Match=0'

 
 
 
 
 
 

 
 
   END 
 
 
  IF (@intPrintSQLOnly = 0) 
   BEGIN 
     EXEC (@varSelectStatement)            EXEC (@varUpdateStatement) 

     EXEC (@varTermStatement) 

     EXEC (@varTermChangeStatement) 

   END 
  ELSE 
   BEGIN 
    PRINT ('CREATE TABLE #AllRecords (DataIORecordID bigint,ArchiveDataIORecordID bigint,Match bit)') 
    EXEC sp_PrintVarCharMax @varSelectStatement 
    EXEC sp_PrintVarCharMax @varUpdateStatement 
    EXEC sp_PrintVarCharMax @varTermStatement 
    EXEC sp_PrintVarCharMax @varTermChangeStatement 
   END 
 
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
   EXEC sp_dp_LogDataProcessorState @intJobId, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0 
 
 
   RAISERROR(@varMessage, 16, 1) 
 
   END CATCH; 
 
 
 

SET @iLogRowIncrement=0 
 
--Loop Through all the Log Messages and insert into database 
WHILE (@iLogRowIncrement < @iLogRowCount) 
  BEGIN 
   SET @iLogRowIncrement = @iLogRowIncrement + 1 

   EXEC sp_dp_LogDataProcessorState @intJobId, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1 
  END 
 
 
 
 
 
END 
RETURN 

go
dba.stagetodbo
go
