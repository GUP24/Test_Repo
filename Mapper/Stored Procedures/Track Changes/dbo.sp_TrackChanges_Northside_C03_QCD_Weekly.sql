CREATE PROCEDURE stage.sp_TrackChanges_Northside_C03_QCD_Weekly
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the BiWeekly Health Plans Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			10/02/2002

History:	Hung Bui			10/02/2002		Created

Notes:		

Sample:

exec 	sp_TrackChanges_Northside_C03_QCD_Weekly 24, 244, 1, -1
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
	SET @intJobsID 				= 245
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
--Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, @intJobsID, '', 1, 0

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/*********************************************
--Flag the Termed Records with a T
*********************************************/
/*
INSERT	INTO DataOutNorthsideQCDSubscriber

SELECT
		ADO.[mapEmployersID],                                           -- [mapEmployersID]
		ADO.[mapJobsID],                                                -- [mapJobsID]
		ADO.[mapFileLoadLogID],                                         -- [mapFileLoadLogID]
		-- [RecordID],                                                  -- [RecordID]
		ADO.[PersonsID],                                                -- [PersonsID]
		ADO.[PersonsMapperID],                                     		-- [PersonsMapperID]
		ADO.[DependentsMapperID],										-- [DependentsMapperID]
		ADO.[MapperID],													-- [MapperID]
		ADO.[CoverageEndDate],											-- [CoverageEndDate],
		ADO.[SSN],                                                      -- [SSN]
		ADO.[LastName],                                                 -- [LastName]
		ADO.[FirstName],                                                -- [FirstName]
		ADO.[MiddleName],                                               -- [MiddleName]
		ADO.[eeGenderID],				                                -- [eeGenderID]
		ADO.[DateOfBirth],				                                -- [DateOfBirth]
		ADO.[PriorCoverageEffectiveDate],								-- [PriorCoverageEffectiveDate]
		ADO.[CoverageEffectiveDate],					                -- [CoverageEffectiveDate]
		ADO.[eeCoverageLevelsID],                       				-- [eeCoverageLevelsID]
		ADO.[Address],                                                  -- [Address]
		ADO.[City],                                                     -- [City]
		ADO.[State],                                                    -- [State]
		ADO.[Zip],                                                      -- [Zip]
		ADO.[HomePhoneNumber],                                     		-- [HomePhoneNumber]
		ADO.[TypeOfTransaction],										-- [TypeOfTransaction]
		ADO.[PlanType],		                                            -- [PlanType]
		CAST(GETDATE() AS varchar),                                     -- [DownloadCreationDate]
		ADO.[ElectronicSignature],										-- [ElectronicSignature]
		ADO.[TerminationDate],                                          -- [TerminationDate]
		ADO.[ErrorFlag],												-- [ErrorFlag]
		'T'																-- [ActionFlag]

FROM	ArchiveDataOutNorthsideQCDSubscriber AS ADO
		LEFT JOIN DataOutNorthsideQCDSubscriber AS DO
			ON DO.[mapJobsID] = ADO.[mapJobsID]
			AND DO.[MapperID] = ADO.[MapperID]
			
WHERE	ADO.[mapJobsID] = @intJobsID
AND		DO.[PersonsMapperID] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END
	

-- Termed DEPENDENT records in Archive table that is not on this pull
INSERT	INTO DataOutNorthsideQCDDependent

SELECT
		ADO.[mapEmployersID],                                           -- [mapEmployersID]
		ADO.[mapJobsID],                                                -- [mapJobsID]
		ADO.[mapFileLoadLogID],                                         -- [mapFileLoadLogID]
		-- [RecordID],                                                  -- [RecordID]
		ADO.[PersonsID],                                                -- [PersonsID]
		ADO.[PersonsMapperID],                                     		-- [PersonsMapperID]
		ADO.[DependentsMapperID],										-- [DependentsMapperID]
		ADO.[MapperID],													-- [MapperID]
		ADO.[SSN],                                                      -- [SSN]
		ADO.[LastName],                                                 -- [LastName]
		ADO.[FirstName],                                                -- [FirstName]
		ADO.[MiddleName],                                               -- [MiddleName]
		ADO.[eeDependentRelationID],									-- [eeDependentRelationID]
		ADO.[eeGenderID],				                                -- [eeGenderID]
		ADO.[DateOfBirth],				                                -- [DateOfBirth]
		ADO.[CoverageEffectiveDate],					                -- [CoverageEffectiveDate]
		ADO.[TerminationDate],                                          -- [TerminationDate]
		ADO.[ErrorFlag],												-- [ErrorFlag]
		'T'																-- [ActionFlag]

FROM	ArchiveDataOutNorthsideQCDDependent AS ADO
		LEFT JOIN DataOutNorthsideQCDDependent AS DO
			ON DO.[mapJobsID] = ADO.[mapJobsID]
			AND DO.[MapperID] = ADO.[MapperID]
			
WHERE	ADO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NULL			

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END
*/


/**********************************************************************************************	
--		Set TerminationDate for termed records Subscriber
**********************************************************************************************/
-- Medical
UPDATE 	DO
SET 	[TerminationDate] = DATEADD(day, -1, PC.[CoverageBeginDate])
FROM	DataOutNorthsideQCDSubscriber DO
		INNER JOIN PersonCoverage45 AS PC
			ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		(PROD.[EmployerKey] = '2')
AND		PC.[CoverageBeginDate] IS NOT NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11
		GOTO ERRORHANDLER
	END


/**********************************************************************************************	
--		Set TerminationDate for termed records Dependent
**********************************************************************************************/
-- Medical
UPDATE 	DO
SET 	[TerminationDate] = DATEADD(day, -1, DC.[CoverageBeginDate])
FROM	DataOutNorthsideQCDDependent DO
		INNER JOIN PersonCoverage45 AS PC
			ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
		INNER JOIN Dependents45 AS D
			ON D.[PersonsID] = PC.[PersonsID]
		INNER JOIN DependentCoverage45 AS DC
			ON DC.[DependentsID] = D.[DependentsID]
			AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		(PROD.[EmployerKey] = '2')
AND		DC.[CoverageBeginDate] IS NOT NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 16
		GOTO ERRORHANDLER
	END


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideQCDSubscriber', 	'TerminationDate', 		999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideQCDSubscriber', 	'DownloadCreationDate', 999

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideQCDDependent', 	'TerminationDate', 		999


/**********************************************************************************************	
-- 		Flag people that were termd more than 2 months ago
**********************************************************************************************/
UPDATE 	DO
SET 	ErrorFlag = 1
FROM	DataOutNorthsideQCDSubscriber DO
		INNER JOIN ArchiveDataOutNorthsideQCDSubscriber ADO 
			ON DO.[MapperID] = ADO.[MapperID]
			AND DO.[CoverageEndDate] = ADO.[CoverageEndDate]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[mapEmployersID] = @intEmployersID
AND		DO.[CoverageEndDate] IS NOT NULL
AND		DO.[ActionFlag] = 'T'
AND		DATEDIFF(	
					m, 
					CAST(LEFT(DO.[CoverageEndDate], 2) +
						'/' +
						SUBSTRING(DO.[CoverageEndDate], 3, 2) +
						'/' +
						RIGHT(DO.[CoverageEndDate], 4) AS datetime), 
					GetDate()
				) >= 2

IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END


/**********************************************************************************************	
--		Err the records that we have already sent as Termd
**********************************************************************************************/
UPDATE	DO
SET		ErrorFlag = 2
FROM	DataOutNorthsideQCDSubscriber DO
		INNER JOIN ArchiveDataOutNorthsideQCDSubscriber ADO 
			ON DO.[MapperID] = ADO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] IS NULL
AND		DO.[ErrorFlag] IS NULL
AND		(
		DATEDIFF(d, 
				CAST(LEFT(DO.[CoverageEndDate], 2) +
					'/' +
					SUBSTRING(DO.[CoverageEndDate], 3, 2) +
					'/' +
					RIGHT(DO.[CoverageEndDate], 4) AS datetime), 
				CAST(LEFT(ADO.[CoverageEndDate], 2) +
					'/' +
					SUBSTRING(ADO.[CoverageEndDate], 3, 2) +
					'/' +
					RIGHT(ADO.[CoverageEndDate], 4) AS datetime)) = 0
		AND	DO.[CoverageEndDate] IS NOT NULL
		AND	ADO.[CoverageEndDate] IS NOT NULL
		)
		
IF @@ERROR != 0 
	BEGIN
		SET @intError = 13
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
--		Err the records that have the coverage end date before ( < ) or equal the coverage begin date
**********************************************************************************************/
UPDATE	DO
SET		ErrorFlag = 3
FROM	DataOutNorthsideQCDSubscriber DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		(
		DO.[CoverageEffectiveDate] IS NOT NULL AND	
		DO.[CoverageEndDate] IS NOT NULL AND	
		DATEDIFF(d, 
				CAST(
						(
						LEFT(DO.[CoverageEndDate], 2) +
						'/' +
						SUBSTRING(DO.[CoverageEndDate], 3, 2) +
						'/' +
						RIGHT(DO.[CoverageEndDate], 4)
						)
					AS datetime),
				CAST(
						(
						LEFT(DO.[CoverageEffectiveDate], 2) +
						'/' +
						SUBSTRING(DO.[CoverageEffectiveDate], 3, 2) +
						'/' +
						RIGHT(DO.[CoverageEffectiveDate], 4)
						)
					AS datetime)
				) >= 0
		)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 14
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
--		Err the dependent records that have subcriber records err out
**********************************************************************************************/
UPDATE	DOD
SET		ErrorFlag = 4
FROM	DataOutNorthsideQCDSubscriber DOS
		INNER JOIN DataOutNorthsideQCDDependent DOD
			ON DOD.[SSN] = DOS.[SSN]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[ErrorFlag] IS NOT NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 15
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
	INSERT	INTO ArchiveDataOutNorthsideQCDSubscriberHistory
	
	SELECT	*
	FROM	DataOutNorthsideQCDSubscriber
	WHERE	mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 4
			GOTO ERRORHANDLER
		END
	
	
	INSERT	INTO ArchiveDataOutNorthsideQCDDependentHistory
	
	SELECT	*
	FROM	DataOutNorthsideQCDDependent
	WHERE	mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 5
			GOTO ERRORHANDLER
		END
	
	
	--Delete the Old Record from the Table
	DELETE	ADO
	FROM	ArchiveDataOutNorthsideQCDSubscriber ADO
	WHERE	mapJobsID = @intJobsID
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 6
			GOTO ERRORHANDLER
		END


	DELETE	ADO
	FROM	ArchiveDataOutNorthsideQCDDependent ADO
	WHERE	mapJobsID = @intJobsID
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 7
			GOTO ERRORHANDLER
		END


	--Insert the Records into the ArchiveTerm'd Table
	INSERT	INTO ArchiveDataOutNorthsideQCDSubscriber

	SELECT	*
	FROM	DataOutNorthsideQCDSubscriber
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
	INSERT	INTO ArchiveDataOutNorthsideQCDDependent

	SELECT	*
	FROM	DataOutNorthsideQCDDependent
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
			WHEN 2 THEN 'Error There was a Problem inserting termed records into DataOutNorthsideQCDSubscriber table.'
			WHEN 3 THEN 'Error There was a Problem inserting termed records into DataOutNorthsideQCDDependent table.'
			WHEN 4 THEN 'Error There was a Problem inserting records into DataOutNorthsideQCDSubscriberHistory table.'
			WHEN 5 THEN 'Error There was a Problem inserting records into DataOutNorthsideQCDDependentHistory table.'
			WHEN 6 THEN 'Error There was a Problem deleting records from ArchiveDataOutNorthsideQCDSubscriber table.'
			WHEN 7 THEN 'Error There was a Problem deleting records from ArchiveDataOutNorthsideQCDDependent table.'
			WHEN 8 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideQCDSubscriber table.'
			WHEN 9 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideQCDDependent table.'
			WHEN 10 THEN 'Encountered Unknown Problem.'
			WHEN 11 THEN 'Error There was a Problem Set TerminationDate for termed records.'
			WHEN 12 THEN 'Error There was a Problem Flag people that were termd more than 2 months ago.'
			WHEN 13 THEN 'Error There was a Problem Error the records that we have already sent as Termd.'
			WHEN 14 THEN 'Error There was a Problem Err the records that have the coverage end date before or equal the coverage begin date.'
			WHEN 15 THEN 'Error There was a Problem Err the dependent records that have subcriber records err out.'
			WHEN 16 THEN 'Error There was a Problem Set TerminationDate for termed records Dependent.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
