--EXEC dba.StageToDBO      
--DROP PROCEDURE DBO.[sp_BATL_MarkActionFlags]      
--DROP PROCEDURE STAGE.[sp_BATL_MarkActionFlags]      
      
      
CREATE PROCEDURE [stage].[sp_BATL_MarkActionFlags]      
  (
   @mapEmployersId    int,
   @mapJobsId      int,
   @mapDirectionFlag   smallint,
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

Inputs  :   EmployersId          @mapEmployersId
   JobID           @mapJobsId
   Direction Flag         @mapDirectionFlag
   Map Table Id         @intmapTableId
   File Format Id         @intFileFormatID
   map Record Type Value       @varmapRecordType
   DataIO Table Name        @varTableName
   DataIO Archive Table Name      @varArchiveTableName
   Flag to use to identify New Records    @varNewFlag
   Flag to use to identify Changed Records   @varChangedFlag
   Flag to use to identify Termed Records   @varTermedFlag
   Flag to use to identify Termed Changed Records @varTermedChangedFlag
   Add Back Term         @bAddBackTerm
   Add Back Term Change       @bAddBackTermChange
   Join Clause          @varJoinClause
   Print Dynamic SQL do not execute    @intPrintSQLOnly

Returns :   None

Authors : Gaye Finn  10/06/2010

History: Gaye Finn  01/06/2011
    -Bug Fix - Change mapLoadLogId when adding back terms
    -Bug Fix - Change replace when adding back term changes
   J Gannaway  05/06/2011
    - Changed varchar's that hold dynamic sql to varchar(MAX)
    - Incorporated the use of sp_PrintVarCharMax to PRINT out
      the varchar(MAX) variables as PRINT truncates varchars
      at 8000 characters
   J Gannaway  06/06/2011
    - Added logic when defining @varFieldChangeList so that
      the ISNULL statements use a CONVERT when dealing with
      decimal data types (xType = 106)
   G Finn 11/03/2011
 - Changed to include [' and ']' between field names (required for Death Benefit   QC #144803)

	Larry Huse 3/28/16 - QC 205127 - Removed @Logs table and changed the logging to the DataProcessMonitor to occur as each step is run.
						This will allow us to get accurate timings of the long running steps.

			L Huse 5/26/16
				- Incident ticket #147760 - Changed from temp table #AllRecords to run-time created permanent
					table using dynamic SQL to reduce the impact on the TempDB database and hopefully improve
					performance.

Example: EXEC stage.sp_BATL_MarkActionFlags   @mapEmployersID=7001,
              @mapJobsId=1450,
              @mapDirectionFlag=0,
              @intmapTableId=1504,
              @intFileFormatID=1516,
              @varmapRecordType='IB',
              @varTableName = 'DataIOGeneric',
              @varArchiveTableName='ArchiveDataIOGeneric',
              @varNewFlag='A' ,
              @varChangedFlag='C',
              @varTermedFlag='D',
              @varTermedChangedFlag='TC',
              @bAddBackTerm=1,
              @bAddBackTermChange=1,
              @varJoinClause='A.KeyField1=B.KeyField1 and A.KeyField2 = B.KeyField2',
              @intPrintSQLOnly=1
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
DECLARE @mapEmployersId    int,
  @mapJobsId      int,
  @mapDirectionFlag   smallint,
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

SELECT @mapEmployersId = 22023
  ,@mapJobsId   =1467
  ,@mapDirectionFlag=0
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

SET @varStoredProc = object_name(@@procid)

--Create a table variable to hold log messages
--DECLARE @Logs TABLE (ID int IDENTITY(1,1), Msg VARCHAR(200))

/*************************************************************************
 Get current Load Log ID for this job
*************************************************************************/
EXEC sp_dp_GetCurrentLoadLogID @mapJobsId, @intLogLoadID OUTPUT

--INSERT INTO @Logs Values ('Get Load Log ID')

	select @varLogMsg = 'Get Load Log ID'
	EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1


 IF @varArchiveTableName IS NOT NULL AND EXISTS(select sc.* from sys.objects so inner join sys.columns sc on so.object_ID = sc.object_ID where so.type = 'u'
     and so.name = @varArchiveTableName)
  BEGIN

	  		/* lsh 5/26/16 - Incident Ticket #147760 */
	
		declare @TableSchema varchar(25) = 'dbo'
		declare @TableName varchar(100) = 'BATL_MARKACTIONFLAGS_TABLE_TempAllRecords_' + convert(varchar(10),@mapJobsID)
		declare @createSQL varchar(max)
		declare @insertSQL varchar(max)
		declare @selectSQL varchar(max)
		declare @dropSQL varchar(max)
		declare @RecordCountSQL varchar(max)
		declare @CreateIndexSQL varchar(max)
		declare @CountResults table (CountReturned INT)

		select @dropSQL = 'IF OBJECT_ID(''' + @TableSchema + '.' + @TableName +  ''', ''U'') IS NOT NULL 
		  DROP TABLE ' + @TableSchema + '.' + @TableName + ';'

		select @createSQL = 'CREATE TABLE ' + @TableSchema + '.' + @TableName + '
		  (
		  DataIORecordID bigint,
		  ArchiveDataIORecordID bigint,
		  Match bit
		  )
		  '

		select @CreateIndexSQL = 
		'create index ix_' + @TableName + '_DataIORecordID on ' + @TableSchema + '.' + @TableName + ' (DataIORecordID)
		 create index ix_' + @TableName + '_ArchiveDataIORecordID on ' + @TableSchema + '.' + @TableName + ' (ArchiveDataIORecordID)
		'

			  SET  @varLogMsg = 'Create SQL:' + @createSQL

			  EXEC sp_dp_LogDataProcessorState   @mapJobsID, @intLogLoadID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		exec (@dropSQL)
		exec (@createSQL)

  --CREATE TABLE #AllRecords
  --(
  --DataIORecordID bigint,
  --ArchiveDataIORecordID bigint,
  --Match bit
  --)

   --Determine Join Clause
   SET @varJoinFields=  @varJoinClause
   --SET @varJoinFields = @varJoinFields + ' AND A.[mapDirectionFlag] = B.[mapDirectionFlag]'
   --SET @varJoinFields = @varJoinFields + ' AND A.[mapJobId] = B.[mapJobId]'


   --Determine Full Field List to extract from Archive table for 'T'/'TC' Records
   SELECT @varFieldList = COALESCE(@varFieldList + ', ', '') +   '[' + [Name] + ']' FROM  sys.columns  WHERE [object_id] = object_id(N'[dbo].[' + @varTableName + ']') AND Is_Identity=0 and is_computed = 0 ORDER BY [column_id]

   --Determine Fields to Track
   -- SELECT @varFieldChangeList = COALESCE(@varFieldChangeList + ' AND ', '') +  'ISNULL(A.' + [FieldName] + ','''')=ISNULL(B.' + [FieldName] + ','''')' 
   -- FROM mapFieldFormats MFF WHERE  [CompareChanges] = 1 AND  [mapTablesID] = @intmapTableId and mapfileformatsid=@intFileFormatID

   SELECT @varFieldChangeList = COALESCE(@varFieldChangeList + ' AND ', '') +
        CASE WHEN  (SELECT system_type_id FROM sys.columns WHERE [object_id] = object_id(N'[dbo].[' + @varTableName + ']') AND Name = [FieldName]) <> 106
          THEN 'ISNULL(A.[' + [FieldName] + '],'''')=ISNULL(B.[' + [FieldName] + '],'''')'
          ELSE 'ISNULL(CONVERT(varchar, A.[' + [FieldName] + ']),'''')=ISNULL(CONVERT(varchar, B.[' + [FieldName] + ']),'''')'
        END
        FROM mapFieldFormats MFF
        WHERE [CompareChanges] = 1
        AND [mapTablesID] = @intmapTableId
        AND mapfileformatsid=@intFileFormatID

declare @varIndexFields varchar(max)
declare @xml xml, @s varchar(max) 

select @s = @varJoinClause

set @xml = N'<root><r>' + replace(@s,' and ','</r><r>') + '</r></root>'

select 
  t.value('.','varchar(max)') as delimitedItems
into #Items
from @xml.nodes('//root/r') as a(t)

update #Items
set delimitedItems = ltrim(rtrim(substring(delimitedItems,0,charindex('=',delimitedItems))))


update #Items
set delimitedItems = right(delimitedItems,len(delimitedItems)-charindex('.',delimitedItems))


update #Items
set delimitedItems = left(delimitedItems,charindex(',',delimitedItems)-1)
where charindex(',',delimitedItems) > 0



select @varIndexFields = COALESCE(@varIndexFields + ',', '') +  ltrim(rtrim(delimitedItems))
from #Items

drop table #Items

	declare @createTempDataIOTableSQL varchar(max)
	declare @createTempArchiveDataIOTableSQL varchar(max)
	declare @createTempCombinedSQL varchar(max)

select @createTempDataIOTableSQL = 'Select * into #TempDataIO from ' + @varTableName + ' where mapJobID = ' + CAST(@mapJobsId AS VARCHAR(10))  + ' AND mapDirectionFlag=' + CAST(@mapDirectionFlag as varchar) 

if @varTableName not like '%LargeKeys%'
begin
	select @createTempDataIOTableSQL = @createTempDataIOTableSQL + + '
	create index ix_TempDataIO on #TempDataIO (' + @varIndexFields + ')'
end
else
begin
	select @createTempDataIOTableSQL = @createTempDataIOTableSQL + + '
	create index ix_TempDataIO on #TempDataIO (KeyField1, KeyField2)'

end

	if @varIndexFields not like '%mapRecordType%'
	begin
		select @createTempDataIOTableSQL = @createTempDataIOTableSQL + '
			create index ix_TempDataIO_2 on #TempDataIO (mapRecordType) include (mapRecordID, ' + @varIndexFields + ')'
	end



select @createTempArchiveDataIOTableSQL = 'select * into #TempArchiveDataIO from ' + @varArchiveTableName + ' where mapJobID = ' + CAST(@mapJobsId AS VARCHAR(10))  + ' AND mapDirectionFlag=' + CAST(@mapDirectionFlag as varchar) 

if @varTableName not like '%LargeKeys%'
begin
	select @createTempArchiveDataIOTableSQL = @createTempArchiveDataIOTableSQL + ' 
	create index ix_ArchiveTempDataIO on #TempArchiveDataIO (' + @varIndexFields + ')'
end
else
begin
	select @createTempArchiveDataIOTableSQL = @createTempArchiveDataIOTableSQL + ' 
	create index ix_ArchiveTempDataIO on #TempArchiveDataIO (KeyField1, KeyField2)'

end

	if @varIndexFields not like '%mapRecordType%'
	begin
		select @createTempArchiveDataIOTableSQL = @createTempArchiveDataIOTableSQL + '
			create index ix_ArchiveTempDataIO_2 on #TempArchiveDataIO (mapRecordType) include (mapRecordID, ' + @varIndexFields + ')'
	end


select @createTempCombinedSQL = @createTempDataIOTableSQL + ' 
' + @createTempArchiveDataIOTableSQL

	SET @varSelectStatement = @createTempCombinedSQL + '
		 INSERT INTO ' + @TableSchema + '.' + @TableName + ' '
   SET @varSelectStatement = @varSelectStatement + 'SELECT A.mapRecordID,B.mapRecordID,Match = CASE WHEN (' + ISNULL(@varFieldChangeList,'1=1') + ') THEN 1 ELSE 0 END'      
   SET @varSelectStatement = @varSelectStatement + ' FROM #TempDataIO AS A  JOIN #TempArchiveDataIO AS B'      
   SET @varSelectStatement = @varSelectStatement + ' ON ' + @varJoinFields      
   IF (ISNULL(@varmapRecordType,'') <> '') SET @varSelectStatement = @varSelectStatement + ' WHERE (A.mapRecordType=''' + @varmapRecordType + ''' OR B.mapRecordType=''' +  @varmapRecordType + ''')'      

   set @varSelectStatement = @varSelectStatement + ' union all '
   SET @varSelectStatement = @varSelectStatement + 'SELECT A.mapRecordID,null,Match = 0'      
   SET @varSelectStatement = @varSelectStatement + ' FROM #TempDataIO AS A LEFT JOIN #TempArchiveDataIO AS B'      
   SET @varSelectStatement = @varSelectStatement + ' ON ' + @varJoinFields      
   SET @varSelectStatement = @varSelectStatement + ' WHERE B.mapJobID is null'
     
   IF (ISNULL(@varmapRecordType,'') <> '') SET @varSelectStatement = @varSelectStatement + ' AND (A.mapRecordType=''' + @varmapRecordType + ''')'      

   set @varSelectStatement = @varSelectStatement + ' union all '
   SET @varSelectStatement = @varSelectStatement + 'SELECT null,B.mapRecordID, Match = 0'      
   SET @varSelectStatement = @varSelectStatement + ' FROM #TempArchiveDataIO AS B LEFT JOIN #TempDataIO AS A' 
   SET @varSelectStatement = @varSelectStatement + ' ON ' + @varJoinFields      
   SET @varSelectStatement = @varSelectStatement + ' WHERE A.mapJobID is null'
     
   IF (ISNULL(@varmapRecordType,'') <> '') SET @varSelectStatement = @varSelectStatement + ' AND (B.mapRecordType=''' + @varmapRecordType + ''')'      



   --Perform full outer join on DataIO table and corresponding Archive Table and place in Temp Table

	/* lsh 5/26/16 - Incident Ticket #147760 - Replaced #AllRecords with @TableName 
	Also changed it from a full outer join to a union of 3 queries.  One with a normal join.  The other two with left joins that check to see
	if there are null in the joined tables.*/
	--SET @varSelectStatement = 'INSERT INTO ' + @TableSchema + '.' + @TableName + ' '
 --  SET @varSelectStatement = @varSelectStatement + 'SELECT A.mapRecordID,B.mapRecordID,Match = CASE WHEN (' + ISNULL(@varFieldChangeList,'1=1') + ') THEN 1 ELSE 0 END'
 --  SET @varSelectStatement = @varSelectStatement + ' FROM ' + @varTableName + ' AS A  JOIN ' + @varArchiveTableName + ' AS B'
 --  SET @varSelectStatement = @varSelectStatement + ' ON ' + @varJoinFields
	--														+ ' and isnull(a.[mapDirectionFlag],' 
	--															+  CAST(@mapDirectionFlag AS VARCHAR) + ')=' 
	--															+ ' isnull(b.[mapDirectionFlag],' 
	--															+  CAST(@mapDirectionFlag AS VARCHAR) + ')'
	--														+ ' and isnull(a.[mapJobId],' 
	--															+  CAST(@mapJobsId AS VARCHAR) + ')=' 
	--															+ ' isnull(b.[mapJobId],' 
	--															+  CAST(@mapJobsId AS VARCHAR) + ')'
 --  SET @varSelectStatement = @varSelectStatement + ' WHERE ISNULL(A.[mapDirectionFlag],' + CAST(@mapDirectionFlag AS VARCHAR) + ')=' + CAST(@mapDirectionFlag AS VARCHAR)
 --  SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(A.[mapJobId],' + CAST(@mapJobsId AS VARCHAR) + ') =' + CAST(@mapJobsId AS VARCHAR)
 --  IF (ISNULL(@varmapRecordType,'') <> '') SET @varSelectStatement = @varSelectStatement + ' AND (A.mapRecordType=''' + @varmapRecordType + ''' OR B.mapRecordType=''' +  @varmapRecordType + ''')'

 --  set @varSelectStatement = @varSelectStatement + ' union all '
 --  SET @varSelectStatement = @varSelectStatement + 'SELECT A.mapRecordID,null,Match = 0'
 --  SET @varSelectStatement = @varSelectStatement + ' FROM ' + @varTableName + ' AS A LEFT JOIN ' + @varArchiveTableName + ' AS B'
 --  SET @varSelectStatement = @varSelectStatement + ' ON ' + @varJoinFields
	--														+ ' and isnull(a.[mapDirectionFlag],' 
	--															+  CAST(@mapDirectionFlag AS VARCHAR) + ')=' 
	--															+ ' isnull(b.[mapDirectionFlag],' 
	--															+  CAST(@mapDirectionFlag AS VARCHAR) + ')'
	--														+ ' and isnull(a.[mapJobId],' 
	--															+  CAST(@mapJobsId AS VARCHAR) + ')=' 
	--															+ ' isnull(b.[mapJobId],' 
	--															+  CAST(@mapJobsId AS VARCHAR) + ')'
 --  SET @varSelectStatement = @varSelectStatement + ' WHERE ISNULL(A.[mapDirectionFlag],' + CAST(@mapDirectionFlag AS VARCHAR) + ')=' + CAST(@mapDirectionFlag AS VARCHAR)
 --  SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(A.[mapJobId],' + CAST(@mapJobsId AS VARCHAR) + ') =' + CAST(@mapJobsId AS VARCHAR)
 --  set @varSelectStatement = @varSelectStatement + ' and B.mapJobID is null'

 --  IF (ISNULL(@varmapRecordType,'') <> '') SET @varSelectStatement = @varSelectStatement + ' AND (A.mapRecordType=''' + @varmapRecordType + ''')'

 --  set @varSelectStatement = @varSelectStatement + ' union all '
 --  SET @varSelectStatement = @varSelectStatement + 'SELECT null,B.mapRecordID, Match = 0'
 --  SET @varSelectStatement = @varSelectStatement + ' FROM ' + @varArchiveTableName + ' AS B LEFT JOIN ' +   @varTableName   + ' AS A' 
 --  SET @varSelectStatement = @varSelectStatement + ' ON ' + @varJoinFields
	--														+ ' and isnull(a.[mapDirectionFlag],' 
	--															+  CAST(@mapDirectionFlag AS VARCHAR) + ')=' 
	--															+ ' isnull(b.[mapDirectionFlag],' 
	--															+  CAST(@mapDirectionFlag AS VARCHAR) + ')'
	--														+ ' and isnull(a.[mapJobId],' 
	--															+  CAST(@mapJobsId AS VARCHAR) + ')=' 
	--															+ ' isnull(b.[mapJobId],' 
	--															+  CAST(@mapJobsId AS VARCHAR) + ')'
 --  SET @varSelectStatement = @varSelectStatement + ' WHERE ISNULL(B.[mapDirectionFlag],' + CAST(@mapDirectionFlag AS VARCHAR) + ')=' + CAST(@mapDirectionFlag AS VARCHAR)
 --  SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(B.[mapJobId],' + CAST(@mapJobsId AS VARCHAR) + ') =' + CAST(@mapJobsId AS VARCHAR)
 --  set @varSelectStatement = @varSelectStatement + ' and A.mapJobID is null'

 --  IF (ISNULL(@varmapRecordType,'') <> '') SET @varSelectStatement = @varSelectStatement + ' AND (B.mapRecordType=''' + @varmapRecordType + ''')'



   --SET @varSelectStatement = 'INSERT INTO #AllRecords '
   --SET @varSelectStatement = @varSelectStatement + 'SELECT A.mapRecordID,B.mapRecordID,Match = CASE WHEN (' + ISNULL(@varFieldChangeList,'1=1') + ') THEN 1 ELSE 0 END'
   --SET @varSelectStatement = @varSelectStatement + ' FROM ' + @varTableName + ' AS A FULL OUTER JOIN ' + @varArchiveTableName + ' AS B'
   --SET @varSelectStatement = @varSelectStatement + ' ON ' + @varJoinFields
   --SET @varSelectStatement = @varSelectStatement + ' WHERE ISNULL(A.[mapDirectionFlag],' + CAST(@mapDirectionFlag AS VARCHAR) + ')=' + CAST(@mapDirectionFlag AS VARCHAR)
   --SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(B.[mapDirectionFlag],' + CAST(@mapDirectionFlag AS VARCHAR) + ')=' + CAST(@mapDirectionFlag AS VARCHAR)
   --SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(A.[mapJobId],' + CAST(@mapJobsId AS VARCHAR) + ') =' + CAST(@mapJobsId AS VARCHAR)
   --SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(B.[mapJobId],' + CAST(@mapJobsId AS VARCHAR) + ') =' + CAST(@mapJobsId AS VARCHAR)
   --IF (ISNULL(@varmapRecordType,'') <> '') SET @varSelectStatement = @varSelectStatement + ' AND (A.mapRecordType=''' + @varmapRecordType + ''' OR B.mapRecordType=''' +  @varmapRecordType + ''')'
--   INSERT INTO @Logs Values ('DataIO and Archive Tables Full Outer Join Statement Generation')





	select @varLogMsg = 'DataIO and Archive Tables Full Outer Join Statement Generation'
	EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1

	  exec (@CreateIndexSQL)

   --Mark all New Records --
   --Mark all Changed Records ---

   SET @varUpdateStatement = 'UPDATE A SET mapActionCode= '
   SET @varUpdateStatement = @varUpdateStatement + ' CASE WHEN ArchiveDataIORecordId IS NULL THEN ''' 
								+ ISNULL(RTRIM(@varNewFlag),'N') 
								+ ''' WHEN ArchiveDataIORecordId IS NOT NULL AND Match=0 THEN ''' 
								+ ISNULL(RTRIM(@varChangedFlag),'N') +  ''' ELSE NULL'



   SET @varUpdateStatement = @varUpdateStatement + ' END FROM ' + @varTableName + ' AS A '
	/* lsh 5/26/16 - Incident Ticket #147760 - Replaced #AllRecords with @TableName */
   SET @varUpdateStatement = @varUpdateStatement + ' INNER JOIN ' + @TableSchema + '.' + @TableName + ' AS B ON A.mapRecordId = B.DataIORecordId '
--   SET @varUpdateStatement = @varUpdateStatement + ' INNER JOIN #AllRecords AS B ON A.mapRecordId = B.DataIORecordId '
   SET @varUpdateStatement = @varUpdateStatement + ' WHERE A.[mapErrorCode] IS NULL '

   --INSERT INTO @Logs Values ('New and Changed Record Statement Generation')

	select @varLogMsg = 'New and Changed Record Statement Generation'
	EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1

   SET @varFieldList = REPLACE(@varFieldList,'[mapErrorCode]','NULL')
   SET @varFieldList = REPLACE(@varFieldList,'[mapActionCode]','''' + ISNULL(RTRIM(@varTermedFlag) + '''','T'))
   SET @varFieldList = REPLACE(@varFieldList,'[mapJobRunLogID]',CAST(@intLogLoadID AS Varchar))


   --Add Back Termed Records from Archive Table--

   IF (@bAddBackTerm=1)
   BEGIN
	/* lsh 5/26/16 - Incident Ticket #147760 - Replaced #AllRecords with @TableName */

    SET @varTermStatement = 'INSERT INTO ' + @varTableName + ' SELECT ' + @varFieldList
								+  ' FROM ' + @varArchiveTableName 
								+ ' AS A INNER JOIN ' + @TableSchema + '.' + @TableName + ' AS B 
										ON A.mapRecordId = B.ArchiveDataIORecordId 
									WHERE B.DataIORecordId IS NULL'

    --SET @varTermStatement = 'INSERT INTO ' + @varTableName + ' SELECT ' + @varFieldList
				--				+  ' FROM ' + @varArchiveTableName 
				--				+ ' AS A INNER JOIN #AllRecords AS B 
				--						ON A.mapRecordId = B.ArchiveDataIORecordId 
				--					WHERE B.DataIORecordId IS NULL'

--    INSERT INTO @Logs Values ('Add Back Termed Records Statement Generation')

	select @varLogMsg = 'Add Back Termed Records Statement Generation'
	EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1


   END


   --Add Back Termed Changed Records from Archive Table --

   IF (@bAddBackTermChange=1)
   BEGIN

    SET @varFieldList = REPLACE(@varFieldList,ISNULL('''' + RTRIM(@varTermedFlag) + ''',','''T'','),ISNULL('''' + RTRIM(@varTermedChangedFlag) + ''',','''TC'','))

	/* lsh 5/26/16 - Incident Ticket #147760 - Replaced #AllRecords with @TableName */

    SET @varTermChangeStatement = 'INSERT INTO ' + @varTableName + ' SELECT ' + @varFieldList
								+  ' FROM ' + @varArchiveTableName 
								+ ' AS A INNER JOIN ' + @TableSchema + '.' + @TableName + ' AS B 
										ON A.mapRecordId = B.ArchiveDataIORecordId 
									WHERE B.DataIORecordId IS NOT NULL AND Match=0'

    --SET @varTermChangeStatement = 'INSERT INTO ' + @varTableName + ' SELECT ' + @varFieldList
				--				+  ' FROM ' + @varArchiveTableName 
				--				+ ' AS A INNER JOIN #AllRecords AS B 
				--						ON A.mapRecordId = B.ArchiveDataIORecordId 
				--					WHERE B.DataIORecordId IS NOT NULL AND Match=0'



    --INSERT INTO @Logs Values ('Add Back Term Changed Record Statement Generation')

	select @varLogMsg = 'Add Back Term Changed Record Statement Generation'
	EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1

   END


  IF (@intPrintSQLOnly = 0)
   BEGIN
     EXEC (@varSelectStatement)            EXEC (@varUpdateStatement)
     --INSERT INTO @Logs Values ('Marked New And Changed Records for:' + @varTableName)

	select @varLogMsg = 'Marked New And Changed Records for:' + @varTableName
	EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1

     EXEC (@varTermStatement)
     --INSERT INTO @Logs Values ('Added Termed Records to Table:' + @varTableName )

	select @varLogMsg = 'Added Termed Records to Table:' + @varTableName
	EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1

     EXEC (@varTermChangeStatement)
     --INSERT INTO @Logs Values ('Added Termed Changed Records to Table:' + @varTableName )

	select @varLogMsg = 'Added Termed Changed Records to Table:' + @varTableName
	EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1

	exec (@dropSQL)

   END
  ELSE
   BEGIN
	print @CreateSQL
    --PRINT ('CREATE TABLE #AllRecords (DataIORecordID bigint,ArchiveDataIORecordID bigint,Match bit)')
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
   EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0


   RAISERROR(@varMessage, 16, 1)

   END CATCH;



--SET @iLogRowCount =(SELECT COUNT(*) FROM @Logs)
--SET @iLogRowIncrement=0

----Loop Through all the Log Messages and insert into database
--WHILE (@iLogRowIncrement < @iLogRowCount)
--  BEGIN
--   SET @iLogRowIncrement = @iLogRowIncrement + 1
--   SET @varLogMsg = (SELECT Msg FROM @Logs WHERE Id=@iLogRowIncrement)
--   EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1
--  END
END
RETURN 


go

dba.stagetodbo

go
