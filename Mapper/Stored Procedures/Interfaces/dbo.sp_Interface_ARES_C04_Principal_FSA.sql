   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_ARES_C04_Principal_FSA]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_ARES_C04_Principal_FSA]
GO



CREATE PROCEDURE dbo.sp_Interface_ARES_C04_Principal_FSA
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a an FSA pull for ARES Principal

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		05/03/2005

History:	Richard W Collins 		05/03/2005	Created

			Richard W Collins		05/25/2006	Modified	TD #1372 (BAEDI) and ITG #37427
			Added logic to update Coverage End dates in FSA record for HC FSA and DC FSA
			for Opt-Outs
			

Notes:		

Sample:

DECLARE		@intEmployersID	int
DECLARE		@intJobsID		int

SET 		@intEmployersID	= 72
SET			@intJobsID 		= 687

exec 		dbo.sp_Interface_ARES_C04_Principal_FSA 	@intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int
DECLARE @intPayPeriods			int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 72
	SET 	@intJobsID 			= 687
*/


SET NOCOUNT ON


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect	@intEmployersID, 
											@intJobsID, 
											NULL, 
											NULL, 
											NULL, 
											NULL
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLEAR MAP ERROR'S TABLE
This will delete the Data Out Tables, and the mapError's Table
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
									@intJobsID,
									@varLSPrefix,
									@intCampusEmployersID OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables	@intEmployersID, 
									@intJobsID,
									@intLogLoadID,
									@varLSPrefix,
									@intNextYearMode,
									@intCampusEmployersID

--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
/*
exec sp_DATAOUT_$							@intEmployersID, 
											@intJobsID,
											@intLogLoadID
*/
--Call the Dynamic Mapper sp
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END

	

	
/**********************************************************************************************	
		Update ProductBAFFCode19 for HealthCare FSA
*********************************************************************************************/	
UPDATE	DO
SET		DO.[ProductBAFFCode19] 				= '1',
		DO.[EmployeeFSAEffectiveDate] 		= PC.[ProductStartDate],
		DO.[HCBegPayPeriodDate] 			= PC.[CoverageCostChangeDate],
		DO.[HCContributionAmountCY] 		= PC.[PayPeriodCostPre],
		DO.[HCAnnualElectionAmount] 		= PC.[GoalAmount],
		DO.[HCContributionAmountYTD]		= 0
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
		Update ProductBAFFCode20 for Dependent Care FSA
*********************************************************************************************/	
UPDATE	DO
SET		DO.[ProductBAFFCode20] 				= '1',
		DO.[DepCareBegPayPeriodDate] 		= PC.[CoverageCostChangeDate],
		DO.[DepCareContributionAmountCY] 	= PC.[PayPeriodCostPre],
		DO.[DepCareAnnualElectionAmount] 	= PC.[GoalAmount],
		DO.[DepCareContributionAmountYTD]	= 0,
		DO.[EmployeeFSAEffectiveDate]		= 	CASE 
													WHEN DO.[EmployeeFSAEffectiveDate] IS NULL THEN  PC.[ProductStartDate]
													ELSE DO.[EmployeeFSAEffectiveDate]
												END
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
SET			DO.[HCBegPayPeriodDate] = CASE WHEN Cast(T.[PayrollSnapDate] as datetime) <= cast('6/16/2005' as datetime)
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
SET			DO.[DepCareBegPayPeriodDate] = CASE WHEN Cast(T.[PayrollSnapDate] as datetime) <= cast('6/16/2005' as datetime)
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
SET			DO.[EmployeesPayPeriod] = CASE WHEN Cast(T.[PayrollEndDate] as datetime) <= cast('6/15/2005' as datetime)
										THEN '06/15/2005'
										ELSE T.[PayrollEndDate]
										END
FROM		DataOutARESC04FSAEmployeeFSA DO
INNER JOIN 	@tblPayFeed T ON DO.[PersonsID] = T.[PersonsID]
WHERE		DO.[mapJobsID] = @intJobsID


DELETE
FROM	@tblPayFeed

/**********************************************************************************************	
		If personstatus = 1 - terminated, then update HCContributionAmountCY to zero per the ISD
**********************************************************************************************/	
UPDATE		DO
SET			DO.[HCContributionAmountCY] = '0',
			DO.[DepCareContributionAmountCY] = '0'
FROM		DataOutARESC04FSAEmployeeFSA DO
JOIN		Persons50 P							ON	DO.[MapperID] = P.[MapperID]
												AND	DO.[mapJobsID] = P.[mapJobsID]
WHERE		DO.[mapJobsID] = @intJobsID
AND			P.[eePersonStatusID] = 1



/**********************************************************************************************	
		Calculate the estimated YTD contribution amounts for Health care and Dependent care FSA
		Add the amount in the archive to the current contribution and populate the YTD on the 
		DataOut table.
**********************************************************************************************/	
-- Health Care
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
	

/*************************************************************************
BUSINESS RULE
*************************************************************************/
/*
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'SSN'
EXEC sp_br_Chop_Field		 @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'MiddleInitial', 1

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'OriginalHireDate',	101
*/

--// TODO: Update tables to their correct names.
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
exec sp_br_ReplaceField	 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'HCContributionAmountYTD',	'.', ''
exec sp_br_ReplaceField	 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'HCAnnualElectionAmount',	'.', ''
exec sp_br_ReplaceField	 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'DepCareContributionAmountCY',	'.', ''
exec sp_br_ReplaceField	 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'DepCareContributionAmountYTD',	'.', ''
exec sp_br_ReplaceField	 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeFSA', 'DepCareAnnualElectionAmount',	'.', ''

exec sp_br_ReplaceField	 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeDemo', 'EmployeePhoneNumber',	'-', ''
exec sp_br_ReplaceField	 	@intEmployersID, @intJobsID, 'DataOutARESC04FSAEmployeeAddress', 'ZipCodeExt',	'-', ''



/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
		--Flag the New Records with a N
		Write custom code here to mark new records for only FSA table
		*********************************************/
	--	EXEC sp_Change_Mark_New_Records		@intEmployersID, 
	--										@intJobsID, 
	--										@vcAdditionalClause	= 'AND A.[ProductBAFFCode19] = B.[ProductBAFFCode19] AND 20..',
	--										@intAddBackTerm		= 1,
	--										@intAddBackChange	= 0

		/*********************************************
		-- Add back termed records for DataOutARESC04FSAEmployeeFSA
		*********************************************/
	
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
	

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END

			
			
			
		-- TODO ADD SPOUSE TERM ADD BACK DataOutARESC04FSAEmployeeSpouse?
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
			

		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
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


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
			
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


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
			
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

		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
/*		
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutARESC04FSAEmployeeFSA',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 1
									*/
									
		/*********************************************************************************************	
				TD #1372
				Set FSA Coverage End date for Opt Out
				
				HC FSA
		**********************************************************************************************/
		UPDATE	DO
		SET		[HCTerminationDate] = DateAdd(-1,d,PC.[CoverageBeginDate])
		FROM 	DataOutARESC04FSAEmployeeFSA DO
				INNER JOIN	PersonCoverage50 PC			ON	DO.[mapJobsID] = PC.[mapJobsID]
														AND	DO.[PersonsID]  = PC.[PersonsID]
				INNER JOIN	camProducts PROD			ON	PC.[ProductsID] = PROD.[ProductsID]
														AND PC.[EmployersID] = PROD.[EmployersID]
														AND	PROD.[EmployerKey] = '19'
				INNER JOIN 	camOptions AS OPT			ON  OPT.[EmployersID] = PC.[EmployersID]
														AND OPT.[ProductsID] = PC.[ProductsID]
														AND OPT.[OptionsID] = PC.[OptionsID]
														AND OPT.[OptOutFlag] = 0
		WHERE	DO.[mapJobsID] = @intJobsID		
		AND		Cast(DO.[HCContributionAmountCY] as int) = 0
		AND		HCTerminationDate IS NULL
		
		
									
		/**********************************************************************************************	
			Remove terms after 30 days, (error flag  = 1)
		**********************************************************************************************/
	
		UPDATE	DO
		SET		DO.[ErrorFlag] = 1
		FROM 	DataOutARESC04FSAEmployeeFSA DO
		WHERE	mapJobsID = @intJobsID
		AND		DATEDIFF(d,Cast(DO.[HCTerminationDate] as datetime),getdate()) > 30
		AND		DATEDIFF(d,Cast(DO.[DepCareTerminationDate] as datetime),getdate()) > 30
		
		/**********************************************************************************************	
			Error out all associated records with terms errored out.  This will prevent us from showing
			demo, address, email, etc for a termination removed from the file.
		**********************************************************************************************/
		
		-- Demo
		UPDATE	DO
		SET		DO.[ErrorFlag] = 1
		FROM 	DataOutARESC04FSAEmployeeDemo DO
		JOIN	DataOutARESC04FSAEmployeeFSA DOFSA 	ON	DO.[mapJobsID] 	= 	DOFSA.[mapJobsID]
													AND	DO.[PersonsMapperID]	=	DOFSA.[PersonsMapperID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DOFSA.[ErrorFlag] = 1
		
		-- Address
		UPDATE	DO
		SET		DO.[ErrorFlag] = 1
		FROM 	DataOutARESC04FSAEmployeeAddress DO
		JOIN	DataOutARESC04FSAEmployeeFSA DOFSA 	ON	DO.[mapJobsID] 	= 	DOFSA.[mapJobsID]
													AND	DO.[PersonsMapperID]	=	DOFSA.[PersonsMapperID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DOFSA.[ErrorFlag] = 1
		
		
		-- Spouse
		UPDATE	DO
		SET		DO.[ErrorFlag] = 1
		FROM 	DataOutARESC04FSAEmployeeSpouse DO
		JOIN	DataOutARESC04FSAEmployeeFSA DOFSA 	ON	DO.[mapJobsID] 	= 	DOFSA.[mapJobsID]
													AND	DO.[PersonsMapperID]	=	DOFSA.[PersonsMapperID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DOFSA.[ErrorFlag] = 1
		
		-- Email
		UPDATE	DO
		SET		DO.[ErrorFlag] = 1
		FROM 	DataOutARESC04FSAEmployeeEmail DO
		JOIN	DataOutARESC04FSAEmployeeFSA DOFSA 	ON	DO.[mapJobsID] 	= 	DOFSA.[mapJobsID]
													AND	DO.[PersonsMapperID]	=	DOFSA.[PersonsMapperID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DOFSA.[ErrorFlag] = 1

	END

/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END

/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID

/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID
*/
--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID



/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem with sp_get_Job_Prefs.'
			WHEN 2 THEN 'Error There was a Problem with sp_LogLoad_NoSelect.'
			WHEN 3 THEN 'Error There was a Problem with sp_br_DeleteTablesForJob.'
			WHEN 4 THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn'
			WHEN 5 THEN 'Error There was a Problem with sp_get_BAFF_CampusConfigTables.'
			WHEN 6 THEN 'Error There was a Problem with sp_get_BAFF_Standard_Tables.'
			WHEN 7 THEN 'Error There was a Problem with sp_br_DynamicMapping.'
			WHEN 8 THEN 'Error There was a Problem with sp_Conversion_ForJobTables.'
			WHEN 9 THEN 'Error There was a Problem with sp_Change_Mark_New_Records.'
			WHEN 10 THEN 'Error There was a Problem with sp_TC_StampTermDate.'
			WHEN 11 THEN 'Error There was a Problem with sp_br_ArchiveDataOut.'
			WHEN 12 THEN 'Error There was a Problem with Update mapFileLoadLog.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

