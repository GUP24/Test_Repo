create procedure stage.sp_br_Restore834ArchiveFromHistory
						(
						@intJobsID 		int,
						@intFileLoadLogID 	int
						)

AS


/******************************************************************
Purpose :	This Proc will restore data from Archive%History tables
		into the Archive% tables for an 834 Job given the
		FileLoadLogID that we want to restore from.

Inputs  :   	@intJobsID, @intFileLoadLogID
		
Returns :   	None

History:	Nathan Johnson		06/30/2004	Created
		

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varSQL			varchar(8000)
DECLARE	@varArchiveTableName	varchar(500)
DECLARE	@varHistoryTableName	varchar(500)
DECLARE	@intMapFileFormatsID	int

DECLARE @intBaseTranCount		int

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT



--Loop Through all the Tables that we are supposed to be tracking Changes for.
DECLARE TableCsr CURSOR FAST_FORWARD FOR
	SELECT DISTINCT T.ArchiveTableName,
			T.HistoryTableName
	FROM	mapJobsSegment JS
	INNER JOIN mapSegment S ON JS.mapSegmentID = S.mapSegmentID
	INNER JOIN mapTables T 	ON S.mapTablesID = T.mapTablesID
	WHERE	JS.mapJobsID = @intJobsID

OPEN TableCsr

	FETCH NEXT FROM TableCsr INTO @varArchiveTableName, @varHistoryTableName

	WHILE @@FETCH_STATUS = 0
	BEGIN

		/**********************************************************************************************	
		--		Start the Transaction
		**********************************************************************************************/
		BEGIN TRANSACTION 

		/**************************
		--Delete the Old Record from the Table
		***************************/
		SET	@varSQL = '
		DELETE	ADO
		FROM	' + @varArchiveTableName + ' ADO
		WHERE	mapJobsID = ' + CAST(@intJobsID as varchar)

		--Print (@varSQL)
		EXEC (@varSQL)


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 6
				GOTO ERRORHANDLER
			END

		/****************************
		--Insert the Records into the Archive Table
		****************************/
		SET	@varSQL = '
		INSERT	INTO ' + @varArchiveTableName + '

		SELECT	*
		FROM	' + @varHistoryTableName + '
		WHERE	mapJobsID = ' + CAST(@intJobsID as varchar) + '
		AND mapFileLoadLogID = ' +  CAST(@intFileLoadLogID as varchar)


		--Print (@varSQL)
		EXEC (@varSQL)



		IF @@ERROR != 0 
			BEGIN
				SET @intError = 8
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
		--		Commit the Transaction
		**********************************************************************************************/
		COMMIT TRANSACTION


		FETCH NEXT FROM TableCsr INTO @varArchiveTableName, @varHistoryTableName
	END

CLOSE TableCsr
DEALLOCATE TableCsr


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
