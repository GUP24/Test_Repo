CREATE procedure stage.sp_Change_Mark_New_Records_For_Table
												(	
												@mapEmployersId 	int,
												@mapJobsId 			int,
												@varTableName		varchar(500),
												@vcAdditionalClause	varchar(500) = '',
												@intAddBackTerm		int = 0,
												@intAddBackChange	int = 0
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
			JobID			@mapJobsId 
					
Returns :   None

Authors :	Christopher Richards	Created		08/06/2001		
												
Example:	EXEC sp_Change_Mark_New_Records_For_Table	@intEmployersID, 
														@intJobsID, 
														@varTableName		= 'TableName'
														@vcAdditionalClause	= '',
														@intAddBackTerm		= 1,
														@intAddBackChange	= 0

*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @varArchiveTableName	varchar(255)
DECLARE @intMapFileFormatsID	int
DECLARE @intMapTablesID			int
DECLARE @varSQL					varchar(8000)
DECLARE @varComp				varchar(8000)
DECLARE @varFieldName			varchar(255)


--Get the Table Name and the Archive Table Name
SELECT 	@varArchiveTableName = ArchiveTableName,
		@intMapTablesID = mapTablesID
FROM 	mapTables MT
WHERE 	TableName = @varTableName

IF @varArchiveTableName IS NOT NULL
BEGIN
	/*****************************
	-- Identify all the records that are New - Need to be inserted

	ActionFlag = N
	*****************************/
	SET @varSQL = 
		'
		UPDATE 	A
		SET 	ActionFlag = ''N''
		FROM	' + @varTableName + ' AS A
				LEFT JOIN ' + @varArchiveTableName + ' AS B
					ON B.[mapJobsID] = A.[mapJobsID]
					AND B.[MapperID] = A.[MapperID] ' +
					ISNULL(@vcAdditionalClause, '') + '
		WHERE 	A.mapJobsID = ' + CAST(@mapJobsID as varchar) + '
		AND		A.ErrorFlag IS NULL
		AND		B.MapperID IS NULL
		'

	--Print @varSQL
	EXEC (@varSQL)


	/*****************************
	--Compare the Archive Table and the Data Table 
		and marked record with 'C' if it changed

	ActionFlag = C
	*****************************/
	DECLARE FieldNameCursor CURSOR FOR

	SELECT 	FieldName
	FROM 	mapFieldFormats mff
		INNER JOIN mapJobsFileFormats mjff
				ON mjff.mapFileFormatsID = mff.mapFileFormatsID
				AND mjff.mapJobsID = @mapJobsID
	WHERE 	CompareChanges = 1
	AND 	maptablesid = @intMapTablesID

/*
	SELECT 	FieldName
	FROM 	mapFieldFormats
	WHERE 	CompareChanges = 1
	AND 	mapFileFormatsID = @intMapFileFormatsID
*/
	OPEN FieldNameCursor

		FETCH NEXT FROM FieldNameCursor INTO @varFieldName

		SET @varSQL = '
			UPDATE 	A
			SET 	ActionFlag = 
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
					AND A.MapperID = B.MapperID ' +
					ISNULL(@vcAdditionalClause, '') + '
		WHERE 	A.mapJobsID = ' + CAST(@mapJobsID as varchar)

		--Print @varSQL
		EXEC (@varSQL)

	END

	IF @intAddBackTerm = 1

	BEGIN
		/*****************************
		Add Back Termd Records

		ActionFlag = T
		*****************************/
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

					IF @varFieldName = 'ErrorFlag'
						SET @varComp = @varComp + 'NULL AS ErrorFlag'
					ELSE
						BEGIN
							IF @varFieldName = 'ActionFlag'
								SET @varComp = @varComp + '''T'' AS ActionFlag'
							ELSE
								SET @varComp = @varComp + 'B.[' + @varFieldName + ']'
						END
					END
				FETCH NEXT FROM FieldNameCursor INTO @varFieldName
			END

		CLOSE FieldNameCursor

		DEALLOCATE FieldNameCursor

		IF @varComp <> ''
		BEGIN
			SET @varSQL = @varSQL + @varComp + '
			FROM 	' + @varTableName + ' A 
					RIGHT JOIN ' + @varArchiveTableName + ' B 
						ON A.mapJobsID = B.mapJobsID
						AND A.MapperID = B.MapperID ' +
						ISNULL(@vcAdditionalClause, '') + '
			WHERE 	B.mapJobsID = ' + CAST(@mapJobsID as varchar) + '
			AND		A.MapperID IS NULL'

			--Print @varSQL
			EXEC (@varSQL)

		END

	END

	IF @intAddBackChange = 1
	BEGIN

		/*****************************
		Add Back Records from Archive
			Where Current Record has Changed

		ActionFlag = TC
			TC = Termd because Change
		*****************************/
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

					IF @varFieldName = 'ErrorFlag'
						SET @varComp = @varComp + 'NULL AS ErrorFlag'
					ELSE
						BEGIN
							IF @varFieldName = 'ActionFlag'
								SET @varComp = @varComp + '''T'' AS ActionFlag'
							ELSE
								SET @varComp = @varComp + 'B.[' + @varFieldName + ']'
						END
					END
				FETCH NEXT FROM FieldNameCursor INTO @varFieldName
			END

		CLOSE FieldNameCursor

		DEALLOCATE FieldNameCursor

		IF @varComp <> ''
		BEGIN
			SET @varSQL = @varSQL + @varComp + '
			FROM 	' + @varTableName + ' A 
					INNER JOIN ' + @varArchiveTableName + ' B 
						ON A.mapJobsID = B.mapJobsID
						AND A.MapperID = B.MapperID ' +
						ISNULL(@vcAdditionalClause, '') + '
			WHERE 	A.mapJobsID = ' + CAST(@mapJobsID as varchar) + '
			AND		A.ActionFlag = ''C'''

			--Print @varSQL
			EXEC (@varSQL)

		END
	END


END




go
dba.stagetodbo
go
