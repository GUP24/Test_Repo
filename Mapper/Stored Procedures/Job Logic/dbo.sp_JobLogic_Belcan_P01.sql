CREATE PROCEDURE stage.sp_JobLogic_Belcan_P01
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
Purpose :	This Proc will run Job specific logic for the Proprietary Payroll data feed from Campus to Belcan

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors:	Thuy Bui				10/31/2003

History:	Thuy Bui				10/31/2003	Created

			Thuy Bui				03/10/2003	We're now sending CoverageChangeDate and CoverageCostChangeDate
												
			Richard W Collins		04/26/2006	Converted to DP.NET
			
			Thuy Bui				11/07/2006	Update first name & last name information for term record
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 26
SET		@intJobsID 			= 427
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Belcan_P01]	@intEmployersID, 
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

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 26
	SET		@intJobsID 			= 427
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON


SET @varStoredProc = 'sp_JobLogic_Belcan_P01'
SET	@varTableName = 'DataOutBelcanP01Payroll1'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Dynamic Mapping'


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
								
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 20
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Conversions'


/*************************************************************************
	Belcan P01 effective dates
*************************************************************************/
-- DateEffective
UPDATE	DO
SET		[DateEffective] = 
			CASE 
				WHEN [eeEventsID] IN (1, 34, 57) 
					THEN [HireDate]
				WHEN [eeEventsID] IN (2) 
					THEN [dbo].[mapMaxDate](
											CAST([CoverageChangeDate] AS datetime),
											CAST([ProductPlanStartDate] AS datetime)
											)
				WHEN [eeEventsID] IN (22) 
					THEN [ClassDate]
--				WHEN [eeEventsID] IN (29) 
--					THEN [CoverageChangeDate]
				WHEN [eeEventsID] IN (31) 
					THEN [ProductPlanStartDate]
				WHEN [eeEventsID] IN (36) 
					THEN [TerminationDate]
				WHEN [eeEventsID] IN (67) 
					THEN [CoverageCostChangeDate]
				WHEN [eeEventsID] IN (8, 9, 10, 11, 14, 15, 16, 28, 29, 40, 52, 65, 68, 77) 
					THEN [EventDate]
				ELSE Null
			END
FROM	DataOutBelcanP01Payroll1 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 22
		GOTO 	ERRORHANDLER
	END


-- DateEffective
UPDATE	DO
SET		[DateEffective] = 
			CASE
				WHEN DO.[ClassID] = 57 THEN DO.[HireDate]
				ELSE DO.[ClassDate]
			END
FROM	DataOutBelcanP01Payroll1 AS DO
		INNER JOIN ArchiveDataOutBelcanP01Payroll1 AS ADO
			ON 	ADO.[MapperID] 				=  DO.[MapperID]
			AND	ADO.[ProductBAFFCode] 		= DO.[ProductBAFFCode]
			AND	ISNULL(ADO.[ClassID], 0) 	!= ISNULL(DO.[ClassID], 0)
WHERE 	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 32
		GOTO 	ERRORHANDLER
	END


-- DateEffective
UPDATE	DO
SET		[DateEffective] = [EventDate]
FROM	DataOutBelcanP01Payroll1 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[DateEffective] IS Null


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 33
		GOTO 	ERRORHANDLER
	END


-- Spouse Date of Birth
UPDATE	DO
SET		[SpouseDateOfBirth] = D.[DateOfBirth]
FROM	DataOutBelcanP01Payroll1 AS DO
		INNER JOIN Dependents50 AS D
			ON D.[PersonsID] = DO.[PersonsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		D.[eeDependentRelationID] = 2


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 18
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Belcan Date Effective Logic'


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateEffective', 		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateTerminated',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateChanged',			112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TimeChanged',			108
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateRecordCreated',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TimeRecordCreated',	108

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CoverageBeginDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CoverageChangeDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CoverageEndDate', 		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'ClassDate', 			112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EventDate', 			112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateOfBirth', 			112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'SpouseDateOfBirth', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'HireDate', 			112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'AdjustedHireDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CoverageCostChangeDate', 	112

EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'TimeChanged', 			':', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'TimeRecordCreated', 	':', ''


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 30
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Business Rules'


/*************************************************************************
	Belcan P01 Additional Logic
*************************************************************************/
-- StatusCode
UPDATE	DO
SET		[StatusCode] = 
			CASE 
				WHEN [eeEventsID] IN (1, 29, 34, 40, 57)	
					THEN 'ACT'
				WHEN [eeEventsID] IN (2, 31)	
					THEN 'ACTO'
				WHEN [eeEventsID] IN (8, 9, 10, 11, 14, 15, 16, 28, 68, 77)	
					THEN 'ACTL'
				WHEN [eeEventsID] IN (22)	
					THEN 'ACTC'
				WHEN [eeEventsID] IN (36, 52, 65, 76) 
					THEN 'TRX'
				WHEN [eeEventsID] IN (67)	
					THEN 'ACTV'
				ELSE Null
			END
FROM	DataOutBelcanP01Payroll1 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 21
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		If Salary 1 has changed, and the Event is not a Rehire and not an
		Annual Enrollment, set the new record to 'ACTV'
*************************************************************************/
UPDATE	DO
SET		[StatusCode] = 'ACTV'
FROM	DataOutBelcanP01Payroll1 AS DO
		INNER JOIN ArchiveDataOutBelcanP01Payroll1 AS ADO
			ON 	ADO.[MapperID] 					=  DO.[MapperID]
			AND	ADO.[ProductBAFFCode] 			= DO.[ProductBAFFCode]
			AND	ISNULL(ADO.[Salary1Value], 0) 	!= ISNULL(DO.[Salary1Value], 0)
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[eeEventsID] NOT IN (57, 2, 31)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 23
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		If Employee Date of Birth has changed set the new record to 'ACTV'
*************************************************************************/
UPDATE	DO
SET		[StatusCode] = 'ACTV'
FROM	DataOutBelcanP01Payroll1 AS DO
		INNER JOIN ArchiveDataOutBelcanP01Payroll1 AS ADO
			ON 	ADO.[MapperID] 					=  DO.[MapperID]
			AND	ADO.[ProductBAFFCode] 			= DO.[ProductBAFFCode]
			AND	ISNULL(ADO.[DateOfBirth], 0) 	!= ISNULL(DO.[DateOfBirth], 0)
			-- AND	CONVERT(varchar, CAST(ADO.[DateOfBirth] AS datetime), 112) 	!= CONVERT(varchar, CAST(DO.[DateOfBirth] AS datetime), 112)
WHERE 	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 24
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		If Spouse Date of Birth has changed set the new record to 'ACTV'
*************************************************************************/
UPDATE	DO
SET		[StatusCode] = 'ACTV'
FROM	DataOutBelcanP01Payroll1 AS DO
		INNER JOIN ArchiveDataOutBelcanP01Payroll1 AS ADO
			ON 	ADO.[MapperID] 						=  DO.[MapperID]
			AND	ADO.[ProductBAFFCode] 				= DO.[ProductBAFFCode]
			AND	ISNULL(ADO.[SpouseDateOfBirth], 0) 	!= ISNULL(DO.[SpouseDateOfBirth], 0)
			-- AND	CONVERT(varchar, CAST(ADO.[SpouseDateOfBirth] AS datetime), 112) 	!= CONVERT(varchar, CAST(DO.[SpouseDateOfBirth] AS datetime), 112)
WHERE 	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 25
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		If number of paychecks per year has changed and the event is not 
		a Rehire and not a Class Change, then set the new record to 'ACTV'
*************************************************************************/
UPDATE	DO
SET		[StatusCode] = 'ACTV'
FROM	DataOutBelcanP01Payroll1 AS DO
		INNER JOIN ArchiveDataOutBelcanP01Payroll1 AS ADO
			ON 	ADO.[MapperID] 						=  DO.[MapperID]
			AND	ADO.[ProductBAFFCode] 				= DO.[ProductBAFFCode]
			AND	ADO.[ClassID] 						= DO.[ClassID]
			AND	ISNULL(ADO.[NumberOfPaychecks], 0) 	!= ISNULL(DO.[NumberOfPaychecks], 0)
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[eeEventsID] != 57


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 26
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		If Adjusted Hire Date (Belcan Seniority Date) has changed, 
		then set the new record to 'ACTV'
*************************************************************************/
UPDATE	DO
SET		[StatusCode] = 'ACTV'
FROM	DataOutBelcanP01Payroll1 AS DO
		INNER JOIN ArchiveDataOutBelcanP01Payroll1 AS ADO
			ON 	ADO.[MapperID] 						=  DO.[MapperID]
			AND	ADO.[ProductBAFFCode] 				= DO.[ProductBAFFCode]
			AND	ISNULL(ADO.[AdjustedHireDate], 0) 	!= ISNULL(DO.[AdjustedHireDate], 0)
			-- AND	CONVERT(varchar, CAST(ADO.[AdjustedHireDate] AS datetime), 112) 	!= CONVERT(varchar, CAST(DO.[AdjustedHireDate] AS datetime), 112)
WHERE 	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 27
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		If Class Id has changed and the Event is not a Rehire,
		then set the new record to 'ACTC'
		If Class Id has changed and the Event is a Rehire,
		then set the new record to 'ACT'
*************************************************************************/
UPDATE	DO
SET		[StatusCode] = 
			CASE 
				WHEN DO.[eeEventsID] = 57 THEN 'ACT'
				ELSE 'ACTC'
			END
FROM	DataOutBelcanP01Payroll1 AS DO
		INNER JOIN ArchiveDataOutBelcanP01Payroll1 AS ADO
			ON 	ADO.[MapperID] 				=  	DO.[MapperID]
			AND	ADO.[ProductBAFFCode] 		= 	DO.[ProductBAFFCode]
			AND	ISNULL(ADO.[ClassID], 0) 	!= 	ISNULL(DO.[ClassID], 0)
WHERE 	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 28
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		If Class Id has changed and the Event is not a Rehire,
		then set the new record to 'ACTC'
		If Class Id has changed and the Event is a Rehire,
		then set the new record to 'ACT'
*************************************************************************/
/*
UPDATE	DO
SET		[StatusCode] = 'ACT'
FROM	DataOutBelcanP01Payroll1 AS DO
		INNER JOIN ArchiveDataOutBelcanP01Payroll1 AS ADO
			ON 	ADO.[MapperID] 				=  DO.[MapperID]
			AND	ADO.[ProductBAFFCode] 		= DO.[ProductBAFFCode]
			AND	ISNULL(ADO.[HireDate], 0) 	!= ISNULL(DO.[HireDate], 0)
			AND	ADO.[ClassID] 				!= DO.[ClassID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[eeEventsID] = 57


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 29
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[StatusCode] = 'ACTC'
FROM	DataOutBelcanP01Payroll1 AS DO
		INNER JOIN ArchiveDataOutBelcanP01Payroll1 AS ADO
			ON 	ADO.[MapperID] 				=  DO.[MapperID]
			AND	ADO.[ProductBAFFCode] 		= DO.[ProductBAFFCode]
			AND	ISNULL(ADO.[HireDate], 0) 	!= ISNULL(DO.[HireDate], 0)
			AND	ADO.[ClassID] 				!= DO.[ClassID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[eeEventsID] != 57


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 29
		GOTO 	ERRORHANDLER
	END
*/


/*************************************************************************
		If none of the events apply, then set the new record to 'ACTV'
*************************************************************************/
UPDATE	DO
SET		[StatusCode] = 'ACTV'
FROM	DataOutBelcanP01Payroll1 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		[StatusCode] IS Null


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 30
		GOTO 	ERRORHANDLER
	END


-- BelcanPlanID, BelcanPRDeductionNumber, and BelcanPRBenefitNumber for Medical and Dental
UPDATE	DO
SET		[BelcanPlanID] = BPDN.[BelcanPlanName],
		[BelcanPRDeductionNumber] = BPDN.[EmployeeDeductionNumber],
		[BelcanPRBenefitNumber] = BPDN.[EmployerBenefitNumber]
FROM	DataOutBelcanP01Payroll1 AS DO
		INNER JOIN camProducts PROD 
			ON PROD.[EmployerKey] = DO.[ProductID]
		INNER JOIN carBelcanP01PayrollDeductionNumber AS BPDN
			ON BPDN.[BAFFProductsID] = DO.[ProductID]
			AND BPDN.[BAFFOptionsID] = DO.[OptionID]
			AND BPDN.[BAFFCoverageLevelsID] = DO.[CoverageLevel]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] IN ('1', '2')								-- Medical and Dental
AND		CHARINDEX(',' + DO.[ClassID] + ',', BPDN.[BAFFClassID]) > 0


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 12
		GOTO 	ERRORHANDLER
	END


-- BelcanPlanID, BelcanPRDeductionNumber, and BelcanPRBenefitNumber for NON Medical and Dental
UPDATE	DO
SET		[BelcanPlanID] = BPDN.[BelcanPlanName],
		[BelcanPRDeductionNumber] = BPDN.[EmployeeDeductionNumber],
		[BelcanPRBenefitNumber] = BPDN.[EmployerBenefitNumber]
FROM	DataOutBelcanP01Payroll1 AS DO
		INNER JOIN camProducts PROD 
			ON PROD.[EmployerKey] = DO.[ProductID]
		INNER JOIN carBelcanP01PayrollDeductionNumber AS BPDN
			ON BPDN.[BAFFProductsID] = DO.[ProductID]
			AND BPDN.[BAFFOptionsID] = DO.[OptionID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] NOT IN ('1', '2')							-- Not Medical and Dental
AND		CHARINDEX(',' + DO.[ClassID] + ',', BPDN.[BAFFClassID]) > 0


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 13
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[EmployeePRDeductionAmount] = 
			CASE PROD.[TaxBasis]	
				WHEN 0 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
				WHEN 1 THEN CONVERT(varchar, PC.[PayPeriodCostPre])		-- [DeductionAmount] Pre  tax
				WHEN 2 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
				ELSE CONVERT(varchar, PC.[PayPeriodCostPre] + 
										PC.[PayPeriodCostPost])			-- [DeductionAmount] Both
			END
FROM	DataOutBelcanP01Payroll1 AS DO
		INNER JOIN PersonCoverage50 AS PC
			ON	PC.[PersonsID] 	= DO.[PersonsID]
			AND	PC.[ProductsID] = DO.[CampusProductsID]
			AND	PC.[OptionsID] 	= DO.[CampusOptionsID]
		INNER JOIN camProducts AS PROD
			ON	PROD.[ProductsID] = DO.[CampusProductsID]
WHERE 	DO.[mapJobsID] = @intJobsID

		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 14
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[MonthlyCost] = 
			CASE PROD.[TaxBasis]	
				WHEN 0 THEN CONVERT(varchar, PC.[MonthlyCostPost])		-- [MonthlyCost] Post tax
				WHEN 1 THEN CONVERT(varchar, PC.[MonthlyCostPre])		-- [MonthlyCost] Pre  tax
				WHEN 2 THEN CONVERT(varchar, PC.[MonthlyCostPost])		-- [MonthlyCost] Post tax
				ELSE CONVERT(varchar, PC.[MonthlyCostPre] + 
										PC.[MonthlyCostPost])			-- [MonthlyCost] Both
			END
FROM	DataOutBelcanP01Payroll1 AS DO
		INNER JOIN PersonCoverage50 AS PC
			ON	PC.[PersonsID] 	= DO.[PersonsID]
			AND	PC.[ProductsID] = DO.[CampusProductsID]
			AND	PC.[OptionsID] 	= DO.[CampusOptionsID]
		INNER JOIN camProducts AS PROD
			ON	PROD.[ProductsID] = DO.[CampusProductsID]
WHERE 	DO.[mapJobsID] = @intJobsID

		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 14
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[MonthlyPremium] = CAST(
										(
										CAST([CampusMonthlyPremium] AS money) - 
										CAST([MonthlyCost] AS money)
										)
									 	AS varchar)
FROM	DataOutBelcanP01Payroll1 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductID] NOT IN ('19', '20')


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 15
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[EmployerPRBenefitAmount] = CAST(
										(
										CAST([MonthlyPremium] AS money) *
										CAST(12 AS money) /
										CAST([NumberOfPaychecks] AS money)
										)
									 	AS varchar)
FROM	DataOutBelcanP01Payroll1 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductID] NOT IN ('19', '20')


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 16
		GOTO 	ERRORHANDLER
	END


-- FSA Goal Amount
UPDATE	DO1
SET		[FSAGoalAmount] = DO2.[GoalAmount]
FROM	DataOutBelcanP01Payroll1 AS DO1
		INNER JOIN DataOutBelcanP01Payroll1 AS DO2
			ON DO2.[MapperID] = DO1.[MapperID]
WHERE 	DO1.[mapJobsID] = @intJobsID
AND		DO1.[ProductID] NOT IN ('19', '20')
AND		DO2.[ProductID] = '19'


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 17
		GOTO 	ERRORHANDLER
	END


-- ChangeBy
UPDATE	DO
SET		[ChangeBy] = P.[FirstName] + ' ' + P.[LastName]
FROM	DataOutBelcanP01Payroll1 AS DO
		INNER JOIN Persons50 AS P
			ON 	P.[MapperID] 	= DO.[MapperID]
			AND P.[LogonID] 	= DO.[AuditLogonID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ChangeBy] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 19
		GOTO 	ERRORHANDLER
	END



UPDATE	DO
SET		[ChangeBy] = Admin.[FirstName] + ' ' + Admin.[LastName]
FROM	DataOutBelcanP01Payroll1 AS DO
		INNER JOIN camAdministration AS Admin
				ON 	Admin.[MapperID] 	= DO.[MapperID]
				AND Admin.[LogonID] 	= DO.[AuditLogonID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ChangeBy] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 20
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Belcan Additional Logic'	

	
/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
	
		EXEC sp_TrackChanges_Belcan_P01_Payroll_NEW	@intEmployersID, 
													@intJobsID, 
													@intTestMode, 
													@intLogLoadID
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 40
			GOTO 	ERRORHANDLER
		END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Track Changes Logic: sp_TrackChanges_Belcan_P01_Payroll_NEW', 1

	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0
UPDATE	DO
SET		[FirstName] = 	P.[FirstName],
		[LastName]	=	P.[LastName]
FROM	DataOutBelcanP01Payroll1 AS DO
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	DO.[mapJobsID]
									AND	P.[PersonsID]	=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 40
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'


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
			WHEN 10 THEN 'Error There was a Problem DataOut stored procedure.'
			WHEN 20 THEN 'Error There was a Problem with Conversions.'
			WHEN 30 THEN 'Error There was a Problem with Business Rules'
			WHEN 40 THEN 'Error There was a Problem with Setting COBRA flags'
			WHEN 50 THEN 'Error There was a Problem with Zero PAD'
			ELSE 'General Error at ' + cast(@intError as varchar)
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
