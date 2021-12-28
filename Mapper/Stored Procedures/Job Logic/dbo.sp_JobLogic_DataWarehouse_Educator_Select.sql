CREATE PROCEDURE [Stage].[sp_JobLogic_DataWarehouse_Educator_Select]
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
			feed from Campus to the DataWarehouse for the Educator Select Product

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		01/26/2007		TD #2106 (BAEDI) and ITG #46912

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 98
SET		@intJobsID 			= 1009
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 1


EXEC 	[dbo].[sp_JobLogic_DataWarehouse_Educator_Select]	@intEmployersID, 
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

	SET 	@intEmployersID		= 98
	SET		@intJobsID 			= 1009
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 1
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_DataWarehouse_Educator_Select'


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

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutEducatorSelectToDW', 'Salary', '.', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutEducatorSelectToDW', 'BenefitSelectionAmount', '.', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutEducatorSelectToDW', 'Modal Premium', '.', '', 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEducatorSelectToDW', 'DOB',994, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEducatorSelectToDW', 'SalaryBeginDate',994, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEducatorSelectToDW', 'EffectiveDate',994, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEducatorSelectToDW', 'TermDate',994, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEducatorSelectToDW', 'ReinstatementDate',994, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEducatorSelectToDW', 'BenefitEffectiveDate',994, 	0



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
											@intAddBackTerm		= 1,
											@intAddBackChange	= 1



											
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
		
		SET @varLogMsg = 'TC - sp_TC_StampTermDate - BenefitTermDate, Product 95'
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutEducatorSelectToDW',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'BenefitTermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '95',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 994
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
		/**********************************************************************************************	
				Effective Date Logic - For non-new records ONLY - replace the Coverage Begin date
				with the Coverage Begin date archived.
		**********************************************************************************************/

		SET @varLogMsg = 'TC - Effective Date Logic - Use archived Effective date for all non-new records'
		
		UPDATE	DO
		SET		[EffectiveDate] = ADO.[EffectiveDate]
		FROM	DataOutEducatorSelectToDW DO
				INNER JOIN ArchiveDataOutEducatorSelectToDW ADO
						ON 		ADO.[mapJobsID]	=	DO.[mapJobsID]
						AND		ADO.[PersonsID]	=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag],'') NOT IN ('N','TC')
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
		/**********************************************************************************************	
				Effective Date Logic - For New records ONLY - Use Coverage Begin date
		**********************************************************************************************/

		SET @varLogMsg = 'TC - Effective Date Logic - Use Coverage Begin Date for all new records'
		
		UPDATE	DO
		SET		[EffectiveDate] = PC.[CoverageBeginDate]
		FROM	DataOutEducatorSelectToDW DO
				INNER JOIN Persons50 P
							ON 		P.[mapJobsID]			=	DO.[mapJobsID]
							AND		P.[PersonsID]			=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 	AS PC
							ON 		PC.[EmployersID]		=	P.[EmployersID]
							AND		PC.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN camProducts 			AS PROD
							ON 		PROD.[EmployersID]		=	PC.[EmployersID]
							AND		PROD.[ProductsID] 		= 	PC.[ProductsID]
							AND		PROD.[EmployerKey]		=	'95'
				INNER JOIN camOptions 			AS OPT
							ON 		OPT.[EmployersID]		=	PC.[EmployersID]
							AND		OPT.[ProductsID] 		= 	PC.[ProductsID]
							AND 	OPT.[OptionsID] 		= 	PC.[OptionsID]
							AND		OPT.[EmployerKey]		=	'2'
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag],'') = 'N'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
		/**********************************************************************************************	
				Effective Date Logic - For New records ONLY - Use Coverage Begin date
		**********************************************************************************************/

		SET @varLogMsg = 'TC - Effective Date Logic - Use Coverage Begin Date for all new records'
		
		UPDATE	DO
		SET		[EffectiveDate] = PC.[CoverageBeginDate]
		FROM	DataOutEducatorSelectToDW DO
				INNER JOIN Persons50 P
							ON 		P.[mapJobsID]			=	DO.[mapJobsID]
							AND		P.[PersonsID]			=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 	AS PC
							ON 		PC.[EmployersID]		=	P.[EmployersID]
							AND		PC.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN camProducts 			AS PROD
							ON 		PROD.[EmployersID]		=	PC.[EmployersID]
							AND		PROD.[ProductsID] 		= 	PC.[ProductsID]
							AND		PROD.[EmployerKey]		=	'95'
				INNER JOIN camOptions 			AS OPT
							ON 		OPT.[EmployersID]		=	PC.[EmployersID]
							AND		OPT.[ProductsID] 		= 	PC.[ProductsID]
							AND 	OPT.[OptionsID] 		= 	PC.[OptionsID]
							AND		OPT.[EmployerKey]		=	'2'
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag],'') = 'N'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
						
						
		/**********************************************************************************************	
				Changed Elimination Period Logic 
		**********************************************************************************************/

		SET @varLogMsg = 'TC - Changed Elimination Period Logic '
		
		UPDATE	DO
		SET		[BenefitTermDate] 	= 	PC.[CoverageEndDate],
				[CoverageStatusCode] 		= 	'T'
		FROM	DataOutEducatorSelectToDW DO
				INNER JOIN Persons50 P
						ON 		P.[mapJobsID]	=	DO.[mapJobsID]
						AND		P.[PersonsID]	=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 	AS PC
							ON 	PC.[EmployersID]			=	P.[EmployersID]
							AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts 			AS PROD
							ON 	PROD.[EmployersID]			=	PC.[EmployersID]
							AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
							AND	PROD.[EmployerKey]			=	'95'
				INNER JOIN camOptions 			AS OPT
							ON 	OPT.[EmployersID]			=	PC.[EmployersID]
							AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
							AND OPT.[OptionsID] 			= 	PC.[OptionsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'TC'
		AND		PC.[CoverageEndDate] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
		/**********************************************************************************************	
				Coverage Status Code - Set to T for Terminated
				Status Code - Set to T for Terminated
		**********************************************************************************************/

		SET @varLogMsg = 'TC - Status Code - Set to T for Terminated for any non-active'
		
		UPDATE	DO
		SET		[StatusCode] = 'T'
		FROM	DataOutEducatorSelectToDW DO
				INNER JOIN Persons50 P
						ON 		P.[mapJobsID]	=	DO.[mapJobsID]
						AND		P.[PersonsID]	=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		P.[eePersonStatusID] != 14
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		
		/**********************************************************************************************	
				Coverage Status Code - Set to T for Terminated due to change in BenefitID
				in the TC record
		**********************************************************************************************/

		SET @varLogMsg = 'TC - Status Code - Set to T for Terminated for any non-active'
/*
		UPDATE	DO
		SET		[StatusCode] = 'T'
		FROM	DataOutEducatorSelectToDW DO
				INNER JOIN DataOutEducatorSelectToDW DO2
						ON 		DO2.[mapJobsID]	=	DO.[mapJobsID]
						AND		DO2.[PersonsID]	=	DO.[PersonsID]
				INNER JOIN ArchiveDataOutEducatorSelectToDW ADO
						ON		ADO.[mapJobsID]	=	DO.[mapJobsID]
						AND		ADO.[PersonsID]	=	DO.[PersonsID]
						AND		ISNULL(DO.[ActionFlag],'') != 'TC'
						AND		ADO.[BenefitID]	!= 	DO.[BenefitID]
				INNER JOIN Persons50 P
						ON 		P.[mapJobsID]	=	DO.[mapJobsID]
						AND		P.[PersonsID]	=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO2.[ActionFlag] = 'TC'
		AND		DO.[ActionFlag] = 'C'
		*/

		UPDATE	DO
		SET		[CoverageStatusCode] = 'T'
		FROM	DataOutEducatorSelectToDW DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'TC'		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
		
		/**********************************************************************************************	
				CoverageStatusCode - Opt Out
		**********************************************************************************************/

		SET @varLogMsg = 'TC - CoverageStatusCode - Opt Out Logic'
		
		UPDATE	DO
		SET		[CoverageStatusCode] = 'D'
		FROM	DataOutEducatorSelectToDW DO
				INNER JOIN Persons50 P
						ON 		P.[mapJobsID]	=	DO.[mapJobsID]
						AND		P.[PersonsID]	=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 	AS PC
							ON 	PC.[EmployersID]			=	P.[EmployersID]
							AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts 			AS PROD
							ON 	PROD.[EmployersID]			=	PC.[EmployersID]
							AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
							AND	PROD.[EmployerKey]			=	'95'
				INNER JOIN camOptions 			AS OPT
							ON 	OPT.[EmployersID]			=	PC.[EmployersID]
							AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
							AND OPT.[OptionsID] 			= 	PC.[OptionsID]
							AND OPT.[EmployerKey]			=	'99'
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

		/**********************************************************************************************	
				CoverageStatusCode - Terminated
		**********************************************************************************************/

		SET @varLogMsg = 'TC - CoverageStatusCode - Opt Out Logic'
		
		UPDATE	DO
		SET		[CoverageStatusCode] = 'T'
		FROM	DataOutEducatorSelectToDW DO
				INNER JOIN Persons50 P
						ON 		P.[mapJobsID]	=	DO.[mapJobsID]
						AND		P.[PersonsID]	=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 	AS PC
							ON 	PC.[EmployersID]			=	P.[EmployersID]
							AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts 			AS PROD
							ON 	PROD.[EmployersID]			=	PC.[EmployersID]
							AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
							AND	PROD.[EmployerKey]			=	'95'
				INNER JOIN camOptions 			AS OPT
							ON 	OPT.[EmployersID]			=	PC.[EmployersID]
							AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
							AND OPT.[OptionsID] 			= 	PC.[OptionsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[BenefitTermDate] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


		/**********************************************************************************************	
				Benefit ID changed - Update Benefit Effective Date to DataChangeDate of PersonLevelCoverage
		**********************************************************************************************/

		SET @varLogMsg = 'TC - Benefit ID changed - Update Benefit Effective Date to DataChangeDate of PersonLevelCoverage'
		
		UPDATE	DO
		SET		[BenefitEffectiveDate] = PLC.[DataChangeDate]
		FROM	DataOutEducatorSelectToDW DO
				INNER JOIN ArchiveDataOutEducatorSelectToDW ADO
							ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
							AND	ADO.[PersonsID]				=	DO.[PersonsID]
							AND	ADO.[BenefitID]				!=	DO.[BenefitID]
				INNER JOIN Persons50 P
							ON 	P.[mapJobsID]				=	DO.[mapJobsID]
							AND	P.[PersonsID]				=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 	AS PC
							ON 	PC.[EmployersID]			=	P.[EmployersID]
							AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts 			AS PROD
							ON 	PROD.[EmployersID]			=	PC.[EmployersID]
							AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
							AND	PROD.[EmployerKey]			=	'95'
				INNER JOIN camOptions 			AS OPT
							ON 	OPT.[EmployersID]			=	PC.[EmployersID]
							AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
							AND OPT.[OptionsID] 			= 	PC.[OptionsID]
				INNER JOIN	PersonsLevelCoverage50	AS PLC
							ON	PLC.[mapJobsID]				=	PC.[mapJobsID]
							AND	PLC.[PersonsCoverageID]		=	PC.[PersonsCoverageID]
							AND	PLC.[LevelFlag]				=	2
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'
		AND		DO.[CoverageStatusCode] = 'A'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
		/**********************************************************************************************	
				Benefit ID changed and Status Code = A - Update Benefit Term Date to BenefitEffectiveDate - 1 day
		**********************************************************************************************/

		SET @varLogMsg = 'TC - Benefit ID changed and Status Code = A - Update Benefit Term Date to BenefitEffectiveDate - 1 day'
		
		UPDATE	DO
		SET		[BenefitTermDate] = DateAdd(d,-1,Cast(DO.[BenefitEffectiveDate] as datetime))
		FROM	DataOutEducatorSelectToDW DO
				INNER JOIN ArchiveDataOutEducatorSelectToDW ADO
							ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
							AND	ADO.[PersonsID]				=	DO.[PersonsID]
							AND	ADO.[BenefitID]				!=	DO.[BenefitID]
				INNER JOIN Persons50 P
							ON 	P.[mapJobsID]				=	DO.[mapJobsID]
							AND	P.[PersonsID]				=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 	AS PC
							ON 	PC.[EmployersID]			=	P.[EmployersID]
							AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts 			AS PROD
							ON 	PROD.[EmployersID]			=	PC.[EmployersID]
							AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
							AND	PROD.[EmployerKey]			=	'95'
				INNER JOIN camOptions 			AS OPT
							ON 	OPT.[EmployersID]			=	PC.[EmployersID]
							AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
							AND OPT.[OptionsID] 			= 	PC.[OptionsID]
				INNER JOIN	PersonsLevelCoverage50	AS PLC
							ON	PLC.[mapJobsID]				=	PC.[mapJobsID]
							AND	PLC.[PersonsCoverageID]		=	PC.[PersonsCoverageID]
							AND	PLC.[LevelFlag]				=	2
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'
		AND		DO.[CoverageStatusCode] = 'A'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		

		/**********************************************************************************************	
				Benefit ID unchanged and Status Code = A - Clear Benefit Term Date
		**********************************************************************************************/

		SET @varLogMsg = 'TC - Benefit ID unchanged and Status Code = A - Clear Benefit Term Date'
		
		UPDATE	DO
		SET		[BenefitTermDate] = NULL
		FROM	DataOutEducatorSelectToDW DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[CoverageStatusCode] = 'A'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
					
		/**********************************************************************************************	
				Coverage Status Code = D - Set Benefit Term Date = Coverage End Date
		**********************************************************************************************/

		SET @varLogMsg = 'TC - Status Code = D - Set Benefit Term Date = Coverage End Date'
		
		UPDATE	DO
		SET		[BenefitTermDate] = PC.[CoverageEndDate]
		FROM	DataOutEducatorSelectToDW DO
				INNER JOIN Persons50 P
							ON 	P.[mapJobsID]				=	DO.[mapJobsID]
							AND	P.[PersonsID]				=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 	AS PC
							ON 	PC.[EmployersID]			=	P.[EmployersID]
							AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts 			AS PROD
							ON 	PROD.[EmployersID]			=	PC.[EmployersID]
							AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
							AND	PROD.[EmployerKey]			=	'95'
				INNER JOIN camOptions 			AS OPT
							ON 	OPT.[EmployersID]			=	PC.[EmployersID]
							AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
							AND OPT.[OptionsID] 			= 	PC.[OptionsID]
				INNER JOIN	PersonsLevelCoverage50	AS PLC
							ON	PLC.[mapJobsID]				=	PC.[mapJobsID]
							AND	PLC.[PersonsCoverageID]		=	PC.[PersonsCoverageID]
							AND	PLC.[LevelFlag]				=	2
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[CoverageStatusCode] = 'D'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
		/**********************************************************************************************	
				Coverage Status Code = T - Set Benefit Term Date = Coverage End Date
		**********************************************************************************************/

		SET @varLogMsg = 'TC - Status Code = D - Set Benefit Term Date = Coverage End Date'
		
		UPDATE	DO
		SET		[BenefitTermDate] = DateAdd(d,-1,PC.[DataChangeDate])
		FROM	DataOutEducatorSelectToDW DO
				INNER JOIN Persons50 P
							ON 	P.[mapJobsID]				=	DO.[mapJobsID]
							AND	P.[PersonsID]				=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 	AS PC
							ON 	PC.[EmployersID]			=	P.[EmployersID]
							AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts 			AS PROD
							ON 	PROD.[EmployersID]			=	PC.[EmployersID]
							AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
							AND	PROD.[EmployerKey]			=	'95'
				INNER JOIN camOptions 			AS OPT
							ON 	OPT.[EmployersID]			=	PC.[EmployersID]
							AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
							AND OPT.[OptionsID] 			= 	PC.[OptionsID]
				INNER JOIN	PersonsLevelCoverage50	AS PLC
							ON	PLC.[mapJobsID]				=	PC.[mapJobsID]
							AND	PLC.[PersonsCoverageID]		=	PC.[PersonsCoverageID]
							AND	PLC.[LevelFlag]				=	2
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[CoverageStatusCode] = 'T'
		AND		P.[eePersonStatusID] = 14
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
												
		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		SET @varLogMsg = 'TC - Update Demographic Information from Campus for Records added back'
	
		UPDATE	DO
		SET		[EEFirstName]		=	P.[FirstName],
				[EEMiddleName]		=	P.[MiddleName],
				[EELastName]		=	P.[LastName],
				[Suffix]			=	P.[NameSuffix],
				[Gender]			=	CASE 
											WHEN P.[eeGenderID] = 0 THEN 'U'
											WHEN P.[eeGenderID] = 1 THEN 'M'
											WHEN P.[eeGenderID] = 2 THEN 'F'
										END,
				[DOB]				=	P.[DateOfBirth],
				[TermDate]			=	P.[TerminationDate],
				[ReinstatementDate]	=	P.[HireDate]
		FROM	DataOutEducatorSelectToDW DO
				INNER JOIN Persons50 P
					ON P.[mapJobsID] = DO.[mapJobsID]
					AND P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
		
		/**********************************************************************************************	
				Format Dates from Add Back
		**********************************************************************************************/
		SET @varLogMsg = 'TC - Format Dates from Archive Add back'
	
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEducatorSelectToDW', 'DOB',994, 	0
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEducatorSelectToDW', 'TermDate',994, 	0
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEducatorSelectToDW', 'ReinstatementDate',994, 	0
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEducatorSelectToDW', 'EffectiveDate',994, 	0
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEducatorSelectToDW', 'BenefitTermDate',994, 	0
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEducatorSelectToDW', 'BenefitEffectiveDate',994, 	0
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
	
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
			
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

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
DECLARE @varFileDate as varchar(25)
DECLARE @intTotalRecords as int
DECLARE @intActiveRecords as int
DECLARE @intTerminatedRecords as int

SET @varLogMsg = 'Header - Remove old header information'

DELETE
FROM	DataOutEducatorSelectToDWHeader
WHERE	mapJobsID = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


-- Save File Date to Variable
SELECT	@varFileDate = Convert(varchar,getdate(),101)


-- Save Total Records to Variable
SELECT	@intTotalRecords = Count(*)
FROM	DataOutEducatorSelectToDW
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL

-- Save Active Records to Variable
SELECT	@intActiveRecords = Count(*)
FROM	DataOutEducatorSelectToDW
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[CoverageStatusCode] = 'A'

-- Save Termed Records to Variable
SELECT	@intTerminatedRecords = Count(*)
FROM	DataOutEducatorSelectToDW
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[CoverageStatusCode] = 'T'

SET @varLogMsg = 'Header - Insert new header'

INSERT INTO DataOutEducatorSelectToDWHeader
(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	FileDate,
	TotalRecords,
	ActiveRecords,
	TerminatedRecords,
	ProcessOrder,
	IncludeInFile,
	ArchiveData,
	ErrorFlag,
	ActionFlag
	
)
SELECT
	@intEmployersID,
	@intJobsID,
	@intLogLoadID,
	@varFileDate,
	@intTotalRecords,
	@intActiveRecords,
	@intTerminatedRecords,
	1,
	1,
	1,
	NULL,
	'N'
	
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/*************************************************************************
	Header / Trailer Date Formatting
*************************************************************************/	
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEducatorSelectToDWHeader', 'FileDate',994, 0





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
