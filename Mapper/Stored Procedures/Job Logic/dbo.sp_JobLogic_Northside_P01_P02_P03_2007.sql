CREATE PROCEDURE stage.sp_JobLogic_Northside_P01_P02_P03_2007
	(  
		@intEmployersID		as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges  	as int  
	)  

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the Payroll fee from Campus to NISD

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		04/26/2006

History:	Thuy Bui				10/23/2006	Modified for 2007 version

			Thuy Bui				10/30/2006	TD #1761
												Change DEDC_CODE mapping to use carNISDPayrollDedCode
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= xx
SET		@intJobsID 			= xxx
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	sp_JobLogic_Northside_P01_P02_P03_2007	@intEmployersID, 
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

DECLARE	@varTableName			varchar(100)
DECLARE	@varFirstFeed			varchar(255)
DECLARE	@varSecondFeed			varchar(255)
DECLARE	@intFirstFeed			int
DECLARE	@intSecondFeed			int

DECLARE	@varAETerminationDate	varchar(255)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= xx
	SET		@intJobsID 			= xxx
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Northside_P01_P02_P03_2007'
SET	@varTableName = 'DataOutNorthsideP01P02MedicalPayroll'

EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'AETerminationDate',  	@varAETerminationDate OUTPUT

/*****************************************************************
See if we are in the first or Second Feed
*****************************************************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'FirstFeed', 	@varFirstFeed OUTPUT
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'SecondFeed', 	@varSecondFeed OUTPUT

IF	@varFirstFeed IS NULL
	SET	@intFirstFeed = 0
ELSE
	BEGIN
		IF DATEDIFF(d,CAST(@varFirstFeed as datetime),GetDate()) = 0
			SET	@intFirstFeed = 1
		ELSE
			SET	@intFirstFeed = 0
	END

IF	@varSecondFeed IS NULL
	SET	@intSecondFeed = 0
ELSE
	BEGIN
		IF DATEDIFF(d,CAST(@varSecondFeed as datetime),GetDate()) = 0
			SET	@intSecondFeed = 1
		ELSE
			SET	@intSecondFeed = 0
	END
	
	
/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_Northside_P01P02_Payroll_2007	@intEmployersID, 
												@intJobsID,
												@intFirstFeed,
												@intSecondFeed
												
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_DATAOUT_Northside_P01P02_Payroll_2005'


/*************************************************************************
		Additional Mapping (if any)	
*************************************************************************/
UPDATE	DO
SET		[DEDC_CODE]	=	C.[DeductionCode]
FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
		INNER JOIN carNISDPayrollDedCode AS C	ON	C.[mapJobsID]		=	DO.[mapJobsID]
												AND	C.[ProductBAFFCode]	=	DO.[ProductEmployerKey]
												AND	C.[OptionBAFFCode]	=	DO.[OptionEmployerKey]
												AND	C.[CoverageLevelID]	=	DO.[CoverageLevelID]
												AND	C.[TRSFlag]			=	DO.[OrgField4EmployerKey]
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE	DO
SET		[DEDC_CODE]	=	C.[DeductionCode]
FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
		INNER JOIN carNISDPayrollDedCode AS C	ON	C.[mapJobsID]		=	DO.[mapJobsID]
												AND	C.[ProductBAFFCode]	=	DO.[ProductEmployerKey]
												AND	C.[OptionBAFFCode]	=	DO.[OptionEmployerKey]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductEmployerKey] = 'X'


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion 					@intEmployersID, @intJobsID, @varTableName

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 20
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Conversions'


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'DEDC_STAFF_ID'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName,	'EFFECTIVE_DATE', 112

EXEC sp_br_Roundto2ImpliedDecimal @intEmployersID, @intJobsID, @varTableName, 'DEDC_AMT'


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 30
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Business Rules'


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		IF @intTrackChanges = 1 
			EXEC sp_TrackChanges_Northside_P01P02_Payroll_2007	@intEmployersID, 
																@intJobsID, 
																@intTestMode, 
																@intLogLoadID,
																@intFirstFeed,
																@intSecondFeed

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 70
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Track Changes Logic'
	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
EXEC sp_br_SSN_To_AllNumeric		@intEmployersID, @intJobsID, @varTableName, 'DEDC_STAFF_ID'
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @varTableName,	'EFFECTIVE_DATE',112

--	EXEC sp_br_Roundto2ImpliedDecimal 	@intEmployersID, @intJobsID, @varTableName, 'DEDC_AMT'
EXEC sp_br_ReplaceField 			@intEmployersID, @intJobsID, @varTableName, 'DEDC_AMT', '.', '', 0


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 40
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'


/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
UPDATE	DataOutNorthsideP01P02MedicalPayroll
SET		[DEDC_AMT] = '0000000'
WHERE	mapJobsID = @intJobsID
AND		[DEDC_CODE] IN ('901', '902')


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 50
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'


/*****************************
--This is the First Feed
*****************************/
IF	@intFirstFeed = 1 OR @intSecondFeed = 1
	BEGIN
		-- 2) All the effective date must be 1/1/2004. 
		-- Please put in the logic, if the effective date is prior to 1/1/2004 then set to 1/1/2004.
		UPDATE	DO
		SET		[EFFECTIVE_DATE] =  @varAETerminationDate
		FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		CAST([EFFECTIVE_DATE] AS datetime) < CAST(@varAETerminationDate AS datetime)

		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName,	'EFFECTIVE_DATE',112
		
		
		-- IF DEDC-CODE = 016 AND DEDC-SEQ IS BLANK, THEN SET DEDC-CAFE TO CURRENT YEAR DEDC-CAFE 
		UPDATE	DO
		SET		[DEDC_CAFE] =  ADO.[DEDC_CAFE]
		FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
				INNER JOIN ArchiveDataOutNorthsideP01P02MedicalPayroll AS ADO
					ON	ADO.[mapJobsID] 			= DO.[mapJobsID]
					AND	ADO.[MapperID]				= DO.[MapperID]
					AND	ADO.[ProductEmployerKey] 	= DO.[ProductEmployerKey]
					AND	ISNULL(ADO.[DEDC_SEQ], '') 	= ISNULL(DO.[DEDC_SEQ], '')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[DEDC_CODE] IN ('016', '816')
		AND		DO.[DEDC_SEQ] IS NULL
		

		-- IF DEDC-CODE = 016 AND DEDC-SEQ = 1, THEN SET DEDC-CAFE TO "N"
		UPDATE	DO
		SET		[DEDC_CAFE] =  'N'
		FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[DEDC_CODE] IN ('016', '816')
		AND		DO.[DEDC_SEQ] = '1'
	END
	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 60
		GOTO 	ERRORHANDLER
	END	
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, '1st or 2nd Feed Logic'


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error There was a Problem DataOut stored procedure.'
			WHEN 20 THEN 'Error There was a Problem with Conversions.'
			WHEN 30 THEN 'Error There was a Problem with Business Rules'
			WHEN 40 THEN 'Error There was a Problem with Setting COBRA flags'
			WHEN 50 THEN 'Error There was a Problem with Zero PAD'
			WHEN 60 THEN 'Error There was a Problem with 1st or 2nd Feed Logic'
			WHEN 70 THEN 'Error There was a Problem with sp_TrackChanges_Northside_P01P02_Payroll_2007.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
