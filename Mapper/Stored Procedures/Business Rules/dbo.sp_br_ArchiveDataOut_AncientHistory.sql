CREATE PROCEDURE stage.sp_br_ArchiveDataOut_AncientHistory
								(
								@intEmployersID 			int, 
								@intJobsID 					int,
								@intTestMode 				int,
								@intLogHistory				int = 1,
								@intLogErrorsToArchive		int = 0,
								@intPrintSQLOnly 			int = 0
								)

AS


/******************************************************************
Purpose :	This Proc will archive data to the Archive, ArchiveHistory 
			and ArchiveAncientHistory tables for a job

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins			TD #2654 (BAEDI) and ITG #67960

History:	

DECLARE @intEmployersID 		int, 
		@intJobsID 				int,
		@intTestMode 			int,
		@intLogHistory			int,
		@intLogErrorsToArchive	int,
		@intPrintSQLOnly		int
	
SELECT	@intEmployersID 		= xx, 
		@intJobsID 				= xxx,
		@intTestMode 			= 0,
		@intLogHistory			= 1,
		@intLogErrorsToArchive	= 1,
		@intPrintSQLOnly		= 1
	
	
EXEC sp_br_ArchiveDataOut_AncientHistory 	@intEmployersID,
											@intJobsID,
											@intTestMode,
											@intLogHistory,
											@intLogErrorsToArchive,
											@intPrintSQLOnly
											

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@varSQL					varchar(8000)
DECLARE	@varTableName			varchar(500)
DECLARE	@varArchiveTableName	varchar(500)
DECLARE	@varArchiveHTableName	varchar(500)
DECLARE	@varArchiveAHTableName	varchar(500)
DECLARE	@intMapFileFormatsID	int

DECLARE @intBaseTranCount		int

DECLARE @intTot as int
DECLARE @intCur as int


/*
DECLARE @intEmployersID 		int, 
		@intJobsID 				int,
		@intTestMode 			int,
		@intLogHistory			int,
		@intLogErrorsToArchive	int,
		@intPrintSQLOnly		int

SELECT	@intEmployersID 		= xx, 
		@intJobsID 				= xxx,
		@intTestMode 			= 0,
		@intLogHistory			= 1,
		@intLogErrorsToArchive	= 1,
		@intPrintSQLOnly		= 1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT

/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/
IF @intTestMode = 0
	BEGIN
	
		CREATE TABLE #A
		(
			RecordID				int Identity(1,1),
			mapFileFormatsID 		int
		)
		
		INSERT INTO #A (mapFileFormatsID)
		SELECT 	mapFileFormatsID
		FROM 	mapJobsFileFormats
		WHERE 	mapJobsID = @intJobsID
		AND 	[Active]=1
			
		SELECT @intTot = COUNT(*)
		FROM #A
		
		SET @intCur = 0
		
		WHILE (@intCur< @intTot)
		BEGIN
		
			SET @intCur = @intCur + 1
			
			SELECT 	@varTableName = TableName, 
					@varArchiveTableName = ArchiveTableName,
					@varArchiveHTableName = HistoryTableName,
					@varArchiveAHTableName = ExternalTableName  --Ancient History Table name
			FROM 	mapTables MT
					INNER JOIN mapFieldFormats MFF
						ON MT.mapTablesID = MFF.mapTablesID
					INNER JOIN #A a  
						ON a.[mapFileFormatsID] = MFF.[mapFileFormatsID]
			WHERE	a.[RecordID] = @intCur						

			
			IF @varArchiveTableName IS NOT NULL
			BEGIN
				/**********************************************************************************************	
				--		Start the Transaction
				**********************************************************************************************/
				If (@intPrintSQLOnly = 1)
					PRINT ('BEGIN TRANSACTION')
				ELSE
					BEGIN
						BEGIN TRANSACTION 
					END	


				/**********************************************************************************************	
				--				Employee Coverage / Terminated Coverage
				**********************************************************************************************/
				IF	@intLogHistory = 1


					IF @varArchiveAHTableName IS NOT NULL
						BEGIN
							--Insert the New Record into the History Table
							SET	@varSQL = '
							INSERT	INTO ' + @varArchiveAHTableName + '

							SELECT	*
							FROM	' + @varTableName + '
							WHERE	mapJobsID = ' + CAST(@intJobsID as varchar) + '
							AND		(
										ActionFlag IS NULL OR
										LEN(ISNULL([ActionFlag], '''')) < 2			
									)
									'

							If (@intPrintSQLOnly = 1)
								PRINT (@varSql)
							ELSE
								EXEC (@varSql)	

							IF @@ERROR != 0 
								BEGIN
									SET @intError = 4
									GOTO ERRORHANDLER
								END
						END

				--Delete all Record from the Archive Table
				SET	@varSQL = '
				DELETE	ADO
				FROM	' + @varArchiveTableName + ' ADO '

				If (@intPrintSQLOnly = 1)
					PRINT (@varSql)
				ELSE
					EXEC (@varSql)	


				IF @@ERROR != 0 
					BEGIN
						SET @intError = 6
						GOTO ERRORHANDLER
					END

				--Delete all Record from the Archive History Table for this job
				SET	@varSQL = '
				DELETE	ADO
				FROM	' + @varArchiveHTableName + ' ADO 
				WHERE	mapJobsID = ' + CAST(@intJobsID as varchar)

				If (@intPrintSQLOnly = 1)
					PRINT (@varSql)
				ELSE
					EXEC (@varSql)	


				IF @@ERROR != 0 
					BEGIN
						SET @intError = 6
						GOTO ERRORHANDLER
					END


				--Insert the Records into the ArchiveTerm'd Table
				IF	@intLogErrorsToArchive = 1
					BEGIN
						IF @varArchiveHTableName IS NOT NULL
							BEGIN
								--Insert the New Record into the History Table
								SET	@varSQL = '
								INSERT	INTO ' + @varArchiveHTableName + '

								SELECT	*
								FROM	' + @varTableName + '
								WHERE	mapJobsID = ' + CAST(@intJobsID as varchar) + '
								AND		(
											ActionFlag IS NULL OR
											LEN(ISNULL([ActionFlag], '''')) < 2			
										)
										'

								If (@intPrintSQLOnly = 1)
									PRINT (@varSql)
								ELSE
									EXEC (@varSql)	

								IF @@ERROR != 0 
									BEGIN
										SET @intError = 4
										GOTO ERRORHANDLER
									END
						END
						

						--Insert the New Record into the Archive Table
						SET	@varSQL = '
						INSERT	INTO ' + @varArchiveTableName + '

						SELECT	*
						FROM	' + @varTableName + '
						WHERE	mapJobsID = ' + CAST(@intJobsID as varchar) + '
						AND		(
									ActionFlag IS NULL OR
									LEN(ISNULL([ActionFlag], '''')) < 2			
								)
								'

						If (@intPrintSQLOnly = 1)
							PRINT (@varSql)
						ELSE
							EXEC (@varSql)	

						IF @@ERROR != 0 
							BEGIN
								SET @intError = 4
								GOTO ERRORHANDLER
							END	
					END

				IF @@ERROR != 0 
					BEGIN
						SET @intError = 8
						GOTO ERRORHANDLER
					END


				/**********************************************************************************************	
				--		Commit the Transaction
				**********************************************************************************************/
				If (@intPrintSQLOnly = 1)
					PRINT ('COMMIT TRANSACTION')
				ELSE
					BEGIN
						COMMIT TRANSACTION 
					END	
			
				END
				
		END --While Loop
		
		DROP TABLE #A
	
	END -- IF TESTMODE == 0
	
	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	/**********************************************************************************************	
	--		ROLL BACK the Transaction
	**********************************************************************************************/
	IF @@TRANCOUNT > @intBaseTranCount
		ROLLBACK TRANSACTION
		
	CLOSE FileFormatsCursor
	DEALLOCATE FileFormatsCursor

	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
