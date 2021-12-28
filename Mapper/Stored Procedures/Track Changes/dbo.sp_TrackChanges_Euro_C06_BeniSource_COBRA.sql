CREATE PROCEDURE stage.sp_TrackChanges_Euro_C06_BeniSource_COBRA
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Weekly SBS COBRA New Hires Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui			12/14/2003

History:	Thuy Bui			12/14/2003		Created

Notes:		

Sample:

exec 	sp_TrackChanges_Euro_C06_BeniSource_COBRA	24, 248, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 45
	SET @intJobsID 				= 444
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
--Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@mapEmployersId 	= @intEmployersID, 
									@mapJobsId 			= @intJobsID,
									@vcAdditionalClause = '',
									@intAddBackTerm		= 0,
									@intAddBackChange	= 0

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/
IF @intTestMode = 0
	BEGIN
		/**********************************************************************************************	
		--				Employee Coverage / Terminated Coverage
		**********************************************************************************************/
		EXEC dbo.sp_br_ArchiveDataOut	@intEmployersID			= @intEmployersID,
										@intJobsID 				= @intJobsID,
										@intTestMode 			= @intTestMode,
										@intLogHistory			= 1,
										@intLogErrorsToArchive	= 1


	END




IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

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
			WHEN 1 THEN 'Error There was a Problem executing sp_Change_Mark_New_Records stored procedure.'
			WHEN 2 THEN 'Error There was a Problem executing sp_br_ArchiveDataOut stored procedure.'
			ELSE 'Encountered Unknown Problem.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
