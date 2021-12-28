create procedure stage.sp_br_Restore_DataFromArchive
(
						@intJobsID 					int,
						@intmapFileLoadLogID		int,
						@vcArchiveTableName			as varchar(255),
						@vcArchiveHistoryTableName	as varchar(255),
						@intPrintSQLOnly			int = 0
								
)

AS


/******************************************************************
Purpose :	This Proc will move data from the an Archive History table on a
			spefied mapFileLoadLogID to the Archive data table

Inputs  :   JobID,
			mapFileLoadLogID - Source copy from ArchiveHistory
			ArchiveTableName 
			ArchiveHistoryTableName 
			
		
Returns :   None

Authors	:	Richard W Collins 		02/12/2007		TD #2151 (BAEDI) and ITG #48162

History:

Notes:		

Sample:

DECLARE	@intJobsID				int
DECLARE	@intmapFileLoadLogID	int

EXEC	sp_br_Restore_DataFromArchive	@intJobsID, @intmapFileLoadLogID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@varSQL					varchar(8000)

DECLARE @intBaseTranCount		int

/*
DECLARE 	@intJobsID 					int,
			@intmapFileLoadLogID		int,
			@vcArchiveTableName			varchar(255),			
			@vcArchiveHistoryTableName	varchar(255)

SELECT		@intJobsID 					= 	xx,
			@intmapFileLoadLogID 		= 	xxx,
			@vcArchiveTableName			=	'ArchiveDataInBAFFEmployees',
			@vcArchiveHistoryTableName 	= 	'ArchiveDataInBAFFEmployeesHistory'
			
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT

/**********************************************************************************************	
--		Start the Transaction
**********************************************************************************************/
BEGIN TRANSACTION 

/**********************************************************************************************	
		DELETE Archive Table 1st
**********************************************************************************************/
SET	@varSQL = '
	DELETE	tn
	FROM	' + @vcArchiveTableName + ' AS tn
	WHERE	[mapJobsID] = ' + CAST(@intJobsID as varchar)

IF (@intPrintSQLOnly = 1)
	BEGIN
		PRINT (@varSQL)
	END
ELSE
	BEGIN
		EXEC (@varSQL)
	END


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END



/**********************************************************************************************	
	Insert the Archive History Record into the Archive Table
**********************************************************************************************/
SET	@varSQL = '
	INSERT	INTO ' + @vcArchiveTableName + '

	SELECT	*
	FROM	' + @vcArchiveHistoryTableName + '
	WHERE	[mapJobsID] = ' + CAST(@intJobsID as varchar) + '
	AND		[mapFileLoadLogID] = ' + CAST(@intmapFileLoadLogID as varchar)

IF (@intPrintSQLOnly = 1)
	BEGIN
		PRINT (@varSQL)
	END
ELSE
	BEGIN
		EXEC (@varSQL)
	END


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END

/**********************************************************************************************	
--		Commit the Transaction
**********************************************************************************************/
COMMIT TRANSACTION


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
