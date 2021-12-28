CREATE PROCEDURE [STAGE].[sp_JobLogic_Belcan_C03_MHM_Resources_FSA]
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

Authors	:	Thuy Bui			11/06/2006

History:	Anthony Bowman		10/17/2008
				TD #3130 - - Belcan C03 - EE on feed showing in error
				Modified Do not send term section 

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 26
SET		@intJobsID 			= 964
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Belcan_C03_MHM_Resources_FSA]	@intEmployersID, 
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

	SET 	@intEmployersID		= 26
	SET		@intJobsID 			= 964
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Belcan_C03_MHM_Resources_FSA'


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
--	PayCode
UPDATE	DO
SET		[PayCode] = Pay.[EmployerKey]
FROM	DataOutBelcanC03MHMFSA AS DO
		INNER JOIN Persons50 AS P		ON	P.[mapJobsID]		=	DO.[mapJobsID]
										AND	P.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camPayCycle AS Pay	ON	Pay.[EmployersID]	=	P.[EmployersID]
										AND	Pay.[PayCycleID]	=	P.[PayCycleID]
WHERE	DO.[mapJobsID] = @intJobsID


--	PlanYear
UPDATE	DO
SET		[PlanYear] = CAST(YEAR(PROD.[ProductPlanStartDate]) AS varchar)
FROM	DataOutBelcanC03MHMFSA AS DO
		INNER JOIN Persons50 AS P		ON	P.[mapJobsID]		=	DO.[mapJobsID]
										AND	P.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD	ON	PROD.[EmployersID]	=	P.[EmployersID]
										AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
WHERE	DO.[mapJobsID] = @intJobsID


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

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutBelcanC03MHMFSA', 'EmployeeNumber', 	'-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutBelcanC03MHMFSA', 'SSN', 				'-', '', 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC03MHMFSA', 'DateofBirth', 		101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC03MHMFSA', 'HireDate', 			101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC03MHMFSA', 'EmployeeTermDate', 	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC03MHMFSA', 'BenefitTermDate', 	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC03MHMFSA', 'EligibleDate', 		101, 	0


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
											@vcAdditionalClause	= ' AND ISNULL(A.[ProductBAFFCode], '''')	=	ISNULL(B.[ProductBAFFCode], '''')',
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
									@varTableName			= 'DataOutBelcanC03MHMFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'BenefitTermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBelcanC03MHMFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'BenefitTermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		UPDATE	DO
		SET		[EmployeeNumber] 		= 	P.[SSN],
				[FirstName] 			= 	P.[FirstName],
				[MiddleName] 			= 	P.[MiddleName],
				[LastName] 				= 	P.[LastName],
				[Address1] 				= 	P.[Address],
				[Address2] 				= 	P.[Address2],
				[City] 					= 	P.[City],
				[State] 				= 	P.[State],
				[Zip] 					= 	P.[Zip],
				[Phone] 				= 	P.[HomePhone],
				[SSN] 					= 	P.[SSN],
				[PayCode] 				= 	Pay.[EmployerKey],
				[DateofBirth] 			= 	P.[DateofBirth],
				[HireDate] 				= 	P.[HireDate],
				[EmailAddress] 			= 	P.[Email]	/*	,
				[PlanYear] 				= 	CAST(YEAR(PROD.[ProductPlanStartDate]) AS varchar),
				[PerPayElectionAmount] 	= 	PC.[PayPeriodCostPre],
				[AnnualElectionAmount] 	= 	PC.[Volume],
				[EligibleDate] 			= 	PC.[CoverageBeginDate]	*/
		FROM	DataOutBelcanC03MHMFSA DO
				INNER JOIN Persons50 AS P			ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
													AND	P.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
													AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camPayCycle AS Pay		ON 	Pay.[EmployersID] 	= 	P.[EmployersID]
													AND	Pay.[PayCycleID] 	= 	P.[PayCycleID]
				INNER JOIN camProducts AS PROD		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND	PROD.[ProductsID]	=	PC.[ProductsID]
													AND	PROD.[EmployerKey] 	= 	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'
		
		/**********************************************************************************************
			TD #3130 
				- Belcan C03 - EE on feed showing in error
		**********************************************************************************************/
		
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Do not send term'

		--EXEC sp_br_DoNotSendTerm	@intJobsID,
		--							@vcTableName	= 'DataOutBelcanC03MHMFSA',
		--							@vcColumnName	= 'BenefitTermDate',
		--							@intTimeOrDays	= 1
		
		UPDATE	DO
		SET		[ErrorFlag] = 98
		FROM	DataOutBelcanC03MHMFSA AS DO
				INNER JOIN ArchiveDataOutBelcanC03MHMFSA AS ADO
				ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
				AND	ADO.[MapperID] 		= 	DO.[MapperID]
				AND	ISNULL(ADO.[ProductBAFFCode], '') 		= 	ISNULL(DO.[ProductBAFFCode], '')
				AND	ADO.[BenefitTermDate] IS Not Null
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[BenefitTermDate] IS NOT NULL
		
		

		
		--EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	END
	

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

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutBelcanC03MHMFSA', 'EmployeeNumber', 	'-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutBelcanC03MHMFSA', 'SSN', 				'-', '', 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC03MHMFSA', 'DateofBirth', 		101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC03MHMFSA', 'HireDate', 			101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC03MHMFSA', 'EmployeeTermDate', 	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC03MHMFSA', 'BenefitTermDate', 	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC03MHMFSA', 'EligibleDate', 		101, 	0


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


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