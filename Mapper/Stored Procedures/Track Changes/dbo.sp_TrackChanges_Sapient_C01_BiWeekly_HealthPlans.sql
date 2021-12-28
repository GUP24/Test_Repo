CREATE PROCEDURE stage.sp_TrackChanges_Sapient_C01_Biweekly_HealthPlans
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

Authors	:	Hung Bui			09/04/2002

History:	Hung Bui			09/04/2002		Created
			Hung Bui			01/09/2003		Modified	
												Removed Vision
			Hung Bui			01/14/2003		Modified
												Per Jamie's email
												"If there are Medical and Dental Stop Dates, 
												the Event Indicator should be "Delete" for that record."
			Thuy Bui			01/14/2003		Modified
												2004.3
												The only time that dependent record is mark as new is when
												the employee record is also new
			Thuy Bui			01/14/2003		Modified
												2004.5
												Update MedicalTerminationReason if MedicalStopDate is not null
												Update DentalTerminationReason if DentalStopDate is not null
												
Notes:		

Sample:

exec 	sp_TrackChanges_Sapient_C01_Biweekly_HealthPlans 18, 225, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE @intTestMode		int
	DECLARE @intFileLoadLogID			int

	SET 	@intEmployersID 	= 18
	SET 	@intJobsID 			= 225
	SET 	@intTestMode 		= 1
	SET 	@intFileLoadLogID	= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
--Flag the New Records with a N and Change Records with a C
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID,
									@vcAdditionalClause = '',
									@intAddBackTerm = 1,
									@intAddBackChange = 0


/**********************************************************************************************	
		Set Coverage End Date for termed records
**********************************************************************************************/
DECLARE	@varValue	varchar(255)
SET		@varValue = CAST(GETDATE() as varchar)
EXEC sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSapientC01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'MedicalStopDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '45',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


EXEC sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSapientC01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DentalStopDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '45',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '2',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


EXEC sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSapientC01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'MedicalStopDate',
									@intCoverageDate		= 2,
									@varCampusVersionTable	= '45',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


EXEC sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSapientC01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DentalStopDate',
									@intCoverageDate		= 2,
									@varCampusVersionTable	= '45',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '2',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


/*
UPDATE	DO
SET		[MedicalStopDate] = DATEADD(day, -1, PC.[CoverageBeginDate])
FROM	DataOutSapientC01 AS DO
		INNER JOIN Persons45 		AS P 	ON DO.[MapperID] = P.[MapperID]
		INNER JOIN PersonCoverage45 AS PC 	ON P.[PersonsID] = PC.[PersonsID]
		INNER JOIN camProducts 		AS PROD ON PC.[ProductsID] = PROD.[ProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordSource] = 'P'
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'
AND		PROD.[EmployerKey] = '1'					-- Medical


UPDATE	DO
SET		[DentalStopDate] = DATEADD(day, -1, PC.[CoverageBeginDate])
FROM	DataOutSapientC01 AS DO
		INNER JOIN Persons45 		AS P 	ON DO.[MapperID] = P.[MapperID]
		INNER JOIN PersonCoverage45 AS PC 	ON P.[PersonsID] = PC.[PersonsID]
		INNER JOIN camProducts 		AS PROD ON PC.[ProductsID] = PROD.[ProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordSource] = 'P'
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'
AND		PROD.[EmployerKey] = '2'					-- Dental


UPDATE	DO
SET		[MedicalStopDate] = DATEADD(day, -1, DC.[CoverageBeginDate])
FROM	DataOutSapientC01 AS DO
		INNER JOIN Dependents45 		AS D 	ON 	DO.[MapperID] 			= D.[MapperID]
		INNER JOIN Persons45 			AS P 	ON 	D.[PersonsID] 			= P.[PersonsID]
		INNER JOIN PersonCoverage45 	AS PC 	ON 	P.[PersonsID] 			= PC.[PersonsID]
		INNER JOIN DependentCoverage45 	AS DC 	ON 	D.[DependentsID] 		= DC.[DependentsID]
												AND PC.[PersonsCoverageID] 	= DC.[PersonsCoverageID]
		INNER JOIN camProducts 			AS PROD ON 	PC.[ProductsID] 		= PROD.[ProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordSource] = 'D'
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'
AND		PROD.[EmployerKey] = '1'					-- Medical


UPDATE	DO
SET		[DentalStopDate] = DATEADD(day, -1, DC.[CoverageBeginDate])
FROM	DataOutSapientC01 AS DO
		INNER JOIN Dependents45 		AS D 	ON 	DO.[MapperID] 			= D.[MapperID]
		INNER JOIN Persons45 			AS P 	ON 	D.[PersonsID] 			= P.[PersonsID]
		INNER JOIN PersonCoverage45 	AS PC 	ON 	P.[PersonsID] 			= PC.[PersonsID]
		INNER JOIN DependentCoverage45 	AS DC 	ON 	D.[DependentsID] 		= DC.[DependentsID]
												AND PC.[PersonsCoverageID] 	= DC.[PersonsCoverageID]
		INNER JOIN camProducts 			AS PROD ON 	PC.[ProductsID] 		= PROD.[ProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordSource] = 'D'
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'
AND		PROD.[EmployerKey] = '2'					-- Dental
*/


/**********************************************************************************************	
--		Flag records to delete if MedicalStopDate or DentalStopDate is not null
**********************************************************************************************/
UPDATE	DO
SET		[ActionFlag] = 'T'
FROM	DataOutSapientC01 AS DO
WHERE	[mapJobsID] = @intJobsID
AND		(
			[MedicalStopDate] 	IS NOT NULL OR
			[DentalStopDate] 	IS NOT NULL 
		)


/**********************************************************************************************	
--		Flag records to delete if MedicalStartDate and MedicalStopDate are not nulls but
--		DentalStartDate and DentalStopDate are nulls
**********************************************************************************************/
/*
UPDATE	DO
SET		[ActionFlag] = 'T'
FROM	DataOutSapientC01 AS DO
WHERE	[mapJobsID] = @intJobsID
AND		(
		[MedicalStartDate] 	IS NOT NULL AND
		[MedicalStopDate] 	IS NOT NULL AND
		[DentalStartDate] 	IS NULL AND
		[DentalStopDate] 	IS NULL 
		)
*/


/**********************************************************************************************	
--		Flag records to delete if MedicalStartDate and MedicalStopDate are nulls but
--		DentalStartDate and DentalStopDate are not nulls
**********************************************************************************************/
/*
UPDATE	DO
SET		[ActionFlag] = 'T'
FROM	DataOutSapientC01 AS DO
WHERE	[mapJobsID] = @intJobsID
AND		(
		[MedicalStartDate] 	IS NULL AND
		[MedicalStopDate] 	IS NULL AND
		[DentalStartDate] 	IS NOT NULL AND
		[DentalStopDate] 	IS NOT NULL 
		)
*/


/**********************************************************************************************	
--		Err records if MedicalStartDate and DentalStartDate are nulls
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutSapientC01 AS DO
WHERE	[mapJobsID] = @intJobsID
AND		(
			[MedicalStartDate] 	IS NULL AND
			[DentalStartDate] 	IS NULL 
		)
-- AND		DO.[ActionFlag] = 'T'


/**********************************************************************************************	
--		Flag people that were sent as 'Delete' once before
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutSapientC01 AS DO
		INNER JOIN ArchiveDataOutSapientC01History AS ADOH
			ON ADOH.[mapJobsID] = DO.[mapJobsID]
			AND ADOH.[MapperID] = DO.[MapperID]
			AND ISNULL(ADOH.[ActionFlag], '') = ISNULL(DO.[ActionFlag], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


/**********************************************************************************************	
--		Flag the Employee record as change if only the dependent record(s) has/have changed
**********************************************************************************************/
UPDATE	DO2
SET		ActionFlag = 'C'
FROM	DataOutSapientC01 AS DO1
		INNER JOIN DataOutSapientC01 AS DO2
			ON DO1.PersonsID = DO2.PersonsID
WHERE	DO1.mapJobsID = @intJobsID
AND		DO1.RecordSource = 'D'
AND		DO1.ActionFlag IS NOT NULL
AND		DO1.ErrorFlag IS NULL
AND		DO2.RecordSource = 'P'
AND		DO2.ActionFlag IS NULL


/**********************************************************************************************	
		Flag the Dependent record as change if it is currently mark as new but the Employee 
		record is not new
**********************************************************************************************/
UPDATE	DOD
SET		[ActionFlag] = 'C'
FROM	DataOutSapientC01 AS DOD
		INNER JOIN DataOutSapientC01 AS DOP
			ON 	DOP.[RecordSource]		= 'P'
			AND	(
					DOP.[ActionFlag] 	IS NULL OR
					DOP.[ActionFlag] 	= 'C'
				)
			AND	DOP.[PersonsMapperID] 	= DOD.[PersonsMapperID]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[RecordSource] = 'D'
AND		ISNULL(DOD.[ActionFlag], '') IN ('I', 'N')


-- Set EventIndicator to appropriate value
UPDATE	DO
SET		EventIndicator = 
			CASE ActionFlag
				WHEN 'N' THEN 'Add'
				WHEN 'I' THEN 'Add'
				WHEN 'C' THEN 'Change'
				WHEN 'T' THEN 'Delete'
				ELSE ActionFlag
			END
FROM	DataOutSapientC01 AS DO
WHERE	mapJobsID = @intJobsID


/**********************************************************************************************	
		Update MedicalTerminationReason if MedicalStopDate is not null
**********************************************************************************************/
UPDATE	DO
SET		[MedicalTerminationReason] = Event.[EventName]
FROM	DataOutSapientC01 AS DO
		INNER JOIN PersonCoverage45 AS PC
			ON	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 	PROD.[EmployerKey]	=	'1'					--	Medical
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
		INNER JOIN cameeEvents AS Event
			ON 	Event.[eeEventsID]	=	PC.[eeEventID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[MedicalStopDate] IS NOT NULL


/**********************************************************************************************	
		Update DentalTerminationReason if DentalStopDate is not null
**********************************************************************************************/
UPDATE	DO
SET		[DentalTerminationReason] = Event.[EventName]
FROM	DataOutSapientC01 AS DO
		INNER JOIN PersonCoverage45 AS PC
			ON	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 	PROD.[EmployerKey]	=	'2'					--	Medical
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
		INNER JOIN cameeEvents AS Event
			ON 	Event.[eeEventsID]	=	PC.[eeEventID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[DentalStopDate] IS NOT NULL


/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/
EXEC dbo.sp_br_ArchiveDataOut	@intEmployersID, 
								@intJobsID,
								@intTestMode,
								@intLogHistory = 1,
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
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
