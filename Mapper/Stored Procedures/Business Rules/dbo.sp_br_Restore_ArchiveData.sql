create procedure stage.sp_br_Restore_ArchiveData
								(
								@intJobsID 				int,
								@intmapFileLoadLogID	int
								)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui	09/01/2004

History:	Thuy Bui	09/01/2004	Created

Notes:		

Sample:

DECLARE	@intJobsID				int
DECLARE	@intmapFileLoadLogID	int

EXEC	sp_br_Restore_ArchiveData	@intJobsID, @intmapFileLoadLogID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@varSQL					varchar(8000)
DECLARE	@varTableName			varchar(500)
DECLARE	@varArchiveTableName	varchar(500)
DECLARE	@varArchiveHTableName	varchar(500)
DECLARE	@intMapFileFormatsID	int

DECLARE @intBaseTranCount		int

/*
DECLARE 	@intJobsID 				int,
			@intmapFileLoadLogID	int

SELECT		@intJobsID 				= 45,
			@intmapFileLoadLogID 	= 444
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
BEGIN
	--Loop Through all the Tables that we are supposed to be tracking Changes for.
	DECLARE FileFormatsCursor CURSOR FAST_FORWARD FOR

	SELECT 	[mapFileFormatsID]
	FROM 	mapJobsFileFormats
	WHERE 	[mapJobsID] = @intJobsID
	AND 	[Active] = 1


	OPEN FileFormatsCursor
		FETCH NEXT FROM FileFormatsCursor INTO @intMapFileFormatsID

		WHILE @@FETCH_STATUS = 0
			BEGIN
				--Get the Table Name and the Archive Table Name
				SELECT 	
						DISTINCT
						@varTableName 			= 	TableName, 
						@varArchiveTableName 	= 	ArchiveTableName,
						@varArchiveHTableName 	= 	HistoryTableName
				FROM 	mapTables MT
						INNER JOIN mapFieldFormats MFF 	ON MT.mapTablesID = MFF.mapTablesID
				WHERE 	mapFileFormatsID = @intMapFileFormatsID

				IF @varArchiveTableName IS NOT NULL
					BEGIN
						/**********************************************************************************************	
						--		Start the Transaction
						**********************************************************************************************/
						BEGIN TRANSACTION 

						/**********************************************************************************************	
						--				Employee Coverage / Terminated Coverage
						**********************************************************************************************/
						--	Delete the Old Record from the Table
						SET	@varSQL = '
							DELETE	tn
							FROM	' + @varArchiveTableName + ' AS tn
							WHERE	[mapJobsID] = ' + CAST(@intJobsID as varchar)

						--Print (@varSQL)
						EXEC (@varSQL)

						IF @@ERROR != 0 
							BEGIN
								SET @intError = 1
								GOTO ERRORHANDLER
							END


						--Insert the Archive History Record into the Archive Table
						SET	@varSQL = '
							INSERT	INTO ' + @varArchiveTableName + '

							SELECT	*
							FROM	' + @varArchiveHTableName + '
							WHERE	[mapJobsID] = ' + CAST(@intJobsID as varchar) + '
							AND		[mapFileLoadLogID] = ' + CAST(@intmapFileLoadLogID as varchar)

						--Print (@varSQL)
						EXEC (@varSQL)

						IF @@ERROR != 0 
							BEGIN
								SET @intError = 2
								GOTO ERRORHANDLER
							END

						/**********************************************************************************************	
						--		Commit the Transaction
						**********************************************************************************************/
						COMMIT TRANSACTION
					END

				FETCH NEXT FROM FileFormatsCursor INTO @intMapFileFormatsID
			END

	CLOSE FileFormatsCursor
	DEALLOCATE FileFormatsCursor
END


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
			WHEN 1 THEN 'Error There was a Problem Deleting data!'
			WHEN 2 THEN 'Error There was a Problem Inserting data!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
