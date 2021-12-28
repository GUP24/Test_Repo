create procedure stage.sp_DATAOUT_PLIC_P03_Agent_Payroll(	@intEmployersID int,
							@intJobsID as  int)



AS

DECLARE @varTableName 	varchar(30) 
DECLARE @varSQL 	varchar(1000)
DECLARE @intCvgCntr 	int
DECLARE @varCvgName 	varchar(30) 

/*
	DECLARE @intEmployersID int
	DECLARE	@intJobsID as int
	
	SET @intEmployersID = 49
	SET @intJobsID = 301
						
*/						

SET NOCOUNT ON

--Purge the data for the load
DELETE 	DataOutPLICP02P03PayrollMedicalPlan
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutPLICP02P03PayrollMedicalPlanDate
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutPLICP02P03PayrollMaritalStatus
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutPLICP02P03PayrollSpouseDOB
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutPLICP02P03PayrollSpouseName
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutPLICP02P03PayrollPremiumAmount
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID


/************************************************************
--Insert new PERSON Data for DataOutPLICP02P03PayrollMedicalPlan
************************************************************/
INSERT INTO DataOutPLICP02P03PayrollMedicalPlan	 (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[Payroll_Code],
	--[Filler1],
	[Employer_Key],
	--[Filler2],
	[Record_Key],
	[Record_Code],
	[Coverage_level],
	[Option_ID],
	[SSN],
	[Last_Name],
	[First_Name])
	(SELECT P.mapEmployersID,					   --[mapEmployersID],  
		P.mapJobsID,						   --[mapJobsID],  
		P.mapFileLoadLogID,					   --[mapFileLoadLogID],  
		--							   --[RecordID],  
		P.PersonsID,						   --[PersonsID],  
		ORG1.EmployerKey,					   --[Payroll_Code],  
		--							   --[Filler1],  
		P.EmployerKey,						   --[Employer_Key],  
		--							   --[Filler2],  
		'72',							   --[Record_Key],  
		'MPPL',							   --[Record_Code],  
		PC.eeCoverageLevelsID,					   --[Coverage_level],  
		OPT.EmployerKey,					   --[Option_ID],  
		P.SSN,							   --[SSN],  
		P.LastName,						   --[Last_Name],  
		P.FirstName						   --[First_Name],  
	FROM 	Persons P 
		INNER JOIN PersonCoverage PC	ON P.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
					AND PC.ProductsID = OPT.ProductsID
		INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
		INNER JOIN camOrgFieldsValues31 ORG1 ON P.OrgField1ID = ORG1.OrgFieldID
		INNER JOIN camOrgFieldsValues31 ORG3 ON P.OrgField3ID = ORG3.OrgFieldID
		INNER JOIN camPayCycle PCYC ON P.PayCycleID = PCYC.PayCycleID
	WHERE 	PROD.EmployerKey = '1'	--This is Medical
	AND	OPT.EmployerKey != '13'
	AND 	CHARINDEX('-',EL.EmployerKey,1) = 0
	AND	PCYC.EmployerKey = '3'
	AND	ORG3.EmployerKey IN ('1', '2', '8')
	--AND 	ORG1.OrgFieldLabel = 'Payroll System Code'
	AND		(	ISNUMERIC(ORG1.EmployerKey) = 1
			AND CAST(ORG1.EmployerKey as int) > 99
			)
	AND	(PC.CoverageBeginDate <> PC.CoverageEndDate OR PC.CoverageEndDate IS NULL)
	AND	(P.TerminationDate IS NULL OR P.TerminationDate > GetDate())
	AND 	P.mapEmployersID = @intEmployersID
	AND 	P.mapJobsID = @intJobsID
	AND	PC.mapJobsID = @intJobsID)
		

/************************************************************
--Insert new PERSON Data for DataOutPLICP02P03PayrollMedicalPlan
************************************************************/
INSERT INTO DataOutPLICP02P03PayrollMedicalPlanDate	 (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[Payroll_Code],
	--[Filler1],
	[Employer_Key],
	--[Filler2],
	[Record_Key],
	[Record_Code],
	[emp_med_cvg_eff_date])
	(SELECT P.mapEmployersID,					   --[mapEmployersID],
		P.mapJobsID,						   --[mapJobsID],
		P.mapFileLoadLogID,					   --[mapFileLoadLogID],
		--							   --[RecordID],
		P.PersonsID,						   --[PersonsID],
		ORG1.EmployerKey,					   --[Payroll_Code],
		--							   --[Filler1],
		P.EmployerKey,						   --[Employer_Key],
		--							   --[Filler2],
		'72',							   --[Record_Key],
		'MPED',							   --[Record_Code],
		PC.CoverageBeginDate					   --[emp_med_cvg_eff_date] 
	FROM 	Persons P 
		INNER JOIN PersonCoverage PC	ON P.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
					AND PC.ProductsID = OPT.ProductsID
		INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
		INNER JOIN camOrgFieldsValues31 ORG1 ON P.OrgField1ID = ORG1.OrgFieldID
		INNER JOIN camOrgFieldsValues31 ORG3 ON P.OrgField3ID = ORG3.OrgFieldID
		INNER JOIN camPayCycle PCYC ON P.PayCycleID = PCYC.PayCycleID
	WHERE 	PROD.EmployerKey = '1'	--This is Medical
	AND	OPT.EmployerKey != '13'
	AND 	CHARINDEX('-',EL.EmployerKey,1) = 0
	AND	PCYC.EmployerKey = '3'
	AND	ORG3.EmployerKey IN ('1', '2', '8')
	--AND 	ORG1.OrgFieldLabel = 'Payroll System Code'
	AND		(	ISNUMERIC(ORG1.EmployerKey) = 1
			AND CAST(ORG1.EmployerKey as int) > 99
			)
	AND	(PC.CoverageBeginDate <> PC.CoverageEndDate OR PC.CoverageEndDate IS NULL)
	AND	(P.TerminationDate IS NULL OR P.TerminationDate > GetDate())
	AND 	P.mapEmployersID = @intEmployersID
	AND 	P.mapJobsID = @intJobsID
	AND	PC.mapJobsID = @intJobsID)



/************************************************************
--Insert new PERSON Data for DataOutPLICP02P03PayrollMedicalPlan
************************************************************/
INSERT INTO DataOutPLICP02P03PayrollMaritalStatus (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[Payroll_Code],
	--[Filler1],
	[Employer_Key],
	--[Filler2],
	[Record_Key],
	[Record_Code],
	[Marital_Status])
	(SELECT P.mapEmployersID,					   --[mapEmployersID],
		P.mapJobsID,						   --[mapJobsID],
		P.mapFileLoadLogID,					   --[mapFileLoadLogID],
		--							   --[RecordID],
		P.PersonsID,						   --[PersonsID],
		ORG1.EmployerKey,					   --[Payroll_Code],
		--							   --[Filler1],
		P.EmployerKey,						   --[Employer_Key],
		--							   --[Filler2],
		'72',							   --[Record_Key],
		'MARS',							   --[Record_Code],
		P.eeMaritalStatusID					   --[Marital_Status])
	FROM 	Persons P 
		INNER JOIN PersonCoverage PC	ON P.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
					AND PC.ProductsID = OPT.ProductsID
		INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
		INNER JOIN camOrgFieldsValues31 ORG1 ON P.OrgField1ID = ORG1.OrgFieldID
		INNER JOIN camOrgFieldsValues31 ORG3 ON P.OrgField3ID = ORG3.OrgFieldID
		INNER JOIN camPayCycle PCYC ON P.PayCycleID = PCYC.PayCycleID
	WHERE 	PROD.EmployerKey = '1'	--This is Medical
	AND	OPT.EmployerKey != '13'
	AND 	CHARINDEX('-',EL.EmployerKey,1) = 0
	AND	PCYC.EmployerKey = '3'
	AND	ORG3.EmployerKey IN ('1', '2', '8')
	--AND 	ORG1.OrgFieldLabel = 'Payroll System Code'
	AND		(	ISNUMERIC(ORG1.EmployerKey) = 1
			AND CAST(ORG1.EmployerKey as int) > 99
			)
	AND	(PC.CoverageBeginDate <> PC.CoverageEndDate OR PC.CoverageEndDate IS NULL)
	AND	(P.TerminationDate IS NULL OR P.TerminationDate > GetDate())
	AND 	P.mapEmployersID = @intEmployersID
	AND 	P.mapJobsID = @intJobsID
	AND	PC.mapJobsID = @intJobsID)


/************************************************************
--Insert new PERSON Data for DataOutPLICP02P03PayrollSpouseDOB
************************************************************/
INSERT INTO DataOutPLICP02P03PayrollSpouseDOB (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[Payroll_Code],
	--[Filler1],
	[Employer_Key],
	--[Filler2],
	[Record_Key],
	[Record_Code],
	[SpouseDOB])
	(SELECT P.mapEmployersID,					   --[mapEmployersID],
		P.mapJobsID,						   --[mapJobsID],
		P.mapFileLoadLogID,					   --[mapFileLoadLogID],
		--							   --[RecordID],
		P.PersonsID,						   --[PersonsID],
		ORG1.EmployerKey,					   --[Payroll_Code],
		--							   --[Filler1],
		P.EmployerKey,						   --[Employer_Key],
		--							   --[Filler2],
		'72',							   --[Record_Key],
		'SBTH',							   --[Record_Code],
		D.DateOfBirth					   	   --[SpouseDOB])
	FROM 	Persons P 
	
		INNER JOIN PersonCoverage PC	ON P.PersonsID = PC.PersonsID
		INNER JOIN Dependents     D	ON P.PersonsID = D.PersonsID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
					AND PC.ProductsID = OPT.ProductsID
		INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
		INNER JOIN camOrgFieldsValues31 ORG1 ON P.OrgField1ID = ORG1.OrgFieldID
		INNER JOIN camOrgFieldsValues31 ORG3 ON P.OrgField3ID = ORG3.OrgFieldID
		INNER JOIN camPayCycle PCYC ON P.PayCycleID = PCYC.PayCycleID
	WHERE 	PROD.EmployerKey = '1'	--This is Medical
	AND	OPT.EmployerKey != '13'
	AND 	CHARINDEX('-',EL.EmployerKey,1) = 0
	AND	PCYC.EmployerKey = '3'
	AND	ORG3.EmployerKey IN ('1', '2', '8')
	--AND 	ORG1.OrgFieldLabel = 'Payroll System Code'
	AND		(	ISNUMERIC(ORG1.EmployerKey) = 1
			AND CAST(ORG1.EmployerKey as int) > 99
			)
	AND	(PC.CoverageBeginDate <> PC.CoverageEndDate OR PC.CoverageEndDate IS NULL)
	AND	(P.TerminationDate IS NULL OR P.TerminationDate > GetDate())
	AND	D.eeDependentRelationID in (2,8)
	AND	D.DependentOrder = 2
	AND	D.DateOfBirth IS NOT NULL
	AND 	P.mapEmployersID = @intEmployersID
	AND 	P.mapJobsID = @intJobsID
	AND	PC.mapJobsID = @intJobsID)


/************************************************************
--Insert new PERSON Data for DataOutPLICP02P03PayrollSpouseName
************************************************************/
INSERT INTO DataOutPLICP02P03PayrollSpouseName (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[Payroll_Code],
	--[Filler1],
	[Employer_Key],
	--[Filler2],
	[Record_Key],
	[Record_Code],
	[SpouseName])
	(SELECT P.mapEmployersID,					   --[mapEmployersID],
		P.mapJobsID,						   --[mapJobsID],
		P.mapFileLoadLogID,					   --[mapFileLoadLogID],
		--							   --[RecordID],
		P.PersonsID,						   --[PersonsID],
		ORG1.EmployerKey,					   --[Payroll_Code],
		--							   --[Filler1],
		P.EmployerKey,						   --[Employer_Key],
		--							   --[Filler2],
		'72',							   --[Record_Key],
		'SNAM',							   --[Record_Code],
		ISNULL(D.LastName,'') + ', ' + ISNULL(D.FirstName,'') + ' ' + SUBSTRING(ISNULL(D.MiddleName,''),1,1)  --Dep Name					   --[Marital_Status])
	FROM 	Persons P 
		INNER JOIN PersonCoverage PC	ON P.PersonsID = PC.PersonsID
		INNER JOIN Dependents     D	ON P.PersonsID = D.PersonsID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
					AND PC.ProductsID = OPT.ProductsID
		INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
		INNER JOIN camOrgFieldsValues31 ORG1 ON P.OrgField1ID = ORG1.OrgFieldID
		INNER JOIN camOrgFieldsValues31 ORG3 ON P.OrgField3ID = ORG3.OrgFieldID
		INNER JOIN camPayCycle PCYC ON P.PayCycleID = PCYC.PayCycleID
	WHERE 	PROD.EmployerKey = '1'	--This is Medical
	AND	OPT.EmployerKey != '13'
	AND 	CHARINDEX('-',EL.EmployerKey,1) = 0
	AND	PCYC.EmployerKey = '3'
	AND	ORG3.EmployerKey IN ('1', '2', '8')
	--AND 	ORG1.OrgFieldLabel = 'Payroll System Code'
	AND		(	ISNUMERIC(ORG1.EmployerKey) = 1
			AND CAST(ORG1.EmployerKey as int) > 99
			)
	AND	(PC.CoverageBeginDate <> PC.CoverageEndDate OR PC.CoverageEndDate IS NULL)
	AND	(P.TerminationDate IS NULL OR P.TerminationDate > GetDate())
	AND	D.eeDependentRelationID in (2,8)
	AND	D.DependentOrder = 2
	AND 	P.mapEmployersID = @intEmployersID
	AND 	P.mapJobsID = @intJobsID
	AND	PC.mapJobsID = @intJobsID)



/************************************************************
--Insert new PERSON Data for DataOutPLICP02P03PayrollPremiumAmount
************************************************************/
INSERT INTO DataOutPLICP02P03PayrollPremiumAmount (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[Payroll_Code],
	--[Filler1],
	[Employer_Key],
	--[Filler2],
	[Record_Key],
	[Genesys_Mnemonic],
	[Premium_Amount],
	[Option_ID],
	[Volume],
	[Group_Life_Type],
	[Acct_code],
	[ProductsID],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate])
	(SELECT P.mapEmployersID,					   --[mapEmployersID],
		P.mapJobsID,						   --[mapJobsID],
		P.mapFileLoadLogID,					   --[mapFileLoadLogID],
		--							   --[RecordID],
		P.PersonsID,						   --[PersonsID],
		ORG1.EmployerKey,					   --[Payroll_Code],
		--							   --[Filler1],
		P.EmployerKey,						   --[Employer_Key],
		--							   --[Filler2],
		'72',							   --[Record_Key],
		PROD.EmployerKey,					   --[Genesys_Mnemonic],
		PayPeriodCost = CASE PROD.TaxBasis 
					WHEN 1 THEN CASE 
							WHEN ISNULL(PC.PayPeriodCost,0) < 0 
								THEN ISNULL(CAST(CAST(PC.PayPeriodCost as decimal(15,2)) as varchar),0)	--[Premium_Amount],
								ELSE '-' + ISNULL(CAST(CAST(PC.PayPeriodCost as decimal(15,2)) as varchar),0)	--[Premium_Amount],
							END
					WHEN 0 THEN ISNULL(CAST(CAST(PC.PayPeriodCost as decimal(15,2)) as varchar),0)
			END,
		OPT.EmployerKey,						   --[Option_ID])
		PC.Volume,						   --Volume
		Group_Life_Type = CASE PROD.EmployerKey
					WHEN 13 THEN 'Pre'
					END,
		ORG3.EmployerKey,
		PROD.EmployerKey,					--[ProductsID],
		PC.CoverageBeginDate,					--[CoverageBeginDate],
		PC.CoverageChangeDate,					--[CoverageChangeDate],
		PC.CoverageEndDate					--[CoverageEndDate])
	FROM 	Persons P						
		INNER JOIN PersonCoverage PC	ON P.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
					AND PC.ProductsID = OPT.ProductsID
		INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
		INNER JOIN camOrgFieldsValues31 ORG1 ON P.OrgField1ID = ORG1.OrgFieldID
		INNER JOIN camOrgFieldsValues31 ORG3 ON P.OrgField3ID = ORG3.OrgFieldID
		INNER JOIN camPayCycle PCYC ON P.PayCycleID = PCYC.PayCycleID
	WHERE 	CHARINDEX('-',EL.EmployerKey,1) = 0
	AND	ORG3.EmployerKey IN ('1', '2', '8')
	AND	PCYC.EmployerKey = '3'
	--AND 	ORG1.OrgFieldLabel = 'Payroll System Code'
	AND		(	ISNUMERIC(ORG1.EmployerKey) = 1
			AND CAST(ORG1.EmployerKey as int) > 99
			)
	AND	(PC.CoverageBeginDate <> PC.CoverageEndDate OR PC.CoverageEndDate IS NULL)
	AND	(P.TerminationDate IS NULL OR P.TerminationDate > GetDate())
	AND 	P.mapEmployersID = @intEmployersID
	AND 	P.mapJobsID = @intJobsID
	AND	PC.mapJobsID = @intJobsID)


INSERT INTO DataOutPLICP02P03PayrollPremiumAmount (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[Payroll_Code],
	--[Filler1],
	[Employer_Key],
	--[Filler2],
	[Record_Key],
	[Genesys_Mnemonic],
	[Premium_Amount],
	[Option_ID],
	[Volume],
	[Group_Life_Type],
	[Acct_code],
	[ProductsID],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate])
	(SELECT mapEmployersID,					   --[mapEmployersID],
		mapJobsID,						   --[mapJobsID],
		mapFileLoadLogID,					   --[mapFileLoadLogID],
		--							   --[RecordID],
		PersonsID,						   --[PersonsID],
		Payroll_Code,					   --[Payroll_Code],
		--							   --[Filler1],
		Employer_Key,						   --[Employer_Key],
		--							   --[Filler2],
		Record_Key,							   --[Record_Key],
		Genesys_Mnemonic,					   --[Genesys_Mnemonic],
		ISNULL(Volume,0),
		Option_ID,						   --[Option_ID])
		Volume,						   --Volume
		'Vol',
		Acct_code,
		ProductsID,					--[ProductsID],
		CoverageBeginDate,					--[CoverageBeginDate],
		CoverageChangeDate,					--[CoverageChangeDate],
		CoverageEndDate					--[CoverageEndDate])
	FROM 	DataOutPLICP02P03PayrollPremiumAmount 
	WHERE	mapEmployersID = @intEmployersID
	AND	mapJobsID = @intJobsID
	AND	Group_Life_Type = 'Pre')


/*************************************************
Update Retired Agents will have the opposite value
*************************************************/
UPDATE 	DA
SET 	Premium_Amount = ABS(Premium_Amount)
FROM 	DataOutPLICP02P03PayrollPremiumAmount DA
	INNER JOIN Persons P ON DA.PersonsID = P.PersonsID
	INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
	INNER JOIN camOrgFieldsValues31 ORG3 ON P.OrgField3ID = ORG3.OrgFieldID
	INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
				AND DA.Genesys_Mnemonic = PROD.EmployerKey	
WHERE	DA.mapEmployersID = @intEmployersID
AND	DA.mapJobsID = @intJobsID
AND	P.mapEmployersID = @intEmployersID
AND	P.mapJobsID = @intJobsID
AND	ORG3.EmployerKey = '8'
AND	PROD.TaxBasis = 1

	
/***********************************************************
SET THE Value of the Opt Out Options to Pos
	-Per Conversation / Email 
	**** This is to handle Coverage Credits
		We want to send a Positive Value here
***********************************************************/
UPDATE 	DA
SET 	Premium_Amount = ABS(Premium_Amount)
FROM 	DataOutPLICP02P03PayrollPremiumAmount DA
	INNER JOIN camProducts PROD ON DA.Genesys_Mnemonic = PROD.EmployerKey
	INNER JOIN camOptions OPT ON DA.Option_ID = OPT.EmployerKey
				AND PROD.ProductsID = OPT.ProductsID
WHERE 	DA.mapEmployersID = @intEmployersID
AND 	DA.mapJobsID = @intJobsID
AND 	OPT.OptOutFlag = 1
AND 	DA.Premium_Amount IS NOT NULL

/***********************************************************
SET THE Value of the Opt Out Options to Pos
	-Per Conversation / Email 
	From		Sharon Sneed
	Date		Wed 2/13/02 7:05 PM
	Subject		PLIC P02 FSA issue
	Message		Here is what was sent for Carolyn Smith SSN XXXXXXXXX for FSA Healthcare:

			12/21/01  001     023149CS    72EN5400000833L
			1/9/02    001     023149CS    72EN5400000000{
			1/23/02   001     023149CS    72EN5400000034G
			2/9/02    no transaction

			So, she made a contribution of 83.33 on paycheck 1, no contribution on
			paycheck 2, a POSITIVE contribution of 3.47 on paycheck 3 and 4.   This
			means that she was given back 3.47 on her last 2 paychecks.  FSA amounts
			should always be negative.

			Basically we need to send a 0 transaction for her or she will always get 3.47 back in her paycheck.

	--Changed This to only affect ProductType 7
	
	--How Campus Handles FSA.
		If someone Opt's out, and they have already
		contributed for the year.  Their Contribution
		amount goes into the Goal Amount, and their
		PayPeriodCost is recalc'd.
		** Since they are no longer contributing to 
		FSA, we want to Send Zero's in this case
***********************************************************/
UPDATE 	DA
SET 	Premium_Amount = '0' --ABS(Premium_Amount)
FROM 	DataOutPLICP02P03PayrollPremiumAmount DA
	INNER JOIN camProducts PROD ON DA.Genesys_Mnemonic = PROD.EmployerKey
	INNER JOIN camOptions OPT ON DA.Option_ID = OPT.EmployerKey
				AND PROD.ProductsID = OPT.ProductsID
WHERE 	DA.mapEmployersID = @intEmployersID
AND 	DA.mapJobsID = @intJobsID
AND 	OPT.OptOutFlag = 1
AND	PROD.eeProductTypeID = 7
AND 	DA.Premium_Amount IS NOT NULL


--Update the Costs to Zero where there Coverages have ended
UPDATE 	DataOutPLICP02P03PayrollPremiumAmount
SET 	Premium_Amount = CASE WHEN CHARINDEX('-',Premium_Amount,1) = 0 THEN '0.00'
				ELSE	'-0.00'
				END
WHERE	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID
AND	CoverageEndDate IS NOT NULL
AND	CAST(CoverageEndDate as datetime) < GetDate()


go
dba.stagetodbo
go
