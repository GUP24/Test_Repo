create procedure stage.sp_DATAOUT_Belcan_P01_Payroll 
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :	This Proc will extract the Belcan P01 Payroll data


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			11/19/2002

History:	Hung Bui			11/19/2002		Created
			Hung Bui			01/16/2003		Modified
												Add CoverageChangeDate
			Hung Bui			03/18/2003		Modified
												Version 1.11
			Thuy Bui			08/15/2003		Modified
												Version 1.19
												Added eeEventsID column
			Thuy Bui			10/07/2003		Modified
												Version 1.9.5
												Date Effective is the max of
													CoverageChangeDate
													ClassDate
													EventDate
												
Notes:		

Sample:

exec 	sp_DATAOUT_Belcan_P01_Payroll 26, 266, -1
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID		int
	DECLARE	@intJobsID 			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 26
	SET @intJobsID 				= 266
	SET @intFileLoadLogID		= -1
*/

--Purge the data for the load
DELETE 	
FROM	DataOutBelcanP01Payroll
WHERE 	mapJobsID = @intJobsID


/************************************************************
--Insert new PERSON Data
************************************************************/
INSERT	INTO DataOutBelcanP01Payroll(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[NumberOfPaychecks],
		[MonthlyPremium],
		[CoverageBeginDate],
		[CoverageEndDate],
		[AuditLogonID],
		[CoverageChangeDate],
		[eeEventsID],
		[ActionCode],
		[StatusCode],
		[EmployerKey],
		[BenefitGroup],
		[EventDate],
		[TerminationDate],
		[PlanID],
		[eeClassID],
		[ProductsID],
		[OptionsID],
		[eeCoverageLevelsID],
		[PayrollDeductionNumber],
		[EmployeeDeductionAmount],
		[BenefitNumber],
		[EmployerBenefitAmount],
		[InsuranceVolume],
		[GoalAmount],
		[EmployeeMonthlyCost],
		[EmployerMonthlyCost],
		[DateChanged],
		[TimeChanged],
		[ChangeBy],
		[ChangedEvent],
		[DateRecordCreated],
		[TimeRecordCreated],
		[Misc1],
		[Misc2],
		[Misc3],
		[Misc4],
		[ClassDate],
		[PC_EventDate],
		[Salary1Value],
		[DateOfBirth],
		[SpouseDateOfBirth],
		[AdjustedHireDate],
		[HireDate],
		[FSAGoalAmount],
		[ErrorFlag],
		[ActionFlag]
		)
		(
	SELECT
			P.[mapEmployersID],                                             -- [mapEmployersID]
			P.[mapJobsID],                                                  -- [mapJobsID]
			P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
			-- [RecordID],                                                  -- [RecordID]
			P.[PersonsID],                                                  -- [PersonsID]
			P.[MapperID],                                             		-- [PersonsMapperID]
			Null,			                                                -- [DependentsMapperID]
			P.[MapperID],                                                   -- [MapperID]
			Pay.[NbOfPayChecks],											-- [NumberOfPaychecks],
			PC.[MonthlyPremium],											-- [MonthlyPremium],
			PC.[CoverageBeginDate],											-- [CoverageBeginDate],
			PC.[CoverageEndDate],											-- [CoverageEndDate],
			PC.[AuditLogonID],												-- [AuditLogonID],
			PC.[CoverageChangeDate],										-- [CoverageChangeDate]
			PC.[eeEventID],													-- [eeEventsID],
			Null,			                                                -- [ActionCode]
			CAST(PC.[eeEventID] AS varchar),                                -- [StatusCode]
			P.[EmployerKey], -- [EmployerKey]
			Class.[ClassName],                                              -- [BenefitGroup]
			CAST(PC.[CoverageChangeDate] AS varchar),                       -- [EventDate]
			CAST(PC.[CoverageEndDate] AS varchar),               			-- [TerminationDate]
			Null,			                                                -- [PlanID]
			Class.[EmployerKey],                                 			-- [eeClassID]
			PROD.[EmployerKey],                                             -- [ProductsID]
			OPT.[EmployerKey],                                              -- [OptionsID]
			CAST(PC.[eeCoverageLevelsID] AS varchar),                 		-- [eeCoverageLevelsID]
			Null,			                                                -- [PayrollDeductionNumber]
			[EmployeeDeductionAmount] = 
				CASE PROD.[TaxBasis]	
					WHEN 0 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
					WHEN 1 THEN CONVERT(varchar, PC.[PayPeriodCostPre])		-- [DeductionAmount] Pre  tax
					WHEN 2 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
					ELSE CONVERT(varchar, PC.[PayPeriodCostPre] + 
											PC.[PayPeriodCostPost])			-- [DeductionAmount] Both
				END,	                                                	-- [EmployeeDeductionAmount]
			Null,			                                                -- [BenefitNumber]
			Null,			                                                -- [EmployerBenefitAmount]
			CAST(PC.[Volume] AS varchar),                             		-- [InsuranceVolume]
			CAST(PC.[GoalAmount] AS varchar),                               -- [GoalAmount]
			[MonthlyCost] =
				CASE PROD.[TaxBasis]	
					WHEN 0 THEN CONVERT(varchar, PC.[MonthlyCostPost])		-- [MonthlyCost] Post tax
					WHEN 1 THEN CONVERT(varchar, PC.[MonthlyCostPre])		-- [MonthlyCost] Pre  tax
					WHEN 2 THEN CONVERT(varchar, PC.[MonthlyCostPost])		-- [MonthlyCost] Post tax
					ELSE CONVERT(varchar, PC.[MonthlyCostPre] + 
											PC.[MonthlyCostPost])			-- [MonthlyCost] Both
				END,                                                		-- [EmployeeMonthlyCost]
			Null,			                                                -- [EmployerMonthlyCost]
			CAST(PC.[DataChangeDate] AS varchar),                           -- [DateChanged]
			CAST(PC.[DataChangeDate] AS varchar),                           -- [TimeChanged]
			Null,			                                                -- [ChangeBy]
			Evnt.[EventName],                                               -- [ChangedEvent]
			CAST(GETDATE() AS varchar),                                     -- [DateRecordCreated]
			CAST(GETDATE() AS varchar),                                     -- [TimeRecordCreated]
			Null,			                                                -- [Misc1]
			Null,			                                                -- [Misc2]
			Null,			                                                -- [Misc3]
			Null,			                                                -- [Misc4]
			P.[ClassDate],			                                        -- [ClassDate]
			Null,			                                        		-- [PC_EventDate]
			Sal.[Salary1Value],												-- [Salary1Value]
			P.[DateOfBirth],												-- [DateOfBirth]
			Null,															-- [SpouseDateOfBirth]
			P.[AdjustedHireDate],											-- [AdjustedHireDate]
			P.[HireDate],													-- [HireDate]
			Null,			                                                -- [FSAGoalAmount]
			Null,			                                                -- [ErrorFlag]
			Null			                                                -- [ActionFlag]
	FROM 	Persons45 P 
			INNER JOIN camEmployersLocation AS EL
				ON EL.[EmployersLocationID] = P.[EmployersLocationID]
			INNER JOIN camClasses AS Class
				ON Class.[eeClassID] = P.[eeClassID]
			INNER JOIN PersonCoverage45 PC	
				ON P.PersonsID = PC.PersonsID
			INNER JOIN camProducts PROD 
				ON PC.ProductsID = PROD.ProductsID
			INNER JOIN camOptions OPT 
				ON PC.OptionsID = OPT.OptionsID
				AND PC.ProductsID = OPT.ProductsID
			INNER JOIN cameeCoverageLevels AS CL
				ON CL.[eeCoverageLevelsID] = PC.[eeCoverageLevelsID]
			INNER JOIN cameeEvents AS Evnt
				ON Evnt.[eeEventsID] = PC.[eeEventID]
			INNER JOIN camPayCycle AS Pay
				ON Pay.[PayCycleID] = P.[PayCycleID]
			INNER JOIN PersonSalaryValue45 AS Sal
				ON Sal.[PersonsID] = P.[PersonsID]
	WHERE 	P.mapJobsID = @intJobsID
	AND		EL.[LocationFlag] = 0
	AND		OPT.[OptOutFlag] = 0
)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[EmployerMonthlyCost] = CAST(
										(
										CAST([MonthlyPremium] AS money) - 
										CAST([EmployeeMonthlyCost] AS money)
										)
									 	AS varchar)
FROM	DataOutBelcanP01Payroll AS DO
WHERE 	mapJobsID = @intJobsID
AND		[ProductsID] NOT IN ('19', '20')


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[EmployerBenefitAmount] = CAST(
										(
										CAST([EmployerMonthlyCost] AS money) *
										CAST(12 AS money) /
										CAST([NumberOfPaychecks] AS money)
										)
									 	AS varchar)
FROM	DataOutBelcanP01Payroll AS DO
WHERE 	mapJobsID = @intJobsID
AND		[ProductsID] NOT IN ('19', '20')


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


-- PayrollDeductionNumber for Medical and Dental
UPDATE	DO
SET		[PlanID] = BPDN.[BelcanPlanName],
		[PayrollDeductionNumber] = BPDN.[EmployeeDeductionNumber],
		[BenefitNumber] = BPDN.[EmployerBenefitNumber]
FROM	DataOutBelcanP01Payroll AS DO
		INNER JOIN camProducts PROD 
			ON PROD.[EmployerKey] = DO.[ProductsID]
		INNER JOIN carBelcanP01PayrollDeductionNumber AS BPDN
			ON BPDN.[BAFFProductsID] = DO.[ProductsID]
			AND BPDN.[BAFFOptionsID] = DO.[OptionsID]
			AND BPDN.[BAFFCoverageLevelsID] = DO.[eeCoverageLevelsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] IN ('1', '2')								-- Medical and Dental
AND		CHARINDEX(',' + DO.[eeClassID] + ',', BPDN.[BAFFClassID]) > 0


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END


-- PayrollDeductionNumber for NON Medical and Dental
UPDATE	DO
SET		[PlanID] = BPDN.[BelcanPlanName],
		[PayrollDeductionNumber] = BPDN.[EmployeeDeductionNumber],
		[BenefitNumber] = BPDN.[EmployerBenefitNumber]
FROM	DataOutBelcanP01Payroll AS DO
		INNER JOIN camProducts PROD 
			ON PROD.[EmployerKey] = DO.[ProductsID]
		INNER JOIN carBelcanP01PayrollDeductionNumber AS BPDN
			ON BPDN.[BAFFProductsID] = DO.[ProductsID]
			AND BPDN.[BAFFOptionsID] = DO.[OptionsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] NOT IN ('1', '2')							-- Not Medical and Dental
AND		CHARINDEX(',' + DO.[eeClassID] + ',', BPDN.[BAFFClassID]) > 0


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END


-- FSA Goal Amount
UPDATE	DO1
SET		[FSAGoalAmount] = DO2.[GoalAmount]
FROM	DataOutBelcanP01Payroll AS DO1
		INNER JOIN DataOutBelcanP01Payroll AS DO2
			ON DO2.[MapperID] = DO1.[MapperID]
WHERE 	DO1.[mapJobsID] = @intJobsID
AND		DO1.[ProductsID] NOT IN ('19', '20')
AND		DO2.[ProductsID] = '19'


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 7
		GOTO 	ERRORHANDLER
	END


-- Spouse Date of Birth
UPDATE	DO
SET		[SpouseDateOfBirth] = D.[DateOfBirth]
FROM	DataOutBelcanP01Payroll AS DO
		INNER JOIN Dependents45 AS D
			ON D.[PersonsID] = DO.[PersonsID]
			
WHERE 	DO.[mapJobsID] = @intJobsID
AND		D.[eeDependentRelationID] = 2


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 8
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOutBelcanP01Payroll Extract.'
			WHEN 2 THEN 'Error There was a Problem Update EmployerMonthlyCost data.'
			WHEN 3 THEN 'Error There was a Problem Update EmployerBenefitAmount data.'
			WHEN 4 THEN 'Error There was a Problem Update BenefitGroup data.'
			WHEN 5 THEN 'Error There was a Problem Update PayrollDeductionNumber for Medical and Dental data.'
			WHEN 6 THEN 'Error There was a Problem Update PayrollDeductionNumber for NON Medical and Dental data.'
			WHEN 7 THEN 'Error There was a Problem Update FSA Goal Amount.'
			WHEN 8 THEN 'Error There was a Problem Update Spouse Date of Birth.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
