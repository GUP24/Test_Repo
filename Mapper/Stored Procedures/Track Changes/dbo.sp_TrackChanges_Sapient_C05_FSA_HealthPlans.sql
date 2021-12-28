CREATE PROCEDURE stage.sp_TrackChanges_Sapient_C05_FSA_HealthPlans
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

Authors	:	Hung Bui			09/06/2002

History:	Hung Bui			09/06/2002		Created
			Hung Bui			01/03/2003
			Thuy Bui			09/04/2003		Modified
												1. Make it more standard. Now using sp_br_ArchiveDataOut,
												2. Remove EventIndicator, EffectiveDate, and LifeEvent
													from CompareChanges
			Thuy Bui			01/19/2004		Modified
												Change track changes to record with ActionFlag = 'C' only

Notes:		

Sample:

exec 	sp_TrackChanges_Sapient_C05_FSA_HealthPlans 18, 226, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 18
	SET 	@intJobsID 			= 226
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
--Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									' 
									AND ISNULL(A.[ProductsID], '''') 	= ISNULL(B.[ProductsID], '''') 
									',
									1,
									0


/*********************************************
--Flag the Termed Records with a T
*********************************************/
/*
-- Termed PERSON records in Archive table that is not on this pull
UPDATE	ADO
SET		ActionFlag = 'T',
		EventIndicator = 'Delete'
FROM	ArchiveDataOutSapientC05HealthPlansFSA AS ADO
WHERE	MapperID IS NOT NULL
AND		MapperID NOT IN
(
SELECT	MapperID
FROM	DataOutSapientC05HealthPlansFSA
WHERE	MapperID IS NOT NULL
)

-- Termed PERSON records that Opt out of FSA
UPDATE	ADO
SET		ActionFlag = 'T',
		EventIndicator = 'Delete'
FROM	ArchiveDataOutSapientC05HealthPlansFSA AS ADO
		INNER JOIN DataOutSapientC05HealthPlansFSA AS DO
			ON DO.MapperID = ADO.MapperID
WHERE	ADO.MapperID IS NOT NULL
AND		(ADO.Product != '99'
		AND	DO.Product = '99')


-- Add termed records to this pull
INSERT	INTO DataOutSapientC05HealthPlansFSA

SELECT	mapEmployersID,					-- [mapEmployersID],
		mapJobsID,						-- [mapJobsID],
		mapFileLoadLogID,				-- [mapFileLoadLogID],
										-- [RecordID],
		[PersonsID],					-- [PersonsID],
		[PersonsMapperID],				-- [PersonsMapperID],
		[DependentsMapperID],			-- [DependentsMapperID],
		[MapperID],						-- [MapperID],
		[RecordSource],					-- [RecordSource],
		[ProductsID],					-- [ProductsID],
		[OptionsID],					-- [OptionsID],
		[SSN],							-- [SSN],
		[LastName],						-- [LastName],
		[FirstName],					-- [FirstName],
		[MiddleInitial],				-- [MiddleInitial],
		[DateOfBirth],					-- [DateOfBirth],
		[StreetAddress],				-- [StreetAddress],
		[StreetAddress2],				-- [StreetAddress2],
		[City],							-- [City],
		[State],						-- [State],
		[Zip],							-- [Zip],
		[Product],						-- [Product],
		[PerPayPeriodDeduction],		-- [PerPayPeriodDeduction],
		[AnnualDeduction],				-- [AnnualDeduction],
		[EventIndicator],				-- [EventIndicator],
		[EffectiveDate],				-- [EffectiveDate],
		[LifeEvent],					-- [LifeEvent]
		[ErrorFlag],					-- [ErrorFlag],
		[ActionFlag] 					-- [ActionFlag] 

FROM	ArchiveDataOutSapientC05HealthPlansFSA

WHERE	ActionFlag = 'T'
*/


-- Flag the Employee record as change if only the dependent record(s) has/have changed
UPDATE	DOS
SET		[ActionFlag] = 'C'
FROM	DataOutSapientC05HealthPlansFSA AS DOD
		INNER JOIN DataOutSapientC05HealthPlansFSA AS DOS
			ON 	DOS.[PersonsMapperID] = DOD.[PersonsMapperID]
			AND	DOS.[RecordSource] = 'P'
			AND	DOS.[ActionFlag] IS NULL
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[RecordSource] = 'D'
AND		DOD.[ActionFlag] = 'C'


-- Flag the Dependent record(s) as change if the employee record(s) has/have changed
UPDATE	DOD
SET		[ActionFlag] = 'C'
FROM	DataOutSapientC05HealthPlansFSA AS DOS
		INNER JOIN DataOutSapientC05HealthPlansFSA AS DOD
			ON 	DOD.[PersonsMapperID] = DOS.[PersonsMapperID]
			AND	DOD.[RecordSource] = 'D'
			AND	DOD.[ActionFlag] IS NULL
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[RecordSource] = 'P'
AND		DOS.[ActionFlag] = 'C'


-- Event Indicator for Employee Only
UPDATE	DO
SET		[EventIndicator] = 
			CASE [ActionFlag]
				WHEN 'N' THEN 'Add'
				WHEN 'I' THEN 'Add'
				WHEN 'C' THEN 'Change'
				WHEN 'T' THEN 'Delete'
				ELSE [ActionFlag]
			END
FROM	DataOutSapientC05HealthPlansFSA AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[RecordSource] = 'P'


-- EffectiveDate
UPDATE	DO
SET		[EffectiveDate] = 
			CASE ActionFlag
				WHEN 'N' THEN PC.[CoverageBeginDate]
				WHEN 'I' THEN PC.[CoverageBeginDate]
				WHEN 'C' THEN PC.[EventDate]
				WHEN 'T' THEN PC.[CoverageEndDate]
				ELSE NULL
			END,
		[LifeEvent] = 
			CASE ActionFlag
				WHEN 'N' THEN 'New Hire Event'
				WHEN 'I' THEN 'New Hire Event'
				WHEN 'C' THEN 
					CASE
						WHEN PC.[eeEventID] IN (29, 31, 35) THEN 'No QLE Reported'
						ELSE Evnt.[EventName]
					END
				WHEN 'T' THEN 'Termination'
				ELSE NULL
			END
FROM	DataOutSapientC05HealthPlansFSA AS DO
		INNER JOIN Persons45 AS P
			ON P.[MapperID] = DO.[PersonsMapperID]
		INNER JOIN PersonCoverage45 AS PC
			ON PC.PersonsID = P.PersonsID
			AND PC.[ProductsID] = DO.[ProductsID]
			AND PC.[OptionsID] = DO.[OptionsID]
		INNER JOIN cameeEvents AS Evnt
			ON Evnt.[eeEventsID] = PC.[eeEventID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordSource] = 'P'										-- Employee Only


-- Records that were marked as change but have coverage end date
-- should be marked as termination instead
UPDATE	DO
SET		[EventIndicator] = 'Delete',
		[EffectiveDate] = PC.[CoverageEndDate],
		[LifeEvent] = 'Termination',
		[ActionFlag] = 'T'
FROM	DataOutSapientC05HealthPlansFSA AS DO
		INNER JOIN Persons45 AS P
			ON P.[MapperID] = DO.[PersonsMapperID]
		INNER JOIN PersonCoverage45 AS PC
			ON PC.PersonsID = P.PersonsID
			AND PC.[ProductsID] = DO.[ProductsID]
			AND PC.[OptionsID] = DO.[OptionsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordSource] = 'P'										-- Employee Only
AND		PC.[CoverageEndDate] IS NOT NULL							-- Termination records only


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC05HealthPlansFSA', 'EffectiveDate',	101


/**********************************************************************************************	
--		Err the records that we have already sent as Termd
**********************************************************************************************/
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutSapientC05HealthPlansFSA DO
		INNER JOIN ArchiveDataOutSapientC05HealthPlansFSA ADOH
			ON 	ADOH.[MapperID] = DO.[MapperID]
			AND	ISNULL(ADOH.[EffectiveDate], '') = ISNULL(DO.[EffectiveDate], '')
			AND	ADOH.[ActionFlag] = 'T'
			AND	ADOH.[EffectiveDate] IS NOT NULL
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'T'
AND		DO.[EffectiveDate] IS NOT NULL


-- Err dependents of err employees
UPDATE	DOD
SET		ErrorFlag = 2
FROM	DataOutSapientC05HealthPlansFSA DOS
		INNER JOIN DataOutSapientC05HealthPlansFSA DOD
			ON 	DOD.[PersonsMapperID] = DOS.[PersonsMapperID]
			AND	DOD.[RecordSource] = 'D'
			AND	DOD.[ErrorFlag] IS NULL
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[ErrorFlag] = 1
AND		DOS.[RecordSource] = 'P'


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
								1,
								1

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
			WHEN 3 THEN 'Error There was a Problem populating the ArchiveDataOutSapientC05HealthPlansFSAHistory Tables'
			WHEN 4 THEN 'Error There was a Problem deleting the ArchiveDataOutSapientC05HealthPlansFSA Tables'
			WHEN 5 THEN 'Error There was a Problem populating the ArchiveDataOutSapientC05HealthPlansFSA Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
