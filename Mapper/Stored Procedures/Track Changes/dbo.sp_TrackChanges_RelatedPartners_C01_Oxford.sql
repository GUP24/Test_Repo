CREATE PROCEDURE stage.sp_TrackChanges_RelatedPartners_C01_Oxford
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

Authors	:	Hung Bui		02/13/2003		

History:	Hung Bui		02/13/2003		Created
			Hung Bui		04/10/2003		Modified
											Add back term
			Thuy Bui		08/20/2003		Modified
											Version 2003.7
			Thuy Bui		01/12/2004		Modified
											Version 2004.1
			
Notes:		

Sample:

exec 	sp_TrackChanges_RelatedPartners_C01_Oxford 35, 348, 1, -1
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
	SET @intJobsID 				= 348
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


/*********************************************
		Set SubscriberTerminationDate for Term records to
		PC.[CoverageBeginDate] - 1 day
*********************************************/
UPDATE	DO
SET		[SubscriberTerminationDate] = DATEADD(day, -1, PC.[CoverageBeginDate])
FROM	DataOutRelatedPartnersC01OxfordSubscriber AS DO
		INNER JOIN Persons45 P 
			ON P.[MapperID] = DO.[PersonsMapperID]
		INNER JOIN PersonCoverage45 PC	
			ON PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts PROD 
			ON PROD.[ProductsID] = PC.[ProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordType] = 'E'
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'T'
AND		PROD.[EmployerKey] = '1'
AND		PC.[CoverageBeginDate] IS NOT NULL


UPDATE	DO
SET		[DependentTerminationDate] = DATEADD(day, -1, DC.[CoverageBeginDate]),
		[DependetnDisenrollReasonCode] = 'ME16'
FROM	DataOutRelatedPartnersC01OxfordSubscriber AS DO
		INNER JOIN Persons45 P 
			ON P.[MapperID] = DO.[PersonsMapperID]
		INNER JOIN PersonCoverage45 PC	
			ON PC.[PersonsID] = P.[PersonsID]
		INNER JOIN Dependents45	D	
			ON D.[PersonsID] = P.[PersonsID]
		INNER JOIN DependentCoverage45 DC 
			ON 	DC.[DependentsID] 		= D.[DependentsID]
			AND DC.[PersonsCoverageID] 	= PC.[PersonsCoverageID]
		INNER JOIN camProducts PROD 
			ON PROD.[ProductsID] = PC.[ProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordType] = 'D'
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'T'
AND		PROD.[EmployerKey] = '1'
AND		DC.[CoverageBeginDate] IS NOT NULL


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutRelatedPartnersC01OxfordSubscriber', 'SubscriberTerminationDate', 	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutRelatedPartnersC01OxfordSubscriber', 'DependentTerminationDate', 	112


/*********************************************
		ContractSpecificChange Flag
*********************************************/
UPDATE	DO
SET		[ContractSpecificChangeFlag] = 'Y',
		[ContractSpecificCodeDate] = DO.[SubscriberEffectiveDate]
FROM	DataOutRelatedPartnersC01OxfordSubscriber AS DO
		INNER JOIN ArchiveDataOutRelatedPartnersC01OxfordSubscriber AS ADO
			ON ADO.[MapperID] = DO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'C'
AND		ISNULL(DO.[ContractSpecificPackageCode], '') != ISNULL(ADO.[ContractSpecificPackageCode], '')


/*********************************************
		BillingGroupCodeChange Flag
*********************************************/
UPDATE	DO
SET		[BillingGroupCodeChangeFlag] = 'Y',
		[BillingGroupCodeDate] = DO.[SubscriberEffectiveDate]
FROM	DataOutRelatedPartnersC01OxfordSubscriber AS DO
		INNER JOIN ArchiveDataOutRelatedPartnersC01OxfordSubscriber AS ADO
			ON ADO.[MapperID] = DO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'C'
AND		ISNULL(DO.[BillingGroupCode], '') != ISNULL(ADO.[BillingGroupCode], '')


/*********************************************
		ProcessingCode
*********************************************/
UPDATE	DO
SET		[ActionFlag] = 'T'
FROM	DataOutRelatedPartnersC01OxfordSubscriber AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		(
			DO.[SubscriberTerminationDate] 	IS NOT NULL OR
			DO.[DependentTerminationDate] 	IS NOT NULL 
		)
AND		ISNULL([ActionFlag], '') != 'T'
		

UPDATE	DO
SET		[ProcessingCode] = 
			CASE
				WHEN DO.[ActionFlag] IN ('I', 'N') 	THEN 'A'
				WHEN DO.[ActionFlag] = 'T' 			THEN 'T'
				WHEN DO.[ActionFlag] = 'C' 			THEN 'C'
				ELSE 'N'
			END
FROM	DataOutRelatedPartnersC01OxfordSubscriber AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL


UPDATE	DO
SET		[ProcessingCode] = 'T'
FROM	DataOutRelatedPartnersC01OxfordSubscriber AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		(
			DO.[SubscriberTerminationDate] 	IS NOT NULL OR
			DO.[DependentTerminationDate] 	IS NOT NULL 
		)
AND		DO.[ProcessingCode] != 'T'


/*********************************************
		Send Term records only once
*********************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutRelatedPartnersC01OxfordSubscriber AS DO
		INNER JOIN ArchiveDataOutRelatedPartnersC01OxfordSubscriberHistory AS ADOH
			ON ADOH.[MapperID] = DO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'T'
AND		ADOH.[ActionFlag] = 'T'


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
