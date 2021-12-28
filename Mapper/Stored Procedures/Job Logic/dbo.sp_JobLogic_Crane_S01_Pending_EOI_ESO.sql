CREATE PROCEDURE stage.sp_JobLogic_Crane_S01_Pending_EOI_ESO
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
Purpose :	This Proc will run Job specific logic for the Proprietary data 
			feed from Precept - Crane to ESO for Pending EOI

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		11/15/2007	TD #2654 (BAEDI) and ITG #67960

History:	Richard W Collins		01/30/2008	TD #2654 (BAEDI) and ITG #70869
			Fixed Child Vol Life Current Volume to populate correctly.
			Fixed bug causing invalid cast on Volume comparisions by not using ISNULL
			
			Richard W Collins		01/30/2008	TD #2654 (BAEDI) and ITG #70869
			Modified per ESO to not pull dependency EOI

	
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 107
SET		@intJobsID 			= 1135
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Crane_S01_Pending_EOI_ESO]	@intEmployersID, 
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

	SET 	@intEmployersID		= 107
	SET		@intJobsID 			= 1135
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Crane_S01_Pending_EOI_ESO'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							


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
		Event Indicator Mapping
*************************************************************************/
DECLARE @intNextYear as int

SELECT	@intNextYear = [NextYearMode]
FROM	mapJobsPrefs
WHERE	mapJobsID = @intJobsID

IF(@intNextYear = 1)
BEGIN
	SET @varLogMsg = 'Set Event Indicator for Annual Enrollment'
	
	UPDATE	DO
	SET		Event = 'A'
	FROM	DataOutCraneS01PendingCoverageESO DO
	WHERE	DO.[mapJobsID] = @intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
END
ELSE
BEGIN
	SET @varLogMsg = 'Set Event Indicator for Ongoing Enrollment'

	UPDATE	DO
	SET		Event = 'O'
	FROM	DataOutCraneS01PendingCoverageESO DO
	WHERE	DO.[mapJobsID] = @intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
END



/*************************************************************************
		Employee Vol Life Requested Volume
*************************************************************************/
SET @varLogMsg = 'EE Vol Life Requested Volume'

UPDATE	DO
SET		DO.[EEVolLifeRequestedVolume] 		= ISNULL(PPC.Volume,0)
FROM 	DataOutCraneS01PendingCoverageESO DO
		INNER JOIN PendingPersCoverage50 PPC
			ON  PPC.[EmployersID] 			= DO.[mapEmployersID]
			AND PPC.[PersonsID]				= DO.[PersonsID]
			AND	PPC.[eeElectionTypeID]		!= 16	-- No dependency EOI records
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
			AND	PROD.[EmployerKey]			= '14'
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
			AND	OPT.[OptOutFlag]			= 0
WHERE	DO.[mapJobsID] 						= @intJobsID 
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
		Spouse Vol Life Requested Volume
*************************************************************************/
SET @varLogMsg = 'SP Vol Life Requested Volume'

UPDATE	DO
SET		DO.[SPVolLifeRequestedVolume] 		= ISNULL(PPC.Volume,0)
FROM 	DataOutCraneS01PendingCoverageESO DO
		INNER JOIN PendingPersCoverage50 PPC
			ON  PPC.[EmployersID] 			= DO.[mapEmployersID]
			AND PPC.[PersonsID]				= DO.[PersonsID]
			AND	PPC.[eeElectionTypeID]		!= 16	-- No dependency EOI records
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
			AND	PROD.[EmployerKey]			= '16'
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
			AND	OPT.[OptOutFlag]			= 0
WHERE	DO.[mapJobsID] 						= @intJobsID 
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
		Child Vol Life Requested Volume
*************************************************************************/
SET @varLogMsg = 'CH Vol Life Requested Volume'

UPDATE	DO
SET		DO.[CHVolLifeRequestedVolume] 		= ISNULL(PPC.Volume,0)
FROM 	DataOutCraneS01PendingCoverageESO DO
		INNER JOIN PendingPersCoverage50 PPC
			ON  PPC.[EmployersID] 			= DO.[mapEmployersID]
			AND PPC.[PersonsID]				= DO.[PersonsID]
			AND	PPC.[eeElectionTypeID]		!= 16	-- No dependency EOI records
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
			AND	PROD.[EmployerKey]			= '18'
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
			AND	OPT.[OptOutFlag]			= 0
WHERE	DO.[mapJobsID] 						= @intJobsID 
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
		Employee Vol Life Current Volume
*************************************************************************/
SET @varLogMsg = 'EE Vol Life Current Volume'

UPDATE	DO
SET		[EEVolLifeCurrentVolume]	= 	ISNULL(PC.[Volume],0)
FROM	DataOutCraneS01PendingCoverageESO DO
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'14'
		INNER JOIN camOptions OPT
			ON	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID]	=	@intJobsID
AND		ISNULL(DO.[EEVolLifeRequestedVolume],'0') 	!= 	'0'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
		Spouse Vol Life Current Volume
*************************************************************************/
SET @varLogMsg = 'SP Vol Life Current Volume'

UPDATE	DO
SET		[SPVolLifeCurrentVolume] 	= 	ISNULL(PC.[Volume],0)
FROM	DataOutCraneS01PendingCoverageESO DO
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'16'
		INNER JOIN camOptions OPT
			ON	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID]	=	@intJobsID
AND		ISNULL(DO.[SPVolLifeRequestedVolume],'0') != '0'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
		Child Vol Life Current Volume
*************************************************************************/

SET @varLogMsg = 'CH Vol Life Current Volume'

UPDATE	DO
SET		[CHVolLifeCurrentVolume] 	= 	ISNULL(PC.[Volume],0)
FROM	DataOutCraneS01PendingCoverageESO DO
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'18'
		INNER JOIN camOptions OPT
			ON	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID]	=	@intJobsID
AND		ISNULL(DO.[CHVolLifeRequestedVolume],'0') != '0'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
		EE, SP, CH Amounts to be Underwritten
*************************************************************************/
SET @varLogMsg = 'EE, SP, CH Amounts to be Underwritten'

UPDATE	DO
SET		DO.[EEVolLifeUwtAmount] = CAST(ISNULL(DO.[EEVolLifeRequestedVolume],0) as decimal(18,2)) - CAST(ISNULL(DO.[EEVolLifeCurrentVolume],0) as decimal(18,2)),
		DO.[SPVolLifeUwtAmount] = CAST(ISNULL(DO.[SPVolLifeRequestedVolume],0) as decimal(18,2)) - CAST(ISNULL(DO.[SPVolLifeCurrentVolume],0) as decimal(18,2)),
		DO.[CHVolLifeUwtAmount] = CAST(ISNULL(DO.[CHVolLifeRequestedVolume],0) as decimal(18,2)) - CAST(ISNULL(DO.[CHVolLifeCurrentVolume],0) as decimal(18,2))
FROM 	DataOutCraneS01PendingCoverageESO DO
WHERE	DO.[mapJobsID] 			= @intJobsID 
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	


/*************************************************************************
	Set any Negative EELifeAmtToBeUnderwritten to Zero
*************************************************************************/
SET @varLogMsg = 'EE - Set any Negative EELifeAmtToBeUnderwritten to zero'

UPDATE	DO
SET		DO.[EEVolLifeUwtAmount] = '0'
FROM	DataOutCraneS01PendingCoverageESO DO
WHERE	Cast(DO.[EEVolLifeUwtAmount] as Decimal(18,2)) < 0
AND		DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

/*************************************************************************
	Set any Negative SPLifeAmtToBeUnderwritten to Zero
*************************************************************************/
SET @varLogMsg = 'SP - Set any Negative SPLifeAmtToBeUnderwritten to zero'

UPDATE	DO
SET		DO.[SPVolLifeUwtAmount] = '0'
FROM	DataOutCraneS01PendingCoverageESO DO
WHERE	Cast(DO.[SPVolLifeUwtAmount] as Decimal(18,2)) < 0
AND		DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

/*************************************************************************
	Set any Negative CHLifeAmtToBeUnderwritten to Zero
*************************************************************************/
SET @varLogMsg = 'CH - Set any Negative CHLifeAmtToBeUnderwritten to zero'

UPDATE	DO
SET		DO.[CHVolLifeUwtAmount] = '0'
FROM	DataOutCraneS01PendingCoverageESO DO
WHERE	Cast(DO.[CHVolLifeUwtAmount] as Decimal(18,2)) < 0
AND		DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	


	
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

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCraneS01PendingCoverageESO', 'BirthDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCraneS01PendingCoverageESO', 'HireDate',	101, 	0

EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS01PendingCoverageESO', 'EEVolLifeRequestedVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS01PendingCoverageESO', 'SPVolLifeRequestedVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS01PendingCoverageESO', 'CHVolLifeRequestedVolume'

EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS01PendingCoverageESO', 'EEVolLifeCurrentVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS01PendingCoverageESO', 'SPVolLifeCurrentVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS01PendingCoverageESO', 'CHVolLifeCurrentVolume'

EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS01PendingCoverageESO', 'EEVolLifeUwtAmount'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS01PendingCoverageESO', 'SPVolLifeUwtAmount'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS01PendingCoverageESO', 'CHVolLifeUwtAmount'

EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS01PendingCoverageESO', 'Salary'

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
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	
/*************************************************************************
	Remove records from file with no Pending Vol
*************************************************************************/
SET @varLogMsg = 'Remove records from file with no Pending Vol'

UPDATE	DO
SET		ErrorFlag = '1'
FROM	DataOutCraneS01PendingCoverageESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[EEVolLifeUwtAmount],'0') = '0'
AND		ISNULL(DO.[SPVolLifeUwtAmount],'0') = '0'
AND		ISNULL(DO.[CHVolLifeUwtAmount],'0') = '0'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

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
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/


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
