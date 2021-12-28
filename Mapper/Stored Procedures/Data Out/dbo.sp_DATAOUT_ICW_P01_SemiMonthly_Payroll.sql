create procedure stage.sp_DATAOUT_ICW_P01_SemiMonthly_Payroll
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutICWP01Payroll table

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Hung Bui	Created		01/07/2003
			Hung Bui	Modified	01/14/2003
									Use Coverage Begin Date or 01/01/2003, whichever is greater 
									(mm/dd/yyyy format)
									For ProductID 14, 16, and/or 18, use the most recent 
									Coverage Begin Date of the three or 01/01/2003, whichever is greater
			Hung Bui	Modified	01/15/2003
									Version 1.6. Remove RecordType and add NFill column
			Hung Bui	Modified	01/20/2003
									Version 1.7. More changes
			Hung Bui	Modified	02/25/2003
									Version 1.8. More changes
			Hung Bui	Modified	03/21/2003
									Version 1.9. More changes
			Hung Bui	Modified	04/08/2003
									Version 1.10. More changes
			Hung Bui	Modified	06/12/2003
									Version 1.11. More changes
			Thuy Bui	Modified	08/12/2003
									Correcting Bugs14
			Thuy Bui	Modified	01/06/2004
									Version 2004.03
			Thuy Bui	Modified	01/09/2004
									Version 2004.03
									6.3.3 Do not pull terminate employee
			Thuy Bui	Modified	02/26/2004
									Version 2004.10
									Column J Skip Re-calc code for FSA & DSA
									Added LastName and FirstName
			Thuy Bui	Modified	05/18/2004
									Version 2004.13
									Details:  Changed effective date logic for Product 13 and logic to pull product 13 
									only for new hires and change in dependents
			Thuy Bui	Modified	06/21/2004
									Version 2004.14
									ENEECostPerPay for Product 19 & 20
			Thuy Bui	Modified	06/23/2005	Need to join on mapJobsID
			
			RCollins	Modified	01/05/2007	TD #2045 and ITG #46912
									New Flex Codes for 2007 support - Added Location to DO table
									
			Gopala		Modified	03/30/2007  TD #2227
									New Options added to Prod 1 per TD.
									Include retirees (classID = 6)
									
			RCollins	Modified	05/14/2007  TD #2227
									Removed code erroring out retirees (ErrorFlag 6)
									
			Gopala		Modified	01/07/2008 TD #2790
									Modified logic for ProductPlanStartDate to include 01/01 + Current Year (@varYearBeginDate)
									Modified logic to use @varYearBeginDate for CoverageBeginDate.
									
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	
	SET @intEmployersID 		= 25
	SET @intJobsID 				= 333
	SET	@intFileLoadLogID		= -1
*/


SET ANSI_WARNINGS OFF
SET NOCOUNT ON

--TD #2790
DECLARE @varYearBeginDate varchar(20)
SET @varYearBeginDate = '01/01/' + CAST(DATEPART(YEAR,GETDATE()) as VARCHAR(20))


-- Delete the DataOutICWP01Payroll Table
DELETE	
FROM	DataOutICWP01Payroll
WHERE	mapJobsID = @intJobsID


/************************************************************
-- Insert new Data
************************************************************/
INSERT	INTO DataOutICWP01Payroll(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[ProductsID],
		[OptionsID],
		[ClassID],
		[eeCoverageLevelsID],
		[Volume],
		[PayPeriodCostPre],
		[PayPeriodCostPost],
		[State],
		[DependentsCount],
		[OptionsID14],
		[OptionsID16],
		[OptionsID18],
		[ProductPlanStartDate],
		[GoalAmount],
		[EmployeeSSN],
		[CoverageBeginDate],
		[CoverageEndDate],
		[Code],
		[CoverageLevel],
		[Basis],
		[CostAnnual],
		[CostPerPay],
		[EEBasis],
		[PreCalc],
		[EELASTNAME],
		[EEFIRSTNAME],
		[CoverageChangeDate],
		[EventDate],
		[ErrorFlag],
		[ActionFlag],
		[Location]
		)
		(
		SELECT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                   -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                             		-- [PersonsMapperID]
				Null,                                         					-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				PROD.[EmployerKey],                                             -- [ProductsID]
				OPT.[EmployerKey],                                              -- [OptionsID]
				CLASS.[EmployerKey],                                            -- [ClassID]
				PC.[eeCoverageLevelsID],                                        -- [eeCoverageLevelsID]
				PC.[Volume],													-- [Volume]
				PC.[PayPeriodCostPre],											-- [PayPeriodCostPre]
				PC.[PayPeriodCostPost],											-- [PayPeriodCostPost]
				P.[State],														-- [State]
				[DependentsCount] =
					(
					SELECT	COUNT(DependentsID)
					FROM	Dependents45
					WHERE	[mapJobsID] = @intJobsID
					AND		[PersonsID] = P.[PersonsID]
					AND		[IsBeneficiary] IN (2, 3)							-- Non Beneficiary
					),															-- [DependentsCount]
				Null,                                         					-- [OptionsID14],
				Null,                                         					-- [OptionsID16],
				Null,                                         					-- [OptionsID18],
				-- PROD.[ProductPlanStartDate],									-- [ProductPlanStartDate],
--				'01/01/2007',													-- [ProductPlanStartDate],
				@varYearBeginDate,													-- [ProductPlanStartDate],
				PC.[GoalAmount],												-- [GoalAmount],
				P.[SSN],                                                		-- [EmployeeSSN]
				PC.[CoverageBeginDate],                                         -- [CoverageBeginDate]
				PC.[CoverageEndDate],                                           -- [CoverageEndDate]
				Null,                                         					-- [Code]
				Null,                                         					-- [CoverageLevel]
				Null,                                         					-- [Basis]
				[CostAnnual] =
					CASE
						WHEN CAST(PROD.[EmployerKey] AS int) IN (19, 20) THEN
							CASE
								WHEN CAST(OPT.[EmployerKey] AS int) = 1 THEN '-' + CAST(PC.[GoalAmount] AS varchar)
								WHEN CAST(OPT.[EmployerKey] AS int) = 99 THEN NULL
								ELSE '0'
							END
						ELSE '0'
					END,                                         				-- [CostAnnual]
				'0',                                         					-- [CostPerPay]
				Null,                                         					-- [EEBasis]
				'N',                                                 			-- [PreCalc]
				P.[LastName],													-- [EELASTNAME],
				P.[FirstName],													-- [EEFIRSTNAME],
				PC.[CoverageChangeDate],                                        -- [CoverageChangeDate]
				PC.[EventDate],                                        			-- [EventDate]
				Null,                                         					-- [ErrorFlag]
				Null,                                         					-- [ActionFlag]
				EL.[EmployerKey]												-- [Location]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL	ON 	CEL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
														AND	CEL.[EmployersID] 			= 	P.[EmployersID]
														AND	CEL.[LocationFlag] 			= 	0
				INNER JOIN PersonCoverage45 AS PC		ON 	PC.[mapJobsID]				= 	P.[mapJobsID]
														AND	PC.[EmployersID] 			= 	P.[EmployersID]
														AND	PC.[PersonsID]				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
														AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
														AND	CAST(PROD.[EmployerKey] AS int) IN (1, 2, 5, 6, 7, 8, 10, 11, 13, 14, 16, 17, 18, 19, 20, 30, 40, 42, 74)
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
														AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
				INNER JOIN camClasses AS CLASS			ON 	CLASS.[EmployersID] 		= 	P.[EmployersID]
														AND	CLASS.[eeClassID] 			= 	P.[eeClassID]
--														AND CLASS.[eeClassID] not in ('3','6') -- exclude terms and retirees
														AND CLASS.[eeClassID] not in ('3') -- exclude terms only
				INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
														AND	EL.[EmployersLocationID]	= 	P.[EmployersLocationID]
		WHERE 	P.[mapJobsID] = @intJobsID
		AND		P.[TerminationDate] IS NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new Data for Employee coverage for Supplemental Life products only (ICW)
************************************************************/
INSERT	INTO DataOutICWP01Payroll(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[ProductsID],
		[OptionsID],
		[ClassID],
		[eeCoverageLevelsID],
		[Volume],
		[PayPeriodCostPre],
		[PayPeriodCostPost],
		[State],
		[DependentsCount],
		[OptionsID14],
		[OptionsID16],
		[OptionsID18],
		[ProductPlanStartDate],
		[GoalAmount],
		[EmployeeSSN],
		[CoverageBeginDate],
		[CoverageEndDate],
		[Code],
		[CoverageLevel],
		[Basis],
		[CostAnnual],
		[CostPerPay],
		[EEBasis],
		[PreCalc],
		[EELASTNAME],
		[EEFIRSTNAME],
		[CoverageChangeDate],
		[EventDate],
		[ErrorFlag],
		[ActionFlag],
		[Location]
		)
		(
		SELECT	DISTINCT
				DO.[mapEmployersID],                                            -- [mapEmployersID]
				DO.[mapJobsID],                                                 -- [mapJobsID]
				DO.[mapFileLoadLogID],                                          -- [mapFileLoadLogID]
				-- [RecordID],                                                  -- [RecordID]
				DO.[PersonsID],                                                 -- [PersonsID]
				DO.[PersonsMapperID],                                           -- [PersonsMapperID]
				Null,                                         					-- [DependentsMapperID]
				DO.[MapperID],                                                  -- [MapperID]
				'ICW',                                         					-- [ProductsID]
				Null,                                         					-- [OptionsID]
				DO.[ClassID],                                     				-- [ClassID]
				Null,                                         					-- [eeCoverageLevelsID]
				[Volume] =
					(
					SELECT	SUM(CAST([Volume] AS float))
					FROM	DataOutICWP01Payroll
					WHERE	[mapJobsID] = @intJobsID
					AND		[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('14', '16', '18')
					),                                        					-- [Volume]
				[PayPeriodCostPre] =
					(
					SELECT	SUM(CAST([PayPeriodCostPre] AS float))
					FROM	DataOutICWP01Payroll
					WHERE	[mapJobsID] = @intJobsID
					AND		[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('14', '16', '18')
					),                                        					-- [PayPeriodCostPre]
				[PayPeriodCostPost] =
					(
					SELECT	SUM(CAST([PayPeriodCostPost] AS float))
					FROM	DataOutICWP01Payroll
					WHERE	[mapJobsID] = @intJobsID
					AND		[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('14', '16', '18')
					),                                        					-- [PayPeriodCostPost]
				DO.[State],                                         			-- [State]
				Null,                                         					-- [DependentsCount]
				Null,                                         					-- [OptionsID14],
				Null,                                         					-- [OptionsID16],
				Null,                                         					-- [OptionsID18],
/*				[ProductPlanStartDate] =
					(
					SELECT	MAX([ProductPlanStartDate])
					FROM	DataOutICWP01Payroll
					WHERE	[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('14', '16', '18')
					AND		[ProductPlanStartDate] IS NOT NULL
					),															-- [ProductPlanStartDate],	*/
--				'01/01/2007',													-- [ProductPlanStartDate],
				@varYearBeginDate,												-- [ProductPlanStartDate],
				[GoalAmount] =
					(
					SELECT	SUM(CAST([GoalAmount] AS float))
					FROM	DataOutICWP01Payroll
					WHERE	[mapJobsID] = @intJobsID
					AND		[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('14', '16', '18')
					),                                        					-- [GoalAmount]
				DO.[EmployeeSSN],                                               -- [EmployeeSSN]
				Null,															-- [CoverageBeginDate]
				Null,                                         					-- [CoverageEndDate]
				Null,                                         					-- [Code]
				Null,                                         					-- [CoverageLevel]
				Null,                                         					-- [Basis]
				'0',                                         					-- [CostAnnual]
				'0',                                         					-- [CostPerPay]
				Null,                                         					-- [EEBasis]
				'N',                                                 			-- [PreCalc]
				DO.[EELASTNAME],												-- [EELASTNAME],
				DO.[EEFIRSTNAME],												-- [EEFIRSTNAME],
				[CoverageChangeDate] =
					(
					SELECT	MAX([CoverageChangeDate])
					FROM	DataOutICWP01Payroll
					WHERE	[mapJobsID] = @intJobsID
					AND		[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('14', '16', '18')
					AND		[CoverageChangeDate] IS NOT NULL
					),                                        					-- [CoverageChangeDate]
				[EventDate] =
					(
					SELECT	MAX([EventDate])
					FROM	DataOutICWP01Payroll
					WHERE	[mapJobsID] = @intJobsID
					AND		[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('14', '16', '18')
					AND		[EventDate] IS NOT NULL
					),                                        					-- [EventDate]
				Null,                                         					-- [ErrorFlag]
				Null,                                         					-- [ActionFlag]
				DO.[Location]                                         			-- [Location]
		FROM 	DataOutICWP01Payroll AS DO
		WHERE 	DO.[mapJobsID] = @intJobsID
		AND		DO.[ProductsID] IN ('14', '16', '18')
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END

/************************************************************
-- Insert new Data for Employee coverage for Supplemental Life products only (AAI)
************************************************************/
INSERT	INTO DataOutICWP01Payroll(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[ProductsID],
		[OptionsID],
		[ClassID],
		[eeCoverageLevelsID],
		[Volume],
		[PayPeriodCostPre],
		[PayPeriodCostPost],
		[State],
		[DependentsCount],
		[OptionsID14],
		[OptionsID16],
		[OptionsID18],
		[ProductPlanStartDate],
		[GoalAmount],
		[EmployeeSSN],
		[CoverageBeginDate],
		[CoverageEndDate],
		[Code],
		[CoverageLevel],
		[Basis],
		[CostAnnual],
		[CostPerPay],
		[EEBasis],
		[PreCalc],
		[EELASTNAME],
		[EEFIRSTNAME],
		[CoverageChangeDate],
		[EventDate],
		[ErrorFlag],
		[ActionFlag],
		[Location]
		)
		(
		SELECT	DISTINCT
				DO.[mapEmployersID],                                       -- [mapEmployersID]
				DO.[mapJobsID],                                                 -- [mapJobsID]
				DO.[mapFileLoadLogID],                                          -- [mapFileLoadLogID]
				-- [RecordID],                                                  -- [RecordID]
				DO.[PersonsID],                                                 -- [PersonsID]
				DO.[PersonsMapperID],                                           -- [PersonsMapperID]
				Null,                                         					-- [DependentsMapperID]
				DO.[MapperID],                                                  -- [MapperID]
				'AAI',                                         					-- [ProductsID]
				Null,                                         					-- [OptionsID]
				DO.[ClassID],                                     				-- [ClassID]
				Null,                                         					-- [eeCoverageLevelsID]
				[Volume] =
					(
					SELECT	SUM(CAST([Volume] AS float))
					FROM	DataOutICWP01Payroll
					WHERE	[mapJobsID] = @intJobsID
					AND		[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('40', '42', '74')
					),                                        					-- [Volume]
				[PayPeriodCostPre] =
					(
					SELECT	SUM(CAST([PayPeriodCostPre] AS float))
					FROM	DataOutICWP01Payroll
					WHERE	[mapJobsID] = @intJobsID
					AND		[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('40', '42', '74')
					),                                        					-- [PayPeriodCostPre]
				[PayPeriodCostPost] =
					(
					SELECT	SUM(CAST([PayPeriodCostPost] AS float))
					FROM	DataOutICWP01Payroll
					WHERE	[mapJobsID] = @intJobsID
					AND		[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('40', '42', '74')
					),                                        					-- [PayPeriodCostPost]
				DO.[State],                                         			-- [State]
				Null,                                         					-- [DependentsCount]
				Null,                                         					-- [OptionsID14],
				Null,                                         					-- [OptionsID16],
				Null,                                         					-- [OptionsID18],
/*				[ProductPlanStartDate] =
					(
					SELECT	MAX([ProductPlanStartDate])
					FROM	DataOutICWP01Payroll
					WHERE	[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('40', '42', '74')
					AND		[ProductPlanStartDate] IS NOT NULL
					),															-- [ProductPlanStartDate],	*/
--				'01/01/2007',													-- [ProductPlanStartDate],
				@varYearBeginDate,												-- [ProductPlanStartDate],
				[GoalAmount] =
					(
					SELECT	SUM(CAST([GoalAmount] AS float))
					FROM	DataOutICWP01Payroll
					WHERE	[mapJobsID] = @intJobsID
					AND		[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('40', '42', '74')
					),                                        					-- [GoalAmount]
				DO.[EmployeeSSN],                                               -- [EmployeeSSN]
				Null,															-- [CoverageBeginDate]
				Null,                                         					-- [CoverageEndDate]
				Null,                                         					-- [Code]
				Null,                                         					-- [CoverageLevel]
				Null,                                         					-- [Basis]
				'0',                                         					-- [CostAnnual]
				'0',                                         					-- [CostPerPay]
				Null,                                         					-- [EEBasis]
				'N',                                                 			-- [PreCalc]
				DO.[EELASTNAME],												-- [EELASTNAME],
				DO.[EEFIRSTNAME],												-- [EEFIRSTNAME],
				[CoverageChangeDate] =
					(
					SELECT	MAX([CoverageChangeDate])
					FROM	DataOutICWP01Payroll
					WHERE	[mapJobsID] = @intJobsID
					AND		[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('40', '42', '74')
					AND		[CoverageChangeDate] IS NOT NULL
					),                                        					-- [CoverageChangeDate]
				[EventDate] =
					(
					SELECT	MAX([EventDate])
					FROM	DataOutICWP01Payroll
					WHERE	[mapJobsID] = @intJobsID
					AND		[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('40', '42', '74')
					AND		[EventDate] IS NOT NULL
					),                                        					-- [EventDate]
				Null,                                         					-- [ErrorFlag]
				Null,                                         					-- [ActionFlag]
				DO.[Location]                                         			-- [Location]                                         					-- [ActionFlag]
		FROM 	DataOutICWP01Payroll AS DO
		WHERE 	DO.[mapJobsID] = @intJobsID
		AND		DO.[ProductsID] IN ('40', '42', '74')
		)

/************************************************************
-- Insert new Data for Employee coverage for Supplemental ADD products only (ADD)
************************************************************/
INSERT	INTO DataOutICWP01Payroll(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[ProductsID],
		[OptionsID],
		[ClassID],
		[eeCoverageLevelsID],
		[Volume],
		[PayPeriodCostPre],
		[PayPeriodCostPost],
		[State],
		[DependentsCount],
		[OptionsID14],
		[OptionsID16],
		[OptionsID18],
		[ProductPlanStartDate],
		[GoalAmount],
		[EmployeeSSN],
		[CoverageBeginDate],
		[CoverageEndDate],
		[Code],
		[CoverageLevel],
		[Basis],
		[CostAnnual],
		[CostPerPay],
		[EEBasis],
		[PreCalc],
		[EELASTNAME],
		[EEFIRSTNAME],
		[CoverageChangeDate],
		[EventDate],
		[ErrorFlag],
		[ActionFlag],
		[Location]
		)
		(
		SELECT	DISTINCT
				DO.[mapEmployersID],                                            -- [mapEmployersID]
				DO.[mapJobsID],                                                 -- [mapJobsID]
				DO.[mapFileLoadLogID],                                          -- [mapFileLoadLogID]
				-- [RecordID],                                                  -- [RecordID]
				DO.[PersonsID],                                                 -- [PersonsID]
				DO.[PersonsMapperID],                                           -- [PersonsMapperID]
				Null,                                         					-- [DependentsMapperID]
				DO.[MapperID],                                                  -- [MapperID]
				'ADD',                                         					-- [ProductsID]
				Null,                                         					-- [OptionsID]
				DO.[ClassID],                                     				-- [ClassID]
				Null,                                         					-- [eeCoverageLevelsID]
				[Volume] =
					(
					SELECT	SUM(CAST([Volume] AS float))
					FROM	DataOutICWP01Payroll
					WHERE	[mapJobsID] = @intJobsID
					AND		[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('7', '10', '11')
					),                                        					-- [Volume]
				[PayPeriodCostPre] =
					(
					SELECT	SUM(CAST([PayPeriodCostPre] AS float))
					FROM	DataOutICWP01Payroll
					WHERE	[mapJobsID] = @intJobsID
					AND		[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('7', '10', '11')
					),                                        					-- [PayPeriodCostPre]
				[PayPeriodCostPost] =
					(
					SELECT	SUM(CAST([PayPeriodCostPost] AS float))
					FROM	DataOutICWP01Payroll
					WHERE	[mapJobsID] = @intJobsID
					AND		[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('7', '10', '11')
					),                                        					-- [PayPeriodCostPost]
				DO.[State],                                         			-- [State]
				Null,                                         					-- [DependentsCount]
				Null,                                         					-- [OptionsID14],
				Null,                                         					-- [OptionsID16],
				Null,                                         					-- [OptionsID18],
/*				[ProductPlanStartDate] =
					(
					SELECT	MAX([ProductPlanStartDate])
					FROM	DataOutICWP01Payroll
					WHERE	[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('40', '42', '74')
					AND		[ProductPlanStartDate] IS NOT NULL
					),															-- [ProductPlanStartDate],	*/
--				'01/01/2007',													-- [ProductPlanStartDate],
				@varYearBeginDate,												-- [ProductPlanStartDate],
				[GoalAmount] =
					(
					SELECT	SUM(CAST([GoalAmount] AS float))
					FROM	DataOutICWP01Payroll
					WHERE	[mapJobsID] = @intJobsID
					AND		[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('7', '10', '11')
					),                                        					-- [GoalAmount]
				DO.[EmployeeSSN],                                               -- [EmployeeSSN]
				Null,															-- [CoverageBeginDate]
				Null,                                         					-- [CoverageEndDate]
				Null,                                         					-- [Code]
				Null,                                         					-- [CoverageLevel]
				Null,                                         					-- [Basis]
				'0',                                         					-- [CostAnnual]
				'0',                                         					-- [CostPerPay]
				Null,                                         					-- [EEBasis]
				'N',                                                 			-- [PreCalc]
				DO.[EELASTNAME],												-- [EELASTNAME],
				DO.[EEFIRSTNAME],												-- [EEFIRSTNAME],
				[CoverageChangeDate] =
					(
					SELECT	MAX([CoverageChangeDate])
					FROM	DataOutICWP01Payroll
					WHERE	[mapJobsID] = @intJobsID
					AND		[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('7', '10', '11')
					AND		[CoverageChangeDate] IS NOT NULL
					),                                        					-- [CoverageChangeDate]
				[EventDate] =
					(
					SELECT	MAX([EventDate])
					FROM	DataOutICWP01Payroll
					WHERE	[mapJobsID] = @intJobsID
					AND		[PersonsID] = DO.[PersonsID]
					AND		[ProductsID] IN ('7', '10', '11')
					AND		[EventDate] IS NOT NULL
					),                                        					-- [EventDate]
				Null,                                         					-- [ErrorFlag]
				Null,                                         					-- [ActionFlag]
				DO.[Location]                                         			-- [Location]                                         					-- [ActionFlag]
		FROM 	DataOutICWP01Payroll AS DO
		WHERE 	DO.[mapJobsID] = @intJobsID
		AND		DO.[ProductsID] IN ('7', '10', '11')
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END

------
/************************************************************
-- Update Supplemental Life data
************************************************************/
/*
UPDATE	DO
SET		[CoverageEndDate] = '01/01/1900'
FROM	DataOutICWP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductsID] = 'SLF'
AND		[CoverageEndDate] IS NULL
*/


-- CoverageBeginDate and CoverageEndDate
UPDATE	DO
SET		[CoverageBeginDate] = 
			(
			SELECT	MAX(CAST(ISNULL([CoverageBeginDate], '') AS datetime))
			FROM	DataOutICWP01Payroll
			WHERE	mapJobsID = @intJobsID
			AND		[CoverageBeginDate] IS NOT NULL
			AND		[PersonsID] = DO.[PersonsID]
			AND		[ProductsID] IN ('14', '16', '18', '40', '42', '74', '7', '10', '11')
			),
		[CoverageEndDate] = 
			(
			SELECT	MAX(CAST(ISNULL([CoverageEndDate], '') AS datetime))
			FROM	DataOutICWP01Payroll
			WHERE	mapJobsID = @intJobsID
			AND		[CoverageEndDate] IS NOT NULL
			AND		[PersonsID] = DO.[PersonsID]
			AND		[ProductsID] IN ('14', '16', '18', '40', '42', '74', '7', '10', '11')
			),
		[CoverageChangeDate] = 
			(
			SELECT	MAX(CAST(ISNULL([CoverageChangeDate], '') AS datetime))
			FROM	DataOutICWP01Payroll
			WHERE	mapJobsID = @intJobsID
			AND		[CoverageChangeDate] IS NOT NULL
			AND		[PersonsID] = DO.[PersonsID]
			AND		[ProductsID] IN ('14', '16', '18', '40', '42', '74', '7', '10', '11')
			),
		[EventDate] = 
			(
			SELECT	MAX(CAST(ISNULL([EventDate], '') AS datetime))
			FROM	DataOutICWP01Payroll
			WHERE	mapJobsID = @intJobsID
			AND		[EventDate] IS NOT NULL
			AND		[PersonsID] = DO.[PersonsID]
			AND		[ProductsID] IN ('14', '16', '18', '40', '42', '74', '7', '10', '11')
			)
FROM	DataOutICWP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductsID] IN ('ICW', 'AAI', 'ADD')


-- OptionsID for Products 14
UPDATE	DO
SET		[OptionsID14] = OPT.[EmployerKey]
FROM	DataOutICWP01Payroll AS DO
		INNER JOIN PersonCoverage45 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
											AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductsID] = 'ICW'
AND		PROD.[EmployerKey] = '14'


-- OptionsID for Products 16
UPDATE	DO
SET		[OptionsID16] = OPT.[EmployerKey]
FROM	DataOutICWP01Payroll AS DO
		INNER JOIN PersonCoverage45 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
											AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductsID] = 'ICW'
AND		PROD.[EmployerKey] = '16'


-- OptionsID for Products 18
UPDATE	DO
SET		[OptionsID18] = OPT.[EmployerKey]
FROM	DataOutICWP01Payroll AS DO
		INNER JOIN PersonCoverage45 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
											AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductsID] = 'ICW'
AND		PROD.[EmployerKey] = '18'

-- OptionsID for Products 40
UPDATE	DO
SET		[OptionsID14] = OPT.[EmployerKey]
FROM	DataOutICWP01Payroll AS DO
		INNER JOIN PersonCoverage45 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
											AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductsID] = 'AAI'
AND		PROD.[EmployerKey] = '40'


-- OptionsID for Products 42
UPDATE	DO
SET		[OptionsID16] = OPT.[EmployerKey]
FROM	DataOutICWP01Payroll AS DO
		INNER JOIN PersonCoverage45 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
											AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductsID] = 'AAI'
AND		PROD.[EmployerKey] = '42'


-- OptionsID for Products 74
UPDATE	DO
SET		[OptionsID18] = OPT.[EmployerKey]
FROM	DataOutICWP01Payroll AS DO
		INNER JOIN PersonCoverage45 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
											AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductsID] = 'AAI'
AND		PROD.[EmployerKey] = '74'

-- OptionsID for Products 7
UPDATE	DO
SET		[OptionsID14] = OPT.[EmployerKey]
FROM	DataOutICWP01Payroll AS DO
		INNER JOIN PersonCoverage45 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
											AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductsID] = 'ADD'
AND		PROD.[EmployerKey] = '7'


-- OptionsID for Products 10
UPDATE	DO
SET		[OptionsID16] = OPT.[EmployerKey]
FROM	DataOutICWP01Payroll AS DO
		INNER JOIN PersonCoverage45 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
											AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductsID] = 'ADD'
AND		PROD.[EmployerKey] = '10'


-- OptionsID for Products 11
UPDATE	DO
SET		[OptionsID18] = OPT.[EmployerKey]
FROM	DataOutICWP01Payroll AS DO
		INNER JOIN PersonCoverage45 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
											AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductsID] = 'ADD'
AND		PROD.[EmployerKey] = '11'

-- Volume
/*
UPDATE	DO
SET		[Volume] = 
			(
			SELECT	SUM(CAST([Volume] AS float))
			FROM	DataOutICWP01Payroll
			WHERE	mapJobsID = @intJobsID
			AND		[PersonsID] = DO.[PersonsID]
			AND		[ProductsID] IN ('14', '16', '18')
			)
FROM	DataOutICWP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductsID] = 'SLF'
AND		
		(
		CAST(DO.[OptionsID14] AS int) IN (1, 2) OR
		CAST(DO.[OptionsID16] AS int) IN (1, 2) OR
		CAST(DO.[OptionsID18] AS int) = 1
		)
*/


/************************************************************
		Err records that have ProductsID = 5, 6, 8, 13, 19, 20, or 30 and OptionsID = 99
************************************************************/
-- TNB 20030106 CODECHANGE
-- We're now sending waived records
/*
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutICWP01Payroll AS DO
WHERE	mapJobsID = @intJobsID
AND		[ProductsID] IN ('5', '6', '8', '13', '19', '20', '30')
AND		[OptionsID] = '99'
*/

/************************************************************
-- Err records that have ProductsID = 14, 16, 17, 18 '40', '42', '74'
************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductsID] IN ('14', '16', '17', '18','40', '42', '74', '7', '10', '11')


/**************************************************************
-- Err records that have ProductsID = 5 and OptionsID <> 3,5
**************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 3
FROM	DataOutICWP01Payroll AS DO
WHERE	mapJobsID = @intJobsID
AND		[ProductsID] = '5'
AND		[OptionsID] not in ('3', '5')


/************************************************************
-- Err records that have ProductsID = 1 and options not in ISD (TD #2227)
************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 4
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductsID] IN ('1')
--AND		[OptionsID] NOT IN ('9','44','45','46','47','57','58','59','60','70','71','99')
AND		[OptionsID] NOT IN ('9','16','44','45','46','47','48','49','50','51','52','53','54',
        '55','56','57','58','59','60','61','62','63','64','65','66','67','68','69','70','71','73','74','99')


/************************************************************
-- Err records that have ProductsID = 2 and options not in ISD
************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 4
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductsID] IN ('2')
AND		[OptionsID] NOT IN ('4','5','6','7','99')

/************************************************************
-- Err records that have ProductsID = 2 and options not in ISD
************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 4
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductsID] IN ('2')
AND		[OptionsID] NOT IN ('4','5','6','7','99')


/************************************************************
-- Err records that have ProductsID = 5 and options not in ISD
************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 4
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductsID] IN ('5')
AND		[OptionsID] NOT IN ('3','5')

/************************************************************
-- Err records that have ProductsID = 6 and options not in ISD
************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 4
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductsID] IN ('6')
AND		[OptionsID] NOT IN ('1','2')
/************************************************************
-- Err records that have ProductsID = 7 10 11 19 20 42 and options not in ISD
************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 4
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductsID] IN ('7','10','11','19','20','42')
AND		[OptionsID] NOT IN ('1','99')
/************************************************************
-- Err records that have ProductsID = 8 and options not in ISD
************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 4
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductsID] IN ('8')
AND		[OptionsID] NOT IN ('3','4','99')
/************************************************************
-- Err records that have ProductsID = 13 and options not in ISD
************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 4
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductsID] IN ('13')
AND		[OptionsID] NOT IN ('12','13','14','15','16','20','21','22','23','24','99')
/************************************************************
-- Err records that have ProductsID = 14 and options not in ISD
************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 4
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductsID] IN ('14')
AND		[OptionsID] NOT IN ('3','4','99')
/************************************************************
-- Err records that have ProductsID = 16 and options not in ISD
************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 4
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductsID] IN ('16')
AND		[OptionsID] NOT IN ('4','5','99')
/************************************************************
-- Err records that have ProductsID = 18 30 and options not in ISD
************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 4
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductsID] IN ('18', '30')
AND		[OptionsID] NOT IN ('2','99')
/************************************************************
-- Err records that have ProductsID = 40 and options not in ISD
************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 4
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductsID] IN ('40')
AND		[OptionsID] NOT IN ('1','2','99')
/************************************************************
-- Err records that have ProductsID = 74 and options not in ISD
************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 4
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductsID] IN ('74')
AND		[OptionsID] NOT IN ('10','15','99')

/************************************************************
-- Err records that all classID = 3 -- part time
************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 5
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ClassID] IN ('3')

/************************************************************
		Err records that have OptionsID14 = 99 and OptionsID16 = 99 and OptionsID18 = 99
************************************************************/
/*
UPDATE	DO
SET		[ErrorFlag] = 4
FROM	DataOutICWP01Payroll AS DO
WHERE	mapJobsID = @intJobsID
AND		[ProductsID] = 'SLF'
AND		[OptionsID14] = '99'
AND		[OptionsID16] = '99'
AND		[OptionsID18] = '99'
*/

/************************************************************
		Err records Retirees (ClassID 6)
		-- TD #2227 -- removed code erroring out Retirees
		-- TD #2227 -- Error out retirees who don't have 
					   medical/vision or dental (prod 1,2)
************************************************************/

UPDATE	DO
SET		[ErrorFlag] = 6
FROM	DataOutICWP01Payroll AS DO
WHERE	mapJobsID = @intJobsID
AND     [ClassID] IN ('6')
AND		[ProductsID] NOT IN ('1','2')

/************************************************************
		Use Coverage Begin Date, Coverage Change Date, or 
		ProductPlanStartDate, whichever is greater
--TD #2790 used 01/01 + Current Year instead of ProductPlanStartDate
************************************************************/
--TD #2790

UPDATE	DO
SET		[CoverageBeginDate] = [dbo].[mapMax3Date](	CAST(ISNULL([CoverageBeginDate], '') AS datetime),
													CAST(ISNULL([CoverageChangeDate], '') AS datetime),
--													CAST(ISNULL([ProductPlanStartDate], '') AS datetime))
													CAST(@varYearBeginDate AS datetime))
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL

/************************************************************
		Cost Annual Only Prod 19 (1) and Prod 20(1)
************************************************************/
UPDATE	DO
SET		[CostAnnual] = 0
FROM	DataOutICWP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		NOT (
			(
				[ProductsID] = '19' AND
				[OptionsID] IN ('1')
			) OR
			(
				[ProductsID] = '20' AND
				[OptionsID] IN ('1')
			)
		)
AND DO.Errorflag is null

/****************************************************************
		CostPerPay for 8, optionsid 3 or 4; 13, optionsid 12 - 24
*****************************************************************/
UPDATE	DO
SET		[CostPerPay] = 0
FROM	DataOutICWP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID

UPDATE	DO
SET		[CostPerPay] = CAST((CAST([PayPeriodCostPre] AS money) + CAST([PayPeriodCostPost] AS money)) AS varchar)
FROM	DataOutICWP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		(
			(
				[ProductsID] = '8' AND
				[OptionsID] IN ('3', '4')
			) OR
			(
				[ProductsID] = '13' AND
				[OptionsID] IN ('12','13','14','15','16','20','21','22','23','24')
			)
		)

/************************************************************
		CostPerPay for 14, 16, and 18, 40, 42, 74, 7, 10, 11
************************************************************/
UPDATE	DO
SET		[CostPerPay] = CAST((CAST([PayPeriodCostPre] AS money) + CAST([PayPeriodCostPost] AS money)) AS varchar)
FROM	DataOutICWP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		[ProductsID] IN ('ICW', 'AAI', 'ADD')


/************************************************************
		CostPerPay for ProductID 19, Option 1; ProductID 20, Options 1
************************************************************/
UPDATE	DO
SET		[CostPerPay] = CAST((CAST([PayPeriodCostPre] AS money) + CAST([PayPeriodCostPost] AS money)) AS varchar)
FROM	DataOutICWP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		(
			(
				[ProductsID] = '19' AND
				[OptionsID] = '1'
			) OR
			(
				[ProductsID] = '20' AND
				[OptionsID] = '1'
			)
		)
		



/************************************************************
		EEBasis
************************************************************/
UPDATE	DO
SET		[EEBasis] = 
			CASE
				WHEN [ProductsID] IN ('1', '2') THEN Null
				WHEN [ProductsID] IN ('5', '6', '8', '13', '14', '16', '18', '40', '74', '42', 'ICW', 'AAI', 'ADD') THEN '.01'
				ELSE '0'
			END
FROM	DataOutICWP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID


/************************************************************
		PreCalc
************************************************************/
UPDATE	DO
SET		[PreCalc] = 
			CASE
				WHEN [ProductsID] IN ('8', '14', '16', '18', '40', '74', '42', 'ICW', 'AAI', 'ADD') THEN 'Y'
				WHEN [ProductsID] = '13' THEN
					CASE
						WHEN [OptionsID] IN ('13', '14', '15', '16', '21','22','23','24') 	THEN 'N'
						WHEN [OptionsID] IN ('12', '20')									THEN 'Y'
					END
				WHEN [ProductsID] = '19' AND [OptionsID] IN ('1') 		THEN 'Y'
				WHEN [ProductsID] = '20' AND [OptionsID] IN ('1') 		THEN 'Y'
				WHEN [ProductsID] = '19' AND [OptionsID] IN ('99') 		THEN 'N'
				WHEN [ProductsID] = '20' AND [OptionsID] IN ('99') 		THEN 'N'
				ELSE 'N'
			END
FROM	DataOutICWP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID


/************************************************************
		For product 13, 
		Use the CoverageBeginDate from the Archive table because
		we need to keep track of the CoverageBeginDate from the
		Archive table, not what is in Campus.
************************************************************/
UPDATE	DO
SET		[CoverageBeginDate] = ADO.[CoverageBeginDate]
FROM	DataOutICWP01Payroll AS DO
		INNER JOIN ArchiveDataOutICWP01Payroll AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
														AND	ADO.[MapperID]		=	DO.[MapperID]
														AND	ADO.[ProductsID]	=	DO.[ProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductsID] = '13'


SET ANSI_WARNINGS ON


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOutICWP01Payroll Extract'
			WHEN 2 THEN 'Error There was a Problem inserting the DataOutICWP01Payroll Supplemental Life'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	SET ANSI_WARNINGS ON
	
	RETURN

go
dba.stagetodbo
go
