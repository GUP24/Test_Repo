CREATE PROCEDURE stage.sp_TrackChanges_Bombardier_C03_Unum
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Bombardier C03 Unum Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		06/10/2003

History:	

Notes:		

Sample:

exec 	sp_TrackChanges_Bombardier_C03_Unum 28, 327, 1, -1
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intBaseTranCount	int

DECLARE @dteCurrentDate			datetime
DECLARE @dteTempDate			datetime

DECLARE	@intRecordID			int
DECLARE	@inteeDependentStatusID	int
DECLARE	@intAge					int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 28
	SET @intJobsID 				= 327
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
		Flag the New Records with a N
*********************************************/
/*
EXEC sp_Change_Mark_New_Records		@intEmployersID,
									@intJobsID,
									@vcAdditionalClause = '',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 1
*/


/**********************************************************************************************	
		Error the records that we have already sent as Termd 2 months ago
**********************************************************************************************/
UPDATE 	DO
SET 	[ErrorFlag] = -1
FROM	DataOutBombardierC03UnumSubscriber DO
		INNER JOIN ArchiveDataOutBombardierC03UnumSubscriberHistory ADOH
			ON DO.[MapperID] = ADOH.[MapperID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[TerminationDate] IS NOT NULL
AND		DATEDIFF(	
					d, 
					CAST(DO.[TerminationDate] AS datetime), 
					GetDate()
				) >= 90


IF @@ERROR != 0 
	BEGIN
		SET @intError = 8
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
--		Log the Changes if we are not running in Test Mode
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
	--		Employee Coverage / Terminated Coverage
	**********************************************************************************************/
	--Insert the New Record into the History Table
	INSERT	INTO ArchiveDataOutBombardierC03UnumSubscriberHistory
	
	SELECT	*
	FROM	DataOutBombardierC03UnumSubscriber
	WHERE	mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 3
			GOTO ERRORHANDLER
		END
	
	
	--Delete the Old Record from the Table
	DELETE	ADO
	FROM	ArchiveDataOutBombardierC03UnumSubscriber ADO
	WHERE	mapJobsID = @intJobsID
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 4
			GOTO ERRORHANDLER
		END

	--Insert the Records into the ArchiveTerm'd Table
	INSERT	INTO ArchiveDataOutBombardierC03UnumSubscriber

	SELECT	*
	FROM	DataOutBombardierC03UnumSubscriber
	WHERE	mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL
	AND		(
			ActionFlag IS NULL OR
			ActionFlag NOT IN ('T', 'TC')
			)
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 5
			GOTO ERRORHANDLER
		END


	/**********************************************************************************************	
	--		Commit the Transaction
	**********************************************************************************************/
	COMMIT TRANSACTION
	
	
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
			WHEN 1 THEN 'Error There was a Problem with tracking the changes process'
			WHEN 3 THEN 'Error There was a Problem Insert the New Record into the History Table.'
			WHEN 4 THEN 'Error There was a Problem Delete the Old Record from the Table.'
			WHEN 5 THEN 'Error There was a Problem Insert the Records into the ArchiveTermd Table.'
			WHEN 6 THEN 'Error There was a Problem Updating the CoverageEndDate.'
			WHEN 7 THEN 'Error There was a Problem Error The Records that did not get converted to the CoverageEndDate.'
			WHEN 8 THEN 'Error There was a Problem Error the records that we have already sent as Termd.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
