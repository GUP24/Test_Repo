CREATE PROCEDURE stage.sp_get_ASO_ReportData_VRS_Custom
(
	@intJobID int,
	@intClientID int
)

AS

SET FMTONLY OFF
/*************************************************************************
Purpose :	Returns parameters for the custom VRS report
Inputs	:	
Returns	:	None
Created	:	04/07/2013
History	:	Larry Huse 3/29/16 - QC 205079 - Added BASRunDate

*************************************************************************/
DECLARE	@varMessage	VARCHAR(255)
DECLARE	@varSPName	VARCHAR(50)
DECLARE @vcRegValue VARCHAR(255)

DECLARE @dtPeriodBeginDate DATE
DECLARE @dtPeriodEndDate DATE
DECLARE @vcPolicies VARCHAR(500)
DECLARE @vcTableName VARCHAR(25)
DECLARE @vcSql VARCHAR(8000)

declare @BASRunDate date
declare @DayOfWeek int

BEGIN TRY

/******************************************************************
  Get Parameters
*******************************************************************/
EXEC sp_get_ASO_Report_Parameters_VRS_Custom @intJobID 
											,@intClientID
											,@dtPeriodBeginDate output
											,@dtPeriodEndDate output
											,@vcPolicies output
											,@vcTableName output											

/* BASRunDate will be the dtPeriodEndDate if it falls on a Monday - Thursday or Saturday.  If it does not fall on one of those days,
then it will be the most recent Monday - Thursday or Saturday prior to that date.  We will calculate this date by checking to see
if the dtPeriodEndDate is on a Monday - Thursday or Saturday.  If it is, we know the BASRunDate is correct.  If it does not fall on a
Monday - Thursday or Saturday, then we subtract one day and check to see if it is a Monday - Thursday or Saturday.  We repeat this process
until we get to a Monday - Thursday or Saturday.
*/


select @BASRunDate = @dtPeriodEndDate
select @DayOfWeek = DATEPART(dw,@BASRunDate)

while (@DayOfWeek not in (2,3,4,5,7)) -- Monday = 2, Tuesday = 3, Wednesday = 4, Thursday = 5, Saturday = 7
begin
	select @BASRunDate = DATEADD(dd,-1,@BASRunDate)
	select @DayOfWeek = DATEPART(dw,@BASRunDate)

end



/******************************************************************
  Prepare DSql
*******************************************************************/
SET @vcSql = '
UPDATE J
SET EEID = M.EEID
FROM @vcTableName J
	INNER JOIN carVRSEmployeeMap M
		ON REPLACE(J.SSN,''-'','''') = M.SSN
;
UPDATE am
SET EmployeeID = em.EEID
FROM carVRSEmployeeAgencyMap am
	INNER JOIN carVRSEmployeeMap em
		ON am.SSN = em.SSN
WHERE am.EmployeeID <> em.EEID
;
UPDATE j
SET AgencyName = C.AgencyName,
	AgencyNumber = C.AgencyNumber
FROM @vcTableName J
	INNER JOIN carVRSEmployeeAgencyMap C
		ON J.EEID = C.EmployeeID
WHERE ISNULL(J.EEID,'''') <> ''''
;
UPDATE j
SET AgencyName = C.AgencyName,
	AgencyNumber = C.AgencyNumber
FROM @vcTableName J
	INNER JOIN carVRSEmployeeAgencyMap C
		ON REPLACE(J.SSN,''-'','''') = C.SSN
WHERE ISNULL(J.EEID,'''') = ''''
;
SELECT 
	 CLAIMANT_NAME
	,RTRIM(REPLACE(J.SSN,''-'','''')) as SSN
	,RTRIM(J.EEID) as EEID
	,CLAIM_NUMBER
	,CURRENT_STATUS
	,AgencyNumber
	,AgencyName
	,BENEFIT_TYPE
	,POLICY_#
	,DIVISION_#
	,CONVERT(VARCHAR, DISABILITY_DATE, 101) as DISABILITY_DATE
	,CONVERT(VARCHAR, PAYMENT_DATE, 101) as PAYMENT_DATE
	,CONVERT(VARCHAR, PAYMENT_START_DATE, 101) as PAYMENT_START_DATE	
	,CONVERT(VARCHAR, PAYMENT_END_DATE, 101) as PAYMENT_END_DATE
	,PAYMENT_TYPE
	,RIGHT(REPLICATE(''0'',8) + CONVERT(VARCHAR, CHECK_#), 8) as CHECK_#
	,PAYMENT_STATUS
	,CONVERT(VARCHAR, NON_PAYABLE_START, 101) as NON_PAYABLE_START
	,CONVERT(VARCHAR, NON_PAYABLE_END, 101) as NON_PAYABLE_END
	,GROSS_BENEFIT_FOR_PERIOD
	,LOCAL_WITHHOLDING
	,STATE_WITHHOLDING
	,FEDERAL_WITHHOLDING
	,SS_TAX
	,MEDICARE_TAX
	,WC_OFFSET
	,SS_OFFSET
	,STATE_OFFSET
	,ALL_OTHER_OFFSETS
	,TOTAL_DEDUCTIONS
	,PAYMENT_AMOUNT
	,PAYEE
	,EMPLOYER_SS_TAX
	,CONVERT(VARCHAR, CERTIFIED_THRU_DATE, 101) as CERTIFIED_THRU_DATE
	,EXPECTED_GROSS_BENEFIT
	,CONVERT(VARCHAR, BENEFIT_BEGIN_DATE, 101) as BENEFIT_BEGIN_DATE
	,CONVERT(VARCHAR, CONVERT(INT, BENEFIT_PER)) + ''%'' as BENEFIT_PER
	,TOTAL_OFFSETS
	,NET_PAYABLE
	,OVERPAYMENT_RECOVERY
	,OVERPAYMENT_REPAID
	,ALL_OTHER_DEDUCTIONS
	,LTD_PAYABLE_AMOUNT
	,HEALTHCARE_CREDIT
	,EMPLOYER_MEDICARE_TAX
	,ESTIMATED_SS_OFFSET
	,''' + convert(varchar(10),@BASRunDate,101) + ''' as BASRunDate
FROM @vcTableName J
'

SET @vcSql = REPLACE(@vcSql, '@vcTableName', @vcTableName)

/******************************************************************
  Return Data
*******************************************************************/
EXEC (@vcSql)

END TRY
BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;

go
dba.stagetodbo
go
