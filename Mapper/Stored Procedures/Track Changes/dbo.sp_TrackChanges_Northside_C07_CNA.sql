CREATE PROCEDURE stage.sp_TrackChanges_Northside_C07_CNA
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the CNA files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			11/06/2002

History:	Hung Bui			11/06/2002		Created

Notes:		

Sample:

exec 	sp_TrackChanges_Northside_C07_CNA 24, 257, 1, -1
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
	SET @intJobsID 				= 257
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
--Flag the Termed Records with a T
*********************************************/
INSERT	INTO DataOutNorthsideC07CNA

SELECT
		DO.[mapEmployersID],
		DO.[mapJobsID],
		DO.[mapFileLoadLogID],
		-- [RecordID],
		DO.[PersonsID],
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[EmployerNbr],
		DO.[EmployeeID],
		DO.[TransType],
		DO.[RemitAmt],
		DO.[RecordFormat],
		DO.[DateChange],
		DO.[PayrollLocation],
		DO.[EmployeeLocation],
		DO.[FullName],
		DO.[Address],
		DO.[Address2],
		DO.[City],
		DO.[State],
		DO.[Zip],
		DO.[SignField],
		DO.[HireDate],
		DO.[SPSPremAmt],
		DO.[Filler1],
		DO.[DedFrequency],
		DO.[PayPeriodCost],
		DO.[EmployeeElectPlan],
		DO.[EmployeeDailyBenefit],
		DO.[EmployeePlanEffectiveDate],
		DO.[SSN],
		DO.[DateOfBirth],
		DO.[eeGenderID],
		DO.[SpouseName],
		DO.[SpouseDateOfBirth],
		DO.[SpouseeeGenderID],
		DO.[SpouseElectPlan],
		DO.[SpouseDailyBenefit],
		DO.[SPSPlanEffectiveDate],
		DO.[SpouseSSN],
		DO.[ErrorFlag],
		'T'

FROM	ArchiveDataOutNorthsideC07CNA AS ADO
		LEFT JOIN DataOutNorthsideC07CNA AS DO
			ON DO.[mapJobsID] = ADO.[mapJobsID]
			AND DO.[PersonsMapperID] = ADO.[PersonsMapperID]
			
WHERE	ADO.[mapJobsID] = @intJobsID
AND		DO.[PersonsMapperID] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
--		Set the transaction type
**********************************************************************************************/
UPDATE	DO
SET		[TransType] = '01'
FROM	DataOutNorthsideC07CNA AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] IN ('I', 'N')


UPDATE	DO
SET		[TransType] = '21'
FROM	DataOutNorthsideC07CNA AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'


UPDATE	DO
SET		[TransType] = NULL
FROM	DataOutNorthsideC07CNA AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] IS NULL


/**********************************************************************************************	
--		Set the DateChange field
**********************************************************************************************/
UPDATE	DO
SET		[DateChange] = 
			CASE
				WHEN [ActionFlag] IN ('I', 'N') THEN PC.[CoverageBeginDate]
				WHEN [ActionFlag] = 'T' THEN PC.[CoverageEndDate]
				ELSE [DateChange]
			END
FROM	DataOutNorthsideC07CNA AS DO
		INNER JOIN Persons45 AS P
			ON P.[MapperID] = DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 
			ON CEL.[EmployersLocationID] = P.[EmployersLocationID]
		INNER JOIN PersonCoverage45 AS PC
			ON PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
WHERE 	DO.[mapEmployersID] = @intEmployersID
AND		DO.[mapJobsID] = @intJobsID
AND		CEL.[LocationFlag] = 0											-- Exclude test locations
AND		P.[eePersonStatusID] = 14										-- Active employee only
AND		CAST(PROD.[EmployerKey] AS int) = 43							-- Long Term Care product only
AND		OPT.[OptOutFlag] = 0											-- Non opt out options only


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC07CNA', 'DateChange', 999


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
	INSERT	INTO ArchiveDataOutNorthsideC07CNAHistory
	
	SELECT	*
	FROM	DataOutNorthsideC07CNA
	WHERE	mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 4
			GOTO ERRORHANDLER
		END
	
	
	--Delete the Old Record from the Table
	DELETE	ADO
	FROM	ArchiveDataOutNorthsideC07CNA ADO
	WHERE	mapJobsID = @intJobsID
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 6
			GOTO ERRORHANDLER
		END


	--Insert the Records into the ArchiveTerm'd Table
	INSERT	INTO ArchiveDataOutNorthsideC07CNA

	SELECT	*
	FROM	DataOutNorthsideC07CNA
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
			WHEN 2 THEN 'Error There was a Problem inserting termed records into DataOutNorthsideC07CNA table.'
			WHEN 4 THEN 'Error There was a Problem inserting records into DataOutNorthsideC07CNAHistory table.'
			WHEN 6 THEN 'Error There was a Problem deleting records from ArchiveDataOutNorthsideC07CNA table.'
			WHEN 8 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideC07CNA table.'
			WHEN 10 THEN 'Encountered Unknown Problem.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
