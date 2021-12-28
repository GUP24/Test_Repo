CREATE PROCEDURE stage.sp_TrackChanges_Belcan_C02_DeltaDental
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Delta Dental Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		11/07/2002

History:	Hung Bui		03/12/2003		Modified Code
											Sec 6.2.1, it states that "Terminated records will be 
											included for the last 2 months after which those records 
											will be dropped from the feed."  
							
			Thuy Bui		09/03/2003		Modified
											1. Set ErrorFlag = Null when adding back term record
											2. Use sp_br_ArchiveDataOut to add back err records

			Thuy Bui		01/27/2005		Use standard sp_Change_Mark_New_Records & sp_TC_StampTermDate sp.
			
Notes:		

Sample:

exec 	sp_TrackChanges_Belcan_C02_DeltaDental 26, 259, 1, -1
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

	SET @intEmployersID 		= 26
	SET @intJobsID 				= 259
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


/*
-- Insert the Records into the DataOut Table
INSERT INTO DataOutBelcanC02DeltaDental
	(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[EmployeeSocialSecurityNumber],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[Sex],
		[BirthDate],
		[GroupNumber],
		[Address1],
		[Address2],
		[City],
		[State],
		[ZipCode],
		[ZipCodeExtension],
		[AreaCode],
		[PhoneNumber],
		[DentalType],
		[Premium],
		[ProviderNumber],
		[SplitFamily],
		[EffectiveDate],
		[Filler1],
		[COBRA],
		[DependentSocialSecurity],
		[RelationshipCode],
		[DependentStatus],
		[Filler2],
		[TerminationDate],
		[ErrorFlag],
		[ActionFlag] 
	)
	(
		SELECT	
				ADO.[mapEmployersID],
				ADO.[mapJobsID],
				ADO.[mapFileLoadLogID],
				--[RecordID],
				ADO.[PersonsID],
				ADO.[PersonsMapperID],
				ADO.[DependentsMapperID],
				ADO.[MapperID],
				ADO.[EmployeeSocialSecurityNumber],
				ADO.[LastName],
				ADO.[FirstName],
				ADO.[MiddleInitial],
				ADO.[Sex],
				ADO.[BirthDate],
				ADO.[GroupNumber],
				ADO.[Address1],
				ADO.[Address2],
				ADO.[City],
				ADO.[State],
				ADO.[ZipCode],
				ADO.[ZipCodeExtension],
				ADO.[AreaCode],
				ADO.[PhoneNumber],
				ADO.[DentalType],
				ADO.[Premium],
				ADO.[ProviderNumber],
				ADO.[SplitFamily],
				ADO.[EffectiveDate],
				ADO.[Filler1],
				ADO.[COBRA],
				ADO.[DependentSocialSecurity],
				ADO.[RelationshipCode],
				ADO.[DependentStatus],
				ADO.[Filler2],
				ADO.[TerminationDate],
				Null,
				'T'

		FROM	ArchiveDataOutBelcanC02DeltaDental AS ADO
				LEFT JOIN DataOutBelcanC02DeltaDental AS DO
					ON 	DO.[mapJobsID] 			= ADO.[mapJobsID]
					AND DO.[PersonsMapperID] 	= ADO.[PersonsMapperID]

		WHERE	ADO.[mapJobsID] = @intJobsID
		AND		DO.[PersonsMapperID] IS NULL
	)
*/


/**********************************************************************************************	
--		Set Coverage End Date for termed records, Subscriber
**********************************************************************************************/
/*
UPDATE 	DO
SET 	[TerminationDate] = DATEADD(day, -1, PC.[CoverageBeginDate])
FROM	DataOutBelcanC02DeltaDental DO
		INNER JOIN PersonCoverage45 AS PC
			ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[DependentsMapperID] IS NULL
AND		CAST(PROD.[EmployerKey] AS int) = 2			-- Delta Dental
AND		PC.[CoverageBeginDate] IS NOT NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 9
		GOTO ERRORHANDLER
	END
*/


/**********************************************************************************************	
--		Set Coverage End Date for termed records, Dependent
**********************************************************************************************/
/*
UPDATE 	DO
SET 	[TerminationDate] = DATEADD(day, -1, DC.[CoverageBeginDate])
FROM	DataOutBelcanC02DeltaDental DO
		INNER JOIN PersonCoverage45 AS PC
			ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN Dependents45 AS D
			ON D.[PersonsID] = PC.[PersonsID]
		INNER JOIN DependentCoverage45 AS DC
			ON DC.[DependentsID] = D.[DependentsID]
			AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		CAST(PROD.[EmployerKey] AS int) = 2			-- Delta Dental
AND		DC.[CoverageBeginDate] IS NOT NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10
		GOTO ERRORHANDLER
	END


--Change the Date Format for the Records that were added
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC02DeltaDental', 'TerminationDate',	112
*/
/**********************************************************************************************	
--		Set Coverage End Date for termed records, Subscriber
**********************************************************************************************/
DECLARE	@varValue	varchar(255)
SET		@varValue = CAST(GETDATE() as varchar)

EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBelcanC02DeltaDental',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'TerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '45',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '2',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112

IF @@ERROR != 0 
	BEGIN
		SET @intError = 9
		GOTO ERRORHANDLER
	END


EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBelcanC02DeltaDental',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'TerminationDate',
									@intCoverageDate		= 2,
									@varCampusVersionTable	= '45',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '2',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10
		GOTO ERRORHANDLER
	END


-- Err out records that have CoverageEndDate < CoverageBeginDate
-- HTB CODECHANGE 20030317
-- Remmed out per discussion w/ Tim Craven
/*
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutBelcanC02DeltaDental DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.EffectiveDate IS NOT NULL
AND		DO.TerminationDate IS NOT NULL
AND		CAST(ISNULL(DO.[TerminationDate], '') AS smalldatetime) <= CAST(ISNULL(DO.[EffectiveDate], '') AS smalldatetime)
*/


-- Flag people that were termd more than 2 months ago
UPDATE 	DO
SET 	ErrorFlag = -1
FROM	DataOutBelcanC02DeltaDental DO
		INNER JOIN ArchiveDataOutBelcanC02DeltaDentalHistory ADOH
			ON	ADOH.[mapEmployersID] 				= DO.[mapEmployersID]
			AND ADOH.[mapJobsID] 					= DO.[mapJobsID]
			AND	ADOH.[MapperID] 					= DO.[MapperID]
			AND ISNULL(ADOH.[TerminationDate], '') 	= ISNULL(DO.[TerminationDate], '')
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[mapEmployersID] = @intEmployersID
AND		DO.[TerminationDate] IS NOT NULL
AND		DATEDIFF(	m, 
					CAST(SUBSTRING(DO.[TerminationDate], 5, 2) + 
					'/' + 
					SUBSTRING(DO.[TerminationDate], 7, 2) + 
					'/' + 
					SUBSTRING(DO.[TerminationDate], 1, 4) as datetime), 
					GetDate()
				) >= 2


/**********************************************************************************************	
--		Error The Records that did not get converted to the CoverageEndDate
**********************************************************************************************/
UPDATE	DO
SET		ErrorFlag = 2
FROM	DataOutBelcanC02DeltaDental DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.TerminationDate IS NULL
AND		DO.ActionFlag = 'T'


--Insert the Errors into the Error Table
DECLARE Csr CURSOR FOR
SELECT 	RecordID
FROM	DataOutBelcanC02DeltaDental
WHERE   mapJobsID = @intJobsID
AND		TerminationDate IS NULL
AND		ActionFlag = 'T'

SET NOCOUNT ON

OPEN Csr

FETCH NEXT FROM Csr INTO @intRecordID

WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN

		exec sp_map_InsertError		@intJobsID,
									'sp_ec_BlueOval_C03_NoCovRec',
									@intRecordID,
									'TerminationDate',
									'DataOutBelcanC02DeltaDental'
    END
    FETCH NEXT FROM Csr INTO @intRecordID
    
END

CLOSE Csr

DEALLOCATE Csr

IF @@ERROR != 0 
	BEGIN
		SET @intError = 7
		GOTO ERRORHANDLER
	END



/**********************************************************************************************	
--		Error the records that we have already sent as Termd
**********************************************************************************************/
/*
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutBelcanC02DeltaDental DO
		INNER JOIN ArchiveDataOutBelcanC02DeltaDental ADO 
			ON DO.MapperID = ADO.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag IS NULL
AND		DO.ErrorFlag IS NULL
AND		(
		DATEDIFF(d, CAST(DO.TerminationDate as datetime), CAST(ADO.TerminationDate as datetime)) = 0
		AND	DO.TerminationDate IS NOT NULL
		AND	ADO.TerminationDate IS NOT NULL
		)
		
IF @@ERROR != 0 
	BEGIN
		SET @intError = 8
		GOTO ERRORHANDLER
	END
*/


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
			WHEN 1 THEN 'Error There was a Problem with tracking the changes process'
			WHEN 3 THEN 'Error There was a Problem Insert the New Record into the History Table.'
			WHEN 4 THEN 'Error There was a Problem Delete the Old Record from the Table.'
			WHEN 5 THEN 'Error There was a Problem Insert the Records into the ArchiveTermd Table.'
			WHEN 6 THEN 'Error There was a Problem Updating the CoverageEndDate.'
			WHEN 7 THEN 'Error There was a Problem Error The Records that did not get converted to the CoverageEndDate.'
			WHEN 8 THEN 'Error There was a Problem Error the records that we have already sent as Termd.'
			WHEN 9 THEN 'Error There was a Problem Set Coverage End Date for termed records, Subscriber.'
			WHEN 10 THEN 'Error There was a Problem Set Coverage End Date for termed records, Dependent.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
