CREATE PROCEDURE stage.sp_TrackChanges_RelatedPartners_C06_Creative
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Anthem Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		03/11/2003		

History:	Hung Bui		03/11/2003		Created

Notes:		

Sample:

exec 	sp_TrackChanges_RelatedPartners_C06_Creative 35, 362, 1, -1
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 35
	SET @intJobsID 				= 362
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
									@intAddBackTerm		= 0,
									@intAddBackChange	= 0
*/


/*********************************************
		CoverageEndDate
		Terminations will be sent once.
*********************************************/
UPDATE	DO
SET		[ActionFlag] = 'T'
FROM	DataOutRelatedPartnersC06CreativeSubscriber AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ElectionEndDate] IS NOT NULL


UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutRelatedPartnersC06CreativeSubscriber AS DO
		INNER JOIN ArchiveDataOutRelatedPartnersC06CreativeSubscriberHistory AS ADOH
			ON ADOH.[MapperID] = DO.[MapperID]
			AND ISNULL(ADOH.[ElectionEndDate], '') = ISNULL(DO.[ElectionEndDate], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'T'
AND		ADOH.[ActionFlag] = 'T'
AND		DO.[ElectionEndDate] IS NOT NULL
AND		ADOH.[ElectionEndDate] IS NOT NULL


/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
--		Log the Changes if we are not running in Test Mode
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/
/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1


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
			WHEN 6 THEN 'Error There was a Problem Insert the New Record into the History Table Dep.'
			WHEN 7 THEN 'Error There was a Problem Delete the Old Record from the Table Dep.'
			WHEN 8 THEN 'Error There was a Problem Insert the Records into the ArchiveTermd Table Dep.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
