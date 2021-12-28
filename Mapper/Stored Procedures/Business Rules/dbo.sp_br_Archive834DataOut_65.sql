CREATE PROCEDURE stage.sp_br_Archive834DataOut_65
						(
						@intJobsID 			int,
						@intTestMode 		int,
						@intPrintSQLOnly 	int = 0
						)

AS


/******************************************************************
Purpose :	This Proc will archive data for 834 DataOut Tables

Inputs  :  	@intJobsID, @intTestMode
		
Returns :  	None

Authors	:	Christopher Richards		$Date

History:	Nathan Johnson		06/30/2004	Modified
			Changed the proc to archive ALL records to Archive% and 
			Archive%History tables.

			Richard W Collins	02/25/2005	Modified
			Changed to archive only to History data tables	
			Added optional parameter to Print SQL instead of execution for debugging

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@varSQL					varchar(8000)
DECLARE	@varTableName			varchar(500)
DECLARE	@varArchiveTableName	varchar(500)
DECLARE	@varHistoryTableName	varchar(500)
DECLARE	@intMapFileFormatsID	int

DECLARE @intBaseTranCount		int

/*
	DECLARE 	@intJobsID			int
	DECLARE		@intTestMode		int
	DECLARE		@intPrintSQLOnly	int
	
	SET			@intJobsID			=	xx
	SET			@intTestMode		=	1
	SET			@intPrintSQLOnly	= 	1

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


	--Loop Through all the Tables that we are supposed to be tracking Changes for.
	DECLARE TableCsr CURSOR FAST_FORWARD FOR

	SELECT	DISTINCT 
			T.TableName, 
			T.ArchiveTableName,
			T.HistoryTableName
	FROM	mapJobsSegment JS
			INNER JOIN mapSegment S 
						ON JS.mapSegmentID = S.mapSegmentID
			INNER JOIN mapTables T 
						ON S.mapTablesID = T.mapTablesID
	WHERE	JS.mapJobsID = @intJobsID
	
	OPEN TableCsr

		FETCH NEXT FROM TableCsr INTO @varTableName, @varArchiveTableName, @varHistoryTableName

		WHILE @@FETCH_STATUS = 0
		BEGIN

			/**********************************************************************************************	
			--		Start the Transaction
			**********************************************************************************************/
			BEGIN TRANSACTION 

			/**********************************************************************************************	
			--		Insert the New Record into the History Table
			**********************************************************************************************/
			SET	@varSQL = '
			INSERT	INTO ' + @varHistoryTableName + '

			SELECT	*
			FROM	' + @varTableName + '
			WHERE	mapJobsID = ' + CAST(@intJobsID as varchar) 
			
			If	@intPrintSQLOnly = 0
				BEGIN
					EXEC (@varSQL)	
				END
			ELSE
				BEGIN
					Print (@varSQL)
				END
			
		

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END

			/**********************************************************************************************	
			--		Commit the Transaction
			**********************************************************************************************/
			COMMIT TRANSACTION


			FETCH NEXT FROM TableCsr INTO @varTableName, @varArchiveTableName, @varHistoryTableName
		END

	CLOSE TableCsr
	DEALLOCATE TableCsr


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
		

	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Inserting data into the ArchiveDataOut834 History Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
