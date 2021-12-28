create procedure stage.sp_Change_Mark_New_Records_All
		(	
			@mapEmployersId 	int,
			@mapJobsId 			int,
			@vcAdditionalClause	varchar(1000) = '',
			@intAddBackTerm		int = 0,
			@intAddBackChange	int = 0,
			@varMapperID		varchar(50) = 'MapperID',
			@intPrintSQLOnly	int = 0
		)
			     
/******************************************************************
Purpose :   This will Mark the Records in the Table as I for the new ones.
			We go through and mark all the records with an 'I' in the 
			client specific table while comparing it to the Client
			Specific Archive Table.
		
Inputs  :   EmployersId		@mapEmployersId 
			JobID			@mapJobsId 

							@mapFileFormatsID	This is the ID Associated with
							the Field Formats.  More than 1
							client could be using the same
							table, but we could define another
							FileFormat to identify other 
							unique prefs....(zero pad, Track Changes...etc)
					
Returns :   None

Authors :	Christopher Richards	Created		08/06/2001		
			Hung Bui				Modified	09/04/2002
			Hung Bui				Modified	01/10/2003
												Added optional column at the end
			Christopher Richards	Modified	2/7/2003
												Added ability to add back term'd records	(T)
												Added ability to add back Changed Records	(TC)
			Thuy Bui				Modified	3/31/2004
												We do not want to do this for Header & Trailer tables
			Thuy Bui				09/14/2004	Use current mapFileLoadLogID instead of the old one
			
			Richard W Collins		05/06/2005	Added optional debug parameter for printing SQL only instead of executing.
			
			Richard W Collins		07/22/2005	Added optional Parameter to Join DO and ADO tables besides 'MapperID'
			
			Richard W Collins		06/05/2006	TD #1392 (BAEDI) and ITG #38250
												Added EXISTS clause to fix bug when archiving Header / Trailer tables
												without a PersonsID or MapperID.									
												
			Richard W Collins		06/06/2006	TD #922 (BAEDI) and ITG #38250
												Removed Cursors and replaced with temp tables.
												Added DP.NET Logging 
												Added Error trapping
												
			Richard W Collins		09/18/2009	Added capability to set main ActionFlag when Compare Changes
												is greater than zero
												
Example:	EXEC sp_Change_Mark_New_Records		@intEmployersID, 
												@mapJobsId, 
												@vcAdditionalClause	= '',
												@intAddBackTerm		= 1,
												@intAddBackChange	= 0
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @varTableName				varchar(255)
DECLARE @varArchiveTableName		varchar(255)

DECLARE @intMapFileFormatsID		int
DECLARE @intLogLoadID				int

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

/*
DECLARE @mapEmployersId 	int,
		@mapJobsId 			int,
		@vcAdditionalClause	varchar(1000),
		@intAddBackTerm		int,
		@intAddBackChange	int,
		@varMapperID		varchar(50),
		@intPrintSQLOnly	int

SELECT	@mapEmployersId =	xxx,
		@mapJobsId 		=	xxx,
		@vcAdditionalClause	= '',
		@intAddBackTerm		= 1,
		@intAddBackChange	= 1,
		@varMapperID = 'MapperID',
		@intPrintSQLOnly = 1
		
*/

SET @varStoredProc = 'sp_Change_Mark_New_Records'


/*************************************************************************
	Get current Load Log ID for this job
*************************************************************************/
EXEC sp_dp_GetCurrentLoadLogID @mapJobsId, @intLogLoadID OUTPUT
	EXEC sp_dp_LogDataProcessorState @mapJobsId, @intLogLoadID, 0, @varStoredProc, 'Get Load Log ID', 1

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

	EXEC sp_dp_LogDataProcessorState @mapJobsId, @intLogLoadID, 0, @varStoredProc, 'Create Temp Tables', 1
	
/*************************************************************************
	Fill main temp table with all mapFileFormats to do track changes on
*************************************************************************/	
INSERT INTO #mjff (mapFileFormatsID)
SELECT 	[mapFileFormatsID]
FROM 	mapJobsFileFormats
WHERE 	[mapJobsID] = @mapJobsID
AND 	[Active] = 1
	EXEC sp_dp_LogDataProcessorState @mapJobsId, @intLogLoadID, 0, @varStoredProc, 'Fill #mjff with mapFileFormats for track changes', 1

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
					INNER JOIN mapFieldFormats AS MFF ON MT.[mapTablesID] = MFF.[mapTablesID]
					INNER JOIN #mjff as t ON t.[mapFileFormatsID] = mff.[mapFileFormatsID]
			WHERE 	t.[RecordID] = @intRecordCount
			
			IF @@ERROR != 0 
				BEGIN
					SET		@intError = 10
					GOTO 	ERRORHANDLER
			END
			
			-- TD #1392
			IF @varArchiveTableName IS NOT NULL AND EXISTS(
				select sc.*
				from sys.objects so
					inner join sys.columns sc on so.object_id = sc.object_id
					where so.type = 'u'
					and so.name = @varArchiveTableName
					and sc.name = @varMapperID	
				)
				BEGIN
					/*****************************
					Identify all the records that are New
					ActionFlag = N
					*****************************/
					SET @varSQL = 
						'
						UPDATE 	A
						SET 	[ActionFlag] = ''N''
						FROM	' + @varTableName + ' AS A
								LEFT JOIN ' + @varArchiveTableName + ' AS B
									ON 	B.[mapJobsID] 	= 	A.[mapJobsID]
									AND B.[' + @varMapperID + '] 	= 	A.[' + @varMapperID + '] ' +
									ISNULL(@vcAdditionalClause, '') + '
						WHERE 	A.[mapJobsID] = ' + CAST(@mapJobsID as varchar) + '
						AND		A.[ErrorFlag] IS NULL
						AND		B.[' + @varMapperID + '] IS NULL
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
							
							EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1
							
					/*****************************
					Compare the Archive Table and the Data Table and marked record with 'C' if it changed
					ActionFlag = C
					*****************************/
					
					INSERT INTO #mFieldNameChange (FieldName)
					SELECT 	[FieldName]
					FROM 	mapFieldFormats
					WHERE 	[CompareChanges] > 0
					AND 	[mapFileFormatsID] = @intMapFileFormatsID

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
						SET 	[ActionFlag] = 
								CASE '

					SET @varComp = ''
					
					WHILE (@intFieldNameChangeRecordCount < @intFieldNameChangeTotalRecords)
						BEGIN
							SET @intFieldNameChangeRecordCount = @intFieldNameChangeRecordCount + 1
						
							SELECT	@varFieldName = Fieldname
							FROM	#mFieldNameChange t
							WHERE	t.[RecordID] = @intFieldNameChangeRecordCount
							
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
										ON 	A.[mapJobsID] 	= 	B.[mapJobsID]
										AND A.[' + @varMapperID + '] 	= 	B.[' + @varMapperID + '] ' +
										ISNULL(@vcAdditionalClause, '') + '
							WHERE 	A.[mapJobsID] = ' + CAST(@mapJobsID as varchar)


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
					    		
					    	
							EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1	
						END
					ELSE
						BEGIN
							SET @varLogMsg = 'No Change Records for ' + @varTableName 
							EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1	
						END
						
					

						
					DELETE FROM #mFieldNameChange
						
						
					IF @intAddBackTerm = 1
						BEGIN
							/*****************************
							Add Back Termed Records
							ActionFlag = T
							*****************************/
							
							INSERT INTO #mFieldNameTerm (FieldName)
							SELECT 	[Name]
							FROM 	sys.columns 
							WHERE	object_id = object_id(N'[dbo].[' + @varArchiveTableName + ']') 
							AND		OBJECTPROPERTY(object_id, N'IsTable') = 1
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
					    									
					    		
							SET @varSQL = '
								INSERT 	INTO ' + @varTableName + '
								SELECT 	DISTINCT '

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
					    		
									IF @varFieldName != 'RecordID'
										BEGIN
											-- Add a Comma to the last field
											IF @varComp != ''
												SET	@varComp = @varComp + ', ' + char(13) + char(10) 

											IF @varFieldName = 'ErrorFlag'
												SET @varComp = @varComp + 'NULL AS [ErrorFlag]'
											ELSE
												BEGIN
													IF @varFieldName = 'ActionFlag'
														SET @varComp = @varComp + '''T'' AS [ActionFlag]'
													ELSE
														BEGIN
															IF @varFieldName = 'mapFileLoadLogID'
																SET @varComp = @varComp + CAST(@intLogLoadID AS varchar)
															ELSE
																SET @varComp = @varComp + 'B.[' + @varFieldName + ']'
														END
												END
										END
	
								END
							
							DELETE FROM #mFieldNameTerm

							IF @varComp <> ''
								BEGIN
									SET @varSQL = @varSQL + @varComp + '
									FROM 	' + @varTableName + ' AS A 
											RIGHT JOIN ' + @varArchiveTableName + ' AS B 
												ON 	A.[mapJobsID] 	= 	B.[mapJobsID]
												AND A.[' + @varMapperID + '] 	= 	B.[' + @varMapperID + '] ' +
												ISNULL(@vcAdditionalClause, '') + '
									WHERE 	B.[mapJobsID] = ' + CAST(@mapJobsID as varchar) + '
									AND		A.[' + @varMapperID + '] IS NULL'
									
					    			SET @varLogMsg = 'Marked Termed Records for ' + @varTableName 
					    			
									IF(@intPrintSQLOnly = 0)
										EXEC (@varSQL)
									ELSE
					    				Print @varSQL
					    			
									IF @@ERROR != 0 
									BEGIN
										SET		@intError = 10
										GOTO 	ERRORHANDLER
									END    		
					    		
										EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1
										
								END
							ELSE
								BEGIN
										SET @varLogMsg = 'No Termed Records for ' + @varTableName 
										EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1
								END
								
						END -- IF @intAddBackTerm = 1

					IF @intAddBackChange = 1
						BEGIN
							/*****************************
							Add Back Records from Archive where Current Record has Changed

							ActionFlag = TC, TC = Termd because Change
							*****************************/
							INSERT INTO #mFieldNameAddBack (FieldName)
							SELECT 	[Name]
							FROM 	sys.columns 
							WHERE	object_id = object_id(N'[dbo].[' + @varArchiveTableName + ']') 
							AND		OBJECTPROPERTY(object_id, N'IsTable') = 1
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
							
							SET @varSQL = '
									INSERT 	INTO ' + @varTableName + '
									SELECT 	DISTINCT '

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
									
										IF @varFieldName != 'RecordID'
											BEGIN
												--Add a Comma to the last field
												IF @varComp != ''
													SET	@varComp = @varComp + ', ' + char(13) + char(10) 

												IF @varFieldName = 'ErrorFlag'
													SET @varComp = @varComp + 'NULL AS [ErrorFlag]'
												ELSE
													BEGIN
														IF @varFieldName = 'ActionFlag'
															SET @varComp = @varComp + '''TC'' AS [ActionFlag]'
														ELSE
															BEGIN
																IF @varFieldName = 'mapFileLoadLogID'
																	SET @varComp = @varComp + CAST(@intLogLoadID AS varchar)
																ELSE
																	SET @varComp = @varComp + 'B.[' + @varFieldName + ']'
															END
													END
											END
							
									END -- WHILE (@intFieldNameRecordCount < @intFieldNameTotalRecords)
							
							DELETE FROM #mFieldNameAddBack

							IF @varComp <> ''
								BEGIN
									SET @varSQL = @varSQL + @varComp + '
									FROM 	' + @varTableName + ' AS A 
											INNER JOIN ' + @varArchiveTableName + ' AS B 
												ON 	A.[mapJobsID] 	= 	B.[mapJobsID]
												AND A.[' + @varMapperID + '] 	= 	B.[' + @varMapperID + '] ' +
												ISNULL(@vcAdditionalClause, '') + '
									WHERE 	A.[mapJobsID] = ' + CAST(@mapJobsID as varchar) + '
									AND		A.[ActionFlag] = ''C'''
									
									SET @varLogMsg = 'Marked TC Records for ' + @varTableName 
									
									
									IF(@intPrintSQLOnly = 0)
										EXEC (@varSQL)
									ELSE
					    				Print @varSQL
					    				
					    				
					    			IF @@ERROR != 0 
									BEGIN
										SET		@intError = 10
										GOTO 	ERRORHANDLER
									END  	
									
										EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1
	
								END
							ELSE
								BEGIN
										SET @varLogMsg = 'No TC Records for ' + @varTableName 
										EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1
								END
								
						END	-- @intAddBackChange = 1
						
						
				END	-- @varArchiveTableName IS NOT NULL and EXISTS (...)
				
				
				
			IF @@ERROR != 0 
				BEGIN
					SET		@intError = 10
					GOTO 	ERRORHANDLER
				END
				
			SET @varLogMsg = 'Completed Marking Action Flags for ' + @varArchiveTableName
			EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
			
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

	EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, @varStoredProc, 'Completed Marking All Action Flags', 1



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
	EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)

	RETURN


go
dba.stagetodbo
go
