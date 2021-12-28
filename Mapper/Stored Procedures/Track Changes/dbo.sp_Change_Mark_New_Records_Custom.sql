create procedure stage.sp_Change_Mark_New_Records_Custom
		(	
			@intEmployersID 				int,
			@intJobsID 						int,
			@varTableName					varchar(255),
			@varArchiveTableName			varchar(255),
			@varAdditionalClause			varchar(500) = '',
			@intAddBackTerm					int = 0,
			@intAddBackChange				int = 0,
			@varMapperID					varchar(50) = 'MapperID',
			@intPrintSQLOnly				int = 0
		)
			     
/******************************************************************
Purpose :   This will Mark the Records in the Table as I for the new ones.
			We go through and mark all the records with an 'I' in the 
			client specific table while comparing it to the Client
			Specific Archive Table.
		
Inputs  :   EmployersId		@intEmployersID 
			JobID			@intJobsID 

							@mapFileFormatsID	This is the ID Associated with
							the Field Formats.  More than 1
							client could be using the same
							table, but we could define another
							FileFormat to identify other 
							unique prefs....(zero pad, Track Changes...etc)
					
Returns :   None

Authors :	Richard W Collins		02/12/2007	TD #2151 (BAEDI) and ITG #48162

			Richard W Collins		10/10/2007	TD #2373 (BAEDI) and ITG #65435
			Added coding to eliminate any Fields in the FieldRelation table from 
			consideration on change analysis

Example:	


DECLARE @intEmployersID 		int,
		@intJobsID 				int,
		@varTableName			varchar(255),
		@varArchiveTableName	varchar(255),
		@varAdditionalClause		varchar(500),
		@intAddBackTerm			int,
		@intAddBackChange		int,
		@varMapperID			varchar(50),
		@intPrintSQLOnly		int

SELECT	@intEmployersID 		=	xxx,
		@intJobsID 				=	xxx,
		@varTableName			=	'DataInBAFFEmployees'
		@varArchiveTableName	=	'ArchiveDataInBAFFEmployees'
		@varAdditionalClause		= 	'',
		@intAddBackTerm			= 	1,
		@intAddBackChange		= 	1,
		@varMapperID			= 	'MapperID',
		@intPrintSQLOnly 		= 	1
		
EXEC sp_Change_Mark_New_Records_Custom			@intEmployersID, 
												@intJobsID, 
												@varTableName,
												@varArchiveTableName,
												@varAdditionalClause	= '',
												@intAddBackTerm		= 1,
												@intAddBackChange	= 0
*******************************************************************/

AS

SET NOCOUNT ON


DECLARE @intMapFileFormatsID		int
DECLARE @intLogLoadID				int

DECLARE @varSQL						varchar(8000)
DECLARE @varSQL2						varchar(8000)
DECLARE @varComp					varchar(8000)
DECLARE @varComp2					varchar(8000)
DECLARE @varFieldName				varchar(255)
DECLARE @varCR				varchar(5)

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
DECLARE @intEmployersID 		int,
		@intJobsID 				int,
		@varTableName			varchar(255),
		@varArchiveTableName	varchar(255),
		@varAdditionalClause		varchar(500),
		@intAddBackTerm			int,
		@intAddBackChange		int,
		@varMapperID			varchar(50),
		@intPrintSQLOnly		int

SELECT	@intEmployersID 		=	xxx,
		@intJobsID 				=	xxx,
		@varTableName			=	'DataInBAFFEmployees'
		@varArchiveTableName	=	'ArchiveDataInBAFFEmployees'
		@varAdditionalClause		= 	'',
		@intAddBackTerm			= 	1,
		@intAddBackChange		= 	1,
		@varMapperID			= 	'MapperID',
		@intPrintSQLOnly 		= 	1
		
*/

SET @varStoredProc = 'sp_Change_Mark_New_Records_Custom'


/*************************************************************************
	Get current Load Log ID for this job
*************************************************************************/
EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Get Load Log ID', 1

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

-- New table for TD #2323
CREATE TABLE #mFieldNameList
(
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

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Create Temp Tables', 1


/*************************************************************************
	Initialize Variables Section
*************************************************************************/
SET @intFieldNameChangeTotalRecords 	= 	0
SET @intFieldNameChangeRecordCount 		= 	0
SET @intFieldNameTermTotalRecords		=	0
SET	@intFieldNameTermRecordCount		=	0
SET @intFieldNameAddBackRecordCount		=	0
SET @intFieldNameAddBackTotalRecords	=	0

	
/*****************************
	Get mapFileFormat for this data table and job
*****************************/

SELECT 	@intMapFileFormatsID = mff.[mapFileFormatsID]
FROM	mapJobsFileFormats mjff
			INNER JOIN mapFieldFormats mff
				ON 	mjff.[mapFileFormatsID] = mff.[mapFileFormatsID]
			INNER JOIN mapTables mt
				ON 	mt.[mapTablesID]	= mff.[mapTablesID]
WHERE	mt.[TableName] = @varTableName
AND		mjff.[mapJobsID] = @intJobsID
AND 	mjff.[Active] = 1
	
/*****************************
	Identify all the records that are New and mark ActionFlag = N
	New records are defined as records not in the archive data table but are present
	in the data table
*****************************/
SET @varLogMsg = 'Marked New Records for ' + @varTableName 
	
SET @varSQL = 
	'
	UPDATE 	A
	SET 	[ActionFlag] = ''N''
	FROM	' + @varTableName + ' AS A
			LEFT JOIN ' + @varArchiveTableName + ' AS B
				ON 	B.[mapJobsID] 	= 	A.[mapJobsID]
				AND B.[' + @varMapperID + '] 	= 	A.[' + @varMapperID + '] ' +
				ISNULL(@varAdditionalClause, '') + '
	WHERE 	A.[mapJobsID] = ' + CAST(@intJobsID as varchar) + '
	AND		A.[ErrorFlag] IS NULL
	AND		B.[' + @varMapperID + '] IS NULL
	'

	IF(@intPrintSQLOnly = 0)
		EXEC (@varSQL)
	ELSE
		PRINT (@varSQL)

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
							
	
/*****************************
	Compare the Archive Table and the Data Table and mark the ActionFlag record with 'C' 
	if it changed (i.e. if one or more of the fields are different between the data table
	and the archive data table
	
	-- TD #2323 (use #mFieldNameList instead of #mFieldNameChange)
*****************************/

SET @varLogMsg = 'Marked Changed Records for ' + @varTableName + ' (INSERT INTO #mFieldNameList)'

INSERT INTO #mFieldNameList (FieldName)
SELECT 	[FieldName]
FROM 	mapFieldFormats
WHERE 	[CompareChanges] = 1
AND 	[mapFileFormatsID] = @intMapFileFormatsID	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

/*****************************
	TD #2323 - Remove records from #mFieldNameChange which are in the mapFieldRelations table 
*****************************/

SET @varLogMsg = 'Remove records from #mFieldNameList which are in the mapFieldRelations table'

DELETE 	t
FROM 	#mFieldNameList t
			INNER JOIN mapFieldRelations  mfr
				ON mfr.FieldName = t.FieldName 
WHERE 	mfr.[mapJobsID] 		= @intJobsID
AND		mfr.[UpdateFlag] 		= 0
AND		mfr.[TriggerUpdateFlag]	= 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*****************************
	TD #2323 - Add records from #mFieldNameList into #mFieldNameChange for change analysis
*****************************/
SET @varLogMsg = 'Add records from #mFieldNameList into #mFieldNameChange for change analysis'

INSERT INTO #mFieldNameChange (FieldName)
SELECT 	[FieldName]
FROM 	#mFieldNameList
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
/*****************************
	END TD #2323 Mods
*****************************/



SET @varLogMsg = 'Marked Changed Records for ' + @varTableName + ' (@intFieldNameChangeTotalRecords = COUNT(*))'

SELECT 	@intFieldNameChangeTotalRecords = Count(*) 
FROM 	#mFieldNameChange
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*****************************
	Start Dynamic SQL - Remove comparisons with a Field Relation
*****************************/

SET @varSQL = '
DELETE t
FROM #mFieldNameChange t
		INNER JOIN mapFieldRelations mfr
			ON mfr.[FieldName] = t.[FieldName]
WHERE	mfr.[SourceTableName] = ''' + @varTableName + '''
AND		mfr.[UpdateFlag] = 0'


EXEC ( @varSQL )


 

/*****************************
	Start Dynamic SQL - Build CASE Statement to ActionFlag
*****************************/

SET @varSQL = '
UPDATE 	A
SET 	[ActionFlag] = 
		CASE '

SET @varComp = ''	
SET @varComp2 = ''	
SET @varCR = CHAR(13)
	
/*****************************
	Loop through all Fields which are marked as compare changes
	and add a CASE WHEN
*****************************/
	
	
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

		IF(LEN(@varComp)<=7700)
			SET @varComp = @varComp + ' WHEN ISNULL(CAST(A.[' + @varFieldName + '] AS varchar),'''') != ISNULL(CAST(B.[' + @varFieldName + '] AS varchar),'''') THEN ''C''' + Char(13)
		ELSE
			SET @varComp2 = @varComp2 + ' WHEN ISNULL(CAST(A.[' + @varFieldName + '] AS varchar),'''') != ISNULL(CAST(B.[' + @varFieldName + '] AS varchar),'''') THEN ''C''' + Char(13)

	END

--@varSQL + @varComp + @varComp2 + @varSQL2

/*****************************
	If we have one or more fields in the Comparison CASE WHEN SQL
	then add remaining SQL to connect tables and update
*****************************/						
						
IF @varComp <> ''
	BEGIN
		SET @varSQL2 = ' END
FROM 	' + @varTableName + ' AS A 
	INNER JOIN ' + @varArchiveTableName + ' AS B 
		ON 	A.[mapJobsID] 	= 	B.[mapJobsID]
		AND A.[' + @varMapperID + '] 	= 	B.[' + @varMapperID + '] ' +
		ISNULL(@varAdditionalClause, '') + '
WHERE 	A.[mapJobsID] = ' + CAST(@intJobsID as varchar)


		SET @varLogMsg = 'Marked Change Records for ' + @varTableName 

		IF(@intPrintSQLOnly = 0)
			EXEC ( @varSQL + @varComp + @varComp2 + @varSQL2 )
		ELSE
			BEGIN
				PRINT ( @varSQL + @varComp + @varCR  + '-----------' + @varCR)
				PRINT ( @varComp2 + @varSQL2 )
			END
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1	
	END
ELSE
	BEGIN
		SET @varLogMsg = 'No Change Records for ' + @varTableName 
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1	
	END
						

/*****************************
	If we are adding back terms then mark Action Flag = 'T'
	this is when the record is present in the archive data table
	but not the data table
*****************************/						
IF @intAddBackTerm = 1
	BEGIN
		/*****************************
		Add Back Termed Records
		ActionFlag = T
		*****************************/
		SET @varLogMsg = 'Marked Changed Records for ' + @varTableName + ' (INSERT INTO #mFieldNameTerm)'

		INSERT INTO #mFieldNameTerm (FieldName)
		SELECT 	[Name]
		FROM 	sys.columns 
		WHERE	object_id = object_id(N'[dbo].[' + @varArchiveTableName + ']') 
		AND		OBJECTPROPERTY(object_id, N'IsTable') = 1
		ORDER BY
				column_id	
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		   		
					    		
				
		SET @varLogMsg = 'Marked Changed Records for ' + @varTableName + ' (@intFieldNameTermTotalRecords = COUNT(*))'				
		
		-- Get all field names for the Table we are tracking changes on
		SELECT @intFieldNameTermTotalRecords = Count(*) 
		FROM #mFieldNameTerm
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		   		
  		
		/*****************************
			Start Dynamic SQL - Build Insert into Data Table from Archive data table
		*****************************/
					    		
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
							
			/*****************************
				If we have one or more fields in the Comparison WHERE
				then add remaining SQL to connect tables and insert 
			*****************************/	

			IF @varComp <> ''
				BEGIN
					SET @varSQL = @varSQL + @varComp + '
					FROM 	' + @varTableName + ' AS A 
							RIGHT JOIN ' + @varArchiveTableName + ' AS B 
								ON 	A.[mapJobsID] 	= 	B.[mapJobsID]
								AND A.[' + @varMapperID + '] 	= 	B.[' + @varMapperID + '] ' +
								ISNULL(@varAdditionalClause, '') + '
					WHERE 	B.[mapJobsID] = ' + CAST(@intJobsID as varchar) + '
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

						EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1

				END
			ELSE
				BEGIN
						SET @varLogMsg = 'No Termed Records for ' + @varTableName 
						EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1
				END
								
END -- IF @intAddBackTerm = 1
							

/*****************************
	If we are adding back records when a change occurs then mark Action Flag = 'TC'
	this is when the record is different between the data table
	and the archive data table but we want a record showing what was present in
	the archive data table into the data table.
*****************************/						
	
IF @intAddBackChange = 1
	BEGIN
		/*****************************
		Add Back Records from Archive where Current Record has Changed

		ActionFlag = TC, TC = Termd because Change
		*****************************/
		SET @varLogMsg = 'Marked TC Records for ' + @varTableName + ' (INSERT INTO #mFieldNameAddBack)'
		
		INSERT INTO #mFieldNameAddBack (FieldName)
		SELECT 	[Name]
		FROM 	sys.columns 
		WHERE	object_id = object_id(N'[dbo].[' + @varArchiveTableName + ']') 
		AND		OBJECTPROPERTY(object_id, N'IsTable') = 1
		ORDER BY
				column_id	
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		   								
							
		
		SET @varLogMsg = 'Marked TC Records for ' + @varTableName + ' (@intFieldNameAddBackTotalRecords = COUNT(*))'				
		
		-- Get all field names for the Table we are tracking changes on
		SELECT @intFieldNameAddBackTotalRecords = Count(*) 
		FROM #mFieldNameAddBack
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		   								 							

		/*****************************
			Start Dynamic SQL - Build Insert into Data Table from Archive data table
		*****************************/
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
							


		IF @varComp <> ''
			BEGIN
				SET @varSQL = @varSQL + @varComp + '
				FROM 	' + @varTableName + ' AS A 
						INNER JOIN ' + @varArchiveTableName + ' AS B 
							ON 	A.[mapJobsID] 	= 	B.[mapJobsID]
							AND A.[' + @varMapperID + '] 	= 	B.[' + @varMapperID + '] ' +
							ISNULL(@varAdditionalClause, '') + '
				WHERE 	A.[mapJobsID] = ' + CAST(@intJobsID as varchar) + '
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

					EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1

			END
		ELSE
			BEGIN
					SET @varLogMsg = 'No TC Records for ' + @varTableName 
					EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1
			END

	END	-- @intAddBackChange = 1


SET @varLogMsg = 'Completed Marking Action Flags for ' + @varArchiveTableName
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
			

/*****************************
	DROP Temp tables
*****************************/
DROP Table #mjff
DROP Table #mFieldNameChange
DROP Table #mFieldNameTerm
DROP Table #mFieldNameAddBack
-- TD #2323
DROP TABLE #mFieldNameList


/*****************************
	Log Exit
*****************************/
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Completed Marking All Action Flags', 1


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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)

	RETURN


go
dba.stagetodbo
go
