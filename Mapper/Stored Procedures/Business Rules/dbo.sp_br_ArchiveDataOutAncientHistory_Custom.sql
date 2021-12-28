   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_ArchiveDataOutAncientHistory_Custom]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_ArchiveDataOutAncientHistory_Custom]
GO



CREATE PROCEDURE [dbo].[sp_br_ArchiveDataOutAncientHistory_Custom]
					(
								@intEmployersID 					int, 
								@intJobsID 							int,
								@intTestMode 						int,
								@varTableName						varchar(255),
								@varArchiveTableName				varchar(255),
								@varArchiveHistoryTableName			varchar(255),
								@varArchiveAncientHistoryTableName	varchar(255),
								@intLogHistory						int = 1,
								@intLogErrorsToArchive				int = 0,
								@intPrintSQLOnly 					int = 0
					)

AS


/******************************************************************
Purpose :	This Proc will archive data to specified archive and archive history 
			data tables and ancient history tables

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins			11/15/2007		TD #2654 (BAEDI) and ITG #67960

History:	

Notes:		

Sample:

DECLARE 
	@intEmployersID 				int, 
	@intJobsID 						int,
	@varTableName					varchar(255),
	@varArchiveTableName			varchar(255),
	@varArchiveHistoryTableName		varchar(255),
	@intTestMode 					int,
	@intLogHistory					int,
	@intLogErrorsToArchive			int,
	@intPrintSQLOnly				int

SELECT	@intEmployersID 			= 	xx, 
	@intJobsID 						= 	xxx,
	@varTableName					=	'xxxxx',
	@varArchiveTableName			=	'xxxxx',
	@varArchiveHistoryTableName		=	'xxxxx',
	@intTestMode 					= 	0,
	@intLogHistory					= 	1,
	@intLogErrorsToArchive			= 	1,
	@intPrintSQLOnly				=	1

EXEC 	sp_br_ArchiveDataOutAncientHistory_Custom 	@intEmployersID,
													@intJobsID,
													@varTableName,
													@varArchiveTableName,
													@varArchiveHistoryTableName,
													@intLogHistory,
													@intLogErrorsToArchive,
													@intPrintSQLOnly
								
									
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@varSQL					varchar(8000)

DECLARE @intBaseTranCount		int

/*
DECLARE @intEmployersID 			int, 
	@intJobsID 						int,
	@varTableName					varchar(255),
	@varArchiveTableName			varchar(255),
	@varArchiveHistoryTableName		varchar(255),
	@intTestMode 					int,
	@intLogHistory					int,
	@intLogErrorsToArchive			int,
	@intPrintSQLOnly				int

SELECT	@intEmployersID 			= 	xx, 
	@intJobsID 						= 	xxx,
	@varTableName					=	'xxxxx',
	@varArchiveTableName			=	'xxxxx',
	@varArchiveHistoryTableName		=	'xxxxx',
	@intTestMode 					= 	0,
	@intLogHistory					= 	1,
	@intLogErrorsToArchive			= 	1,
	@intPrintSQLOnly				=	1
*/


--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT

IF @intTestMode = 0
	BEGIN

	IF (@intPrintSQLOnly = 1)
		PRINT ('BEGIN TRANSACTION')
	ELSE
		BEGIN
			BEGIN TRANSACTION 
		END	
		
	/**********************************************************************************************	
		Log to History if requested
	********************************************************************************************/
	IF	@intLogHistory = 1
		IF @varArchiveHistoryTableName IS NOT NULL
			BEGIN
				--Insert the New Record into the History Table
				SET	@varSQL = '
				INSERT	INTO ' + @varArchiveHistoryTableName + '

				SELECT	*
				FROM	' + @varTableName + '
				WHERE	mapJobsID = ' + CAST(@intJobsID as varchar) + '
				AND		(
							ActionFlag IS NULL OR
							LEN(ISNULL([ActionFlag], '''')) < 2			
						)
						'

				IF (@intPrintSQLOnly = 1)
					PRINT (@varSql)
				ELSE
					EXEC (@varSql)	

				IF @@ERROR != 0 
					BEGIN
						SET @intError = 4
						GOTO ERRORHANDLER
					END
					
				--Insert the New Record into the Ancient History Table
				SET	@varSQL = '
				INSERT	INTO ' + @varArchiveAncientHistoryTableName + '

				SELECT	*
				FROM	' + @varTableName + '
				WHERE	mapJobsID = ' + CAST(@intJobsID as varchar) + '
				AND		(
							ActionFlag IS NULL OR
							LEN(ISNULL([ActionFlag], '''')) < 2			
						)
						'

				IF (@intPrintSQLOnly = 1)
					PRINT (@varSql)
				ELSE
					EXEC (@varSql)	

				IF @@ERROR != 0 
					BEGIN
						SET @intError = 4
						GOTO ERRORHANDLER
					END					
			END
		
	--Delete all Records from the Archive Table
	SET	@varSQL = '
	DELETE	ADO
	FROM	' + @varArchiveTableName + ' ADO'
	

	IF (@intPrintSQLOnly = 1)
		PRINT (@varSql)
	ELSE
		EXEC (@varSql)	


	IF @@ERROR != 0 
		BEGIN
			SET @intError = 6
			GOTO ERRORHANDLER
		END

	--Delete the Old Record from the Archive History Table
	SET	@varSQL = '
	DELETE	ADO
	FROM	' + @varArchiveTableName + ' ADO
	WHERE	mapJobsID = ' + CAST(@intJobsID as varchar)

	IF (@intPrintSQLOnly = 1)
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
		END
	ELSE
		BEGIN
			SET	@varSQL = '
			INSERT	INTO ' + @varArchiveTableName + '

			SELECT	*
			FROM	' + @varTableName + '
			WHERE	mapJobsID = ' + CAST(@intJobsID as varchar) + '
			AND		ErrorFlag IS NULL
			AND		(
						ActionFlag IS NULL OR
						LEN(ISNULL([ActionFlag], '''')) < 2			
					)
					'
		END

	If (@intPrintSQLOnly = 1)
		PRINT (@varSql)
	ELSE
		EXEC (@varSql)	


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
		
END -- IF Testmode = 0



RETURN


ERRORHANDLER:
	/**********************************************************************************************	
	--		ROLL BACK the Transaction
	**********************************************************************************************/
	IF @@TRANCOUNT > @intBaseTranCount
		ROLLBACK TRANSACTION
		
	CLOSE FileFormatsCursor
	DEALLOCATE FileFormatsCursor

	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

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

GO

