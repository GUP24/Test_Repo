CREATE PROCEDURE [STAGE].[sp_JobLogic_Northside_Payroll]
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
Purpose :	This Proc will run Job specific logic for the 
			payroll data feed from Campus to both Region 20 and
			NISD

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		06/21/2007	TD #2370 (BAEDI) and ITG #55775

History:	Richard W Collins		03/01/2008	TD #2890 (BAEDI) and ITG #75942

Notes:		Richard W Collins		05/06/2008	TD #2985 (BAEDI) and ITG #80144
			Fixed comparison to EmployerBAFFCode to be varchar instead of integer
			for Product Supp life
			
			Richard W Collins		07/20/2008	
			Modified for SQL 2005 - Rearranged joins in SuppLife Logic
			
			Richard W Collins		07/28/2008
			Modified for SQL 2005 - Added new camTables to replace linked server to Campus
			
			Gopala					08/22/2008	TD #3093
			Modified SQL to update RecID if being updated from Archive if not sent prior due to error.
			
			Richard W Collins		10/28/2008	TD #3115 (BAEDI) and ITG #91060
			Added logic to handle Option change in Medical from any option to Option 15 
			to use dates from Medical instead of generated Supp Life dates.
			
			Ricahrd W Collins		10/30/2008 	TD #3094 (BAEDI) and ITG #91060
			Changed logic for Option / Coverage level ID changes to use CoverageChangeDate - 1 day
			instead of CoverageBeginDate - 1 day
			
			Richard W Collins		10/28/2008	TD #3115 - Part II (BAEDI) and ITG #95144
			Added logic to handle Option change in Medical from any option to Option 15 
			to use dates from Medical instead of generated Supp Life dates.
			
			Richard W Collins		07/09/2009	TD #3497  (BAEDI) and ITG #109518
			New logic to prevent sending terms too far into the future
			
			Richard W Collins		12/02/2009	TD #3690  (BAEDI) and ITG #109518
			Added registry key for CY/NY FSA coverage toggle in NY Mode
			
						

			
				

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 24
SET		@intJobsID 			= 1061
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Northside_Payroll]	@intEmployersID, 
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
DECLARE @intNextYearMode		int
DECLARE @varSuppLifeAmtFactor  	varchar(255)
DECLARE @varCYFSA			  	varchar(255)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 24
	SET		@intJobsID 			= 1061
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON




SET @varStoredProc = 'sp_JobLogic_Northside_Payroll'
/*************************************************************************
	Determine Next Year Mode
*************************************************************************/
SET @varLogMsg = 'Determine Next Year Mode'

SELECT	@intNextYearMode = CAST(ISNULL([NextYearMode], 0) AS int)
FROM	mapJobsPrefs
WHERE	[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	NISD PayrollSuppLifePreTaxDeductionFactor
*************************************************************************/
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'NISDPayrollSuppLifePreTaxDeductionFactor', @varSuppLifeAmtFactor OUTPUT  

/*************************************************************************
	NISD NISD_CY_FSA
*************************************************************************/
-- Log NISD_CY_FSA Flag
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'NISD_CY_FSA', @varCYFSA OUTPUT  

SET @varLogMsg = 'NISD_CY_FSA = ' + ISNULL(@varCYFSA,'')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
/*************************************************************************
	AE Processing
*************************************************************************/

IF(@intNextYearMode = 1)
BEGIN

	IF(@varCYFSA = '1')
	BEGIN
	
		-- Restore CY coverage for Product 19
		SET @varLogMsg = 'Restore CY coverage for Product 19'

		EXEC sp_dp_DataMover_Restore_CYCoverage @intEmployersID, @intJobsID, '19'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


		-- Restore CY coverage for Product 20
		SET @varLogMsg = 'Restore CY coverage for Product 20'

		EXEC sp_dp_DataMover_Restore_CYCoverage @intEmployersID, @intJobsID, '20'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		-- Restore CY coverage for Product 21
		SET @varLogMsg = 'Restore CY coverage for Product 21'

		EXEC sp_dp_DataMover_Restore_CYCoverage @intEmployersID, @intJobsID, '21'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


		-- Restore CY coverage for Product 56
		SET @varLogMsg = 'Restore CY coverage for Product 56'

		EXEC sp_dp_DataMover_Restore_CYCoverage @intEmployersID, @intJobsID, '56'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
	END			
						
		
		
END



	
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
		Tax Flag = Set to Y for Product 56, Option 1
*************************************************************************/

SET @varLogMsg = 'TaxSheltering = Set to Y for Product 56, Option 1'

UPDATE 	DO
SET		[TaxSheltering] = 'Y',
		[TaxShelteringChanged] = 0,
		[CoverageLevelBAFFCode] = ISNULL(DO.[CoverageLevelBAFFCode],0)
FROM	DataOutNorthsidePayroll DO
		INNER JOIN 	PersonCoverage50 PC
			ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
			AND PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN	camProducts PROD
			ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'56'
		INNER JOIN 	camOptions	OPT
			ON	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	PC.[OptionsID]
			AND	OPT.[EmployerKey]	=	'1'
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR					

/*************************************************************************
		Set Cafeteria Eligible and Deduction Codes
*************************************************************************/

SET @varLogMsg = 'Set Cafeteria Eligible and Deduction Codes for Active Deductions'

UPDATE 	DO
SET		[Code] = c.[DeductionCode],
		[Cafe] = c.[CafeteriaEligible]
FROM	DataOutNorthsidePayroll DO
		INNER JOIN carNISDPayrollDedCode c
			ON	c.[mapJobsID]				=	DO.[mapJobsID]
			AND	c.[ProductBAFFCode]			=	DO.[ProductBAFFCode]
			AND	c.[OptionBAFFCode]			=	DO.[OptionBAFFCode]
			AND	c.[CoverageLevelID]			=	DO.[CoverageLevelBAFFCode]
			AND	c.[TRSFlag]					=	DO.[TRSFlag]
			AND (
					(c.[AdditionalRecordType]	=	'N' AND c.[UseSuppLifeLogic]		=	0) -- Medical non 900 (902, 904)
						OR
					(c.[AdditionalRecordType]	=	'Y' AND c.[UseSuppLifeLogic]		=	1) -- Supp Life (has only 1 record with AdditionalRecordType = Y)
				)
WHERE	DO.[mapJobsID]	=	@intJobsID
AND		c.[ActiveDeduction] = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR					


/**********************************************************************************************	
		Set Effective Date to ProductPlanStartDate 
		if greater than CoverageChangeDate for active elections
**********************************************************************************************/

SET @varLogMsg = 'Set Effective Date to ProductPlanStartDate if greater than CoverageChangeDate for active elections'

UPDATE	DO
SET		[EffectiveDate] = PROD.[ProductPlanStartDate]
FROM	DataOutNorthsidePayroll DO
		INNER JOIN camProducts PROD
			ON  PROD.[ProductsID] = DO.[CampusProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		Cast(DO.[EffectiveDate] as datetime) < PROD.[ProductPlanStartDate]
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

	
/*************************************************************************
		Insert New Deduction records for those codes requiring 2 or more
		c.[AdditionalRecordType]='Y'		-- Used to indicate this deduction code is not added as an additional Insert
*************************************************************************/

INSERT INTO DataOutNorthsidePayroll
(
	[mapEmployersID], 
	[mapJobsID], 
	[mapFileLoadLogID], 
	[PersonsID], 
	[SubscriberMapperID], 
	[IsSubscriber], 
	[PersonsMapperID], 
	[MapperID], 
	[StaffID], 
	[FirstName], 
	[LastName], 
	[Freq], 
	[Rem],
	[Code],
	[Cafe],
	[EffectiveDate], 
	[ProductBAFFCode], 
	[TRSFlag], 
	[OptionBAFFCode], 
	[TaxSheltering], 
	[AdditionalRecordType],
	[CoverageLevelBAFFCode], 
	[CampusProductsID], 
	[CampusOptionsID], 
	[ProcessOrder], 
	[IncludeInFile], 
	[ArchiveData],
	[TaxShelteringChanged],
	[BAFFPayCycle]
)
SELECT DISTINCT 
	DO.[mapEmployersID], 
	DO.[mapJobsID], 
	DO.[mapFileLoadLogID],
	DO.[PersonsID], 
	DO.[MapperID], 
	DO.[IsSubscriber],  
	DO.[MapperID], 
	DO.[MapperID], 
	DO.[StaffID], 
	DO.[FirstName], 
	DO.[LastName], 
	DO.[Freq], 
	DO.[Rem], 
	c.[DeductionCode],
	c.[CafeteriaEligible],
	DO.[EffectiveDate],
	DO.[ProductBAFFCode], 
	DO.[TRSFlag],
	DO.[OptionBAFFCode], 
	DO.[TaxSheltering], 
	'Y',  -- AdditionalRecordType
	DO.[CoverageLevelBAFFCode], 
	DO.[CampusProductsID], 
	DO.[CampusOptionsID], 
	2, 
	DO.[IncludeInFile],
	DO.[ArchiveData],
	0,
	DO.[BAFFPayCycle]
FROM 	DataOutNorthsidePayroll DO
		INNER JOIN carNISDPayrollDedCode c
			ON	c.[mapJobsID]				=	DO.[mapJobsID]
			AND	c.[ProductBAFFCode]			=	DO.[ProductBAFFCode]
			AND	c.[OptionBAFFCode]			=	DO.[OptionBAFFCode]
			AND	c.[CoverageLevelID]			=	DO.[CoverageLevelBAFFCode]
			AND	c.[TRSFlag]					=	DO.[TRSFlag]
			AND c.[AdditionalRecordType]	=	'Y'		
WHERE	DO.[mapJobsID]	=	@intJobsID
AND		c.[ActiveDeduction] = 1


/*************************************************************************
		Deduction Amounts - PreTax
*************************************************************************/

SET @varLogMsg = 'Deduction Amounts - PreTax'

UPDATE 	DO
SET		[Amt] = PC.[PayPeriodCostPre]
FROM	DataOutNorthsidePayroll DO
		INNER JOIN carNISDPayrollDedCode c
			ON	c.[mapJobsID]				=	DO.[mapJobsID]
			AND	c.[ProductBAFFCode]			=	DO.[ProductBAFFCode]
			AND	c.[OptionBAFFCode]			=	DO.[OptionBAFFCode]
			AND	c.[CoverageLevelID]			=	DO.[CoverageLevelBAFFCode]
			AND	c.[TRSFlag]					=	DO.[TRSFlag]
			AND	c.[AdditionalRecordType]	=	DO.[AdditionalRecordType]
			AND	c.[ActiveDeduction] 		= 	1			
		INNER JOIN 	PersonCoverage50 PC
			ON 	PC.[mapJobsID] 				= 	DO.[mapJobsID]
			AND PC.[PersonsID] 				= 	DO.[PersonsID]
		INNER JOIN	camProducts PROD
			ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
WHERE	DO.[mapJobsID]	=	@intJobsID
AND		c.[UsePayPeriodCostPre] = 'Y'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR					


/*************************************************************************
		Deduction Amounts - PostTax
*************************************************************************/

SET @varLogMsg = 'Deduction Amounts - PostTax'

UPDATE 	DO
SET		[Amt] = PC.[PayPeriodCostPost]
FROM	DataOutNorthsidePayroll DO
		INNER JOIN carNISDPayrollDedCode c
			ON	c.[mapJobsID]				=	DO.[mapJobsID]
			AND	c.[ProductBAFFCode]			=	DO.[ProductBAFFCode]
			AND	c.[OptionBAFFCode]			=	DO.[OptionBAFFCode]
			AND	c.[CoverageLevelID]			=	DO.[CoverageLevelBAFFCode]
			AND	c.[TRSFlag]					=	DO.[TRSFlag]
			AND	c.[AdditionalRecordType]	=	DO.[AdditionalRecordType]
			AND	c.[ActiveDeduction] 		= 	1
		INNER JOIN 	PersonCoverage50 PC
			ON 	PC.[mapJobsID] 				= 	DO.[mapJobsID]
			AND PC.[PersonsID] 				= 	DO.[PersonsID]
		INNER JOIN	camProducts PROD
			ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]			
WHERE	DO.[mapJobsID]	=	@intJobsID
AND		c.[UsePayPeriodCostPre] = 'N'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR					
	

/*************************************************************************
		Deduction Amounts - Zero
*************************************************************************/

SET @varLogMsg = 'Deduction Amounts - Zero'

UPDATE 	DO
SET		[Amt] = '0'
FROM	DataOutNorthsidePayroll DO
		INNER JOIN carNISDPayrollDedCode c
			ON	c.[mapJobsID]				=	DO.[mapJobsID]
			AND	c.[ProductBAFFCode]			=	DO.[ProductBAFFCode]
			AND	c.[OptionBAFFCode]			=	DO.[OptionBAFFCode]
			AND	c.[CoverageLevelID]			=	DO.[CoverageLevelBAFFCode]
			AND	c.[TRSFlag]					=	DO.[TRSFlag]
			AND	c.[AdditionalRecordType]	=	DO.[AdditionalRecordType]
			AND	c.[ActiveDeduction] 		= 	1
		INNER JOIN 	PersonCoverage50 PC
			ON 	PC.[mapJobsID] 				= 	DO.[mapJobsID]
			AND PC.[PersonsID] 				= 	DO.[PersonsID]
		INNER JOIN	camProducts PROD
			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
			AND	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	DO.[ProductBAFFCode]			
WHERE	DO.[mapJobsID]	=	@intJobsID
AND		c.[UsePayPeriodCostPre] = '0'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR					
	
	
/*************************************************************************
		Supplemental Life
		-- Determine Rate Per and Rate
*************************************************************************/
DECLARE	@decRatePer					decimal(18, 8)
DECLARE	@decRate					decimal(18, 8)
--declare @varLSPrefix 				varchar(200)
DECLARE @SQL 						varchar(2000)
DECLARE @SQL1 						nvarchar(4000)
DECLARE @paramdef 					nvarchar(1000)
DECLARE @varServerName 				varchar(100)
DECLARE @varCampusName 				varchar(100)

SET @varLogMsg = 'Supp Life - Determine Campus Server and Name'

SELECT	@varServerName = [ServerName],
		@varCampusName = [DatabaseName]
FROM	mapJobs mj
		inner join 	mapServerAddresses msa
			on msa.[mapServerAddressesID] = mj.[SourceServerAddressID]
WHERE	mj.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR					


--SET @varLSPrefix = '[' + @varServerName + '].[' + @varCampusName + '].dbo.'

SET @varLogMsg = 'Supp Life - Retrieve RatePer and EmployeeCost'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR					

IF @intNextYearMode = 1
BEGIN

		SELECT	
				@decRatePer 		= 	fc.[RatePer],
				@decRate 			= 	fc.[EmployeeCost]
		FROM	camNextYearFormulaValCosts AS fc
				INNER JOIN camNextYearFormulaValues AS fv
					ON	fc.[FormulaValuesID]	=	fv.[FormulaValuesID]
				INNER JOIN camEmployers AS E	
					ON	E.[EmployerKey]			=	CAST(@intEmployersID AS varchar) 
				INNER JOIN camNextYearProducts AS PROD	
					ON	PROD.[EmployersID]		=	E.[EmployersID]
					AND	PROD.[ProductsID]		=	fv.[ProductsID]
		WHERE	PROD.[EmployerKey] = '14'
	
		
	SET @varLogMsg = 'Supp Life - Using NY Formula Values'	
END
ELSE
BEGIN
	
		SELECT	
				@decRatePer 		= 	fc.[RatePer],
				@decRate 			= 	fc.[EmployeeCost]
		FROM	camFormulaValuesCosts AS fc
				INNER JOIN camFormulaValues AS fv	
					ON	fc.[FormulaValuesID]	=	fv.[FormulaValuesID]
				INNER JOIN camEmployers AS E
					ON	E.[EmployerKey]			=	CAST(@intEmployersID AS varchar)
				INNER JOIN camProducts AS PROD
					ON	PROD.[EmployersID]		=	E.[EmployersID]
					AND	PROD.[ProductsID]		=	fv.[ProductsID]
		WHERE	PROD.[EmployerKey] = '14'
		
	SET @varLogMsg = 'Supp Life - Using CY Formula Values'	
END

--Set @SQL1 = N'' + ltrim(@SQL)+ ''

--Set @paramdef = N' @decRatePer decimal(18, 8) OUTPUT, @decRate decimal(18, 8) OUTPUT'

--Exec sp_executesql @SQL1, @paramdef, @decRatePer OUTPUT, @decRate OUTPUT
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Log Results to mapDataProcessorMonitor for future reference if needed
*************************************************************************/
SET @varLogMsg = 'Supp Life - RatePer = ' + Cast(@decRatePer as varchar)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

SET @varLogMsg = 'Supp Life - EmployeeCost = ' + Cast(@decRate  as varchar)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

/*************************************************************************
		Set Cafeteria flag to TaxSheltering value for Product 56, option 1
		for eligible deductions
*************************************************************************/

SET @varLogMsg = 'Set Cafeteria flag to TaxSheltering value for Product 56, option 1 for Eligble deductions'

UPDATE	DO
SET		[Cafe] = DO.[TaxSheltering]
FROM	DataOutNorthsidePayroll DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[Cafe] = 'Y'  -- Deduction is eligible based on value loaded from carNISDPayrollDedCode
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	
/*************************************************************************
	Supplemental Life Deduction Logic
	-- Add Medical Option BAFF Code to all Supplemental Life Product 1
*************************************************************************/

SET @varLogMsg = 'Supplemental Life Deduction Logic - Add Medical Option BAFF Code to all Supplemental Life Product for Product 1'

UPDATE	DO
SET		[MedicalProductBAFFCode]	=	'1',
		[MedicalOptionBAFFCode] = DOM.[OptionBAFFCode]
FROM	DataOutNorthsidePayroll DO
		INNER JOIN DataOutNorthsidePayroll DOM
			ON		DOM.[mapJobsID]		=	DO.[mapJobsID]
			AND 	DOM.[PersonsID]		=	DO.[PersonsID]
			AND		DOM.[ProductBAFFCode]	=	'1'
			AND		DO.[ProductBAFFCode]	=	'14'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
/*************************************************************************
		Supplemental Life Deduction Logic
		-- Add Medical Option BAFF Code to all Supplemental Life Product 72
*************************************************************************/	

SET @varLogMsg = 'Supplemental Life Deduction Logic - Add Medical Option BAFF Code to all Supplemental Life Product for Product 72'

UPDATE	DO
SET		[MedicalProductBAFFCode]	=	'72',
		[MedicalOptionBAFFCode] 	= DOM.[OptionBAFFCode]
FROM	DataOutNorthsidePayroll DO
		INNER JOIN DataOutNorthsidePayroll DOM
			ON		DOM.[mapJobsID]		=	DO.[mapJobsID]
			AND 	DOM.[PersonsID]		=	DO.[PersonsID]
			AND		DOM.[ProductBAFFCode]	=	'72'
			AND		DO.[ProductBAFFCode]	=	'14'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Create table to loop through all scenarios for SuppLife as
	configured in the carNISDSuppLife table
*************************************************************************/	
DECLARE @intSLCur as int
DECLARE @intSLTotal as int
DECLARE @varSQL as varchar(8000)
DECLARE @varSuppLifeAmt as varchar(80)
DECLARE @varComparison as varchar(8)
DECLARE @intAmtCode as int
DECLARE @intProcessOrder as int

CREATE TABLE #carSL
(
	RecordID	int Identity(1,1),
	SuppLifeAmt varchar(80),
	Comparison varchar(8),
	ProcessOrder int, 
	AmtCode int
)
	
INSERT 	INTO #carSL (SuppLifeAmt, Comparison, AmtCode, ProcessOrder)
SELECT 	DISTINCT  SuppLifeAmt, Comparison, AmtCode, ProcessOrder
FROM	carNISDSuppLife
WHERE	mapJobsID = @intJobsID
AND		ActiveDeduction = 1

SELECT	@intSLTotal = count(*)
FROM	#carSL

SET @intSLCur = 0

--@decRate = EmployeeCost
--@decRatePer = RatePer

WHILE(@intSLCur < @intSLTotal)
BEGIN

	SET @intSLCur = @intSLCur + 1
	
	SELECT	@varSuppLifeAmt  	=	SuppLifeAmt,
			@varComparison 		=	Comparison,
			@intAmtCode			=	AmtCode,
			@intProcessOrder	=	ProcessOrder
	FROM	#carSL c
	WHERE	c.RecordID = @intSLCur
	
	IF(@intAmtCode = 1)
	BEGIN

	SET @varSQL = '
	UPDATE DO
	SET		SEQ = c.[SEQ],
			AMT = PC.[PayPeriodCostPost],
			Cafe = c.[Cafe],
			SuppLifeVolume = PC.[Volume],
			SuppLifeCalculatedPreTaxDeduction = 0,
			SuppLifeCampusPostTaxDeduction = PC.[PayPeriodCostPost]
	FROM	DataOutNorthsidePayroll DO
			INNER JOIN carNISDSuppLife c
				ON		c.[mapJobsID]				=	DO.[mapJobsID]
				AND		c.[SuppLifeProductBAFFCode]	=	DO.[ProductBAFFCode]
				AND		c.[SuppLifeOptionBAFFCode]	=	DO.[OptionBAFFCode]
				AND		c.[MedicalProductBAFFCode]	=	DO.[MedicalProductBAFFCode]
				AND		c.[MedicalOptionBAFFCode]	=	DO.[MedicalOptionBAFFCode]
				AND		c.[PTSFlag]					=	DO.[TaxSheltering]
				AND		c.[ProcessOrder]			=	DO.[ProcessOrder]
				AND		c.[ActiveDeduction]			=	1	
			INNER JOIN PersonCoverage50 PC
				ON	 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
				AND		PC.[PersonsID]		=	DO.[PersonsID]
			INNER JOIN camProducts PROD
				ON		PROD.[EmployersID]	=	PC.[EmployersID]
				AND		PROD.[ProductsID]	=	PC.[ProductsID]
				AND		PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
			INNER JOIN camOptions OPT
				ON		OPT.[EmployersID]	=	PC.[EmployersID]
				AND		OPT.[ProductsID]	=	PC.[ProductsID]
				AND		OPT.[OptionsID]		=	PC.[OptionsID]

	WHERE	DO.[mapJobsID] = ' + CAST(@intJobsID as varchar) + '
	AND		PC.[Volume] ' + @varComparison + ' ' + @varSuppLifeAmt + '
	AND		c.[Comparison] = '''  + @varComparison + '''
	AND		DO.[ProcessOrder] = ' + CAST(@intProcessOrder as varchar) + '
	'

	END

	IF(@intAmtCode = 2)
	BEGIN

	SET @varSQL = '
	UPDATE DO
	SET		SEQ = c.[SEQ],
			AMT = CAST((' + @varSuppLifeAmt + '/' + CAST(@decRatePer as varchar) + '*' + CAST(@decRate as varchar) + ') / ' + @varSuppLifeAmtFactor + ' as decimal(18,2)),
			Cafe = c.[Cafe],
			SuppLifeVolume = PC.[Volume],
			SuppLifeCalculatedPreTaxDeduction = CAST((' + @varSuppLifeAmt + '/' + CAST(@decRatePer as varchar) + '*' + CAST(@decRate as varchar) + ') / ' + @varSuppLifeAmtFactor + ' as decimal(18,2)),
			SuppLifeCampusPostTaxDeduction = 0
	FROM	DataOutNorthsidePayroll DO
			INNER JOIN carNISDSuppLife c
				ON		c.[mapJobsID]				=	DO.[mapJobsID]
				AND		c.[SuppLifeProductBAFFCode]	=	DO.[ProductBAFFCode]
				AND		c.[SuppLifeOptionBAFFCode]	=	DO.[OptionBAFFCode]
				AND		c.[MedicalProductBAFFCode]	=	DO.[MedicalProductBAFFCode]
				AND		c.[MedicalOptionBAFFCode]	=	DO.[MedicalOptionBAFFCode]
				AND		c.[PTSFlag]					=	DO.[TaxSheltering]
				AND		c.[ProcessOrder]			=	DO.[ProcessOrder]
				AND		c.[ActiveDeduction]			=	1
			INNER JOIN PersonCoverage50 PC
				ON	 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
				AND		PC.[PersonsID]		=	DO.[PersonsID]
			INNER JOIN camProducts PROD
				ON		PROD.[EmployersID]	=	PC.[EmployersID]
				AND		PROD.[ProductsID]	=	PC.[ProductsID]
				AND		PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
			INNER JOIN camOptions OPT
				ON		OPT.[EmployersID]	=	PC.[EmployersID]
				AND		OPT.[ProductsID]	=	PC.[ProductsID]
				AND		OPT.[OptionsID]		=	PC.[OptionsID]
	WHERE	DO.[mapJobsID] = ' + CAST(@intJobsID as varchar) + '
	AND		PC.[Volume] ' + @varComparison + ' ' + @varSuppLifeAmt + '
	AND		c.[Comparison] = '''  + @varComparison + '''
	AND		DO.[ProcessOrder] = ' + CAST(@intProcessOrder as varchar) + '
	'

	END
	
	IF(@intAmtCode = 3)
	BEGIN

	SET @varSQL = '
	UPDATE DO
	SET		SEQ = c.[SEQ],
			AMT = CAST(PC.[PayPeriodCostPost] - ((' + @varSuppLifeAmt + '/' + CAST(@decRatePer as varchar) + '*' + CAST(@decRate as varchar) + ') / ' + @varSuppLifeAmtFactor + ') as decimal(18,2)),
			Cafe = c.[Cafe],
			SuppLifeVolume = PC.[Volume],
			SuppLifeCampusPostTaxDeduction = PC.[PayPeriodCostPost],
			SuppLifeCalculatedPreTaxDeduction = CAST((' + @varSuppLifeAmt + '/' + CAST(@decRatePer as varchar) + '*' + CAST(@decRate as varchar) + ') / ' + @varSuppLifeAmtFactor + ' as decimal(18,2))
	FROM	DataOutNorthsidePayroll DO
			INNER JOIN carNISDSuppLife c
				ON		c.[mapJobsID]				=	DO.[mapJobsID]
				AND		c.[SuppLifeProductBAFFCode]	=	DO.[ProductBAFFCode]
				AND		c.[SuppLifeOptionBAFFCode]	=	DO.[OptionBAFFCode]
				AND		c.[MedicalProductBAFFCode]	=	DO.[MedicalProductBAFFCode]
				AND		c.[MedicalOptionBAFFCode]	=	DO.[MedicalOptionBAFFCode]
				AND		c.[PTSFlag]					=	DO.[TaxSheltering]
				AND		c.[ProcessOrder]			=	DO.[ProcessOrder]
				AND		c.[ActiveDeduction]			=	1
			INNER JOIN PersonCoverage50 PC
				ON	 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
				AND		PC.[PersonsID]		=	DO.[PersonsID]
			INNER JOIN camProducts PROD
				ON		PROD.[EmployersID]	=	PC.[EmployersID]
				AND		PROD.[ProductsID]	=	PC.[ProductsID]
				AND		PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
			INNER JOIN camOptions OPT
				ON		OPT.[EmployersID]	=	PC.[EmployersID]
				AND		OPT.[ProductsID]	=	PC.[ProductsID]
				AND		OPT.[OptionsID]		=	PC.[OptionsID]

	WHERE	DO.[mapJobsID] = ' + CAST(@intJobsID as varchar) + '
	AND		PC.[Volume] ' + @varComparison + ' ' + @varSuppLifeAmt + '
	AND		c.[Comparison] = '''  + @varComparison + '''
	AND		DO.[ProcessOrder] = ' + CAST(@intProcessOrder as varchar) + '
	'

	END	


	EXEC (@varSQL)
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

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsidePayroll', 'EffectiveDate',	112, 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutNorthsidePayroll', 'StaffID', '-', ''
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutNorthsidePayroll', 'Amt', '.', ''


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
																	AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''')
																	AND ISNULL(A.[OptionBAFFCode],'''')	= ISNULL(B.[OptionBAFFCode],'''')
																	AND	ISNULL(A.[CoverageLevelBAFFCode],'''') = ISNULL(B.[CoverageLevelBAFFCode],'''')
																	AND	ISNULL(A.[TRSFlag],'''')	= ISNULL(B.[TRSFlag],'''')
																	AND ISNULL(A.[ProcessOrder],0)  = ISNULL(B.[ProcessOrder],0)
																	AND ISNULL(A.[Seq],'''') = ISNULL(B.[Seq],'''')
																	AND	ISNULL(B.[ActionFlag],'''') NOT IN (''CT'',''TT'')
																	AND	ISNULL(A.[BAFFPayCycle],'''') = ISNULL(B.[BAFFPayCycle],'''')
																	',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		/**********************************************************************************************	
				Set RecID for Changed or Deleted records
		**********************************************************************************************/
		SET @varLogMsg = 'Set RecID for Changed or Deleted records'
		
		UPDATE	DO
		SET		[RecID] = CASE 
							WHEN [ActionFlag] = 'T' THEN 'D' 
							WHEN ISNULL([ActionFlag],'') != '' THEN 'C'
						  END
		FROM	DataOutNorthsidePayroll DO
		WHERE	DO.[mapJobsID] = @intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		
		/**********************************************************************************************	
				Set Effective Date = Coverage End Date for termed records
				(ActionFlag = 'T' or 'TC')
				
				TD #2890 
				
		**********************************************************************************************/
		SET @varLogMsg = 'Set Effective Date = Coverage End Date for termed records'
		
		UPDATE	DO
		SET		[EffectiveDate] = dbo.mapMaxDate(PC.[CoverageEndDate],DateAdd(d,-1,PC.[CoverageChangeDate]))
		FROM	DataOutNorthsidePayroll DO
				INNER JOIN Persons50 P
					ON 	P.[mapJobsID] 	= 	DO.[mapJobsID]
					AND P.[PersonsID] 	= 	DO.[PersonsID]
				INNER JOIN PersonCoverage50 PC
					ON PC.[mapJobsID] 	= 	DO.[mapJobsID]
					AND PC.[PersonsID] 	= 	DO.[PersonsID]
					AND PC.[ProductsID] = 	DO.[CampusProductsID]		
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] LIKE 'T%'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		/**********************************************************************************************	
				Set Effective Date to greatest of:
				Coverage Change and ProductPlanStartDate 
				for active elections
		**********************************************************************************************/
/*	
		SET @varLogMsg = 'Set Effective Date to Coverage Change Date for active elections'
		
		UPDATE	DO
		SET		[EffectiveDate] = PC.[CoverageChangeDate]
		FROM	DataOutNorthsidePayroll DO
				INNER JOIN Persons50 P
					ON 	P.[mapJobsID] = DO.[mapJobsID]
					AND P.[PersonsID] = DO.[PersonsID]
				INNER JOIN PersonCoverage50 PC
					ON PC.[mapJobsID] = DO.[mapJobsID]
					AND PC.[ProductsID] = DO.[CampusProductsID]		
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag],'T') != 'T'	
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
*/

		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		
		SET @varLogMsg = 'Update Demographic Information from Campus for Records added back'
		
		UPDATE	DO
		SET		[LastName] = P.[LastName],
				[FirstName] = P.[FirstName]
		FROM	DataOutNorthsidePayroll DO
				INNER JOIN Persons50 P
					ON 	P.[mapJobsID] = DO.[mapJobsID]
					AND P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] LIKE 'T%'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		

		/**********************************************************************************************	
				Update ActionFlag to N for records previously Error 4 (New elections prior to 1st of month)
		**********************************************************************************************/
		
		SET @varLogMsg = 'Update ActionFlag to N for records previously Error 4'
		
		--TD # 3093 - Included RecID since it is NULL when ActionFlag is NULL		
		UPDATE	DO
		SET		ActionFlag = 'N',
				RecID = ADO.[RecID]
		FROM	DataOutNorthsidePayroll DO
				INNER JOIN ArchiveDataOutNorthsidePayroll ADO
					ON ADO.[mapJobsID] 		= DO.[mapJobsID]
					AND ADO.[PersonsID] 	= DO.[PersonsID]
					AND ADO.[Code] 			= DO.[Code]
					AND	ADO.[ProcessOrder]  = DO.[ProcessOrder]
					AND	ADO.[ActionFlag]	= 'N'
					AND	ADO.[ErrorFlag]		= '4'
					AND	DO.[ActionFlag]		IS NULL
					AND DO.[ErrorFlag]		IS NULL
		WHERE	DO.[mapJobsID] = @intJobsID		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
						


		/**********************************************************************************************	
				Mark TaxShelteringChanged flag
		**********************************************************************************************/
		SET @varLogMsg = 'Mark TaxShelteringChanged flag'
		
		UPDATE	DO
		SET		[TaxShelteringChanged] = 1
		FROM	DataOutNorthsidePayroll DO
				INNER JOIN ArchiveDataOutNorthsidePayroll ADO
					ON 	ADO.[mapJobsID] 						= DO.[mapJobsID]
					AND ADO.[PersonsID] 						= DO.[PersonsID]
					AND ISNULL(ADO.[ProductBAFFCode],'') 		= ISNULL(DO.[ProductBAFFCode],'')
					/*
					AND ISNULL(ADO.[OptionBAFFCode],'')			= ISNULL(DO.[OptionBAFFCode],'')
					AND	ISNULL(ADO.[CoverageLevelBAFFCode],'') 	= ISNULL(DO.[CoverageLevelBAFFCode],'')
					AND	ISNULL(ADO.[TRSFlag],'')				= ISNULL(DO.[TRSFlag],'')
					AND ISNULL(ADO.[ProcessOrder],0)  			= ISNULL(DO.[ProcessOrder],0)
					AND ISNULL(ADO.[Seq],'') 					= ISNULL(DO.[Seq],'')
					AND	ISNULL(ADO.[BAFFPayCycle],'')			= ISNULL(DO.[BAFFPayCycle],'')					
					*/
					AND	ISNULL(ADO.[TaxSheltering],'')			!= ISNULL(DO.[TaxSheltering],'')						
		WHERE	DO.[mapJobsID] = @intJobsID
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
	Date Formatting for Terms added back (if needed)
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsidePayroll', 'EffectiveDate',	112, 	0




/*************************************************************************
	Errors
*************************************************************************/


SET @varLogMsg = 'ErrorFlag #1 - Remove records without a deduction code'

UPDATE	DO
SET		ErrorFlag = '1'
FROM	DataOutNorthsidePayroll DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[Code],'') = ''
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	
SET @varLogMsg = 'ErrorFlag #2 - Remove Supplemental Life Records without a deduction amount'

UPDATE	DO
SET		ErrorFlag = '2'
FROM	DataOutNorthsidePayroll DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[Amt]	IS NULL
AND		DO.[ProductBAFFCode] IN
		(	
			SELECT DISTINCT SuppLifeProductBAFFCode
			FROM	carNISDSuppLife c
			WHERE	c.[mapJobsID] = @intJobsID
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/**********************************************************************************************	
		Error records from the file which are termed but are flagged to not add back
		as terminations (902)
**********************************************************************************************/

SET @varLogMsg = 'ErrorFlag #3 - Remove Terms from file as indicated in carNISDPayrollDedCode table'

UPDATE	DO
SET		ErrorFlag = '3'
FROM	DataOutNorthsidePayroll DO
		INNER JOIN carNISDPayrollDedCode c
			ON 	c.[mapJobsID] 		= 	DO.[mapJobsID]
			AND c.[DeductionCode] 	= 	DO.[Code]
			AND c.[AddBackAsTerm]  	= 	0
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] LIKE 'T%' OR DO.[ActionFlag] LIKE 'C%'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/**********************************************************************************************	
		Error records from the file which are new but future effective past 1st of following month
		on CY pulls
**********************************************************************************************/
IF(@intNextYearMode = 0)
BEGIN

	SET @varLogMsg = 'ErrorFlag #4 - Remove New elections from file when effective date past 1st of month'

	UPDATE	DO
	SET		ErrorFlag = '4'
	FROM	DataOutNorthsidePayroll DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		DO.[ActionFlag] = 'N'
	AND		CAST(DO.[EffectiveDate] as datetime) > CAST(dbo.mapGetFirstOfTheMonthFollowingDate(getdate()) as datetime)
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

END
/**********************************************************************************************	
		Error records from the file which are new but future effective past 1st of following month
**********************************************************************************************/

SET @varLogMsg = 'ErrorFlag #5 - Remove Term elections from file when effective date past 1st of month'

UPDATE	DO2
SET		ErrorFlag = '5'
FROM	DataOutNorthsidePayroll DO1
		INNER JOIN DataOutNorthsidePayroll DO2
			ON DO1.[mapJobsID] 			= DO2.[mapJobsID]
			AND DO1.[PersonsID] 		= DO2.[PersonsID]
			AND DO1.[ProductBAFFCode] 	= DO2.[ProductBAFFCode]
			AND	DO1.[ProcessOrder]    	= DO2.[ProcessOrder]
			AND DO1.[ActionFlag] 		= 'N'
			AND DO2.[ActionFlag] 		= 'T'
			AND	ISNULL(DO1.[ErrorFlag],'') = '4'
			AND	DO2.[ErrorFlag] IS NULL
WHERE	DO1.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/**********************************************************************************************	
		Error terms already sent
**********************************************************************************************/

SET @varLogMsg = 'ErrorFlag #6 - Remove terms already sent'

UPDATE	DO
SET		ErrorFlag = '6'
FROM	DataOutNorthsidePayroll DO
		INNER JOIN ArchiveDataOutNorthsidePayroll ADO
			ON ADO.[mapJobsID] 				= DO.[mapJobsID]
			AND ADO.[PersonsID] 			= DO.[PersonsID]
			AND ADO.[Code] 					= DO.[Code]
			AND ISNULL(DO.[ActionFlag],'')	= 'T'
			AND ISNULL(ADO.[ActionFlag],'') = 'T'
			AND	DO.[ErrorFlag] IS NULL
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/**********************************************************************************************	
		Remove Terms due to PayCycle change ONLY
**********************************************************************************************/

SET @varLogMsg = 'ErrorFlag #7 - Remove terms due to PayCycle change ONLY'

UPDATE	DO
SET		ErrorFlag = '7',
		ActionFlag = 'PC'
FROM	DataOutNorthsidePayroll DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID]		=	DO.[mapJobsID]
			AND P.[PersonsID]		=	DO.[PersonsID]
			AND	DO.[ActionFlag] 	= 'T'
		INNER JOIN camPayCycle PAY
			ON PAY.[PayCycleID] 	= P.[PayCycleID]
			AND	PAY.[EmployerKey]	!= 	DO.[BAFFPayCycle]
WHERE	DO.[mapJobsID] = @intJobsID
AND 	ISNULL(DO.[ActionFlag],'')	= 'T'
AND		DO.[ErrorFlag] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/**********************************************************************************************	
		TD #3497
		Error records from the file which are terms future effective past 1st of following month
		on CY pulls
**********************************************************************************************/
IF(@intNextYearMode = 0)
BEGIN

	SET @varLogMsg = 'ErrorFlag #8 - Remove term elections from file when effective date past 1st of month'

	UPDATE	DO
	SET		ErrorFlag = '8'
	FROM	DataOutNorthsidePayroll DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		DO.[ActionFlag] = 'T'
	AND		CAST(DO.[EffectiveDate] as datetime) > CAST(dbo.mapGetFirstOfTheMonthFollowingDate(getdate()) as datetime)
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

END

/**********************************************************************************************	
		Update ActionFlag to TC for Termination due to Option Change
**********************************************************************************************/

SET @varLogMsg = 'Update ActionFlag to TC for Termination due to Option Change'

UPDATE	DO2
SET		[ActionFlag] = 'TC',
		-- TD #3094 (option / Coverage level change - use coveragechangedate -1 day)
		[EffectiveDate] = DateAdd(d,-1,PC.[CoverageChangeDate])
FROM	DataOutNorthsidePayroll DO1
		INNER JOIN DataOutNorthsidePayroll DO2
			ON DO1.[mapJobsID] = DO2.[mapJobsID]
			AND DO1.[PersonsID] = DO2.[PersonsID]
			AND DO1.[ProductBAFFCode] = DO2.[ProductBAFFCode]
			AND	DO1.[ProcessOrder]    = DO2.[ProcessOrder]
			AND ISNULL(DO1.[ErrorFlag],'') = ISNULL(DO2.[ErrorFlag],'')
			AND DO1.[ActionFlag] = 'N'
			AND DO2.[ActionFlag] = 'T'
			AND	DO1.[ErrorFlag] IS NULL
			AND	DO2.[ErrorFlag] IS NULL
		INNER JOIN camProducts PROD
			ON	PROD.[EmployerKey] 	= DO2.[ProductBAFFCode]
			AND PROD.[ProductsID] 	= DO2.[CampusProductsID]
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]	=	DO2.[mapJobsID]
			AND	PC.[PersonsID]	=	DO2.[PersonsID]
			AND	PC.[ProductsID]	=	PROD.[ProductsID]
WHERE	DO1.[mapJobsID] = @intJobsID		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/**********************************************************************************************	
		Format Dates 
**********************************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsidePayroll', 'EffectiveDate',	112, 0


/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1



/**********************************************************************************************	
		Apply Track Changes logic for those records we do not wish to archive
		-- Employee changes Deduction and terms in specified time period.
**********************************************************************************************/

CREATE TABLE #TC
(
	RecordID int,
	Amt varchar(7),
	EffectiveDate datetime,
	TermDate datetime,
	ProductBAFFCode varchar(5),
	OptionBAFFCode varchar(5),
	CoverageLevelBAFFCode varchar(5),
	ProductsID int,
	OptionsID int
)

SET @varLogMsg = 'Insert records into #TC for Change + Term in same file non Supp Life'

IF(@intNextYearMode=1)
BEGIN
	INSERT INTO #TC (RecordID, Amt, EffectiveDate, TermDate, ProductBAFFCode, OptionBAFFCode, CoverageLevelBAFFCode, ProductsID, OptionsID)
	SELECT	DO.RecordID, 
			CAST(CAST( ((PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost]) * 100) as int) as varchar),
			dbo.mapMax3Date(PC.[CoverageCostChangeDate],PC.[CoverageChangeDate],PROD.[ProductPlanStartDate]),
			dbo.mapMaxDate(PC.[CoverageEndDate],DateAdd(d,-1,PC.[CoverageBeginDate])),
			PROD.EmployerKey,
			OPT.EmployerKey,
			PC.eeCoverageLevelsID,
			PC.ProductsID,
			PC.OptionsID
	FROM	DataOutNorthsidePayroll DO
			INNER JOIN PersonCoverage50 PC
				ON	PC.[mapJobsID] = DO.[mapJobsID]
				AND PC.[PersonsID] = DO.[PersonsID]
				AND PC.[ProductsID] = DO.[CampusProductsID]
			INNER JOIN camProducts PROD
				ON PROD.[ProductsID] = DO.[CampusProductsID]
			INNER JOIN camOptions OPT
				ON OPT.[OptionsID] = PC.[OptionsID]			
	WHERE	DO.[mapjobsID] = @intJobsID
	AND		DO.[ActionFlag] = 'T'
	AND		DO.[ErrorFlag] IS NULL
	-- DO NOT Add these records for SuppLife product.
	AND		DO.[ProductBAFFCode] NOT IN
	(
		SELECT Distinct SuppLifeProductBAFFCode
		FROM   carNISDSuppLife 
		WHERE mapJobsID = @intJobsID
	)
	AND		CAST(CAST(Amt as decimal(18,2))/100 as decimal(18,2)) != (PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost])
	-- Added 1/8/08 to try and eliminate from consideration those records who term and change amount to
	-- zero since zero is a standard amount when terming many products and not an additional change
	AND		(PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost]) > 0
END
ELSE
BEGIN
	INSERT INTO #TC (RecordID, Amt, EffectiveDate, TermDate, ProductBAFFCode, OptionBAFFCode, CoverageLevelBAFFCode, ProductsID, OptionsID)
	SELECT	DO.RecordID, 
			CAST(CAST( ((PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost]) * 100) as int) as varchar),
			dbo.mapMaxDate(PC.[CoverageCostChangeDate],PC.[CoverageChangeDate]),
			dbo.mapMaxDate(PC.[CoverageEndDate],DateAdd(d,-1,PC.[CoverageBeginDate])),
			PROD.EmployerKey,
			OPT.EmployerKey,
			PC.eeCoverageLevelsID,
			PC.ProductsID,
			PC.OptionsID
	FROM	DataOutNorthsidePayroll DO
			INNER JOIN PersonCoverage50 PC
				ON	PC.[mapJobsID] = DO.[mapJobsID]
				AND PC.[PersonsID] = DO.[PersonsID]
				AND PC.[ProductsID] = DO.[CampusProductsID]
			INNER JOIN camProducts PROD
				ON PROD.[ProductsID] = DO.[CampusProductsID]
			INNER JOIN camOptions OPT
				ON OPT.[OptionsID] = PC.[OptionsID]			
	WHERE	DO.[mapjobsID] = @intJobsID
	AND		DO.[ActionFlag] = 'T'
	AND		DO.[ErrorFlag] IS NULL
	-- DO NOT Add these records for SuppLife product.
	AND		DO.[ProductBAFFCode] NOT IN
	(
		SELECT Distinct SuppLifeProductBAFFCode
		FROM   carNISDSuppLife 
		WHERE mapJobsID = @intJobsID
	)
	AND		CAST(CAST(Amt as decimal(18,2))/100 as decimal(18,2)) != (PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost])
	-- Added 1/8/08 to try and eliminate from consideration those records who term and change amount to
	-- zero since zero is a standard amount when terming many products and not an additional change
	AND		(PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost]) > 0

END
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



SET @varLogMsg = 'Insert records into #TC for Change + Term in same file Supp Life - Seq NULL'

IF(@intNextYearMode=1)
BEGIN
	INSERT INTO #TC (RecordID, Amt, EffectiveDate, TermDate, ProductBAFFCode, OptionBAFFCode, CoverageLevelBAFFCode, ProductsID, OptionsID)
	SELECT	DISTINCT DO.RecordID, 
			ISNULL((DO1.[SuppLifeCampusPostTaxDeduction] * 100),DO.[Amt]) ,
			dbo.mapMax3Date(PC.[CoverageCostChangeDate],PC.[CoverageChangeDate],PROD.[ProductPlanStartDate]),
			dbo.mapMaxDate(PC.[CoverageEndDate],DateAdd(d,-1,PC.[CoverageBeginDate])),
			PROD.EmployerKey,
			OPT.EmployerKey,
			PC.eeCoverageLevelsID,
			PC.ProductsID,
			PC.OptionsID
	FROM	DataOutNorthsidePayroll DO
			LEFT JOIN DataOutNorthsidePayroll DO1
				ON	DO1.[mapJobsID] 	  = DO.[mapJobsID]
				AND DO1.[PersonsID] 	  = DO.[PersonsID]
				AND DO1.[CampusProductsID]	  = DO.[CampusProductsID]
				AND ISNULL(DO1.[Seq],'')  = 1
			INNER JOIN PersonCoverage50 PC
				ON	PC.[mapJobsID] = DO.[mapJobsID]
				AND PC.[PersonsID] = DO.[PersonsID]
				AND PC.[ProductsID] = DO.[CampusProductsID]	
			INNER JOIN camProducts PROD
				ON PROD.[ProductsID] = DO.[CampusProductsID]
			INNER JOIN camOptions OPT
				ON OPT.[OptionsID] = PC.[OptionsID]			
	WHERE	DO.[mapjobsID] = @intJobsID
	AND		DO.[ActionFlag] = 'T'
	AND		DO.[ErrorFlag] IS NULL
	AND		DO.[Seq] IS NULL
	-- Supp Life records for SuppLife product(s).
	AND		DO.[ProductBAFFCode] IN
	(
		SELECT Distinct SuppLifeProductBAFFCode
		FROM   carNISDSuppLife 
		WHERE mapJobsID = @intJobsID
	)
	-- Added 1/8/08 to try and eliminate from consideration those records who term and change amount to
	-- zero since zero is a standard amount when terming many products and not an additional change
	AND		(PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost]) > 0
END
ELSE
BEGIN
	INSERT INTO #TC (RecordID, Amt, EffectiveDate, TermDate, ProductBAFFCode, OptionBAFFCode, CoverageLevelBAFFCode, ProductsID, OptionsID)
	SELECT	DISTINCT DO.RecordID, 
			ISNULL((DO1.[SuppLifeCampusPostTaxDeduction] * 100),DO.[Amt]) ,
			dbo.mapMaxDate(PC.[CoverageCostChangeDate],PC.[CoverageChangeDate]),
			dbo.mapMaxDate(PC.[CoverageEndDate],DateAdd(d,-1,PC.[CoverageBeginDate])),
			PROD.EmployerKey,
			OPT.EmployerKey,
			PC.eeCoverageLevelsID,
			PC.ProductsID,
			PC.OptionsID
	FROM	DataOutNorthsidePayroll DO
			LEFT JOIN DataOutNorthsidePayroll DO1
				ON	DO1.[mapJobsID] 	  = DO.[mapJobsID]
				AND DO1.[PersonsID] 	  = DO.[PersonsID]
				AND DO1.[CampusProductsID]	  = DO.[CampusProductsID]
				AND ISNULL(DO1.[Seq],'')  = 1
			INNER JOIN PersonCoverage50 PC
				ON	PC.[mapJobsID] = DO.[mapJobsID]
				AND PC.[PersonsID] = DO.[PersonsID]
				AND PC.[ProductsID] = DO.[CampusProductsID]	
			INNER JOIN camProducts PROD
				ON PROD.[ProductsID] = DO.[CampusProductsID]
			INNER JOIN camOptions OPT
				ON OPT.[OptionsID] = PC.[OptionsID]			
	WHERE	DO.[mapjobsID] = @intJobsID
	AND		DO.[ActionFlag] = 'T'
	AND		DO.[ErrorFlag] IS NULL
	AND		DO.[Seq] IS NULL
	-- Supp Life records for SuppLife product(s).
	AND		DO.[ProductBAFFCode] IN
	(
		SELECT Distinct SuppLifeProductBAFFCode
		FROM   carNISDSuppLife 
		WHERE mapJobsID = @intJobsID
	)
	-- Added 1/8/08 to try and eliminate from consideration those records who term and change amount to
	-- zero since zero is a standard amount when terming many products and not an additional change
	AND		(PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost]) > 0
END
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*
SET @varLogMsg = 'Update records into #TC for Change + Term in same file Supp Life - Seq 1'

UPDATE 	t
SET  	Amt = CAST((CAST(t.[Amt] as decimal(18,2)) + DO1.[SuppLifeCampusPostTaxDeduction] CAST(DO.[Amt] as decimal(18,2)) ) * 100 as varchar)
FROM	#TC t
		INNER JOIN DataOutNorthsidePayroll DO
			ON t.[RecordID] = DO.[RecordID]
		INNER JOIN DataOutNorthsidePayroll DO1
			ON	DO1.[mapJobsID] 	  = DO.[mapJobsID]
			AND DO1.[PersonsID] 	  = DO.[PersonsID]
			AND DO1.[CampusProductsID]	  = DO.[CampusProductsID]
			AND ISNULL(DO1.[Seq],'')  = 1
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID] = DO.[mapJobsID]
			AND PC.[PersonsID] = DO.[PersonsID]
			AND PC.[ProductsID] = DO.[CampusProductsID]	
		INNER JOIN camProducts PROD
			ON PROD.[ProductsID] = DO.[CampusProductsID]
		INNER JOIN camOptions OPT
			ON OPT.[OptionsID] = PC.[OptionsID]			
WHERE	DO.[mapjobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[ErrorFlag] IS NULL
-- Supp Life records for SuppLife product(s).
AND		DO.[ProductBAFFCode] IN
(
	SELECT Distinct SuppLifeProductBAFFCode
	FROM   carNISDSuppLife 
	WHERE mapJobsID = @intJobsID
)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

*/

SET @varLogMsg = 'Remove Life records from #TC for Change + Term where amounts match'

DELETE t
FROM #TC t
	INNER JOIN DataOutNorthsidePayroll DO
		ON t.[RecordID] = DO.[RecordID]
	INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID] = DO.[mapJobsID]
			AND PC.[PersonsID] = DO.[PersonsID]
			AND PC.[ProductsID] = DO.[CampusProductsID]	
	INNER JOIN camProducts PROD
		ON PROD.[ProductsID] = DO.[CampusProductsID]
	INNER JOIN camOptions OPT
		ON OPT.[OptionsID] = PC.[OptionsID]					
WHERE DO.[mapJobsID] = @intJobsID
AND t.ProductBAFFCode IN 
(
	SELECT Distinct SuppLifeProductBAFFCode
	FROM   carNISDSuppLife 
	WHERE mapJobsID = @intJobsID
)
AND  CAST( ((PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost]) * 100) as int) = CAST(t.[Amt] as decimal(18,2))
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



SET @varLogMsg = 'Update life records for #TC for Change + Term to set current amount'

UPDATE t
SET	Amt = CAST( ((PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost]) * 100) as int) 
FROM #TC t
	INNER JOIN DataOutNorthsidePayroll DO
		ON t.[RecordID] = DO.[RecordID]
	INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID] = DO.[mapJobsID]
			AND PC.[PersonsID] = DO.[PersonsID]
			AND PC.[ProductsID] = DO.[CampusProductsID]	
	INNER JOIN camProducts PROD
		ON PROD.[ProductsID] = DO.[CampusProductsID]
	INNER JOIN camOptions OPT
		ON OPT.[OptionsID] = PC.[OptionsID]					
WHERE DO.[mapJobsID] = @intJobsID
AND t.ProductBAFFCode IN 
(
	SELECT Distinct SuppLifeProductBAFFCode
	FROM   carNISDSuppLife 
	WHERE mapJobsID = @intJobsID
)
AND  CAST( ((PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost]) * 100) as int) != CAST(t.[Amt] as decimal(18,2))
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		




SET @varLogMsg = 'Insert Change records into DO for Change + Term in same file'

INSERT INTO DataOutNorthsidePayroll
(
	[mapEmployersID], 
	[mapJobsID], 
	[mapFileLoadLogID], 
	[PersonsID], 
	[SubscriberMapperID], 
	[IsSubscriber], 
	[PersonsMapperID], 
	[MapperID], 
	[RecID],
	[StaffID], 
	[FirstName], 
	[LastName], 
	[Freq],
	[Code],
	[Seq],
	[Amt],
	[Rem],
	[Cafe],
	[EffectiveDate], 
	[ProductBAFFCode], 
	[TRSFlag], 
	[OptionBAFFCode], 
	[TaxSheltering], 
	[AdditionalRecordType],
	[CoverageLevelBAFFCode], 
	[CampusProductsID], 
	[CampusOptionsID], 
	[ProcessOrder], 
	[IncludeInFile], 
	[ArchiveData],
	[ActionFlag],
	[TaxShelteringChanged],
	[BAFFPayCycle]
)
SELECT DISTINCT 
	DO.[mapEmployersID], 
	DO.[mapJobsID], 
	DO.[mapFileLoadLogID],
	DO.[PersonsID], 
	DO.[MapperID], 
	DO.[IsSubscriber],  
	DO.[MapperID], 
	DO.[MapperID], 
	'C',
	DO.[StaffID], 
	DO.[FirstName], 
	DO.[LastName], 
	DO.[Freq], 
	DO.[Code],
	DO.[Seq],
	t.[Amt],
	DO.[Rem], 
	DO.[Cafe],
	t.[EffectiveDate],
	t.[ProductBAFFCode], 
	DO.[TRSFlag],
	t.[OptionBAFFCode], 
	DO.[TaxSheltering], 
	DO.[AdditionalRecordType],
	DO.[CoverageLevelBAFFCode], 
	t.[ProductsID], 
	t.[OptionsID], 
	DO.[ProcessOrder], 
	DO.[IncludeInFile],
	DO.[ArchiveData],
	'CT',
	DO.[TaxShelteringChanged],
	DO.[BAFFPayCycle]
FROM 	DataOutNorthsidePayroll DO
		INNER JOIN #TC t
			ON t.[RecordID] = DO.[RecordID]
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

SET @varLogMsg = 'Insert Term records into DO for Change + Term in same file'

INSERT INTO DataOutNorthsidePayroll
(
	[mapEmployersID], 
	[mapJobsID], 
	[mapFileLoadLogID], 
	[PersonsID], 
	[SubscriberMapperID], 
	[IsSubscriber], 
	[PersonsMapperID], 
	[MapperID], 
	[RecID],
	[StaffID], 
	[FirstName], 
	[LastName], 
	[Freq],
	[Code],
	[Seq],
	[Amt],
	[Rem],
	[Cafe],
	[EffectiveDate], 
	[ProductBAFFCode], 
	[TRSFlag], 
	[OptionBAFFCode], 
	[TaxSheltering], 
	[AdditionalRecordType],
	[CoverageLevelBAFFCode], 
	[CampusProductsID], 
	[CampusOptionsID], 
	[ProcessOrder], 
	[IncludeInFile], 
	[ArchiveData],
	[ActionFlag],
	[TaxShelteringChanged],
	[BAFFPayCycle]
)
SELECT DISTINCT 
	DO.[mapEmployersID], 
	DO.[mapJobsID], 
	DO.[mapFileLoadLogID],
	DO.[PersonsID], 
	DO.[MapperID], 
	DO.[IsSubscriber],  
	DO.[MapperID], 
	DO.[MapperID], 
	'D',
	DO.[StaffID], 
	DO.[FirstName], 
	DO.[LastName], 
	DO.[Freq], 
	DO.[Code],
	DO.[Seq],
	t.[Amt],
	DO.[Rem], 
	DO.[Cafe],
	t.[TermDate],
	t.[ProductBAFFCode], 
	DO.[TRSFlag],
	t.[OptionBAFFCode], 
	DO.[TaxSheltering], 
	DO.[AdditionalRecordType],
	DO.[CoverageLevelBAFFCode], 
	t.[ProductsID], 
	t.[OptionsID], 
	DO.[ProcessOrder], 
	DO.[IncludeInFile],
	DO.[ArchiveData],
	'TT',
	DO.[TaxShelteringChanged],
	DO.[BAFFPayCycle]
FROM 	DataOutNorthsidePayroll DO
		INNER JOIN #TC t
			ON t.[RecordID] = DO.[RecordID]
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
		TD #3115
		For Medical Product Option change to an option with 80K life
		Modification to Effective Date logic
*************************************************************************/

SET @varLogMsg = 'EffectiveDate logic SuppLife / Medical 80K option - Get Dates'

SELECT DO1.PersonsID, DO1.EffectiveDate as ChangeEffDate, DO2.EffectiveDate as DelEffDate INTO #carFixSuppLifeDate
FROM DataOutNorthsidePayroll DO1 					-- Medical non SuppLife
		INNER JOIN DataOutNorthsidePayroll DO2 		-- Medical SuppLife included
			ON DO1.[mapJobsID] = DO2.[mapJobsID]
			AND DO1.[PersonsID] = DO2.[PersonsID]
			AND DO1.[ProductBAFFCode] = DO2.[ProductBAFFCode]
			AND DO1.[OptionBAFFCode] != DO2.[OptionBAFFCode]
		INNER JOIN carNISDPayrollDedCode c1
			ON c1.[mapJobsID] = DO1.[mapJobsID]
			AND c1.[ProductBAFFCode] = DO1.[ProductBAFFCode]
			AND c1.[OptionBAFFCode] = DO1.[OptionBAFFCode]
			AND c1.[DeductionCode] = DO1.[Code]
			AND c1.[UseMedicalEffectiveDateForSuppLife] = 1
		INNER JOIN carNISDPayrollDedCode c2
			ON c2.[mapJobsID] = DO2.[mapJobsID]
			AND c2.[ProductBAFFCode] = DO2.[ProductBAFFCode]
			AND c2.[OptionBAFFCode] = DO2.[OptionBAFFCode]
			AND c2.[DeductionCode] = DO2.[Code]
			AND c2.[UseMedicalEffectiveDateForSuppLife] = 0
WHERE 	DO1.[mapJObsID] 	= @intJobsID
AND 	DO1.[ErrorFlag] 	IS NULL
AND 	DO2.[ErrorFlag] 	IS NULL
AND 	DO1.[ActionFlag] 	= 'N'
AND 	DO2.[ActionFlag] 	= 'TC'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR					
	
/*************************************************************************
		TD #3115 - Part II
		Added code to account for those going out of Medical non SuppLife
		into Medical SuppLife
*************************************************************************/

SET @varLogMsg = 'EffectiveDate logic SuppLife / Medical 80K option - Get Dates - Part II'

INSERT INTO #carFixSuppLifeDate
SELECT DO1.PersonsID, DO2.EffectiveDate as ChangeEffDate, DO1.EffectiveDate as DelEffDate 
FROM DataOutNorthsidePayroll DO1 					-- Medical non SuppLife
		INNER JOIN DataOutNorthsidePayroll DO2 		-- Medical SuppLife included
			ON DO1.[mapJobsID] = DO2.[mapJobsID]
			AND DO1.[PersonsID] = DO2.[PersonsID]
			AND DO1.[ProductBAFFCode] = DO2.[ProductBAFFCode]
			AND DO1.[OptionBAFFCode] != DO2.[OptionBAFFCode]
		INNER JOIN carNISDPayrollDedCode c1
			ON c1.[mapJobsID] = DO1.[mapJobsID]
			AND c1.[ProductBAFFCode] = DO1.[ProductBAFFCode]
			AND c1.[OptionBAFFCode] = DO1.[OptionBAFFCode]
			AND c1.[DeductionCode] = DO1.[Code]
			AND c1.[UseMedicalEffectiveDateForSuppLife] = 1
		INNER JOIN carNISDPayrollDedCode c2
			ON c2.[mapJobsID] = DO2.[mapJobsID]
			AND c2.[ProductBAFFCode] = DO2.[ProductBAFFCode]
			AND c2.[OptionBAFFCode] = DO2.[OptionBAFFCode]
			AND c2.[DeductionCode] = DO2.[Code]
			AND c2.[UseMedicalEffectiveDateForSuppLife] = 0
WHERE 	DO1.[mapJObsID] 	= @intJobsID
AND 	DO1.[ErrorFlag] 	IS NULL
AND 	DO2.[ErrorFlag] 	IS NULL
AND 	DO1.[ActionFlag] 	= 'TC'
AND 	DO2.[ActionFlag] 	= 'N'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR					
		
/*************************************************************************
		TD #3115
		Update New Date
*************************************************************************/	

SET @varLogMsg = 'EffectiveDate logic SuppLife / Medical 80K option - Update New'

UPDATE 	DO
SET 	DO.EffectiveDate = ChangeEffDate
FROM 	DataOutNorthsidePayroll DO
		INNER JOIN #carFixSuppLifeDate t
			ON t.PersonsID = DO.PersonsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND 	DO.[ProductBAFFCode] in (SELECT Distinct SuppLifeProductBAFFCode FROM carNISDSuppLife)
AND 	DO.[ActionFlag] 	= 'N'
AND 	DO.[ErrorFlag] 		IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR					

	
/*************************************************************************
		TD #3115
		Update Term / Term Change
*************************************************************************/	

SET @varLogMsg = 'EffectiveDate logic SuppLife / Medical 80K option - Update Term / Term Change'

UPDATE DO
SET DO.EffectiveDate = DelEffDate
FROM DataOutNorthsidePayroll DO
	INNER JOIN #carFixSuppLifeDate t
		ON t.PersonsID = DO.PersonsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND 	DO.[ProductBAFFCode] in (SELECT Distinct SuppLifeProductBAFFCode FROM carNISDSuppLife)
AND 	DO.[ActionFlag] 	IN ('T','TC')
AND 	DO.[ErrorFlag] 		IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR					


/*************************************************************************
		Set Cafeteria Eligible and Deduction Codes
*************************************************************************/

SET @varLogMsg = 'Set Deduction Codes for Change + Term Records'

UPDATE 	DO
SET		[Code] = c.[DeductionCode]
FROM	DataOutNorthsidePayroll DO
		INNER JOIN carNISDPayrollDedCode c
			ON	c.[mapJobsID]				=	DO.[mapJobsID]
			AND	c.[ProductBAFFCode]			=	DO.[ProductBAFFCode]
			AND	c.[OptionBAFFCode]			=	DO.[OptionBAFFCode]
			AND	c.[CoverageLevelID]			=	DO.[CoverageLevelBAFFCode]
			AND	c.[TRSFlag]					=	DO.[TRSFlag]
			AND (
					(c.[AdditionalRecordType]	=	'N' AND c.[UseSuppLifeLogic]		=	0) -- Medical non 900 (902, 904)
						OR
					(c.[AdditionalRecordType]	=	'Y' AND c.[UseSuppLifeLogic]		=	1) -- Supp Life (has only 1 record with AdditionalRecordType = Y)
				)
WHERE	DO.[mapJobsID]	=	@intJobsID
AND		c.[ActiveDeduction] = 1
AND		DO.[ActionFlag] IN ('CT','TT')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR					



/*************************************************************************
		Update Inital Term (T) Record's date to be 1 day less than the CT record
*************************************************************************/

SET @varLogMsg = 'Update Inital Term (T) Records date to be 1 day less than the CT record'

UPDATE 	DOT
SET		[EffectiveDate] = DATEADD(d,-1,DOCT.[EffectiveDate])
FROM	DataOutNorthsidePayroll DOT
		INNER JOIN DataOutNorthsidePayroll DOCT
			ON	DOCT.[mapJobsID]			=	DOT.[mapJobsID]
			AND DOCT.[PersonsID]			=	DOT.[PersonsID]
			AND	DOCT.[ProductBAFFCode]		=	DOT.[ProductBAFFCode]
			AND	ISNULL(DOCT.[Seq],'')		=	ISNULL(DOT.[Seq],'')
			AND DOT.[ActionFlag] 			=	'T'
			AND DOCT.[ActionFlag] 			=	'CT'
WHERE	DOT.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR					



/**********************************************************************************************	
		Format Dates one last time
**********************************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsidePayroll', 'EffectiveDate',	112, 0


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