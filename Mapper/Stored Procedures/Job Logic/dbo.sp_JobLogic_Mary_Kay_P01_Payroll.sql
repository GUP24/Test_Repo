CREATE PROCEDURE stage.sp_JobLogic_Mary_Kay_P01_Payroll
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Nathan Johnson		10/05/2004	Created

History:	Nathan Johnson		10/05/2004	Created
			
			Thuy Bui			02/22/2005	Do not send term more than once
			
			Thuy Bui			05/16/2005	Do not send term more than once
											Take out "AND	ADO.[ErrorFlag] IS NULL"
										
			Richard W Colins	10/27/2005	Per TD #346 - ClassID is not being used to determine eligibility any longer. 
											Now PersonsStatus is used to determine eligibility.  Removed code restricting data based
											on ClassID = 99
											
			Richard W Colins	 1/11/2005	Per TD #877 - Modified to Death event.
														- Modified to set "fabricated" Award AD&D products Coverage end date 
														  to Award Life Coverage End date
														  
			Richard W Colins	 4/27/2005	Per TD #922 - Converted to sp_JobLogic for DP.NET
			
			Gopala				 7/8/2008	TD #3058 - Update ClassID with Persons50 ClassID for terms added back.
														  
														  

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 65
SET		@intJobsID 			= 545
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Mary_Kay_P01_Payroll]	@intEmployersID, 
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

	SET 	@intEmployersID		= 65
	SET		@intJobsID 			= 545
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Mary_Kay_P01_Payroll'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_Mary_Kay_P01_Payroll	@intEmployersID, 
										@intJobsID,
										@intLogLoadID


SET @varLogMsg	= 'sp_DATAOUT_Mary_Kay_P01_Payroll'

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
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
								
SET @varLogMsg	= 'Conversions'
								
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/
--EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'SocialSecurity', '-', '', 0
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'BirthDate',					999, 	0


SET @varLogMsg	= 'Business Rules'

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
		--Flag the New Records with a N
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
							@intJobsID, 
							@vcAdditionalClause	= ' and A.ProductBAFFCode = B.ProductBAFFCode ',
							@intAddBackTerm		= 1,
							@intAddBackChange	= 0


		SET @varLogMsg = 'sp_Change_Mark_New_Records'
											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


		--		Set Coverage End Date for termed records
		DECLARE	@varValue	varchar(255)
		SET	@varValue = CONVERT(VARCHAR, GETDATE(), 101)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutMaryKayP01Payroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '13',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutMaryKayP01Payroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '7',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutMaryKayP01Payroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '14',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutMaryKayP01Payroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '8',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutMaryKayP01Payroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '16',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutMaryKayP01Payroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '10',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutMaryKayP01Payroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '18',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutMaryKayP01Payroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '12',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 101


		
		SET @varLogMsg = 'Track Changes Logic'
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

/*
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 40
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/
/*************************************************************************
	TD #3058
	Update the ClassID from Persons50 if record is a termination being
	added back.
*************************************************************************/

UPDATE	DO
SET		DO.[ClassID] = P.[eeClassID]
FROM	DataOutMaryKayP01Payroll 	DO
		INNER JOIN	Persons50		P	ON	DO.[mapJobsID] = P.[mapJobsID]
										AND	DO.[PersonsID] = P.[PersonsID]
										AND DO.[ClassID] <> P.[eeClassID]
		INNER JOIN ArchiveDataOutMaryKayP01Payroll AS ADO	ON 	ADO.[mapJobsID]						=	DO.[mapJobsID]
																	AND	ADO.[MapperID] 						= 	DO.[MapperID]
																	AND	ADO.[ProductBAFFCode] 				= 	DO.[ProductBAFFCode]
																	AND	ISNULL(ADO.[ActionFlag], '') 		<> 'T'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Show all records where the persons status != 1', 1


/*************************************************************************
	Show all records where the persons status != 1 that were previously marked as
	'99' for not showing new terms.
*************************************************************************/

UPDATE	DO
SET		DO.[ErrorFlag] = NULL
FROM	DataOutMaryKayP01Payroll 	DO
		INNER JOIN	Persons50		P	ON	DO.[mapJobsID] = P.[mapJobsID]
										AND	DO.[PersonsID] = P.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		P.[eePersonStatusID] != 1
AND		DO.[ErrorFlag] in ('99','98')

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Show all records where the persons status != 1', 1
/*************************************************************************
	Send Terms Once
*************************************************************************/

UPDATE	DO
SET		[ErrorFlag] = 98
FROM	DataOutMaryKayP01Payroll AS DO
		INNER JOIN ArchiveDataOutMaryKayP01PayrollHistory AS ADO	ON 	ADO.[mapJobsID]						=	DO.[mapJobsID]
																	AND	ADO.[MapperID] 						= 	DO.[MapperID]
																	AND	ADO.[ProductBAFFCode] 				= 	DO.[ProductBAFFCode]
																	AND	ISNULL(ADO.[CoverageEndDate], '') 	= 	ISNULL(DO.[CoverageEndDate], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[CoverageEndDate] IS NOT NULL
AND		DO.[ErrorFlag] IS NULL
AND 	ADO.[ActionFlag] = 'T'

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Send Terms Once', 1
/*************************************************************************
	Correct the status indicator for all records added back as termed since
	the employee was termed.
	
	Updated per TD #877
*************************************************************************/
UPDATE 	DO
SET		StatusIndicator  = CASE WHEN P.[eePersonStatusID] = 1 THEN 2
 								WHEN P.[eePersonStatusID] = 2 THEN 3
 							END
FROM 	DataOutMaryKayP01Payroll DO
		INNER JOIN Persons50 P 	ON 	DO.[mapJobsID] = P.[mapJobsID]
								AND	DO.[PersonsID] = P.[PersonsID]
WHERE 	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[ActionFlag] = 	'T'

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Correct the status indicator', 1	

/*************************************************************************
	TD #877
	Use Award Life CoverageEndDate on Award AD&D fabricated termination
*************************************************************************/

UPDATE 	DO
SET		[CoverageEndDate] = DO2.[CoverageEndDate]
FROM 	DataOutMaryKayP01Payroll DO
		INNER JOIN DataOutMaryKayP01Payroll DO2		ON	DO.[mapJobsID] 			=	DO2.[mapJobsID]
													AND	DO.[PersonsID]			=	DO2.[PersonsID]
													AND	DO.[ActionFlag]			=	'T'
													AND	DO.[ProcessOrder]		=	2		-- Fabricated Award AD&D record
													AND	DO2.[ProductBAFFCode]	=	'13'
													AND DO2.[CoverageEndDate] 	IS NOT NULL
WHERE 	DO.[mapJobsID] 		= 	@intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Use Award Life CoverageEndDate on Award AD&D fabricated termination', 1	
	
/*************************************************************************
	TD #877
	Check to see if 2 records for Award AD&D are on the file and if so the
	error out the fabricated one.
*************************************************************************/
UPDATE	DO
SET	ErrorFlag = '3'
FROM	DataOutMaryKayP01Payroll DO
	INNER JOIN	DataOutMaryKayP01Payroll DO2
		ON	DO.[mapJobsID]		=	DO2.[mapJobsID]
		AND	DO.[PersonsID]		=	DO2.[PersonsID]
		AND	DO.[ProductID]		=	DO2.[ProductID]
		AND	DO.[ProcessOrder] 	=	2
		AND	DO2.[ProcessOrder]	=	1
WHERE	DO.[mapJobsID] = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Check to see if 2 records for Award AD&D are on the file and if so the error out the fabricated one.', 1	

/*************************************************************************
	TD #877
	Set Termed records CoverageIndicator = 1
*************************************************************************/
UPDATE	DO
SET		CoverageIndicator = '0'
FROM	DataOutMaryKayP01Payroll DO
WHERE	DO.[mapJobsID]	= @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		(
				DO.[ActionFlag] = 'T'
			OR
				DO.[CoverageEndDate] IS NOT NULL
		)

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set Termed records CoverageIndicator = 1', 1	
	
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 45
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Custom Logic'

/*************************************************************************
HEADER / TRAILER
*************************************************************************/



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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
