CREATE PROCEDURE stage.sp_JobLogic_ICW_C13_COBRA_Conexis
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
Purpose :	This Proc will run Job specific logic for the COBRA data feed 
			from ICW to Conexis COBRA

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		08/02/2007	TD #2424 (BAEDI) and ITG #60402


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
SET		@intJobsID 			= 1080
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_ICW_C13_COBRA_Conexis] 		@intEmployersID, 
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
	SET		@intJobsID 			= 1080
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_ICW_C13_COBRA_Conexis'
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
	Update Dependent Addresses to Dependent record when SameAddressAsPerson != 1
*************************************************************************/

SET @varLogMsg = 'COBRA - Update Dependent Addresses to Dependent record when SameAddressAsPerson != 1'

UPDATE	DO
SET		[ADDRESS_1] = 	D.[Address],
		[ADDRESS_2] = 	D.[Address2],
		[CITY]		=	D.[City],
		[STATE]		=	D.[State],
		[ZIP]		=	D.[Zip],
		[COUNTRY]	=	D.[Country]
FROM	DataOutICWC13ConexisCOBRA DO
		INNER JOIN	Dependents50 D
			ON 	D.[mapJobsID] = DO.[mapJobsID]
			AND	D.[DependentsID] = DO.[DependentsID]
WHERE	DO.[mapJobsID] = @intjobsID
AND		DO.[IsSubscriber] = 0
AND		ISNULL(D.[SameAddressAsPerson],0) != 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Update Dependent Addresses to Dependent record when SameAddressAsPerson != 1
*************************************************************************/

SET @varLogMsg = 'COBRA - Update Dependent Addresses to Dependent record when SameAddressAsPerson != 1'

UPDATE	DO
SET		[ADDRESS_1] = 	D.[Address],
		[ADDRESS_2] = 	D.[Address2],
		[CITY]		=	D.[City],
		[STATE]		=	D.[State],
		[ZIP]		=	D.[Zip],
		[COUNTRY]	=	D.[Country]
FROM	DataOutICWC13ConexisCOBRANewHire DO
		INNER JOIN	Dependents50 D
			ON 	D.[mapJobsID] = DO.[mapJobsID]
			AND	D.[DependentsID] = DO.[DependentsID]
WHERE	DO.[mapJobsID] = @intjobsID
AND		DO.[IsSubscriber] = 0
AND		ISNULL(D.[SameAddressAsPerson],0) != 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Medical Coverage only - Subscriber
*************************************************************************/
SET @varLogMsg = 'Update Plan 1 with Medical Coverage only for Subscriber'
		
UPDATE	DO
SET		[PLAN_NAME1]			=	OPT.[EmployerKey],
		[PLAN_COV_CODE1]		=	ISNULL(PDCC.[eeCoverageLevelsID],0),	
		[PLAN_COV_START1]		=	PC.[CoverageBeginDate],
		[PLAN_COV_END1]			=	PDCC.[CoverageEndDate],
		[COVERAGE_BEGIN_DATE]	=	PC.[CoverageBeginDate],
		[LAST_PRECOBRA_COVERED]	=	PDCC.[CoverageEndDate],
		[ProductBAFFCode1] 		= 	PROD.[EmployerKey],
		[OptionBAFFCode1] 		= 	OPT.[EmployerKey],
		[TableRecordIDMed] 		= 	PDCC.[TableRecordID]
FROM	DataOutICWC13ConexisCOBRA DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		IS NULL
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'1'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[OptOutFlag]		=	0
		INNER JOIN carICWConexisOptions c
			ON	c.[OptionBAFFCode]		=	OPT.[EmployerKey]
			AND c.[MedicalOption]		=	1
			AND c.[VisionOption]		=	0
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[IsSubscriber] = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Medical & Vision Coverage - Subscriber
*************************************************************************/
SET @varLogMsg = 'Update Plan 1 with Medical & Vision Coverage for Subscriber'
		
UPDATE	DO
SET		[PLAN_NAME1]			=	OPT.[EmployerKey],
		[PLAN_COV_CODE1]		=	ISNULL(PDCC.[eeCoverageLevelsID],0),	
		[PLAN_COV_START1]		=	PC.[CoverageBeginDate],
		[PLAN_COV_END1]			=	PDCC.[CoverageEndDate],
		[COVERAGE_BEGIN_DATE]	=	CASE 
										WHEN [COVERAGE_BEGIN_DATE] IS NULL 
											THEN PC.[CoverageBeginDate] 
										ELSE 
											CASE 
												WHEN CAST([COVERAGE_BEGIN_DATE] as datetime) > PC.[CoverageBeginDate] 
													THEN PC.[CoverageBeginDate] 
												ELSE
													DO.[COVERAGE_BEGIN_DATE]
											END
									END,
		[LAST_PRECOBRA_COVERED]	=	CASE 
										WHEN [LAST_PRECOBRA_COVERED] IS NULL 
											THEN PDCC.[CoverageEndDate]
										ELSE 
											CASE 
												WHEN CAST([LAST_PRECOBRA_COVERED] as datetime) > PDCC.[CoverageEndDate]
													THEN PDCC.[CoverageEndDate]
												ELSE
													DO.[LAST_PRECOBRA_COVERED]
											END
									END,									
		[ProductBAFFCode1] 		= 	PROD.[EmployerKey],
		[OptionBAFFCode1] 		= 	OPT.[EmployerKey],
		[TableRecordIDMed] 		= 	PDCC.[TableRecordID],
		[PLAN_NAME2]			=	OPT.[EmployerKey],
		[PLAN_COV_CODE2]		=	ISNULL(PDCC.[eeCoverageLevelsID],0),	
		[PLAN_COV_START2]		=	PC.[CoverageBeginDate],
		[PLAN_COV_END2]			=	PDCC.[CoverageEndDate],
		[ProductBAFFCode3] 		= 	'3',
		[OptionBAFFCode3] 		= 	OPT.[EmployerKey]
FROM	DataOutICWC13ConexisCOBRA DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		IS NULL
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'1'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[OptOutFlag]		=	0
		INNER JOIN carICWConexisOptions c
			ON	c.[OptionBAFFCode]		=	OPT.[EmployerKey]
			AND c.[MedicalOption]		=	1
			AND c.[VisionOption]		=	1
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[IsSubscriber] = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Vision Coverage only - Subscriber
*************************************************************************/
SET @varLogMsg = 'Update Plan 1 with Vision Coverage only for Subscriber'
		
UPDATE	DO
SET		[PLAN_NAME2]			=	OPT.[EmployerKey],
		[PLAN_COV_CODE2]		=	ISNULL(PDCC.[eeCoverageLevelsID],0),	
		[PLAN_COV_START2]		=	PC.[CoverageBeginDate],
		[PLAN_COV_END2]			=	PDCC.[CoverageEndDate],
		[COVERAGE_BEGIN_DATE]	=	CASE 
										WHEN [COVERAGE_BEGIN_DATE] IS NULL 
											THEN PC.[CoverageBeginDate] 
										ELSE 
											CASE 
												WHEN CAST([COVERAGE_BEGIN_DATE] as datetime) > PC.[CoverageBeginDate] 
													THEN PC.[CoverageBeginDate] 
												ELSE
													DO.[COVERAGE_BEGIN_DATE]
											END
									END,
		[LAST_PRECOBRA_COVERED]	=	CASE 
										WHEN [LAST_PRECOBRA_COVERED] IS NULL 
											THEN PDCC.[CoverageEndDate]
										ELSE 
											CASE 
												WHEN CAST([LAST_PRECOBRA_COVERED] as datetime) > PDCC.[CoverageEndDate]
													THEN PDCC.[CoverageEndDate]
												ELSE
													DO.[LAST_PRECOBRA_COVERED]
											END
									END,									
		[ProductBAFFCode3] 		= 	'3',
		[OptionBAFFCode3] 		= 	OPT.[EmployerKey],
		[TableRecordIDVis] 		= 	PDCC.[TableRecordID]
FROM	DataOutICWC13ConexisCOBRA DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		IS NULL
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'1'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[OptOutFlag]		=	0
		INNER JOIN carICWConexisOptions c
			ON	c.[OptionBAFFCode]		=	OPT.[EmployerKey]
			AND c.[MedicalOption]		=	0
			AND c.[VisionOption]		=	1
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Dental Coverage - Subscriber
*************************************************************************/
SET @varLogMsg = 'Update Plan3 with Dental Coverage for Subscriber'
		
UPDATE	DO
SET		[PLAN_NAME3]			=	OPT.[EmployerKey],
		[PLAN_COV_CODE3]		=	ISNULL(PDCC.[eeCoverageLevelsID],0),	
		[PLAN_COV_START3]		=	PC.[CoverageBeginDate],
		[PLAN_COV_END3]			=	PDCC.[CoverageEndDate],
		[COVERAGE_BEGIN_DATE]	=	CASE 
										WHEN [COVERAGE_BEGIN_DATE] IS NULL 
											THEN PC.[CoverageBeginDate] 
										ELSE 
											CASE 
												WHEN CAST([COVERAGE_BEGIN_DATE] as datetime) > PC.[CoverageBeginDate] 
													THEN PC.[CoverageBeginDate] 
												ELSE
													DO.[COVERAGE_BEGIN_DATE]
											END
									END,
		[LAST_PRECOBRA_COVERED]	=	CASE 
										WHEN [LAST_PRECOBRA_COVERED] IS NULL 
											THEN PDCC.[CoverageEndDate]
										ELSE 
											CASE 
												WHEN CAST([LAST_PRECOBRA_COVERED] as datetime) > PDCC.[CoverageEndDate]
													THEN PDCC.[CoverageEndDate]
												ELSE
													DO.[LAST_PRECOBRA_COVERED]
											END
									END,									
		[ProductBAFFCode2] 		= 	PROD.[EmployerKey],
		[OptionBAFFCode2] 		= 	OPT.[EmployerKey],
		[TableRecordIDDent] 	= 	PDCC.[TableRecordID]
FROM	DataOutICWC13ConexisCOBRA DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		IS NULL
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'2'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[IsSubscriber] = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	FSA Coverage - Subscriber
*************************************************************************/
SET @varLogMsg = 'Update Plan4 with FSA Coverage for Subscriber'
		
UPDATE	DO
SET		[PLAN_NAME4]			=	OPT.[EmployerKey],
		[PLAN_COV_CODE4]		=	ISNULL(PDCC.[eeCoverageLevelsID],0),	
		[PLAN_COV_START4]		=	PC.[CoverageBeginDate],
		[PLAN_COV_END4]			=	PDCC.[CoverageEndDate],
		[PLAN_RATE4]			=	PC.[MonthlyCostPre],
		[ENROLLMENT_DATE]		=	PC.[CoverageBeginDate],
		[COVERAGE_BEGIN_DATE]	=	CASE 
										WHEN [COVERAGE_BEGIN_DATE] IS NULL 
											THEN PC.[CoverageBeginDate] 
										ELSE 
											CASE 
												WHEN CAST([COVERAGE_BEGIN_DATE] as datetime) > PC.[CoverageBeginDate] 
													THEN PC.[CoverageBeginDate] 
												ELSE
													DO.[COVERAGE_BEGIN_DATE]
											END
									END,		
		[LAST_PRECOBRA_COVERED]	=	CASE 
										WHEN [LAST_PRECOBRA_COVERED] IS NULL 
											THEN PDCC.[CoverageEndDate]
										ELSE 
											CASE 
												WHEN CAST([LAST_PRECOBRA_COVERED] as datetime) > PDCC.[CoverageEndDate]
													THEN PDCC.[CoverageEndDate]
												ELSE
													DO.[LAST_PRECOBRA_COVERED]
											END
									END,									
		[ProductBAFFCode19] 	= 	PROD.[EmployerKey],
		[OptionBAFFCode19] 		= 	OPT.[EmployerKey],
		[TableRecordIDFSA] 		= 	PDCC.[TableRecordID]
FROM	DataOutICWC13ConexisCOBRA DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		IS NULL
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'19'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[IsSubscriber] = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	EAP Coverage - Subscriber
*************************************************************************/
SET @varLogMsg = 'Update Plan4 with FSA Coverage for Subscriber'
		
UPDATE	DO
SET		[PLAN_NAME5]			=	OPT.[EmployerKey],
		[PLAN_COV_CODE5]		=	ISNULL(PDCC.[eeCoverageLevelsID],0),	
		[PLAN_COV_START5]		=	PC.[CoverageBeginDate],
		[PLAN_COV_END5]			=	PDCC.[CoverageEndDate],
		[COVERAGE_BEGIN_DATE]	=	CASE 
										WHEN [COVERAGE_BEGIN_DATE] IS NULL 
											THEN PC.[CoverageBeginDate] 
										ELSE 
											CASE 
												WHEN CAST([COVERAGE_BEGIN_DATE] as datetime) > PC.[CoverageBeginDate] 
													THEN PC.[CoverageBeginDate] 
												ELSE
													DO.[COVERAGE_BEGIN_DATE]
											END
									END,	
		[LAST_PRECOBRA_COVERED]	=	CASE 
										WHEN [LAST_PRECOBRA_COVERED] IS NULL 
											THEN PDCC.[CoverageEndDate]
										ELSE 
											CASE 
												WHEN CAST([LAST_PRECOBRA_COVERED] as datetime) > PDCC.[CoverageEndDate]
													THEN PDCC.[CoverageEndDate]
												ELSE
													DO.[LAST_PRECOBRA_COVERED]
											END
									END,									
		[ProductBAFFCode55] 	= 	PROD.[EmployerKey],
		[OptionBAFFCode55] 		= 	OPT.[EmployerKey],
		[TableRecordIDEAP] 		= 	PDCC.[TableRecordID]
FROM	DataOutICWC13ConexisCOBRA DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		IS NULL
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'55'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[IsSubscriber] = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		





/*************************************************************************
	Medical Coverage only - Dependents
*************************************************************************/
SET @varLogMsg = 'Update Plan 1 with Medical Coverage only for Dependents'
		
UPDATE	DO
SET		[PLAN_NAME1]			=	OPT.[EmployerKey],
		[PLAN_COV_CODE1]		=	ISNULL(PDCC.[eeCoverageLevelsID],0),	
		[PLAN_COV_START1]		=	PC.[CoverageBeginDate],
		[PLAN_COV_END1]			=	PDCC.[CoverageEndDate],
		[COVERAGE_BEGIN_DATE]	=	PC.[CoverageBeginDate],
		[LAST_PRECOBRA_COVERED]	=	PDCC.[CoverageEndDate],
		[ProductBAFFCode1] 		= 	PROD.[EmployerKey],
		[OptionBAFFCode1] 		= 	OPT.[EmployerKey],
		[TableRecordIDMed] 		= 	PDCC.[TableRecordID]
FROM	DataOutICWC13ConexisCOBRA DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		=	DO.[DependentsID]
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'1'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[OptOutFlag]		=	0
		INNER JOIN carICWConexisOptions c
			ON	c.[OptionBAFFCode]		=	OPT.[EmployerKey]
			AND c.[MedicalOption]		=	1
			AND c.[VisionOption]		=	0
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[IsSubscriber] = 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Medical & Vision Coverage - Dependents
*************************************************************************/
SET @varLogMsg = 'Update Plan 1 with Medical & Vision Coverage for Dependents'
		
UPDATE	DO
SET		[PLAN_NAME1]			=	OPT.[EmployerKey],
		[PLAN_COV_CODE1]		=	ISNULL(PDCC.[eeCoverageLevelsID],0),	
		[PLAN_COV_START1]		=	PC.[CoverageBeginDate],
		[PLAN_COV_END1]			=	PDCC.[CoverageEndDate],
		[COVERAGE_BEGIN_DATE]	=	CASE 
										WHEN [COVERAGE_BEGIN_DATE] IS NULL 
											THEN PC.[CoverageBeginDate] 
										ELSE 
											CASE 
												WHEN CAST([COVERAGE_BEGIN_DATE] as datetime) > PC.[CoverageBeginDate] 
													THEN PC.[CoverageBeginDate] 
												ELSE
													DO.[COVERAGE_BEGIN_DATE]
											END
									END,
		[LAST_PRECOBRA_COVERED]	=	CASE 
										WHEN [LAST_PRECOBRA_COVERED] IS NULL 
											THEN PDCC.[CoverageEndDate]
										ELSE 
											CASE 
												WHEN CAST([LAST_PRECOBRA_COVERED] as datetime) > PDCC.[CoverageEndDate]
													THEN PDCC.[CoverageEndDate]
												ELSE
													DO.[LAST_PRECOBRA_COVERED]
											END
									END,									
		[ProductBAFFCode1] 		= 	PROD.[EmployerKey],
		[OptionBAFFCode1] 		= 	OPT.[EmployerKey],
		[TableRecordIDMed] 		= 	PDCC.[TableRecordID],
		[PLAN_NAME2]			=	OPT.[EmployerKey],
		[PLAN_COV_CODE2]		=	ISNULL(PDCC.[eeCoverageLevelsID],0),	
		[PLAN_COV_START2]		=	PC.[CoverageBeginDate],
		[PLAN_COV_END2]			=	PDCC.[CoverageEndDate],
		[ProductBAFFCode3] 		= 	'3',
		[OptionBAFFCode3] 		= 	OPT.[EmployerKey]
FROM	DataOutICWC13ConexisCOBRA DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		= 	DO.[DependentsID]
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'1'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[OptOutFlag]		=	0
		INNER JOIN carICWConexisOptions c
			ON	c.[OptionBAFFCode]		=	OPT.[EmployerKey]
			AND c.[MedicalOption]		=	1
			AND c.[VisionOption]		=	1
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[IsSubscriber] = 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Vision Coverage only - Dependents
*************************************************************************/
SET @varLogMsg = 'Update Plan 1 with Vision Coverage only for Dependents'
		
UPDATE	DO
SET		[PLAN_NAME2]			=	OPT.[EmployerKey],
		[PLAN_COV_CODE2]		=	ISNULL(PDCC.[eeCoverageLevelsID],0),	
		[PLAN_COV_START2]		=	PC.[CoverageBeginDate],
		[PLAN_COV_END2]			=	PDCC.[CoverageEndDate],
		[COVERAGE_BEGIN_DATE]	=	CASE 
										WHEN [COVERAGE_BEGIN_DATE] IS NULL 
											THEN PC.[CoverageBeginDate] 
										ELSE 
											CASE 
												WHEN CAST([COVERAGE_BEGIN_DATE] as datetime) > PC.[CoverageBeginDate] 
													THEN PC.[CoverageBeginDate] 
												ELSE
													DO.[COVERAGE_BEGIN_DATE]
											END
									END,
		[LAST_PRECOBRA_COVERED]	=	CASE 
										WHEN [LAST_PRECOBRA_COVERED] IS NULL 
											THEN PDCC.[CoverageEndDate]
										ELSE 
											CASE 
												WHEN CAST([LAST_PRECOBRA_COVERED] as datetime) > PDCC.[CoverageEndDate]
													THEN PDCC.[CoverageEndDate]
												ELSE
													DO.[LAST_PRECOBRA_COVERED]
											END
									END,									
		[ProductBAFFCode3] 		= 	'3',
		[OptionBAFFCode3] 		= 	OPT.[EmployerKey],
		[TableRecordIDVis] 		= 	PDCC.[TableRecordID]
FROM	DataOutICWC13ConexisCOBRA DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		= 	DO.[DependentsID]
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'1'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[OptOutFlag]		=	0
		INNER JOIN carICWConexisOptions c
			ON	c.[OptionBAFFCode]		=	OPT.[EmployerKey]
			AND c.[MedicalOption]		=	0
			AND c.[VisionOption]		=	1
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[IsSubscriber] = 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Dental Coverage - Dependents
*************************************************************************/
SET @varLogMsg = 'Update Plan3 with Dental Coverage for Dependents'
		
UPDATE	DO
SET		[PLAN_NAME3]			=	OPT.[EmployerKey],
		[PLAN_COV_CODE3]		=	ISNULL(PDCC.[eeCoverageLevelsID],0),	
		[PLAN_COV_START3]		=	PC.[CoverageBeginDate],
		[PLAN_COV_END3]			=	PDCC.[CoverageEndDate],
		[COVERAGE_BEGIN_DATE]	=	CASE 
										WHEN [COVERAGE_BEGIN_DATE] IS NULL 
											THEN PC.[CoverageBeginDate] 
										ELSE 
											CASE 
												WHEN CAST([COVERAGE_BEGIN_DATE] as datetime) > PC.[CoverageBeginDate] 
													THEN PC.[CoverageBeginDate] 
												ELSE
													DO.[COVERAGE_BEGIN_DATE]
											END
									END,
		[LAST_PRECOBRA_COVERED]	=	CASE 
										WHEN [LAST_PRECOBRA_COVERED] IS NULL 
											THEN PDCC.[CoverageEndDate]
										ELSE 
											CASE 
												WHEN CAST([LAST_PRECOBRA_COVERED] as datetime) > PDCC.[CoverageEndDate]
													THEN PDCC.[CoverageEndDate]
												ELSE
													DO.[LAST_PRECOBRA_COVERED]
											END
									END,									
		[ProductBAFFCode2] 		= 	PROD.[EmployerKey],
		[OptionBAFFCode2] 		= 	OPT.[EmployerKey],
		[TableRecordIDDent] 	= 	PDCC.[TableRecordID]
FROM	DataOutICWC13ConexisCOBRA DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		=	DO.[DependentsID]
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'2'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[IsSubscriber] = 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		




/*************************************************************************
	Update Plan 1 Coverage Codes (Medical)
*************************************************************************/
SET @varLogMsg = 'Update Plan 1 Coverage Codes'

EXEC sp_br_ICW_Conexis_COBRA_PlanNames 	@intJobsID, 'DataOutICWC13ConexisCOBRA', 'PLAN_NAME1', 'ProductBAFFCode1', 'OptionBAFFCode1'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Update Plan 2 Coverage Codes (Vision)
*************************************************************************/
SET @varLogMsg = 'Update Plan 2 Coverage Codes'

EXEC sp_br_ICW_Conexis_COBRA_PlanNames 	@intJobsID, 'DataOutICWC13ConexisCOBRA', 'PLAN_NAME2', 'ProductBAFFCode3', 'OptionBAFFCode3'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Update Plan 3 Coverage Codes (Dental)
*************************************************************************/
SET @varLogMsg = 'Update Plan 3 Coverage Codes'

EXEC sp_br_ICW_Conexis_COBRA_PlanNames 	@intJobsID, 'DataOutICWC13ConexisCOBRA', 'PLAN_NAME3', 'ProductBAFFCode2', 'OptionBAFFCode2'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Update Plan 4 Coverage Codes (FSA)
*************************************************************************/
SET @varLogMsg = 'Update Plan 4 Coverage Codes'

EXEC sp_br_ICW_Conexis_COBRA_PlanNames 	@intJobsID, 'DataOutICWC13ConexisCOBRA', 'PLAN_NAME4', 'ProductBAFFCode19', 'OptionBAFFCode19'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
/*************************************************************************
	Update Plan 5 Coverage Codes (EAP)
*************************************************************************/
SET @varLogMsg = 'Update Plan 5 Coverage Codes'

EXEC sp_br_ICW_Conexis_COBRA_PlanNames 	@intJobsID, 'DataOutICWC13ConexisCOBRA', 'PLAN_NAME5', 'ProductBAFFCode55', 'OptionBAFFCode55'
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

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRA', 	'HIRE_DATE', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRA', 	'BIRTH_DATE', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRA', 	'WAITING_START_DATE', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRA', 	'COVERAGE_BEGIN_DATE', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRA', 	'QUALIFYING_EVENT_DATE', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRA', 	'LAST_PRECOBRA_COVERED', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRA', 	'PLAN_COV_START1', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRA', 	'PLAN_COV_END1', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRA', 	'PLAN_COV_START2', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRA', 	'PLAN_COV_END2', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRA', 	'PLAN_COV_START3', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRA', 	'PLAN_COV_END3', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRA', 	'PLAN_COV_START4', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRA', 	'PLAN_COV_END4', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRA', 	'PLAN_COV_START5', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRA', 	'PLAN_COV_END5', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRA', 	'ENROLLMENT_DATE', 101


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRANewHire', 	'HIRE_DATE', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRANewHire', 	'BIRTH_DATE', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRANewHire', 	'WAITING_START_DATE', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRANewHire', 	'COVERAGE_BEGIN_DATE', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRANewHire', 	'QUALIFYING_EVENT_DATE', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRANewHire', 	'LAST_PRECOBRA_COVERED', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRANewHire', 	'PLAN_COV_START1', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRANewHire', 	'PLAN_COV_END1', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRANewHire', 	'PLAN_COV_START2', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRANewHire', 	'PLAN_COV_END2', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRANewHire', 	'PLAN_COV_START3', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRANewHire', 	'PLAN_COV_END3', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRANewHire', 	'PLAN_COV_START4', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRANewHire', 	'PLAN_COV_END4', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRANewHire', 	'PLAN_COV_START5', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRANewHire', 	'PLAN_COV_END5', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC13ConexisCOBRANewHire', 	'ENROLLMENT_DATE', 101

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Set certain fields to BLANK for ActionCode = 02
*************************************************************************/
SET @varLogMsg = 'Set HIRE_DATE, COVERAGE_BEGIN_DATE, QUALIFYING_EVENT_DATE, QUALIFYING_EVENT_TYPE to NULL for ActionCode = 02 in DataOutICWC13ConexisCOBRA'

UPDATE	DO
SET		[HIRE_DATE]					=	NULL,
		[COVERAGE_BEGIN_DATE]		=	NULL,
		[QUALIFYING_EVENT_DATE]		=	NULL,
		[QUALIFYING_EVENT_TYPE]		=	NULL,
		[WAITING_START_DATE]		= 	NULL,
		[LAST_PRECOBRA_COVERED]		=	NULL
FROM	DataOutICWC13ConexisCOBRA DO
WHERE	DO.[mapJobsID]				= @intJobsID
AND		DO.[ACTION_CODE]			=	'02'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Set certain fields to BLANK for ActionCode = 02 - New Hire
*************************************************************************/
SET @varLogMsg = 'Set HIRE_DATE, COVERAGE_BEGIN_DATE, QUALIFYING_EVENT_DATE, QUALIFYING_EVENT_TYPE to NULL for ActionCode = 02 in DataOutICWC13ConexisCOBRANewHire'

UPDATE	DO
SET		[HIRE_DATE]					=	NULL,
		[COVERAGE_BEGIN_DATE]		=	NULL,
		[QUALIFYING_EVENT_DATE]		=	NULL,
		[QUALIFYING_EVENT_TYPE]		=	NULL,
		[WAITING_START_DATE]		= 	NULL,
		[LAST_PRECOBRA_COVERED]		=	NULL
FROM	DataOutICWC13ConexisCOBRANewHire DO
WHERE	DO.[mapJobsID]				= @intJobsID
AND		DO.[ACTION_CODE]			=	'02'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
/*************************************************************************
	PLAN SHIFT LOGIC
	-- 	Logic moves Plan 2 to Plan 1 if Empty, Plan 3 to Plan 2 if Empty, etc
		this logic is required to satisfy an arbitrary requirement from Conexis 
		on position of data in final file layout.
*************************************************************************/

/*************************************************************************
	Plan 5 Shift to Plan 4
*************************************************************************/
SET @varLogMsg = 'Plan 5 Shift to Plan 4'
		
UPDATE	DO
SET		[PLAN_NAME4]						=	[PLAN_NAME5],
		[PLAN_COV_CODE4]					=	[PLAN_COV_CODE5],
		[PLAN_COV_START4]					=	[PLAN_COV_START5],
		[PLAN_COV_END4]						=	[PLAN_COV_END5],
		[PLAN_RATE4]						=	[PLAN_RATE5],
		[EMPLOYER_ANNUAL_CONTRIBUTION4]		=	[EMPLOYER_ANNUAL_CONTRIBUTION5],
		[CARRIER_EMPLOYEE_ID4]				=	[CARRIER_EMPLOYEE_ID5],
		[PLAN_FILLER4]						=	[PLAN_FILLER5],
		
		[PLAN_NAME5]						=	NULL,
		[PLAN_COV_CODE5]					=	NULL,
		[PLAN_COV_START5]					=	NULL,
		[PLAN_COV_END5]						=	NULL,
		[PLAN_RATE5]						=	NULL,
		[EMPLOYER_ANNUAL_CONTRIBUTION5]		=	NULL,
		[CARRIER_EMPLOYEE_ID5]				=	NULL,
		[PLAN_FILLER5]						=	NULL
FROM	DataOutICWC13ConexisCOBRA DO
WHERE	DO.[mapJobsID]			 			= @intJobsID
AND		DO.[PLAN_NAME4] 					IS NULL
AND		DO.[PLAN_COV_CODE4] 				IS NULL
AND		DO.[PLAN_COV_START4] 				IS NULL
AND		DO.[PLAN_COV_END4] 					IS NULL
AND		DO.[PLAN_RATE4] 					IS NULL
AND		DO.[EMPLOYER_ANNUAL_CONTRIBUTION4] 	IS NULL
AND		DO.[CARRIER_EMPLOYEE_ID4] 			IS NULL
AND		DO.[PLAN_FILLER4] 					IS NULL

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Plan 4 Shift to 3
*************************************************************************/
SET @varLogMsg = 'Plan 4 Shift to Plan 3'
		
		
UPDATE	DO
SET		[PLAN_NAME3]						=	[PLAN_NAME4],
		[PLAN_COV_CODE3]					=	[PLAN_COV_CODE4],
		[PLAN_COV_START3]					=	[PLAN_COV_START4],
		[PLAN_COV_END3]						=	[PLAN_COV_END4],
		[PLAN_RATE3]						=	[PLAN_RATE4],
		[EMPLOYER_ANNUAL_CONTRIBUTION3]		=	[EMPLOYER_ANNUAL_CONTRIBUTION4],
		[CARRIER_EMPLOYEE_ID3]				=	[CARRIER_EMPLOYEE_ID4],
		[PLAN_FILLER3]						=	[PLAN_FILLER4],
		
		[PLAN_NAME4]						=	[PLAN_NAME5],
		[PLAN_COV_CODE4]					=	[PLAN_COV_CODE5],
		[PLAN_COV_START4]					=	[PLAN_COV_START5],
		[PLAN_COV_END4]						=	[PLAN_COV_END5],
		[PLAN_RATE4]						=	[PLAN_RATE5],
		[EMPLOYER_ANNUAL_CONTRIBUTION4]		=	[EMPLOYER_ANNUAL_CONTRIBUTION5],
		[CARRIER_EMPLOYEE_ID4]				=	[CARRIER_EMPLOYEE_ID5],
		[PLAN_FILLER4]						=	[PLAN_FILLER5],
		
		[PLAN_NAME5]						=	NULL,
		[PLAN_COV_CODE5]					=	NULL,
		[PLAN_COV_START5]					=	NULL,
		[PLAN_COV_END5]						=	NULL,
		[PLAN_RATE5]						=	NULL,
		[EMPLOYER_ANNUAL_CONTRIBUTION5]		=	NULL,
		[CARRIER_EMPLOYEE_ID5]				=	NULL,
		[PLAN_FILLER5]						=	NULL		
FROM	DataOutICWC13ConexisCOBRA DO
WHERE	DO.[mapJobsID]			 			= @intJobsID
AND		DO.[PLAN_NAME3] 					IS NULL
AND		DO.[PLAN_COV_CODE3] 				IS NULL
AND		DO.[PLAN_COV_START3] 				IS NULL
AND		DO.[PLAN_COV_END3] 					IS NULL
AND		DO.[PLAN_RATE3] 					IS NULL
AND		DO.[EMPLOYER_ANNUAL_CONTRIBUTION3] 	IS NULL
AND		DO.[CARRIER_EMPLOYEE_ID3] 			IS NULL
AND		DO.[PLAN_FILLER3] 					IS NULL

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Plan 3 Shift to 2
*************************************************************************/
SET @varLogMsg = 'Plan 3 Shift to Plan 2'
		
		
UPDATE	DO
SET		[PLAN_NAME2]						=	[PLAN_NAME3],
		[PLAN_COV_CODE2]					=	[PLAN_COV_CODE3],
		[PLAN_COV_START2]					=	[PLAN_COV_START3],
		[PLAN_COV_END2]						=	[PLAN_COV_END3],
		[PLAN_RATE2]						=	[PLAN_RATE3],
		[EMPLOYER_ANNUAL_CONTRIBUTION2]		=	[EMPLOYER_ANNUAL_CONTRIBUTION3],
		[CARRIER_EMPLOYEE_ID2]				=	[CARRIER_EMPLOYEE_ID3],
		[PLAN_FILLER2]						=	[PLAN_FILLER3],
		
		[PLAN_NAME3]						=	[PLAN_NAME4],
		[PLAN_COV_CODE3]					=	[PLAN_COV_CODE4],
		[PLAN_COV_START3]					=	[PLAN_COV_START4],
		[PLAN_COV_END3]						=	[PLAN_COV_END4],
		[PLAN_RATE3]						=	[PLAN_RATE4],
		[EMPLOYER_ANNUAL_CONTRIBUTION3]		=	[EMPLOYER_ANNUAL_CONTRIBUTION4],
		[CARRIER_EMPLOYEE_ID3]				=	[CARRIER_EMPLOYEE_ID4],
		[PLAN_FILLER3]						=	[PLAN_FILLER4],
		
		[PLAN_NAME4]						=	[PLAN_NAME5],
		[PLAN_COV_CODE4]					=	[PLAN_COV_CODE5],
		[PLAN_COV_START4]					=	[PLAN_COV_START5],
		[PLAN_COV_END4]						=	[PLAN_COV_END5],
		[PLAN_RATE4]						=	[PLAN_RATE5],
		[EMPLOYER_ANNUAL_CONTRIBUTION4]		=	[EMPLOYER_ANNUAL_CONTRIBUTION5],
		[CARRIER_EMPLOYEE_ID4]				=	[CARRIER_EMPLOYEE_ID5],
		[PLAN_FILLER4]						=	[PLAN_FILLER5],
		
		[PLAN_NAME5]						=	NULL,
		[PLAN_COV_CODE5]					=	NULL,
		[PLAN_COV_START5]					=	NULL,
		[PLAN_COV_END5]						=	NULL,
		[PLAN_RATE5]						=	NULL,
		[EMPLOYER_ANNUAL_CONTRIBUTION5]		=	NULL,
		[CARRIER_EMPLOYEE_ID5]				=	NULL,
		[PLAN_FILLER5]						=	NULL		
FROM	DataOutICWC13ConexisCOBRA DO
WHERE	DO.[mapJobsID]			 			= @intJobsID
AND		DO.[PLAN_NAME2] 					IS NULL
AND		DO.[PLAN_COV_CODE2] 				IS NULL
AND		DO.[PLAN_COV_START2] 				IS NULL
AND		DO.[PLAN_COV_END2] 					IS NULL
AND		DO.[PLAN_RATE2] 					IS NULL
AND		DO.[EMPLOYER_ANNUAL_CONTRIBUTION2] 	IS NULL
AND		DO.[CARRIER_EMPLOYEE_ID2] 			IS NULL
AND		DO.[PLAN_FILLER2] 					IS NULL

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
	Plan 2 Shift to 1
*************************************************************************/
SET @varLogMsg = 'Plan 2 Shift to Plan 1'
		
		
UPDATE	DO
SET		[PLAN_NAME1]						=	[PLAN_NAME2],
		[PLAN_COV_CODE1]					=	[PLAN_COV_CODE2],
		[PLAN_COV_START1]					=	[PLAN_COV_START2],
		[PLAN_COV_END1]						=	[PLAN_COV_END2],
		[PLAN_RATE1]						=	[PLAN_RATE2],
		[EMPLOYER_ANNUAL_CONTRIBUTION1]		=	[EMPLOYER_ANNUAL_CONTRIBUTION2],
		[CARRIER_EMPLOYEE_ID1]				=	[CARRIER_EMPLOYEE_ID2],
		[PLAN_FILLER1]						=	[PLAN_FILLER2],

		[PLAN_NAME2]						=	[PLAN_NAME3],
		[PLAN_COV_CODE2]					=	[PLAN_COV_CODE3],
		[PLAN_COV_START2]					=	[PLAN_COV_START3],
		[PLAN_COV_END2]						=	[PLAN_COV_END3],
		[PLAN_RATE2]						=	[PLAN_RATE3],
		[EMPLOYER_ANNUAL_CONTRIBUTION2]		=	[EMPLOYER_ANNUAL_CONTRIBUTION3],
		[CARRIER_EMPLOYEE_ID2]				=	[CARRIER_EMPLOYEE_ID3],
		[PLAN_FILLER2]						=	[PLAN_FILLER3],
		
		[PLAN_NAME3]						=	[PLAN_NAME4],
		[PLAN_COV_CODE3]					=	[PLAN_COV_CODE4],
		[PLAN_COV_START3]					=	[PLAN_COV_START4],
		[PLAN_COV_END3]						=	[PLAN_COV_END4],
		[PLAN_RATE3]						=	[PLAN_RATE4],
		[EMPLOYER_ANNUAL_CONTRIBUTION3]		=	[EMPLOYER_ANNUAL_CONTRIBUTION4],
		[CARRIER_EMPLOYEE_ID3]				=	[CARRIER_EMPLOYEE_ID4],
		[PLAN_FILLER3]						=	[PLAN_FILLER4],
		
		[PLAN_NAME4]						=	[PLAN_NAME5],
		[PLAN_COV_CODE4]					=	[PLAN_COV_CODE5],
		[PLAN_COV_START4]					=	[PLAN_COV_START5],
		[PLAN_COV_END4]						=	[PLAN_COV_END5],
		[PLAN_RATE4]						=	[PLAN_RATE5],
		[EMPLOYER_ANNUAL_CONTRIBUTION4]		=	[EMPLOYER_ANNUAL_CONTRIBUTION5],
		[CARRIER_EMPLOYEE_ID4]				=	[CARRIER_EMPLOYEE_ID5],
		[PLAN_FILLER4]						=	[PLAN_FILLER5],
		
		[PLAN_NAME5]						=	NULL,
		[PLAN_COV_CODE5]					=	NULL,
		[PLAN_COV_START5]					=	NULL,
		[PLAN_COV_END5]						=	NULL,
		[PLAN_RATE5]						=	NULL,
		[EMPLOYER_ANNUAL_CONTRIBUTION5]		=	NULL,
		[CARRIER_EMPLOYEE_ID5]				=	NULL,
		[PLAN_FILLER5]						=	NULL		
FROM	DataOutICWC13ConexisCOBRA DO
WHERE	DO.[mapJobsID]			 			= @intJobsID
AND		DO.[PLAN_NAME1] 					IS NULL
AND		DO.[PLAN_COV_CODE1] 				IS NULL
AND		DO.[PLAN_COV_START1] 				IS NULL
AND		DO.[PLAN_COV_END1] 					IS NULL
AND		DO.[PLAN_RATE1] 					IS NULL
AND		DO.[EMPLOYER_ANNUAL_CONTRIBUTION1] 	IS NULL
AND		DO.[CARRIER_EMPLOYEE_ID1] 			IS NULL
AND		DO.[PLAN_FILLER1] 					IS NULL

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/***********************************************************
		UPDATE THE CAMPUS with People that have been sent to COBRA
		Do Not Update the Campus if We are in TEST MODE
***********************************************************/

/**********************************************************************************************	
		Update COBRA Flags in Campus by Population of mapExecuteStatements table
		if we are not running in TEST mode
**********************************************************************************************/
IF(@intTestMode = 0)
	BEGIN
		SET @varLogMsg = 'Set COBRA Flags Logic'
	
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID,
									@intJobsID,
									@varDOTableName 				= 'DataOutICWC13ConexisCOBRA',
									@intCOBRAProducts 				= 5, -- # of COBRA Products
									@varAryCOBRARecordIDFieldNames 	= 'TableRecordIDMed,TableRecordIDDent,TableRecordIDVis,TableRecordIDFSA,TableRecordIDEAP',
									@varErrorFlagFieldName 			= 'ErrorFlag'
	


		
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


	END
	
	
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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
