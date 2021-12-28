CREATE PROCEDURE stage.sp_JobLogic_USANA_C06_HSA_Health_Equity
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
Purpose :	This Proc will run Job specific logic for the Proprietary HSA
			data feed from USANA to Health Equity

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		11/30/2006	TD#1891 (BAEDI) and ITG #45938

			Thuy Bui				12/14/2006	TD #1891
			ExternalObjectId: EE PersonsID + the eeCoverageLevelID for BAFF Product 1 Option 4
												
			Richard W Collins		12/27/2006	TD #1891 (BAEDI) and ITG #45938
			Added code to Error invalid Dependent records with Relationship which is numeric
			

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 64
SET		@intJobsID 			= 984
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_USANA_C06_HSA_Health_Equity]	@intEmployersID, 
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

	SET 	@intEmployersID		= 64
	SET		@intJobsID 			= 984
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_USANA_C06_HSA_Health_Equity'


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
SET @varLogMsg = 'ExternalObjectId: EE PersonsID + the eeCoverageLevelID for BAFF Product 1 Option 4'	

UPDATE	DO
SET		[ExternalObjectId]	=	CAST(DO.[PersonsID] AS varchar) + CAST(PC.[eeCoverageLevelsID] AS varchar)
FROM	DataOutUSANAC06HSACoverage AS DO
		INNER JOIN PersonCoverage50 AS PC	
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD	
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'1'
		INNER JOIN camOptions AS OPT	
			ON	OPT.[EmployersID]	=	PROD.[EmployersID]
			AND	OPT.[ProductsID]	=	PROD.[ProductsID]
			AND	OPT.[OptionsID]		=	PC.[OptionsID]
			AND	OPT.[EmployerKey]	=	'4'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



SET @varLogMsg = 'Subscriber Coverage Level for BAFF Product 1 Option 4'	

UPDATE	DO
SET		[CoverageLevelBAFFCode]	=	CAST(PC.[eeCoverageLevelsID] as varchar)
FROM	DataOutUSANAC06HSASubscriber AS DO
		INNER JOIN PersonCoverage50 AS PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'1'
		INNER JOIN camOptions AS OPT	
			ON	OPT.[EmployersID]	=	PROD.[EmployersID]
			AND	OPT.[ProductsID]	=	PROD.[ProductsID]
			AND	OPT.[OptionsID]		=	PC.[OptionsID]
			AND	OPT.[EmployerKey]	=	'4'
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
Error Dependent Coverage records which do not have coverage under 
medical coverage levels
*************************************************************************/


/*************************************************************************
	Medical - Employee Only
*************************************************************************/
SET @varLogMsg = 'Error Dependent Coverage records for Medical - Employee Only'	

UPDATE	DO
SET		ErrorFlag = 101
FROM	DataOutUSANAC06HSASubscriber S
		INNER JOIN DataOutUSANAC06HSADependent DO
				ON 	DO.[mapJobsID] = S.[mapJobsID]
				AND	DO.[PersonsID] = S.[PersonsID]
		INNER JOIN Persons50 P
				ON P.[mapJobsID] = S.[mapJobsID]
				AND	P.[PersonsID] = S.[PersonsID]
		INNER JOIN Dependents50 D
				ON D.[mapJobsID] = S.[mapJobsID]
				AND	D.[PersonsID] = S.[PersonsID]
				AND D.[DependentsID] = Cast(DO.[ExternalObjectId] as int)
WHERE	D.[mapJobsID] = @intJobsID
AND		S.[CoverageLevelBAFFCode] = '1'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Medical - Employee + Spouse
*************************************************************************/
SET @varLogMsg = 'Error Dependent Coverage records for Medical - Employee + Spouse'	

UPDATE	DO
SET		ErrorFlag = 103
FROM	DataOutUSANAC06HSASubscriber S
		INNER JOIN DataOutUSANAC06HSADependent DO
				ON 	DO.[mapJobsID] = S.[mapJobsID]
				AND	DO.[PersonsID] = S.[PersonsID]
		INNER JOIN Persons50 P
				ON P.[mapJobsID] = S.[mapJobsID]
				AND	P.[PersonsID] = S.[PersonsID]
		INNER JOIN Dependents50 D
				ON D.[mapJobsID] = S.[mapJobsID]
				AND	D.[PersonsID] = S.[PersonsID]
				AND D.[DependentsID] = Cast(DO.[ExternalObjectId] as int)
WHERE	D.[mapJobsID] = @intJobsID
AND		S.[CoverageLevelBAFFCode] = '3'
AND		D.[eeDependentRelationID] not in (2,8)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Medical - Employee + Children
*************************************************************************/
SET @varLogMsg = 'Error Dependent Coverage records for Medical - Employee + Children'	

UPDATE	DO
SET		ErrorFlag = 146
FROM	DataOutUSANAC06HSASubscriber S
		INNER JOIN DataOutUSANAC06HSADependent DO
				ON 	DO.[mapJobsID] = S.[mapJobsID]
				AND	DO.[PersonsID] = S.[PersonsID]
		INNER JOIN Persons50 P
				ON P.[mapJobsID] = S.[mapJobsID]
				AND	P.[PersonsID] = S.[PersonsID]
		INNER JOIN Dependents50 D
				ON D.[mapJobsID] = S.[mapJobsID]
				AND	D.[PersonsID] = S.[PersonsID]
				AND D.[DependentsID] = Cast(DO.[ExternalObjectId] as int)
WHERE	D.[mapJobsID] = @intJobsID
AND		S.[CoverageLevelBAFFCode] = '46'
AND		D.[eeDependentRelationID] not in (32, 50, 68)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	
/*************************************************************************
	Medical - Employee + Family
*************************************************************************/
SET @varLogMsg = 'Error Dependent Coverage records for Medical - Employee + Family'	

UPDATE	DO
SET		ErrorFlag = 135
FROM	DataOutUSANAC06HSASubscriber S
		INNER JOIN DataOutUSANAC06HSADependent DO
				ON 	DO.[mapJobsID] = S.[mapJobsID]
				AND	DO.[PersonsID] = S.[PersonsID]
		INNER JOIN Persons50 P
				ON P.[mapJobsID] = S.[mapJobsID]
				AND	P.[PersonsID] = S.[PersonsID]
		INNER JOIN Dependents50 D
				ON D.[mapJobsID] = S.[mapJobsID]
				AND	D.[PersonsID] = S.[PersonsID]
				AND D.[DependentsID] = Cast(DO.[ExternalObjectId] as int)
WHERE	D.[mapJobsID] = @intJobsID
AND		S.[CoverageLevelBAFFCode] = '35'
AND		D.[eeDependentRelationID] not in (2, 8, 28, 32, 50, 68)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	
/*************************************************************************
	Update Coverage Span Record with Deductible amount
*************************************************************************/
SET @varLogMsg = 'Update Coverage Span Record with Deductible amount'	

UPDATE	DO
SET		[Deductible] = CASE WHEN PC.[eeCoverageLevelsID] = 1 THEN '2000' 
							WHEN PC.[eeCoverageLEvelsID] > 1 THEN '4000'
							ELSE NULL
						END
FROM	DataOutUSANAC06HSACoverage DO
		INNER JOIN PersonCoverage50 AS PC	
				ON	PC.[mapJobsID]		=	DO.[mapJobsID]
				AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD	
				ON	PROD.[EmployersID]	=	PC.[EmployersID]
				AND	PROD.[ProductsID]	=	PC.[ProductsID]
				AND	PROD.[EmployerKey]	=	'1'
		INNER JOIN camOptions AS OPT	
				ON	OPT.[EmployersID]	=	PROD.[EmployersID]
				AND	OPT.[ProductsID]	=	PROD.[ProductsID]
				AND	OPT.[OptionsID]		=	PC.[OptionsID]
				AND	OPT.[EmployerKey]	=	'4'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutUSANAC06HSASubscriber', 'ExternalObjectId', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutUSANAC06HSADependent', 'ExternalObjectId', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutUSANAC06HSADependent', 'InsuredExternalObjectId', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutUSANAC06HSACoverage', 'ExternalObjectId', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutUSANAC06HSACoverage', 'InsuredExternalObjectId', '-', '', 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC06HSASubscriber', 'BirthDate',	112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC06HSADependent', 'BirthDate',	112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC06HSADependent', 'CoverageStartDate',	112, 	0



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
											@vcAdditionalClause	= ' AND ISNULL(A.[ExternalObjectId],'''') = ISNULL(B.[ExternalObjectId],'''') ',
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
		
		SET @varLogMsg = 'Track changes - sp_TC_StampTermDate - DataOutUSANAC06HSADependent'	
		
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutUSANAC06HSADependent',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '22',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR								
			

		SET @varLogMsg = 'Track changes - sp_TC_StampTermDate - DataOutUSANAC06HSACoverage'	
		
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutUSANAC06HSACoverage',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '22',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR													
			
		/**********************************************************************************************	
				Set Opt-Out for Product 22 Stop date on coverage record to the CBD - 1 day
		**********************************************************************************************/	
		SET @varLogMsg = 'Track changes - Set Opt-Out for Product 22 Stop date on coverage record to the CBD - 1 day'	

		UPDATE	DO
		SET		EndDate = DateAdd(d,-1,PC.[CoverageBeginDate])
		FROM	DataOutUSANAC06HSACoverage DO
				INNER JOIN PersonCoverage50 AS PC
					ON	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON	PROD.[EmployersID]	=	PC.[EmployersID]
					AND	PROD.[ProductsID]	=	PC.[ProductsID]
					AND	PROD.[EmployerKey]	=	'22'
				INNER JOIN camOptions AS OPT	
					ON	OPT.[EmployersID]	=	PROD.[EmployersID]
					AND	OPT.[ProductsID]	=	PROD.[ProductsID]
					AND	OPT.[OptionsID]		=	PC.[OptionsID]
					AND	OPT.[OptOutFlag]	=	1
		WHERE	DO.[mapJobsID] = @intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR																			
		
		/**********************************************************************************************	
				Set Termination for Product 22 Stop date on coverage record to the CBD - 1 day
		**********************************************************************************************/	
		SET @varLogMsg = 'Track changes - Set Termination for Product 22 Stop date on coverage record to the CBD - 1 day'	

		UPDATE	DO
		SET		EndDate = PC.[CoverageEndDate]
		FROM	DataOutUSANAC06HSACoverage DO
				INNER JOIN PersonCoverage50 AS PC
					ON	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		=	DO.[PersonsID]
					AND PC.[CoverageEndDate] IS NOT NULL
				INNER JOIN camProducts AS PROD
					ON	PROD.[EmployersID]	=	PC.[EmployersID]
					AND	PROD.[ProductsID]	=	PC.[ProductsID]
					AND	PROD.[EmployerKey]	=	'22'
				INNER JOIN camOptions AS OPT	
					ON	OPT.[EmployersID]	=	PROD.[EmployersID]
					AND	OPT.[ProductsID]	=	PROD.[ProductsID]
					AND	OPT.[OptionsID]		=	PC.[OptionsID]
					AND	OPT.[OptOutFlag]	=	0
		WHERE	DO.[mapJobsID] = @intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR																			

		/**********************************************************************************************	
				Set Dependent Coverage End Dates to Match Subscriber Coverage End Dates
		**********************************************************************************************/
		SET @varLogMsg = 'Track changes - Set Dependent Coverage End Dates to Match Subscriber Coverage End Dates'	
		
		UPDATE	D
		SET		CoverageEndDate = E.[CoverageEndDate]
		FROM	DataOutUSANAC06HSADependent D
				INNER JOIN DataOutUSANAC06HSADependent E
					ON 	E.[mapJobsID] = D.[mapJobsID]
					AND	E.[PersonsID] = D.[PersonsID]
					AND E.[IsSubscriber] = 1
					AND D.[IsSubscriber] = 0
		WHERE	D.[mapJobsID] = @intJobsID
	

		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC06HSACoverage', 'StartDate',	112, 	0
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC06HSACoverage', 'EndDate',	112, 	0							
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR								
		
		/**********************************************************************************************	
				Set Coverage End Dates = Coverage Begin date if the CBD > CED
		**********************************************************************************************/
		SET @varLogMsg = 'Track changes - Set Coverage End Dates = Coverage Begin date if the CBD > CED'	
		
		UPDATE	D
		SET		EndDate = StartDate
		FROM	DataOutUSANAC06HSACoverage D
		WHERE	D.[mapJobsID] = @intJobsID
		AND		Cast(D.[StartDate] as datetime) > Cast(D.EndDate as Datetime)

		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC06HSACoverage', 'StartDate',	112, 	0
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC06HSACoverage', 'EndDate',	112, 	0
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR																	
			
		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		
		SET @varLogMsg = 'Track changes - Update Demographic Information from Campus for Records added back'	
		
		UPDATE	DO
		SET		[Name_LastName] 	= 	P.[LastName],
				[Name_FirstName] 	= 	P.[FirstName],
				[Name_MiddleName] 	= 	P.[MiddleName],
				[Name_Suffix]		=	P.[NameSuffix],
				[Gender]			=	P.[eeGenderID],
				[BirthDate]			=	P.[DateOfBirth],
				[Address_Street1]	=	P.[Address],
				[Address_Street2]	=	P.[Address2],
				[Address_City]		=	P.[City],
				[Address_State]		=	P.[State],
				[Address_Zip]		=	P.[Zip],
				[Address_Country]	=	P.[Country]
		FROM	DataOutUSANAC06HSASubscriber DO
				INNER JOIN Persons50 P
					ON 	P.[mapJobsID] = DO.[mapJobsID]
					AND P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR																		
			
		
		
		/**********************************************************************************************	
						Reformat BirthDate
		**********************************************************************************************/
		SET @varLogMsg = 'Track changes - Reformat BirthDate for Records added back'	
		
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC06HSASubscriber', 'BirthDate',	112, 	0
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR																		
		
		
		/**********************************************************************************************	
						Run Conversions for Gender Added back
		**********************************************************************************************/
		SET @varLogMsg = 'Track changes - Conversions for Gender for Records added back'	
		
		EXEC sp_Conversion_ForJobTables	@intEmployersID, @intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR																		
			
		/**********************************************************************************************	
						Send Terms Once -- DataOutUSANAC06HSASubscriber Record
		**********************************************************************************************/
		SET @varLogMsg = 'Track changes - Send Terms Once -- DataOutUSANAC06HSASubscriber Record'	
		
		UPDATE	DO
		SET		ErrorFlag = '1'
		FROM	DataOutUSANAC06HSASubscriber DO
				INNER JOIN ArchiveDataOutUSANAC06HSASubscriber ADO
					ON	DO.[mapJobsID]	=	ADO.[mapJobsID]
					AND	DO.[PersonsID]	=	ADO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ADO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR																		
			
		/**********************************************************************************************	
								Send Terms Once -- DataOutUSANAC06HSADependent Record
		**********************************************************************************************/
		SET @varLogMsg = 'Track changes - Send Terms Once -- DataOutUSANAC06HSADependent Record'	
				
		UPDATE	DOD
		SET		ErrorFlag = '1'
		FROM	DataOutUSANAC06HSADependent DOD
				INNER JOIN DataOutUSANAC06HSASubscriber DOS
					ON	DOS.[mapJobsID]	=	DOD.[mapJobsID]
					AND	DOS.[PersonsID]	=	DOD.[PersonsID]
		WHERE	DOS.[mapJobsID] = @intJobsID
		AND		DOS.[ErrorFlag] = '1'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR																		
		
		/**********************************************************************************************	
								Send Terms Once -- DataOutUSANAC06HSACoverage Record
		**********************************************************************************************/
		SET @varLogMsg = 'Track changes - Send Terms Once -- DataOutUSANAC06HSACoverage Record'	
				
		UPDATE	DOC
		SET		ErrorFlag = '1'
		FROM	DataOutUSANAC06HSACoverage DOC
				INNER JOIN DataOutUSANAC06HSASubscriber DOS
					ON	DOS.[mapJobsID]	=	DOC.[mapJobsID]
					AND	DOS.[PersonsID]	=	DOC.[PersonsID]
		WHERE	DOS.[mapJobsID] = @intJobsID
		AND		DOS.[ErrorFlag] = '1'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR																		
		
			
			
			
		/*
		SET @varLogMsg = 'Do not send term'

		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		*/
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
	Error out any dependents without a Subscriber record.
*************************************************************************/
SET @varLogMsg = 'Error out any dependents without a Subscriber record. Error = 1'	

UPDATE 	D
SET		[ErrorFlag] = '1'
FROM 	DataOutUSANAC06HSADependent D
WHERE	[mapJobsID]= @intJobsID
AND		D.[SubscriberMapperID] NOT IN
		(
			SELECT 	Distinct SubscriberMapperID
			FROM 	DataOutUSANAC06HSASubscriber S
			WHERE	S.[mapJobsID] = @intJobsID
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Error out any dependents with a numeric relationship 
*************************************************************************/
SET @varLogMsg = 'Error out any dependents with a numeric relationship . Error = 2'	

UPDATE 	D
SET		[ErrorFlag] = '2'
FROM 	DataOutUSANAC06HSADependent D
WHERE	[mapJobsID]= @intJobsID
AND		IsNumeric(D.[RelationShip]) = 1
AND		[ErrorFlag] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/
SET @varLogMsg = 'Delete Employer Header Record'	


DELETE	DO
FROM	DataOutUSANAC06HSAEmployer DO
WHERE	DO.[mapJobsID] = @intJobsID


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'Delete Plan Header Record'	

DELETE	DO
FROM	DataOutUSANAC06HSAPlan DO
WHERE	DO.[mapJobsID] = @intJobsID


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'Insert Employer Header Record'	

INSERT INTO DataOutUSANAC06HSAEmployer
(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordType],
	[Delete],
	[ExternalObjectId],
	[Name],
	[BusinessAddress_Street1],
	[BusinessAddress_Street2],
	[BusinessAddress_City],
	[BusinessAddress_State],
	[BusinessAddress_Zip],
	[BusinessAddress_Country],
	[TaxId],
	[Phone]
)
SELECT
	@intEmployersID,
	@intJobsID,
	@intLogLoadID,
	'E',						--RecordType
	'*',						--Delete
	'64',						--ExternalObjectId
	'USANA',					--Name
	'3838 W. Parkway Blvd.', 	--BusinessAddress_Street1
	'',							--BusinessAddress_Street2
	'Salt Lake City',			--BusinessAddress_City
	'UT',						--BusinessAddress_State
	'84120',					--BusinessAddress_Zip
	'USA',						--BusinessAddress_Country
	'870500306',				--TaxId
	'(801) 954-7759'			--Phone
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	
SET @varLogMsg = 'Insert Plan Header Record'	

INSERT INTO DataOutUSANAC06HSAPlan
(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordType],
	[Delete],
	[ExternalObjectId],
	[EmployerExternalObjectId],
	[PlanId],
	[PlanName],
	[RenewalDate]
)
SELECT
	@intEmployersID,
	@intJobsID,
	@intLogLoadID,
	'P',										--RecordType
	'*',										--Delete
	Cast(P.ProductsID as varchar),				--ExternalObjectId
	'64',										--EmployerExternalObjectId
	Cast(P.ProductsID as varchar),				--PlanId
	'Health Savings Account',					--PlanName
	Convert(varchar,DateAdd(yy,1,P.ProductPlanStartDate),112)	--RenewalDate
FROM	camProducts P
WHERE	P.[EmployerKey] = '22'


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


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
