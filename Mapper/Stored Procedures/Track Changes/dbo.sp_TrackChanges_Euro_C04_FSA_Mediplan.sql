CREATE PROCEDURE stage.sp_TrackChanges_Euro_C04_FSA_Mediplan
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes for Euro C04 FSA Mediplan file


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui				10/20/2003

History:	Hung Bui				10/20/2003	Created

Notes:		

Sample:

exec 	sp_TrackChanges_Euro_C04_FSA_Mediplan	45, 424, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

DECLARE	@varTableName		varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 45
	SET @intJobsID 				= 424
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
		Flag the New Records with a N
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
		Set Coverage End Date for Non termed records
**********************************************************************************************/
UPDATE	DO
SET		[EffectiveDateOfCoverageDC] = ADO.[EffectiveDateOfCoverageDC],
		[TerminationDateOfCoverageDC] = DATEADD(day, -1, PC.[CoverageBeginDate])
FROM	DataOutEuroC04FSAMediplan AS DO
		INNER JOIN ArchiveDataOutEuroC04FSAMediplan AS ADO	ON ADO.[MapperID] 		= DO.[MapperID]
		INNER JOIN PersonCoverage50 				AS PC 	ON PC.[PersonsID] 		= DO.[PersonsID]
		INNER JOIN camProducts 						AS PROD ON PROD.[ProductsID] 	= PC.[ProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		(
			DO.[ActionFlag] IS NULL OR
			DO.[ActionFlag] != 'T'
		)
AND		PROD.[EmployerKey] = '20'
AND		ISNULL(DO.[OptionBAFFCodeDC], '') != ISNULL(ADO.[OptionBAFFCodeDC], '')
AND		DO.[OptionBAFFCodeDC] = '99'
							

UPDATE	DO
SET		[EffectiveDateOfCoverageHC] = ADO.[EffectiveDateOfCoverageHC],
		[TerminationDateOfCoverageHC] = DATEADD(day, -1, PC.[CoverageBeginDate])
FROM	DataOutEuroC04FSAMediplan AS DO
		INNER JOIN ArchiveDataOutEuroC04FSAMediplan AS ADO	ON ADO.[MapperID] 		= DO.[MapperID]
		INNER JOIN PersonCoverage50 AS PC 	ON PC.[PersonsID] 		= DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD ON PROD.[ProductsID] 	= PC.[ProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		(
			DO.[ActionFlag] IS NULL OR
			DO.[ActionFlag] != 'T'
		)
AND		PROD.[EmployerKey] = '19'
AND		ISNULL(DO.[OptionBAFFCodeHC], '') != ISNULL(ADO.[OptionBAFFCodeHC], '')
AND		DO.[OptionBAFFCodeHC] = '99'
							

/**********************************************************************************************	
		Set Coverage End Date for termed records
**********************************************************************************************/
UPDATE	DO
SET		[TerminationDateOfCoverageDC] = DATEADD(day, -1, PC.[CoverageBeginDate])
FROM	DataOutEuroC04FSAMediplan AS DO
		INNER JOIN PersonCoverage50 AS PC 	ON PC.[PersonsID] 		= DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD ON PROD.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 		AS OPT	ON OPT.[OptionsID] 		= PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		PROD.[EmployerKey] = '20'
AND		ISNULL(DO.[OptionBAFFCodeDC], '') != ISNULL(OPT.[EmployerKey], '')
AND		OPT.[EmployerKey] = '99'

							

UPDATE	DO
SET		[TerminationDateOfCoverageHC] = DATEADD(day, -1, PC.[CoverageBeginDate])
FROM	DataOutEuroC04FSAMediplan AS DO
		INNER JOIN PersonCoverage50 AS PC 	ON PC.[PersonsID] 		= DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD ON PROD.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 		AS OPT	ON OPT.[OptionsID] 		= PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		PROD.[EmployerKey] = '19'
AND		ISNULL(DO.[OptionBAFFCodeHC], '') != ISNULL(OPT.[EmployerKey], '')
AND		OPT.[EmployerKey] = '99'
							

/**********************************************************************************************	
		Only send termination record once
**********************************************************************************************/
UPDATE	DO
SET		[EffectiveDateOfCoverageDC] = Null,
		[TerminationDateOfCoverageDC] = Null
FROM	DataOutEuroC04FSAMediplan AS DO
		INNER JOIN ArchiveDataOutEuroC04FSAMediplanHistory AS ADOH
			ON 	ADOH.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADOH.[TerminationDateOfCoverageDC], '') = ISNULL(DO.[TerminationDateOfCoverageDC], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[TerminationDateOfCoverageDC] IS NOT NULL 
AND		ADOH.[TerminationDateOfCoverageDC] IS NOT NULL


UPDATE	DO
SET		[EffectiveDateOfCoverageHC] = Null,
		[TerminationDateOfCoverageHC] = Null
FROM	DataOutEuroC04FSAMediplan AS DO
		INNER JOIN ArchiveDataOutEuroC04FSAMediplanHistory AS ADOH
			ON 	ADOH.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADOH.[TerminationDateOfCoverageHC], '') = ISNULL(DO.[TerminationDateOfCoverageHC], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[TerminationDateOfCoverageHC] IS NOT NULL 
AND		ADOH.[TerminationDateOfCoverageHC] IS NOT NULL


UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutEuroC04FSAMediplan AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[EffectiveDateOfCoverageDC] IS NULL 
AND		DO.[TerminationDateOfCoverageDC] IS NULL
AND		DO.[EffectiveDateOfCoverageHC] IS NULL 
AND		DO.[TerminationDateOfCoverageHC] IS NULL


SET	@varTableName = 'DataOutEuroC04FSAMediplan'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TerminationDateOfCoverageDC', 	999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TerminationDateOfCoverageHC', 	999


/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem executing sp_Change_Mark_New_Records stored procedure.'
			WHEN 2 THEN 'Error There was a Problem executing sp_br_ArchiveDataOut stored procedure.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
