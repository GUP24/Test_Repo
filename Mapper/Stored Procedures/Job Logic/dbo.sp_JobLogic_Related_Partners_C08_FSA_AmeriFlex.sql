CREATE PROCEDURE [Stage].[sp_JobLogic_Related_Partners_C08_FSA_AmeriFlex]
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
Purpose :	This Proc will run Job specific logic for the Proprietary 
\			data feed from Related Partners to AmeriFlex

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui			12/14/2006

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 35
SET		@intJobsID 			= 991
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Related_Partners_C08_FSA_AmeriFlex]	@intEmployersID, 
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

	SET 	@intEmployersID		= 35
	SET		@intJobsID 			= 991
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Related_Partners_C08_FSA_AmeriFlex'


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
SET @varLogMsg = 'Update EffectiveDate in Demo record - Product 19'


UPDATE	DO
SET		[EffectiveDate] = PC.[CoverageBeginDate]
FROM 	DataOutRPC08FSADemo DO
		INNER JOIN	Persons50 AS P
			ON	P.[mapJobsID] = DO.[mapJobsID]
			AND	P.[PersonsID] = DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC	
			ON 	PC.[EmployersID] 		= 	P.[EmployersID]
			AND	PC.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD			
			ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT			
			ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
			AND	OPT.[ProductsID] 		= 	PC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PC.[OptionsID]
WHERE	P.[mapJobsID] = @intJobsID 
AND		PROD.[EmployerKey] = '19'
AND		OPT.[OptOutFlag] = 0
AND		(
			PC.[CoverageEndDate] IS NULL	OR
			PC.[CoverageEndDate] > PROD.[ProductPlanStartDate]
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		

SET @varLogMsg = 'Update EffectiveDate in Demo record - Product 20'


UPDATE	DO
SET		[EffectiveDate] = PC.[CoverageBeginDate]
FROM 	DataOutRPC08FSADemo DO
		INNER JOIN	Persons50 AS P
			ON	P.[mapJobsID] = DO.[mapJobsID]
			AND	P.[PersonsID] = DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC	
			ON 	PC.[EmployersID] 		= 	P.[EmployersID]
			AND	PC.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD			
			ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT			
			ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
			AND	OPT.[ProductsID] 		= 	PC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PC.[OptionsID]
WHERE	P.[mapJobsID] = @intJobsID 
AND		PROD.[EmployerKey] = '20'
AND		OPT.[OptOutFlag] = 0
AND
		(
			Cast([EffectiveDate] as datetime) < PC.[CoverageBeginDate]	OR
			DO.[EffectiveDate] IS NULL
		)
AND		(
			PC.[CoverageEndDate] IS NULL	OR
			PC.[CoverageEndDate] > PROD.[ProductPlanStartDate]
		)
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

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutRPC08FSAAcct', 'SSN', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutRPC08FSADemo', 'SSN', '-', '', 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutRPC08FSAAcct', 'PlanStartDate', 		112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutRPC08FSAAcct', 'PlanEndDate', 			112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutRPC08FSAAcct', 'EmployeeStartDate', 	112, 	0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutRPC08FSADemo', 'TerminationDate', 		112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutRPC08FSADemo', 'EffectiveDate', 		112, 	0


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
											@vcAdditionalClause	= ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') ',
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
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutRPC08FSAAcct',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'AdditionalInformation',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutRPC08FSADemo',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'TerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutRPC08FSAAcct',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'AdditionalInformation',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutRPC08FSADemo',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'TerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112

		
		/*************************************************************************
			Update EmployeeStartDate, Account Status for Opt-Outs on Account Record
		*************************************************************************/
		SET @varLogMsg = 'Update EmployeeStartDate and Account Status for Opt-Out on Account Record'

		UPDATE	DO
		SET		[AccountStatus] = 'I',
				[EmployeeStartDate]	=	PC.[CoverageBeginDate]
		FROM 	DataOutRPC08FSAAcct DO
				INNER JOIN	Persons50 AS P
					ON	P.[mapJobsID] = DO.[mapJobsID]
					AND	P.[PersonsID] = DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC	
					ON 	PC.[EmployersID] 		= 	P.[EmployersID]
					AND	PC.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			
					ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
					AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
					AND PROD.[EmployerKey]		=	DO.[ProductBAFFCode]
				INNER JOIN camOptions AS OPT			
					ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
					AND	OPT.[ProductsID] 		= 	PC.[ProductsID]
					AND OPT.[OptionsID] 		= 	PC.[OptionsID]
					AND	OPT.[OptOutFlag] 		= 	1
		WHERE	P.[mapJobsID] = @intJobsID 
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*************************************************************************
			Update EffectiveDate for Opt-Outs on Demographic record - FSA
		*************************************************************************/
		SET @varLogMsg = 'Update Effective Date Opt-Out on Demographic record - FSA'

		UPDATE	DO
		SET		[EffectiveDate]	=	PC.[CoverageBeginDate]
		FROM 	DataOutRPC08FSADemo DO
				INNER JOIN	Persons50 AS P
					ON	P.[mapJobsID] = DO.[mapJobsID]
					AND	P.[PersonsID] = DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC	
					ON 	PC.[EmployersID] 		= 	P.[EmployersID]
					AND	PC.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			
					ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
					AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
					AND PROD.[EmployerKey]		=	'19'
				INNER JOIN camOptions AS OPT			
					ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
					AND	OPT.[ProductsID] 		= 	PC.[ProductsID]
					AND OPT.[OptionsID] 		= 	PC.[OptionsID]
					AND	OPT.[OptOutFlag] 		= 	1				
		WHERE	P.[mapJobsID] = @intJobsID 
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


		/*************************************************************************
			Update EffectiveDate for Opt-Outs on Demographic record - DCA
		*************************************************************************/
		SET @varLogMsg = 'Update Effective Date Opt-Out on Demographic record - DCA'

		UPDATE	DO
		SET		[EffectiveDate]	=	PC.[CoverageBeginDate]
		FROM 	DataOutRPC08FSADemo DO
				INNER JOIN	Persons50 AS P
					ON	P.[mapJobsID] = DO.[mapJobsID]
					AND	P.[PersonsID] = DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC	
					ON 	PC.[EmployersID] 		= 	P.[EmployersID]
					AND	PC.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			
					ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
					AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
					AND PROD.[EmployerKey]		=	'20'
				INNER JOIN camOptions AS OPT			
					ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
					AND	OPT.[ProductsID] 		= 	PC.[ProductsID]
					AND OPT.[OptionsID] 		= 	PC.[OptionsID]
					AND	OPT.[OptOutFlag] 		= 	1				
		WHERE	P.[mapJobsID] = @intJobsID 
		AND
		(		DO.[EffectiveDate] IS NULL
			OR
				CAST(DO.[EffectiveDate] as datetime) < PC.[CoverageBeginDate]
		)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


		/*************************************************************************
			Update TerminationDate for Terminated EEs
		*************************************************************************/
		SET @varLogMsg = 'Update TerminationDate for Terminated EEs'

		UPDATE	DO
		SET		[TerminationDate]	=	P.[TerminationDate]
		FROM 	DataOutRPC08FSADemo DO
				INNER JOIN	Persons50 AS P
					ON	P.[mapJobsID] = DO.[mapJobsID]
					AND	P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID 
		AND		DO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		UPDATE	DO
		SET		[LastName] 		= 	P.[LastName],
				[FirstName] 	= 	P.[FirstName],
				[MiddleInitial] = 	P.[MiddleName],
				[Phone] 		= 	P.[HomePhone],
				[AddressLine1] 	= 	P.[Address],
				[AddressLine2] 	= 	P.[Address2],
				[City] 			= 	P.[City],
				[State] 		= 	P.[State],
				[Zip] 			= 	P.[Zip],
				[Country] 		= 	P.[Country]
		FROM	DataOutRPC08FSADemo AS DO
				INNER JOIN PersonsCampus AS P	ON 	P.[mapJobsID] 	= 	DO.[mapJobsID]
												AND	P.[MapperID] 	= 	DO.[MapperID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'
		
		
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Do not send term'

		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutRPC08FSADemo',
									@vcColumnName	= 'TerminationDate',
									@intTimeOrDays	= 1
		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
			END
		
		UPDATE	DOA
		SET		[ErrorFlag] = DOD.[ErrorFlag]
		FROM	DataOutRPC08FSAAcct AS DOA
				INNER JOIN DataOutRPC08FSADemo AS DOD	ON	DOD.[mapJobsID]		=	DOA.[mapJobsID]
														AND	DOD.[MapperID]		=	DOA.[MapperID]
														AND	DOD.[ErrorFlag]		IS	NULL
		WHERE	DOA.[mapJobsID] = @intJobsID
		AND		DOA.[ErrorFlag] IS NOT NULL
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutRPC08FSAAcct', 'EmployeeStartDate', 	112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutRPC08FSADemo', 'TerminationDate', 		112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutRPC08FSADemo', 'EffectiveDate', 		112, 	0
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
