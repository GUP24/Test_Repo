CREATE PROCEDURE stage.sp_JobLogic_SDCC_P01_Payroll_2008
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
Purpose :	This Proc will run Job specific logic for the Proprietary 
			Payroll data feed from Campus to SDCC

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		06/14/2006	TD #1277 (BAEDI) and ITG #38250

History:	Richard W Collins		08/21/2006	TD #1277 (BAEDI) and ITG #40483
												Track changes logic completion
												
			Thuy Bui				09/01/2006	TD #1277
												Changed GETDATE() to '10/01/2006' per ISD
												
			Richard W Collins		09/06/2006	TD #1277
												Corrected Track changes logic to prevent 
												records from showing multiple times.
												
			Richard W Collins		09/07/2006	TD #1277 ITG #41987
												ISD 2006.10
												* Changes to Age logic for Product 14 Deduction
												* Changes to logic for sending Product 13
												
												
			Richard W Collins		09/08/2006	TD #1277 ITG #41987
												ISD 2006.11
												* Errored out Accident Products with invalid amounts
												* Added code to insure drop date is never less than Enrollment Date
												
			Richard W Collins		10/02/2006	TD #1693 ITG #43410
												ISD 2006.12
												* Errored out Accident Products with invalid amounts on Old Deduction amounts 
												
			Richard W Collins		10/03/2006	TD #1697, ITG #43410
												Set Change flag when Error 12 is no longer present

			Richard W Collins		10/04/2006	TD #1277, ITG #43410
												Error out invalid termination add-back records without oldClassSubClass
												
			Richard W Collins		10/17/2006	TD #1745, ITG #43410
												Corrected bug in Termination Logic where terms where not dropped from the file
												after the 1st run.
												
			Richard W Collins		10/19/2006	TD #1745, ITG #43410
												Corrected bug where Basic Life Records errored out and then
												added back once Product 1 was elected were not archiving due to the length
												of the ActionFlag field.
												
			Richard W Collins		10/25/2006	TD #1784, ITG #43410
												Corrected bug on Product 14 age calculation to always use
												a fixed date for age comparison
												
			Richard W Collins		11/30/2006	TD #1947, ITG #45938
												Corrected bug in ISD 2006.12
												* Errored out Accident Products with invalid amounts on Old Deduction amounts 
												- need to divide by 100 since these amounts are in the archives without a decimal
												
			Richard W Collins		01/30/2007	TD #2113, ITG #46912
												Added code to error out drop/add pairs where the deduction amounts and
												enrollment stop/start dates match.
												
			Richard W Collins		03/13/2007	TD #1971 ITG #49850
												Added coding to encapulate Employer Contribution records in Reg key for 
												AE file.  Added new mapping for EnrollmentDate Date - use CoverageCostChangeDate
												for VWB products
												
			Richard W Collins		07/17/2007	TD #2418 ITG #58326
												Modified Error logic to remove Product 13, Option 1 for all except
												eeClassID = 82
												Added code to include Product 15
												
			Richard W Collins		07/30/2007	TD #2440 ITG #60402
												New logic for Accident and Life for 07/08
												
			Richard W Collins		09/05/2007	TD #2440 ITG #62383
												New logic for Accident to include TaxFlag
												
															
			Richard W Collins		10/02/2007	TD #2440 ITG #65435
												Added logic to remove Employer Contribution records
												from file when OE Flag = 0
												
												Added further logic to Accident product amount to fix
												0.01 and 8.89
												
			Gopala					07/07/2008	TD #3052 ITG #84364
												Added logic to modify Enrollment Dates and Drop Dates
												
														
			Richard W Collins		08/13/2008	TD #3090 ITG #86536
												Added further logic to drop date for VWB
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 92
SET		@intJobsID 			= 912
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 1


EXEC 	[dbo].[sp_JobLogic_SDCC_P01_Payroll_2008]	@intEmployersID, 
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
DECLARE @varOEFlag				varchar(200)
DECLARE @intOEFlag				int

DECLARE @varEnrollmentDate		varchar(20)
DECLARE @varSuppLifeDate		varchar(20)
DECLARE @dteSuppLifeDate		datetime
/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 92
	SET		@intJobsID 			= 912
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 1
*/


SET NOCOUNT ON

/*************************************************************************
	Get OE Flag from Job Registry
*************************************************************************/

EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'OE_Flag', @varOEFlag OUTPUT

SET @intOEFlag = CAST(ISNULL(@varOEFlag,'0') as int)


/*************************************************************************
	Find Date to compare for determining age in Supp Life Calculations
*************************************************************************/

EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'OE_SuppLifeDate', @varSuppLifeDate OUTPUT


SELECT @dteSuppLifeDate	 = cast(@varSuppLifeDate as datetime)



SET @varStoredProc = 'sp_JobLogic_SDCC_P01_Payroll_2008'

SET @varEnrollmentDate = '10/1/2006'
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
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutSDCCP01Payroll', 'Volume'


/*************************************************************************
		Set Tax Flag for all products based on Enrollment
		in Product BAFF Code 60 (Tax Plan)
*************************************************************************/
SET @varLogMsg = 'Set Tax Flag for all Employees'

--TaxFlag
UPDATE	DO
SET		[TaxFlag] = CASE WHEN OPT.[EmployerKey] = '1' THEN '1' ELSE '2' END
FROM	DataOutSDCCP01Payroll DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]				=	DO.[mapJobsID]
			AND		P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON 		PC.[mapJobsID] 				= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 		PROD.[ProductsID] 			= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON	 	OPT.[ProductsID] 			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]			
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '60'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	


/*************************************************************************
		Update Pay Period Amount - Non Supplemental Life
*************************************************************************/
SET @varLogMsg = 'Update Pay Period Amount - Non Supp Life'

UPDATE	DO
SET		[NewPayPeriodAmount] = PC.[PayPeriodCostPost]
FROM	DataOutSDCCP01Payroll DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]				=	DO.[mapJobsID]
			AND		P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON 		PC.[mapJobsID] 				= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON	 	PROD.[ProductsID] 			= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
		INNER JOIN camOptions AS OPT
			ON 		OPT.[ProductsID]			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]
			AND		OPT.[EmployerKey]			=	DO.[OptionBAFFCode]
		INNER JOIN	carSDCCP01Payroll c
			ON		c.[mapJobsID]				=	DO.[mapJobsID]
			AND		c.[ProductBAFFCode]			= 	DO.[ProductBAFFCode]
			AND		c.[OptionBAFFCode] 			=	DO.[OptionBAFFCode]			
			AND		c.[SendNewDeduction] 		= 	1	
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	
	

/*************************************************************************
	Adjust Deduction amount for Accident and Injury Plan
	Product BAFF Code 23
*************************************************************************/
SET @varLogMsg = 'Adjust Accident and Injury Plan Deduction Amount Adjustment for Plan B Employees' 

UPDATE	DO
SET		[NewPayPeriodAmount] = Cast(Cast([NewPayPeriodAmount] as decimal(18,2)) - 0.01 as varchar)
FROM	DataOutSDCCP01Payroll DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '23'  -- Accident Plan
AND		DO.[BAFFClassID] IN ('5','6','7','10')	-- PLAN B Employees
AND		Cast(DO.[NewPayPeriodAmount] as decimal(18,2)) in (8.90, 23.10) 
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'Adjust Accident and Injury Plan Deduction Amount Adjustment for Plan A Employees' 

UPDATE	DO
SET		[NewPayPeriodAmount] = Cast(Cast([NewPayPeriodAmount] as decimal(18,2)) - 0.01 as varchar)
FROM	DataOutSDCCP01Payroll DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '23'
AND		DO.[BAFFClassID] NOT IN ('5','6','7','10')	-- PLAN A Employees
AND		Cast(DO.[NewPayPeriodAmount] as decimal(18,2)) = 23.10
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
	Accident and Injury Plan Special Logic for NewPayPeriodAmount
	Product BAFF Code 23
*************************************************************************/

SET @varLogMsg = 'Accident and Injury Plan Special Logic for NewPayPeriodAmount'

UPDATE	DO
SET		[NewPayPeriodAmount] = 	CASE 
									WHEN DO.[BAFFClassID] NOT IN ('5', '6', '7', '10') 
										THEN Cast(DO.[NewPayPeriodAmount] as decimal(18,2))
									ELSE 
										(	
											CASE
												WHEN (Cast(DO.[NewPayPeriodAmount] as decimal(18,2)) - 8.89) > 0 
												THEN (Cast(DO.[NewPayPeriodAmount] as decimal(18,2)) - 8.89)
												ELSE 0
											END
										)
								END
FROM	DataOutSDCCP01Payroll DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]				=	DO.[mapJobsID]
			AND		P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON 		PC.[mapJobsID] 				= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON	 	PROD.[ProductsID] 			= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
		INNER JOIN camOptions AS OPT
			ON	 	OPT.[ProductsID]			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]
			AND		OPT.[EmployerKey]			=	DO.[OptionBAFFCode]
		INNER JOIN camClasses AS CL
			ON		CL.[EmployersID]			=	DO.[mapEmployersID]
			AND		CL.[eeClassID]				=	P.[eeClassID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] IN ('23')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************************************
	Accident and Injury Plan Special Logic for NewPayPeriodAmount
	Product BAFF Code 23 - Set Penny to zero
*************************************************************************/
SET @varLogMsg = 'Accident and Injury Plan Special Logic for NewPayPeriodAmount - Penny Logic for amount = 0'

UPDATE	DO
SET		[NewPayPeriodAmount] = '0'
FROM	DataOutSDCCP01Payroll DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[NewPayPeriodAmount] = '0.01'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
	Accident and Injury Plan Special Logic for NewPayPeriodAmount
	Product BAFF Code 23 - Set Penny to zero
*************************************************************************/
SET @varLogMsg = 'Accident and Injury Plan Special Logic for NewPayPeriodAmount - Penny Logic for amount = 8.89'

UPDATE	DO
SET		[NewPayPeriodAmount] = '8.90'
FROM	DataOutSDCCP01Payroll DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[NewPayPeriodAmount] = '8.89'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************************************
		TD #1971 (BAEDI)
		Use CoverageCostChangeDate for VWB Products EnrollmentDate 
*************************************************************************/
SET @varLogMsg = 'Set EffectiveDate = CoverageCostChangeDate for VWB Products'


UPDATE	DO
-- TD #3052
-- SET		[EnrollmentDate] = PC.[CoverageCostChangeDate]
SET		[EnrollmentDate] = dbo.mapMaxDate(PC.[CoverageCostChangeDate], PROD.[ProductPlanStartDate])
FROM	DataOutSDCCP01Payroll DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]				=	DO.[mapJobsID]
			AND		P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON 		PC.[mapJobsID] 				= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON	 	PROD.[ProductsID] 			= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
		INNER JOIN camOptions AS OPT
			ON 	OPT.[ProductsID] 			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]			
		INNER JOIN	carSDCCP01Payroll c
			ON		c.[mapJobsID]				=	DO.[mapJobsID]
			AND		c.[ProductBAFFCode]			= 	DO.[ProductBAFFCode]
			AND		c.[OptionBAFFCode] 			=	DO.[OptionBAFFCode]
			AND		c.[BAFFClassID]				=	DO.[BAFFClassID]
			AND		c.[VWBProduct]				=	1
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	


/*************************************************************************
		Employee Deductions
		Set Current / New Class & SubClass
*************************************************************************/


/*************************************************************************
		Employee Deductions
		Update New/Current Class/SubClass for those products using Coverage Level
		- Medical 
		- Dental
		- Vision
		
		MappingType = 1
*************************************************************************/
SET @varLogMsg = 'Update New/Current Class/SubClass for those products using Coverage Level'

UPDATE	DO
SET		[NewClassSubClass] = c.[CLSUB],
		[EmployerContribution] = '0'
FROM	DataOutSDCCP01Payroll DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]				=	DO.[mapJobsID]
			AND		P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON 		PC.[mapJobsID] 				= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 	PROD.[ProductsID] 			= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
		INNER JOIN camOptions AS OPT
			ON 	OPT.[ProductsID]			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]
			AND		OPT.[EmployerKey]			=	DO.[OptionBAFFCode]
		INNER JOIN	carSDCCP01Payroll c
			ON		c.[mapJobsID]				=	DO.[mapJobsID]
			AND		c.[ProductBAFFCode]			= 	DO.[ProductBAFFCode]
			AND		c.[OptionBAFFCode] 			=	DO.[OptionBAFFCode]
			AND		c.[eeCoverageLevelsID] 		=	DO.[CoverageLevelBAFFCode]
			AND		c.[TaxFlag]					=	DO.[TaxFlag]
			AND		c.[MappingType]				=	1		-- Med, Dent, Vision (Product, Option, CoverageLevel, TaxFlag)
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************************************
		Employee Deductions
		Update New/Current Class/SubClass for those products not using Coverage level or Tax Flag
		- STD (Product 5)
		- LTD (Product 6)
		- Basic Term Life + AD&D (Product 13 or 15)
		- FSA (Product 19)
		- HC FSA (Product 20)
		- Critical Illness (Product 26)
		- ISWL (Product 40)
		- STD/LTD (Product 68)
		
		MappingType = 2
*************************************************************************/
SET @varLogMsg = 'Update New/Current Class/SubClass for those products not using Coverage level or Tax Flag'

UPDATE	DO
SET		[NewClassSubClass] = c.[CLSUB],
		[EmployerContribution] = '0'
FROM	DataOutSDCCP01Payroll DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]				=	DO.[mapJobsID]
			AND		P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON 		PC.[mapJobsID] 				= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 		PROD.[ProductsID] 			= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
		INNER JOIN camOptions AS OPT
			ON 		OPT.[ProductsID]			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]
			AND		OPT.[EmployerKey]			=	DO.[OptionBAFFCode]
		INNER JOIN	carSDCCP01Payroll c
			ON		c.[mapJobsID]				=	DO.[mapJobsID]
			AND		c.[ProductBAFFCode]			= 	DO.[ProductBAFFCode]
			AND		c.[OptionBAFFCode] 			=	DO.[OptionBAFFCode]
			AND		c.[MappingType]				=	2		-- STD, LTD, etc (Product, Option)
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	

/*************************************************************************
		Employee Deductions
		Update New/Current Class/SubClass for those products using BAFF Class ID
		- Accident Plan (Product 23)
		
		MappingType = 3
*************************************************************************/
SET @varLogMsg = 'Update New/Current Class/SubClass for those products using BAFF Class ID'

UPDATE	DO
SET		[NewClassSubClass] = c.[CLSUB],
		[EmployerContribution] = 0	
FROM	DataOutSDCCP01Payroll DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]				=	DO.[mapJobsID]
			AND		P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON 		PC.[mapJobsID] 				= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 		PROD.[ProductsID] 			= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
		INNER JOIN camOptions AS OPT
			ON 		OPT.[ProductsID]			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]
			AND		OPT.[EmployerKey]			=	DO.[OptionBAFFCode]
		INNER JOIN camClasses AS CL
			ON		CL.[eeClassID]				=	P.[eeClassID]
		INNER JOIN	carSDCCP01Payroll c
			ON		c.[mapJobsID]				=	DO.[mapJobsID]
			AND		c.[ProductBAFFCode]			= 	DO.[ProductBAFFCode]
			AND		c.[OptionBAFFCode] 			=	DO.[OptionBAFFCode]
			AND		c.[BAFFClassID]				=	DO.[BAFFClassID]
			AND		c.[DeductionAmount]			=	Cast([NewPayPeriodAmount] as decimal(18,2))
			AND		c.[TaxFlag]					=	DO.[TaxFlag] -- TD #2440 - Modified on 9/5/2007
			AND		c.[MappingType]				=	3		-- Accident (Product, Option, BAFFClass, DeductionAmount)			
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] IN ('23')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	

/*************************************************************************
		Employee Deductions
		Update New/Current Class/SubClass for those products using Volume
		- Supp Life / AD&D Plan B (Product 8)
		- Supp Life / AD&D Plan A (Product 14)
		
		Mapping Type = 4
*************************************************************************/
SET @varLogMsg = 'Update New/Current Class/SubClass for those products using Volume PreTax'

UPDATE	DO
SET		[NewClassSubClass] = c.[CLSUB],
		[EmployerContribution] = '0'
FROM	DataOutSDCCP01Payroll DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]				=	DO.[mapJobsID]
			AND		P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON 		PC.[mapJobsID] 				= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON	 	PROD.[ProductsID] 			= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
		INNER JOIN camOptions AS OPT
			ON 	OPT.[ProductsID]			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]
			AND		OPT.[EmployerKey]			=	DO.[OptionBAFFCode]
		INNER JOIN	carSDCCP01Payroll c
			ON		c.[mapJobsID]				=	DO.[mapJobsID]
			AND		c.[ProductBAFFCode]			= 	DO.[ProductBAFFCode]
			AND		c.[OptionBAFFCode] 			=	DO.[OptionBAFFCode]
			AND		c.[Volume]					=	DO.[Volume]
			AND		c.[TaxFlag]					=	DO.[TaxFlag]
			AND		c.[MappingType]				=	4
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[TaxFlag] = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
		Employee Deductions
		- Supp Life / AD&D Plan A (Product 14) - PostTax Records Only
*************************************************************************/
	
SET @varLogMsg = 'Update New/Current Class/SubClass for those products using Volume PostTax'

UPDATE	DO
SET		[NewClassSubClass] = c.[CLSUB],
		[EmployerContribution] = '0'
FROM	DataOutSDCCP01Payroll DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]				=	DO.[mapJobsID]
			AND		P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON 		PC.[mapJobsID] 				= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 		PROD.[ProductsID] 			= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
		INNER JOIN camOptions AS OPT
			ON 		OPT.[ProductsID]			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]
			AND		OPT.[EmployerKey]			=	DO.[OptionBAFFCode]
		INNER JOIN	carSDCCP01Payroll c
			ON		c.[mapJobsID]				=	DO.[mapJobsID]
			AND		c.[ProductBAFFCode]			= 	DO.[ProductBAFFCode]
			AND		c.[OptionBAFFCode] 			=	DO.[OptionBAFFCode]
			AND		c.[Volume]					=	(Cast(DO.[Volume] as decimal(18,2)) + 30000.00)
			AND		c.[TaxFlag]					=	DO.[TaxFlag]
			AND		c.[MappingType]				=	4
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] IN ('14')
AND		DO.[TaxFlag] = 2
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
	
/*************************************************************************
		Product 14, Volumes greater than 30000
		
		We will send 2 records, the 1st record is a pretax record for 
		up to 30000
				
		The 2nd record will be for the amount over 30000
*************************************************************************/		
	
/*************************************************************************
		- Create a  PostTax Record to store the CLSUB for volumes 
		greater than 30000
*************************************************************************/
SET @varLogMsg = 'Product 14, Volumes greater than 30000 - PostTax'

INSERT INTO DataOutSDCCP01Payroll
	 (
		[mapEmployersID], 
		[mapJobsID], 
		[mapFileLoadLogID], 
		[PersonsID], 
		[SubscriberMapperID], 
		[IsSubscriber], 
		[PersonsMapperID], 
		[MapperID], 
		[SSN], 
		[NewClassSubClass],
		[EnrollmentDate], 
		[ProductBAFFCode], 
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[TaxFlag],
		[Volume],
		[EmployerContribution] 
	)
SELECT DISTINCT 
		@intEmployersID, 
		@intJobsID, 
		@intLogLoadID, 
		[DO].[PersonsID], 
		[DO].[MapperID], 
		1, 
		[DO].[MapperID], 
		[DO].[MapperID], 
		[DO].[SSN], 
		c.[CLSUB],
		dbo.mapMax3Date(PC.[CoverageBeginDate], PC.[CoverageChangeDate], @varEnrollmentDate), 
		[PROD].[EmployerKey], 
		[OPT].[EmployerKey], 
		-1,
		2,
		Cast( (PC.[Volume]-30000) as varchar),
		'0'
FROM 	DataOutSDCCP01Payroll DO
		INNER JOIN Persons50 AS P
			ON		P.[mapJobsID] 				= 	DO.[mapJobsID]
			AND		P.[PersonsID] 				= 	DO.[PersonsID]
		INNER JOIN camEmployersLocation AS EL
			ON 	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
		INNER JOIN PersonCoverage50 AS PC
			ON 		PC.[mapJobsID] 				= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 				= 	P.[PersonsID]
			AND		PC.[Volume]					>	30000
		INNER JOIN camProducts AS PROD
			ON	 	PROD.[ProductsID] 			= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]			=	'14'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[ProductsID] 			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]
			AND		OPT.[OptOutFlag] 			=	0
		INNER JOIN	carSDCCP01Payroll c
			ON		c.[mapJobsID]				=	DO.[mapJobsID]
			AND		c.[ProductBAFFCode]			= 	DO.[ProductBAFFCode]
			AND		c.[OptionBAFFCode] 			=	DO.[OptionBAFFCode]
			AND		c.[Volume]					=	DO.[Volume]
			AND		c.[MappingType]				=	4
WHERE	P.[mapJobsID] = @intJobsID 
AND 	Cast(DO.[Volume] as decimal(18,2)) > 30000.00
AND		DO.[TaxFlag] = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		


/*************************************************************************
		Product 14, PreTax Record - Volumes greater than 30000 = 30000
*************************************************************************/
SET @varLogMsg = 'Product 14, Update record for Volumes greater than 30000 - PreTax'

UPDATE	DO
SET		[NewClassSubClass] = c.[CLSUB],
		[Volume] = '30000',
		[EmployerContribution] = '0'
FROM 	DataOutSDCCP01Payroll DO
		INNER JOIN Persons50 AS P
			ON		P.[mapJobsID] 				= 	DO.[mapJobsID]
			AND		P.[PersonsID] 				= 	DO.[PersonsID]
		INNER JOIN camEmployersLocation AS EL
			ON 	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
		INNER JOIN PersonCoverage50 AS PC
			ON 		PC.[mapJobsID] 				= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 		PROD.[ProductsID] 			= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
			AND		PROD.[EmployerKey]			=	'14'
		INNER JOIN camOptions AS OPT
			ON 		OPT.[ProductsID] 			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]
			AND		OPT.[EmployerKey]			=	DO.[OptionBAFFCode]
			AND		OPT.[OptOutFlag] 			=	0
		INNER JOIN	carSDCCP01Payroll c
			ON		c.[mapJobsID]				=	DO.[mapJobsID]
			AND		c.[ProductBAFFCode]			= 	DO.[ProductBAFFCode]
			AND		c.[OptionBAFFCode] 			=	DO.[OptionBAFFCode]
			AND		c.[Volume]					=	30000
			AND		c.[MappingType]				=	4
			AND		c.[TaxFlag]					=	DO.[TaxFlag]
WHERE	DO.[mapJobsID] 	= @intJobsID
AND		DO.[TaxFlag]	= 1	
AND		Cast(DO.[Volume] as decimal(18,2)) > 30000
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
		Product 14, PostTax Record for Volumes greater than 30000
*************************************************************************/
SET @varLogMsg = 'Product 14, Update record for Volumes greater than 30000 - PreTax'

UPDATE	DO
SET		[NewClassSubClass] = c.[CLSUB],
		[Volume] = '30000',
		[EmployerContribution] = '0'
FROM 	DataOutSDCCP01Payroll DO
		INNER JOIN Persons50 AS P
			ON		P.[mapJobsID] 				= 	DO.[mapJobsID]
			AND		P.[PersonsID] 				= 	DO.[PersonsID]
		INNER JOIN camEmployersLocation AS EL
			ON 	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
		INNER JOIN PersonCoverage50 AS PC
			ON 		PC.[mapJobsID] 				= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON	 	PROD.[ProductsID] 			= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
			AND		PROD.[EmployerKey]			=	'14'
		INNER JOIN camOptions AS OPT
			ON	 	OPT.[ProductsID] 			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]
			AND		OPT.[EmployerKey]			=	DO.[OptionBAFFCode]
			AND		OPT.[OptOutFlag] 			=	0
		INNER JOIN	carSDCCP01Payroll c
			ON		c.[mapJobsID]				=	DO.[mapJobsID]
			AND		c.[ProductBAFFCode]			= 	DO.[ProductBAFFCode]
			AND		c.[OptionBAFFCode] 			=	DO.[OptionBAFFCode]
			AND		c.[Volume]					=	Cast(DO.[Volume] as decimal(18,2)) + 30000
			AND		c.[MappingType]				=	4
			AND		c.[TaxFlag]					=	DO.[TaxFlag] -- PostTax
WHERE	DO.[mapJobsID] 	= @intJobsID
AND		DO.[TaxFlag]	= 1	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
		Round Volume in Product 14 to whole #
*************************************************************************/
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutSDCCP01Payroll', 'Volume'



/*************************************************************************
		Update Pay Period Amount - Supplemental Life
*************************************************************************/
-- Get the anniversary date.
DECLARE	@dteAnniversary as datetime

SET 	@dteAnniversary = getdate()


SET @varLogMsg = 'Update Pay Period Amount - Supp Life - Pretax'


UPDATE	DO
SET		[NewPayPeriodAmount] 	= 	c.[Deduction]
FROM	DataOutSDCCP01Payroll	DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]				=	DO.[mapJobsID]
			AND		P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON 		PC.[mapJobsID] 				= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON	 	PROD.[ProductsID] 			= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
			AND		PROD.[EmployerKey] 			= 	'14'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[ProductsID]			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]	
			AND		OPT.[EmployerKey]			=	DO.[OptionBAFFCode]
			AND		OPT.[OptOutFlag]			=	0
		INNER JOIN	carSDCCP01SuppLifeRates c
			ON		c.[Volume] 					= 	DO.[Volume]
			AND		c.[mapJobsID]				=	DO.[mapJobsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		c.[MinAge] <= dbo.CalcAge(P.[DateOfBirth],@dteSuppLifeDate)
AND		c.[MaxAge] >= dbo.CalcAge(P.[DateOfBirth],@dteSuppLifeDate)
AND		DO.[TaxFlag] = '1'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		

SET @varLogMsg = 'Update Pay Period Amount - Supp Life - Posttax'


UPDATE	DO
SET		[NewPayPeriodAmount] 	= 	Cast( Cast(c.[Deduction] as decimal(18,2)) as varchar)
FROM	DataOutSDCCP01Payroll	DO
		INNER JOIN DataOutSDCCP01Payroll DOPre
			ON		DOPre.[mapJobsID]				=	DO.[mapJobsID]
			AND		DOPre.[PersonsID]				=	DO.[PersonsID]
			AND		DOPre.[ProductBAFFCode]			=	DO.[ProductBAFFCode]
			AND		DOPre.[TaxFlag] 				= 	'1'
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]				=	DO.[mapJobsID]
			AND		P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON 		PC.[mapJobsID] 				= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON	 	PROD.[ProductsID] 			= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
			AND		PROD.[EmployerKey] 			= 	'14'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[ProductsID]			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]	
			AND		OPT.[EmployerKey]			=	DO.[OptionBAFFCode]
			AND		OPT.[OptOutFlag]			=	0
		INNER JOIN	carSDCCP01SuppLifeRates c
			ON		c.[Volume] 					= 	DO.[Volume]
			AND		c.[mapJobsID]				=	DO.[mapJobsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		c.[MinAge] <= dbo.CalcAge(P.[DateOfBirth],@dteSuppLifeDate)
AND		c.[MaxAge] >= dbo.CalcAge(P.[DateOfBirth],@dteSuppLifeDate)
AND		DO.[TaxFlag] = '2'
AND		DO.[CoverageLevelBAFFCode] = -1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'Update Pay Period Amount - Supp Life - Product 60, Opt 2'


UPDATE	DO
SET		[NewPayPeriodAmount] 	= 	PC.[PayPeriodCostPost]
FROM	DataOutSDCCP01Payroll	DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]				=	DO.[mapJobsID]
			AND		P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON 		PC.[mapJobsID] 				= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON	 	PROD.[ProductsID] 			= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
			AND		PROD.[EmployerKey] 			= 	'14'
		INNER JOIN camOptions AS OPT
			ON	 	OPT.[ProductsID]			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]	
			AND		OPT.[EmployerKey]			=	DO.[OptionBAFFCode]
			AND		OPT.[OptOutFlag]			=	0
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[TaxFlag] = '2'
AND		DO.[CoverageLevelBAFFCode] != -1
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
	Add records for Employer Contributions
	
	-- ON OE File ONLY per TD #1971
*************************************************************************/

IF(@intOEFlag = 1)
BEGIN

	SET @varLogMsg = 'Employer Contribution Records'

	INSERT INTO DataOutSDCCP01Payroll
		 (
			[mapEmployersID], 
			[mapJobsID], 
			[mapFileLoadLogID], 
			[PersonsID], 
			[SubscriberMapperID], 
			[IsSubscriber], 
			[PersonsMapperID], 
			[MapperID], 
			[SSN], 
			[NewClassSubClass],
			[EnrollmentDate], 
			[ProductBAFFCode], 
			[OptionBAFFCode],
			[CoverageLevelBAFFCode],
			[TaxFlag],
			[Volume],
			[EmployerContribution] 
		)
	SELECT DISTINCT 
			@intEmployersID, 
			@intJobsID, 
			@intLogLoadID, 
			DO.[PersonsID], 
			DO.[MapperID], 
			DO.[IsSubscriber], 
			DO.[MapperID], 
			DO.[MapperID], 
			DO.[SSN], 
			c.[EmployerClassSubClass],
			DO.[EnrollmentDate],
			DO.[ProductBAFFCode],
			DO.[OptionBAFFCode],
			DO.[CoverageLevelBAFFCode],
			DO.[TaxFlag],
			DO.[Volume],
			'1'
	FROM 	DataOutSDCCP01Payroll DO
			INNER JOIN	carSDCCP01EmployerContribution c
				ON		c.[EmployeeClassSubClass]	=	DO.[NewClassSubClass]
	WHERE	DO.[mapJobsID] = @intJobsID 
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

END
ELSE
BEGIN
 
  SET @varLogMsg = 'Employer Contribution Records - Not Sent'
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
 
END
/*************************************************************************
	Add records for Spouse Contributions
*************************************************************************/
SET @varLogMsg = 'Spouse Contribution Records'

INSERT INTO DataOutSDCCP01Payroll
	 (
		[mapEmployersID], 
		[mapJobsID], 
		[mapFileLoadLogID], 
		[PersonsID], 
		[SubscriberMapperID], 
		[IsSubscriber], 
		[PersonsMapperID], 
		[MapperID], 
		[SSN], 
		[NewClassSubClass],
		[EnrollmentDate], 
		[ProductBAFFCode], 
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[TaxFlag],
		[Volume],
		[EmployerContribution] 
	)
SELECT DISTINCT 
		@intEmployersID, 
		@intJobsID, 
		@intLogLoadID, 
		DO.[PersonsID], 
		DO.[MapperID], 
		0, 
		DO.[MapperID], 
		DO.[MapperID], 
		D.[SSN], 
		c.[SpouseClassSubClass],
		DO.[EnrollmentDate],
		DO.[ProductBAFFCode],
		DO.[OptionBAFFCode],
		DO.[CoverageLevelBAFFCode],
		DO.[TaxFlag],
		DO.[Volume],
		'1'
FROM 	DataOutSDCCP01Payroll DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]				=	DO.[mapJobsID]
			AND		P.[PersonsID]				=	DO.[PersonsID]
			AND		P.[eeClassID]				=	11	--Married Primary
		INNER JOIN	Dependents50 AS D
			ON		D.[mapJobsID]				=	DO.[mapJobsID]
			AND		D.[PersonsID]				=	P.[PersonsID]	
			AND		D.[eeDependentRelationID]	= 	'2'			
		INNER JOIN	carSDCCP01EmployerContribution c
			ON		c.[EmployeeClassSubClass]	=	DO.[NewClassSubClass]
			AND		c.[SpouseClassSubClass]		IS NOT NULL
WHERE	DO.[mapJobsID] = @intJobsID 
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
	Error Out Employee Deduction Record for the following
	scenarios where PayPeriodCostPost is zero.
	Product = 1, Option = 1, Coverage Level = 1 (Pre or Post tax)
	Product = 1, Option = 5, Coverage Level = 1 (Pre or Post tax)
	
	-- BAD NEEDS TO BE REMOVED per Discussion with Tony Benard on 7/24/07
	-- in regards to sending the new Job 1078 Full Audit File 
	
*************************************************************************/
/*
SET @varLogMsg = 'Error Employee Deduction Record for Product = 1, Option = 1 or 5, Coverage Level = 1 (Pre or Post tax)'


UPDATE	DO
SET		[ErrorFlag] = '10'
FROM	DataOutSDCCP01Payroll	DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]				=	DO.[mapJobsID]
			AND		P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON 		PC.[mapJobsID] 				= 	P.[mapJobsID] 
			AND		PC.[EmployersID] 			= 	P.[EmployersID]
			AND 	PC.[PersonsID] 				= 	P.[PersonsID]
			AND		PC.[PayPeriodCostPost]		=	0
			AND		PC.[eeCoverageLevelsID]		=	1
		INNER JOIN camProducts AS PROD
			ON  	PROD.[EmployersID] 			= 	PC.[EmployersID]
			AND 	PROD.[ProductsID] 			= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
			AND		PROD.[EmployerKey]			=	'1'
		INNER JOIN camOptions AS OPT
			ON  	OPT.[EmployersID]			= 	PC.[EmployersID]
			AND 	OPT.[ProductsID]			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]	
			AND		OPT.[EmployerKey]			=	DO.[OptionBAFFCode]
			AND		OPT.[EmployerKey]			in	('1','5')
			
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[EmployerContribution] = '0'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

*/
/*************************************************************************
	Error Out Employee Deduction Record for the following
	scenarios where PayPeriodCostPost is zero.
	NewClassSubClass = 25008 and NewPayPeriodDeductionAmount = 0
	
	-- ON OE File ONLY per TD #1971
*************************************************************************/
IF(@intOEFlag = 1)
BEGIN

	SET @varLogMsg = 'Error Employee Deduction Record where PayPeriodCostPost is zero'

	UPDATE	DO
	SET		[ErrorFlag] = '11'
	FROM	DataOutSDCCP01Payroll	DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		DO.[NewClassSubClass] = '25 008'
	AND		Cast(DO.[NewPayPeriodAmount] as decimal(18,2)) = 0.00
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

END
ELSE
BEGIN

	SET @varLogMsg = 'Error Employee Deduction Record where PayPeriodCostPost is zero - skipped'
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

END
/*************************************************************************
	ISD 2006.10

	Error out Product 13, Opt 1 when no Product 1 record is present.
*************************************************************************/
SET @varLogMsg = 'Error out Product 13, Opt 1 when no Product 1 record is present.'

UPDATE	DO13
SET		[ErrorFlag] = '12'
FROM	DataOutSDCCP01Payroll	DO13
		LEFT JOIN DataOutSDCCP01Payroll	DO1
			ON 	DO1.[mapJobsID] = DO13.[mapJobsID]
			AND	DO1.[PersonsID] = DO13.[PersonsID]
			AND DO1.[ProductBAFFCode] = '1'
		INNER JOIN Persons50 P
			ON	P.[mapJobsID] = DO13.[mapJobsID]
			AND	P.[PersonsID] = DO13.[PersonsID]
WHERE	DO13.[mapJobsID] = @intJobsID
AND		DO13.[ProductBAFFCode] = '13'
AND		DO13.[OptionBAFFCode] = '1'
AND		(DO1.[PersonsID] IS NULL OR DO1.[ErrorFlag] IS NOT NULL)
--	TD #2418
--	not in class 82
AND		P.[eeClassID] != 82
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************************************
	ISD 2006.10

	Error out Product 13, Opt 2 when no Product 68 record is present.
*************************************************************************/
SET @varLogMsg = 'Error out Product 13, Opt 2 when no Product 68  record is present.'

UPDATE	DO13
SET		[ErrorFlag] = '12'
FROM	DataOutSDCCP01Payroll	DO13
		LEFT JOIN DataOutSDCCP01Payroll	DO68
			ON 	DO68.[mapJobsID] = DO13.[mapJobsID]
			AND	DO68.[PersonsID] = DO13.[PersonsID]
			AND DO68.[ProductBAFFCode] in ('68')
WHERE	DO13.[mapJobsID] = @intJobsID
AND		DO13.[ProductBAFFCode] = '13'
AND		DO13.[OptionBAFFCode] = '2'
AND		DO68.[PersonsID] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



/*************************************************************************
	ISD 2007.04
	TD #2418
	Error out Product 15, Opt 1 when no Product 1 record is present.
*************************************************************************/
SET @varLogMsg = 'Error out Product 15, Opt 1 when no Product 1 record is present.'

UPDATE	DO13
SET		[ErrorFlag] = '12'
FROM	DataOutSDCCP01Payroll	DO13
		LEFT JOIN DataOutSDCCP01Payroll	DO1
			ON 	DO1.[mapJobsID] = DO13.[mapJobsID]
			AND	DO1.[PersonsID] = DO13.[PersonsID]
			AND DO1.[ProductBAFFCode] = '1'
		INNER JOIN Persons50 P
			ON	P.[mapJobsID] = DO13.[mapJobsID]
			AND	P.[PersonsID] = DO13.[PersonsID]
WHERE	DO13.[mapJobsID] = @intJobsID
AND		DO13.[ProductBAFFCode] = '15'
AND		DO13.[OptionBAFFCode] = '1'
AND		(DO1.[PersonsID] IS NULL OR DO1.[ErrorFlag] IS NOT NULL)
--	TD #2418
--	not in class 82
AND		P.[eeClassID] != 82
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************************************
	ISD 2007.04
	TD #2418
	Error out Product 15, Opt 2 when no Product 68 record is present.
*************************************************************************/
SET @varLogMsg = 'Error out Product 15, Opt 2 when no Product 70 record is present.'

UPDATE	DO13
SET		[ErrorFlag] = '12'
FROM	DataOutSDCCP01Payroll	DO13
		LEFT JOIN DataOutSDCCP01Payroll	DO68
			ON 	DO68.[mapJobsID] = DO13.[mapJobsID]
			AND	DO68.[PersonsID] = DO13.[PersonsID]
			AND DO68.[ProductBAFFCode] in ('70')
WHERE	DO13.[mapJobsID] = @intJobsID
AND		DO13.[ProductBAFFCode] = '15'
AND		DO13.[OptionBAFFCode] = '2'
AND		DO68.[PersonsID] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



/*************************************************************************
	ISD 2006.11
	
	Error out Product 23 when invalid deduction amounts are present for 25 008
	
	--OE Only, error zero amounts per TD #1971
*************************************************************************/
IF(@intOEFlag = 1)
BEGIN
	SET @varLogMsg = 'Error out Product 23 when new invalid deduction amounts are present for 25 008 including zero amt (OE)'

	UPDATE	DO
	SET		[ErrorFlag] = '23'
	FROM	DataOutSDCCP01Payroll	DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		Cast(DO.[NewPayPeriodAmount] as decimal(18,2)) Not in (5.08, 9.13, 14.20)
	AND		DO.[NewClassSubClass] = '25 008'
	AND		DO.[ErrorFlag] IS NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
END
ELSE
BEGIN
	SET @varLogMsg = 'Error out Product 23 when new invalid deduction amounts are present for 25 008'

	UPDATE	DO
	SET		[ErrorFlag] = '23'
	FROM	DataOutSDCCP01Payroll	DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		Cast(DO.[NewPayPeriodAmount] as decimal(18,2)) Not in (5.08, 9.13, 14.20, 0)
	AND		DO.[NewClassSubClass] = '25 008'
	AND		DO.[ErrorFlag] IS NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
END

/*************************************************************************
	ISD 2006.11
	
	Error out Product 23 when invalid deduction amounts are present for 25 018
*************************************************************************/
SET @varLogMsg = 'Error out Product 23 when new invalid deduction amounts are present for 25 018'

UPDATE	DO
SET		[ErrorFlag] = '23'
FROM	DataOutSDCCP01Payroll	DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		Cast(DO.[NewPayPeriodAmount] as decimal(18,2)) Not in (8.89, 13.97, 18.02, 23.09)
AND		DO.[NewClassSubClass] = '25 018'
AND		DO.[ErrorFlag] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

EXEC sp_br_Roundto2Decimal		@intEmployersID, @intJobsID, 'DataOutSDCCP01Payroll', 'NewPayPeriodAmount'

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutSDCCP01Payroll', 'SSN', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutSDCCP01Payroll', 'NewClassSubClass', ' ', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutSDCCP01Payroll', 'OldClassSubClass', ' ', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutSDCCP01Payroll', 'NewPayPeriodAmount', '.', '', 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCP01Payroll', 'EnrollmentDate',	101, 	0

/*************************************************************************
	Zero Pad New Pay Period only if present
*************************************************************************/
SET @varLogMsg = 'Zero Pad New Pay Period Cost only if present - PreTrackChanges'

UPDATE 	DO
SET  	[NewPayPeriodAmount] = RIGHT(REPLICATE(0, 6) + ISNULL([NewPayPeriodAmount], 0), 6)
FROM	DataOutSDCCP01Payroll	DO
WHERE  	[mapJobsID] = @intJobsID
AND		[NewClassSubClass] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	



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
											@vcAdditionalClause	= 	' 
																	AND A.[ProductBAFFCode] = B.[ProductBAFFCode] 
																	AND	ISNULL(A.[EmployerContribution],'''') = ISNULL(B.[EmployerContribution],'''')
																	AND	A.[IsSubscriber] = B.[IsSubScriber]
																	AND ISNULL(A.[TaxFlag],'''') = ISNULL(B.[TaxFlag],'''')
																	AND ISNULL(A.[ErrorFlag],'''') != ''23''
																	',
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
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSDCCP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DropDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSDCCP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DropDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '2',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSDCCP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DropDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '3',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSDCCP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DropDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '5',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSDCCP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DropDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '6',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSDCCP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DropDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '8',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSDCCP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DropDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '13',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101		
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSDCCP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DropDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '15',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101										
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSDCCP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DropDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '14',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101		
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSDCCP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DropDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101	
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSDCCP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DropDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101		
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSDCCP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DropDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '23',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101											
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSDCCP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DropDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '26',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101										
									
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSDCCP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DropDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '40',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101																			
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSDCCP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DropDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '48',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101																			

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSDCCP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DropDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '68',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101	
		
		/**********************************************************************************************	
				Set Old Class / Sub Class for Termed (and Class/Sub Class changes)
		**********************************************************************************************/
		SET @varLogMsg = 'Set Old Class / Sub Class for Termed (and Class/Sub Class changes)'
		
		UPDATE	DO
		SET		[OldClassSubClass] = DO.[NewClassSubClass],
				[NewClassSubClass] = NULL,
				[NewPayPeriodAmount] = NULL,
				[OldPayPeriodAmount] = DO.[NewPayPeriodAmount]
		FROM	DataOutSDCCP01Payroll DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] IN ('T','TC')
		AND		DO.[NewClassSubClass] IS NOT NULL
		AND		DO.[OldClassSubClass] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
			
		/**********************************************************************************************	
				Set Change flag when NewPayPeriodAmount changes
		**********************************************************************************************/	
		SET @varLogMsg = 'Set Change flag when NewPayPeriodAmount changes'
		
		UPDATE	DO
		SET		[ActionFlag] = 'C'
		FROM	DataOutSDCCP01Payroll DO
				INNER JOIN ArchiveDataOutSDCCP01Payroll ADO
					ON		ADO.[mapJobsID]				=	DO.[mapJobsID]
					AND		ADO.[PersonsID]				=	DO.[PersonsID]
					AND		ADO.[ProductBAFFCode]		=	DO.[ProductBAFFCode]
					AND		ADO.[NewPayPeriodAmount]	!=	DO.[NewPayPeriodAmount]
					AND		ADO.[NewClassSubClass]		=	DO.[NewClassSubClass]
					AND		ADO.[EmployerContribution]	=	DO.[EmployerContribution]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] IS NULL
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
			
		/**********************************************************************************************	
				Set Change flag when EnrollmentDate changes
		**********************************************************************************************/	
		SET @varLogMsg = 'Set Change flag when EnrollmentDate changes'
		
		UPDATE	DO
		SET		[ActionFlag] = 'C'
		FROM	DataOutSDCCP01Payroll DO
				INNER JOIN ArchiveDataOutSDCCP01Payroll ADO
					ON		ADO.[mapJobsID]						=	DO.[mapJobsID]
					AND		ADO.[PersonsID]						=	DO.[PersonsID]
					AND		ADO.[ProductBAFFCode]				=	DO.[ProductBAFFCode]
					AND		ISNULL(ADO.[EnrollmentDate],'')		!=	ISNULL(DO.[EnrollmentDate],'')
					AND		ADO.[NewClassSubClass]				=	DO.[NewClassSubClass]
					AND		ADO.[EmployerContribution]			=	DO.[EmployerContribution]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] IS NULL
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			

		/**********************************************************************************************	
				Set Change flag when DropDate changes
		**********************************************************************************************/	
		SET @varLogMsg = 'Set Change flag when DropDate changes'
		
		UPDATE	DO
		SET		[ActionFlag] = 'C'
		FROM	DataOutSDCCP01Payroll DO
				INNER JOIN ArchiveDataOutSDCCP01Payroll ADO
					ON		ADO.[mapJobsID]				=	DO.[mapJobsID]
					AND		ADO.[PersonsID]				=	DO.[PersonsID]
					AND		ADO.[ProductBAFFCode]		=	DO.[ProductBAFFCode]
					AND		ADO.[DropDate]				!=	DO.[DropDate]
					AND		ADO.[NewClassSubClass]		=	DO.[NewClassSubClass]
					AND		ADO.[EmployerContribution]	=	DO.[EmployerContribution]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] IS NULL
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR						
				

		/**********************************************************************************************	
				TD #1697 - Set Change flag when Error 12 is no longer present
		**********************************************************************************************/	
		SET @varLogMsg = 'Set Change flag when Error 12 is no longer present'
		
		UPDATE	DO
		SET		[ActionFlag] = 'C'
		FROM	DataOutSDCCP01Payroll DO
				INNER JOIN ArchiveDataOutSDCCP01Payroll ADO
					ON		ADO.[mapJobsID]				=	DO.[mapJobsID]
					AND		ADO.[PersonsID]				=	DO.[PersonsID]
					AND		ADO.[ProductBAFFCode]		=	DO.[ProductBAFFCode]
					AND		ADO.[NewClassSubClass]		=	DO.[NewClassSubClass]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] IS NULL
		AND		DO.[ErrorFlag] IS NULL
		AND		ADO.[ErrorFlag] = '12'
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR						
				
		/**********************************************************************************************	
				Send Terms once
		**********************************************************************************************/
		SET @varLogMsg = 'Send terms once'
		
		-- TD #1745
		UPDATE	DO
		SET		[ErrorFlag] = '1'
		FROM	DataOutSDCCP01Payroll DO
				INNER JOIN ArchiveDataOutSDCCP01Payroll ADO
					ON		ADO.[mapJobsID]					=	DO.[mapJobsID]
					AND		ADO.[PersonsID]					=	DO.[PersonsID]
					AND		ADO.[ProductBAFFCode]			=	DO.[ProductBAFFCode]
					AND		ADO.[OldClassSubClass]			=	DO.[OldClassSubClass]
					AND		ISNULL(ADO.[EnrollmentDate],'')	=	ISNULL(DO.[EnrollmentDate],'')
					AND		ADO.[EmployerContribution]		=	DO.[EmployerContribution]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] IN('T','C')
		AND		DO.[ErrorFlag] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*************************************************************************
			ISD 2006.12

			Error out Product 23 when invalid deduction amounts are present for 25 008
		*************************************************************************/
		SET @varLogMsg = 'Error out Product 23 when invalid old deduction amounts are present for 25 008'

		UPDATE	DO
		SET		[ErrorFlag] = '23'
		FROM	DataOutSDCCP01Payroll	DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		Cast(DO.[OldPayPeriodAmount] as decimal(18,2))/100 Not in (5.08, 9.13, 14.20)
		AND		DO.[OldClassSubClass] = '25008'
		AND		DO.[ErrorFlag] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		/*************************************************************************
			ISD 2006.12

			Error out Product 23 when invalid deduction amounts are present for 25 018
		*************************************************************************/
		SET @varLogMsg = 'Error out Product 23 when invalid old deduction amounts are present for 25 018'

		UPDATE	DO
		SET		[ErrorFlag] = '23'
		FROM	DataOutSDCCP01Payroll	DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		Cast(DO.[OldPayPeriodAmount] as decimal(18,2))/100 Not in (8.89, 13.97, 18.02, 23.09)
		AND		DO.[OldClassSubClass] = '25018'
		AND		DO.[ErrorFlag] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
		/*************************************************************************
			Error out records without an OldClassSubClass is present
		*************************************************************************/
		SET @varLogMsg = 'Error out Product 99 when no OldClassSubClass is present'

		UPDATE	DO
		SET		[ErrorFlag] = '99'
		FROM	DataOutSDCCP01Payroll	DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[OldClassSubClass] IS NULL
		AND		DO.[ActionFlag] Like 'T%'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

		SET @varLogMsg = 'Track Changes Logic'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


	END
	

/*************************************************************************
	Zero Pad New Pay Period only if present
*************************************************************************/
SET @varLogMsg = 'Zero Pad New Pay Period Cost only if present - Post Track changes'

UPDATE 	DO
SET  	[NewPayPeriodAmount] = RIGHT(REPLICATE(0, 6) + ISNULL([NewPayPeriodAmount], 0), 6)
FROM	DataOutSDCCP01Payroll	DO
WHERE  	[mapJobsID] = @intJobsID
AND		[NewClassSubClass] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/*************************************************************************
	Zero Pad Old Pay Period Cost only if present
*************************************************************************/
SET @varLogMsg = 'Zero Pad Old Pay Period Cost only if present'

UPDATE 	DO
SET  	[OldPayPeriodAmount] = RIGHT(REPLICATE(0, 6) + ISNULL([OldPayPeriodAmount], 0), 6),
		[NewPayPeriodAmount] = NULL,
		[EnrollmentDate]	 = NULL
FROM	DataOutSDCCP01Payroll	DO
WHERE  	[mapJobsID] = @intJobsID
AND		[OldClassSubClass] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/*************************************************************************
	TD #3052 Modified DropDate logic 
*************************************************************************/
SET @varLogMsg = 'Update Drop Date - All Terms/Opt outs'

UPDATE	DO
SET		[DropDate] = PC.[CoverageEndDate]
FROM	DataOutSDCCP01Payroll	DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]					=	DO.[mapJobsID]
			AND		P.[PersonsID]					=	DO.[PersonsID]	
		INNER JOIN PersonCoverage50 AS PC	
			ON 		PC.[mapJobsID] 					= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 					= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 		PROD.[ProductsID] 				= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]				=	DO.[ProductBAFFCode]
		INNER JOIN camOptions AS OPT
			ON 		OPT.[ProductsID]				= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 				= 	PC.[OptionsID]
			AND		OPT.[EmployerKey]				=	DO.[OptionBAFFCode]
WHERE  	DO.[mapJobsID] = @intJobsID
AND		DO.[OldClassSubClass] IS NOT NULL
AND		DO.[ActionFlag] = 'T'

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
	TD #3052 DropDate logic - Non VWB - Coverage Level change
*************************************************************************/
SET @varLogMsg = 'Update Drop Date - Coverage Level change'

UPDATE	DO
SET		[DropDate] = DateAdd(d,-1,PC.[CoverageCostChangeDate])
FROM	DataOutSDCCP01Payroll	DO
		INNER JOIN	ArchiveDataOutSDCCP01Payroll AS ADO
			ON		ADO.[mapJobsID]				=	DO.[mapJobsID]
			AND		ADO.[PersonsID]				=	DO.[PersonsID]
			AND		ADO.[ProductBAFFCode]		=	DO.[ProductBAFFCode]
			AND		ADO.[OptionBAFFCode] 		= 	DO.[OptionBAFFCode]
			AND		ADO.[IsSubscriber] 			= 	DO.[IsSubScriber]
			AND		ADO.[CoverageLevelBAFFCode] <> 	DO.[CoverageLevelBAFFCode]
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]					=	DO.[mapJobsID]
			AND		P.[PersonsID]					=	DO.[PersonsID]	
		INNER JOIN PersonCoverage50 AS PC	
			ON 		PC.[mapJobsID] 					= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 					= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON	 	PROD.[ProductsID] 				= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]				=	DO.[ProductBAFFCode]
		INNER JOIN camOptions AS OPT
			ON	 	OPT.[ProductsID]				= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 				= 	PC.[OptionsID]
			AND		OPT.[EmployerKey]				=	DO.[OptionBAFFCode]
WHERE  	DO.[mapJobsID] = @intJobsID
AND		DO.[OldClassSubClass] IS NOT NULL
AND		DO.[ActionFlag] = 'TC'
AND		DO.[ProductBAFFCode] NOT IN ('23','26','40') 

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
	TD #3052 DropDate logic - Non VWB  - option change
*************************************************************************/
/*
SET @varLogMsg = 'Update Drop Date - option change'

UPDATE	DO
SET		[DropDate] = DateAdd(d,-1,PC.[CoverageBeginDate])
FROM	DataOutSDCCP01Payroll	DO
		INNER JOIN	ArchiveDataOutSDCCP01Payroll AS ADO
			ON		ADO.[mapJobsID]				=	DO.[mapJobsID]
			AND		ADO.[PersonsID]				=	DO.[PersonsID]
			AND		ADO.[ProductBAFFCode]		=	DO.[ProductBAFFCode]
			AND		ADO.[IsSubscriber] 			= 	DO.[IsSubScriber]
			AND		ADO.[OptionBAFFCode] 		<> 	DO.[OptionBAFFCode]
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]					=	DO.[mapJobsID]
			AND		P.[PersonsID]					=	DO.[PersonsID]	
		INNER JOIN PersonCoverage50 AS PC	
			ON 		PC.[mapJobsID] 					= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 					= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON	 	PROD.[ProductsID] 				= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]				=	DO.[ProductBAFFCode]
		INNER JOIN camOptions AS OPT
			ON	 	OPT.[ProductsID]				= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 				= 	PC.[OptionsID]
			AND		OPT.[EmployerKey]				=	DO.[OptionBAFFCode]
WHERE  	DO.[mapJobsID] = @intJobsID
AND		DO.[OldClassSubClass] IS NOT NULL
AND		DO.[ActionFlag] = 'TC'
AND		DO.[ProductBAFFCode] NOT IN ('23','26','40') 

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
*/
/*************************************************************************
	Add Drop Date for TC record
*************************************************************************/

SET @varLogMsg = 'Update Drop Date for TC'

UPDATE 	DO
SET  	[DropDate] = dbo.mapMax3Date(DateAdd(d,-1,PC.[CoverageChangeDate]),PC.[CoverageBeginDate],@varEnrollmentDate)
FROM	DataOutSDCCP01Payroll	DO
		INNER JOIN	DataOutSDCCP01Payroll AS DONew
			ON		DONew.[mapJobsID]				=	DO.[mapJobsID]
			AND		DONew.[PersonsID]				=	DO.[PersonsID]
			AND		DONew.[ProductBAFFCode]			=	DO.[ProductBAFFCode]
			AND		DONew.[EmployerContribution] 	= 	DO.[EmployerContribution]
			AND		DONew.[IsSubscriber] 			= 	DO.[IsSubScriber]
			AND 	ISNULL(DONew.[TaxFlag],'') 		= 	ISNULL(DO.[TaxFlag],'')
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]					=	DONew.[mapJobsID]
			AND		P.[PersonsID]					=	DONew.[PersonsID]	
		INNER JOIN PersonCoverage50 AS PC	
			ON 		PC.[mapJobsID] 					= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 					= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 		PROD.[ProductsID] 				= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]				=	DONew.[ProductBAFFCode]
			AND		PROD.[EmployerKey]	NOT IN ('23','26','40') -- non VWB products
		INNER JOIN camOptions AS OPT
			ON 		OPT.[ProductsID]				= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 				= 	PC.[OptionsID]
			AND		OPT.[EmployerKey]				=	DONew.[OptionBAFFCode]
WHERE  	DO.[mapJobsID] = @intJobsID
AND		DO.[OldClassSubClass] IS NOT NULL
AND		DO.[DropDate] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/*********************************************************************************
	TD #3090 - Further modified VWB logic
*********************************************************************************/
/*************************************************************************
	TD #3052 Modified DropDate logic - VWB products
*************************************************************************/
/*************************************************************************
		TD #1971 (BAEDI). Updated in TD #3052
		Use Greater CoverageCostChangeDate for VWB Products DropDate 
*************************************************************************/
SET @varLogMsg = 'Set DropDate = CoverageCostChangeDate for VWB Products'

	
-- TD #3052 -- Use PROD 15 CoverageEndDate if VWB CoverageEndDate is NULL

SET @varLogMsg = 'Set VWB DropDate for ActionFlag T = CoverageEndDate for Basic Life'

UPDATE	DO
SET		[DropDate] = PC.[CoverageEndDate]
FROM	DataOutSDCCP01Payroll	DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]					=	DO.[mapJobsID]
			AND		P.[PersonsID]					=	DO.[PersonsID]	
		INNER JOIN PersonCoverage50 AS PC	
			ON 		PC.[mapJobsID] 					= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 					= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 	PROD.[ProductsID] 				= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]				=	'15' -- Use Coverage End Date from Product 15
WHERE  	DO.[mapJobsID] = @intJobsID
AND		DO.[OldClassSubClass] IS NOT NULL
AND		DO.[DropDate] IS NULL
AND		DO.[ActionFlag]		= 'T' 
AND		DO.[ProductBAFFCode] IN ('23','26','40')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


-- TD #3090
SET @varLogMsg = 'Set EnrollmentDate for VWB = CoverageCostChangeDate for Basic Life'

UPDATE	DO
SET		[EnrollmentDate] = PC15.[CoverageChangeDate]
FROM	DataOutSDCCP01Payroll	DO
		INNER JOIN PersonCoverage50 AS PC15	
			ON 		PC15.[mapJobsID] 				= 	DO.[mapJobsID] 
			AND 	PC15.[PersonsID] 				= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD15
			ON	 	PROD15.[ProductsID] 			= 	PC15.[ProductsID]
			AND		PROD15.[EmployerKey]			=	'15'
WHERE  	DO.[mapJobsID] = @intJobsID
AND		DO.[NewClassSubClass] IS NOT NULL
AND		DO.[ActionFlag]		= 'C' 
AND		DO.[ProductBAFFCode] in ('23','26','40')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


-- TD #3090
SET @varLogMsg = 'Set DropDate for VWB  = CoverageCostChangeDate -1 day for Basic Life'

UPDATE	DO
SET		[DropDate] = DateAdd(d,-1,PC15.[CoverageChangeDate])
FROM	DataOutSDCCP01Payroll	DO
		INNER JOIN PersonCoverage50 AS PC15	
			ON 		PC15.[mapJobsID] 				= 	DO.[mapJobsID] 
			AND 	PC15.[PersonsID] 				= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD15
			ON	 	PROD15.[ProductsID] 			= 	PC15.[ProductsID]
			AND		PROD15.[EmployerKey]			=	'15'
WHERE  	DO.[mapJobsID] = @intJobsID
AND		DO.[OldClassSubClass] IS NOT NULL
AND		DO.[ActionFlag]		= 'TC' 
AND		DO.[ProductBAFFCode] in ('23','26','40')

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



/*************************************************************************
	Ensure all Drop Dates are greater than the Enrollment Start
*************************************************************************/
SET @varLogMsg = 'Update Drop Date for those less than Enrollment Start'

UPDATE 	DO
SET  	[DropDate] = @varEnrollmentDate
FROM	DataOutSDCCP01Payroll	DO
		INNER JOIN	DataOutSDCCP01Payroll AS DONew
			ON		DONew.[mapJobsID]				=	DO.[mapJobsID]
			AND		DONew.[PersonsID]				=	DO.[PersonsID]
			AND		DONew.[ProductBAFFCode]			=	DO.[ProductBAFFCode]
			AND		DONew.[EmployerContribution] 	= 	DO.[EmployerContribution]
			AND		DONew.[IsSubscriber] 			= 	DO.[IsSubScriber]
			AND 	ISNULL(DONew.[TaxFlag],'') 		= 	ISNULL(DO.[TaxFlag],'')
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]					=	DONew.[mapJobsID]
			AND		P.[PersonsID]					=	DONew.[PersonsID]	
		INNER JOIN PersonCoverage50 AS PC	
			ON 		PC.[mapJobsID] 					= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 					= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON	 	PROD.[ProductsID] 				= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]				=	DONew.[ProductBAFFCode]
		INNER JOIN camOptions AS OPT
			ON	 	OPT.[ProductsID]				= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 				= 	PC.[OptionsID]
			AND		OPT.[EmployerKey]				=	DONew.[OptionBAFFCode]
WHERE  	DO.[mapJobsID] = @intJobsID
AND		DO.[OldClassSubClass] IS NOT NULL
AND		DO.[DropDate] < Cast(@varEnrollmentDate as datetime)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	




/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/

SET @varLogMsg = 'Term add-back Formatting'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCP01Payroll', 'DropDate',	101, 	0
-- TD #3090
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCP01Payroll', 'EnrollmentDate',	101, 	0

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'


/*************************************************************************
	TD #2113

	Error Out records from the file where there is a drop/add
	pair with the same Enrollment date and same deduction amount
	for a given class/subclass
*************************************************************************/
SET @varLogMsg = 'Error #2 - Remove drop/add pairs with same deduction / dates - Drops'

UPDATE 	DODrop
SET  	[ErrorFlag] = '2'
FROM	DataOutSDCCP01Payroll	DODrop
		INNER JOIN	DataOutSDCCP01Payroll AS DONew
			ON		DONew.[mapJobsID]				=	DODrop.[mapJobsID]
			AND		DONew.[PersonsID]				=	DODrop.[PersonsID]
			AND		DONew.[NewClassSubClass]		=	DODrop.[OldClassSubClass]
			AND		DONew.[NewPayPeriodAmount]		=	DODrop.[OldPayPeriodAmount]
			AND		DONew.[EnrollmentDate]			=	Convert(varchar,DODrop.[DropDate],101)
WHERE  	DODrop.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


SET @varLogMsg = 'Error #3 - Remove drop/add pairs with same deduction / dates - Adds'

UPDATE 	DONew
SET  	[ErrorFlag] = '3'
FROM	DataOutSDCCP01Payroll	DODrop
		INNER JOIN	DataOutSDCCP01Payroll AS DONew
			ON		DONew.[mapJobsID]				=	DODrop.[mapJobsID]
			AND		DONew.[PersonsID]				=	DODrop.[PersonsID]
			AND		DONew.[NewClassSubClass]		=	DODrop.[OldClassSubClass]
			AND		DONew.[NewPayPeriodAmount]		=	DODrop.[OldPayPeriodAmount]
			AND		DONew.[EnrollmentDate]			=	Convert(varchar,DODrop.[DropDate],101)
WHERE  	DODrop.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/*************************************************************************
	TD #1971

	Error Out records from the file where class subclass is null
*************************************************************************/
SET @varLogMsg = 'Error #4 - Remove records with blank Class-Subclass'

UPDATE 	DO
SET  	[ErrorFlag] = '4'
FROM	DataOutSDCCP01Payroll	DO
WHERE  	DO.[mapJobsID] = @intJobsID
AND		DO.[NewClassSubClass] IS NULL
AND		DO.[OldClassSubClass] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/*************************************************************************
	Error out Termed Employer Contribution records if we are not running in OE mode
*************************************************************************/
IF(@intOEFlag = 0)
BEGIN

	UPDATE	DO
	SET		ErrorFlag = '5'
	FROM	DataOutSDCCP01Payroll	DO
	WHERE  	DO.[mapJobsID] = @intJobsID
	AND		DO.[EmployerContribution] = 1
	AND 	DO.[IsSubscriber] = 1
	AND		DO.[ActionFlag]	= 'T'
	AND		DO.[ErrorFlag] IS NULL
	

END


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
