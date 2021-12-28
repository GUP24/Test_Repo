CREATE PROCEDURE stage.sp_TrackChanges_Sapient_C04_Unum
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes for Sapient C04 Unum file


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui				05/07/2003

History:	Hung Bui				05/07/2003	Created

			Thuy Bui				10/15/2003	Modified
												Version 2003.8
												Adding back termination record once.

Notes:		

Sample:

exec 	sp_TrackChanges_Sapient_C04_Unum	18, 229, 1, -1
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

	SET @intEmployersID 		= 18
	SET @intJobsID 				= 229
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
									@vcAdditionalClause	= ' AND ISNULL(B.[PolicyNumber], '''') = ISNULL(A.[PolicyNumber], '''') ',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 0


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
		Set Coverage End Date for termed records
**********************************************************************************************/
UPDATE	DO
SET		[TerminationDate6] = DATEADD(day, -1, PC.[CoverageBeginDate])
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC 	ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD 						ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT						ON OPT.[OptionsID] = PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[PolicyNumber] = '568567'
AND		PROD.[EmployerKey] = '6'
AND		ISNULL(DO.[OptionBAFFCode6], '') != ISNULL(OPT.[EmployerKey], '')
AND		OPT.[EmployerKey] = '99'

							

UPDATE	DO
SET		[TerminationDate13] = DATEADD(day, -1, PC.[CoverageBeginDate])
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC 	ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD 						ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT						ON OPT.[OptionsID] = PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[PolicyNumber] = '568567'
AND		PROD.[EmployerKey] = '13'
AND		ISNULL(DO.[OptionBAFFCode13], '') != ISNULL(OPT.[EmployerKey], '')
AND		OPT.[EmployerKey] = '99'
							

UPDATE	DO
SET		[EEBenefitTerminationDate] = DATEADD(day, -1, PC.[CoverageBeginDate])
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC 	ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD 						ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT						ON OPT.[OptionsID] = PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[PolicyNumber] = '568568'
AND		PROD.[EmployerKey] = '14'
AND		ISNULL(DO.[OptionBAFFCode14], '') != ISNULL(OPT.[EmployerKey], '')
AND		OPT.[EmployerKey] = '99'
							

UPDATE	DO
SET		[SpouseBenefitTerminationDate] = DATEADD(day, -1, PC.[CoverageBeginDate])
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC 	ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD 						ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT						ON OPT.[OptionsID] = PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[PolicyNumber] = '568568'
AND		PROD.EmployerKey = '16'
AND		ISNULL(DO.[OptionBAFFCode16], '') != ISNULL(OPT.[EmployerKey], '')
AND		OPT.[EmployerKey] = '99'
							

UPDATE	DO
SET		[ChildBenefitTerminationDate] = DATEADD(day, -1, PC.[CoverageBeginDate])
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC 	ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD 						ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT						ON OPT.[OptionsID] = PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[PolicyNumber] = '568568'
AND		PROD.EmployerKey = '18'
AND		ISNULL(DO.[OptionBAFFCode18], '') != ISNULL(OPT.[EmployerKey], '')
AND		OPT.[EmployerKey] = '99'
							

UPDATE	DO
SET		[TerminationDate] = [dbo].[mapMaxDate]([TerminationDate6], [TerminationDate13])
FROM	DataOutSapientC04LifeLTDUnum AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[PolicyNumber] = '568567'
							

/**********************************************************************************************	
		Only send termination record once
**********************************************************************************************/
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ArchiveDataOutSapientC04LifeLTDUnum AS ADO
			ON 	ADO.[MapperID] 						= 	DO.[MapperID]
			AND	ADO.[PolicyNumber] 					= 	DO.[PolicyNumber]
			AND	ADO.[TerminationDate] 				IS NOT NULL
			AND	ISNULL(ADO.[TerminationDate], '') 	= 	ISNULL(DO.[TerminationDate], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[TerminationDate] IS NOT NULL


UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN ArchiveDataOutSapientC04LifeLTDUnumHistory AS ADOH
			ON 	ADOH.[MapperID] 					= 	DO.[MapperID]
			AND	ADOH.[PolicyNumber] 				= 	DO.[PolicyNumber]
			AND	ADOH.[TerminationDate] 				IS NOT NULL
			AND	ISNULL(ADOH.[TerminationDate], '') 	= 	ISNULL(DO.[TerminationDate], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[TerminationDate] IS NOT NULL


/**********************************************************************************************	
		Only send termination for detail record
**********************************************************************************************/
UPDATE	DO
SET		ErrorFlag = 2
FROM	DataOutSapientC04LifeLTDUnum AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[ProcessOrder] != '4'
AND		DO.[ErrorFlag] IS NULL


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'TerminationDate', 				110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'TerminationDate6', 				110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'TerminationDate13', 				110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'EEBenefitTerminationDate', 		110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'SpouseBenefitTerminationDate', 	110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'ChildBenefitTerminationDate', 	110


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
