CREATE PROCEDURE stage.sp_TrackChanges_RelatedPartners_C05_Spectera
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

Authors	:	Hung Bui		02/17/2003		

History:	Hung Bui		02/17/2003		Created
			Hung Bui		04/03/2003		Modified
											Use DC.[CoverageEndDate] for Termination Date
											If DC.[TerminationDate] > PC.[TerminationDate]
											use PC.[TerminationDate]

Notes:		

Sample:

exec 	sp_TrackChanges_RelatedPartners_C05_Spectera 35, 355, 1, -1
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
	SET @intJobsID 				= 355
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
									@vcAdditionalClause = '',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 0


/**********************************************************************************************	
--		Set Coverage End Date for termed records, Subscriber
**********************************************************************************************/
UPDATE 	DO
SET 	[TerminationDate] = DATEADD(day, -1, PC.[CoverageBeginDate])
FROM	DataOutRelatedPartnersC05SpecteraSubscriber DO
		INNER JOIN PersonCoverage45 AS PC
			ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		CAST(PROD.[EmployerKey] AS int) = 3			-- Vision
AND		PC.[CoverageBeginDate] IS NOT NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


/**********************************************************************************************	
--		Set Coverage End Date for termed records, Dependent
**********************************************************************************************/
UPDATE 	DO
-- SET 	[TerminationDate] = DATEADD(day, -1, DC.[CoverageBeginDate])
SET 	[TerminationDate] = DC.[CoverageEndDate]
FROM	DataOutRelatedPartnersC05SpecteraDependent DO
		INNER JOIN PersonCoverage45 AS PC
			ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN Dependents45	AS D			
			ON D.[PersonsID] = PC.[PersonsID]
		INNER JOIN DependentCoverage45 AS DC 	
			ON DC.[DependentsID] = D.[DependentsID]
			AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		CAST(PROD.[EmployerKey] AS int) = 3			-- Vision
AND		DC.[CoverageBeginDate] IS NOT NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END


/**********************************************************************************************	
		If DC.[TerminationDate] > PC.[TerminationDate], use PC.[TerminationDate]
**********************************************************************************************/
UPDATE 	DOD
SET 	[TerminationDate] = DOP.[TerminationDate]
FROM	DataOutRelatedPartnersC05SpecteraSubscriber DOP
		INNER JOIN DataOutRelatedPartnersC05SpecteraDependent AS DOD
			ON DOD.[PersonsMapperID] = DOP.[PersonsMapperID]
WHERE 	DOP.[mapJobsID] = @intJobsID
AND		DOP.[TerminationDate] IS NOT NULL
AND		DOD.[TerminationDate] IS NOT NULL
AND		CAST(ISNULL(DOD.[TerminationDate], '') AS datetime) > CAST(ISNULL(DOP.[TerminationDate], '') AS datetime)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11
		GOTO ERRORHANDLER
	END


--Change the Date Format for the Records that were added
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutRelatedPartnersC05SpecteraSubscriber', 'TerminationDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutRelatedPartnersC05SpecteraDependent', 	'TerminationDate',	112


/*********************************************
		CoverageEndDate
		If CoverageEndDate >= sysdate then continue 
		to include this record until 
		CoverageEndDate = sysdate
		If CoverageEndDate < sysdate then include 
		this record only once.
*********************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutRelatedPartnersC05SpecteraSubscriber AS DO
		INNER JOIN ArchiveDataOutRelatedPartnersC05SpecteraSubscriberHistory AS ADOH
			ON ADOH.[MapperID] = DO.[MapperID]
			AND ISNULL(ADOH.[TerminationDate], '') = ISNULL(DO.[TerminationDate], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[TerminationDate] IS NOT NULL
AND		CONVERT(varchar, CAST(ISNULL(DO.[TerminationDate], '') AS datetime), 101) <= CONVERT(varchar, GETDATE(), 101) 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END


UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutRelatedPartnersC05SpecteraDependent AS DO
		INNER JOIN ArchiveDataOutRelatedPartnersC05SpecteraDependentHistory AS ADOH
			ON ADOH.[MapperID] = DO.[MapperID]
			AND ISNULL(ADOH.[TerminationDate], '') = ISNULL(DO.[TerminationDate], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[TerminationDate] IS NOT NULL
AND		CONVERT(varchar, CAST(ISNULL(DO.[TerminationDate], '') AS datetime), 101) <= CONVERT(varchar, GETDATE(), 101) 


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
	END


/*********************************************
		CoverageEndDate
		If CoverageEndDate >= sysdate then continue 
		to include this record until 
		CoverageEndDate = sysdate
		If CoverageEndDate < sysdate then include 
		this record only once.
*********************************************/
UPDATE	DO
SET		[ActionFlag] = 'TE'
FROM	DataOutRelatedPartnersC05SpecteraSubscriber AS DO
		INNER JOIN ArchiveDataOutRelatedPartnersC05SpecteraSubscriberHistory AS ADOH
			ON ADOH.[MapperID] = DO.[MapperID]
			AND ISNULL(ADOH.[TerminationDate], '') = ISNULL(DO.[TerminationDate], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'T'
AND		DO.[TerminationDate] IS NOT NULL
AND		CONVERT(varchar, CAST(ISNULL(DO.[TerminationDate], '') AS datetime), 101) >= CONVERT(varchar, GETDATE(), 101) 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END


UPDATE	DO
SET		[ActionFlag] = 'TD'
FROM	DataOutRelatedPartnersC05SpecteraDependent AS DO
		INNER JOIN ArchiveDataOutRelatedPartnersC05SpecteraDependentHistory AS ADOH
			ON ADOH.[MapperID] = DO.[MapperID]
			AND ISNULL(ADOH.[TerminationDate], '') = ISNULL(DO.[TerminationDate], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'T'
AND		DO.[TerminationDate] IS NOT NULL
AND		CONVERT(varchar, CAST(ISNULL(DO.[TerminationDate], '') AS datetime), 101) >= CONVERT(varchar, GETDATE(), 101) 


IF @@ERROR != 0 
	BEGIN
		SET @intError = 13
		GOTO ERRORHANDLER
	END


/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
--		Log the Changes if we are not running in Test Mode
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/
EXEC	dbo.sp_br_ArchiveDataOut	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@intTestMode 			= @intTestMode,
									@intLogHistory			= 1,
									@intLogErrorsToArchive	= 1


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
			WHEN 1 THEN 'Error There was a Problem Set Coverage End Date for termed records, Subscriber.'
			WHEN 2 THEN 'Error There was a Problem Set Coverage End Date for termed records, Dependent.'
			WHEN 3 THEN 'Error There was a Problem Erring Subscriber records.'
			WHEN 4 THEN 'Error There was a Problem Erring Dependent records.'
			WHEN 5 THEN 'Error There was a Problem Inserting New Record into the History Table, Subscriber.'
			WHEN 6 THEN 'Error There was a Problem Inserting New Record into the History Table, Dependent.'
			WHEN 7 THEN 'Error There was a Problem Deleting Record from the Table, Subscriber.'
			WHEN 8 THEN 'Error There was a Problem Deleting Record from the Table, Dependent.'
			WHEN 9 THEN 'Error There was a Problem Inserting Record into Archive Table, Subscriber.'
			WHEN 10 THEN 'Error There was a Problem Inserting Record into Archive Table, Dependent.'
			WHEN 11 THEN 'Error There was a Problem Updating TerminationDate, Dependent.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
