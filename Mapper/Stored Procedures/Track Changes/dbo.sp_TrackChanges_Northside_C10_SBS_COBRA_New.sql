   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_TrackChanges_Northside_C10_SBS_COBRA_New]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_TrackChanges_Northside_C10_SBS_COBRA_New]
GO



CREATE PROCEDURE dbo.sp_TrackChanges_Northside_C10_SBS_COBRA_New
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

Authors	:	Hung Bui			10/15/2002

History:	Hung Bui			10/15/2002		Created

Notes:		

Sample:

exec 	sp_TrackChanges_Northside_C10_SBS_COBRA_New	24, 248, 1, -1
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
	SET @intJobsID 				= 248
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
INSERT	INTO DataOutNorthsideQCDSubscriber

SELECT
		ADO.[mapEmployersID],                                           -- [mapEmployersID]
		ADO.[mapJobsID],                                                -- [mapJobsID]
		ADO.[mapFileLoadLogID],                                         -- [mapFileLoadLogID]
		-- [RecordID],                                                  -- [RecordID]
		ADO.[PersonsID],                                                -- [PersonsID]
		ADO.[PersonsMapperID],                                     		-- [PersonsMapperID]
		ADO.[DependentsMapperID],										-- [DependentsMapperID]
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
			AND DO.[PersonsMapperID] = ADO.[PersonsMapperID]
			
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
			AND DO.[PersonsMapperID] = ADO.[PersonsMapperID]
			AND DO.[DependentsMapperID] = ADO.[DependentsMapperID]
			
WHERE	ADO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NULL			

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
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
	AND		ActionFlag IN ('C', 'I', 'N', 'T')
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
	AND		ActionFlag IN ('C', 'I', 'N', 'T')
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
		
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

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
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

