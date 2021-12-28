CREATE PROCEDURE stage.sp_TrackChanges_CUTX_C01_UHC
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)
								
AS

/******************************************************************
Purpose :   This Proc will Determine Changes for BAFF Coverage Records


Inputs  :   EmployersID
			JobID
			intTestMode
			intLogLoadID
		
Returns :   None

Authors	:	Christopher Richards		6/19/2002

History:	Hung Bui					12/04/2002
										Convert for from BO Tipton C03 UHC to CUTX C01 UHC
										
			Richard W. Collins			12/06/2005		Modified per TD #682 (BAEDI)
										Corrected logic to send terms once.
										

Notes:		

Sample:

exec 	sp_TrackChanges_CUTX_C01_UHC	17, 130, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int
/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	DECLARE	@intTestMode	int
	DECLARE	@intLogLoadID	int
	
	SET 	@intEmployersID = 17
	SET 	@intJobsID 		= 130
	SET		@intTestMode 	= 1
	SET		@intLogLoadID 	= -1
*/

SET NOCOUNT ON



/**************************************	
--Get the Defaults - BASE Tran Count
**************************************/
SET	@intBaseTranCount = @@TRANCOUNT

/*********************************************
--Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause	= '',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 0


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
--				Update the CoverageEndDate
**********************************************************************************************/
UPDATE	DO
SET		CoverageEndDate = DATEADD(dd, -1, PC.CoverageBeginDate)
FROM	DataOutCUTXUHCC01Detail DO
		INNER JOIN Persons45 P ON DO.MapperID = P.MapperID
		INNER JOIN PersonCoverage45 PC ON P.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag = 'T'
AND		DO.CoverageEndDate IS NULL
AND		PROD.EmployerKey = '1'

UPDATE	DO
SET		CoverageEndDate = DATEADD(dd, -1, DC.CoverageBeginDate)
FROM	DataOutCUTXUHCC01Detail DO
		INNER JOIN Dependents45 D ON DO.MapperID = D.MapperID
		INNER JOIN DependentCoverage DC ON D.DependentsID = DC.DependentsID
		INNER JOIN PersonCoverage45 PC ON DC.PersonsCoverageID = PC.PersonsCoverageID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag = 'T'
AND		DO.CoverageEndDate IS NULL
AND		PROD.EmployerKey = '1'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END

--Change the Date Format for the Records that were added
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCUTXUHCC01Detail', 'CoverageEndDate',	112



IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END

/**********************************************************************************************	
--		Error The Records that did not get converted to the CoverageEndDate
**********************************************************************************************/
UPDATE	DO
SET		ErrorFlag = 2
FROM	DataOutCUTXUHCC01Detail DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.CoverageEndDate IS NULL
AND		DO.ActionFlag = 'T'

--Insert the Errors into the Error Table
DECLARE Csr CURSOR FOR

SELECT 	RecordID
FROM	DataOutCUTXUHCC01Detail
WHERE   mapJobsID = @intJobsID
AND		CoverageEndDate IS NULL
AND		ActionFlag = 'T'

SET NOCOUNT ON

OPEN Csr

FETCH NEXT FROM Csr INTO @intRecordID

WHILE (@@fetch_status <> -1)
BEGIN
    IF (@@FETCH_STATUS <> -2)

    BEGIN

		exec sp_map_InsertError		@intJobsID,
									'sp_ec_BlueOval_C03_NoCovRec',
									@intRecordID,
									'CoverageEndDate',
									'DataOutCUTXUHCC01Detail'
    END
    FETCH NEXT FROM Csr INTO @intRecordID
    
END

CLOSE Csr

DEALLOCATE Csr

IF @@ERROR != 0 
	BEGIN
		SET @intError = 7
		GOTO ERRORHANDLER
	END


/**********************************************************************************************	
--		Error the records that we have already sent as Termd
**********************************************************************************************/
UPDATE	DO
--SET		ErrorFlag = 3
SET		ActionFlag = 'X'
FROM	DataOutCUTXUHCC01Detail DO
		INNER JOIN ArchiveDataOutCUTXUHCC01Detail ADO ON DO.MapperID = ADO.MapperID
WHERE	DO.mapJobsID = @intJobsID
-- TD #682, changed to remove restriction on ActionFlag
-- AND		DO.ActionFlag IS NULL
-- END TD #682
AND		DO.ErrorFlag IS NULL
AND		(
		DATEDIFF(d,CAST(DO.CoverageEndDate as datetime), CAST(ADO.CoverageEndDate as datetime)) = 0
		AND	DO.CoverageEndDate IS NOT NULL
		AND	ADO.CoverageEndDate IS NOT NULL
		)
		
UPDATE	DO
SET		ActionFlag = 'X'
FROM	DataOutCUTXUHCC01Detail DO
WHERE	DO.mapJobsID = @intJobsID
AND		CAST(DateCancelReason as datetime) < '1/1/2003'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 8
		GOTO ERRORHANDLER
	END


/***********************************************************************
--		Err out records that have CoverageBeginDate = CoverageEndDate
***********************************************************************/
UPDATE	DO
--SET		ErrorFlag = 4
SET		ActionFlag = 'X'
FROM	DataOutCUTXUHCC01Detail DO
WHERE	mapJobsID = @intJobsID
AND		(
		[CoverageStartDate] IS NOT NULL AND
		[CoverageEndDate] IS NOT NULL AND
		CAST([CoverageEndDate] as datetime) <= CAST([CoverageStartDate] as datetime)
		)
		
IF @@ERROR != 0 
	BEGIN
		SET @intError = 9
		GOTO ERRORHANDLER
	END

/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1

	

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
			WHEN 1 THEN 'Error There was a General Error in the SP'
			WHEN 2 THEN 'Error There was a Problem Inserting the Archive Record into the DataOut Table'
			WHEN 3 THEN 'Error There was a Problem Inserting the record into the History Table'
			WHEN 4 THEN 'Error There was a Problem deleting the current Archive Table'
			WHEN 5 THEN 'Error There was a Problem Inserting the current records into the Archive Table'
			WHEN 6 THEN 'Error There was a Problem Updating the 1 - Current CoverageBeginDate for Records'
			WHEN 7 THEN 'Error There was a Problem Performing the Error Logging'
			WHEN 8 THEN 'Error Erroring out records that have already Termd'
			WHEN 9 THEN 'Error Err out records that have CoverageBeginDate = CoverageEndDate'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
