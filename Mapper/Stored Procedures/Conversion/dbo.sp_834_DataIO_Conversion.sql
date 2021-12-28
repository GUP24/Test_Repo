create procedure stage.sp_834_DataIO_Conversion
						(	
							@intJobID			int,
							@intPrintSQLOnly	int = 0
						)
				  	
/******************************************************************
Purpose :   This will procedure will perform the following conversions on the data
				1.  Insert Constants
				2.  Convert one value to another
				3.  Convert one value to another based on other criteria
		
Inputs  :   JobID
		
Returns :   None

Authors	:	Bobby Viall			10/21/2010

History	:	

Notes	:

*******************************************************************/

AS

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @ColumnName 		varchar(255)
DECLARE	@CodeValue 			varchar(255)
DECLARE	@DecodeValue 		varchar(255)
DECLARE	@AdditionalClause 	varchar(500)
DECLARE @SQLStr				varchar(8000)
DECLARE @CurColumn			varchar(255)
DECLARE @intFlag			int

DECLARE	@intSegmentID		int
DECLARE	@varTableName		varchar(500)

DECLARE @varStoredProc	varchar(200)
DECLARE @varLogMsg		varchar(500)


/*** Build the Temp Table ***/
SET @varLogMsg = 'Build the Temp Table'

CREATE TABLE #tmp834Conv
	(
	[map834ConversionID]	int,
	[mapJobsID]				int,
	[mapSegmentID]			int,
	[OverrideDefault]		tinyint,
	[TableName]				varchar(50),
	[ColumnName]			varchar(50),
	[MethodType]			int,
	[CodeValue]				varchar(50),
	[DecodeValue]			varchar(50),
	[AdditionalClause]		varchar(2000),
	)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET @varLogMsg = 'Cursor: List of SegmentIDs and TableNames'

DECLARE	main_cursor CURSOR FAST_FORWARD FOR
	SELECT	DISTINCT mapSegmentID, 	TableName
	FROM	map834Conversion
	WHERE	mapJobsID	IN (-2, @intJobID)

OPEN	main_cursor

FETCH NEXT FROM main_cursor INTO @intSegmentID, @varTableName

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

WHILE (@@fetch_status <> -1)
	BEGIN
		IF (@@FETCH_STATUS <> -2)
			BEGIN
				/*** Fill the temp table with the default conversions for this segment ***/
				SET @varLogMsg = 'Fill the temp table with the default conversions for this segment'
				
				DELETE	
				FROM	#tmp834Conv

				INSERT 	INTO #tmp834Conv
				SELECT	*
				FROM 	map834Conversion
				WHERE	TableName		=	@varTableName
					AND	mapJobsID		= 	-2
					AND	mapSegmentID	= 	@intSegmentID

				IF @@ERROR != 0 
					BEGIN
						SET @intError = 1
						GOTO ERRORHANDLER
					END
				

				/*** Delete the items in the segment that match all where OverrideDefault = 1 ***/
				SET @varLogMsg = 'Delete the items in the segment that match all where OverrideDefault = 1'
				
				DELETE	T
				FROM	#tmp834Conv T
				INNER JOIN map834Conversion C
					ON T.mapSegmentID			= C.mapSegmentID
					AND	T.TableName				= C.TableName
					AND	T.ColumnName			= C.ColumnName
					AND	ISNULL(T.CodeValue,'')	= ISNULL(C.CodeValue,'')
				WHERE	T.mapJobsID				= -2
					AND	C.mapJobsID				= @intJobID
					AND	C.OverrideDefault		= 1

				IF @@ERROR != 0 
					BEGIN
						SET @intError = 1
						GOTO ERRORHANDLER
					END
				

				/*** Delete the items in the segment that match TableColumn where OverrideDefault = 2 ***/
				SET @varLogMsg = 'Delete the items in the segment that match TableColumn where OverrideDefault = 2'
				
				DELETE	T
				FROM	#tmp834Conv T
				INNER JOIN map834Conversion C
					ON	T.mapSegmentID		= C.mapSegmentID
					AND	T.TableName			= C.TableName
					AND	T.ColumnName		= C.ColumnName
				WHERE	T.mapJobsID			= -2
					AND	C.mapJobsID			= @intJobID
					AND	C.OverrideDefault	= 2

				IF @@ERROR != 0 
					BEGIN
						SET @intError = 1
						GOTO ERRORHANDLER
					END
				

				/*** Insert the job-specific values into temp table ***/
				SET @varLogMsg = 'Insert the job-specific values into temp table'
				
				INSERT INTO #tmp834Conv
				SELECT	*
				FROM 	map834Conversion
				WHERE	TableName		= @varTableName
					AND mapJobsID		= @intJobID
					AND	mapSegmentID	= @intSegmentID

				IF @@ERROR != 0 
					BEGIN
						SET @intError = 1
						GOTO ERRORHANDLER
					END
				

				/*********************************************
					Table #tmp834Conv Built
				*********************************************/
				SET @varLogMsg = 'Cursor: List of updates based on Constant'
				
				DECLARE business_rule_cursor1 CURSOR FAST_FORWARD FOR 	-- Constants update
					SELECT 	ltrim(rtrim(ColumnName)),
							ltrim(rtrim(CodeValue)),
							ltrim(rtrim(DecodeValue))
					FROM 	#tmp834Conv
					WHERE	TableName		= @varTableName
						AND	MethodType		= 0		
						AND	mapJobsID		IN (-2, @intJobID)
						AND	mapSegmentID	= @intSegmentID

				IF @@ERROR != 0 
					BEGIN
						SET @intError = 1
						GOTO ERRORHANDLER
					END


				SET @varLogMsg = 'Cursor: List of updates based on CodeValue'
				
				DECLARE business_rule_cursor2 CURSOR FAST_FORWARD FOR 	-- Code value update
					SELECT 	ltrim(rtrim(ColumnName)),
							ltrim(rtrim(CodeValue)),
							ltrim(rtrim(DecodeValue))
					FROM 	#tmp834Conv
					WHERE 	TableName		= @varTableName
						AND	MethodType		= 1
						AND	mapJobsID		IN (-2, @intJobID)
						AND	mapSegmentID	= @intSegmentID
					ORDER BY ColumnName

				IF @@ERROR != 0 
					BEGIN
						SET @intError = 1
						GOTO ERRORHANDLER
					END


				SET @varLogMsg = 'Cursor: List of updates based on Additional Clause'
				
				DECLARE business_rule_cursor3 CURSOR FAST_FORWARD FOR 	--Additional Clause update
					SELECT 	ltrim(rtrim(ColumnName)),
							ltrim(rtrim(CodeValue)),
							ltrim(rtrim(DecodeValue)),
							ltrim(rtrim(AdditionalClause))
					FROM 	#tmp834Conv
					WHERE 	TableName		= @varTableName
						AND	MethodType		= 2		
						AND	mapJobsID		IN (-2, @intJobID)
						AND	mapSegmentID	= @intSegmentID

				IF @@ERROR != 0 
					BEGIN
						SET @intError = 1
						GOTO ERRORHANDLER
					END
					

				OPEN business_rule_cursor1
					SET @varLogMsg = 'UPDATE: based on Additional Clause'
					
					FETCH NEXT FROM business_rule_cursor1 INTO  @ColumnName, @CodeValue, @DecodeValue

					SELECT	@SQLStr = 'UPDATE ' + @varTableName + ' SET ' 
					SET		@intFlag = 0

					WHILE @@FETCH_STATUS = 0
						BEGIN 
							SET @intFlag = 1

							SELECT @SQLStr = @SQLStr + '[' + @ColumnName + '] = '''  + ISNULL(@DecodeValue,'') + ''''

							FETCH NEXT FROM business_rule_cursor1 INTO  @ColumnName, @CodeValue, @DecodeValue

							IF @@FETCH_STATUS = 0 
								BEGIN
									SELECT @SQLStr = @SQLStr + ' , '
								END
						END


					IF @intFlag = 1
						BEGIN
							SET @SQLStr = @SQLStr + ' WHERE mapSegmentID	= ' + CAST(@intSegmentID as varchar) + 
													'	AND mapJobID		= ' + CAST(@intJobID as varchar)
							
							SET @varLogMsg = 'Execute SQL statement: based on Additional Clause'
					
							IF (@intPrintSQLOnly = 1)
        						BEGIN
									Print @SQLStr
								END
							ELSE
        						BEGIN
    								EXEC (@SQLStr)
								END

							IF @@ERROR != 0 
								BEGIN
									SET @intError = 1
									GOTO ERRORHANDLER
								END
						END

				CLOSE  business_rule_cursor1
				DEALLOCATE business_rule_cursor1

				OPEN business_rule_cursor2
					SET @varLogMsg = 'UPDATE: based on Constant'
					
					FETCH NEXT FROM business_rule_cursor2 INTO  @ColumnName, @CodeValue, @DecodeValue

					SELECT 	@SQLStr = 'UPDATE ' + @varTableName + ' SET ' 
					SET @intFlag = 0

					WHILE @@FETCH_STATUS = 0
						BEGIN 
							SET @intFlag = 1

							SELECT 	@CurColumn = 	@ColumnName
							SELECT 	@SQLStr = @SQLStr + '[' + @ColumnName + '] =	CASE [' + @ColumnName + ']' +
																				'		WHEN ''' + @CodeValue + ''' THEN ''' + ISNULL(@DecodeValue,'') + ''''

							FETCH NEXT FROM business_rule_cursor2 into  @ColumnName, @CodeValue, @DecodeValue

							WHILE @CurColumn = @ColumnName AND @@FETCH_STATUS = 0
							BEGIN
								SELECT 	@SQLStr = @SQLStr +  ' WHEN ''' + @CodeValue + ''' THEN ''' + ISNULL(@DecodeValue,'') + '''' 
												--' WHEN ' + @CodeValue + ' THEN ' + @DecodeValue

								FETCH NEXT FROM business_rule_cursor2 into  @ColumnName, @CodeValue, @DecodeValue
							END

							IF @@FETCH_STATUS = 0 
								BEGIN
									SELECT @SQLStr = @SQLStr + ' ELSE ' + @CurColumn + ' END , '
								END
						END

					SELECT @SQLStr = @SQLStr + ' ELSE ' + @CurColumn + ' END'

					IF @intFlag = 1
						BEGIN
							SET @SQLStr = @SQLStr + ' WHERE mapSegmentID	= ' + CAST(@intSegmentID as varchar) + 
													'	AND mapJobID		= ' + CAST(@intJobID as varchar)

							SET @varLogMsg = 'Execute SQL statement: based on Constant'
					
							IF (@intPrintSQLOnly = 1)
        						BEGIN
									Print @SQLStr
								END
							ELSE
        						BEGIN
    								EXEC (@SQLStr)
								END

							IF @@ERROR != 0 
								BEGIN
									SET @intError = 1
									GOTO ERRORHANDLER
								END
						END

				CLOSE  business_rule_cursor2
				DEALLOCATE business_rule_cursor2

				OPEN business_rule_cursor3
					SET @varLogMsg = 'UPDATE: based on CodeValue'
					
					FETCH NEXT FROM business_rule_cursor3 into  @ColumnName, @CodeValue, @DecodeValue, @AdditionalClause

					WHILE @@FETCH_STATUS = 0
						BEGIN 
							SELECT @SQLStr = '	UPDATE	' + @varTableName +
											'	SET		[' + @ColumnName + ']	= ''' + ISNULL(@DecodeValue,'') + '''  '  + 
											'	WHERE	[' + @ColumnName + ']	= ''' + @CodeValue  + '''  '  + 
													ISNULL(@AdditionalClause,'') + 
											'		AND mapSegmentID			= ' + CAST(@intSegmentID as varchar) + 
											'		AND mapJobID				= ' + CAST(@intJobID as varchar)
									
							SET @varLogMsg = 'Execute SQL statement: based on CodeValue'
					
							IF (@intPrintSQLOnly = 1)
        						BEGIN
									Print @SQLStr
								END
							ELSE
        						BEGIN
    								EXEC (@SQLStr)
								END

							IF @@ERROR != 0 
								BEGIN
									SET @intError = 1
									GOTO ERRORHANDLER
								END

							FETCH NEXT FROM business_rule_cursor3 into  @ColumnName, @CodeValue, @DecodeValue,@AdditionalClause
						END

				CLOSE  business_rule_cursor3
				DEALLOCATE business_rule_cursor3
			END

		FETCH NEXT FROM main_cursor INTO @intSegmentID, @varTableName
	END

CLOSE main_cursor
DEALLOCATE main_cursor

/*** Drop the Temp Table ****/
DROP TABLE #tmp834Conv

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
	
RETURN



ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
