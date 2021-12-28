CREATE PROCEDURE stage.sp_TrackChanges_Northside_C02_Cigna
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Cigna Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			01/30/2003

History:	Hung Bui			01/30/2003		Created

Notes:		

Sample:

exec 	sp_TrackChanges_Northside_C02_Cigna 24, 237, 1, -1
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
	SET @intJobsID 				= 237
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
--Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/*********************************************
--	Populate the PCP ID field if the record is new
*********************************************/
UPDATE	DO
SET		[PCPID] = PC.[PCPName1]
FROM 	DataOutNorthsideC02CignaParticipant AS DO
		INNER JOIN PersonCoverage45 AS PC
			ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
WHERE 	DO.[mapEmployersID] = @intEmployersID
AND		DO.[mapJobsID] = @intJobsID
AND		DO.[RecordType] = '01'										-- Subscriber
AND		DO.[ActionFlag] = 'N'
AND		CAST(PROD.[EmployerKey] AS int) = 2							-- Dental product
AND		CAST(OPT.[EmployerKey] AS int) BETWEEN 1 AND 2				-- All Cigna Dental options
AND		(
		PC.CoverageBeginDate != PC.CoverageEndDate OR 
		PC.CoverageEndDate IS NULL
		)


UPDATE	DO
SET		[PCPID] = DC.[PCPName1]
FROM 	DataOutNorthsideC02CignaDependent AS DO
		INNER JOIN PersonCoverage45 AS PC
			ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
		INNER JOIN Dependents45 AS D
			ON D.[PersonsID] = DO.[PersonsID]
			AND D.[MapperID] = DO.[DependentsMapperID]
		INNER JOIN DependentCoverage45 AS DC
			ON DC.PersonsCoverageID = PC.PersonsCoverageID
			AND DC.DependentsID = D.DependentsID
WHERE 	DO.[mapEmployersID] = @intEmployersID
AND		DO.[mapJobsID] = @intJobsID
AND		DO.[RecordType] = '02'										-- Dependent
AND		DO.[ActionFlag] = 'N'
AND		CAST(PROD.[EmployerKey] AS int) = 2							-- Dental product
AND		CAST(OPT.[EmployerKey] AS int) BETWEEN 1 AND 2				-- All Cigna Dental options
AND		(
		PC.CoverageBeginDate != PC.CoverageEndDate OR 
		PC.CoverageEndDate IS NULL
		)


/*********************************************
--Flag the Termed Records with a T
*********************************************/


/**********************************************************************************************	
--		Set Coverage End Date for termed records
**********************************************************************************************/


/**********************************************************************************************	
-- 		Flag people that were termd more than 2 months ago
**********************************************************************************************/


/**********************************************************************************************	
--		Err the records that we have already sent as Termd
**********************************************************************************************/
	

/**********************************************************************************************	
--		Err the records that have the coverage end date before or equal the coverage begin date
**********************************************************************************************/
	

/**********************************************************************************************	
--		Err the dependent records that have subcriber records err out
**********************************************************************************************/
	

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
	INSERT	INTO ArchiveDataOutNorthsideC02CignaParticipantHistory
	
	SELECT	*
	FROM	DataOutNorthsideC02CignaParticipant
	WHERE	mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 4
			GOTO ERRORHANDLER
		END
	
	
	INSERT	INTO ArchiveDataOutNorthsideC02CignaDependentHistory
	
	SELECT	*
	FROM	DataOutNorthsideC02CignaDependent
	WHERE	mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 5
			GOTO ERRORHANDLER
		END
	
	
	--Delete the Old Record from the Table
	DELETE	ADO
	FROM	ArchiveDataOutNorthsideC02CignaParticipant ADO
	WHERE	mapJobsID = @intJobsID
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 6
			GOTO ERRORHANDLER
		END


	DELETE	ADO
	FROM	ArchiveDataOutNorthsideC02CignaDependent ADO
	WHERE	mapJobsID = @intJobsID
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 7
			GOTO ERRORHANDLER
		END


	--Insert the Records into the ArchiveTerm'd Table
	INSERT	INTO ArchiveDataOutNorthsideC02CignaParticipant

	SELECT	*
	FROM	DataOutNorthsideC02CignaParticipant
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


	--Insert the Records into the ArchiveTerm'd Table
	INSERT	INTO ArchiveDataOutNorthsideC02CignaDependent

	SELECT	*
	FROM	DataOutNorthsideC02CignaDependent
	WHERE	mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL
	AND		(
			ActionFlag IS NULL OR
			ActionFlag != 'T'
			)
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 9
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
			WHEN 2 THEN 'Error There was a Problem inserting termed records into DataOutNorthsideC02CignaParticipant table.'
			WHEN 3 THEN 'Error There was a Problem inserting termed records into DataOutNorthsideC02CignaDependent table.'
			WHEN 4 THEN 'Error There was a Problem inserting records into DataOutNorthsideC02CignaParticipantHistory table.'
			WHEN 5 THEN 'Error There was a Problem inserting records into DataOutNorthsideC02CignaDependentHistory table.'
			WHEN 6 THEN 'Error There was a Problem deleting records from ArchiveDataOutNorthsideC02CignaParticipant table.'
			WHEN 7 THEN 'Error There was a Problem deleting records from ArchiveDataOutNorthsideC02CignaDependent table.'
			WHEN 8 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideC02CignaParticipant table.'
			WHEN 9 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideC02CignaDependent table.'
			WHEN 10 THEN 'Encountered Unknown Problem.'
			WHEN 11 THEN 'Error There was a Problem Set Coverage End Date for termed records.'
			WHEN 12 THEN 'Error There was a Problem Flag people that were termd more than 2 months ago.'
			WHEN 13 THEN 'Error There was a Problem Error the records that we have already sent as Termd.'
			WHEN 14 THEN 'Error There was a Problem Err the records that have the coverage end date before or equal the coverage begin date.'
			WHEN 15 THEN 'Error There was a Problem Err the dependent records that have subcriber records err out.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
