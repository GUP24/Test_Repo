CREATE PROCEDURE stage.sp_TrackChanges_ICW_C04_Barney_FSA
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the ICW C04 Barney FSA Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			12/02/2002

History:	Hung Bui			12/02/2002		Created

Notes:		

Sample:

exec 	sp_TrackChanges_ICW_C04_Barney_FSA 25, 277, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 25
	SET 	@intJobsID 			= 277
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
--Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, @intJobsID


--Insert the Records into the DataOut Table Subscriber
INSERT INTO DataOutICWC04BarneyFSA
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordSource],
		[ProductsID],
		[OptionsID],
		[CoverageBeginDate],
		[CoverageEndDate],
		[EmployeeSSN],
		[Relationship],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[DateOfBirth],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[Product],
		[PerPayPeriodDeduction],
		[AnnualDeduction],
		[EventIndicator],
		[ErrorFlag],
		[ActionFlag] 
		)
		(
		SELECT
				ADO.[mapEmployersID],
				ADO.[mapJobsID],
				ADO.[mapFileLoadLogID],
				-- [RecordID],
				ADO.[PersonsID],
				ADO.[PersonsMapperID],
				ADO.[DependentsMapperID],
				ADO.[MapperID],
				ADO.[RecordSource],
				ADO.[ProductsID],
				ADO.[OptionsID],
				ADO.[CoverageBeginDate],
				ADO.[CoverageEndDate],
				ADO.[EmployeeSSN],
				ADO.[Relationship],
				ADO.[LastName],
				ADO.[FirstName],
				ADO.[MiddleInitial],
				ADO.[DateOfBirth],
				ADO.[Address],
				ADO.[Address2],
				ADO.[City],
				ADO.[State],
				ADO.[Zip],
				ADO.[Product],
				ADO.[PerPayPeriodDeduction],
				ADO.[AnnualDeduction],
				ADO.[EventIndicator],
				ADO.[ErrorFlag],
				'T'

		FROM	ArchiveDataOutICWC04BarneyFSA AS ADO
				LEFT JOIN DataOutICWC04BarneyFSA AS DO
					ON DO.[mapJobsID] = ADO.[mapJobsID]
					AND DO.[MapperID] = ADO.[MapperID]

		WHERE	ADO.[mapJobsID] = @intJobsID
		AND		DO.[MapperID] IS NULL
		)


-- Flag the Employee record as change if only the dependent record(s) has/have changed
UPDATE	DO2
SET		ActionFlag = 'C',
		EventIndicator = 'Change'
FROM	DataOutICWC04BarneyFSA AS DO1
		INNER JOIN DataOutICWC04BarneyFSA AS DO2
			ON DO1.PersonsID = DO2.PersonsID
WHERE	DO1.mapJobsID = @intJobsID
AND		DO1.RecordSource = 'D'
AND		DO1.ActionFlag IS NOT NULL
AND		DO2.RecordSource = 'P'
AND		DO2.ActionFlag IS NULL


-- Flag the Dependent record(s) as change if the employee record(s) has/have changed
UPDATE	DO2
SET		ActionFlag = DO1.ActionFlag
FROM	DataOutICWC04BarneyFSA AS DO1
		INNER JOIN DataOutICWC04BarneyFSA AS DO2
			ON DO1.PersonsID = DO2.PersonsID
WHERE	DO1.mapJobsID = @intJobsID
AND		DO1.RecordSource = 'P'
AND		DO1.ActionFlag IS NOT NULL
AND		DO2.RecordSource = 'D'
AND		DO2.ActionFlag IS NULL


-- Event Indicator
UPDATE	DO
SET		EventIndicator = 
			CASE ActionFlag
				WHEN 'N' THEN 'Add'
				WHEN 'I' THEN 'Add'
				WHEN 'C' THEN 'Change'
				WHEN 'T' THEN 'Delete'
				ELSE ActionFlag
			END
FROM	DataOutICWC04BarneyFSA AS DO
WHERE	mapJobsID = @intJobsID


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
	INSERT	INTO ArchiveDataOutICWC04BarneyFSAHistory
	
	SELECT	*
	FROM	DataOutICWC04BarneyFSA
	WHERE	mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 3
			GOTO ERRORHANDLER
		END
	
	
	--Delete the Old Record from the Table
	DELETE	ADO
	FROM	ArchiveDataOutICWC04BarneyFSA ADO
	WHERE	mapJobsID = @intJobsID
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 4
			GOTO ERRORHANDLER
		END

	--Insert the Records into the ArchiveTerm'd Table
	INSERT	INTO ArchiveDataOutICWC04BarneyFSA

	SELECT	*
	FROM	DataOutICWC04BarneyFSA
	WHERE	mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL
	AND		(
			ActionFlag IS NULL OR
			ActionFlag != 'T'
			)
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 5
			GOTO ERRORHANDLER
		END


	/**********************************************************************************************	
	--		Commit the Transaction
	**********************************************************************************************/
	COMMIT TRANSACTION
	
	
	END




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
			WHEN 3 THEN 'Error There was a Problem populating the ArchiveDataOutICWC04BarneyFSAHistory Tables'
			WHEN 4 THEN 'Error There was a Problem deleting the ArchiveDataOutICWC04BarneyFSA Tables'
			WHEN 5 THEN 'Error There was a Problem populating the ArchiveDataOutICWC04BarneyFSA Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
