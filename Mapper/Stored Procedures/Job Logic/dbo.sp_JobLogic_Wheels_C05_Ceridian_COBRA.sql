CREATE PROCEDURE [Stage].[sp_JobLogic_Wheels_C05_Ceridian_COBRA]
		(
				@intEmployersID  as int,   
				@intJobsID    as int,  
				@intLogLoadID  as int,  
				@intTestMode  as int,  
				@intAuditMode  as int,  
				@intTrackChanges  as int  
		)


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the COBRA data feed from **Employer** to **Carrier**

Authors	:	Christopher Richards	12/05/2002

History:	Christopher Richards	12/05/2002	Created

			Thuy Bui				07/09/2004	Added FAST_FORWARD to cursor creation

			Thuy Bui				04/15/2005	Added code to stamp the err records and archive the data
			
			Thuy Bui				09/02/2005	Per BAEDI td #115
												We need to track changes since this interface is a combination of COBRA
												new hires and life events
												
			Richard W Collins		03/27/2006	Per TD #1182 (BAEDI) ITG #37427
												* Replaced Old Mark Campus COBRA Records Code with new stored procedure call.
												* Converted to DP.NET
												
			
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 22
SET		@intJobsID 			= 332
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Wheels_C05_Ceridian_COBRA] 		@intEmployersID, 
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

	SET 	@intEmployersID		= 22
	SET		@intJobsID 			= 332
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Wheels_C05_Ceridian_COBRA'
/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/


exec sp_DATAOUT_Wheels_C05_Ceridian_COBRA	@intEmployersID, 
											@intJobsID,
											@intLogLoadID

						
SET @varLogMsg = 'DataOut Stored Procedure - sp_DATAOUT_Wheels_C05_Ceridian_COBRA'
						
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID



SET @varLogMsg = 'Conversions'
								
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_Chop_Field		 	@intEmployersId, @intJobsId, 'DataOutCeridianCOBRAParticipant', 'MI', 1
EXEC sp_br_ReplaceField			@intEmployersId, @intJobsId, 'DataOutCeridianCOBRAParticipant', 'Zip', '-', ''

--Phone
EXEC sp_br_ReplaceField			@intEmployersId, @intJobsId, 'DataOutCeridianCOBRAParticipant', 'Phone', '-', ''
EXEC sp_br_Chop_Field		 	@intEmployersId, @intJobsId, 'DataOutCeridianCOBRAParticipant', 'Phone', 10

UPDATE	DataOutCeridianCOBRAParticipant
SET		Phone = '(' + SUBSTRING(Phone,1,3) + ')' + SUBSTRING(Phone,4,3) + '-' + SUBSTRING(Phone,7,4)
WHERE	mapJobsID = @intJobsID
AND		Phone IS NOT NULL
AND		LEN(Phone) = 10

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAParticipant', 'DOB', 			112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAParticipant', 'QEDate',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAParticipant', 'BenTermDt',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAParticipant', 'HireDate',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAParticipant', 'WaitBeginDt',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAParticipant', 'MedCovDt',		112


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRADependent', 'DOB', 			112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRADependent', 'WaitBeginDt',	112
-- TD #1182
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRADependent', 'MedCovDt',		112


SET @varLogMsg = 'Business Rules'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/***********************************************************
		UPDATE THE CAMPUS with People that have been sent to COBRA
		Do Not Update the Campus if We are in TEST MODE
***********************************************************/

/**********************************************************************************************	
		Update COBRA Flags in Campus by Population of mapExecuteStatements table
		if we are not running in TEST mode
**********************************************************************************************/
/************************************************************
	TD #1182
	Update Campus with COBRA Records if we are not running
	in TEST Mode.
************************************************************/
IF @intTestMode = 0
	BEGIN
		-- Mark Participant Records in Campus
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID,
									@intJobsID,
									@varDOTableName 				= 'DataOutCeridianCOBRAParticipant',
									@intCOBRAProducts 				= 2,
									@varAryCOBRARecordIDFieldNames 	= 'MedicalPDCCRecordID,DentalPDCCRecordID',
									@varErrorFlagFieldName 			= 'ErrorFlag'
		
		-- Mark Dependent Records in Campus
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID,
									@intJobsID,
									@varDOTableName 				= 'DataOutCeridianCOBRADependent',
									@intCOBRAProducts 				= 2,
									@varAryCOBRARecordIDFieldNames 	= 'MedicalPDCCRecordID,DentalPDCCRecordID',
									@varErrorFlagFieldName 			= 'ErrorFlag'
									
		SET @varLogMsg = 'Set COBRA Flags Logic'
		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg							
	END
	

/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
		--Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= 
												'
												AND	ISNULL(A.[MedicalPDCCRecordID], 0)	= 	ISNULL(B.[MedicalPDCCRecordID], 0)
												AND	ISNULL(A.[DentalPDCCRecordID], 0)	= 	ISNULL(B.[DentalPDCCRecordID], 0)
												',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0


		SET @varLogMsg = 'Track Changes Logic'
				
				IF @@ERROR != 0 
				BEGIN
					SET		@intError = 10
					GOTO 	ERRORHANDLER
				END
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	END
	
/*************************************************************************
		Err out new hire record that sent before
*************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutCeridianCOBRAParticipant AS DO
		INNER JOIN ArchiveDataOutCeridianCOBRAParticipantHistory AS ADOH	ON	ADOH.[mapJobsID]	=	DO.[mapJobsID]
																			AND	ADOH.[MapperID]		=	DO.[MapperID]
																			AND	ADOH.[ErrorFlag] 	IS 	NULL
																			AND	ISNULL(ADOH.[MedicalPDCCRecordID], 0)	= 	ISNULL(DO.[MedicalPDCCRecordID], 0)
																			AND	ISNULL(ADOH.[DentalPDCCRecordID], 0)	= 	ISNULL(DO.[DentalPDCCRecordID], 0)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Err out new hire record that sent before',1 


/*************************************************************************
		TD #1182
		Show Participant Record when a spouse is added (newly eligible)
		for Medical Only.
*************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = NULL
FROM	DataOutCeridianCOBRAParticipant AS DO
		INNER JOIN DataOutCeridianCOBRADependent DOD							
			ON	DOD.[mapJobsID]		=	DO.[mapJobsID]
			AND	DOD.[PersonsID]		=	DO.[PersonsID]
			AND	DOD.[ActionFlag]	=	'N'
			AND DOD.[Relt]			=	'SPO'
		INNER JOIN	Dependents45 D 
			ON	D.[mapJobsID]		=	DOD.[mapJobsID]
			AND	D.[PersonsID]		=	DOD.[PersonsID]
			AND	D.[DependentsID]	=	DOD.[DependentsID]
			AND	D.[eeDependentRelationID] in (2,8) -- Spouse or Domestic Partner
		INNER JOIN	PersonCoverage45	PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 	= PC.[EmployersID]
			AND PROD.[ProductsID] 	= PC.[ProductsID]
			AND	PROD.[EmployerKey]	IN ('1')
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 	= PC.[EmployersID]
			AND OPT.[ProductsID] 	= PC.[ProductsID]
			AND OPT.[OptionsID] 	= PC.[OptionsID]
			AND	OPT.[OptOutFlag] 	= 0
		INNER JOIN	DependentCoverage45 DC
			ON	DC.[mapJobsID]		=	D.[mapJobsID]
			AND	DC.[DependentsID] 	= 	D.[DependentsID]
			AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
			AND	DC.[eeEventID] = 10	-- Marriage
WHERE	DO.[mapJobsID] = @intJobsID




/*************************************************************************
HEADER / TRAILER
*************************************************************************/
DECLARE	@intCountParticipant 	int
DECLARE	@intCountDependent		int

--Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*),0)
FROM 	DataOutCeridianCOBRAParticipant
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	ErrorFlag IS NULL 
	
SELECT 	@intCountDependent = ISNULL(Count(*),0)
FROM 	DataOutCeridianCOBRADependent
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	ErrorFlag IS NULL 

UPDATE	DO
SET		[TotRecords] = @intCountParticipant + @intCountDependent,
		[TotPartic] = @intCountParticipant,
		[TotDepend] = @intCountDependent
FROM	DataOutCeridianCOBRATrailer DO
WHERE	mapJobsID = @intJobsID

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAHeader', 'RptBegDat',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAHeader', 'RptEndDat',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAHeader', 'CreateDt',		112

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRATrailer', 'RptBegDat',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRATrailer', 'RptEndDat',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRATrailer', 'CreateDt',		112
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Header / Trailer Logic', 1
	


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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)

	RETURN


