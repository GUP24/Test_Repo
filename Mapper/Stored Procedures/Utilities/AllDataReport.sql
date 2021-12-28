
create procedure [stage].[AllDataReport]	
(
  @EmployerID int,  
  @PeriodID int,  
  @DepWithEE int   
)

as

BEGIN

DECLARE @intmapJobID int

/**set @intmapJobID = Convert(int,@strmapJobID)**/

--create table #Powell_Larry 
--(
--mapJobId int,
--FirstName varchar (100),
--MiddleName varchar (100),
--LastName varchar (100)
--)
--Insert into #Powell_Larry
SELECT top 2000 
EmployerID,  
 PeriodID,  
 BenefitID,  
 BenefitTypeID,  
 EventID,  
 LocationID,  
 ClassID,  
 SelStat,  
 IntStat,  
 'INTERVIEW STATUS' = upper(InterviewStatusDesc),  
 'BENEFIT SELECTION STATUS' = upper(SelectionStatusDesc),  
 PersonID,  
 DependentID,  
 'EMPLOYEE SSN'      = upper(EMPLOYEE_SSN),   
 'EMPLOYEE LAST NAME'     = upper(EMPLOYEE_LAST_NAME),   
 'EMPLOYEE FIRST NAME'     = upper(EMPLOYEE_FIRST_NAME),   
 'EMPLOYEE INITIAL'     = upper(EMPLOYEE_INITIAL),   
 'EMPLOYEE DOB'      = upper(EMPLOYEE_DOB),   
 'EMPLOYEE GENDER'     = upper(EMPLOYEE_GENDER),   
 'EMPLOYEE NUMBER'     = upper(EMPLOYEE_NUMBER),   
 'MARITAL STATUS'     = upper(MARITAL_STATUS),   
-- 'SMOKER STATUS'      = upper(SMOKER_STATUS),   
 'STATE OF BIRTH'     = upper(STATE_OF_BIRTH),   
 'HIRE DATE'      = upper(HIRE_DATE),   
  
 'HOURS WORKED PER WEEK'     = upper(HOURS_WORKED_PER_WEEK),   
 'GROSS PAY'      = upper(GROSS_PAY),   
 'BONUS'       = upper(BONUS),  
 'EMPLOYEE TITLE'     = upper(EMPLOYEE_TITLE),  
 'EMPLOYEE SUFFIX'     = upper(EMPLOYEE_SUFFIX),  
 'LOCATION'      = upper(LOCATION),   
 'DEPARTMENT'      = upper(DEPARTMENT),   
 'CLASS'       = upper(CLASS),   
 'DIVISION'      = upper(CLASS_NUMBER),   
 'CLASS ID'      = upper(CLASS_ID),   
 'PAY FREQUENCY'      = upper(PAY_FREQUENCY),   
 'EMPLOYEE OCCUPATION'     = upper(EMPLOYEE_OCCUPATION),   
 'SHIFT'       = upper(SHIFT),  
 'ANNUAL WORK DAYS'     = upper(ANNUAL_WORK_DAYS),  
 'DUTIES'      = upper(DUTIES),  
 'LOCATION INFO'      = upper(LOCATION_INFO),  
 'BILL UNIT'      = upper(BILL_UNIT),   
 'EMPLOYEE NOTES'     = upper(EMPLOYEE_NOTES),   
 'STREET_1'      = upper(STREET_1),   
 'STREET_2'      = upper(STREET_2),   
 'CITY'       = upper(CITY),   
 'STATE'        = upper(STATE),   
 'ZIP'        = upper(ZIP),   
 'COUNTY'      = upper(COUNTY),  
 'COUNTRY'      = upper(COUNTRY),  
 'COUNTRY OF BIRTH'     = upper(COUNTRY_OF_BIRTH),  
 'LENGTH OF US RESIDENCE'    = upper(LENGTH_OF_US_RESIDENCE),  
 'HOME PHONE'      = upper(HOME_PHONE),   
 'WORK PHONE'      = upper(WORK_PHONE),   
 'FAX'       = upper(FAX),  
 'EMAIL'       = upper(EMAIL),  
 'DEPENDENT INDICATOR'     = upper(DEPENDENT_INDICATOR),   
 'DEPENDENT STATUS'    = upper(DEPENDENT_STATUS),  
 -- 'INSURED SSN'      = upper(INSURED_SSN),   
    'INSURED SSN'      = upper(replace(INSURED_SSN, '-', '')),  
 'INSURED EXTERNAL KEY'     = upper(INSURED_EXTERNAL_KEY),   
 'INSURED LAST NAME'     = upper(INSURED_LAST_NAME),   
 'INSURED FIRST NAME'     = upper(INSURED_FIRST_NAME),   
 'INSURED INITIAL'     = upper(INSURED_INITIAL),   
 'INSURED DOB'      = upper(INSURED_DOB),   
 'INSURED GENDER'     = upper(INSURED_GENDER),   
 'INSURED RELATIONSHIP'     = upper(INSURED_RELATIONSHIP),   
 'INSURED OCCUPATION'     = upper(INSURED_OCCUPATION),   
 'INSURED HANDICAPPED'     = upper(INSURED_HANDICAPPED),   
 'RATE FACTOR'     = upper(INSURED_SMOKER_STATUS),   
 'BENEFIT_DESCRIPTION'     = upper(BENEFIT_DESCRIPTION),   
 'PLAN DESCRIPTION'     = upper(PLAN_DESCRIPTION),   
 'COVERAGE DESCRIPTION'     = upper(COVERAGE_DESCRIPTION),
 'BENEFIT EFFECTIVE DATE'    = upper(BENEFIT_EFFECTIVE_DATE),   
 'FIRST DEDUCTION DATE'     = upper(FIRST_DEDUCTION_DATE),   
 'COVERAGE END DATE'     = upper(COVERAGE_END_DATE),  
-- 'UPDATE DATE'      = upper(UPDATE_DATE),   
 'BASIS OF CALC'      = upper(BASIS_OF_CALC),   
 'TAX STATUS'      = upper(TAX_STATUS),   
 'ANNUAL PREMIUM'     = upper(ANNUAL_PREMIUM),   
 'PAY PERIOD PREMIUM'     = upper(PAY_PERIOD_PREMIUM),   
 'DEDUCTION FREQUENCY'     = upper(DEDUCTION_FREQUENCY),   
 'PREVIOUS_PLAN_DESCRIPTION'    = PREVIOUS_PLAN_DESCRIPTION,   
 'PREVIOUS COVERAGE DESCRIPTION'   = PREVIOUS_COVERAGE_DESCRIPTION,   
 'PREVIOUS ANNUAL PREMIUM'    = PREVIOUS_ANNUAL_PREMIUM,   
 'PREVIOUS PAY PERIOD PREMIUM'   = PREVIOUS_PAY_PERIOD_PREMIUM,   
 'DEDUCTION CHANGE'     = upper(DEDUCTION_CHANGE),   
 'PROVIDER 1 ID'      = upper(PROVIDER_1_ID),   
 'PROVIDER 1 NAME'     = upper(PROVIDER_1_NAME),   
 'PROVIDER 1 OTHER'     = upper(PROVIDER_1_OTHER),   
 'PROVIDER 2 ID'      = upper(PROVIDER_2_ID),   
 'PROVIDER 2 NAME'     = upper(PROVIDER_2_NAME),   
 'PROVIDER 2 OTHER'     = upper(PROVIDER_2_OTHER),   
 'BENEFIT EMPLOYER CODE'     = upper(BENEFIT_EMPLOYER_CODE),   
 'BENEFIT CARRIER CODE'     = upper(BENEFIT_CARRIER_CODE),   
 'PLAN EMPLOYER CODE'     = upper(PLAN_EMPLOYER_CODE),   
 'PLAN CARRIER CODE'     = upper(PLAN_CARRIER_CODE),   
 'COVERAGE EMPLOYER CODE'    = upper(COVERAGE_EMPLOYER_CODE),   
 'COVERAGE CARRIER CODE'     = upper(COVERAGE_CARRIER_CODE),   
 'PRIMARY BENEFICIARY DISTRIBUTION'   = upper(PRIMARY_BENEFICIARY_DISTRIBUTION),   
 'PRIMARY BENEFICIARIES'      = upper(PRIMARY_BENEFICIARIES),   
 'PRIMARY BENEFICIARY SPECIAL INSTRUCTIONS'  = upper(PRIMARY_BENEFICIARY_SPECIAL_INSTRUCTIONS),   
 'CONTINGENT BENEFICIARY DISTRIBUTION'   = upper(CONTINGENT_BENEFICIARY_DISTRIBUTION),   
 'CONTINGENT BENEFICIARIES'    = upper(CONTINGENT_BENEFICIARIES),   
 'CONTINGENT BENEFICIARY SPECIAL INSTRUCTIONS'  = upper(CONTINGENT_BENEFICIARY_SPECIAL_INSTRUCTIONS),   
 'EXCHANGE DATA'      = upper(EXCHANGE_DATA),   
 'EXCHANGE PROD ID'     = upper(EXCHANGE_PROD_ID),  
 'EXCHANGE SESSIONID'     = EXCHANGE_SESSIONID,  
 'ENROLLER'    = upper(Enroller),  
 'SELECTION UPDATE DATE'  = upper(Selection_Update_Date),  
 'BEA SIGNED DATE'  = BEA_Signed_Date,  
 SICM_PLAN_ID,  
 SICM_TIER_ID,  
 SICL_INSURED_TYPE_ID,  
 SICDB_OPTION_ID,  
 SICDB_BENEFIT_AMOUNT,  
 SICL_TIMES_SALARY_AMOUNT,  
 SICL_COVERAGE_AMOUNT,  
 SICL_AMOUNT_DESCRIPTION,  
 SICFSA_ANNUAL_AMOUNT,  
 VWBLifeFace,  
 VWBTermFace,  
 LogonType,  
 AppState,  
 FF_SIGD_VOLUME,  
 FF_SIGL_VOLUME,  
 -- 07/30/2008  ji Added report section for GroupCI  
 FF_SIGCI_VOLUME,  
 'INDIVIDUAL LIFE POLICY POTENTIAL REPLACEMENT'     = upper(Potential_Replacement),  
 'ACTUAL REPLACEMENT'     = upper(Actual_Replacement), 
 Host_Confirmation_Recieved_Date, 
 BANK_DRAFT,  
 'NY GCI DEPENDENT'		= upper(NYeGCIDependent),
 InfoField1,InfoField2,InfoField3  
 , CensusGroupValues  
 , BeneficiaryInfo 
 , '0'  
 
FROM [Mapper_RT].[dbo].[ADCXEnrollSummarytemp]
where EmployerID = @EmployerID
and PeriodID = @PeriodID
--and SICM_PLAN_ID is null


--where mapjobid = 5431888 
--where mapjobid = cast(@strmapJobID AS int) */
--where mapjobid = Convert(int,@mapJobID) 

--Select mapjobid,
--FirstName,
--MiddleName,
--LastName
--from #Powell_Larry


--drop #Powell_Larry

END


go
dba.stagetodbo
go
