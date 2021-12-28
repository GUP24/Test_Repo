CREATE PROCEDURE stage.sp_Interface_ICW_C11_Unum_VTL
	(
		@intEmployersID as int, 
		@intJobsID 	as int
	)


AS


/******************************************************************
Purpose :	This Proc will do a ICW C11 Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Jason Carden	7/22/2005

History:	Thuy Bui		03/29/2006	TD #108
										Eric Vaughn <evaughn>, 3/28/2006:  I updated column AA with values to send 
										based on BAFF ClassID.  Please make change and pull a new test file.
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 25
SET	@intJobsID 			= 719

exec 	sp_Interface_ICW_C11_Unum_VTL @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET 	@intEmployersID 	= 25
	SET 	@intJobsID 			= 278
*/


SET NOCOUNT ON


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect	@intEmployersID, 
											@intJobsID, 
											NULL, 
											NULL, 
											NULL, 
											NULL
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
									@intJobsID,
									@varLSPrefix,
									@intCampusEmployersID OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables	@intEmployersID, 
									@intJobsID,
									@intLogLoadID,
									@varLSPrefix,
									@intNextYearMode,
									@intCampusEmployersID


EXEC sp_br_Delete_Duplicate_Pending_Coverage_Records		@intEmployersID, 
															@intJobsID


--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID


EXEC sp_br_Consolidate_Pending_And_PersonCoverage_Tables	@intEmployersID,
															@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_ICW_C11_Unum_VTL		@intEmployersID, 
										@intJobsID,
										@intLogLoadID
									
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutICWC11UnumVTL'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC11UnumVTL', 'DateOfHire', 					110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC11UnumVTL', 'TerminationDate', 				110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC11UnumVTL', 'EEDateOfBirth', 					110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC11UnumVTL', 'SpouseBirthDate', 				110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC11UnumVTL', 'SignatureDate', 					110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC11UnumVTL', 'EffectiveDate', 					110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC11UnumVTL', 'EEBenefitEffectiveDate', 		110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC11UnumVTL', 'EEBenefitQualifyingDate', 		110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC11UnumVTL', 'EEBenefitSignatureDate', 		110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC11UnumVTL', 'EEBenefitTerminationDate', 		110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC11UnumVTL', 'SpouseBenefitEffectiveDate', 	110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC11UnumVTL', 'SpouseBenefitQualifyingDate', 	110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC11UnumVTL', 'SpouseBenefitSignatureDate', 	110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC11UnumVTL', 'SpouseBenefitTerminationDate', 	110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC11UnumVTL', 'ChildBenefitEffectiveDate', 		110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC11UnumVTL', 'ChildBenefitQualifyingDate', 	110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC11UnumVTL', 'ChildBenefitSignatureDate', 		110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC11UnumVTL', 'ChildBenefitTerminationDate', 	110


UPDATE	DO
SET		[PolicyNumber] = NULL,
		[Division] = NULL,
		[SalaryMode] = NULL,
		[Class] = NULL
FROM	DataOutICWC11UnumVTL AS DO
WHERE	mapJobsID = @intJobsID
AND		[ProcessOrder] = '3'


UPDATE	DO
SET		[EEBenefitTerminationReason] = NULL
FROM	DataOutICWC11UnumVTL AS DO
WHERE	mapJobsID = @intJobsID
AND		[EEBenefitTerminationReason] = 'LO'


UPDATE	DO
SET		[SpouseBenefitTerminationReason] = NULL
FROM	DataOutICWC11UnumVTL AS DO
WHERE	mapJobsID = @intJobsID
AND		[SpouseBenefitTerminationReason] = 'LO'


UPDATE	DO
SET		[ChildBenefitTerminationReason] = NULL
FROM	DataOutICWC11UnumVTL AS DO
WHERE	mapJobsID = @intJobsID
AND		[ChildBenefitTerminationReason] = 'LO'


UPDATE	DO
SET		[ReasonForTermination] = NULL
FROM	DataOutICWC11UnumVTL AS DO
WHERE	mapJobsID = @intJobsID
AND		[ReasonForTermination] = 'LO'


UPDATE	DO
SET		[EECovered] = 
			CASE 
				WHEN 	[OptionBAFFCode14] IN ('1', '2') 		AND [ActionFlag] IN ('EE', 'S2', 'C3')	THEN 	'LM'
				WHEN 	[OptionBAFFCode16] IN ('2')	 			AND	[ActionFlag] = 	'S1'				THEN 	'LS'
				WHEN 	[OptionBAFFCode18] IN ('1')				AND	[ActionFlag] = 	'C1'				THEN 	'LC'
				ELSE 	[EECovered]
			END
FROM	DataOutICWC11UnumVTL AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[EEProduct] = 
			CASE 
				WHEN 	[OptionBAFFCode14] IN ('1', '2') 		AND [ActionFlag] IN ('EE', 'S2', 'C3')	THEN 	'5.0AN1'
				WHEN 	[OptionBAFFCode16] IN ('2')	 			AND	[ActionFlag] = 'S1'					THEN 	'5.0AN1'
				WHEN 	[OptionBAFFCode18] IN ('1')				AND [ActionFlag] = 'C1' 				THEN 	'006U0M'
				ELSE	[EEProduct]
			END
FROM	DataOutICWC11UnumVTL AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[SpouseCovered] = 
			CASE 
				WHEN 	[OptionBAFFCode16] IN ('2')	 			AND	[ActionFlag] IN ('S2', 'C3')		THEN	'LS'
				WHEN 	[OptionBAFFCode18] IN ('1')				AND	[ActionFlag] = 	'C2'				THEN 	'LC'
				WHEN 	[ActionFlag] IN ('EE', 'S1')													THEN 	NULL
				ELSE 	[SpouseCovered]
			END
FROM	DataOutICWC11UnumVTL AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[SpouseProduct] = 
			CASE 
				WHEN 	[OptionBAFFCode16] IN ('2')				AND [ActionFlag] IN ('S2', 'C3') 		THEN 	'5.0NR4'
				WHEN 	[OptionBAFFCode18] IN ('1')				AND [ActionFlag] = 	'C2'				THEN 	'5.0AN1'
				WHEN 	[ActionFlag] IN ('EE', 'S1')													THEN 	NULL
				ELSE	[SpouseProduct]
			END
FROM	DataOutICWC11UnumVTL AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[ChildCovered] = 
			CASE 
				WHEN 	[OptionBAFFCode18] IN ('1')				AND	[ActionFlag] = 'C3'					THEN 	'LC'
				WHEN 	[ActionFlag] IN ('EE', 'S1', 'S2')												THEN 	NULL
				ELSE 	[ChildCovered]
			END
FROM	DataOutICWC11UnumVTL AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[ChildProduct] = 
			CASE 
				WHEN 	[OptionBAFFCode18] IN ('1')				AND [ActionFlag] = 'C3' 				THEN 	'006U0M'
				WHEN 	[ActionFlag] IN ('EE', 'S1', 'S2')												THEN 	NULL
				ELSE	[ChildProduct]
			END
FROM	DataOutICWC11UnumVTL AS DO
WHERE	[mapJobsID] = @intJobsID


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
UPDATE	DO
SET 	[ActionFlag] = NULL
FROM 	DataOutICWC11UnumVTL AS DO
WHERE 	DO.[mapJobsID] = @intJobsID 


IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= 
												'
													AND A.[OptionBAFFCode14]	=	B.[OptionBAFFCode14]
													AND A.[OptionBAFFCode16]	=	B.[OptionBAFFCode16]
													AND A.[OptionBAFFCode18]	=	B.[OptionBAFFCode18]
												',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= '',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EEBenefitTerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '14',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 110



		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= '',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'SpouseBenefitTerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '14',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 110


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= '',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'ChildBenefitTerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '14',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 110


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		*/
		
		
		/**********************************************************************************************	
				Do not send term more than once
		**********************************************************************************************/
		UPDATE	DO
		SET		[ErrorFlag]	= 1
		FROM 	DataOutICWC11UnumVTL AS DO
				INNER JOIN ArchiveDataOutICWC11UnumVTL AS ADO	ON	ADO.[mapJobsID]	=	DO.[mapJobsID]
																			AND	ADO.[ErrorFlag] 	IS 	NULL
																			AND	ISNULL(ADO.[EEBenefitTerminationDate], '')	= 	ISNULL(DO.[EEBenefitTerminationDate], '')
																			AND	ISNULL(ADO.[SpouseBenefitTerminationDate], '')	= 	ISNULL(DO.[SpouseBenefitTerminationDate], '')
																			AND	ISNULL(ADO.[ChildBenefitTerminationDate], '')	= 	ISNULL(DO.[ChildBenefitTerminationDate], '')
		WHERE 	DO.[mapJobsID] = @intJobsID 
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[EEBenefitTerminationDate] IS NOT NULL
		AND		DO.[SpouseBenefitTerminationDate] IS NOT NULL
		AND		DO.[ChildBenefitTerminationDate] IS NOT NULL


		UPDATE	DO
		SET		[ErrorFlag]	= 2
		FROM 	DataOutICWC11UnumVTL AS DO
				INNER JOIN ArchiveDataOutICWC11UnumVTL AS ADO	ON	ADO.[mapJobsID]	=	DO.[mapJobsID]
																			AND	ADO.[ErrorFlag] 	IS 	NULL
																			AND	ISNULL(ADO.[EEBenefitTerminationDate], '')	= 	ISNULL(DO.[EEBenefitTerminationDate], '')
																			AND	ISNULL(ADO.[SpouseBenefitTerminationDate], '')	= 	ISNULL(DO.[SpouseBenefitTerminationDate], '')
		WHERE 	DO.[mapJobsID] = @intJobsID 
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[EEBenefitTerminationDate] IS NOT NULL
		AND		DO.[SpouseBenefitTerminationDate] IS NOT NULL


		UPDATE	DO
		SET		[ErrorFlag]	= 3
		FROM 	DataOutICWC11UnumVTL AS DO
				INNER JOIN ArchiveDataOutICWC11UnumVTL AS ADO	ON	ADO.[mapJobsID]	=	DO.[mapJobsID]
																			AND	ADO.[ErrorFlag] 	IS 	NULL
																			AND	ISNULL(ADO.[EEBenefitTerminationDate], '')	= 	ISNULL(DO.[EEBenefitTerminationDate], '')
		WHERE 	DO.[mapJobsID] = @intJobsID 
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[EEBenefitTerminationDate] IS NOT NULL
	END
	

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
		SET @intError = 11

		GOTO ERRORHANDLER
	END


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
DELETE
FROM	DataOutICWC05UnumLifeHeader
WHERE	mapJobsID = @intJobsID

INSERT	INTO DataOutICWC05UnumLifeHeader	(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[HeaderName],
		[RecordCount],
		[ErrorFlag],
		[ActionFlag] 
		)
		(
		SELECT
				@intEmployersID,					-- [mapEmployersID],
				@intJobsID,							-- [mapJobsID],
				@intLogLoadID,						-- [mapFileLoadLogID],
													-- [RecordID],
				Null,								-- [PersonsID],
				Null,								-- [PersonsMapperID],
				Null,								-- [DependentsMapperID],
				'eEnroll2',							-- [HeaderName],
				(
					SELECT	CAST(COUNT(*) AS varchar)
					FROM	DataOutICWC11UnumVTL
					WHERE	[mapJobsID] 	= 	@intJobsID
					AND		[ErrorFlag] 	IS 	NULL
					AND		[ActionFlag] 	IS 	NOT NULL
					AND		[ProcessOrder] 	= 	'4'
				),									-- [RecordCount],
				Null,								-- [ErrorFlag],
				Null								-- [ActionFlag] 
		)


/*
INSERT INTO DataOutICWC11UnumVTL
	(
		[mapEmployersID],												-- [mapEmployersID],
		[mapJobsID],													-- [mapJobsID],
		[mapFileLoadLogID],												-- [mapFileLoadLogID],
		[eEnroll2],														-- [eEnroll2],
		[ProcessOrder]													-- [ProcessOrder],
	)
	(
	SELECT 	DISTINCT
			@intEmployersID,											-- [mapEmployersID],
			@intJobsID,													-- [mapJobsID],
			@intLogLoadID,												-- [mapFileLoadLogID],
			(
				SELECT	CAST(COUNT(*) AS varchar)
				FROM	DataOutICWC11UnumVTL
				WHERE	[mapJobsID] 	= 	@intJobsID
				AND		[ErrorFlag] 	IS 	NULL
				AND		[ProcessOrder] 	= 	'4'
			),															-- [eEnroll2],
			'3'															-- [ProcessOrder],
	)	
*/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID


--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar, GETDATE(), 112)
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GETDATE(), 
		LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


--UPDATE FILENAME
/*
UPDATE 	mapFileCreator
--SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
SET 	[FileName] = NULL
WHERE 	mapJobsID = @intJobsID
*/

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error getting mapJob Pref Information'
			WHEN 3 THEN 'Error getting the Log Log ID'
			WHEN 4 THEN 'Error Deleting the Error Table'
			WHEN 5 THEN 'Error getting the Linked Server Information'
			WHEN 6 THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 11 THEN 'Error updating the Trailer Record'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
