CREATE PROCEDURE stage.sp_JobLogic_Wescom_C09_FSA_Aetna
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
Purpose :	This Proc will run Job specific logic for the Proprietary 
			FSA data feed from SDCC to Aetna

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		06/23/2006	TD #1389 (BAEDI) and ITG #38250

History:	Richard W Collins		09/20/2006	TD #1653 (BAEDI) and ITG #41987
												Fixed Typo on Maximum Election Amount join
			
			Richard W Collins		09/28/2006	TD #1653 (BAEDI) and ITG #41987
												* Interface updated to Changes only
												* Updated StatusEffectiveDate logic
												* Updated MaximumEffectiveDate logic
												
			Richard W Collins		10/23/2006	TD #1760 (BAEDI) and ITG #41987
												Reset Interface to be a full file per carrier
												
			Richard W Collins		11/01/2006	TD #1810 (BAEDI) and ITG #44941
												Removed logic for setting Status Effective date
												to LOA data for Status 4,18,19.  Expanded Status
												effective date logic to update based on personsstatus
												in 4,18,19 as well as 14

			
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 63
SET		@intJobsID 			= 992
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Wescom_C09_FSA_Aetna]	@intEmployersID, 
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

	SET 	@intEmployersID		= 63
	SET		@intJobsID 			= 992
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Wescom_C09_FSA_Aetna'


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
		Original Participation Date
		Use earliest of Products 19
*************************************************************************/
SET @varLogMsg = 'Original Participation Date Product 19'

UPDATE	DO
SET		[OriginalParticipationDate] = PC.[CoverageBeginDate]
FROM	DataOutSDCCC02EmployeeDemo DO
		INNER JOIN Persons50 P
			ON	P.[mapJobsID] = DO.[mapJobsID]
			AND P.[PersonsID] = P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC	
			ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
			AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD	
			ON	PROD.[ProductsID] 			= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'19'
		INNER JOIN camOptions AS OPT		
			ON	OPT.[ProductsID]				= 	PC.[ProductsID]
			AND OPT.[OptionsID] 				= 	PC.[OptionsID]
			AND	OPT.[EmployerKey]			=	'6'
WHERE	DO.[mapJobsID] = @intJobsID


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/*************************************************************************
		Original Participation Date
		Use earliest of Products 20
*************************************************************************/
SET @varLogMsg = 'Original Participation Date Product 20'

UPDATE	DO
SET		[OriginalParticipationDate] = PC.[CoverageBeginDate]
FROM	DataOutSDCCC02EmployeeDemo DO
		INNER JOIN Persons50 P
			ON	P.[mapJobsID] = DO.[mapJobsID]
			AND P.[PersonsID] = P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC	
			ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
			AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD	
			ON	PROD.[ProductsID] 			= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'20'
		INNER JOIN camOptions AS OPT		
			ON	OPT.[ProductsID]				= 	PC.[ProductsID]
			AND OPT.[OptionsID] 				= 	PC.[OptionsID]
			AND	OPT.[EmployerKey]			=	'4'
WHERE	DO.[mapJobsID] = @intJobsID
AND		
	(
			PC.[CoverageBeginDate] < Cast(DO.[OriginalParticipationDate] as datetime) 
		OR
			DO.[OriginalParticipationDate] IS NULL
	)


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/*************************************************************************
	Status Effective Date Logic
*************************************************************************/
-- Person Status = 14
-- Use OriginalParticipationDate 
-- TD 1810
--SET @varLogMsg = 'Update StatusEffectiveDate for Status = 14'
-- Person Status in 14
SET @varLogMsg = 'Update StatusEffectiveDate for Status  14'


UPDATE	DO
SET		[StatusEffectiveDate] = Demo.[OriginalParticipationDate]
FROM	DataOutSDCCC02EmployeeDemo Demo
		INNER JOIN DataOutSDCCC02FSAElection DO
			ON 	DO.[mapJobsID] = Demo.[mapJobsID]
			AND	DO.[PersonsID] = Demo.[PersonsID]
		INNER JOIN Persons50 P
			ON	P.[mapJobsID] = DO.[mapJobsID]
			AND P.[PersonsID] = DO.[PersonsID]			
WHERE	DO.[mapJobsID] = @intJobsID
AND		P.[eePersonStatusID] in (14)


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	

/*************************************************************************
	Maximum Effective Date
*************************************************************************/
SET @varLogMsg = 'Maximum Effective Date'

UPDATE	DO
SET		[MaximumEffectiveDate] = ISNULL(DO.[StatusEffectiveDate],'000000000')
FROM	DataOutSDCCC02FSAElection DO
WHERE	DO.[mapJobsID] = @intJobsID


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/*************************************************************************
	Maximum Election Amount
*************************************************************************/
SET @varLogMsg = 'Maximum Election Amount'

UPDATE	DO
SET		[MaximumElectionAmount] = 	CASE 
										WHEN ISNULL(PC.[GoalAmount], 0) = 0 THEN '000000000'
										ELSE PC.[GoalAmount]
									END
FROM	DataOutSDCCC02FSAElection DO
		INNER JOIN Persons50 P
			ON	P.[mapJobsID] = DO.[mapJobsID]
			AND P.[PersonsID] = DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC	
			ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
			AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD	
			ON	PROD.[ProductsID] 			= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
		INNER JOIN camOptions AS OPT		
			ON	OPT.[ProductsID]			= 	PC.[ProductsID]
			AND OPT.[OptionsID] 			= 	PC.[OptionsID]
			AND	OPT.[EmployerKey]			=	DO.[OptionBAFFCode]
WHERE	DO.[mapJobsID] = @intJobsID
	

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

EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutSDCCC02EmployeeDemo', 	'SSNID'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutSDCCC02FSAElection', 	'SSNID'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutSDCCC02FSAAmounts', 	'SSNID'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC02EmployeeDemo', 	'DateofBirth',	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC02EmployeeDemo', 	'OriginalParticipationDate',	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC02FSAElection', 	'StatusEffectiveDate',	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC02FSAElection', 	'MaximumEffectiveDate',	999

EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutSDCCC02FSAElection', 	'MaximumElectionAmount', '.', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutSDCCC02EmployeeDemo', 	'ZipCode', '-', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutSDCCC02FSAAmounts', 	'EmployeeContributionAmount', '.', ''


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Format all SSN fields to Aetna Spec
*************************************************************************/

UPDATE	DO
SET		SSNID = '0' + SSNID
FROM	DataOutSDCCC02EmployeeDemo DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		LEN(DO.[SSNID]) = 9
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Format SSN for DataOutSDCCC02EmployeeDemo',1, -1, @@ERROR

	
UPDATE	DO
SET		SSNID = '0' + SSNID
FROM	DataOutSDCCC02FSAElection DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		LEN(DO.[SSNID]) = 9


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Format SSN for DataOutSDCCC02FSAElection',1, -1, @@ERROR


UPDATE	DO
SET		SSNID = '0' + SSNID
FROM	DataOutSDCCC02FSAAmounts DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		LEN(DO.[SSNID]) = 9


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Format SSN for DataOutSDCCC02FSAAmounts',1, -1, @@ERROR


/*************************************************************************
	Format ZipCode field to Aetna Spec - PAD with zeros on right 
*************************************************************************/
UPDATE	DO
SET		[ZipCode] = DO.[ZipCode] + REPLICATE('0',9-Len(DO.[ZipCode]))
FROM	DataOutSDCCC02EmployeeDemo	DO
WHERE	DO.[mapJobsID] = @intJobsID


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Format ZipCode in DataOutSDCCC02EmployeeDemo',1, -1, @@ERROR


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
											@vcAdditionalClause	= ' AND ISNULL(A.[ProductBAFFCode], '''') 	= 	ISNULL(B.[ProductBAFFCode], '''') ',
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
		/*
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
		
		
		-- Person Status = 1
		-- Use Termination date + 1
		SET @varLogMsg = 'Update StatusEffectiveDate for  Status = 1'
		
		
		UPDATE	DO
		SET		[StatusEffectiveDate] = dateadd(d,1,P.[TerminationDate]),
				[EnrollmentStatusCode] = 'L'
		FROM	DataOutSDCCC02FSAElection DO
				INNER JOIN Persons50 P
					ON	P.[mapJobsID] = DO.[mapJobsID]
					AND P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		P.[eePersonStatusID] in (1)
		
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		
		SET @varLogMsg = 'Update EnrollmentStatusCode for Status = 14'
		
		
		UPDATE	DO
		SET		[EnrollmentStatusCode] = 'A'
		FROM	DataOutSDCCC02FSAElection DO
				INNER JOIN Persons50 P
					ON	P.[mapJobsID] = DO.[mapJobsID]
					AND P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		P.[eePersonStatusID] in (14)
			
			
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		

		-- Person Status = 14 and Opt Out
		-- Use 'L' instead of 'A'
		SET @varLogMsg = 'Persons Status conversion for opt out'
		
		UPDATE	DO
		SET		[EnrollmentStatusCode] = 'L'
		FROM	DataOutSDCCC02FSAElection DO
				INNER JOIN Persons50 P
					ON	P.[mapJobsID] = DO.[mapJobsID]
					AND P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		P.[eePersonStatusID] in (14)
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[EnrollmentStatusCode] = 'A'
		
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


		/**********************************************************************************************	
			Record Type 30: Send this record with zeros for employee contribution amount when
			Enrollment Status Code will be L for termination.
		**********************************************************************************************/
		SET @varLogMsg = 'Set employee contribution amount when Enrollment Status Code will be L for termination'
		
		UPDATE	DO
		SET		[EmployeeContributionAmount] = '0'
		FROM	DataOutSDCCC02FSAAmounts DO
				INNER JOIN DataOutSDCCC02FSAElection E
					ON	E.[mapJobsID] 		= DO.[mapJobsID]
					AND E.[PersonsID] 		= DO.[PersonsID]
				INNER JOIN Persons50 P
					ON	P.[mapJobsID] 		= DO.[mapJobsID]
					AND P.[PersonsID] 		= DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC	
					ON 	PC.[mapJobsID] 		= 	P.[mapJobsID]
					AND	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD	
					ON	PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
				INNER JOIN camOptions AS OPT		
					ON	OPT.[ProductsID]	= 	PC.[ProductsID]
					AND OPT.[OptionsID] 	= 	PC.[OptionsID]
					AND	OPT.[EmployerKey]	=	DO.[OptionBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		E.[EnrollmentStatusCode] = 'L'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
			
		/**********************************************************************************************	
			Do not send 30 record when the 20 Record has an L
		**********************************************************************************************/
		/*
		SET @varLogMsg = 'Do not send 30 record when the 20 Record has an L'
		
		UPDATE	DO
		SET		[ErrorFlag] = '11'
		FROM	DataOutSDCCC02FSAAmounts DO
				INNER JOIN DataOutSDCCC02FSAElection E
					ON	E.[mapJobsID] 		= DO.[mapJobsID]
					AND E.[PersonsID] 		= DO.[PersonsID]
				INNER JOIN Persons50 P
					ON	P.[mapJobsID] 		= DO.[mapJobsID]
					AND P.[PersonsID] 		= DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC	
					ON 	PC.[mapJobsID] 		= 	P.[mapJobsID]
					AND	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD	
					ON	PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
				INNER JOIN camOptions AS OPT		
					ON	OPT.[ProductsID]	= 	PC.[ProductsID]
					AND OPT.[OptionsID] 	= 	PC.[OptionsID]
					AND	OPT.[EmployerKey]	=	DO.[OptionBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		E.[EnrollmentStatusCode] = 'L'
		
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
			
		*/
		/**********************************************************************************************	
			Special Logic to remove all records for a terminated member after being sent once...
		**********************************************************************************************/
		SET @varLogMsg = 'Send Terms Once Logic - DataOutSDCCC02EmployeeDemo'
		
		UPDATE	DO
		SET		ErrorFlag = '1'
		FROM	DataOutSDCCC02EmployeeDemo DO
				INNER JOIN ArchiveDataOutSDCCC02EmployeeDemo ADO
					ON 	ADO.[mapJobsID] = DO.[mapJobsID]
					AND	ADO.[PersonsID] = DO.[PersonsID]
					AND	ADO.[ActionFlag] = DO.[ActionFlag]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		
		SET @varLogMsg = 'Send Terms Once Logic - DataOutSDCCC02FSAElection'
				
		UPDATE	E
		SET		ErrorFlag = '1'
		FROM	DataOutSDCCC02EmployeeDemo D
				INNER JOIN DataOutSDCCC02FSAElection E
					ON 	E.[mapJobsID] = D.[mapJobsID]
					AND	E.[PersonsID] = D.[PersonsID]
		WHERE	D.[mapJobsID] = @intJobsID
		AND		D.[ErrorFlag] = '1'


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		
		SET @varLogMsg = 'Send Terms Once Logic - DataOutSDCCC02FSAAmounts'
				
		UPDATE	A
		SET		ErrorFlag = '1'
		FROM	DataOutSDCCC02EmployeeDemo D
				INNER JOIN DataOutSDCCC02FSAAmounts A
					ON 	A.[mapJobsID] = D.[mapJobsID]
					AND	A.[PersonsID] = D.[PersonsID]
		WHERE	D.[mapJobsID] = @intJobsID
		AND		D.[ErrorFlag] = '1'


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
				
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
		
		/**********************************************************************************************	
			Special Logic to Show record types based on changes made
		**********************************************************************************************/
		-- Original Participatation Date Updates 
		-- Show all record types when this is updated.
		
		-- Show Record Type 20 - Election
		/*
		SET @varLogMsg = 'Original Participatation Date Updates  - Show Election'
		UPDATE	DO
		SET		ActionFlag = 'C'
		FROM	DataOutSDCCC02EmployeeDemo D
				INNER JOIN ArchiveDataOutSDCCC02EmployeeDemo AD
					ON 	AD.[mapJobsID] = D.[mapJobsID]
					AND	AD.[PersonsID] = D.[PersonsID]
					AND	AD.[OriginalParticipationDate] != D.[OriginalParticipationDate]
				INNER JOIN DataOutSDCCC02FSAElection DO
					ON  DO.[mapJobsID] = D.[mapJobsID]
					AND	DO.[PersonsID] = D.[PersonsID]
		WHERE	D.[mapJobsID] = @intJobsID
		AND		D.[ErrorFlag] IS NULL
		
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
			
		-- Show Record Type 30 - FSA Amounts
		SET @varLogMsg = 'Original Participatation Date Updates  - Show FSA Amounts'
		UPDATE	DO
		SET		ActionFlag = 'C'
		FROM	DataOutSDCCC02EmployeeDemo D
				INNER JOIN ArchiveDataOutSDCCC02EmployeeDemo AD
					ON 	AD.[mapJobsID] = D.[mapJobsID]
					AND	AD.[PersonsID] = D.[PersonsID]
					AND	AD.[OriginalParticipationDate] != D.[OriginalParticipationDate]
				INNER JOIN DataOutSDCCC02FSAAmounts DO
					ON  DO.[mapJobsID] = D.[mapJobsID]
					AND	DO.[PersonsID] = D.[PersonsID]
		WHERE	D.[mapJobsID] = @intJobsID
		AND		D.[ErrorFlag] IS NULL
		
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
			
			
		-- Show record types 10 and 30 when record 20 is marked as Change
		SET @varLogMsg = 'Show record types 10 when record 20 is marked as change'

		UPDATE	D
		SET		ActionFlag = 'C'
		FROM	DataOutSDCCC02EmployeeDemo D
				INNER JOIN DataOutSDCCC02FSAElection DO
					ON  DO.[mapJobsID] = D.[mapJobsID]
					AND	DO.[PersonsID] = D.[PersonsID]
					AND	DO.[ActionFlag] = 'C'
					AND DO.[ErrorFlag] IS NULL
		WHERE	D.[mapJobsID] = @intJobsID


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			


		SET @varLogMsg = 'Show record types 30 when record 20 is marked as change'
		UPDATE	D
		SET		ActionFlag = 'C'
		FROM	DataOutSDCCC02FSAAmounts D
				INNER JOIN DataOutSDCCC02FSAElection DO
					ON  DO.[mapJobsID] = D.[mapJobsID]
					AND	DO.[PersonsID] = D.[PersonsID]
					AND	DO.[ActionFlag] = 'C'
					AND DO.[ErrorFlag] IS NULL
		WHERE	D.[mapJobsID] = @intJobsID


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR					
		*/
		
	END
	
	
/**********************************************************************************************	
	Special Logic to set Original Participation Date, Status Effective Date and 
	Maximum Effective Date to Coverage begin date
**********************************************************************************************/
SET @varLogMsg = 'New Coverage Records set StatusEffectiveDate, MaximumEffective date = OriginalParticipationDate'


UPDATE	F
SET		[StatusEffectiveDate] = E.[OriginalParticipationDate],
		[MaximumEffectiveDate] = E.[OriginalParticipationDate]
FROM	DataOutSDCCC02EmployeeDemo E
		INNER JOIN DataOutSDCCC02FSAElection F 
			ON		F.[mapJObsID] = E.[mapJobsID]
			AND		F.[PersonsID] = E.[PersonsID]
WHERE	F.[mapJobsID] = @intJobsID
AND		F.[ActionFlag] = 'N'


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC02FSAElection', 	'StatusEffectiveDate',	999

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

/*************************************************************************
		Header Record -- Electronic Transmission Header
*************************************************************************/
DELETE
FROM 	DataOutSDCCC02ETHeader
WHERE	mapJobsID = @intJobsID	


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Delete From DataOutSDCCC02ETHeader',1, -1, @@ERROR

	
INSERT INTO DataOutSDCCC02ETHeader 
		(
			mapEmployersID,
			mapJobsID,
			mapFileLoadLogID,
			RecordType,
			ControlNumber,
			ELRNumber,
			PolicyHolder,
			Product,
			RecordLength,
			SystemID7,
			SystemID8
		)
Values
		(
			@intEmployersID,
			@intJobsID,
			@intLogLoadID,
			'HEAD',
			'861470',
			'0 K',
			'Wescom',
			'FSA',
			'00200',
			'1LT',
			NULL
		)
		

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert DataOutSDCCC02ETHeader',1, -1, @@ERROR


/*************************************************************************
		Header Record -- File Header
*************************************************************************/
DELETE
FROM 	DataOutSDCCC02FileHeader
WHERE	mapJobsID = @intJobsID	


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Delete From DataOutSDCCC02FileHeader',1, -1, @@ERROR

	
INSERT INTO DataOutSDCCC02FileHeader 
		(
			mapEmployersID,
			mapJobsID,
			mapFileLoadLogID,
			RecordType,
			AccuredDate,
			ReportingOption
		)
Values
		(
			@intEmployersID,
			@intJobsID,
			@intLogLoadID,
			'00',
			Getdate(),
			'F1LTINFC'
		)


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert DataOutSDCCC02FileHeader',1, -1, @@ERROR


/*************************************************************************
		Trailer Record 
*************************************************************************/
DELETE
FROM 	DataOutSDCCC02Totals
WHERE	mapJobsID = @intJobsID	


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Delete From DataOutSDCCC02Totals',1, -1, @@ERROR

	
INSERT INTO DataOutSDCCC02Totals 
		(
			mapEmployersID,
			mapJobsID,
			mapFileLoadLogID,
			RecordType,
			TotalContributions,
			TotalNumberOfRecords
		)
Values
		(
			@intEmployersID,
			@intJobsID,
			@intLogLoadID,
			'90',
			0,
			0
		)


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert DataOutSDCCC02Totals Record',1, -1, @@ERROR
	
	
/*************************************************************************
	Update total contributions in trailer
*************************************************************************/
DECLARE @intTotalContributions as int

SELECT	@intTotalContributions = SUM(Cast(EmployeeContributionAmount as decimal(18,2)))
FROM	DataOutSDCCC02FSAAmounts DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Save total Contributions',1, -1, @@ERROR


UPDATE 	DOT
SET		[TotalContributions] = @intTotalContributions
FROM	DataOutSDCCC02Totals DOT
WHERE	DOT.[mapJobsID] = @intJobsID
	
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update DataOutSDCCC02Totals with total Contributions',1, -1, @@ERROR


/*************************************************************************
	Update total # of records in trailer
*************************************************************************/
DECLARE @intTotalRecords as int

SET @intTotalRecords = 0

-- Employee Demographic
SELECT 	@intTotalRecords = Count(*)
FROM	DataOutSDCCC02EmployeeDemo DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Save RecordCount in DataOutSDCCC02EmployeeDemo',1, -1, @@ERROR

	
-- Employee FSA election
SELECT 	@intTotalRecords = Count(*) + @intTotalRecords
FROM	DataOutSDCCC02FSAElection DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Save RecordCount in DataOutSDCCC02FSAElection',1, -1, @@ERROR	


-- Employee FSA election
SELECT 	@intTotalRecords = Count(*) + @intTotalRecords
FROM	DataOutSDCCC02FSAAmounts DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL



EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Save RecordCount in DataOutSDCCC02FSAAmounts',1, -1, @@ERROR	
	
	
UPDATE 	DOT
SET		[TotalNumberOfRecords] = @intTotalRecords
FROM	DataOutSDCCC02Totals DOT
WHERE	DOT.[mapJobsID] = @intJobsID


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update DataOutSDCCC02Totals with total Contributions',1, -1, @@ERROR


/*************************************************************************
	Format Date in Header/Trailer
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC02FileHeader', 		'AccuredDate',	999
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Format Header/Trailer Date',1, -1, @@ERROR
	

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
