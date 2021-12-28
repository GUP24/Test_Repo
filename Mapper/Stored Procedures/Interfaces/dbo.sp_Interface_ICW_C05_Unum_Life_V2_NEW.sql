   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_ICW_C05_Unum_Life_V2]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_ICW_C05_Unum_Life_V2]
GO



CREATE PROCEDURE [dbo].[sp_Interface_ICW_C05_Unum_Life_V2]
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a ICW C05 Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui	12/29/2004

History:	Thuy Bui	12/29/2004		Created

Notes:		Thuy Bui	01/06/2005		Added conversion for EligibilityQual1

			Thuy Bui	02/22/2005		Added 
											1) track changes to send updated file only.
											2) sending term only once.

			Thuy Bui	05/20/2005		Added code for termination record, either due to opt out or coverage ended
			
			R. Collins	07/12/2005		Errored out records with Product 16, Option 2 (Grandfather) per TD #3955
			
			R. Collins	07/13/2005		Per ISD if all products are non-opt out, have a coverage end date and the person's status is active
										then set fields for termination reason: K,AM,AV,BE to IN (Ineligible due to class change)
										
			Thuy Bui	03/29/2006		TD #1107
										Eric Vaughn <evaughn>, 3/28/2006:  Specs have been updated to change value 
										for column AA based on BAFF ClassID.  Also added note under Record Layout 
										that product 16 option 2 should not be sent and crossed out old note 
										regarding those records.  Please update code and pull a test file.
			
Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 25
SET	@intJobsID 			= 278

exec 	sp_Interface_ICW_C05_Unum_Life_V2 @intEmployersID, @intJobsID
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
exec sp_DATAOUT_ICW_C05_Unum_Life_V2	@intEmployersID, 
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
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'DateOfHire', 					110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'TerminationDate', 				110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'EEDateOfBirth', 					110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'SpouseBirthDate', 				110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'SignatureDate', 					110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'EffectiveDate', 					110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'EEBenefitEffectiveDate', 		110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'EEBenefitQualifyingDate', 		110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'EEBenefitSignatureDate', 		110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'EEBenefitTerminationDate', 		110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'SpouseBenefitEffectiveDate', 	110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'SpouseBenefitQualifyingDate', 	110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'SpouseBenefitSignatureDate', 	110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'SpouseBenefitTerminationDate', 	110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'ChildBenefitEffectiveDate', 		110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'ChildBenefitQualifyingDate', 	110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'ChildBenefitSignatureDate', 		110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'ChildBenefitTerminationDate', 	110


/*************************************************************
	Richard W Collins		7/13/2005
	
	Per ISD if all products are non-opt out, have a coverage end date and the person's status is active
	then set fields for termination reason: K,AM,AV,BE to IN (Ineligible due to class change)
	
************************************************************/
UPDATE	DO
SET		[EEBenefitTerminationReason] 					= 	'IN'
FROM	DataOutICWC05UnumLifeSubscriberV2 DO
WHERE	DO.[mapJobsID] 									= 	@intJobsID
AND		DO.[EEBenefitTerminationDate]					IS NOT NULL
AND		ISNULL(DO.[OptionBAFFCode14], '')				!=	'99'
AND		ISNULL(DO.[EEBenefitTerminationReason],'') 		= ''

UPDATE	DO
SET		[SpouseBenefitTerminationReason] 				= 	'IN'
FROM	DataOutICWC05UnumLifeSubscriberV2 DO
WHERE	DO.[mapJobsID] 									= 	@intJobsID
AND		DO.[SpouseBenefitTerminationDate]				IS NOT NULL
AND		ISNULL(DO.[OptionBAFFCode16], '')				!=	'99'
AND		ISNULL(DO.[SpouseBenefitTerminationReason],'') 	= ''

UPDATE	DO
SET		[ChildBenefitTerminationReason] 				= 	'IN'
FROM	DataOutICWC05UnumLifeSubscriberV2 DO
WHERE	DO.[mapJobsID] 									= 	@intJobsID
AND		DO.[ChildBenefitTerminationDate]				IS NOT NULL
AND		ISNULL(DO.[OptionBAFFCode18], '')				!=	'99'
AND		ISNULL(DO.[ChildBenefitTerminationReason],'') 		= ''

UPDATE	DO
SET		[ReasonforTermination] 							= 	'IN'
FROM	DataOutICWC05UnumLifeSubscriberV2 DO
WHERE	DO.[mapJobsID] 									= 	@intJobsID
AND		DO.[TerminationDate]							IS NOT NULL
AND		ISNULL(DO.[ReasonforTermination],'') 			= ''



/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
				Set Coverage End Date for termed records - opt out or coverage end date present
		**********************************************************************************************/
		UPDATE	DO
		SET		[EECovered]						= 	'LM',
				[EEProduct]						=	'5.0AN1',
				[EEBenefitEffectiveDate]		=	
					CASE
						WHEN 	DO.[OptionBAFFCode14] = '99' 	THEN ADO.[EEBenefitEffectiveDate]
						ELSE	PC.[CoverageBeginDate]
					END,
				[EEBenefitSignatureDate]		=	
					CASE
						WHEN 	DO.[OptionBAFFCode14] = '99' 	THEN ADO.[EEBenefitSignatureDate]
						ELSE	PC.[AssignmentDate]
					END,
				[EEBenefitTerminationDate]		= 	ISNULL(PC.[CoverageEndDate], DATEADD(d, -1, PC.[CoverageBeginDate])),
				[EEBenefitTerminationReason]	=	
					CASE
						WHEN 	DO.[OptionBAFFCode14] = '99' 	THEN 'DC'
						WHEN	P.[TerminationDate] IS NOT NULL THEN 'TE'
						WHEN	P.[DeathDate] IS NOT NULL 		THEN 'DT'
						ELSE 	DO.[EEBenefitTerminationReason]
					END,
				[EEBenefitSelectionAmount]		=	NULL
		FROM 	DataOutICWC05UnumLifeSubscriberV2 AS DO
				INNER JOIN ArchiveDataOutICWC05UnumLifeSubscriberV2 AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																			AND	ADO.[MapperID]		=	DO.[MapperID]
																			AND	(
																					ISNULL(ADO.[OptionBAFFCode14], '')			!= 	ISNULL(DO.[OptionBAFFCode14], '')	OR
																					ISNULL(ADO.[EEBenefitTerminationDate], '')	!= 	ISNULL(DO.[EEBenefitTerminationDate], '')
																				)
				INNER JOIN Persons50 AS P									ON	P.[mapJobsID]		=	DO.[mapJobsID]
																			AND	P.[MapperID]		=	DO.[MapperID]
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC			ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
																			AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD								ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
																			AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
																			AND	PROD.[EmployerKey] 	= 	'14' 				-- 14	==	Employee Supplemental Life
		WHERE 	DO.[mapJobsID] = @intJobsID 
		AND		(
					DO.[OptionBAFFCode14] = '99' 	OR
					DO.[EEBenefitTerminationDate] 	IS NOT NULL
				)


		UPDATE	DO
		SET		[SpouseCovered]						= 	'LS',
				[SpouseProduct]						=	'5.0AN1',
				[SpouseBenefitEffectiveDate]		=	
					CASE
						WHEN 	DO.[OptionBAFFCode16] = '99' 	THEN ADO.[SpouseBenefitEffectiveDate]
						ELSE	PC.[CoverageBeginDate]
					END,
				[SpouseBenefitSignatureDate]		=	
					CASE
						WHEN 	DO.[OptionBAFFCode16] = '99' 	THEN ADO.[SpouseBenefitSignatureDate]
						ELSE	PC.[AssignmentDate]
					END,
				[SpouseBenefitTerminationDate]		= 	ISNULL(PC.[CoverageEndDate], DATEADD(d, -1, PC.[CoverageBeginDate])),
				[SpouseBenefitTerminationReason]	=	
					CASE
						WHEN 	DO.[OptionBAFFCode16] = '99' 	THEN 'DC'
						WHEN	P.[TerminationDate] IS NOT NULL THEN 'TE'
						WHEN	P.[DeathDate] IS NOT NULL 		THEN 'DT'
						ELSE 	DO.[SpouseBenefitTerminationReason]
					END,
				[SpouseBenefitSelectionAmount]		=	NULL
		FROM 	DataOutICWC05UnumLifeSubscriberV2 AS DO
				INNER JOIN ArchiveDataOutICWC05UnumLifeSubscriberV2 AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																			AND	ADO.[MapperID]		=	DO.[MapperID]
																			AND	(
																					ISNULL(ADO.[OptionBAFFCode16], '')				!= 	ISNULL(DO.[OptionBAFFCode16], '')	OR
																					ISNULL(ADO.[SpouseBenefitTerminationDate], '')	!= 	ISNULL(DO.[SpouseBenefitTerminationDate], '')
																				)
				INNER JOIN Persons50 AS P									ON	P.[mapJobsID]		=	DO.[mapJobsID]
																			AND	P.[MapperID]		=	DO.[MapperID]
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC			ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
																			AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD								ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
																			AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
																			AND	PROD.[EmployerKey] 	= 	'16' 				-- 16	==	Spouse Supplemental Life
		WHERE 	DO.[mapJobsID] = @intJobsID 
		AND		(
					DO.[OptionBAFFCode16] = '99' 	OR
					DO.[SpouseBenefitTerminationDate] 	IS NOT NULL
				)


		UPDATE	DO
		SET		[ChildCovered]						= 	'LC',
				[ChildProduct]						=	'006U0M',
				[ChildBenefitEffectiveDate]			=	
					CASE
						WHEN 	DO.[OptionBAFFCode18] = '99' 	THEN ADO.[ChildBenefitEffectiveDate]
						ELSE	PC.[CoverageBeginDate]
					END,
				[ChildBenefitSignatureDate]			=	
					CASE
						WHEN 	DO.[OptionBAFFCode18] = '99' 	THEN ADO.[ChildBenefitSignatureDate]
						ELSE	PC.[AssignmentDate]
					END,
				[ChildBenefitTerminationDate]		= 	ISNULL(PC.[CoverageEndDate], DATEADD(d, -1, PC.[CoverageBeginDate])),
				[ChildBenefitTerminationReason]		=	
					CASE
						WHEN 	DO.[OptionBAFFCode18] = '99' 	THEN 'DC'
						WHEN	P.[TerminationDate] IS NOT NULL THEN 'TE'
						WHEN	P.[DeathDate] IS NOT NULL 		THEN 'DT'
						ELSE 	DO.[ChildBenefitTerminationReason]
					END,
				[ChildBenefitSelectionAmount]		=	NULL
		FROM 	DataOutICWC05UnumLifeSubscriberV2 AS DO
				INNER JOIN ArchiveDataOutICWC05UnumLifeSubscriberV2 AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																			AND	ADO.[MapperID]		=	DO.[MapperID]
																			AND	(
																					ISNULL(ADO.[OptionBAFFCode18], '')				!= 	ISNULL(DO.[OptionBAFFCode18], '')	OR
																					ISNULL(ADO.[ChildBenefitTerminationDate], '')	!= 	ISNULL(DO.[ChildBenefitTerminationDate], '')
																				)
				INNER JOIN Persons50 AS P									ON	P.[mapJobsID]		=	DO.[mapJobsID]
																			AND	P.[MapperID]		=	DO.[MapperID]
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC			ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
																			AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD								ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
																			AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
																			AND	PROD.[EmployerKey] 	= 	'18' 				-- 18	==	Child(ren) Supplemental Life
		WHERE 	DO.[mapJobsID] = @intJobsID 
		AND		(
					DO.[OptionBAFFCode18] = '99' 	OR
					DO.[ChildBenefitTerminationDate] 	IS NOT NULL
				)


		/**********************************************************************************************	
				Set Coverage End Date for termed records - added back from the archive
		**********************************************************************************************/
		UPDATE	DO
		SET		[EECovered]						= 	'LM',
				[EEProduct]						=	'5.0AN1',
				[EEBenefitTerminationDate]		= 	ISNULL(PC.[CoverageEndDate], DATEADD(d, -1, PC.[CoverageBeginDate])),
				[EEBenefitTerminationReason]	=	
					CASE
						WHEN 	OPT.[EmployerKey] = '99' 		THEN 'DC'
						WHEN	P.[TerminationDate] IS NOT NULL THEN 'TE'
						WHEN	P.[DeathDate] IS NOT NULL 		THEN 'DT'
						ELSE 	DO.[EEBenefitTerminationReason]
					END,
				[EEBenefitSelectionAmount]		=	NULL
		FROM 	DataOutICWC05UnumLifeSubscriberV2 AS DO
				INNER JOIN Persons50 AS P							ON	P.[mapJobsID]		=	DO.[mapJobsID]
																	AND	P.[MapperID]		=	DO.[MapperID]
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
																	AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
																	AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
																	AND	PROD.[EmployerKey] 	= 	'14' 				-- 14	==	Employee Supplemental Life
				INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
																	AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
																	AND OPT.[OptionsID] 	= 	PC.[OptionsID]
		WHERE 	DO.[mapJobsID] = @intJobsID 
		AND		ISNULL(DO.[ActionFlag], '') = 'T'
		AND		DO.[OptionBAFFCode14] IS NOT NULL


		UPDATE	DO
		SET		[SpouseCovered]						= 	'LS',
				[SpouseProduct]						=	'5.0AN1',
				[SpouseBenefitTerminationDate]		= 	ISNULL(PC.[CoverageEndDate], DATEADD(d, -1, PC.[CoverageBeginDate])),
				[SpouseBenefitTerminationReason]	=	
					CASE
						WHEN 	OPT.[EmployerKey] = '99' 		THEN 'DC'
						WHEN	P.[TerminationDate] IS NOT NULL THEN 'TE'
						WHEN	P.[DeathDate] IS NOT NULL 		THEN 'DT'
						ELSE 	DO.[SpouseBenefitTerminationReason]
					END,
				[SpouseBenefitSelectionAmount]		=	NULL
		FROM 	DataOutICWC05UnumLifeSubscriberV2 AS DO
				INNER JOIN Persons50 AS P							ON	P.[mapJobsID]		=	DO.[mapJobsID]
																	AND	P.[MapperID]		=	DO.[MapperID]
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
																	AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
																	AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
																	AND	PROD.[EmployerKey] 	= 	'16' 				-- 16	==	Spouse Supplemental Life
				INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
																	AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
																	AND OPT.[OptionsID] 	= 	PC.[OptionsID]
		WHERE 	DO.[mapJobsID] = @intJobsID 
		AND		ISNULL(DO.[ActionFlag], '') = 'T'
		AND		DO.[OptionBAFFCode16] IS NOT NULL


		UPDATE	DO
		SET		[ChildCovered]						= 	'LC',
				[ChildProduct]						=	'006U0M',
				[ChildBenefitTerminationDate]		= 	ISNULL(PC.[CoverageEndDate], DATEADD(d, -1, PC.[CoverageBeginDate])),
				[ChildBenefitTerminationReason]		=	
					CASE
						WHEN 	OPT.[EmployerKey] = '99' 		THEN 'DC'
						WHEN	P.[TerminationDate] IS NOT NULL THEN 'TE'
						WHEN	P.[DeathDate] IS NOT NULL 		THEN 'DT'
						ELSE 	DO.[ChildBenefitTerminationReason]
					END,
				[ChildBenefitSelectionAmount]		=	NULL
		FROM 	DataOutICWC05UnumLifeSubscriberV2 AS DO
				INNER JOIN Persons50 AS P							ON	P.[mapJobsID]		=	DO.[mapJobsID]
																	AND	P.[MapperID]		=	DO.[MapperID]
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
																	AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
																	AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
																	AND	PROD.[EmployerKey] 	= 	'18' 				-- 18	==	Child(ren) Supplemental Life
				INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
																	AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
																	AND OPT.[OptionsID] 	= 	PC.[OptionsID]
		WHERE 	DO.[mapJobsID] = @intJobsID 
		AND		ISNULL(DO.[ActionFlag], '') = 'T'
		AND		DO.[OptionBAFFCode18] IS NOT NULL


		/**********************************************************************************************	
				Set TerminationDate
		**********************************************************************************************/
		UPDATE	DO
		SET		[TerminationDate]					= 	[dbo].[mapMax3Date](
																			[EEBenefitTerminationDate],
																			[SpouseBenefitTerminationDate],
																			[ChildBenefitTerminationDate]
																			),
				[ReasonforTermination]				=	'DC'
		FROM 	DataOutICWC05UnumLifeSubscriberV2 AS DO
		WHERE 	DO.[mapJobsID] = @intJobsID 
		AND		(
					ISNULL(DO.[EEBenefitTerminationReason], '') 	= 	'DC'	AND
					ISNULL(DO.[SpouseBenefitTerminationReason], '') = 	'DC'	AND
					ISNULL(DO.[ChildBenefitTerminationReason], '') 	= 	'DC'	
				)


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		
		
		EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'TerminationDate', 				110
		EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'EEBenefitEffectiveDate', 		110
		EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'EEBenefitQualifyingDate', 		110
		EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'EEBenefitSignatureDate', 		110
		EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'EEBenefitTerminationDate', 		110
		EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'SpouseBenefitEffectiveDate', 	110
		EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'SpouseBenefitQualifyingDate', 	110
		EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'SpouseBenefitSignatureDate', 	110
		EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'SpouseBenefitTerminationDate', 	110
		EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'ChildBenefitEffectiveDate', 		110
		EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'ChildBenefitQualifyingDate', 	110
		EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'ChildBenefitSignatureDate', 		110
		EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriberV2', 'ChildBenefitTerminationDate', 	110
		
		
		/**********************************************************************************************	
				Do not send term more than once
		**********************************************************************************************/
		UPDATE	DO
		SET		[ErrorFlag]	= 1
		FROM 	DataOutICWC05UnumLifeSubscriberV2 AS DO
				INNER JOIN ArchiveDataOutICWC05UnumLifeSubscriberV2 AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																			AND	ADO.[MapperID]		=	DO.[MapperID]
																			AND	ISNULL(ADO.[EEBenefitTerminationDate], '')		= 	ISNULL(DO.[EEBenefitTerminationDate], '')
																			AND	ISNULL(ADO.[SpouseBenefitTerminationDate], '')	= 	ISNULL(DO.[SpouseBenefitTerminationDate], '')
																			AND	ISNULL(ADO.[ChildBenefitTerminationDate], '')	= 	ISNULL(DO.[ChildBenefitTerminationDate], '')
		WHERE 	DO.[mapJobsID] = @intJobsID 
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[EEBenefitTerminationDate] 		IS NOT NULL
		AND		DO.[SpouseBenefitTerminationDate] 	IS NOT NULL
		AND		DO.[ChildBenefitTerminationDate] 	IS NOT NULL


		UPDATE	DO
		SET		[ErrorFlag]	= 2
		FROM 	DataOutICWC05UnumLifeSubscriberV2 AS DO
				INNER JOIN ArchiveDataOutICWC05UnumLifeSubscriberV2 AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																			AND	ADO.[MapperID]		=	DO.[MapperID]
																			AND	ISNULL(ADO.[EEBenefitTerminationDate], '')		= 	ISNULL(DO.[EEBenefitTerminationDate], '')
																			AND	ISNULL(ADO.[SpouseBenefitTerminationDate], '')	= 	ISNULL(DO.[SpouseBenefitTerminationDate], '')
		WHERE 	DO.[mapJobsID] = @intJobsID 
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[EEBenefitTerminationDate] 		IS NOT NULL
		AND		DO.[SpouseBenefitTerminationDate] 	IS NOT NULL


		UPDATE	DO
		SET		[ErrorFlag]	= 3
		FROM 	DataOutICWC05UnumLifeSubscriberV2 AS DO
				INNER JOIN ArchiveDataOutICWC05UnumLifeSubscriberV2 AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																			AND	ADO.[MapperID]		=	DO.[MapperID]
																			AND	ISNULL(ADO.[EEBenefitTerminationDate], '')		= 	ISNULL(DO.[EEBenefitTerminationDate], '')
																			AND	ISNULL(ADO.[ChildBenefitTerminationDate], '')	= 	ISNULL(DO.[ChildBenefitTerminationDate], '')
		WHERE 	DO.[mapJobsID] = @intJobsID 
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[EEBenefitTerminationDate] 		IS NOT NULL
		AND		DO.[ChildBenefitTerminationDate] 	IS NOT NULL


		UPDATE	DO
		SET		[ErrorFlag]	= 4
		FROM 	DataOutICWC05UnumLifeSubscriberV2 AS DO
				INNER JOIN ArchiveDataOutICWC05UnumLifeSubscriberV2 AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																			AND	ADO.[MapperID]		=	DO.[MapperID]
																			AND	ISNULL(ADO.[SpouseBenefitTerminationDate], '')	= 	ISNULL(DO.[SpouseBenefitTerminationDate], '')
																			AND	ISNULL(ADO.[ChildBenefitTerminationDate], '')	= 	ISNULL(DO.[ChildBenefitTerminationDate], '')
		WHERE 	DO.[mapJobsID] = @intJobsID 
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[SpouseBenefitTerminationDate] 	IS NOT NULL
		AND		DO.[ChildBenefitTerminationDate] 	IS NOT NULL


		UPDATE	DO
		SET		[ErrorFlag]	= 5
		FROM 	DataOutICWC05UnumLifeSubscriberV2 AS DO
				INNER JOIN ArchiveDataOutICWC05UnumLifeSubscriberV2 AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																			AND	ADO.[MapperID]		=	DO.[MapperID]
																			AND	ISNULL(ADO.[EEBenefitTerminationDate], '')		= 	ISNULL(DO.[EEBenefitTerminationDate], '')
		WHERE 	DO.[mapJobsID] = @intJobsID 
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[EEBenefitTerminationDate] 		IS NOT NULL
		AND		DO.[SpouseBenefitTerminationDate] 	IS NULL
		AND		DO.[ChildBenefitTerminationDate] 	IS NULL


		UPDATE	DO
		SET		[ErrorFlag]	= 6
		FROM 	DataOutICWC05UnumLifeSubscriberV2 AS DO
				INNER JOIN ArchiveDataOutICWC05UnumLifeSubscriberV2 AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																			AND	ADO.[MapperID]		=	DO.[MapperID]
																			AND	ISNULL(ADO.[SpouseBenefitTerminationDate], '')	= 	ISNULL(DO.[SpouseBenefitTerminationDate], '')
		WHERE 	DO.[mapJobsID] = @intJobsID 
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[EEBenefitTerminationDate] 		IS NULL
		AND		DO.[SpouseBenefitTerminationDate] 	IS NOT NULL
		AND		DO.[ChildBenefitTerminationDate] 	IS NULL


		UPDATE	DO
		SET		[ErrorFlag]	= 7
		FROM 	DataOutICWC05UnumLifeSubscriberV2 AS DO
				INNER JOIN ArchiveDataOutICWC05UnumLifeSubscriberV2 AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																			AND	ADO.[MapperID]		=	DO.[MapperID]
																			AND	ISNULL(ADO.[ChildBenefitTerminationDate], '')	= 	ISNULL(DO.[ChildBenefitTerminationDate], '')
		WHERE 	DO.[mapJobsID] = @intJobsID 
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[EEBenefitTerminationDate] 		IS NULL
		AND		DO.[SpouseBenefitTerminationDate] 	IS NULL
		AND		DO.[ChildBenefitTerminationDate] 	IS NOT NULL
	END
	

/**********************************************************************************************	
		Error Out Product 16, Option 2 per TD 3955
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = '8'
FROM	DataOutICWC05UnumLifeSubscriberV2 AS DO
		INNER JOIN	PersonCoverage50 PC	ON 	DO.[mapJobsID] 		= 	PC.[mapJobsID]
										AND	DO.[PersonsID] 		= 	PC.[PersonsID]
		INNER JOIN camProducts AS PROD	ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
										AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
										AND	PROD.[EmployerKey] 	= 	'16' 				-- 16	==	Spouse Supplemental Life
		INNER JOIN camOptions AS OPT	ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
										AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
										AND OPT.[OptionsID] 	= 	PC.[OptionsID]
										AND	OPT.[EmployerKey]	=	'2'					-- Grandfather 
WHERE 	DO.[mapJobsID] = @intJobsID 
AND		DO.[ErrorFlag] IS NULL
	
	
/**********************************************************************************************	
		EligibilityQual1 conversion for term record
**********************************************************************************************/
UPDATE	DO
SET		[EligibilityQual1] =
			CASE
				WHEN CL.[EmployerKey] IN ('1', '2', '3', '6') 	THEN 'ICW'
				WHEN CL.[EmployerKey] IN ('4', '5') 			THEN 'AAI'
				ELSE DO.[EligibilityQual1]
			END
FROM	DataOutICWC05UnumLifeSubscriberV2 AS DO
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	DO.[mapJobsID]
									AND	P.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camClasses AS CL	ON 	CL.[EmployersID]	= 	P.[EmployersID]
									AND	CL.[eeClassID] 		= 	P.[eeClassID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') LIKE ('T%')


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
					FROM	DataOutICWC05UnumLifeSubscriberV2
					WHERE	[mapJobsID] 	= 	@intJobsID
					AND		[ErrorFlag] 	IS 	NULL
					AND		[ActionFlag] 	IS 	NOT NULL
					AND		[ProcessOrder] 	= 	'4'
				),									-- [RecordCount],
				Null,								-- [ErrorFlag],
				Null								-- [ActionFlag] 
		)


/*
INSERT INTO DataOutICWC05UnumLifeSubscriberV2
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
				FROM	DataOutICWC05UnumLifeSubscriberV2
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
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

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

GO

