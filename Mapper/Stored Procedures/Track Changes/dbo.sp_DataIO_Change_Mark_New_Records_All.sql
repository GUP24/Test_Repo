create procedure stage.sp_DataIO_Change_Mark_New_Records_All
		(	
			@intClientID 		int,
			@intJobID 			int,
			@vcAdditionalClause	varchar(1000) = '',
			@intAddBackTerm		int = 0,
			@intAddBackChange	int = 0,
			@varMapperID		varchar(50) = 'MemberID',
			@intPrintSQLOnly	int = 0
		)
			
/******************************************************************
Purpose :   This will Mark the Records in the Table as I for the new ones.
			We go through and mark all the records with an 'I' in the 
			client specific table while comparing it to the Client
			Specific Archive Table.
		
Inputs  :   ClientID		@intClientID 
			JobID			@intJobID 
							@mapFileFormatsID -	This is the ID Associated with the Field Formats.  More than one client 
												could be using the same table, but we could define another FileFormat to 
												identify other unique preferences...(zero pad, track changes, etc).
					
Returns :   None

Authors :	Bobby Viall				03/10/2011

History	:	

*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @varTableName				varchar(255)
DECLARE @varArchiveTableName		varchar(255)

DECLARE @intMapFileFormatsID		int
DECLARE @intJobRunLogID				int

DECLARE @varSQL						varchar(8000)
DECLARE @varComp					varchar(8000)
DECLARE @varFieldName				varchar(255)

DECLARE @intRecordCount 			int
DECLARE @intTotalRecords 			int

DECLARE @intFieldNameChangeRecordCount 		int
DECLARE @intFieldNameChangeTotalRecords		int

DECLARE @intFieldNameTermRecordCount 		int
DECLARE @intFieldNameTermTotalRecords		int

DECLARE @intFieldNameAddBackRecordCount 	int
DECLARE @intFieldNameAddBackTotalRecords	int

DECLARE	@intError					int
DECLARE	@varMessage					varchar(255)
DECLARE	@varSPName					varchar(50)

DECLARE @varStoredProc				varchar(200)
DECLARE @varLogMsg					varchar(200)

DECLARE	@vcRegValue					varchar(255)


SET @varStoredProc = 'sp_DataIO_Change_Mark_New_Records_All'


/*************************************************************************
	Get current JobRunLogID for this job
*************************************************************************/
EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue


/*************************************************************************
	Create Table Section
*************************************************************************/
CREATE TABLE #mjff
(
	RecordID			int		Identity(1,1) NOT NULL,
	mapFileFormatsID	int		NULL
)

CREATE TABLE #mFieldNameChange
(
	RecordID			int		Identity(1,1) NOT NULL,
	FieldName			varchar(100)	NULL
)

CREATE TABLE #mFieldNameTerm
(
	RecordID			int		Identity(1,1) NOT NULL,
	FieldName			varchar(100)	NULL
)

CREATE TABLE #mFieldNameAddBack
(
	RecordID			int		Identity(1,1) NOT NULL,
	FieldName			varchar(100)	NULL
)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Create Temp Tables', 1

	
/*************************************************************************
	Fill main temp table with all mapFileFormats to do track changes on
*************************************************************************/	
INSERT INTO #mjff (mapFileFormatsID)
	SELECT 	[mapFileFormatsID]
	FROM 	mapJobsFileFormats
	WHERE 	[mapJobsID] = @intJobID
		AND	[Active] = 1
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Fill #mjff with mapFileFormats for track changes', 1

-- Get record count of all the Tables we are tracking changes on
SELECT @intTotalRecords = Count(*) 
FROM #mjff

	
SET @intRecordCount = 0
SET @intFieldNameChangeRecordCount = 0
SET @intFieldNameTermRecordCount = 0			
SET @intFieldNameAddBackRecordCount = 0

SET @intFieldNameChangeTotalRecords = 0
SET @intFieldNameTermTotalRecords = 0			
SET @intFieldNameAddBackTotalRecords = 0

--Loop Through all the Tables that we are supposed to be tracking Changes for.
WHILE (@intRecordCount < @intTotalRecords)
	BEGIN		
		SET @intRecordCount = @intRecordCount + 1
		
		SELECT 	@intMapFileFormatsID = mapFileFormatsID
		FROM	#mjff
		WHERE	RecordID = @intRecordCount
		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
			END
			
		--Get the Table Name and the Archive Table Name
		SELECT 	@varTableName 			= 	MT.[TableName], 
				@varArchiveTableName 	= 	MT.[ArchiveTableName],
				@intMapFileFormatsID	=	t.[mapFileFormatsID]	
		FROM 	mapTables AS MT
		INNER JOIN mapFieldFormats AS MFF 
			ON	MT.[mapTablesID]		= MFF.[mapTablesID]
		INNER JOIN #mjff as t 
			ON	t.[mapFileFormatsID]	= mff.[mapFileFormatsID]
		WHERE 	t.[RecordID]			= @intRecordCount
		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
			END
		

		IF @varArchiveTableName IS NOT NULL AND EXISTS(
				select sc.*
				from sys.objects so
					inner join sys.columns sc on so.object_id = sc.object_id
					where so.type = 'u'
					and so.name = @varArchiveTableName
					and sc.name = @varMapperID	
				)
			BEGIN
				/***********************************************
					Identify all the records that are New
					mapActionCode = N
				***********************************************/
				SET @varSQL = 
					'
					UPDATE 	A
					SET 	[mapActionCode] = ''N''
					FROM	' + @varTableName + ' AS A
					LEFT JOIN ' + @varArchiveTableName + ' AS B
						ON 	B.[mapJobID] 	= 	A.[mapJobID]
						AND B.[' + @varMapperID + '] 	= 	A.[' + @varMapperID + '] ' +
						ISNULL(@vcAdditionalClause, '') + '
					WHERE 	A.[mapJobID] = ' + CAST(@intJobID as varchar) + '
						AND	A.[mapErrorCode] IS NULL
						AND	B.[' + @varMapperID + '] IS NULL
					'

					SET @varLogMsg = 'Marked New Records for ' + @varTableName 
				
					IF(@intPrintSQLOnly = 0)
						EXEC (@varSQL)
					ELSE
					    PRINT (@varSQL)
					
					IF @@ERROR != 0 
					BEGIN
						SET		@intError = 10
						GOTO 	ERRORHANDLER
					END
						
						EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc,  @varLogMsg, 1
						
				/********************************************************************************************************************
					Compare the Archive Table and the Data Table and marked record with 'C' if it changed
					mapActionCode = C
				********************************************************************************************************************/
				
				INSERT INTO #mFieldNameChange (FieldName)
					SELECT 	[FieldName]
					FROM 	mapFieldFormats
					WHERE 	[CompareChanges] > 0
						AND	[mapFileFormatsID] = @intMapFileFormatsID

				IF @@ERROR != 0 
					BEGIN
						SET		@intError = 10
						GOTO 	ERRORHANDLER
					END
				
				
				-- Get all field names for the Table we are tracking changes on
				SELECT @intFieldNameChangeTotalRecords = @intFieldNameChangeTotalRecords + Count(*) 
				FROM #mFieldNameChange
				
				IF @@ERROR != 0 
					BEGIN
						SET		@intError = 10
						GOTO 	ERRORHANDLER
					END
				
				SET @varSQL = '
					UPDATE 	A
					SET 	[mapActionCode] = 
							CASE '

				SET @varComp = ''
				
				WHILE (@intFieldNameChangeRecordCount < @intFieldNameChangeTotalRecords)
					BEGIN
						SET @intFieldNameChangeRecordCount = @intFieldNameChangeRecordCount + 1
					
						SELECT	@varFieldName	= Fieldname
						FROM	#mFieldNameChange t
						WHERE	t.[RecordID]	= @intFieldNameChangeRecordCount
						
						IF @@ERROR != 0 
							BEGIN
								SET		@intError = 10
								GOTO 	ERRORHANDLER
							END    	
						
						SET @varComp = @varComp + ' WHEN ISNULL(CAST(A.[' + @varFieldName + '] AS varchar),'''') != ISNULL(CAST(B.[' + @varFieldName + '] AS varchar),'''') THEN ''C'''


					END

				IF @varComp <> ''
					BEGIN
						SET @varSQL = @varSQL + @varComp + ' END
						FROM 	' + @varTableName + ' AS A 
						INNER JOIN ' + @varArchiveTableName + ' AS B 
							ON 	A.[mapJobID] 	= 	B.[mapJobID]
							AND A.[' + @varMapperID + '] 	= 	B.[' + @varMapperID + '] ' +
							ISNULL(@vcAdditionalClause, '') + '
						WHERE 	A.[mapJobID] = ' + CAST(@intJobID as varchar)


						SET @varLogMsg = 'Marked Change Records for ' + @varTableName 
						
						IF(@intPrintSQLOnly = 0)
							EXEC (@varSQL)
						ELSE
				    		Print @varSQL
				    		
				    	IF @@ERROR != 0 
							BEGIN
								SET		@intError = 10
								GOTO 	ERRORHANDLER
							END
				    	
						EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc,  @varLogMsg, 1	
					END
				ELSE
					BEGIN
						SET @varLogMsg = 'No Change Records for ' + @varTableName 
						
						EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc,  @varLogMsg, 1	
					END

					
				DELETE FROM #mFieldNameChange
					
				IF @intAddBackTerm = 1
					BEGIN
						/*****************************
							Add Back Termed Records
							mapActionCode = T
						*****************************/
						
						INSERT INTO #mFieldNameTerm (FieldName)
							SELECT 	[Name]
							FROM 	sys.columns 
							WHERE	object_id = object_id(N'[dbo].[' + @varArchiveTableName + ']') 
								AND	OBJECTPROPERTY(object_id, N'IsTable') = 1
							ORDER BY
									column_id

				    	IF @@ERROR != 0 
							BEGIN
								SET		@intError = 10
								GOTO 	ERRORHANDLER
							END    		
				    		
				    		
						-- Get all field names for the Table we are tracking changes on
						SELECT @intFieldNameTermTotalRecords = @intFieldNameTermTotalRecords + Count(*) 
						FROM #mFieldNameTerm
						
				    	IF @@ERROR != 0 
							BEGIN
								SET		@intError = 10
								GOTO 	ERRORHANDLER
							END

				    		
						SET @varSQL = ' INSERT INTO ' + @varTableName + '
								( '

						SET @varComp = ''

						WHILE (@intFieldNameTermRecordCount < @intFieldNameTermTotalRecords)
							BEGIN
						
								SET @intFieldNameTermRecordCount = @intFieldNameTermRecordCount + 1
											
								SELECT	@varFieldName = Fieldname
								FROM	#mFieldNameTerm t
								WHERE	t.[RecordID] = @intFieldNameTermRecordCount

								IF @@ERROR != 0 
									BEGIN
										SET		@intError = 10
										GOTO 	ERRORHANDLER
									END    		
				    		
								IF @varFieldName NOT IN ('RecordID','mapRecordID','mapArchiveBeginDate','mapArchiveEndDate','mapArchiveBeginLogID','mapArchiveEndLogID','mapArchiveDeleteLogID','mapArchiveIsCurrent','mapArchiveIsDeleted')
									BEGIN
										-- Add a Comma to the last field
										IF @varComp != ''
											BEGIN
												SET @varSQL = @varSQL + ','
												SET	@varComp = @varComp + ', ' + char(13) + char(10)
											END 

										IF @varFieldName = 'mapErrorCode'
											BEGIN
												SET @varSQL = @varSQL + @varFieldName
												SET @varComp = @varComp + 'NULL AS [mapErrorCode]'
											END
										ELSE
											BEGIN
												IF @varFieldName = 'mapActionCode'
													BEGIN
														SET @varSQL = @varSQL + @varFieldName
														SET @varComp = @varComp + '''T'' AS [mapActionCode]'
													END
												ELSE
													BEGIN
														IF @varFieldName = 'mapJobRunLogID'
															BEGIN
																SET @varSQL = @varSQL + @varFieldName
																SET @varComp = @varComp + CAST(@intJobRunLogID AS varchar)
															END
														ELSE
															BEGIN
																SET @varSQL = @varSQL + @varFieldName
																SET @varComp = @varComp + 'B.[' + @varFieldName + ']'
															END
													END
											END
									END
							END
							
						
						DELETE FROM #mFieldNameTerm

						IF @varComp <> ''
							BEGIN
								SET	@varSQL = @varSQL +  ' )
									SELECT DISTINCT '
								
								SET @varComp = @varComp + '
								FROM 	' + @varTableName + ' AS A 
								RIGHT JOIN ' + @varArchiveTableName + ' AS B 
									ON 	A.[mapJobID] 	= 	B.[mapJobID]
									AND A.[' + @varMapperID + '] 	= 	B.[' + @varMapperID + '] ' +
									ISNULL(@vcAdditionalClause, '') + '
								WHERE 	B.[mapJobID] = ' + CAST(@intJobID as varchar) + '
									AND	A.[' + @varMapperID + '] IS NULL'
								
				    			SET @varLogMsg = 'Marked Termed Records for ' + @varTableName 
				    			
								IF(@intPrintSQLOnly = 0)
									EXEC (@varSQL + @varComp)
								ELSE
				    				Print @varSQL + @varComp
				    			
								IF @@ERROR != 0 
									BEGIN
										SET		@intError = 10
										GOTO 	ERRORHANDLER
									END    		
				    		
								EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc,  @varLogMsg, 1
									
							END
						ELSE
							BEGIN
								SET @varLogMsg = 'No Termed Records for ' + @varTableName 
								
								EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc,  @varLogMsg, 1
							END
							
					END -- IF @intAddBackTerm = 1

				IF @intAddBackChange = 1
					BEGIN
						/*****************************
						Add Back Records from Archive where Current Record has Changed

						mapActionCode = TC, TC = Termed because Change
						*****************************/
						INSERT INTO #mFieldNameAddBack (FieldName)
							SELECT 	[Name]
							FROM 	sys.columns 
							WHERE	object_id = object_id(N'[dbo].[' + @varArchiveTableName + ']') 
								AND	OBJECTPROPERTY(object_id, N'IsTable') = 1
							ORDER BY
									column_id
						
						IF @@ERROR != 0 
							BEGIN
								SET		@intError = 10
								GOTO 	ERRORHANDLER
							END
						
						
						-- Get all field names for the Table we are tracking changes on
						SELECT @intFieldNameAddBackTotalRecords = @intFieldNameAddBackTotalRecords + Count(*) 
						FROM #mFieldNameAddBack
						
						IF @@ERROR != 0 
							BEGIN
								SET		@intError = 10
								GOTO 	ERRORHANDLER
							END  							
						
						SET @varSQL = ' INSERT INTO ' + @varTableName + '
								( '

						SET @varComp = ''

						WHILE (@intFieldNameAddBackRecordCount < @intFieldNameAddBackTotalRecords)
							BEGIN
								SET @intFieldNameAddBackRecordCount = @intFieldNameAddBackRecordCount + 1
											
								SELECT	@varFieldName = Fieldname
								FROM	#mFieldNameAddBack t
								WHERE	t.[RecordID] = @intFieldNameAddBackRecordCount
							
								IF @@ERROR != 0 
									BEGIN
										SET		@intError = 10
										GOTO 	ERRORHANDLER
									END
								
								IF @varFieldName NOT IN ('RecordID','mapRecordID','mapArchiveBeginDate','mapArchiveEndDate','mapArchiveBeginLogID','mapArchiveEndLogID','mapArchiveDeleteLogID','mapArchiveIsCurrent','mapArchiveIsDeleted')
									BEGIN
										-- Add a Comma to the last field
										IF @varComp != ''
											BEGIN
												SET @varSQL = @varSQL + ','
												SET	@varComp = @varComp + ', ' + char(13) + char(10)
											END 

										IF @varFieldName = 'mapErrorCode'
											BEGIN
												SET @varSQL = @varSQL + @varFieldName
												SET @varComp = @varComp + 'NULL AS [mapErrorCode]'
											END
										ELSE
											BEGIN
												IF @varFieldName = 'mapActionCode'
													BEGIN
														SET @varSQL = @varSQL + @varFieldName
														SET @varComp = @varComp + '''T'' AS [mapActionCode]'
													END
												ELSE
													BEGIN
														IF @varFieldName = 'mapJobRunLogID'
															BEGIN
																SET @varSQL = @varSQL + @varFieldName
																SET @varComp = @varComp + CAST(@intJobRunLogID AS varchar)
															END
														ELSE
															BEGIN
																SET @varSQL = @varSQL + @varFieldName
																SET @varComp = @varComp + 'B.[' + @varFieldName + ']'
															END
													END
											END
									END						
							END -- WHILE (@intFieldNameRecordCount < @intFieldNameTotalRecords)
							
						
						DELETE FROM #mFieldNameAddBack

						IF @varComp <> ''
							BEGIN
								SET	@varSQL = @varSQL +  ' )
									SELECT DISTINCT '
								
								SET @varComp = @varComp + '
								FROM 	' + @varTableName + ' AS A 
								INNER JOIN ' + @varArchiveTableName + ' AS B 
									ON 	A.[mapJobID] 	= 	B.[mapJobID]
									AND A.[' + @varMapperID + '] 	= 	B.[' + @varMapperID + '] ' +
									ISNULL(@vcAdditionalClause, '') + '
								WHERE 	A.[mapJobID] = ' + CAST(@intJobID as varchar) + '
									AND	A.[mapActionCode] = ''C'''
								
								SET @varLogMsg = 'Marked TC Records for ' + @varTableName
								
								IF(@intPrintSQLOnly = 0)
									EXEC (@varSQL + @varComp)
								ELSE
				    				Print @varSQL + @varComp
				    				
				    				
				    			IF @@ERROR != 0 
									BEGIN
										SET		@intError = 10
										GOTO 	ERRORHANDLER
									END

								EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc,  @varLogMsg, 1
							END
						ELSE
							BEGIN
									SET @varLogMsg = 'No TC Records for ' + @varTableName 
									EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc,  @varLogMsg, 1
							END							
					END	-- @intAddBackChange = 1
			END	-- @varArchiveTableName IS NOT NULL and EXISTS (...)
			
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
			END
			
		SET @varLogMsg = 'Completed Marking Action Flags for ' + @varArchiveTableName
		
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1
		
	END	-- WHILE (@intRecordCount < @intTotalRecords)


DROP Table #mjff
DROP Table #mFieldNameChange
DROP Table #mFieldNameTerm
DROP Table #mFieldNameAddBack
						
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Completed Marking All Action Flags', 1



RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)

	RETURN


go
dba.stagetodbo
go
