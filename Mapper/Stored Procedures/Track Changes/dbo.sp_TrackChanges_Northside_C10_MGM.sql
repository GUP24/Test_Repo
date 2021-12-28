CREATE PROCEDURE stage.sp_TrackChanges_Northside_C10_MGM
	(	
		@intEmployersID		as int,
		@intJobsID 			as int,
		@intTestMode 		as int,
		@intFileLoadLogID	as int
	)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Weekly SBS COBRA New Hires Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			11/26/2002

History:	Hung Bui			11/26/2002		Created
			Hung Bui			02/18/2003		Modified
												Add additional conditions to track changes
			Thuy Bui			11/18/2004		Remove BeneficiaryFirstName, BeneficiaryLastName, and 
												BeneficiaryRelationship from @varAdditionalClause. They are no longer
												reported to carrier.
			Thuy Bui			12/07/2004		Roll back 11/18/2004 changes.
												We will now err out the beneficiary (i.e. non 'SELF' record).
			Thuy Bui			07/18/2006		Do not send 2 records, 1 term and 1 non term if they both have the same
												CoverageEndDate.
Notes:		

Sample:

exec 	sp_TrackChanges_Northside_C10_MGM	24, 246, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

DECLARE @varAdditionalClause	varchar(500)
/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 24
	SET @intJobsID 				= 246
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
--Flag the New Records with a N
*********************************************/
SET @varAdditionalClause = ' 
								AND (ISNULL(A.[BeneficiaryFirstName], '''') + 
									ISNULL(A.[BeneficiaryLastName], '''') + 
									ISNULL(A.[BeneficiaryRelationship], '''')) = 
								(ISNULL(B.[BeneficiaryFirstName], '''') + 
									ISNULL(B.[BeneficiaryLastName], '''') + 
									ISNULL(B.[BeneficiaryRelationship], '''')) 
							'

EXEC sp_Change_Mark_New_Records		@intEmployersID,
									@intJobsID,
									@vcAdditionalClause = @varAdditionalClause,
									@intAddBackTerm		= 1,
									@intAddBackChange	= 0


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/*********************************************
		Remove change record that is not really changed
		because of the Option Name & Level Name combination
*********************************************/
UPDATE	DO
SET		[ActionFlag] =
			CASE
				WHEN PATINDEX('%' + RTRIM(ADO.[OptionName]) + '%', RTRIM(DO.[OptionName])) > 0 THEN NULL
				ELSE DO.[ActionFlag]
			END
FROM	DataOutNorthsideC10MGM AS DO
		INNER JOIN ArchiveDataOutNorthsideC10MGM AS ADO
			ON 	ADO.[MapperID] = DO.[MapperID]
			AND	ADO.[OptionName] != DO.[OptionName]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'C'


/*********************************************
		Remove T record that has another record
		with similar Option Name
*********************************************/
UPDATE	DOT
SET		[ErrorFlag] = 
			CASE
				WHEN PATINDEX('%' + RTRIM(DOT.[OptionName]) + '%', RTRIM(DO.[OptionName])) > 0 THEN '1'
				ELSE DO.[ErrorFlag]
			END
FROM	DataOutNorthsideC10MGM AS DO
		INNER JOIN DataOutNorthsideC10MGM AS DOT
			ON 	DOT.[MapperID] 		= 	DO.[MapperID]
			AND	DOT.[OptionName] 	!= 	DO.[OptionName]
			AND	DOT.[ActionFlag] 	= 	'T'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		(
			DO.[ActionFlag] IS NULL OR
			DO.[ActionFlag] != 'T'
		)


/*********************************************
		Remove T record that has another record
		new record with the same Option Name
*********************************************/
UPDATE	DOT
SET		[ErrorFlag] = 
			CASE
				WHEN PATINDEX('%' + RTRIM(DOT.[OptionName]) + '%', RTRIM(DO.[OptionName])) > 0 THEN '2'
				ELSE DO.[ErrorFlag]
			END
FROM	DataOutNorthsideC10MGM AS DO
		INNER JOIN DataOutNorthsideC10MGM AS DOT
			ON 	DOT.[MapperID] 		= 	DO.[MapperID]
			AND	DOT.[OptionName] 	= 	DO.[OptionName]
			AND	DOT.[ActionFlag] 	= 	'T'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		(
			DO.[ActionFlag] IS NULL OR
			DO.[ActionFlag] = 'N'
		)


/*********************************************
--Flag the Termed Records with a T
*********************************************/
/*
INSERT	INTO DataOutNorthsideC10MGM

SELECT
		ADO.[mapEmployersID],
		ADO.[mapJobsID],
		ADO.[mapFileLoadLogID],
		-- [RecordID],
		ADO.[PersonsID],
		ADO.[PersonsMapperID],
		ADO.[DependentsMapperID],
		ADO.[MapperID],
		ADO.[FirstName],
		ADO.[LastName],
		ADO.[SSN],
		ADO.[Address],
		ADO.[Address2],
		ADO.[City],
		ADO.[State],
		ADO.[Zip],
		ADO.[WorkPhone],
		ADO.[DateOfBirth],
		ADO.[eeGenderID],
		ADO.[eeMaritalStatusID],
		ADO.[HireDate],
		ADO.[OccupationCode],
		ADO.[BasicAnnualEarnings],
		ADO.[eePersonStatusID],
		ADO.[NoOfHoursWorkedPerWeek],
		ADO.[OrgField1ID],
		ADO.[CoverageBeginDate],
		ADO.[CoverageEndDate],
		ADO.[BeneficiaryFirstName],
		ADO.[BeneficiaryLastName],
		ADO.[BeneficiaryRelationship],
		ADO.[BeneficiaryAge],
		ADO.[PercentAllocation],
		ADO.[Status],
		ADO.[OptionName],
		ADO.[CoverageLevelName],
		ADO.[MonthlyBenefitSelected],
		ADO.[MonthlyPremium],
		ADO.[NoOfPayCycle],
		ADO.[ErrorFlag],
		'T'

FROM	ArchiveDataOutNorthsideC10MGM AS ADO
		LEFT JOIN DataOutNorthsideC10MGM AS DO
			ON DO.[mapJobsID] = ADO.[mapJobsID]
			AND DO.[MapperID] = ADO.[MapperID]
		AND (ISNULL(DO.[BeneficiaryFirstName], '''') + 
				ISNULL(DO.[BeneficiaryLastName], '''') + 
				ISNULL(DO.[BeneficiaryRelationship], '''')) = 
			(ISNULL(ADO.[BeneficiaryFirstName], '''') + 
			ISNULL(ADO.[BeneficiaryLastName], '''') + 
			ISNULL(ADO.[BeneficiaryRelationship], ''''))
WHERE	ADO.[mapJobsID] = @intJobsID
AND		DO.[PersonsMapperID] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END
*/

/**********************************************************************************************	
--		Set Coverage End Date for termed records
**********************************************************************************************/
-- Medical
/*
UPDATE 	DO
SET 	[CoverageEndDate] = DATEADD(day, -1, PC.[CoverageBeginDate])
FROM	DataOutNorthsideC10MGM DO
		INNER JOIN PersonCoverage45 AS PC
			ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		CAST(PROD.[EmployerKey] AS int) = 55			-- Income Replacement
AND		PC.[CoverageBeginDate] IS NOT NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC10MGM', 'CoverageEndDate', 	101
*/

DECLARE	@varValue	varchar(255)
SET		@varValue = CAST(GETDATE() as varchar)

exec 	sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutNorthsideC10MGM',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'CoverageEndDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '50',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '55',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 101
							

/**********************************************************************************************	
		Err the records that we have already sent as Termd
**********************************************************************************************/
UPDATE	DO
SET		ErrorFlag = 3
FROM	DataOutNorthsideC10MGM DO
		INNER JOIN ArchiveDataOutNorthsideC10MGMHistory ADOH
			ON DO.MapperID = ADOH.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.[ActionFlag] LIKE 'T%'
AND		DO.ErrorFlag IS NULL
AND		(
		DATEDIFF(d, CAST(DO.CoverageEndDate as datetime), CAST(ADOH.CoverageEndDate as datetime)) = 0
		AND	DO.CoverageEndDate IS NOT NULL
		AND	ADOH.CoverageEndDate IS NOT NULL
		)
		
IF @@ERROR != 0 
	BEGIN
		SET @intError = 8
		GOTO ERRORHANDLER
	END
	

UPDATE	DO
SET		ErrorFlag = 3
FROM	DataOutNorthsideC10MGM DO
		INNER JOIN ArchiveDataOutNorthsideC10MGM ADO
			ON ADO.[MapperID] = DO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] LIKE 'T%'
AND		DO.ErrorFlag IS NULL
AND		(
		DATEDIFF(d, CAST(DO.CoverageEndDate as datetime), CAST(ADO.CoverageEndDate as datetime)) = 0
		AND	DO.CoverageEndDate IS NOT NULL
		AND	ADO.CoverageEndDate IS NOT NULL
		)
		
IF @@ERROR != 0 
	BEGIN
		SET @intError = 9
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
		Err the records that we have already sent as Termd
**********************************************************************************************/
UPDATE	DOT
SET		ErrorFlag = 4
FROM	DataOutNorthsideC10MGM DOT
		INNER JOIN DataOutNorthsideC10MGM DO	ON 	DO.mapJobsID	= DOT.mapJobsID
												AND	DO.MapperID 	= DOT.MapperID
												AND	ISNULL(DO.[ActionFlag], '') NOT LIKE 'T%'
												AND	(
														DATEDIFF(d, CAST(DOT.CoverageEndDate as datetime), CAST(DO.CoverageEndDate as datetime)) = 0
														AND	DO.CoverageEndDate IS NOT NULL
														AND	DOT.CoverageEndDate IS NOT NULL
													)
WHERE	DOT.mapJobsID = @intJobsID
AND		ISNULL(DOT.[ActionFlag], '') LIKE 'T%'
AND		DOT.ErrorFlag IS NULL
		
IF @@ERROR != 0 
	BEGIN
		SET @intError = 8
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive 	= 1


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
			WHEN 2 THEN 'Error There was a Problem inserting termed records into DataOutNorthsideC10MGM table.'
			WHEN 3 THEN 'Error There was a Problem inserting termed records into DataOutNorthsideQCDDependent table.'
			WHEN 4 THEN 'Error There was a Problem inserting records into DataOutNorthsideC10MGMHistory table.'
			WHEN 5 THEN 'Error There was a Problem inserting records into DataOutNorthsideQCDDependentHistory table.'
			WHEN 6 THEN 'Error There was a Problem deleting records from ArchiveDataOutNorthsideC10MGM table.'
			WHEN 7 THEN 'Error There was a Problem deleting records from ArchiveDataOutNorthsideQCDDependent table.'
			WHEN 8 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideC10MGM table.'
			WHEN 9 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideQCDDependent table.'
			WHEN 10 THEN 'Encountered Unknown Problem.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
