CREATE PROCEDURE stage.sp_JobLogic_ICW_C05_Unum_Life
	( 
		@intEmployersID  	as int, 
		@intJobsID    		as int, 
		@intLogLoadID  		as int, 
		@intTestMode  		as int, 
		@intAuditMode  		as int, 
		@intTrackChanges  	as int 
	) 

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data feed 
			from ICW to Unum iServices

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui		06/30/2006

History:	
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
										
			R. Collins 	12/20/2006		TD #1900 (BAEDI) and ITG #45938					Modified	
										Eric Vaughn <evaughn>, 12/18/2006: 
										Updated to change BAFF Product Codes (14=40, 16=74, 18=42) and corresponding BAFF Option Codes										

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 25
SET		@intJobsID 			= 278
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_ICW_C05_Unum_Life]	@intEmployersID, 
												@intJobsID,
												@intLogLoadID,
												@intTestMode,
												@intAuditMode,
												@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 25
	SET		@intJobsID 			= 278
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_ICW_C05_Unum_Life'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_ICW_C05_Unum_Life_V2'

exec sp_DATAOUT_ICW_C05_Unum_Life_V2	@intEmployersID, 
										@intJobsID,
										@intLogLoadID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/


/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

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


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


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
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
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
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Do not send term'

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
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/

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
										AND	PROD.[EmployerKey] 	= 	'74' 				-- 16	==	Spouse Supplemental Life
		INNER JOIN camOptions AS OPT	ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
										AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
										AND OPT.[OptionsID] 	= 	PC.[OptionsID]
										AND	OPT.[EmployerKey]	=	'15'					-- Grandfather 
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



RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
