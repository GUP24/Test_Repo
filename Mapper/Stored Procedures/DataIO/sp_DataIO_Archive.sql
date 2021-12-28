CREATE PROCEDURE [dbo].[sp_DataIO_Archive]
						(
							@intClientID 				int,
							@intJobID 					int,
							@intSystemID				int,
							@intDirectionFlag			int,
							@intPrintSQLOnly 			int = 0
						)

AS


/******************************************************************
Purpose :	This procedure will archive all DataIO tables
				(including Client, Member, and 834 tables)

Inputs  :   mapClientID
			mapJobID
			mapSystemID
			mapDirectionFlag
		
Returns :   None

Authors	:	Bobby Viall			11/02/2010

History	:	Jeremy Gannaway		11/08/2010
			-Added TCS Tables
			Gaye Finn			11/09/2010
			-Added DataIOGeneric Table
			Gaye Finn			11/16/2010
			-Modified Table Aliases to limit number of characters and exclude termed changed records from list
			Gaye Finn           12/01/2010
			-Added distinct claus
Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(2000)
DECLARE	@varSPName				varchar(100)

DECLARE @varLogMsg				varchar(500)
DECLARE	@vcRegValue				varchar(255)
DECLARE	@intJobRunLogID			int

DECLARE	@intTestMode			int
--DECLARE	@intMapFileFormatsID	int

DECLARE	@varTableId				int
DECLARE	@varTableName			varchar(100)
DECLARE	@varArchiveTableName	varchar(100)
DECLARE	@varHistoryTableName	varchar(100)
DECLARE	@varTermedChangedFlag	char(5)
DECLARE @recordCount			int
DECLARE	@recordPosition			int
DECLARE @recordColumnCount		int
DECLARE	@recordColumnPosition	int
DECLARE	@recordIDCount			int
DECLARE	@recordIDPosition		int
DECLARE	@varIDField				varchar(100)
DECLARE	@varField				varchar(100)
DECLARE	@intxType				int
DECLARE	@intIDxType				int
DECLARE	@varSQLInsUpd			varchar(4000)
DECLARE	@varSQLSelect			varchar(4000)
DECLARE	@varSQLFrom				varchar(4000)
DECLARE	@varSQLWhere			varchar(8000)
DECLARE	@varSQL					varchar(8000)


SET		@varSPName = 'sp_DataIO_Archive'

SET		@varLogMsg = 'Beginning sp_DataIO_Archive'
EXEC	sp_dp_LogDataProcessorState			@intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

SET		@varLogMsg = 'Get CurrentJobRunLogID'

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

SET		@varLogMsg = 'Get TestMode flag'

SELECT	@intTestMode	= TestMode
FROM	mapJobsPrefs 
WHERE	mapJobsID		= @intJobID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


IF @intTestMode = 0
	BEGIN
		-- Loop through all the tables that have fields to be tracked
		SET @varLogMsg = 'Temp table: all DataIO tables'
		
		CREATE TABLE #tmpTables (recordPosition int identity(1,1), TableId INT, TableName varchar(100), ArchiveTableName varchar(100), HistoryTableName varchar(100),TermedChangedFlag char(5))
		
		INSERT INTO #tmpTables (TableId,TableName, ArchiveTableName, HistoryTableName,TermedChangedFlag)
			SELECT DISTINCT
				mt.mapTablesId,mt.TableName,mt.ArchiveTableName,mt.HistoryTableName ,mjtc.TermedChangedFlag
			FROM 
				mapTables mt
			LEFT JOIN 
				mapJobsTrackChanges mjtc 
			ON
				mt.mapTablesId = mjtc.mapTablesID AND mjtc.mapJobsId=@intJobID
			WHERE 
				TableName LIKE 'DATAIO834%'
			ORDER BY 
				TableName

		SELECT	@recordCount = count(*), @recordPosition = 1 FROM #tmpTables	

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 1
				GOTO ERRORHANDLER
			END
			
		WHILE (@recordPosition <= @recordCount)
			BEGIN
				--	Get TableNames, ArchiveTableNames, and HistoryTableNames
				SET @varLogMsg = 'Get TableId,TableName, ArchiveTableName, HistoryTableName, and TermedChangedFlag'
				
				SELECT 	@varTableId				= TableId,
						@varTableName			= TableName, 
						@varArchiveTableName	= ArchiveTableName,
						@varHistoryTableName	= HistoryTableName,
						@varTermedChangedFlag	= TermedChangedFlag
				FROM 	#tmpTables
				WHERE 	recordPosition			= @recordPosition

				IF @varArchiveTableName IS NOT NULL
					BEGIN
						CREATE TABLE #tmpColumns (recordPosition int identity(1,1), Name varchar(100), xType int)
						CREATE TABLE #tmpIDFields (recordIDPosition int identity(1,1), IDField varchar(100), IDxType int)

						IF @varTableName = 'DataIOClientBenefitClass'				INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'mapClientID',56	UNION ALL SELECT 'BenefitClassID',167
						IF @varTableName = 'DataIOClientBenefitPlan'				INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'mapClientID',56	UNION ALL SELECT 'PlanID',167
						IF @varTableName = 'DataIOClientDepartment'					INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'mapClientID',56	UNION ALL SELECT 'DepartmentID',167
						IF @varTableName = 'DataIOClientDivision'					INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'mapClientID',56	UNION ALL SELECT 'DivisionID',167
						IF @varTableName = 'DataIOClientLocation'					INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'mapClientID',56	UNION ALL SELECT 'LocationID',167

						IF @varTableName = 'DataIOBeneficiaryPercentage'			INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'MemberID',167	UNION ALL SELECT 'ProductCode',167
						IF @varTableName = 'DataIOCoordinationOfBenefit'			INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'MemberID',167	UNION ALL SELECT 'COB_ID',56
						IF @varTableName = 'DataIOCoordinationOfBenefitAssignment'	INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'MemberID',167	UNION ALL SELECT 'COB_ID',56
						IF @varTableName = 'DataIOInfoField'						INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'MemberID',167	UNION ALL SELECT 'InfoFieldName',167
						IF @varTableName = 'DataIOMember'							INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'MemberID',167
						IF @varTableName = 'DataIOMemberAdditionalInfo'				INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'MemberID',167
						IF @varTableName = 'DataIOMemberCoverage'					INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'MemberID',167	UNION ALL SELECT 'BenefitID',167
						IF @varTableName = 'DataIOOrgField'							INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'MemberID',167	UNION ALL SELECT 'OrgFieldName',167
						IF @varTableName = 'DataIOParentDMTableID'					INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'MemberID',167
						IF @varTableName = 'DataIOPremiumPayment'					INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'MemberID',167	UNION ALL SELECT 'ProductCode',167
						IF @varTableName = 'DataIOSalary'							INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'MemberID',167	UNION ALL SELECT 'SalaryName',167
						IF @varTableName = 'DataIOSalaryIllustration'				INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'MemberID',167
						
						IF @varTableName LIKE 'DataIO834%'	INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'MemberID',167	UNION ALL SELECT 'mapDMTableID',56	UNION ALL SELECT 'mapSegmentID',56	UNION ALL SELECT 'ProductBAFFCode',167	UNION ALL SELECT 'AdditionalInformation',167
						
						IF @varTableName = 'DataIOTCSDemo'							INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'EmployeeID',167
						IF @varTableName = 'DataIOTCSCoverage'						INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'EmployeeID',167	UNION ALL SELECT 'Policy',167
						IF @varTableName = 'DataIOTCSDeduction'						INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'EmployeeID',167
						IF @varTableName = 'DataIOTCSFMLA1'							INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'EmployeeID',167
						IF @varTableName = 'DataIOTCSFMLA2'							INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'EmployeeID',167
						
						IF @varTableName = 'DataIOGeneric'							INSERT INTO #tmpIDFields (IDField, IDxType) SELECT 'KeyField1',167 UNION ALL SELECT 'KeyField2',167 UNION ALL SELECT 'KeyField3',167
						-- Get field names and their datatypes for the current table
						INSERT INTO #tmpColumns (Name, xType)
							SELECT	c.Name, c.system_type_id
							FROM	sys.columns c
							INNER JOIN sys.objects o
								ON	c.object_ID	= o.object_ID
							WHERE	o.type	= 'U'
								AND	o.Name	= @varTableName
								AND	c.Name	NOT IN ('mapRecordID', 'mapDataChangeDate', 'mapJobID', 'mapJobRunLogID', 'mapDirectionFlag', 'mapSystemID', 
													'mapClientID', 'mapErrorCode', 'RecordID', 'ParentRecordID', 'ISARecordID', 'GSRecordID', 'STRecordID')

						IF @@ERROR != 0 
							BEGIN
								SET @intError = 1
								GOTO ERRORHANDLER
							END
						
						/*********************************************************************
							Update archive data that is obsolete
						*********************************************************************/
						SET		@varLogMsg = 'Update archive data that is obsolete'

						SELECT	@recordColumnCount	= count(*), @recordColumnPosition	= 1 FROM #tmpColumns
						SELECT	@recordIDCount		= count(*), @recordIDPosition		= 1 FROM #tmpIDFields

						-- Begin creating the INSERT/UPDATE statement
						SET	@varSQLInsUpd	= '	UPDATE	A
												SET		A.mapArchiveEndDate	= GetDate()	'

						-- Begin creating the FROM and JOIN clauses
						SET	@varSQLFrom		= '	
												FROM	' + @varArchiveTableName + ' A
												LEFT JOIN ' + @varTableName + ' C
													ON	A.mapJobID			= C.mapJobID
													AND	A.mapDirectionFlag	= C.mapDirectionFlag
													AND	A.mapClientID		= C.mapClientID	'
													
						-- Create the remaining JOIN criteria based on the appropriate fields
						WHILE (@recordIDPosition <= @recordIDCount)
							BEGIN
								SELECT	@varIDField			= IDField,
										@intIDxType			= IDxType 
								FROM	#tmpIDFields
								WHERE	recordIDPosition	= @recordIDPosition	
								
								--SET		@varSQLFrom			= @varSQLFrom + ' 
								--							AND	A.[' + @varIDField + ']		= C.[' + @varIDField + ']	'
								
								IF		@intIDxType		= 106
									SET		@varSQLFrom	= @varSQLFrom + ' AND IsNull(A.[' + @varIDField + '],0) = IsNull(C.[' + @varIDField + '],0) '
								ELSE
									SET		@varSQLFrom	= @varSQLFrom + ' AND IsNull(A.[' + @varIDField + '],'''') = IsNull(C.[' + @varIDField + '],'''') '
								
								SET		@recordIDPosition	= @recordIDPosition + 1
							END
							
						-- Begin creating the WHERE clause		
						SET	@varSQLWhere	= '	
												WHERE	A.mapJobID			= ' + CAST(@intJobID as varchar) + '
													AND	A.mapDirectionFlag	= ' + CAST(@intDirectionFlag as varchar) + '
													AND	A.mapArchiveEndDate	IS NULL
													AND	C.mapClientID		IS NULL '

						SET	@varSQL	= @varSQLInsUpd + @varSQLFrom + @varSQLWhere

						IF (@intPrintSQLOnly = 1)
							PRINT @varSQL
						ELSE
							EXEC (@varSQL)

						IF @@ERROR != 0 
							BEGIN
								SET @intError = 1
								GOTO ERRORHANDLER
							END

						EXEC	sp_dp_LogDataProcessorState		@intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


						/*********************************************************************
							Archive data that has changed since last archived
						*********************************************************************/
						SET		@varLogMsg = 'Archive data that has changed since last archived'

						SELECT	@recordColumnCount	= count(*), @recordColumnPosition	= 1 FROM #tmpColumns
						SELECT	@recordIDCount		= count(*), @recordIDPosition		= 1 FROM #tmpIDFields

						-- Begin creating the INSERT/UPDATE statement
						SET	@varSQLInsUpd	= '	INSERT INTO ' + @varArchiveTableName +
											'	(mapArchiveBeginDate, mapArchiveEndDate, mapJobID, mapJobRunLogID, mapDirectionFlag, mapSystemID, mapClientID, mapErrorCode	'

						-- Begin creating the SELECT statement
						SET	@varSQLSelect	= '	
												SELECT	GetDate(), ''1/1/1900'', C.mapJobID, C.mapJobRunLogID, C.mapDirectionFlag, C.mapSystemID, C.mapClientID, C.mapErrorCode	'

						-- Begin creating the FROM and JOIN clauses
						SET	@varSQLFrom		= '	
												FROM	' + @varTableName + ' C
												INNER JOIN ' + @varArchiveTableName + ' A
													ON	C.mapJobID			= A.mapJobID
													AND	C.mapDirectionFlag	= A.mapDirectionFlag
													AND	C.mapClientID		= A.mapClientID
													AND	A.mapArchiveEndDate	IS NULL	'
													
						-- Create the remaining JOIN criteria based on the appropriate fields
						SET		@varLogMsg = 'Create the remaining JOIN criteria based on the appropriate fields for ' + @varTableName
						
						WHILE (@recordIDPosition <= @recordIDCount)
							BEGIN
								SELECT	@varIDField			= IDField,
										@intIDxType			= IDxType
								FROM	#tmpIDFields
								WHERE	recordIDPosition	= @recordIDPosition	
								
								--SET		@varSQLFrom			= @varSQLFrom + ' 
								--							AND	C.[' + @varIDField + ']		= A.[' + @varIDField + ']	'
								
								IF		@intIDxType		= 106
									SET		@varSQLFrom	= @varSQLFrom + ' AND IsNull(C.[' + @varIDField + '],0) = IsNull(A.[' + @varIDField + '],0) '
								ELSE
									SET		@varSQLFrom	= @varSQLFrom + ' AND IsNull(C.[' + @varIDField + '],'''') = IsNull(A.[' + @varIDField + '],'''') '
								
								SET		@recordIDPosition	= @recordIDPosition + 1
							END

						IF @@ERROR != 0 
							BEGIN
								SET @intError = 1
								GOTO ERRORHANDLER
							END

						-- Begin creating the WHERE clause		
						SET	@varSQLWhere	= '	WHERE C.mapJobID= ' + CAST(@intJobID as varchar) + ' AND C.mapDirectionFlag= ' + CAST(@intDirectionFlag as varchar) + ' AND	(IsNull(C.mapErrorCode,'''') != IsNull(A.mapErrorCode,'''') '

						-- Finish creating the entire SQL statement
						SET		@varLogMsg = 'Finish creating the entire SQL statement for ' + @varTableName
						
						WHILE (@recordColumnPosition <= @recordColumnCount)
							BEGIN
								SELECT	@varField		= Name,
										@intxType		= xType 
								FROM	#tmpColumns
								WHERE	recordPosition	= @recordColumnPosition
								
								SET		@varSQLInsUpd	= @varSQLInsUpd + ' , [' + @varField + ']'
								SET		@varSQLSelect	= @varSQLSelect + ' , C.[' + @varField + ']'
								
								IF		@intxType		= 106
									SET		@varSQLWhere	= @varSQLWhere + ' OR IsNull(C.[' + @varField + '],0) != IsNull(A.[' + @varField + '],0) '
								ELSE
									SET		@varSQLWhere	= @varSQLWhere + ' OR IsNull(C.[' + @varField + '],'''') != IsNull(A.[' + @varField + '],'''') '

								SET		@recordColumnPosition = @recordColumnPosition + 1
							END

						IF @@ERROR != 0 
							BEGIN
								SET @intError = 1
								GOTO ERRORHANDLER
							END

						SET	@varSQLInsUpd	= @varSQLInsUpd + ' ) '
						SET	@varSQLWhere	= @varSQLWhere + ' ) '

						--Do not include Termed Changed records 
						IF (@varTermedChangedFlag) IS NOT NULL SET	@varSQLWhere= @varSQLWhere + ' AND C.mapActionCode <> ''' + RTRIM(@varTermedChangedFlag) + ''''

						SET	@varSQL	= @varSQLInsUpd + @varSQLSelect + @varSQLFrom + @varSQLWhere

						IF (@intPrintSQLOnly = 1)
							PRINT @varSQLInsUpd + @varSQLSelect + @varSQLFrom + @varSQLWhere
						ELSE
							EXEC (@varSQLInsUpd + @varSQLSelect + @varSQLFrom + @varSQLWhere)

						IF @@ERROR != 0 
							BEGIN
								SET @intError = 1
								GOTO ERRORHANDLER
							END

						EXEC	sp_dp_LogDataProcessorState		@intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


						/*********************************************************************
							Update archive data that is being replaced
						*********************************************************************/
						SET		@varLogMsg = 'Update archive data that is being replaced'

						SELECT	@recordColumnCount	= count(*), @recordColumnPosition	= 1 FROM #tmpColumns
						SELECT	@recordIDCount		= count(*), @recordIDPosition		= 1 FROM #tmpIDFields

						-- Begin creating the INSERT/UPDATE statement
						SET	@varSQLInsUpd	= '	UPDATE	O
												SET		O.mapArchiveEndDate	= GetDate()	'

						-- Begin creating the FROM and JOIN clauses
						SET	@varSQLFrom		= '	
												FROM	' + @varArchiveTableName + ' O
												INNER JOIN ' + @varArchiveTableName + ' N
													ON	N.mapJobID			= O.mapJobID
													AND	N.mapDirectionFlag	= O.mapDirectionFlag
													AND	N.mapClientID		= O.mapClientID
													AND	N.mapArchiveEndDate	= ''1/1/1900''	'
													
						-- Create the remaining JOIN criteria based on the appropriate fields
						WHILE (@recordIDPosition <= @recordIDCount)
							BEGIN
								SELECT	@varIDField			= IDField,
										@intIDxType			= IDxType 
								FROM	#tmpIDFields
								WHERE	recordIDPosition	= @recordIDPosition	
								
								--SET		@varSQLFrom			= @varSQLFrom + ' 
								--							AND	N.[' + @varIDField + ']		= O.[' + @varIDField + ']	'
								
								IF		@intIDxType		= 106
									SET		@varSQLFrom	= @varSQLFrom + ' AND IsNull(N.[' + @varIDField + '],0) = IsNull(O.[' + @varIDField + '],0) '
								ELSE
									SET		@varSQLFrom	= @varSQLFrom + ' AND IsNull(N.[' + @varIDField + '],'''') = IsNull(O.[' + @varIDField + '],'''') '
								
								SET		@recordIDPosition	= @recordIDPosition + 1
							END
							
						-- Begin creating the WHERE clause		
						SET	@varSQLWhere	= '	
												WHERE	O.mapJobID			= ' + CAST(@intJobID as varchar) + '
													AND	O.mapDirectionFlag	= ' + CAST(@intDirectionFlag as varchar) + '
													AND	O.mapArchiveEndDate	IS NULL	'

						SET	@varSQL	= @varSQLInsUpd + @varSQLFrom + @varSQLWhere
						
						IF (@intPrintSQLOnly = 1)
							PRINT @varSQL
						ELSE
							EXEC (@varSQL)

						IF @@ERROR != 0 
							BEGIN
								SET @intError = 1
								GOTO ERRORHANDLER
							END

						EXEC	sp_dp_LogDataProcessorState		@intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


						/*********************************************************************
							Clear [mapArchiveEndDate]	= 1/1/1900
						*********************************************************************/
						SET		@varLogMsg = 'Clear [mapArchiveEndDate]	= 1/1/1900'

						SET	@varSQL	= '	UPDATE	N
										SET		N.mapArchiveEndDate	= NULL
										FROM	' + @varArchiveTableName + ' N
										WHERE	N.mapJobID			= ' + CAST(@intJobID as varchar) + '
											AND	N.mapDirectionFlag	= ' + CAST(@intDirectionFlag as varchar) + '
											AND	N.mapArchiveEndDate	= ''1/1/1900''	'

						IF (@intPrintSQLOnly = 1)
							PRINT @varSQL
						ELSE
							EXEC (@varSQL)

						IF @@ERROR != 0 
							BEGIN
								SET @intError = 1
								GOTO ERRORHANDLER
							END
						
						EXEC	sp_dp_LogDataProcessorState		@intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


						/*********************************************************************
							Archive data that has not yet been archived (ex.: new data)
						*********************************************************************/
						--SET		@varLogMsg = 'Archive data that has not yet been archived'

						SELECT	@recordColumnCount	= count(*), @recordColumnPosition	= 1 FROM #tmpColumns
						SELECT	@recordIDCount		= count(*), @recordIDPosition		= 1 FROM #tmpIDFields

						-- Begin creating the INSERT/UPDATE statement
						SET	@varSQLInsUpd	= '	INSERT INTO ' + @varArchiveTableName +
											'	(mapArchiveBeginDate, mapArchiveEndDate, mapJobID, mapJobRunLogID, mapDirectionFlag, mapSystemID, mapClientID, mapErrorCode	'

						-- Begin creating the SELECT statement
						SET	@varSQLSelect	= '	
												SELECT	GetDate(), NULL, C.mapJobID, C.mapJobRunLogID, C.mapDirectionFlag, C.mapSystemID, C.mapClientID, C.mapErrorCode	'

						-- Begin creating the FROM and JOIN clauses
						SET	@varSQLFrom		= '	
												FROM	' + @varTableName + ' C
												LEFT JOIN ' + @varArchiveTableName + ' A
													ON	C.mapJobID			= A.mapJobID
													AND	C.mapDirectionFlag	= A.mapDirectionFlag
													AND	C.mapClientID		= A.mapClientID
													AND	A.mapArchiveEndDate	IS NULL	'
													
						-- Create the remaining JOIN criteria based on the appropriate fields
						WHILE (@recordIDPosition <= @recordIDCount)
							BEGIN
								SELECT	@varIDField			= IDField,
										@intIDxType			= IDxType 
								FROM	#tmpIDFields
								WHERE	recordIDPosition	= @recordIDPosition	
								
								--SET		@varSQLFrom			= @varSQLFrom + ' 
								--							AND	C.[' + @varIDField + ']		= A.[' + @varIDField + ']	'
								
								IF		@intIDxType		= 106
									SET		@varSQLFrom	= @varSQLFrom + ' AND IsNull(C.[' + @varIDField + '],0) = IsNull(A.[' + @varIDField + '],0) '
								ELSE
									SET		@varSQLFrom	= @varSQLFrom + ' AND IsNull(C.[' + @varIDField + '],'''') = IsNull(A.[' + @varIDField + '],'''') '
								
								SET		@recordIDPosition	= @recordIDPosition + 1
							END
							
						-- Begin creating the WHERE clause		
						SET	@varSQLWhere	= '	
												WHERE	C.mapJobID				= ' + CAST(@intJobID as varchar) + '
													AND	C.mapDirectionFlag		= ' + CAST(@intDirectionFlag as varchar) + '
													AND	A.mapSystemID		IS NULL	'

						-- Finish creating the entire SQL statement
						WHILE (@recordColumnPosition <= @recordColumnCount)
							BEGIN
								SELECT	@varField		= Name,
										@intxType		= xType 
								FROM	#tmpColumns
								WHERE	recordPosition	= @recordColumnPosition
								
								SET		@varSQLInsUpd	= @varSQLInsUpd + ' , [' + @varField + ']'
								SET		@varSQLSelect	= @varSQLSelect + ' , C.[' + @varField + ']'

								SET		@recordColumnPosition = @recordColumnPosition + 1
							END

						SET	@varSQLInsUpd	= @varSQLInsUpd + ' ) '

						SET	@varSQL	= @varSQLInsUpd + @varSQLSelect + @varSQLFrom + @varSQLWhere

						IF (@intPrintSQLOnly = 1)
							PRINT @varSQL
						ELSE
							EXEC (@varSQL)

						IF @@ERROR != 0 
							BEGIN
								SET @intError = 1
								GOTO ERRORHANDLER
							END

						EXEC	sp_dp_LogDataProcessorState		@intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
						

						DROP TABLE #tmpColumns
						DROP TABLE #tmpIDFields
					END

				SET		@recordPosition	= @recordPosition + 1

			END

		SET		@varLogMsg = 'sp_DataIO_Archive completed'
		EXEC	sp_dp_LogDataProcessorState			@intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
	END
ELSE
	BEGIN
		SET		@varLogMsg = 'Skip archive due to TestMode'
		EXEC	sp_dp_LogDataProcessorState			@intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
	END


RETURN



ERRORHANDLER:
	--Get the SP name
	SELECT	@varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN





go
dba.stagetodbo
go
