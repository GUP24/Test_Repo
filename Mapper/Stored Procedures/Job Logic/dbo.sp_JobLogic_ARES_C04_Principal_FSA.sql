CREATE PROCEDURE stage.sp_JobLogic_ARES_C04_Principal_FSA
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		05/03/2005

History:	Richard W Collins 		05/03/2005	Created

			Richard W Collins		05/25/2006	Modified	TD #1372 (BAEDI) and ITG #37427
			* 	Added logic to update Coverage End dates in FSA record for HC FSA and DC FSA
				for Opt-Outs
			*	Converted to DP.NET
			*	Added logic for Eligibility dates
			
			Richard W Collins		07/24/2006	Modified	TD #922 (BAEDI) 
			*	Removed call to ZeroPad
				
			Gopala					04/27/2007	Modified	TD #2272
			*	Changed the All the hardcoded dates from 2005 to 2006
									
			Bobby Viall				09/03/2007	Modified	TD #2466
			*	If eePersonStatusID = 1 then CoverageEndDate for BAFF ProductID 20 else leave blank
									
			Bobby Viall				09/24/2007	Modified	TD #2466
			*	FSA Field # 15: If difference between CoverageEndDate and GetDate() <= 30 then CoverageEndDate for BAFF ProductID 19 else leave blank
			*	FSA Field # 15: If difference between CoverageEndDate and GetDate() <= 30 then CoverageEndDate for BAFF ProductID 20 else leave blank

			Gopala					01/21/2007	Modified	TD #2827
			*	Changed Date logic per ISD for the following fields:
				EmployeeFSAEffectiveDate
				HCBegPayPeriodDate
				

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= xx
SET		@intJobsID 			= xxx
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_ARES_C04_Principal_FSA]	@intEmployersID, 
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

DECLARE @intTermsRemain			int


/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= xx
	SET		@intJobsID 			= xxx
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_ARES_C04_Principal_FSA'
SET @intTermsRemain = 30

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

/**********************************************************************************************	
		Update ProductBAFFCode19 for HealthCare FSA
*********************************************************************************************/	
UPDATE	DO
SET	
		DO.[EmployeeFSAEffectiveDate] 		= PC.[ProductStartDate]
FROM	DataOutARESC04FSAEmployeeFSA 	DO
JOIN	PersonCoverage50 PC			ON	DO.[mapJobsID] = PC.[mapJobsID]
									AND	DO.[PersonsID]  = PC.[PersonsID]
JOIN	camProducts PROD			ON	PC.[ProductsID] = PROD.[ProductsID]
									AND PC.[EmployersID] = PROD.[EmployersID]
									AND	PROD.[EmployerKey] = '19'
JOIN 	camOptions AS OPT			ON  OPT.[EmployersID] = PC.[EmployersID]
									AND OPT.[ProductsID] = PC.[ProductsID]
									AND OPT.[OptionsID] = PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID

UPDATE	DO
SET		DO.[ProductBAFFCode19] 				= '1',
		DO.[EmployeeFSAEffectiveDate] 		= PC.[ProductStartDate],
		DO.[HCBegPayPeriodDate] 			= PC.[CoverageCostChangeDate],
		DO.[HCContributionAmountCY] 		= PC.[PayPeriodCostPre],
		DO.[HCAnnualElectionAmount] 		= PC.[GoalAmount],
		DO.[HCContributionAmountYTD]		= Null
FROM	DataOutARESC04FSAEmployeeFSA 	DO
JOIN	PersonCoverage50 PC			ON	DO.[mapJobsID] = PC.[mapJobsID]
									AND	DO.[PersonsID]  = PC.[PersonsID]
JOIN	camProducts PROD			ON	PC.[ProductsID] = PROD.[ProductsID]
									AND PC.[EmployersID] = PROD.[EmployersID]
									AND	PROD.[EmployerKey] = '19'
JOIN 	camOptions AS OPT			ON  OPT.[EmployersID] = PC.[EmployersID]
									AND OPT.[ProductsID] = PC.[ProductsID]
									AND OPT.[OptionsID] = PC.[OptionsID]
									AND OPT.[OptOutFlag] = 0
WHERE	DO.[mapJobsID] = @intJobsID

/**********************************************************************************************	
		Update EmployeeFSAEffectiveDate for EmployeeFSA with lesser of CoverageBeginDate
		for Product 19 and Product 20. TD #2827
*********************************************************************************************/	

UPDATE	DO
SET	
		DO.[EmployeeFSAEffectiveDate] 	= CAST(PC.[CoverageBeginDate] as datetime)
		
FROM	DataOutARESC04FSAEmployeeFSA 	DO
inner JOIN	PersonCoverage50 PC			ON	DO.[mapJobsID] = PC.[mapJobsID]
						AND	DO.[PersonsID]  = PC.[PersonsID]
inner JOIN	camProducts PROD			ON	PC.[ProductsID] = PROD.[ProductsID]
						AND 	PC.[EmployersID] = PROD.[EmployersID]
						AND	PROD.[EmployerKey] = '19'
inner JOIN 	camOptions AS OPT			ON  	OPT.[EmployersID] = PC.[EmployersID]
						AND 	OPT.[ProductsID] = PC.[ProductsID]
						AND 	OPT.[OptionsID] = PC.[OptionsID]
						AND 	OPT.[OptOutFlag] = 0
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE	DO
SET	
		DO.[EmployeeFSAEffectiveDate] 	= CONVERT(VARCHAR(25),dbo.mapMaxDate(CAST(DO.[EmployeeFSAEffectiveDate] AS datetime), CAST(PC.[CoverageBeginDate] as datetime)),25)
		
FROM	DataOutARESC04FSAEmployeeFSA 	DO
inner JOIN	PersonCoverage50 PC			ON	DO.[mapJobsID] = PC.[mapJobsID]
						AND	DO.[PersonsID]  = PC.[PersonsID]
inner JOIN	camProducts PROD			ON	PC.[ProductsID] = PROD.[ProductsID]
						AND 	PC.[EmployersID] = PROD.[EmployersID]
						AND	PROD.[EmployerKey] = '20'
inner JOIN 	camOptions AS OPT			ON  	OPT.[EmployersID] = PC.[EmployersID]
						AND 	OPT.[ProductsID] = PC.[ProductsID]
						AND 	OPT.[OptionsID] = PC.[OptionsID]
						AND 	OPT.[OptOutFlag] = 0
WHERE	DO.[mapJobsID] = @intJobsID

/**********************************************************************************************	
		Update ProductBAFFCode20 for Dependent Care FSA
*********************************************************************************************/	
/* comment out code because it updated date for opt outs also.
UPDATE	DO
SET	
		DO.[DepCareBegPayPeriodDate] 		= PC.[CoverageCostChangeDate]
FROM	DataOutARESC04FSAEmployeeFSA 	DO
JOIN	PersonCoverage50 PC			ON	DO.[mapJobsID] = PC.[mapJobsID]
									AND	DO.[PersonsID]  = PC.[PersonsID]
JOIN	camProducts PROD			ON	PC.[ProductsID] = PROD.[ProductsID]
									AND PC.[EmployersID] = PROD.[EmployersID]
									AND	PROD.[EmployerKey] = '20'
JOIN 	camOptions AS OPT			ON  OPT.[EmployersID] = PC.[EmployersID]
									AND OPT.[ProductsID] = PC.[ProductsID]
									AND OPT.[OptionsID] = PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
*/

UPDATE	DO
SET		DO.[ProductBAFFCode20] 				= '1',
		DO.[DepCareBegPayPeriodDate] 		= PC.[CoverageCostChangeDate],
		DO.[DepCareContributionAmountCY] 	= PC.[PayPeriodCostPre],
		DO.[DepCareAnnualElectionAmount] 	= PC.[GoalAmount],
		DO.[DepCareContributionAmountYTD]	= Null
FROM	DataOutARESC04FSAEmployeeFSA 	DO
JOIN	PersonCoverage50 PC			ON	DO.[mapJobsID] = PC.[mapJobsID]
									AND	DO.[PersonsID]  = PC.[PersonsID]
JOIN	camProducts PROD			ON	PC.[ProductsID] = PROD.[ProductsID]
									AND PC.[EmployersID] = PROD.[EmployersID]
									AND	PROD.[EmployerKey] = '20'
JOIN 	camOptions AS OPT			ON  OPT.[EmployersID] = PC.[EmployersID]
									AND OPT.[ProductsID] = PC.[ProductsID]
									AND OPT.[OptionsID] = PC.[OptionsID]
									AND OPT.[OptOutFlag] = 0
WHERE	DO.[mapJobsID] = @intJobsID



/**********************************************************************************************	
		Update SpouseFSAEffectiveDate for  Health Care / Dependent Care FSA
		
		Set SpouseFSAEffectiveDate = max of CoverageBeginDate or CoverageChangeDate if only one product has been elected
		
		Otherwise set SpouseFSAEffectiveDate = lesser of Product 19 (max of CoverageBeginDate or CoverageChangeDate)
													 and product 20 (max of CoverageBeginDate or CoverageChangeDate)
		
*********************************************************************************************/	

/**********************************************************************************************	
	Set SpouseFSAEffectiveDate = max of CoverageBeginDate or CoverageChangeDate if only one product has been elected
*********************************************************************************************/	
UPDATE	DO
SET		DO.[SpouseFSAEffectiveDate] = 	Cast(dbo.mapMaxDate(PC.[CoverageBeginDate],PC.[CoverageChangeDate]) as varchar)
FROM	DataOutARESC04FSAEmployeeSpouse 	DO
JOIN	PersonCoverage50 PC			ON	DO.[mapJobsID] = PC.[mapJobsID]
									AND	DO.[PersonsID]  = PC.[PersonsID]
JOIN	camProducts PROD			ON	PC.[ProductsID] = PROD.[ProductsID]
									AND PC.[EmployersID] = PROD.[EmployersID]
									AND	PROD.[EmployerKey] = '19'
JOIN 	camOptions AS OPT			ON  OPT.[EmployersID] = PC.[EmployersID]
									AND OPT.[ProductsID] = PC.[ProductsID]
									AND OPT.[OptionsID] = PC.[OptionsID]
									AND OPT.[OptOutFlag] = 0
WHERE	DO.[mapJobsID] = @intJobsID



/**********************************************************************************************	
	set SpouseFSAEffectiveDate = lesser of Product 19 (max of CoverageBeginDate or CoverageChangeDate)
	and product 20 (max of CoverageBeginDate or CoverageChangeDate)
*********************************************************************************************/	
UPDATE	DO
SET		DO.[SpouseFSAEffectiveDate] = 	Cast(dbo.mapMaxDate(PC.[CoverageBeginDate],PC.[CoverageChangeDate]) as varchar)
FROM	DataOutARESC04FSAEmployeeSpouse 	DO
JOIN	PersonCoverage50 PC			ON	DO.[mapJobsID] = PC.[mapJobsID]
									AND	DO.[PersonsID]  = PC.[PersonsID]
JOIN	camProducts PROD			ON	PC.[ProductsID] = PROD.[ProductsID]
									AND PC.[EmployersID] = PROD.[EmployersID]
									AND	PROD.[EmployerKey] = '20'
JOIN 	camOptions AS OPT			ON  OPT.[EmployersID] = PC.[EmployersID]
									AND OPT.[ProductsID] = PC.[ProductsID]
									AND OPT.[OptionsID] = PC.[OptionsID]
									AND OPT.[OptOutFlag] = 0
WHERE	DO.[mapJobsID] = @intJobsID
AND		
	(
		DO.[SpouseFSAEffectiveDate] IS NULL
	OR		
		Cast(DO.[SpouseFSAEffectiveDate] as datetime) > Cast(dbo.mapMaxDate(PC.[CoverageBeginDate],PC.[CoverageChangeDate]) as datetime)
	)


	
/**********************************************************************************************	
		Update Health Care FSA records with HeathCare beginning pay period date 
		
		
**********************************************************************************************/	
DECLARE 	@dteProductPlanStartDateHC as datetime

SELECT		@dteProductPlanStartDateHC = PROD.[ProductPlanStartDate]
FROM		camProducts PROD
JOIN		camEmployers EMP ON PROD.[EmployersID] = EMP.[EmployersID]
WHERE		PROD.[EmployerKey] = '19'
AND			EMP.[EmployerKey] = Cast(@intEmployersID as varchar)


DECLARE 	@tblPayCalendar table(
			personsID int,
			payrollsnapdate smalldatetime)

INSERT 	INTO	@tblPayCalendar
SELECT		P.[PersonsID], DateAdd(d,1,Min(PC.[PayRollSnapDate]))
FROM		DataOutARESC04FSAEmployeeFSA DO 
JOIN 		Persons50 P 		ON 	DO.[PersonsID] = P.[PersonsID]
								AND DO.[mapJobsID] = P.[mapJobsID]
JOIN		camPayCalendar PC 	ON 	P.[PayCycleID]	=PC.[PayCycleID]
WHERE		DO.[mapJobsID] = @intJobsID
AND			cast(DO.[HCBegPayPeriodDate] as datetime) <= cast(pc.PayrollSnapDate as datetime)
GROUP BY 	p.PersonsID


UPDATE 		DO
SET			DO.[HCBegPayPeriodDate] = CASE WHEN Cast(T.[PayrollSnapDate] as datetime) <= cast('6/16/2006' as datetime)
										THEN Convert(varchar,@dteProductPlanStartDateHC,101)
										ELSE T.[PayrollSnapDate]
										END
FROM		DataOutARESC04FSAEmployeeFSA DO
INNER JOIN 	@tblPayCalendar T ON DO.[PersonsID] = T.[PersonsID]
WHERE		DO.[mapJobsID] = @intJobsID
AND			DO.[ProductBAFFCode19] IS NOT NULL


DELETE
FROM	@tblPayCalendar
/**********************************************************************************************	
		Update Dependent Care FSA records with Dependent Care beginning pay period date 
**********************************************************************************************/	
DECLARE 	@dteProductPlanStartDateDC as datetime

SELECT		@dteProductPlanStartDateDC = PROD.[ProductPlanStartDate]
FROM		camProducts PROD
JOIN		camEmployers EMP ON PROD.[EmployersID] = EMP.[EmployersID]
WHERE		PROD.[EmployerKey] = '20'
AND			EMP.[EmployerKey] = Cast(@intEmployersID as varchar)


INSERT 	INTO @tblPayCalendar
SELECT		P.[PersonsID], DateAdd(d,1,Min(PC.[PayRollSnapDate]))
FROM		DataOutARESC04FSAEmployeeFSA DO 
JOIN 		Persons50 P 		ON 	DO.[PersonsID] = P.[PersonsID]
								AND DO.[mapJobsID] = P.[mapJobsID]
JOIN		camPayCalendar PC 	ON 	P.[PayCycleID]	=PC.[PayCycleID]
WHERE		DO.[mapJobsID] = @intJobsID
AND			Cast(DO.[DepCareBegPayPeriodDate] as datetime) <= Cast(pc.PayrollSnapDate as datetime)
GROUP BY 	p.PersonsID


UPDATE 		DO
SET			DO.[DepCareBegPayPeriodDate] = CASE WHEN Cast(T.[PayrollSnapDate] as datetime) <= cast('6/16/2006' as datetime)
										THEN Convert(varchar,@dteProductPlanStartDateDC,101)
										ELSE T.[PayrollSnapDate]
										END
FROM		DataOutARESC04FSAEmployeeFSA DO
INNER JOIN 	@tblPayCalendar T ON DO.[PersonsID] = T.[PersonsID]
WHERE		DO.[mapJobsID] = @intJobsID
AND			DO.[ProductBAFFCode20] IS NOT NULL

DELETE
FROM	@tblPayCalendar

/**********************************************************************************************	
		Update EmployeesPayPeriod
		
**********************************************************************************************/	
DECLARE 	@tblPayFeed table(
			personsID int,
			PayrollEndDate smalldatetime)

INSERT 	INTO	@tblPayFeed
SELECT		P.[PersonsID], Min(PC.[PayRollFeedDate])
FROM		DataOutARESC04FSAEmployeeFSA DO 
JOIN 		Persons50 P 		ON 	DO.[PersonsID] = P.[PersonsID]
								AND DO.[mapJobsID] = P.[mapJobsID]
JOIN		camPayCalendar PC 	ON 	P.[PayCycleID]	=PC.[PayCycleID]
WHERE		DO.[mapJobsID] = @intJobsID
AND			getdate() <= cast(pc.PayrollFeedDate as datetime)
GROUP BY 	p.PersonsID



UPDATE 		DO
SET			DO.[EmployeesPayPeriod] = CASE WHEN Cast(T.[PayrollEndDate] as datetime) <= cast('6/15/2006' as datetime)
										THEN '06/15/2006'
										ELSE T.[PayrollEndDate]
										END
FROM		DataOutARESC04FSAEmployeeFSA DO
INNER JOIN 	@tblPayFeed T ON DO.[PersonsID] = T.[PersonsID]
WHERE		DO.[mapJobsID] = @intJobsID


DELETE
FROM	@tblPayFeed



/**********************************************************************************************	
		Calculate the estimated YTD contribution amounts for Health care and Dependent care FSA
		Add the amount in the archive to the current contribution and populate the YTD on the 
		DataOut table.
**********************************************************************************************/	
-- Health Care
/* TD #2827
UPDATE		DO
SET			DO.[HCContributionAmountYTD] = CASE
												WHEN
													Cast(DO.[EmployeeFSAEffectiveDate] as datetime) > @dteProductPlanStartDateHC 
													THEN Cast(DO.[HCContributionAmountCY] as decimal(18, 2)) + Cast('0' as decimal(18, 2))
												ELSE
													Cast(
														Cast(
															Cast(DO.[HCContributionAmountCY] as decimal(18, 2)) + 
															(Cast(ISNULL(ADO.[HCContributionAmountYTD], 0) as decimal(18, 2)) / 100) as decimal(18, 2)) as varchar)
														
												END
FROM		DataOutARESC04FSAEmployeeFSA DO
LEFT JOIN	ArchiveDataOutARESC04FSAEmployeeFSA ADO	ON	DO.[MapperID] 	= 	ADO.[MapperID]
													AND	DO.[mapJobsID] 	=	ADO.[mapJobsID]
WHERE		DO.[mapJobsID] = @intJobsID
AND			DO.[HCContributionAmountYTD] IS NOT NULL


-- Dependent Care
UPDATE		DO
SET			DO.[DepCareContributionAmountYTD] = CASE
												WHEN
													Cast(DO.[EmployeeFSAEffectiveDate] as datetime) > @dteProductPlanStartDateDC 
													THEN Cast(DO.[DepCareContributionAmountCY] as decimal(18, 2)) + Cast('0' as decimal(18, 2))
												ELSE
													Cast(
														Cast(
															Cast(DO.[DepCareContributionAmountCY] as decimal(18, 2)) + 
															(Cast(ISNULL(ADO.[DepCareContributionAmountYTD], 0) as decimal(18, 2)) / 100) as decimal(18, 2)) as varchar)
														
												END
FROM		DataOutARESC04FSAEmployeeFSA DO
LEFT JOIN	ArchiveDataOutARESC04FSAEmployeeFSA ADO	ON	DO.[MapperID] 	= 	ADO.[MapperID]
													AND	DO.[mapJobsID] 	=	ADO.[mapJobsID]
WHERE		DO.[mapJobsID] = @intJobsID
AND			DO.[DepCareContributionAmountYTD] IS NOT NULL
*/	




	


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeDemo', 'EmployeeIDNumber'
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeAddress', 'EmployeeIDNumber'
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeSpouse', 'EmployeeIDNumber'
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeSpouse', 'SpouseSSN'
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'EmployeeIDNumber'
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeEmail', 'EmployeeIDNumber'


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeDemo', 'EmployeeDateOfBirth',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeSpouse', 'SpouseDOB',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeSpouse', 'SpouseFSAEffectiveDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeSpouse', 'SpouseFSATerminationDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'EmployeeFSAEffectiveDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'HCBegPayPeriodDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'DepCareBegPayPeriodDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'EmployeesPayPeriod',	112

--EmployeeFSAEffectiveDate

exec sp_br_ReplaceField	 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'HCContributionAmountCY',	'.', ''
--exec sp_br_ReplaceField	 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'HCContributionAmountYTD',	'.', ''
exec sp_br_ReplaceField	 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'HCAnnualElectionAmount',	'.', ''
exec sp_br_ReplaceField	 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'DepCareContributionAmountCY',	'.', ''
--exec sp_br_ReplaceField	 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'DepCareContributionAmountYTD',	'.', ''
exec sp_br_ReplaceField	 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'DepCareAnnualElectionAmount',	'.', ''

exec sp_br_ReplaceField	 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeDemo', 'EmployeePhoneNumber',	'-', ''
exec sp_br_ReplaceField	 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeAddress', 'ZipCodeExt',	'-', ''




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
		-- Add back termed records for DataOutARESC04FSAEmployeeFSA
		*********************************************/
	/*
		INSERT 	INTO DataOutARESC04FSAEmployeeFSA
		SELECT 	DISTINCT B.[mapEmployersID], 
		B.[mapJobsID], 
		@intLogLoadID, 
		B.[PersonsID], 
		B.[SubscriberMapperID], 
		B.[IsSubscriber], 
		B.[PersonsMapperID], 
		B.[DependentsMapperID], 
		B.[MapperID], 
		B.[AlphabeticCode], 
		B.[ContactNumber], 
		B.[UnitNumber], 
		B.[EmployeeIDNumber], 
		B.[SequenceNumber], 
		B.[KeyType], 
		B.[AccountPlanYear], 
		B.[EmployeeFSAEffectiveDate], 
		B.[Filler9], 
		B.[EmpContributionFrequency], 
		B.[HCBegPayPeriodDate], 
		B.[HCContributionAmountCY], 
		B.[HCContributionAmountYTD], 
		B.[HCAnnualElectionAmount], 
		B.[HCTerminationDate], 
		B.[HCAutoReimbursement], 
		B.[DepCareBegPayPeriodDate], 
		B.[DepCareContributionAmountCY], 
		B.[DepCareContributionAmountYTD], 
		B.[DepCareAnnualElectionAmount], 
		B.[DepCareTerminationDate], 
		B.[EmployeesPayPeriod], 
		B.[EmployersHCContributionAmountYTD], 
		B.[EmployersDepCareContributionAmountYTD], 
		B.[Filler25], 
		B.[OtherBegPayPeriodDate], 
		B.[EmpOtherContributionAmount], 
		B.[EmpOtherContributionAmountYTD], 
		B.[OtherTerminationDate], 
		B.[EmployersOtherContributionAmountYTD], 
		B.[Filler31], 
		B.[ProductBAFFCode], 
		B.[OptionBAFFCode], 
		B.[CoverageLevelBAFFCode], 
		B.[AdditionalInformation], 
		B.[ProductBAFFCode19], 
		B.[ProductBAFFCode20], 
		B.[CampusProductsID], 
		B.[CampusOptionsID], 
		B.[CampuseeCoverageLevelsID], 
		B.[ProcessOrder], 
		B.[IncludeInFile], 
		B.[ArchiveData], 
		NULL AS [ErrorFlag], 
		'T' AS [ActionFlag]
		FROM 	DataOutARESC04FSAEmployeeFSA AS A 
		RIGHT JOIN ArchiveDataOutARESC04FSAEmployeeFSA AS B 
			ON 		A.[mapJobsID] 	= 	B.[mapJobsID]
			AND 	A.[MapperID] 	= 	B.[MapperID]
		WHERE 	B.[mapJobsID] = @intJobsID
		AND		A.[MapperID] IS NULL
	
		*/	
			
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'Add back termed records for DataOutARESC04FSAEmployeeFSA'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0

		
		
													
				IF @@ERROR != 0 
					BEGIN
						SET @intError = 10
						GOTO ERRORHANDLER
					END
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
		
		
		/**********************************************************************************************	
				If personstatus = 1 - terminated, then update HCContributionAmountCY and
				DepCareContributionAmountCY to zero per the ISD
		**********************************************************************************************/	
		UPDATE		DO
		SET			DO.[HCContributionAmountCY] = '0',
					DO.[DepCareContributionAmountCY] = '0'
		FROM		DataOutARESC04FSAEmployeeFSA DO
		JOIN		Persons50 P							ON	DO.[MapperID] = P.[MapperID]
														AND	DO.[mapJobsID] = P.[mapJobsID]
		WHERE		DO.[mapJobsID] = @intJobsID
		AND			P.[eePersonStatusID] = 1
		AND			DO.[ActionFlag] = 'T'
		
		
		/**********************************************************************************************	
				TD #1372
				If personstatus = 1 - terminated, then update HCBegPayPeriodDate
		**********************************************************************************************/	
		UPDATE		DO
		SET			[HCBegPayPeriodDate] = DateAdd(d,1,PC.[CoverageEndDate])
		FROM		DataOutARESC04FSAEmployeeFSA DO
					INNER JOIN		Persons50 P			
						ON	DO.[MapperID] = P.[MapperID]
						AND	DO.[mapJobsID] = P.[mapJobsID]
					INNER JOIN	PersonCoverage50 PC			
							ON	P.[mapJobsID]		= 	PC.[mapJobsID]
							AND	P.[PersonsID]  	= 	PC.[PersonsID]
					INNER JOIN	camProducts PROD			
							ON	PC.[ProductsID] 	= 	PROD.[ProductsID]
							AND PC.[EmployersID] 	= 	PROD.[EmployersID]
							AND	PROD.[EmployerKey] 	= 	'19'
					INNER JOIN 	camOptions AS OPT			
							ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
							AND OPT.[ProductsID] 	=	PC.[ProductsID]
							AND OPT.[OptionsID] 	= 	PC.[OptionsID]
		WHERE		DO.[mapJobsID] = @intJobsID
		AND			P.[eePersonStatusID] = 1
		
		
		/**********************************************************************************************	
				TD #1372
				If personstatus = 1 - terminated, then update DepCareBegPayPeriodDate
		**********************************************************************************************/	
		UPDATE		DO
		SET			[DepCareBegPayPeriodDate] = DateAdd(d,1,PC.[CoverageEndDate])
		FROM		DataOutARESC04FSAEmployeeFSA DO
					INNER JOIN		Persons50 P			
						ON	DO.[MapperID] = P.[MapperID]
						AND	DO.[mapJobsID] = P.[mapJobsID]
					INNER JOIN	PersonCoverage50 PC			
							ON	P.[mapJobsID]		= 	PC.[mapJobsID]
							AND	P.[PersonsID]  	= 	PC.[PersonsID]
					INNER JOIN	camProducts PROD			
							ON	PC.[ProductsID] 	= 	PROD.[ProductsID]
							AND PC.[EmployersID] 	= 	PROD.[EmployersID]
							AND	PROD.[EmployerKey] 	= 	'20'
					INNER JOIN 	camOptions AS OPT			
							ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
							AND OPT.[ProductsID] 	=	PC.[ProductsID]
							AND OPT.[OptionsID] 	= 	PC.[OptionsID]
		WHERE		DO.[mapJobsID] = @intJobsID
		AND			P.[eePersonStatusID] = 1
		
		
		/**********************************************************************************************	
				TD #2466
				If difference between CoverageEndDate and GetDate() <= 30 then CoverageEndDate for BAFF ProductID 19 else leave blank
		**********************************************************************************************/	
		UPDATE		DO
		SET			[HCTerminationDate] = PC.[CoverageEndDate]
		FROM		DataOutARESC04FSAEmployeeFSA DO
					INNER JOIN		Persons50 P			
						ON	DO.[MapperID] = P.[MapperID]
						AND	DO.[mapJobsID] = P.[mapJobsID]
					INNER JOIN	PersonCoverage50 PC			
							ON	P.[mapJobsID]		= 	PC.[mapJobsID]
							AND	P.[PersonsID]  	= 	PC.[PersonsID]
					INNER JOIN	camProducts PROD			
							ON	PC.[ProductsID] 	= 	PROD.[ProductsID]
							AND PC.[EmployersID] 	= 	PROD.[EmployersID]
							AND	PROD.[EmployerKey] 	= 	'19'
					INNER JOIN 	camOptions AS OPT			
							ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
							AND OPT.[ProductsID] 	=	PC.[ProductsID]
							AND OPT.[OptionsID] 	= 	PC.[OptionsID]
		WHERE		DO.[mapJobsID] = @intJobsID
		AND		DATEDIFF(d,Cast(PC.[CoverageEndDate] as datetime),GetDate()) <= @intTermsRemain
		
		
		/**********************************************************************************************	
				TD #2466
				If difference between CoverageEndDate and GetDate() <= 30 then CoverageEndDate for BAFF ProductID 20 else leave blank
		**********************************************************************************************/	
		UPDATE		DO
		SET			[DepCareTerminationDate] = PC.[CoverageEndDate]
		FROM		DataOutARESC04FSAEmployeeFSA DO
					INNER JOIN		Persons50 P			
						ON	DO.[MapperID] = P.[MapperID]
						AND	DO.[mapJobsID] = P.[mapJobsID]
					INNER JOIN	PersonCoverage50 PC			
							ON	P.[mapJobsID]		= 	PC.[mapJobsID]
							AND	P.[PersonsID]  	= 	PC.[PersonsID]
					INNER JOIN	camProducts PROD			
							ON	PC.[ProductsID] 	= 	PROD.[ProductsID]
							AND PC.[EmployersID] 	= 	PROD.[EmployersID]
							AND	PROD.[EmployerKey] 	= 	'20'
					INNER JOIN 	camOptions AS OPT			
							ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
							AND OPT.[ProductsID] 	=	PC.[ProductsID]
							AND OPT.[OptionsID] 	= 	PC.[OptionsID]
		WHERE		DO.[mapJobsID] = @intJobsID
		AND		DATEDIFF(d,Cast(PC.[CoverageEndDate] as datetime),GetDate()) <= @intTermsRemain		
		
		
		/*********************************************************************************************	
				TD #1372
				Set Contribution amount to 0
		**********************************************************************************************/
		UPDATE	DO
		SET		[HCContributionAmountCY] 		= 	'0',
				[HCBegPayPeriodDate] 			= 	DateAdd(d,1,PC.[CoverageEndDate])
		FROM 	DataOutARESC04FSAEmployeeFSA DO
				INNER JOIN	Persons50	P
						ON	P.[mapJobsID] 		=	DO.[mapJobsID]
						AND	P.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN	PersonCoverage50 PC			
						ON	P.[mapJobsID]		= 	PC.[mapJobsID]
						AND	P.[PersonsID]  		= 	PC.[PersonsID]
				INNER JOIN	camProducts PROD			
						ON	PC.[ProductsID] 	= 	PROD.[ProductsID]
						AND PC.[EmployersID] 	= 	PROD.[EmployersID]
						AND	PROD.[EmployerKey] 	= 	'19'
				INNER JOIN 	camOptions AS OPT			
						ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
						AND OPT.[ProductsID] 	=	PC.[ProductsID]
						AND OPT.[OptionsID] 	= 	PC.[OptionsID]
						AND OPT.[OptOutFlag] 	= 	1
		WHERE	DO.[mapJobsID] = @intJobsID		
		
		
		/*********************************************************************************************	
				TD #2466
				Set HC FSA Termination Date for Opt Out to CoverageBeginDate - 1
		**********************************************************************************************/
		UPDATE	DO
		SET		[HCTerminationDate]				=	DateAdd(d,-1,PC.[CoverageBeginDate])
		FROM 	DataOutARESC04FSAEmployeeFSA DO
				INNER JOIN	Persons50	P
						ON	P.[mapJobsID] 		=	DO.[mapJobsID]
						AND	P.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN	PersonCoverage50 PC			
						ON	P.[mapJobsID]		= 	PC.[mapJobsID]
						AND	P.[PersonsID]  		= 	PC.[PersonsID]
				INNER JOIN	camProducts PROD			
						ON	PC.[ProductsID] 	= 	PROD.[ProductsID]
						AND PC.[EmployersID] 	= 	PROD.[EmployersID]
						AND	PROD.[EmployerKey] 	= 	'19'
				INNER JOIN 	camOptions AS OPT			
						ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
						AND OPT.[ProductsID] 	=	PC.[ProductsID]
						AND OPT.[OptionsID] 	= 	PC.[OptionsID]
						AND OPT.[OptOutFlag] 	= 	1
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DATEDIFF(d,Cast(DateAdd(d,-1,PC.[CoverageBeginDate]) as datetime),GetDate()) <= @intTermsRemain	
		
		
		/*********************************************************************************************	
				TD #1372
				Set Contribution amount to 0
		**********************************************************************************************/
		UPDATE	DO
		SET		[HCContributionAmountCY] 		= 	'0',
				[HCBegPayPeriodDate] 			= 	DateAdd(d,1,PC.[CoverageEndDate])
		FROM 	DataOutARESC04FSAEmployeeFSA DO
				INNER JOIN	Persons50	P
						ON	P.[mapJobsID] 		=	DO.[mapJobsID]
						AND	P.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN	PersonCoverage50 PC			
						ON	P.[mapJobsID]		= 	PC.[mapJobsID]
						AND	P.[PersonsID]  		= 	PC.[PersonsID]
				INNER JOIN	camProducts PROD			
						ON	PC.[ProductsID] 	= 	PROD.[ProductsID]
						AND PC.[EmployersID] 	= 	PROD.[EmployersID]
						AND	PROD.[EmployerKey] 	= 	'19'
				INNER JOIN 	camOptions AS OPT			
						ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
						AND OPT.[ProductsID] 	=	PC.[ProductsID]
						AND OPT.[OptionsID] 	= 	PC.[OptionsID]
						AND OPT.[OptOutFlag] 	= 	1
		WHERE	DO.[mapJobsID] = @intJobsID		
			
		
		/*********************************************************************************************	
				TD #2466
				Set DC FSA Termination Date for Opt Out to CoverageBeginDate - 1
		**********************************************************************************************/
		UPDATE	DO
		SET		[DepCareTerminationDate]		=	DateAdd(d,-1,PC.[CoverageBeginDate])
		FROM 	DataOutARESC04FSAEmployeeFSA DO
				INNER JOIN	Persons50	P
						ON	P.[mapJobsID] 		=	DO.[mapJobsID]
						AND	P.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN	PersonCoverage50 PC			
						ON	P.[mapJobsID]		= 	PC.[mapJobsID]
						AND	P.[PersonsID]  		= 	PC.[PersonsID]
				INNER JOIN	camProducts PROD			
						ON	PC.[ProductsID] 	= 	PROD.[ProductsID]
						AND PC.[EmployersID] 	= 	PROD.[EmployersID]
						AND	PROD.[EmployerKey] 	= 	'20'
				INNER JOIN 	camOptions AS OPT			
						ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
						AND OPT.[ProductsID] 	=	PC.[ProductsID]
						AND OPT.[OptionsID] 	= 	PC.[OptionsID]
						AND OPT.[OptOutFlag] 	= 	1
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DATEDIFF(d,Cast(DateAdd(d,-1,PC.[CoverageBeginDate]) as datetime),GetDate()) <= @intTermsRemain			 
		
		
		/**********************************************************************************************	
				TD #1372
				Set Employee Pay Period Contribution Amount to CCYYMM15 if filedate is 
				between 1st and 15th
		**********************************************************************************************/	
		UPDATE	DO
		SET		[EmployeesPayPeriod] = Cast(Month(getdate()) as varchar)+ '/15/' + Cast(Year(getdate()) as varchar)
		FROM 	DataOutARESC04FSAEmployeeFSA DO
		WHERE	DO.[mapJobsID] = @intJobsID		
		AND		Day(GetDate()) >= 1 
		AND		Day(GetDate()) <= 15
		
		
		/**********************************************************************************************	
				TD #1372
				Otherwise use CCYYMMxx where xx is the last day of the month
				
		**********************************************************************************************/	
		UPDATE	DO
		SET		[EmployeesPayPeriod] = Cast(Month(getdate()) as varchar)+ '/' + Cast(Day(dbo.mapGetLastDayOfCurrentMonth(Getdate())) as varchar) + '/' + Cast(Year(getdate()) as varchar)
		FROM 	DataOutARESC04FSAEmployeeFSA DO
		WHERE	DO.[mapJobsID] = @intJobsID		
		AND		Day(GetDate()) >= 16

		
		/**********************************************************************************************	
				Set HCBegPayPeriodDate for new coverage (no coverage on last file)
				Use Coverage Begin Date.
		**********************************************************************************************/	
		UPDATE	DOFSA
		SET		[HCBegPayPeriodDate] = PC.[CoverageBeginDate]
		FROM	DataOutARESC04FSAEmployeeFSA DOFSA
				LEFT JOIN ArchiveDataOutARESC04FSAEmployeeFSA ADOFSA 
					ON		ADOFSA.[mapJobsID]	=	DOFSA.[mapJobsID]
					AND		ADOFSA.[PersonsID]	=	DOFSA.[PersonsID]
					AND		ISNULL(ADOFSA.[HCContributionAmountCY],'0') = '0'
				INNER JOIN	Persons50	P
					ON	P.[mapJobsID] 		=	DOFSA.[mapJobsID]
					AND	P.[PersonsID]		=	DOFSA.[PersonsID]
				INNER JOIN	PersonCoverage50 PC			
					ON	P.[mapJobsID]		= 	PC.[mapJobsID]
					AND	P.[PersonsID]  		= 	PC.[PersonsID]
				INNER JOIN	camProducts PROD			
					ON	PC.[ProductsID] 	= 	PROD.[ProductsID]
					AND PC.[EmployersID] 	= 	PROD.[EmployersID]
					AND	PROD.[EmployerKey] 	= 	'19'
				INNER JOIN 	camOptions AS OPT			
					ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
					AND OPT.[ProductsID] 	=	PC.[ProductsID]
					AND OPT.[OptionsID] 	= 	PC.[OptionsID]
					AND	OPT.[OptOutFlag]	=	0
		WHERE	DOFSA.[mapJobsID] = @intJobsID
		AND		DOFSA.[HCContributionAmountCY] != '0'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set HCBegPayPeriodDate for new coverage', 1
			
		/**********************************************************************************************	
				Set DepCareBegPayPeriodDate for new coverage (no coverage on last file)
				Use Coverage Begin Date.
		**********************************************************************************************/	
		UPDATE	DOFSA
		SET		[DepCareBegPayPeriodDate] = PC.[CoverageBeginDate]
		FROM	DataOutARESC04FSAEmployeeFSA DOFSA
				LEFT JOIN ArchiveDataOutARESC04FSAEmployeeFSA ADOFSA 
					ON		ADOFSA.[mapJobsID]	=	DOFSA.[mapJobsID]
					AND		ADOFSA.[PersonsID]	=	DOFSA.[PersonsID]
					AND		ISNULL(ADOFSA.[DepCareContributionAmountCY],'0') = '0'
				INNER JOIN	Persons50	P
					ON	P.[mapJobsID] 		=	DOFSA.[mapJobsID]
					AND	P.[PersonsID]		=	DOFSA.[PersonsID]
				INNER JOIN	PersonCoverage50 PC			
					ON	P.[mapJobsID]		= 	PC.[mapJobsID]
					AND	P.[PersonsID]  		= 	PC.[PersonsID]
				INNER JOIN	camProducts PROD			
					ON	PC.[ProductsID] 	= 	PROD.[ProductsID]
					AND PC.[EmployersID] 	= 	PROD.[EmployersID]
					AND	PROD.[EmployerKey] 	= 	'20'
				INNER JOIN 	camOptions AS OPT			
					ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
					AND OPT.[ProductsID] 	=	PC.[ProductsID]
					AND OPT.[OptionsID] 	= 	PC.[OptionsID]
					AND	OPT.[OptOutFlag]	=	0
		WHERE	DOFSA.[mapJobsID] = @intJobsID
		AND		DOFSA.[DepCareContributionAmountCY] != '0'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set DepCareBegPayPeriodDate for new coverage', 1			
			
		
		
		/**********************************************************************************************	
				Set HCBegPayPeriodDate for Changed coverage 
				Use CoverageChangeDate
		**********************************************************************************************/	
		UPDATE	DOFSA
		SET		[HCBegPayPeriodDate] = PC.[CoverageChangeDate]
		FROM	DataOutARESC04FSAEmployeeFSA DOFSA
				INNER JOIN ArchiveDataOutARESC04FSAEmployeeFSA ADOFSA 
					ON		ADOFSA.[mapJobsID]				=	DOFSA.[mapJobsID]
					AND		ADOFSA.[PersonsID]				=	DOFSA.[PersonsID]
					AND		ADOFSA.[HCContributionAmountCY] = DOFSA.[HCContributionAmountCY]
				INNER JOIN	Persons50	P
					ON	P.[mapJobsID] 		=	DOFSA.[mapJobsID]
					AND	P.[PersonsID]		=	DOFSA.[PersonsID]
				INNER JOIN	PersonCoverage50 PC			
					ON	P.[mapJobsID]		= 	PC.[mapJobsID]
					AND	P.[PersonsID]  		= 	PC.[PersonsID]
				INNER JOIN	camProducts PROD			
					ON	PC.[ProductsID] 	= 	PROD.[ProductsID]
					AND PC.[EmployersID] 	= 	PROD.[EmployersID]
					AND	PROD.[EmployerKey] 	= 	'19'
				INNER JOIN 	camOptions AS OPT			
					ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
					AND OPT.[ProductsID] 	=	PC.[ProductsID]
					AND OPT.[OptionsID] 	= 	PC.[OptionsID]
					AND	OPT.[OptOutFlag]	=	0
		WHERE	DOFSA.[mapJobsID] = @intJobsID
		AND		DOFSA.[HCContributionAmountCY] != '0'
		
		
		/**********************************************************************************************	
				Set DepCareBegPayPeriodDate for Changed coverage 
				Use CoverageChangeDate
		**********************************************************************************************/	
		UPDATE	DOFSA
		SET		[DepCareBegPayPeriodDate] = PC.[CoverageChangeDate]
		FROM	DataOutARESC04FSAEmployeeFSA DOFSA
				INNER JOIN ArchiveDataOutARESC04FSAEmployeeFSA ADOFSA 
					ON		ADOFSA.[mapJobsID]				=	DOFSA.[mapJobsID]
					AND		ADOFSA.[PersonsID]				=	DOFSA.[PersonsID]
					AND		ADOFSA.[DepCareContributionAmountCY] = DOFSA.[DepCareContributionAmountCY]
				INNER JOIN	Persons50	P
					ON	P.[mapJobsID] 		=	DOFSA.[mapJobsID]
					AND	P.[PersonsID]		=	DOFSA.[PersonsID]
				INNER JOIN	PersonCoverage50 PC			
					ON	P.[mapJobsID]		= 	PC.[mapJobsID]
					AND	P.[PersonsID]  		= 	PC.[PersonsID]
				INNER JOIN	camProducts PROD			
					ON	PC.[ProductsID] 	= 	PROD.[ProductsID]
					AND PC.[EmployersID] 	= 	PROD.[EmployersID]
					AND	PROD.[EmployerKey] 	= 	'20'
				INNER JOIN 	camOptions AS OPT			
					ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
					AND OPT.[ProductsID] 	=	PC.[ProductsID]
					AND OPT.[OptionsID] 	= 	PC.[OptionsID]
					AND	OPT.[OptOutFlag]	=	0
		WHERE	DOFSA.[mapJobsID] = @intJobsID
		AND		DOFSA.[DepCareContributionAmountCY] != '0'
		
		/**********************************************************************************************	
				Mark New Spouse Records per TD#4244
		**********************************************************************************************/
		UPDATE		DO
		SET			ActionFlag = 'N'
		FROM		DataOutARESC04FSAEmployeeSpouse DO
		LEFT JOIN	ArchiveDataOutARESC04FSAEmployeeSpouse ADO	On	DO.[mapJobsID] 	= ADO.[mapJobsID]
																And DO.[DependentsMapperID]	=	ADO.[DependentsMapperID]
		WHERE		DO.[mapJobsID]	=	687
		AND			ADO.[MapperID]	IS NULL
		AND			DO.[ErrorFlag] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Mark New Spouse Records', 1


		/**********************************************************************************************	
				Update HCBegPayPeriodDate for EmployeeFSA to be 16th day of the month
				prior to CoverageBeginDate. TD #2827
		*********************************************************************************************/	

		UPDATE	DO
		SET	
				DO.[HCBegPayPeriodDate] 	= 
		CAST(dateadd(d,17,dateadd(d,-(datepart(d,datepart(d,CAST(pc.[CoverageBeginDate] as smalldatetime)))),DATEADD(m,-1, CAST(pc.[CoverageBeginDate] as smalldatetime)))) AS VARCHAR(25))

		FROM	DataOutARESC04FSAEmployeeFSA 	DO
		inner JOIN	PersonCoverage50 PC			ON	DO.[mapJobsID] = PC.[mapJobsID]
								AND	DO.[PersonsID]  = PC.[PersonsID]
		inner JOIN	camProducts PROD			ON	PC.[ProductsID] = PROD.[ProductsID]
								AND PC.[EmployersID] = PROD.[EmployersID]
								AND	PROD.[EmployerKey] = '19'
		inner JOIN 	camOptions AS OPT			ON  	OPT.[EmployersID] = PC.[EmployersID]
								AND 	OPT.[ProductsID] = PC.[ProductsID]
								AND 	OPT.[OptionsID] = PC.[OptionsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		(DO.[ActionFlag] = 'N' OR DO.[ActionFlag] IS NULL)

		UPDATE	DO
		SET	
				DO.[HCBegPayPeriodDate] 	= 
		CAST(dateadd(d,17,dateadd(d,-(datepart(d,datepart(d,CAST(pc.[CoverageChangeDate] as smalldatetime)))),DATEADD(m,-1, CAST(pc.[CoverageChangeDate] as smalldatetime)))) AS VARCHAR(25))

		FROM	DataOutARESC04FSAEmployeeFSA 	DO
		inner JOIN	PersonCoverage50 PC			ON	DO.[mapJobsID] = PC.[mapJobsID]
								AND	DO.[PersonsID]  = PC.[PersonsID]
		inner JOIN	camProducts PROD			ON	PC.[ProductsID] = PROD.[ProductsID]
								AND PC.[EmployersID] = PROD.[EmployersID]
								AND	PROD.[EmployerKey] = '19'
		inner JOIN 	camOptions AS OPT			ON  	OPT.[EmployersID] = PC.[EmployersID]
								AND 	OPT.[ProductsID] = PC.[ProductsID]
								AND 	OPT.[OptionsID] = PC.[OptionsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'

		UPDATE	DO
		SET	
				DO.[DepCareBegPayPeriodDate] 	= 
		CAST(dateadd(d,17,dateadd(d,-(datepart(d,datepart(d,CAST(pc.[CoverageBeginDate] as smalldatetime)))),DATEADD(m,-1, CAST(pc.[CoverageBeginDate] as smalldatetime)))) AS VARCHAR(25))

		FROM	DataOutARESC04FSAEmployeeFSA 	DO
		inner JOIN	PersonCoverage50 PC			ON	DO.[mapJobsID] = PC.[mapJobsID]
								AND	DO.[PersonsID]  = PC.[PersonsID]
		inner JOIN	camProducts PROD			ON	PC.[ProductsID] = PROD.[ProductsID]
								AND PC.[EmployersID] = PROD.[EmployersID]
								AND	PROD.[EmployerKey] = '20'
		inner JOIN 	camOptions AS OPT			ON  	OPT.[EmployersID] = PC.[EmployersID]
								AND 	OPT.[ProductsID] = PC.[ProductsID]
								AND 	OPT.[OptionsID] = PC.[OptionsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		(DO.[ActionFlag] = 'N' OR DO.[ActionFlag] IS NULL)

		UPDATE	DO
		SET	
				DO.[DepCareBegPayPeriodDate] 	= 
		CAST(dateadd(d,17,dateadd(d,-(datepart(d,datepart(d,CAST(pc.[CoverageChangeDate] as smalldatetime)))),DATEADD(m,-1, CAST(pc.[CoverageChangeDate] as smalldatetime)))) AS VARCHAR(25))

		FROM	DataOutARESC04FSAEmployeeFSA 	DO
		inner JOIN	PersonCoverage50 PC			ON	DO.[mapJobsID] = PC.[mapJobsID]
								AND	DO.[PersonsID]  = PC.[PersonsID]
		inner JOIN	camProducts PROD			ON	PC.[ProductsID] = PROD.[ProductsID]
								AND PC.[EmployersID] = PROD.[EmployersID]
								AND	PROD.[EmployerKey] = '20'
		inner JOIN 	camOptions AS OPT			ON  	OPT.[EmployersID] = PC.[EmployersID]
								AND 	OPT.[ProductsID] = PC.[ProductsID]
								AND 	OPT.[OptionsID] = PC.[OptionsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'

		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		/*
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutARESC04FSAEmployeeFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HCTerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112


			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set Coverage End Date for termed records - HC FSA', 1
			
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutARESC04FSAEmployeeFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DepCareTerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set Coverage End Date for termed records - DC FSA', 1
		*/	
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutARESC04FSAEmployeeSpouse',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'SpouseFSATerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112
			
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set Coverage End Date for termed records - Spouse', 1	
									

				
		/**********************************************************************************************	
			Remove terms after 30 days, (error flag  = 1)
		**********************************************************************************************/
	
		UPDATE	DO
		SET		DO.[ErrorFlag] = 1
		FROM 	DataOutARESC04FSAEmployeeFSA DO
		WHERE	mapJobsID = @intJobsID
		AND		DATEDIFF(d,Cast(DO.[HCTerminationDate] as datetime),getdate()) > @intTermsRemain
		AND		DATEDIFF(d,Cast(DO.[DepCareTerminationDate] as datetime),getdate()) > @intTermsRemain
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Remove Terms after 30 days (Set error flag = 1)', 1			
			
		/**********************************************************************************************	
			Error out all associated records with terms errored out.  This will prevent us from showing
			demo, address, email, etc for a termination removed from the file.
		**********************************************************************************************/
		
		-- Demo
		UPDATE		DO
		SET			DO.[ErrorFlag] = 1
		FROM 		DataOutARESC04FSAEmployeeDemo DO
		LEFT JOIN	DataOutARESC04FSAEmployeeFSA DOFSA 	
			ON		DO.[mapJobsID] 	= 	DOFSA.[mapJobsID]
			AND		DO.[PersonsMapperID]	=	DOFSA.[PersonsMapperID]
		WHERE		DO.[mapJobsID] = @intJobsID
			AND		(DOFSA.[ErrorFlag] = 1
			OR		DOFSA.[PersonsMapperID] IS NULL)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Error out all associated records with terms errored out - Demo', 1			
			
		-- Address
		UPDATE		DO
		SET			DO.[ErrorFlag] = 1
		FROM 		DataOutARESC04FSAEmployeeAddress DO
		LEFT JOIN	DataOutARESC04FSAEmployeeFSA DOFSA 	
			ON		DO.[mapJobsID] 	= 	DOFSA.[mapJobsID]
			AND		DO.[PersonsMapperID]	=	DOFSA.[PersonsMapperID]
		WHERE		DO.[mapJobsID] = @intJobsID
			AND		(DOFSA.[ErrorFlag] = 1
			OR		DOFSA.[PersonsMapperID] IS NULL)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Error out all associated records with terms errored out - Address', 1			
		
		-- Spouse
		UPDATE		DO
		SET			DO.[ErrorFlag] = 1
		FROM 		DataOutARESC04FSAEmployeeSpouse DO
		LEFT JOIN	DataOutARESC04FSAEmployeeFSA DOFSA 	
			ON		DO.[mapJobsID] 	= 	DOFSA.[mapJobsID]
			AND		DO.[PersonsMapperID]	=	DOFSA.[PersonsMapperID]
		WHERE		DO.[mapJobsID] = @intJobsID
			AND		(DOFSA.[ErrorFlag] = 1
			OR		DOFSA.[PersonsMapperID] IS NULL)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Error out all associated records with terms errored out - Spouse', 1			
			
		-- Email
		UPDATE		DO
		SET			DO.[ErrorFlag] = 1
		FROM 		DataOutARESC04FSAEmployeeEmail DO
		LEFT JOIN	DataOutARESC04FSAEmployeeFSA DOFSA 	
			ON		DO.[mapJobsID] 	= 	DOFSA.[mapJobsID]
			AND		DO.[PersonsMapperID]	=	DOFSA.[PersonsMapperID]
		WHERE		DO.[mapJobsID] = @intJobsID
			AND		(DOFSA.[ErrorFlag] = 1
			OR		DOFSA.[PersonsMapperID] IS NULL)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Error out all associated records with terms errored out - Email', 1			


		
		SET @varLogMsg = 'Track Changes Logic'
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
SET @varLogMsg = 'Term add-back Formatting'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'HCTerminationDate',		112
EXEC sp_br_ChangeDateFormat     @intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'DepCareTerminationDate',  112
EXEC sp_br_ChangeDateFormat     @intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'HCBegPayPeriodDate',  112
EXEC sp_br_ChangeDateFormat     @intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'DepCareBegPayPeriodDate',  112
EXEC sp_br_ChangeDateFormat     @intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'EmployeesPayPeriod',  112


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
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
