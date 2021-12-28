create procedure stage.sp_BATL_Archive_Table
      (
        @intClientID		int,
        @intJobID			int,
        @intSystemID		int,
        @intDirectionFlag   int,
	    @intTableID			int,
		@varTableKeys		varchar(8000),		
        @intCompareActionCode int = 1,
        @intOverrideTestMode int = 0,
        @intPrintSQLOnly    int = 0,
        @varCompareFieldsList varchar(8000) = NULL
      )

AS


/******************************************************************
Purpose : This procedure will archive the table that corresponds to
		  the intTableID, using the varTableKeys as the IDFields. This
		  uses the same base logic as sp_BATL_Archive, but only archives
		  the table that is passed in

Inputs  : intClientID
		  intJobID
		  intSystemID
		  intDirectionFlag
		  intTableID	-	mapTablesID for the table to archive
		  varTableKeys	-	comma-separated list of key fields to use 
							when archiving (these determine how new, changed,
							and deleted records are found)							

Returns :   None

Authors :	Jeremy Gannaway		Created			04/07/2011

History :	J Gannaway			05/08/2011
				- Changed varchar's that hold dynamic sql to varchar(MAX)
				- Incorporated the use of sp_PrintVarCharMax to PRINT out the varchar(MAX) variables as 
				  PRINT truncates varchars at 8000 characters
			J Gannaway			07/02/2011
				- Removed transaction
			J Gannaway
				- Added a call to clear the archive table after archiving

			L Huse 5/26/16
				- Incident ticket #147760 - Changed from temp table #AllRecords to run-time created permanent
					table using dynamic SQL to reduce the impact on the TempDB database and hopefully improve
					performance.

			L Huse 6/14/16
				- QC 205096 - Added @CheckDuplicateRecordIDsSelectStatement to
					verify that we are only dealing with unique RecordIDs.  If we are not, then
					we will throw an error.

			L Huse 7/1/2016
				- Incident #INC0166825 - Within @CheckDuplicateRecordIDsSelectStatement, added where
				criteria to ensure that both the [CurrentDataIORecordID] and [ArchiveDataIORecordID]
				are not null values when checking the record counts. 
Notes :

DECLARE @intClientID     int
DECLARE @intJobID      int
DECLARE @intSystemID    int
DECLARE @intDirectionFlag   int
DECLARE @intTableID	int
DECLARE @varTableKeys varchar(8000)
DECLARE @intPrintSQLOnly    int

SET @intClientID = 22021
SEt @intJobID = 1506
SET @intSystemID = 1
SET @intDirectionFlag = 1
SET @intTableID = 1533
SET @varTableKeys = 'ClientID,CarrierCode'
SET @intPrintSQLOnly = 1

*******************************************************************/

DECLARE @intError    int
DECLARE @varMessage    varchar(2000)
DECLARE @varSPName    varchar(100)

DECLARE @varLogMsg    varchar(500)
DECLARE @vcRegValue    varchar(255)
DECLARE @intJobRunLogID   int

DECLARE @intTestMode   int

 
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
DECLARE @bitDisableArchiveDeletion bit

SET  @varSPName = 'sp_BATL_Archive'

SET  @varLogMsg = 'Beginning sp_BATL_Archive_Table'
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


BEGIN TRY

SET  @varLogMsg = 'Get CurrentJobRunLogID'

EXEC sp_mapGetDBRegValue @intClientID,
       @intJobID,
       'CurrentJobRunLogID',
       @vcRegValue OUTPUT

SET  @intJobRunLogID = @vcRegValue

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

SET  @varLogMsg = 'Get DisableArchiveDeletion'

EXEC sp_mapGetDBRegValue @intClientID,
       @intJobID,
       'DisableArchiveDeletion',
       @vcRegValue OUTPUT

IF (@vcRegValue = NULL)
	SET @bitDisableArchiveDeletion = 0
ELSE IF (ISNUMERIC(@vcRegValue) = 0)
	SET @bitDisableArchiveDeletion = 0
ELSE IF (CONVERT(int, @vcRegValue) = 1)
	SET @bitDisableArchiveDeletion = 1
ELSE
	SET @bitDisableArchiveDeletion = 0

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

SET  @varLogMsg = 'Get TestMode flag'

SELECT @intTestMode = TestMode
FROM mapJobsPrefs
WHERE mapJobsID  = @intJobID

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


IF (@intTestMode = 0  OR @intOverrideTestMode = 1)
 BEGIN
  -- Get Archive Table Names
  SET @varLogMsg = 'Get Archive Table Names'

   SELECT DISTINCT 
		@varTableName = mt.TableName,
		@varArchiveTableName = mt.ArchiveTableName,
		@varHistoryTableName = mt.HistoryTableName
   FROM mapTables mt
   WHERE mapTablesID = @intTableID

  SET  @varLogMsg = 'Starting Archive for Table:' + @varTableName
  EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

    IF @varArchiveTableName IS NOT NULL
     BEGIN  		

		CREATE TABLE #tmpColumns (recordPosition int identity(1,1), Name varchar(100), xType int)
		CREATE TABLE #tmpIDFields (recordIDPosition int identity(1,1), IDField varchar(100))

		INSERT INTO #tmpIDFields (IDField)
		SELECT * FROM Split(@varTableKeys, ',')					

		-- Get field names and their datatypes for the current table
		INSERT INTO #tmpColumns (Name, xType)
		SELECT c.Name, c.system_type_id
		FROM sys.columns c
		INNER JOIN sys.objects o
		ON c.object_ID = o.object_ID
		WHERE o.type = 'U'
		AND o.Name = @varTableName
		AND c.Name NOT IN ('mapRecordID', 'mapDataChangeDate', 'mapJobID', 'mapJobRunLogID', 'mapDirectionFlag', 'mapSystemID', 'mapClientID', 'mapErrorCode')
		
		IF(@varCompareFieldsList IS NOT NULL)
		BEGIN
			SELECT * INTO #tmpCols 
			FROM Split(@varCompareFieldsList, ',')
					
			DELETE tc1
			FROM #tmpCols tc2
				RIGHT JOIN #tmpColumns tc1
					ON tc2.items = tc1.Name
			WHERE tc2.items IS NULL
			
			DROP TABLE #tmpCols						
		END
		
		/**********************************************************************************
		 Update the Archive table with the most Current Data in the Historic Archive Table
		**********************************************************************************/

		SET @varSQLDel = 'DELETE FROM ' + @varArchiveTableName + ' WHERE mapJobId=' + CAST(@intJobID as varchar) + ' AND mapDirectionFlag=' + CAST(@intDirectionFlag as varchar)
		SET @varSQLIns = 'INSERT INTO ' + @varArchiveTableName + ' SELECT * FROM ' + @varHistoryTableName + ' WHERE mapJobId=' + CAST(@intJobID as varchar) + ' AND mapDirectionFlag=' + CAST(@intDirectionFlag as varchar) + ' AND mapArchiveIsCurrent=1'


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

		/* lsh 5/26/16 - Incident Ticket #147760 */
	
		declare @TableSchema varchar(25) = 'dbo'
		declare @TableName varchar(100) = 'BATL_ARCHIVE_TABLE_TempAllRecords_' + convert(varchar(10),@intJobID)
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
		  CurrentDataIORecordID bigint,
		  ArchiveDataIORecordID bigint,
		  Match bit
		  )
		  '

		select @CreateIndexSQL = 
		'create index ix_' + @TableName + '_CurrentDataIORecordID on ' + @TableSchema + '.' + @TableName + ' (CurrentDataIORecordID)
		 create index ix_' + @TableName + '_ArchiveDataIORecordID on ' + @TableSchema + '.' + @TableName + ' (ArchiveDataIORecordID)
		'

			  SET  @varLogMsg = 'Create SQL:' + @createSQL

			  EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		exec (@dropSQL)
		exec (@createSQL)


		/**********************************************************************************
		 Create a Temporary Table and join the Current DataSet with the Archive DataSet
		**********************************************************************************/

		--CREATE TABLE #AllRecords
		--(
		--	CurrentDataIORecordID bigint,
		--	ArchiveDataIORecordID bigint,
		--	Match bit
		--)

		--Determine Join Clause
		SET @varJoinFields=NULL
		SELECT @varJoinFields = COALESCE(@varJoinFields + ' AND ', '') +  'ISNULL(A.' + [IDField] + ','''')=ISNULL(B.' + [IDField] + ','''')' FROM #tmpIDFields
		SET @varJoinFields = @varJoinFields + ' AND ISNULL(A.[mapDirectionFlag],' + CAST(@intDirectionFlag AS VARCHAR) + ')=' + CAST(@intDirectionFlag AS VARCHAR)
		SET @varJoinFields = @varJoinFields + ' AND ISNULL(B.[mapDirectionFlag],' + CAST(@intDirectionFlag AS VARCHAR) + ')=' + CAST(@intDirectionFlag AS VARCHAR)
		SET @varJoinFields = @varJoinFields + ' AND ISNULL(A.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)
		SET @varJoinFields = @varJoinFields + ' AND ISNULL(B.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)

		
		IF (@intCompareActionCode = 1)
		BEGIN
			--JG - Added logic when defining @varFieldChangeList
			SET @varFieldChangeList=NULL
			SELECT @varFieldChangeList = CASE
			WHEN xType IN (106) THEN
			COALESCE(@varFieldChangeList + ' AND ', '') +  'ISNULL(CONVERT(varchar, A.' + [Name] + '),'''')=ISNULL(CONVERT(varchar, B.' + [Name] + '),'''')'
			ELSE
			COALESCE(@varFieldChangeList + ' AND ', '') +  'ISNULL(A.' + [Name] + ','''')=ISNULL(B.' + [Name] + ','''')'
			END
			FROM #tmpColumns
		END
		ELSE
		BEGIN
			--JG - Added logic when defining @varFieldChangeList
			SET @varFieldChangeList=NULL
			SELECT @varFieldChangeList = CASE
			WHEN xType IN (106) THEN
			COALESCE(@varFieldChangeList + ' AND ', '') +  'ISNULL(CONVERT(varchar, A.' + [Name] + '),'''')=ISNULL(CONVERT(varchar, B.' + [Name] + '),'''')'
			ELSE
			COALESCE(@varFieldChangeList + ' AND ', '') +  'ISNULL(A.' + [Name] + ','''')=ISNULL(B.' + [Name] + ','''')'
			END
			FROM #tmpColumns
			WHERE [Name] NOT IN ('mapActionCode')
		END

		--Perform full outer join on DataIO table and corresponding Archive Table and place in Temp Table
		/* lsh 5/26/16 - Incident Ticket #147760 - Replaced #AllRecords with @TableName 
			Also changed it from a full outer join to a union of 3 queries.  One with a normal join.  The other two with left joins that check to see
			if there are null in the joined tables.*/
		
		SET @varSelectStatement = 'INSERT INTO ' + @TableSchema + '.' + @TableName + ' '
		SET @varSelectStatement = @varSelectStatement + 'SELECT A.mapRecordID,B.mapRecordID,Match = CASE WHEN (' + ISNULL(@varFieldChangeList,'1=1') + ') THEN 1 ELSE 0 END'
		SET @varSelectStatement = @varSelectStatement + ' FROM ' + @varTableName + ' AS A JOIN ' + @varArchiveTableName + ' AS B'
		SET @varSelectStatement = @varSelectStatement + ' ON ' + @varJoinFields 
															+ ' and isnull(a.[mapDirectionFlag],' 
																+  CAST(@intDirectionFlag AS VARCHAR) + ')=' 
																+ ' isnull(b.[mapDirectionFlag],' 
																+  CAST(@intDirectionFlag AS VARCHAR) + ')'
															+ ' and isnull(a.[mapJobId],' 
																+  CAST(@intJobID AS VARCHAR) + ')=' 
																+ ' isnull(b.[mapJobId],' 
																+  CAST(@intJobID AS VARCHAR) + ')'
		SET @varSelectStatement = @varSelectStatement + ' WHERE ISNULL(A.[mapDirectionFlag],' + CAST(@intDirectionFlag AS VARCHAR) + ')=' + CAST(@intDirectionFlag AS VARCHAR) 
		SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(A.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)

		set @varSelectStatement = @varSelectStatement + ' union all '
		SET @varSelectStatement = @varSelectStatement + 'SELECT A.mapRecordID,null,Match = 0'
		SET @varSelectStatement = @varSelectStatement + ' FROM ' + @varTableName + ' AS A left JOIN ' + @varArchiveTableName + ' AS B'
		SET @varSelectStatement = @varSelectStatement + ' ON ' + @varJoinFields 
															+ ' and isnull(a.[mapDirectionFlag],' 
																+  CAST(@intDirectionFlag AS VARCHAR) + ')=' 
																+ ' isnull(b.[mapDirectionFlag],' 
																+  CAST(@intDirectionFlag AS VARCHAR) + ')'
															+ ' and isnull(a.[mapJobId],' 
																+  CAST(@intJobID AS VARCHAR) + ')=' 
																+ ' isnull(b.[mapJobId],' 
																+  CAST(@intJobID AS VARCHAR) + ')'
		SET @varSelectStatement = @varSelectStatement + ' WHERE ISNULL(A.[mapDirectionFlag],' + CAST(@intDirectionFlag AS VARCHAR) + ')=' + CAST(@intDirectionFlag AS VARCHAR) 
		SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(A.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)
		set @varSelectStatement = @varSelectStatement + ' and B.mapJobID is null'

		set @varSelectStatement = @varSelectStatement + ' union all '
		SET @varSelectStatement = @varSelectStatement + 'SELECT null,B.mapRecordID,Match = 0'
		SET @varSelectStatement = @varSelectStatement + ' FROM ' + @varArchiveTableName + ' AS B left join ' + @varTableName + ' AS A ' 
		SET @varSelectStatement = @varSelectStatement + ' ON ' + @varJoinFields 
															+ ' and isnull(a.[mapDirectionFlag],' 
																+  CAST(@intDirectionFlag AS VARCHAR) + ')=' 
																+ ' isnull(b.[mapDirectionFlag],' 
																+  CAST(@intDirectionFlag AS VARCHAR) + ')'
															+ ' and isnull(a.[mapJobId],' 
																+  CAST(@intJobID AS VARCHAR) + ')=' 
																+ ' isnull(b.[mapJobId],' 
																+  CAST(@intJobID AS VARCHAR) + ')'
		SET @varSelectStatement = @varSelectStatement + ' WHERE ISNULL(B.[mapDirectionFlag],' + CAST(@intDirectionFlag AS VARCHAR) + ')=' + CAST(@intDirectionFlag AS VARCHAR) 
		SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(B.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)
		set @varSelectStatement = @varSelectStatement + ' and A.mapJobID is null'

		--SET @varSelectStatement = 'INSERT INTO #AllRecords '
		--SET @varSelectStatement = @varSelectStatement + 'SELECT A.mapRecordID,B.mapRecordID,Match = CASE WHEN (' + ISNULL(@varFieldChangeList,'1=1') + ') THEN 1 ELSE 0 END'
		--SET @varSelectStatement = @varSelectStatement + ' FROM ' + @varTableName + ' AS A FULL OUTER JOIN ' + @varArchiveTableName + ' AS B'
		--SET @varSelectStatement = @varSelectStatement + ' ON ' + @varJoinFields
		--SET @varSelectStatement = @varSelectStatement + ' WHERE ISNULL(A.[mapDirectionFlag],' + CAST(@intDirectionFlag AS VARCHAR) + ')=' + CAST(@intDirectionFlag AS VARCHAR)
		--SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(B.[mapDirectionFlag],' + CAST(@intDirectionFlag AS VARCHAR) + ')=' + CAST(@intDirectionFlag AS VARCHAR)
		--SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(A.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)
		--SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(B.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)

		/* lsh 6/14/16 - QC 205096 - Added @CheckDuplicateRecordIDsSelectStatement to
		verify that we are only dealing with unique RecordIDs.  If we are not, then
		we will throw an error */

/*			L Huse 7/1/2016
				- Incident #INC0166825 - Within @CheckDuplicateRecordIDsSelectStatement, added where
				criteria to ensure that both the [CurrentDataIORecordID] and [ArchiveDataIORecordID]
				are not null values when checking the record counts. 
*/

		   declare @CheckDuplicateRecordIDsSelectStatement varchar(max)

		   select @CheckDuplicateRecordIDsSelectStatement = '
				create table #MoreThanOneRecordIDs
				(
					RecordID bigint
				)

				insert into #MoreThanOneRecordIDs
				select CurrentDataIORecordID
				from ' +  @TableSchema + '.' + @TableName + '
				where CurrentDataIORecordID is not null
				group by CurrentDataIORecordID
				having count(*) > 1

				union

				select ArchiveDataIORecordID
				from ' +  @TableSchema + '.' + @TableName + '
				where ArchiveDataIORecordID is not null
				group by ArchiveDataIORecordID
				having count(*) > 1

				if exists (select * from #MoreThanOneRecordIDs)
				begin
					raiserror(''Multiple RecordIDs in BATL_ARCHIVE_TABLE_TempAllRecords'',16,1)
				end

				drop table #MoreThanOneRecordIDs

		   '


		IF (@intPrintSQLOnly = 0)
		 BEGIN
		   EXEC (@varSelectStatement)
		   exec (@CheckDuplicateRecordIDsSelectStatement)
		 END
		ELSE
		 BEGIN
			print @CreateSQL
			EXEC sp_PrintVarCharMax @varSelectStatement
		  --PRINT ('CREATE TABLE #AllRecords (CurrentDataIORecordID bigint,ArchiveDataIORecordID bigint,Match bit)')
		  EXEC sp_PrintVarCharMax @varSelectStatement
		  EXEC sp_PrintVarCharMax @CheckDuplicateRecordIDsSelectStatement
		 END

		/* lsh 5/26/16 - Incident Ticket #147760 - Creation of indexes on table. */
		
		exec (@CreateIndexSQL)

		/**********************************************************************************
		  Perform the Updates to the History Table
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

		/* lsh 5/26/16 - Incident Ticket #147760 - Replaced #AllRecords with @TableName */
		
		--Update Deletes
		 SET @varSQLUpdateDeletes = ' UPDATE H  SET  H.mapArchiveEndDate = GetDate(),H.mapArchiveIsDeleted=1,H.mapArchiveIsCurrent=0,H.mapArchiveDeleteLogID= '  + CAST(@intJobRunLogID AS VARCHAR(10))
			   + ' FROM ' + @varHistoryTableName + ' H
	     INNER JOIN ' + @TableSchema + '.' + @TableName + ' A ON H.mapRecordId = A.ArchiveDataIORecordID
--		 INNER JOIN #AllRecords A ON H.mapRecordId = A.ArchiveDataIORecordID
		 WHERE A.ArchiveDataIORecordID IS NOT NULL AND A.CurrentDataIORecordID IS NULL'	

		/* lsh 5/26/16 - Incident Ticket #147760 - Replaced #AllRecords with @TableName */
	
		--Update Changes
		 SET @varSQLUpdateChanges = ' UPDATE H  SET  H.mapArchiveEndDate = GetDate(),H.mapArchiveIsCurrent=0 FROM ' + @varHistoryTableName + ' H
	     INNER JOIN ' + @TableSchema + '.' + @TableName + ' A ON H.mapRecordId = A.ArchiveDataIORecordID
--		 INNER JOIN #AllRecords A ON H.mapRecordId = A.ArchiveDataIORecordID
		 WHERE A.ArchiveDataIORecordID IS NOT NULL AND A.CurrentDataIORecordID IS NOT NULL AND A.Match=0'

		/* lsh 5/26/16 - Incident Ticket #147760 - Replaced #AllRecords with @TableName */
	
		--Update No Change
		 SET @varSQLUpDateNoChange = ' UPDATE H  SET  H.mapArchiveEndLogID= '  + CAST(@intJobRunLogID AS VARCHAR(10))
		+ ' FROM ' + @varHistoryTableName + ' H
	     INNER JOIN ' + @TableSchema + '.' + @TableName + ' A ON H.mapRecordId = A.ArchiveDataIORecordID
--		 INNER JOIN #AllRecords A ON H.mapRecordId = A.ArchiveDataIORecordID
		 WHERE A.ArchiveDataIORecordID IS NOT NULL AND A.CurrentDataIORecordID IS NOT NULL AND A.Match=1'
	
	
		-- New/Changed Records Inserts
		SELECT @varFieldInsertList = COALESCE(@varFieldInsertList + ',', '') +  [Name] FROM #tmpColumns
		SELECT @varFieldSelectList = COALESCE(@varFieldSelectList + ',C.', '') +  [Name] FROM #tmpColumns
	
	
	   SET @varSQLInsertNewChanged = ' INSERT INTO ' + @varHistoryTableName +
			   ' (mapArchiveBeginDate, mapJobID, mapJobRunLogID, mapArchiveBeginLogID,mapArchiveEndLogID,mapArchiveIsCurrent,mapArchiveIsDeleted,mapDirectionFlag, mapSystemID, mapClientID, mapErrorCode, '
	   +  @varFieldInsertList  + ') '

		/* lsh 5/26/16 - Incident Ticket #147760 - Replaced #AllRecords with @TableName */
	
	   SET @varSQLSelectNewChanged = '
				SELECT GetDate(), C.mapJobID, C.mapJobRunLogID,C.mapJobRunLogID,C.mapJobRunLogID,1,0, C.mapDirectionFlag, C.mapSystemID, C.mapClientID, C.mapErrorCode, '
	   + @varFieldSelectList
	   + ' FROM ' + @varTableName + ' C
	     INNER JOIN ' + @TableSchema + '.' + @TableName + ' A ON C.mapRecordId = A.CurrentDataIORecordID
--		 INNER JOIN #AllRecords A ON C.mapRecordId = A.CurrentDataIORecordID
		 WHERE (A.ArchiveDataIORecordID IS NULL AND A.CurrentDataIORecordID IS NOT NULL) OR
		 (A.ArchiveDataIORecordID IS NOT NULL AND A.CurrentDataIORecordID IS NOT NULL AND A.Match=0)'

		IF (@intPrintSQLOnly = 0)
		 BEGIN
		  IF (@bitDisableArchiveDeletion = 0)
			EXEC (@varSQLUpdateDeletes)
		  EXEC (@varSQLUpdateChanges)
		  EXEC (@varSQLUpDateNoChange)
		  EXEC (@varSQLInsertNewChanged + @varSQLSelectNewChanged )
		  EXEC (@varSQLDel)
		 END
		ELSE
		 BEGIN
		  IF (@bitDisableArchiveDeletion = 0)
			EXEC sp_PrintVarCharMax @varSQLUpdateDeletes
		  EXEC sp_PrintVarCharMax @varSQLUpdateChanges
		  EXEC sp_PrintVarCharMax @varSQLUpDateNoChange
		  EXEC sp_PrintVarCharMax @varSQLInsertNewChanged 
		  EXEC sp_PrintVarCharMax @varSQLSelectNewChanged
	      PRINT (' DROP TABLE ' + @TableSchema + '.' + @TableName)
--		  PRINT (' DROP TABLE #AllRecords')
		 END
	
	
	   DROP TABLE #tmpColumns
	   DROP TABLE #tmpIDFields
	   --DROP TABLE #AllRecords
		exec (@DropSQL)
	END
 
SET  @varLogMsg = 'sp_BATL_Archive completed'
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

END
ELSE
 BEGIN
  SET  @varLogMsg = 'Skip archive due to TestMode'
  EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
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
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0


   RAISERROR(@varMessage, 16, 1)

   END CATCH;




go
dba.stagetodbo
go
