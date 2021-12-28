SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_TrackChanges_PLIC_P02P03_Payroll    Script Date: 4/5/2002 10:25:45 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_TrackChanges_PLIC_P02P03_Payroll]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_TrackChanges_PLIC_P02P03_Payroll]
GO


CREATE PROCEDURE [dbo].[sp_TrackChanges_PLIC_P02P03_Payroll](	@intEmployersID as int,
								@intJobsID as int,
								@intTestMode as int)
AS

/******************************************************************
Purpose :   This Proc will Determine Changes for PLIC P02/ P03


Inputs  :   	EmployersID
		JobID
		intTestMode
		
Returns :   	None

Authors	:	Christopher Richards		12/04/2001

History:	Christopher Richards	1/8/2004	Don't send Terms again
		
*******************************************************************/

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID		int
	SET @intEmployersID = 49
	SET @intJobsID = 300
*/

SET NOCOUNT ON


/***********************
DETECT CHANGES
I 	= New Reocrds based on EmployerKey and Genesys_Mnumonic
C	= Change in one of the ITems

NDedA	= New Deduction Amount for the Same Product / Option
DedTm	= Coverage Ended (Current Record has a coverage End, Previous Record Did not)
TERMD 	= Records that were on Previous Pull, but not on Current Pull
		(This could happen where a future coverage is approved, sent
			and then Changed to Not Approved - it would not be pulled, because it would 
			still be sitting in the App Table)
Chnge	= These are Terminated Deduction where 
		--the Person Changed Deductions, we Terminated the Old One
		--The Current Coverage Ended, we add back the old One
***********************/

/***************************	
--Ident New Records
***************************/
/**********************************************************************************************	
--				DataOutPLICP02P03PayrollMedicalPlan
**********************************************************************************************/
UPDATE 	DO
SET 	ActionFlag = 'I'
FROM	DataOutPLICP02P03PayrollMedicalPlan DO
		LEFT JOIN ArchiveDataOutPLICP02P03PayrollMedicalPlan ADO ON DO.Employer_Key = ADO.Employer_Key
																AND	DO.mapJobsID = ADO.mapJobsID
WHERE 	DO.mapEmployersID = @intEmployersID
AND 	DO.mapJobsID = @intJobsID
AND 	ADO.Employer_Key IS NULL

IF @intTestMode = 0
	BEGIN
	INSERT INTO ArchiveDataOutPLICP02P03PayrollMedicalPlan
	SELECT 	*
	FROM	DataOutPLICP02P03PayrollMedicalPlan
	WHERE 	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND 	ActionFlag = 'I'
	END

/**********************************************************************************************	
--				DataOutPLICP02P03PayrollMedicalPlanDate
**********************************************************************************************/
UPDATE 	DO
SET 	ActionFlag = 'I'
FROM	DataOutPLICP02P03PayrollMedicalPlanDate DO
		LEFT JOIN ArchiveDataOutPLICP02P03PayrollMedicalPlanDate ADO ON DO.Employer_Key = ADO.Employer_Key
																AND	DO.mapJobsID = ADO.mapJobsID
WHERE 	DO.mapEmployersID = @intEmployersID
AND 	DO.mapJobsID = @intJobsID
AND 	ADO.Employer_Key IS NULL

IF @intTestMode = 0
	BEGIN
	INSERT INTO ArchiveDataOutPLICP02P03PayrollMedicalPlanDate
	SELECT 	*
	FROM	DataOutPLICP02P03PayrollMedicalPlanDate
	WHERE 	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND 	ActionFlag = 'I'
	END

/**********************************************************************************************	
--				DataOutPLICP02P03PayrollMaritalStatus
**********************************************************************************************/
UPDATE 	DO
SET 	ActionFlag = 'I'
FROM	DataOutPLICP02P03PayrollMaritalStatus DO
		LEFT JOIN ArchiveDataOutPLICP02P03PayrollMaritalStatus ADO ON DO.Employer_Key = ADO.Employer_Key
																AND	DO.mapJobsID = ADO.mapJobsID
WHERE 	DO.mapEmployersID = @intEmployersID
AND 	DO.mapJobsID = @intJobsID
AND 	ADO.Employer_Key IS NULL

IF @intTestMode = 0
	BEGIN
	INSERT INTO ArchiveDataOutPLICP02P03PayrollMaritalStatus
	SELECT 	*
	FROM	DataOutPLICP02P03PayrollMaritalStatus
	WHERE 	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND 	ActionFlag = 'I'
	END

/**********************************************************************************************	
--				DataOutPLICP02P03PayrollSpouseDOB
**********************************************************************************************/
UPDATE 	DO
SET 	ActionFlag = 'I'
FROM	DataOutPLICP02P03PayrollSpouseDOB DO
		LEFT JOIN ArchiveDataOutPLICP02P03PayrollSpouseDOB ADO ON DO.Employer_Key = ADO.Employer_Key
																AND	DO.mapJobsID = ADO.mapJobsID
WHERE 	DO.mapEmployersID = @intEmployersID
AND 	DO.mapJobsID = @intJobsID
AND 	ADO.Employer_Key IS NULL

IF @intTestMode = 0
	BEGIN
	INSERT INTO ArchiveDataOutPLICP02P03PayrollSpouseDOB
	SELECT 	*
	FROM	DataOutPLICP02P03PayrollSpouseDOB
	WHERE 	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND 	ActionFlag = 'I'
	END

/**********************************************************************************************	
--				DataOutPLICP02P03PayrollSpouseName
**********************************************************************************************/
UPDATE 	DO
SET 	ActionFlag = 'I'
FROM	DataOutPLICP02P03PayrollSpouseName DO
		LEFT JOIN ArchiveDataOutPLICP02P03PayrollSpouseName ADO ON DO.Employer_Key = ADO.Employer_Key
																AND	DO.mapJobsID = ADO.mapJobsID
WHERE 	DO.mapEmployersID = @intEmployersID
AND 	DO.mapJobsID = @intJobsID
AND 	ADO.Employer_Key IS NULL

IF @intTestMode = 0
	BEGIN
	INSERT INTO ArchiveDataOutPLICP02P03PayrollSpouseName
	SELECT 	*
	FROM	DataOutPLICP02P03PayrollSpouseName
	WHERE 	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND 	ActionFlag = 'I'
	END

/************************************************
Don't send Terms again	1/8/2003 - CCR
************************************************/
DELETE	DO
FROM	DataOutPLICP02P03PayrollPremiumAmount DO
		INNER JOIN ArchiveDataOutPLICP02P03PayrollPremiumAmount_Term DOT
			ON DO.mapEmployersID = DOT.mapEmployersID
			AND DO.mapJobsID = DOT.mapJobsID
			AND DO.Employer_Key = DOT.Employer_Key
			AND DO.ProductsID = DOT.ProductsID
			AND DO.Option_ID = DOT.Option_ID
			AND DO.CoverageBeginDate = DOT.CoverageBeginDate
			AND DO.CoverageChangeDate = DOT.CoverageChangeDate
			AND DO.CoverageEndDate = DOT.CoverageEndDate
WHERE 	DO.mapJobsID = @intJobsID

/**********************************************************************************************	
--				DataOutPLICP02P03PayrollPremiumAmount
**********************************************************************************************/
UPDATE 	DO
SET 	ActionFlag = 'I'
FROM	DataOutPLICP02P03PayrollPremiumAmount DO
		LEFT JOIN ArchiveDataOutPLICP02P03PayrollPremiumAmount ADO ON DO.Employer_Key = ADO.Employer_Key
															AND DO.Genesys_Mnemonic = ADO.Genesys_Mnemonic
															AND	DO.mapJobsID = ADO.mapJobsID
WHERE 	DO.mapEmployersID = @intEmployersID
AND 	DO.mapJobsID = @intJobsID
AND 	ADO.Employer_Key IS NULL

IF @intTestMode = 0
	BEGIN
	INSERT INTO ArchiveDataOutPLICP02P03PayrollPremiumAmount
	SELECT 	*
	FROM	DataOutPLICP02P03PayrollPremiumAmount
	WHERE 	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND 	ActionFlag = 'I'
	END


	
/***************************	
--Ident Change Only
***************************/
/**********************************************************************************************	
--				DataOutPLICP02P03PayrollMedicalPlan
**********************************************************************************************/
UPDATE 	DO
SET 	ActionFlag = 'C'
FROM	DataOutPLICP02P03PayrollMedicalPlan DO
		INNER JOIN ArchiveDataOutPLICP02P03PayrollMedicalPlan ADO ON DO.Employer_Key = ADO.Employer_Key
																AND	DO.mapJobsID = ADO.mapJobsID
WHERE 	DO.mapEmployersID = @intEmployersID
AND 	DO.mapJobsID = @intJobsID
AND		ADO.mapEmployersID = @intEmployersID
AND		ADO.mapJobsID = @intJobsID
AND 	(
			DO.Payroll_Code <> ADO.Payroll_Code
		OR	DO.Coverage_level <> ADO.Coverage_level
		OR	DO.Option_ID <> ADO.Option_ID
		)

IF @intTestMode = 0
	BEGIN
	INSERT INTO ArchiveDataOutPLICP02P03PayrollMedicalPlanHistory
	SELECT 	ADO.*
	FROM	DataOutPLICP02P03PayrollMedicalPlan DO
			INNER JOIN ArchiveDataOutPLICP02P03PayrollMedicalPlan ADO ON DO.Employer_Key = ADO.Employer_Key
																AND	DO.mapJobsID = ADO.mapJobsID
	WHERE 	DO.mapEmployersID = @intEmployersID
	AND 	DO.mapJobsID = @intJobsID
	AND		ADO.mapEmployersID = @intEmployersID
	AND		ADO.mapJobsID = @intJobsID
	AND 	DO.ActionFlag = 'C'
	
	DELETE	ADO
	FROM	DataOutPLICP02P03PayrollMedicalPlan DO
			INNER JOIN ArchiveDataOutPLICP02P03PayrollMedicalPlan ADO ON DO.Employer_Key = ADO.Employer_Key
																AND	DO.mapJobsID = ADO.mapJobsID
	WHERE 	DO.mapEmployersID = @intEmployersID
	AND 	DO.mapJobsID = @intJobsID
	AND		ADO.mapEmployersID = @intEmployersID
	AND		ADO.mapJobsID = @intJobsID
	AND 	DO.ActionFlag = 'C'
	
	INSERT INTO ArchiveDataOutPLICP02P03PayrollMedicalPlan
	SELECT	*
	FROM 	DataOutPLICP02P03PayrollMedicalPlan
	WHERE	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND		ActionFlag = 'C'
	END

/**********************************************************************************************	
--				DataOutPLICP02P03PayrollMedicalPlanDate
**********************************************************************************************/
UPDATE 	DO
SET 	ActionFlag = 'C'
FROM	DataOutPLICP02P03PayrollMedicalPlanDate DO
		INNER JOIN ArchiveDataOutPLICP02P03PayrollMedicalPlanDate ADO ON DO.Employer_Key = ADO.Employer_Key
																AND	DO.mapJobsID = ADO.mapJobsID
WHERE 	DO.mapEmployersID = @intEmployersID
AND 	DO.mapJobsID = @intJobsID
AND		ADO.mapEmployersID = @intEmployersID
AND		ADO.mapJobsID = @intJobsID
AND 	(
			DO.Payroll_Code <> ADO.Payroll_Code
		OR	DO.emp_med_cvg_eff_date <> ADO.emp_med_cvg_eff_date
		)

IF @intTestMode = 0
	BEGIN
	INSERT INTO ArchiveDataOutPLICP02P03PayrollMedicalPlanDateHistory
	SELECT 	ADO.*
	FROM	DataOutPLICP02P03PayrollMedicalPlanDate DO
		INNER JOIN ArchiveDataOutPLICP02P03PayrollMedicalPlanDate ADO ON DO.Employer_Key = ADO.Employer_Key
																	AND	DO.mapJobsID = ADO.mapJobsID
	WHERE 	DO.mapEmployersID = @intEmployersID
	AND 	DO.mapJobsID = @intJobsID
	AND		ADO.mapEmployersID = @intEmployersID
	AND		ADO.mapJobsID = @intJobsID
	AND 	DO.ActionFlag = 'C'
	
	DELETE	ADO
	FROM	DataOutPLICP02P03PayrollMedicalPlanDate DO
			INNER JOIN ArchiveDataOutPLICP02P03PayrollMedicalPlanDate ADO ON DO.Employer_Key = ADO.Employer_Key
																		AND	DO.mapJobsID = ADO.mapJobsID
	WHERE 	DO.mapEmployersID = @intEmployersID
	AND 	DO.mapJobsID = @intJobsID
	AND		ADO.mapEmployersID = @intEmployersID
	AND		ADO.mapJobsID = @intJobsID
	AND 	DO.ActionFlag = 'C'
	
	INSERT INTO ArchiveDataOutPLICP02P03PayrollMedicalPlanDate
	SELECT	*
	FROM 	DataOutPLICP02P03PayrollMedicalPlanDate
	WHERE	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND		ActionFlag = 'C'
	END

/**********************************************************************************************	
--				DataOutPLICP02P03PayrollMaritalStatus
**********************************************************************************************/
UPDATE 	DO
SET 	ActionFlag = 'C'
FROM	DataOutPLICP02P03PayrollMaritalStatus DO
		INNER JOIN ArchiveDataOutPLICP02P03PayrollMaritalStatus ADO ON DO.Employer_Key = ADO.Employer_Key
																AND	DO.mapJobsID = ADO.mapJobsID
WHERE 	DO.mapEmployersID = @intEmployersID
AND 	DO.mapJobsID = @intJobsID
AND		ADO.mapEmployersID = @intEmployersID
AND		ADO.mapJobsID = @intJobsID
AND 	(
			DO.Payroll_Code <> ADO.Payroll_Code
		OR	DO.Marital_Status <> ADO.Marital_Status
		)

IF @intTestMode = 0
	BEGIN
	INSERT INTO ArchiveDataOutPLICP02P03PayrollMaritalStatusHistory
	SELECT 	ADO.*
	FROM	DataOutPLICP02P03PayrollMaritalStatus DO
			INNER JOIN ArchiveDataOutPLICP02P03PayrollMaritalStatus ADO ON DO.Employer_Key = ADO.Employer_Key
																	AND	DO.mapJobsID = ADO.mapJobsID
	WHERE 	DO.mapEmployersID = @intEmployersID
	AND 	DO.mapJobsID = @intJobsID
	AND		ADO.mapEmployersID = @intEmployersID
	AND		ADO.mapJobsID = @intJobsID
	AND 	DO.ActionFlag = 'C'
	
	DELETE	ADO
	FROM	DataOutPLICP02P03PayrollMaritalStatus DO
			INNER JOIN ArchiveDataOutPLICP02P03PayrollMaritalStatus ADO ON DO.Employer_Key = ADO.Employer_Key
																AND	DO.mapJobsID = ADO.mapJobsID
	WHERE 	DO.mapEmployersID = @intEmployersID
	AND 	DO.mapJobsID = @intJobsID
	AND		ADO.mapEmployersID = @intEmployersID
	AND		ADO.mapJobsID = @intJobsID
	AND 	DO.ActionFlag = 'C'
	
	INSERT INTO ArchiveDataOutPLICP02P03PayrollMaritalStatus
	SELECT	*
	FROM 	DataOutPLICP02P03PayrollMaritalStatus
	WHERE	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND		ActionFlag = 'C'
	END

/**********************************************************************************************	
--				DataOutPLICP02P03PayrollSpouseDOB
**********************************************************************************************/
UPDATE 	DO
SET 	ActionFlag = 'C'
FROM	DataOutPLICP02P03PayrollSpouseDOB DO
		INNER JOIN ArchiveDataOutPLICP02P03PayrollSpouseDOB ADO ON DO.Employer_Key = ADO.Employer_Key
																AND	DO.mapJobsID = ADO.mapJobsID
WHERE 	DO.mapEmployersID = @intEmployersID
AND 	DO.mapJobsID = @intJobsID
AND		ADO.mapEmployersID = @intEmployersID
AND		ADO.mapJobsID = @intJobsID
AND 	(DO.Payroll_Code <> ADO.Payroll_Code
	OR	DO.SpouseDOB <> ADO.SpouseDOB)

IF @intTestMode = 0
	BEGIN
	INSERT INTO ArchiveDataOutPLICP02P03PayrollSpouseDOBHistory
	SELECT 	ADO.*
	FROM	DataOutPLICP02P03PayrollSpouseDOB DO
			INNER JOIN ArchiveDataOutPLICP02P03PayrollSpouseDOB ADO ON DO.Employer_Key = ADO.Employer_Key
																	AND	DO.mapJobsID = ADO.mapJobsID
	WHERE 	DO.mapEmployersID = @intEmployersID
	AND 	DO.mapJobsID = @intJobsID
	AND		ADO.mapEmployersID = @intEmployersID
	AND		ADO.mapJobsID = @intJobsID
	AND 	DO.ActionFlag = 'C'
	
	DELETE	ADO
	FROM	DataOutPLICP02P03PayrollSpouseDOB DO
			INNER JOIN ArchiveDataOutPLICP02P03PayrollSpouseDOB ADO ON DO.Employer_Key = ADO.Employer_Key
																	AND	DO.mapJobsID = ADO.mapJobsID
	WHERE 	DO.mapEmployersID = @intEmployersID
	AND 	DO.mapJobsID = @intJobsID
	AND		ADO.mapEmployersID = @intEmployersID
	AND		ADO.mapJobsID = @intJobsID
	AND 	DO.ActionFlag = 'C'
	
	INSERT INTO ArchiveDataOutPLICP02P03PayrollSpouseDOB
	SELECT	*
	FROM 	DataOutPLICP02P03PayrollSpouseDOB
	WHERE	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND		ActionFlag = 'C'
	END

/**********************************************************************************************	
--				DataOutPLICP02P03PayrollSpouseName
**********************************************************************************************/
UPDATE 	DO
SET 	ActionFlag = 'C'
FROM	DataOutPLICP02P03PayrollSpouseName DO
		INNER JOIN ArchiveDataOutPLICP02P03PayrollSpouseName ADO ON DO.Employer_Key = ADO.Employer_Key
																AND	DO.mapJobsID = ADO.mapJobsID
WHERE 	DO.mapEmployersID = @intEmployersID
AND 	DO.mapJobsID = @intJobsID
AND		ADO.mapEmployersID = @intEmployersID
AND		ADO.mapJobsID = @intJobsID
AND 	(
			DO.Payroll_Code <> ADO.Payroll_Code
		OR	DO.SpouseName <> ADO.SpouseName
		)

IF @intTestMode = 0
	BEGIN
	INSERT INTO ArchiveDataOutPLICP02P03PayrollSpouseNameHistory
	SELECT 	ADO.*
	FROM	DataOutPLICP02P03PayrollSpouseName DO
			INNER JOIN ArchiveDataOutPLICP02P03PayrollSpouseName ADO ON DO.Employer_Key = ADO.Employer_Key
																	AND	DO.mapJobsID = ADO.mapJobsID
	WHERE 	DO.mapEmployersID = @intEmployersID
	AND 	DO.mapJobsID = @intJobsID
	AND		ADO.mapEmployersID = @intEmployersID
	AND		ADO.mapJobsID = @intJobsID
	AND 	DO.ActionFlag = 'C'
	
	DELETE	ADO
	FROM	DataOutPLICP02P03PayrollSpouseName DO
			INNER JOIN ArchiveDataOutPLICP02P03PayrollSpouseName ADO ON DO.Employer_Key = ADO.Employer_Key
																	AND	DO.mapJobsID = ADO.mapJobsID
	WHERE 	DO.mapEmployersID = @intEmployersID
	AND 	DO.mapJobsID = @intJobsID
	AND		ADO.mapEmployersID = @intEmployersID
	AND		ADO.mapJobsID = @intJobsID
	AND 	DO.ActionFlag = 'C'
	
	INSERT INTO ArchiveDataOutPLICP02P03PayrollSpouseName
	SELECT	*
	FROM 	DataOutPLICP02P03PayrollSpouseName
	WHERE	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND		ActionFlag = 'C'
	END

/**********************************************************************************************	
--				DataOutPLICP02P03PayrollPremiumAmount
**********************************************************************************************/
UPDATE 	DO
SET 	ActionFlag = 'C'
FROM	DataOutPLICP02P03PayrollPremiumAmount DO
		INNER JOIN ArchiveDataOutPLICP02P03PayrollPremiumAmount ADO ON DO.Employer_Key = ADO.Employer_Key
																AND DO.Genesys_Mnemonic = ADO.Genesys_Mnemonic
																AND	DO.mapJobsID = ADO.mapJobsID
WHERE 	DO.mapEmployersID = @intEmployersID
AND 	DO.mapJobsID = @intJobsID
AND		ADO.mapEmployersID = @intEmployersID
AND		ADO.mapJobsID = @intJobsID
AND 	(
			DO.Payroll_Code <> ADO.Payroll_Code
		OR	DO.Premium_Amount <> ADO.Premium_Amount
		)
	
IF @intTestMode = 0
	BEGIN
	INSERT INTO ArchiveDataOutPLICP02P03PayrollPremiumAmountHistory
	SELECT 	ADO.*
	FROM	DataOutPLICP02P03PayrollPremiumAmount DO
			INNER JOIN ArchiveDataOutPLICP02P03PayrollPremiumAmount ADO ON DO.Employer_Key = ADO.Employer_Key
																	AND DO.Genesys_Mnemonic = ADO.Genesys_Mnemonic
																	AND	DO.mapJobsID = ADO.mapJobsID
	WHERE 	DO.mapEmployersID = @intEmployersID
	AND 	DO.mapJobsID = @intJobsID
	AND		ADO.mapEmployersID = @intEmployersID
	AND		ADO.mapJobsID = @intJobsID
	AND 	DO.ActionFlag = 'C'
	
	DELETE	ADO
	FROM	DataOutPLICP02P03PayrollPremiumAmount DO
			INNER JOIN ArchiveDataOutPLICP02P03PayrollPremiumAmount ADO ON DO.Employer_Key = ADO.Employer_Key
																AND DO.Genesys_Mnemonic = ADO.Genesys_Mnemonic
																	AND	DO.mapJobsID = ADO.mapJobsID
	WHERE 	DO.mapEmployersID = @intEmployersID
	AND 	DO.mapJobsID = @intJobsID
	AND		ADO.mapEmployersID = @intEmployersID
	AND		ADO.mapJobsID = @intJobsID
	AND 	DO.ActionFlag = 'C'
	
	INSERT INTO ArchiveDataOutPLICP02P03PayrollPremiumAmount 
	SELECT	*
	FROM 	DataOutPLICP02P03PayrollPremiumAmount 
	WHERE	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND		ActionFlag = 'C'
	END

/*****************************************	
--Ident Records that have been Terminated
*****************************************/
/**********************************************************************************************	
--				DataOutPLICP02P03PayrollMedicalPlan
**********************************************************************************************/
UPDATE 	ADO
SET 	ActionFlag = 'TERMD'
FROM	DataOutPLICP02P03PayrollMedicalPlan DO
		RIGHT JOIN ArchiveDataOutPLICP02P03PayrollMedicalPlan ADO ON DO.Employer_Key = ADO.Employer_Key
																	AND	DO.mapJobsID = ADO.mapJobsID
WHERE 	ADO.mapEmployersID = @intEmployersID
AND		ADO.mapJobsID = @intJobsID
AND 	DO.Employer_Key IS NULL

INSERT INTO DataOutPLICP02P03PayrollMedicalPlan (mapEmployersID,
						mapJobsID,
						mapFileLoadLogID,
						PersonsID,
						Payroll_Code,
						Filler1,
						Employer_Key,
						Filler2,
						Record_Key,
						Record_Code,
						Coverage_level,
						Option_ID,
						ErrorFlag,
						ActionFlag)
SELECT 	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	PersonsID,
	Payroll_Code,
	Filler1,
	Employer_Key,
	Filler2,
	Record_Key,
	Record_Code,
	'0',
	'NUN',
	ErrorFlag,
	ActionFlag
FROM	ArchiveDataOutPLICP02P03PayrollMedicalPlan
WHERE 	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND 	ActionFlag = 'TERMD'

IF @intTestMode = 0
	BEGIN
	INSERT INTO ArchiveDataOutPLICP02P03PayrollMedicalPlanHistory
	SELECT 	*
	FROM	ArchiveDataOutPLICP02P03PayrollMedicalPlan
	WHERE 	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND 	ActionFlag = 'TERMD'
	
	DELETE 
	FROM	ArchiveDataOutPLICP02P03PayrollMedicalPlan
	WHERE 	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND 	ActionFlag = 'TERMD'
	END


/**********************************************************************************************	
--				DataOutPLICP02P03PayrollPremiumAmount
**********************************************************************************************/
UPDATE 	ADO
SET 	ActionFlag = 'TERMD'
FROM	DataOutPLICP02P03PayrollPremiumAmount DO
		RIGHT JOIN ArchiveDataOutPLICP02P03PayrollPremiumAmount ADO ON DO.Employer_Key = ADO.Employer_Key
																	AND DO.ProductsID = ADO.ProductsID
																	AND	DO.mapJobsID = ADO.mapJobsID
WHERE 	ADO.mapEmployersID = @intEmployersID
AND		ADO.mapJobsID = @intJobsID
AND 	DO.Employer_Key IS NULL

INSERT INTO DataOutPLICP02P03PayrollPremiumAmount (mapEmployersID,
						mapJobsID,
						mapFileLoadLogID,
						PersonsID,
						Payroll_Code,
						Filler1,
						Employer_Key,
						Filler2,
						Record_Key,
						Genesys_Mnemonic,
						Premium_Amount,
						ErrorFlag,
						ActionFlag)
SELECT 	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	PersonsID,
	Payroll_Code,
	Filler1,
	Employer_Key,
	Filler2,
	Record_Key,
	Genesys_Mnemonic,
	'00000000{',
	ErrorFlag,
	ActionFlag
FROM	ArchiveDataOutPLICP02P03PayrollPremiumAmount
WHERE 	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND 	ActionFlag = 'TERMD'

IF @intTestMode = 0
	BEGIN
	INSERT INTO ArchiveDataOutPLICP02P03PayrollPremiumAmountHistory
	SELECT 	*
	FROM	ArchiveDataOutPLICP02P03PayrollPremiumAmount
	WHERE 	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND 	ActionFlag = 'TERMD'
	
	DELETE
	FROM	ArchiveDataOutPLICP02P03PayrollPremiumAmount
	WHERE 	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND 	ActionFlag = 'TERMD'
	END

--Error records with a termd actionflag that have the same ActionFlag as an I
UPDATE	DO
SET		ErrorFlag = -2
FROM	DataOutPLICP02P03PayrollPremiumAmount DO
		INNER JOIN DataOutPLICP02P03PayrollPremiumAmount DO1 ON DO.PersonsID = DO1.PersonsID
																--AND DO.ProductsID = DO1.ProductsID
																AND	DO.mapJobsID = DO1.mapJobsID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag = 'TERMD'
AND		DO1.ActionFlag = 'I'
AND		(
			DO.ErrorFlag IS NULL 
		OR	DO.ErrorFlag = 0
		)

/*************************************************************************
UPDATE All the other items that don't have an ActionFlag
*************************************************************************/
/**********************************************************************************************	
--				DataOutPLICP02P03PayrollMedicalPlan
**********************************************************************************************/
UPDATE	DataOutPLICP02P03PayrollMedicalPlan
SET		ErrorFlag = -1
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		ActionFlag IS NULL

/**********************************************************************************************	
--				DataOutPLICP02P03PayrollMedicalPlanDate
**********************************************************************************************/
UPDATE	DataOutPLICP02P03PayrollMedicalPlanDate
SET		ErrorFlag = -1
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		ActionFlag IS NULL

/**********************************************************************************************	
--				DataOutPLICP02P03PayrollMaritalStatus
**********************************************************************************************/
UPDATE	DataOutPLICP02P03PayrollMaritalStatus
SET		ErrorFlag = -1
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		ActionFlag IS NULL

/**********************************************************************************************	
--				DataOutPLICP02P03PayrollSpouseDOB
**********************************************************************************************/
UPDATE	DataOutPLICP02P03PayrollSpouseDOB
SET		ErrorFlag = -1
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		ActionFlag IS NULL

/**********************************************************************************************	
--				DataOutPLICP02P03PayrollSpouseName
**********************************************************************************************/
UPDATE	DataOutPLICP02P03PayrollSpouseName
SET		ErrorFlag = -1
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		ActionFlag IS NULL

/**********************************************************************************************	
--				DataOutPLICP02P03PayrollPremiumAmount
**********************************************************************************************/
UPDATE	DataOutPLICP02P03PayrollPremiumAmount
SET		ErrorFlag = -1
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		ActionFlag IS NULL


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


