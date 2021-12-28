CREATE procedure stage.sp_Change_Mark_New_Records_834_For_Segment
								(	
								@intJobsID 			int,
								@intSegmentID		int,
								@vcAdditionalClause	varchar(500) = '',
								@intDetectChange	int,
								@intAddBackTerm		int,
								@intAddBackChange	int,
								@intAddBackAll		int = 0,
								@intPrintSQLOnly	int = 0
								)
			     
/******************************************************************
Purpose :   This will Mark the Records in the Table as I for the new ones.
			We go through and mark all the records with an 'I' in the 
			client specific table while comparing it to the Client
			Specific Archive Table.

			--New Record		
			ActionFlag = N
			
			--Change Record
			ActionFlag = C
			
			--Termd Record
			ActionFlag = T
			
			--Terd Record Added back where the there was a change
			ActionFlag = TC

Inputs  :   EmployersId		@mapEmployersId 
			JobID			@intJobsID 

			@intDetectChange	1 = Detect Change
								2 = Detect Change and Set IncludeInFile = 1
			@intAddBackTerm		1 = Add back Terms
								2 = Add back Terms and Set IncludeInFile = 1
			@intAddBackChange	1 = Add back Terms when there is a change
								2 = Add back Terms when there is a change
										AND Set IncludeInFile = 1
			@intAddBackAll		-- this is just used for AddBackTerm and AddBackChange
								0 = Only Add records where Archive.IncludeInFile = 0 or 1
								1 = Add back All records with 0, 1, or 99
									--We will Error DTP Record when CoverageEnd is not Filled
									
Returns :   None

Authors :	Christopher Richards	Created		9/3/2003
												
Example:	EXEC sp_Change_Mark_New_Records_For_Table	@intEmployersID, 
														@intJobsID, 
														@varTableName		= 'TableName'
														@vcAdditionalClause	= '',
														@intAddBackTerm		= 1,
														@intAddBackChange	= 0
History:	Nathan Johnson		09/14/2004	Modified
			Terms that were added back were being inserted with the mapFileLoadLogID from the 
			previous run, not the current run (TD #1563).  Added code to fix.

			Nathan Johnson 		09/16/2004	Modified
			Added a join clause on the Insert/select statement to join on mapDMTableID, 
			because the 2300 loops were getting multiple joins, and not being added back
			correctly (TD #1625).

			Richard W Collins	03/03/2005	Modified
			Added mapDMTableID to New and Change join clauses in the Dynamic SQL for 
			change tracking. (TD #3378)
			
			Richard W Collins	07/27/2005	Modified
			Added Debug Print Optional Parameter
			Added Logic to support Job Registry Key JoinTermAddBackOnAI which will force the termination add-back to also compare
			AdditionalInformation
			
			Ricahrd W Collins	07/17/2008	Modified
			Added DP Logging

*******************************************************************/

AS

SET NOCOUNT ON

DECLARE	@varTableName		varchar(500)
DECLARE @varArchiveTableName	varchar(500)
DECLARE @intMapFileFormatsID	int
DECLARE @varSQL			varchar(8000)
DECLARE @varComp		varchar(8000)
DECLARE @varFieldName		varchar(255)
DECLARE	@varIncludeInFile	varchar(255)

DECLARE	@varTempVal		varchar(500)

DECLARE	@numIsaRecordID		numeric(18,0)
DECLARE	@numGsRecordID		numeric(18,0)
DECLARE @numStRecordID		numeric(18,0)
DECLARE	@mapFileLoadLogID	numeric(18,0) 	-- nj 9/14/04
DECLARE	@numArchiveStRecordID	numeric(18,0)
DECLARE	@intCount		int
DECLARE	@intArchiveCount	int
DECLARE	@intLoopCount		int
DECLARE @varJoinTermAddBackOnAI as varchar(20)
DECLARE @intEmployersID int

DECLARE @intLogLoadID as int 
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

/*************************************************************************
	Get current Load Log ID for this job
*************************************************************************/
EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT


SET @varStoredProc = 'CMNR Segment = ' + CAST(@intSegmentID as varchar)

SET @varLogMsg = 'Starting sp_Change_Mark_New_Records_834_For_Segment'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  


select @intEmployersID = mapEmployersID from mapJobs
where mapJobsID = @intJobsID

SET @varLogMsg = 'Table Name and the Archive Table Name'
--Get the Table Name and the Archive Table Name
SELECT 	DISTINCT
		@varTableName 			= TableName, 
		@varArchiveTableName 	= ArchiveTableName,
		@intMapFileFormatsID 	= mapFileFormatsID
FROM   	mapSegment S
		INNER JOIN mapTables T
			ON S.mapTablesID = T.mapTablesID
		INNER JOIN mapFieldFormats FF
			ON T.mapTablesID = FF.mapTablesID
WHERE   mapSegmentID = @intSegmentID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  	
	
	
--Create the IncludeInFile string
SET	@varIncludeInFile = ''
IF @intAddBackAll = 0
	SET	@varIncludeInFile = 'AND 	B.IncludeInFile IN (0,1)'
ELSE
	IF @intAddBackAll = 1
		SET	@varIncludeInFile = 'AND 	B.IncludeInFile IN (0,1,99)'

SET @varLogMsg = 'IncludeInFile = ' + @varIncludeInFile
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  	

IF @varArchiveTableName IS NOT NULL
BEGIN
	/*****************************
	-- Identify all the records that are New - Need to be inserted

	ActionFlag = N
	*****************************/
	SET @varLogMsg = '834 Mark New Records'
	
	SET @varSQL = 
		'
		UPDATE 	A
		SET 	ActionFlag = ''N'',
				--IncludeInFile = 1
				IncludeInFile = CASE A.IncludeInFile WHEN 0 THEN 1
								ELSE A.IncludeInFile
								END
		FROM	' + @varTableName + ' AS A
				LEFT JOIN ' + @varArchiveTableName + ' AS B
					ON B.[mapJobsID] = A.[mapJobsID]
					AND B.[MapperID] = A.[MapperID]
					AND B.[mapSegmentID] = A.[mapSegmentID]
					AND	B.[mapDMTableID] = A.[mapDMTableID]
					AND ISNULL(B.[AdditionalInformation],'''') = ISNULL(A.[AdditionalInformation],'''') ' +
					ISNULL(@vcAdditionalClause, '') + '
		WHERE 	A.mapJobsID = ' + CAST(@intJobsID as varchar) + '
		AND		A.mapSegmentID = ' + CAST(@intSegmentID as varchar)  + '
		AND		B.MapperID IS NULL
		'
		

	IF(@intPrintSQLOnly = 1)
		PRINT (@varSQL)
	ELSE
		EXEC (@varSQL) 

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  	
		
		
	IF @intDetectChange IN (1,2)
	
	BEGIN

		SET @varLogMsg = '834 Mark Change Records'
		/*****************************
		--Compare the Archive Table and the Data Table 
			and marked record with 'C' if it changed

		ActionFlag = C
		*****************************/
		SET	@varTempVal = ''
		
		DECLARE FieldNameCursor CURSOR FOR

		SELECT 	FieldName
		FROM 	mapFieldFormats
		WHERE 	CompareChanges = 1
		AND 	mapFileFormatsID = @intMapFileFormatsID

		OPEN FieldNameCursor

			FETCH NEXT FROM FieldNameCursor INTO @varFieldName

			SET @varSQL = '
				UPDATE 	A
				SET 	' + @varTempVal + '
						ActionFlag = 
						CASE '

			SET @varComp = ''

			WHILE @@FETCH_STATUS = 0
			BEGIN
				SET @varComp = @varComp + ' WHEN ISNULL(CAST(A.' + @varFieldName + ' as varchar),'''') != ISNULL(CAST(B.' + @varFieldName + ' as varchar),'''') THEN ''C'''

				FETCH NEXT FROM FieldNameCursor INTO @varFieldName
			END

		CLOSE FieldNameCursor

		DEALLOCATE FieldNameCursor

		IF @varComp <> ''
		BEGIN
			SET @varSQL = @varSQL + @varComp + ' END
			FROM 	' + @varTableName + ' A 
					INNER JOIN ' + @varArchiveTableName + ' B 
						ON A.mapJobsID = B.mapJobsID
						AND A.MapperID = B.MapperID
						AND B.[mapSegmentID] = A.[mapSegmentID]
						AND	B.[mapDMTableID] = A.[mapDMTableID]
						AND ISNULL(B.[AdditionalInformation],'''') = ISNULL(A.[AdditionalInformation],'''') ' +
						ISNULL(@vcAdditionalClause, '') + '
			WHERE 	A.mapJobsID = ' + CAST(@intJobsID as varchar) + '
			AND		A.mapSegmentID = ' + CAST(@intSegmentID as varchar)

			IF(@intPrintSQLOnly = 1)
				PRINT (@varSQL)
			ELSE
				EXEC (@varSQL)
				
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  	
			
			
	
			IF	@intDetectChange = 2
				BEGIN
				
					SET @varLogMsg = '834 Mark Change Records intDetectChange = 2'
				
					SET @varSQL = 'UPDATE 	A
								SET 	IncludeInFile = 1

					FROM 	' + @varTableName + ' A 
					WHERE 	A.mapJobsID = ' + CAST(@intJobsID as varchar) + '
					AND		A.mapSegmentID = ' + CAST(@intSegmentID as varchar) + '
					AND		A.ActionFlag = ''C''
					AND		A.IncludeInFile = 0'
					
					IF(@intPrintSQLOnly = 1)
						PRINT (@varSQL)
					ELSE
						EXEC (@varSQL)
						
						EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  	
				END
				
			
			
			
		END
	END
	
	IF @intAddBackTerm IN (1,2)

	BEGIN

		--Get the ISA, GS and ST from the Current Record
		SELECT	@intCount = Count(*)
		FROM	DataOut834ST
		WHERE	mapJobsID = @intJobsID
		IF	@intCount = 1
			BEGIN
				SELECT 	@numIsaRecordID = IsaRecordID,
						@numGsRecordID = GsRecordID,
						@numStRecordID = RecordID,
						@mapFileLoadLogID = mapFileLoadLogID  	-- nj 9/14/04
				FROM	DataOut834ST
				WHERE	mapJobsID = @intJobsID		
			END
		ELSE
			BEGIN
				--Get the Count of from the Archive Table
				SELECT	@intArchiveCount = Count(*)
				FROM	ArchiveDataOut834ST
				WHERE	mapJobsID = @intJobsID
				
				CREATE TABLE #tmpDO
						(
						[AutoNumber] [int] IDENTITY (1, 1) NOT NULL ,
						[RecordID] [numeric](18,0)
						)
				
				INSERT INTO #tmpDO
					(RecordID)
					(
					SELECT	RecordID
					FROM	DataOut834ST
					WHERE	mapJobsID = @intJobsID
					)
				
				--Init the LoopCount ID
				SET	@intLoopCount = 1
			END
	
		DECLARE CsrStLoop CURSOR FOR
		SELECT 	RecordID
		FROM    ArchiveDataOut834ST
		WHERE   mapJobsID = @intJobsID

		SET NOCOUNT ON
		OPEN CsrStLoop
		FETCH NEXT FROM CsrStLoop INTO @numArchiveStRecordID
		--@numIsaRecordID,@numGsRecordID,@numStRecordID
		WHILE (@@fetch_status <> -1)
		BEGIN

			IF (@@FETCH_STATUS <> -2)

			BEGIN
				IF	@intCount > 1
					BEGIN
						--We need to get the number from the ST Table - depending what loopCount we are
						IF	@intLoopCount <= @intCount
							BEGIN
								SELECT 	@numIsaRecordID = A.IsaRecordID,
										@numGsRecordID = A.GsRecordID,
										@numStRecordID = A.RecordID,
										@mapFileLoadLogID = A.mapFileLoadLogID	-- nj 9/14/04
								FROM	DataOut834ST A
										INNER JOIN #tmpDO B
											ON A.RecordID = B.RecordID
								WHERE	A.mapJobsID = @intJobsID	
								AND		B.AutoNumber = @intLoopCount
							END						
						SET	@intLoopCount = @intLoopCount + 1
					END
				
				/*****************************
				Add Back Termd Records

				ActionFlag = T
				*****************************/
				SET	@varTempVal = ''

				IF	@intAddBackTerm = 1
					SET	@varTempVal = '0 AS IncludeInFile'
				IF	@intAddBackTerm = 2
					SET	@varTempVal = '1 AS IncludeInFile'

				DECLARE FieldNameCursor CURSOR FOR

				SELECT 	Name
				FROM 	sys.columns 
				WHERE	object_id = object_id(N'[dbo].[' + @varArchiveTableName + ']') 
				AND		OBJECTPROPERTY(object_id, N'IsTable') = 1
				ORDER BY
					column_id

				OPEN FieldNameCursor

					FETCH NEXT FROM FieldNameCursor INTO @varFieldName

					SET @varSQL = 'INSERT INTO ' + @varTableName + '
									SELECT DISTINCT '

					SET @varComp = ''

					WHILE @@FETCH_STATUS = 0
					BEGIN

						IF @varFieldName != 'RecordID'
							BEGIN

							--Add a Comma to the last field
							IF @varComp != ''
								SET	@varComp = @varComp + ', ' + char(13) + char(10) 

							IF	@varFieldName = 'IsaRecordID'
								SET @varComp = @varComp + CAST(@numIsaRecordID as varchar) + ' AS IsaRecordID'
							ELSE
								IF	@varFieldName = 'GsRecordID'
									SET @varComp = @varComp + CAST(@numGsRecordID as varchar) + ' AS GsRecordID'
								ELSE
									IF	@varFieldName = 'StRecordID'
										SET @varComp = @varComp + CAST(@numStRecordID as varchar) + ' AS StRecordID'
									ELSE
										IF	@varFieldName = 'ParentRecordID'
											SET @varComp = @varComp + 'NULL AS ParentRecordID'
										ELSE
											IF	@varFieldName = 'IncludeInFile'
												SET @varComp = @varComp + @varTempVal
											ELSE
												IF	@varFieldName = 'ArchiveData'
													SET @varComp = @varComp + '0 AS ArchiveData'
												ELSE
													IF @varFieldName = 'ErrorFlag'
														SET @varComp = @varComp + 'NULL AS ErrorFlag'
													ELSE
														IF @varFieldName = 'ActionFlag'
															SET @varComp = @varComp + '''T'' AS ActionFlag'
														ELSE
															IF  @varFieldName = 'mapFileLoadLogID'
																SET @varComp = @varComp + cast(@mapFileLoadLogID as varchar) + ' AS mapFileLoadLogID'
															ELSE
																SET @varComp = @varComp + 'B.[' + @varFieldName + ']'

							END
						FETCH NEXT FROM FieldNameCursor INTO @varFieldName
					END

				CLOSE FieldNameCursor

				DEALLOCATE FieldNameCursor

				/******************************
					Richard W Collins		07/27/2005
					Added logic to support job reigstry key JoinTermAddBackOnAI
				******************************/
				EXEC	sp_mapGetDBRegValue 	@intEmployersID, @intJobsID, 'JoinTermAddBackOnAI', @varJoinTermAddBackOnAI OUTPUT
				
				IF(ISNULL(@varJoinTermAddBackOnAI,'') = '1')
				  SET @vcAdditionalClause = @vcAdditionalClause + ' AND A.[AdditionalInformation] = B.[AdditionalInformation] '
				
				
				IF @varComp <> ''
				BEGIN
				
					SET @varLogMsg = '834 Add Back Term Records'
					
					SET @varSQL = @varSQL + @varComp + '
					FROM 	' + @varTableName + ' A 
							RIGHT JOIN ' + @varArchiveTableName + ' B 
								ON A.mapJobsID = B.mapJobsID
								AND A.MapperID = B.MapperID 
								AND A.mapSegmentID = B.mapSegmentID
								AND A.mapDMTableID = B.mapDMTableID  ' +
								ISNULL(@vcAdditionalClause, '') + '
					WHERE 	B.mapJobsID = ' + CAST(@intJobsID as varchar) + '
					AND		B.mapSegmentID = ' + CAST(@intSegmentID as varchar) + '
					AND		B.StRecordID = ' + CAST(@numArchiveStRecordID as varchar) + ' ' + @varIncludeInFile + '
					AND		A.MapperID IS NULL'

					IF(@intPrintSQLOnly = 1)
						PRINT (@varSQL)
					ELSE
						EXEC (@varSQL)
						
						EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  	
				END



			END
			FETCH NEXT FROM CsrStLoop INTO @numArchiveStRecordID

		END
		CLOSE CsrStLoop
		DEALLOCATE CsrStLoop
	
		IF 	@intCount > 1
			DROP TABLE #tmpDO
	END

	IF @intAddBackChange IN (1,2)
	BEGIN

		/*****************************
		Add Back Records from Archive
			Where Current Record has Changed

		ActionFlag = TC
			TC = Termd because Change
		*****************************/
		SET	@varTempVal = ''
		
		IF	@intAddBackChange = 1
			SET	@varTempVal = '0 AS IncludeInFile'
		IF	@intAddBackChange = 2
			SET	@varTempVal = '1 AS IncludeInFile'
			
		DECLARE FieldNameCursor CURSOR FOR

		SELECT 	Name
		FROM 	sys.columns 
		WHERE	object_id = object_id(N'[dbo].[' + @varArchiveTableName + ']') 
		AND		OBJECTPROPERTY(object_id, N'IsTable') = 1
		ORDER BY
			column_id

		OPEN FieldNameCursor

			FETCH NEXT FROM FieldNameCursor INTO @varFieldName

			SET @varSQL = 'INSERT INTO ' + @varTableName + '
							SELECT DISTINCT '

			SET @varComp = ''

			WHILE @@FETCH_STATUS = 0
			BEGIN

				IF @varFieldName != 'RecordID'
					BEGIN

					--Add a Comma to the last field
					IF @varComp != ''
						SET	@varComp = @varComp + ', ' + char(13) + char(10) 

					IF	@varFieldName = 'IsaRecordID'
						SET @varComp = @varComp + 'A.[' + @varFieldName + ']'
					ELSE
						IF	@varFieldName = 'GsRecordID'
							SET @varComp = @varComp + 'A.[' + @varFieldName + ']'
						ELSE
							IF	@varFieldName = 'StRecordID'
								SET @varComp = @varComp + 'A.[' + @varFieldName + ']'
							ELSE
								IF	@varFieldName = 'ParentRecordID'
									SET @varComp = @varComp + 'NULL AS ParentRecordID'
								ELSE
									IF	@varFieldName = 'IncludeInFile'
										SET @varComp = @varComp + @varTempVal
									ELSE
										IF	@varFieldName = 'ArchiveData'
											SET @varComp = @varComp + '0 AS ArchiveData'
										ELSE
											IF @varFieldName = 'ErrorFlag'
												SET @varComp = @varComp + 'NULL AS ErrorFlag'
											ELSE
												IF @varFieldName = 'ActionFlag'
													SET @varComp = @varComp + '''T'' AS ActionFlag'
												ELSE
													IF  @varFieldName = 'mapFileLoadLogID'
														SET @varComp = @varComp + cast(@mapFileLoadLogID as varchar) + ' AS mapFileLoadLogID'
													ELSE
														SET @varComp = @varComp + 'B.[' + @varFieldName + ']'
					END
				FETCH NEXT FROM FieldNameCursor INTO @varFieldName
			END

		CLOSE FieldNameCursor

		DEALLOCATE FieldNameCursor

		IF @varComp <> ''
		BEGIN
		
			SET @varLogMsg = '834 Add Back Term Change Records'
			
			SET @varSQL = @varSQL + @varComp + '
			FROM 	' + @varTableName + ' A 
					INNER JOIN ' + @varArchiveTableName + ' B 
						ON A.mapJobsID = B.mapJobsID
						AND A.MapperID = B.MapperID
						AND A.mapSegmentID = B.mapSegmentID
						AND A.mapDMTableID = B.mapDMTableID  ' +
						ISNULL(@vcAdditionalClause, '') + '
			WHERE 	A.mapJobsID = ' + CAST(@intJobsID as varchar) + '
			AND		A.mapSegmentID = ' + CAST(@intSegmentID as varchar) + '
			AND		A.ActionFlag = ''C''' + @varIncludeInFile

			IF(@intPrintSQLOnly = 1)
				PRINT (@varSQL)
			ELSE
				EXEC (@varSQL)
				
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  	

		END
	END


END





go
dba.stagetodbo
go
