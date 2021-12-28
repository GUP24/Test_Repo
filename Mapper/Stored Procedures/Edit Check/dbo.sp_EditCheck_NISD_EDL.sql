create procedure stage.sp_EditCheck_NISD_EDL	
										(
										@intEmployersID 	AS int,
										@intJobsID 			AS int
										)

AS

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:			06/20/2003
** AUTHOR: 					Christopher Richards
** PURPOSE: 				To run all standard edit checks for a client
**
** MODIFICATION HISTORY:	06/20/2003		CCR		CREATED
**
*/

set nocount on

DECLARE @iRuleID				int

DECLARE @vcTableName 			varchar(50)
DECLARE @vcFieldName 			varchar(50)

/*
DECLARE	@dtStartDate			datetime
DECLARE	@varSPName				varchar(100)
DECLARE	@varProcessBlock		varchar(255)

SELECT @varSPName = OBJECT_NAME(@@PROCID)


*/

-------------------------------------------------------------------
-- 'BAFFInEmployeeCoverage'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInEmployeeCoverage'

-- Null Check
EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, 'SSN'
EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, 'ProductsID'
EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, 'CoverageBeginDate'
EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, 'CoverageChangeDate'
EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, 'CoverageCostChangeDate' --DataChangeDate
EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, 'MonthlyCost'
EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, 'MonthlyPremium'
EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, 'Volume'
EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, 'MonthlyCostPosttax'
EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, 'TaxFlag'
--EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, 'BillingCode'

-- Numeric Check
EXEC sp_ec_isnumeric 			@intJobsID, @vcTableName, 'ProductsID'
EXEC sp_ec_isnumeric 			@intJobsID, @vcTableName, 'MonthlyCost'
EXEC sp_ec_isnumeric 			@intJobsID, @vcTableName, 'MonthlyPremium'
EXEC sp_ec_isnumeric 			@intJobsID, @vcTableName, 'Volume'
EXEC sp_ec_isnumeric 			@intJobsID, @vcTableName, 'MonthlyCostPosttax'
EXEC sp_ec_isnumeric 			@intJobsID, @vcTableName, 'TaxFlag'

-- Date Check
EXEC sp_ec_isdate_century 		@intJobsID, @vcTableName, 'CoverageBeginDate'
EXEC sp_ec_isdate_century 		@intJobsID, @vcTableName, 'CoverageChangeDate'
EXEC sp_ec_isdate_century 		@intJobsID, @vcTableName, 'CoverageEndDate'
EXEC sp_ec_isdate_century 		@intJobsID, @vcTableName, 'CoverageCostChangeDate'

-- Code Check
--EXEC sp_ec_codecheck 			@intEmployersID, @intJobsID, @vcTableName, @vcFieldName


EXEC sp_ec_dup_productsid_emp 				@intJobsID, @vcTableName, 'SSN', 'ProductsID'
EXEC sp_ec_codecheck_eeCoverageLevelsID		@intEmployersID, @intJobsID, @vcTableName, 'CoverageLevelsID'

-- Illogical Date Condition
EXEC sp_ec_IllogicalDateCondition_BegDate_ChangeDate		@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageChangeDate'
EXEC sp_ec_IllogicalDateCondition_BegDate_EndDate			@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageEndDate'
EXEC sp_ec_IllogicalDateCondition_ChangeDate_EndDate		@intJobsID, @vcTableName, 'CoverageChangeDate', 'CoverageEndDate'
EXEC sp_ec_IllogicalDateCondition_CovCostDate_ChangeDate	@intJobsID, @vcTableName, 'CoverageChangeDate', 'CoverageCostChangeDate'

-- How long does that take
--EXEC sp_util_UpdatePerfInfo 				@intJobsID, @varProcessBlock, @dtStartDate

--SET @dtStartDate = GETDATE()
--SET	@varProcessBlock = @varSPName + '::sp_ec_eligibility ' + @vcTableName

--EXEC sp_ec_eligibility 						@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

-- How long does that take
--EXEC sp_util_UpdatePerfInfo 				@intJobsID, @varProcessBlock, @dtStartDate

EXEC sp_ec_MonthlyCost 						@intEmployersID, @intJobsID, @vcTableName
EXEC sp_ec_FSA_GoalAmount 					@intEmployersID, @intJobsID, @vcTableName

-- EXEC sp_ec_Null_CoverageLevel_ProductType 	@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'
EXEC sp_ec_NotNull_CoverageLevel_ProductType @intEmployersID, @intJobsID, @vcTableName, 'ProductsID', 'OptionsID'
EXEC sp_ec_Null_CoverageLevel_OptOut 		@intEmployersID, @intJobsID, @vcTableName, 'ProductsID', 'OptionsID'


END

go
dba.stagetodbo
go
