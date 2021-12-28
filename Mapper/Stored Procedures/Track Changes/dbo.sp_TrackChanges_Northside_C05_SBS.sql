CREATE PROCEDURE stage.sp_TrackChanges_Northside_C05_SBS
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the NISD C05 SBS Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			01/09/2003

History:	Hung Bui			01/09/2003		Created

Notes:		

Sample:

exec 	sp_TrackChanges_Northside_C05_SBS 24, 247, 1, -1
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

	SET @intEmployersID 		= 24
	SET @intJobsID 				= 247
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
--Flag the New Records with a N and Changed Records with a C
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, @intJobsID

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
	--		Start the Transaction
	**********************************************************************************************/
	BEGIN TRANSACTION 
	
	/**********************************************************************************************	
	--				Employee Coverage / Terminated Coverage
	**********************************************************************************************/
	--Insert the New Record into the History Table
	INSERT	INTO ArchiveDataOutNorthsideC05SBSHistory
	
	SELECT	*
	FROM	DataOutNorthsideC05SBS
	WHERE	mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 4
			GOTO ERRORHANDLER
		END
	
	
	--Delete the Old Record from the Table
	DELETE	ADO
	FROM	ArchiveDataOutNorthsideC05SBS ADO
	WHERE	mapJobsID = @intJobsID
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 6
			GOTO ERRORHANDLER
		END


	--Insert the Records into the ArchiveTerm'd Table
	INSERT	INTO ArchiveDataOutNorthsideC05SBS

	SELECT	*
	FROM	DataOutNorthsideC05SBS
	WHERE	mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL
	AND		(
			ActionFlag IS NULL OR
			ActionFlag != 'T'
			)
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 8
			GOTO ERRORHANDLER
		END


	/**********************************************************************************************	
	--		Commit the Transaction
	**********************************************************************************************/
	COMMIT TRANSACTION
	
	
	END




IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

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
			WHEN 2 THEN 'Error There was a Problem inserting termed records into DataOutNorthsideC05SBS table.'
			WHEN 4 THEN 'Error There was a Problem inserting records into DataOutNorthsideC05SBSHistory table.'
			WHEN 6 THEN 'Error There was a Problem deleting records from ArchiveDataOutNorthsideC05SBS table.'
			WHEN 8 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideC05SBS table.'
			WHEN 10 THEN 'Encountered Unknown Problem.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
