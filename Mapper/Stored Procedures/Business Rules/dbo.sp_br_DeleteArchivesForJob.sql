create procedure stage.sp_br_DeleteArchivesForJob
								(
								@intJobsID 					int,
								@intDeleteHistory				int = 0,
								@varAdditionalClause varchar(5000) = '',
								@intPrintSQLOnly int = 0
								)

AS


/******************************************************************
Purpose :	This Proc will delete the archives for a particular job with the option of also deleting the history
		as well as further refining the deletion based on an optional AdditionalClause

Inputs  :   	intJobsID		Mapper JobID
		intDeleteHistroy	Default = 0, do not delete history.  If set to 1, then delete history
		varAdditionalClause	SQL to further refine deletion.  
		intPrintSQLOnly		Set = 1 to have SP print SQL statements without executing them.		
					when = 0 the sp will print SQL statements and execute.
Returns :   	None

Authors	:	Richard W Collins	10/19/04

History:	Richard W Collins	10/19/04	Created

Notes:		

Sample:

exec 	sp_br_DeleteArchivesForJob x,1,' PersonsID = 12345'


*******************************************************************/

/*

DECLARE		@intJobsID		int
DECLARE		@intDeleteHistory	int
DECLARE		@varAdditionalClause varchar(5000)

SET		@intJobsID = x
SET		@intJobsID = 1
SET		@varAdditionalClause = ''


*/


DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@varSQL					varchar(8000)
DECLARE	@varTableName			varchar(500)
DECLARE	@intMapFileFormatsID	int

DECLARE @intBaseTranCount		int


/**********************************************************************************************	
--		Delete the mapError's Table
**********************************************************************************************/
DELETE
FROM	mapErrors
WHERE 	mapJobsID = @intJobsID


--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT

--Loop Through all the Tables that we are supposed to be tracking Changes for.
DECLARE FileFormatsCursor CURSOR FOR

SELECT 	mapFileFormatsID
FROM 	mapJobsFileFormats
WHERE 	mapJobsID = @intJobsID
AND 	[Active]=1


OPEN FileFormatsCursor

	FETCH NEXT FROM FileFormatsCursor INTO @intMapFileFormatsID

	WHILE @@FETCH_STATUS = 0
	BEGIN
		SELECT 		@varTableName = ArchiveTableName
		FROM 		mapTables MT
		INNER JOIN 	mapFieldFormats MFF 	ON MT.mapTablesID = MFF.mapTablesID
		WHERE 		mapFileFormatsID = @intMapFileFormatsID
		AND		ArchiveTableName IS NOT NULL

		SET	@varSQL = 'DELETE FROM ' + @varTableName + ' WHERE  mapJobsID = ' + CAST(@intJobsID as varchar) 
		
		If @varAdditionalClause <> ''
		BEGIN
		  SET	@varSQL = @varSQL + ' AND ' + @varAdditionalClause
		END


		Print	(@varSQL)		
		If(@intPrintSQLOnly = 0)
			EXEC	(@varSQL)


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 2
				GOTO ERRORHANDLER
			END

		IF	@intDeleteHistory = 1
			BEGIN
	
				/****************
					Archive History Table
				****************/
				SELECT 	@varTableName = HistoryTableName
				FROM 	mapTables MT
						INNER JOIN mapFieldFormats MFF 	ON MT.mapTablesID = MFF.mapTablesID
				WHERE 	mapFileFormatsID = @intMapFileFormatsID
				AND		HistoryTableName IS NOT NULL

				SET	@varSQL = 'DELETE FROM ' + @varTableName + ' WHERE mapJobsID = ' + CAST(@intJobsID as varchar)

				If @varAdditionalClause <> ''
				BEGIN
					SET	@varSQL = @varSQL + ' AND ' + @varAdditionalClause
				END
	
				Print	(@varSQL)		
				If(@intPrintSQLOnly = 0)
					EXEC	(@varSQL)

			END
		
		FETCH NEXT FROM FileFormatsCursor INTO @intMapFileFormatsID
	END

CLOSE FileFormatsCursor
DEALLOCATE FileFormatsCursor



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
