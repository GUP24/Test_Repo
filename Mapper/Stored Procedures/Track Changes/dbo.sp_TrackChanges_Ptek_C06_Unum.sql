CREATE PROCEDURE stage.sp_TrackChanges_Ptek_C06_Unum
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Ptek Unum Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		08/11/2003

History:	

Notes:		

Sample:

exec 	sp_TrackChanges_Ptek_C06_Unum 1, 146, 1, -1
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intBaseTranCount	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 1
	SET @intJobsID 				= 146
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/**********************************************************************************************	
		Error the records in the DataOutPtekC06UnumCoverage table that we have already sent as 
		Termd 3 months ago
**********************************************************************************************/
UPDATE 	DO
SET 	[ErrorFlag] = 1
FROM	DataOutPtekC06UnumCoverage DO
		INNER JOIN ArchiveDataOutPtekC06UnumCoverage ADO
			ON 	ADO.[mapJobsID] = DO.[mapJobsID]
			AND	ADO.[MapperID] = DO.[MapperID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[mapEmployersID] = @intEmployersID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[CoverageTerminationDate] IS NOT NULL
AND		ADO.[CoverageTerminationDate] IS NOT NULL
AND		DATEDIFF(	
					d, 
					CAST(DO.[CoverageTerminationDate] AS datetime), 
					GetDate()
				) >= 120


IF @@ERROR != 0 
	BEGIN
		SET @intError = 8
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
		Err the records in the DataOutPtekC06UnumEmployeeData table
**********************************************************************************************/
UPDATE	DOE
SET		[ErrorFlag] = 1
FROM	DataOutPtekC06UnumEmployeeData DOE
		INNER JOIN DataOutPtekC06UnumCoverage DOC
			ON DOC.[MapperID] = DOE.[MapperID]
WHERE	DOE.[mapJobsID] = @intJobsID
AND		DOE.[ErrorFlag] IS NULL
AND		DOC.[ErrorFlag] IS NOT NULL


/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive 	= 1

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
