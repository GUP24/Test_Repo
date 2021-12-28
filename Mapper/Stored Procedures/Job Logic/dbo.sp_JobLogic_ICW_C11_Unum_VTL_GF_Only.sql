CREATE PROCEDURE [Stage].[sp_JobLogic_ICW_C11_Unum_VTL_GF_Only]
	(  
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui		07/18/2006	

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 25
SET		@intJobsID 			= 719
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_ICW_C11_Unum_VTL_GF_Only]	@intEmployersID, 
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
	SET		@intJobsID 			= 719
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_ICW_C11_Unum_VTL_GF_Only'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_ICW_C11_Unum_VTL'

EXEC sp_DATAOUT_ICW_C11_Unum_VTL	@intEmployersID, 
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


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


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
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		

		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionC09ADPFSAED',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HealthCareIneligibleDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999
		*/


		/**********************************************************************************************	
				Do not send term more than once
		**********************************************************************************************/
		SET @varLogMsg = 'Track Changes Logic'

			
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



RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)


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
