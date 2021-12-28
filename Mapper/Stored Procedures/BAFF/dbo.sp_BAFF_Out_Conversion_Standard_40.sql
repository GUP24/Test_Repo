create procedure stage.sp_BAFF_Out_Conversion_Standard_40
								(
								@intEmployersID 	as  int, 
								@intJobsID 			as int,
								@intFileLoadLogID 	as int
								)



AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
	DECLARE @intEmployersID 	int 
	DECLARE @intJobsID 			int
	DECLARE @intFileLoadLogID 	int

	SELECT	@intEmployersID 	= 59,
			@intJobsID 			= 218,
			@intFileLoadLogID 	= -1
*/


SET NOCOUNT ON


-- Class ID
UPDATE	H01E
SET		ClassID = CC.EmployerKey
FROM	DataOutBAFFEmployees AS H01E
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01E.mapEmployersID AS VARCHAR)
			INNER JOIN camClasses AS CC ON CC.EmployersID = CE.EmployersID
				AND H01E.ClassID = CC.eeClassID
WHERE	H01E.mapEmployersID = @intEmployersID
AND		H01E.mapJobsID = @intJobsID



-- PayCycleID
UPDATE	H01E
SET		PayCycleID = CPC.EmployerKey
FROM	DataOutBAFFEmployees AS H01E
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01E.mapEmployersID AS VARCHAR)
			INNER JOIN camPayCycle AS CPC ON CPC.EmployersID = CE.EmployersID
				AND H01E.PayCycleID = CPC.PayCycleID
WHERE	H01E.mapEmployersID = @intEmployersID
AND		H01E.mapJobsID = @intJobsID



EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'OrgField1'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'OrgField2'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'OrgField3'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'OrgField4'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'OrgField5'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'OrgField6'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'OrgField7'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'OrgField8'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'OrgField9'



-- OptionsID
-- DataOutBAFFEmployeeCoverage
UPDATE	H01EC
SET		OptionsID = CO.EmployerKey
FROM	DataOutBAFFEmployeeCoverage AS H01EC
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01EC.mapEmployersID AS VARCHAR)
			INNER JOIN camOptions AS CO ON CO.EmployersID = CE.EmployersID
				AND CO.ProductsID = CAST(H01EC.ProductsID AS INT)
				AND	CO.OptionsID = CAST(H01EC.OptionsID AS INT)
WHERE	H01EC.mapEmployersID = @intEmployersID
AND		H01EC.mapJobsID = @intJobsID

-- DataOutBAFFEmployeePendingCoverage
UPDATE	H01PC
SET		OptionsID = CO.EmployerKey
FROM	DataOutBAFFEmployeePendingCoverage AS H01PC
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01PC.mapEmployersID AS VARCHAR)
			INNER JOIN camOptions AS CO ON CO.EmployersID = CE.EmployersID
				AND CO.ProductsID = CAST(H01PC.ProductsID AS INT)
				AND	CO.OptionsID = CAST(H01PC.OptionsID AS INT)
WHERE	H01PC.mapEmployersID = @intEmployersID
AND		H01PC.mapJobsID = @intJobsID


-- DataOutBAFFDependentCoverage
UPDATE	H01DC
SET		OptionsID = CO.EmployerKey
FROM	DataOutBAFFDependentCoverage AS H01DC
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01DC.mapEmployersID AS VARCHAR)
			INNER JOIN camOptions AS CO ON CO.EmployersID = CE.EmployersID
				AND CO.ProductsID = CAST(H01DC.ProductsID AS INT)
				AND	CO.OptionsID = CAST(H01DC.OptionsID AS INT)
WHERE	H01DC.mapEmployersID = @intEmployersID
AND		H01DC.mapJobsID = @intJobsID

-- DataOutBAFFBeneficiaryCoveragePercents
UPDATE	H01BP
SET		OptionsID = CO.EmployerKey
FROM	DataOutBAFFBeneficiaryCoveragePercents AS H01BP
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01BP.mapEmployersID AS VARCHAR)
			INNER JOIN camOptions AS CO ON CO.EmployersID = CE.EmployersID
				AND CO.ProductsID = CAST(H01BP.ProductsID AS INT)
				AND	CO.OptionsID = CAST(H01BP.OptionsID AS INT)
WHERE	H01BP.mapEmployersID = @intEmployersID
AND		H01BP.mapJobsID = @intJobsID

-- ProductsID

-- DataOutBAFFEmployeeCoverage
UPDATE	H01EC
SET		ProductsID = CP.EmployerKey
FROM	DataOutBAFFEmployeeCoverage AS H01EC
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01EC.mapEmployersID AS VARCHAR)
			INNER JOIN camProducts AS CP ON CP.EmployersID = CE.EmployersID
				AND CP.ProductsID = CAST(H01EC.ProductsID AS INT)
WHERE	H01EC.mapEmployersID = @intEmployersID
AND		H01EC.mapJobsID = @intJobsID

-- DataOutBAFFEmployeePendingCoverage
UPDATE	H01PC
SET		ProductsID = CP.EmployerKey
FROM	DataOutBAFFEmployeePendingCoverage AS H01PC
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01PC.mapEmployersID AS VARCHAR)
			INNER JOIN camProducts AS CP ON CP.EmployersID = CE.EmployersID
				AND CP.ProductsID = CAST(H01PC.ProductsID AS INT)
WHERE	H01PC.mapEmployersID = @intEmployersID
AND		H01PC.mapJobsID = @intJobsID

-- DataOutBAFFDependentCoverage
UPDATE	H01DC
SET		ProductsID = CP.EmployerKey
FROM	DataOutBAFFDependentCoverage AS H01DC
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01DC.mapEmployersID AS VARCHAR)
			INNER JOIN camProducts AS CP ON CP.EmployersID = CE.EmployersID
				AND CP.ProductsID = CAST(H01DC.ProductsID AS INT)
WHERE	H01DC.mapEmployersID = @intEmployersID
AND		H01DC.mapJobsID = @intJobsID

-- DataOutBAFFBeneficiaryCoveragePercents
UPDATE	H01BP
SET		ProductsID = CP.EmployerKey
FROM	DataOutBAFFBeneficiaryCoveragePercents AS H01BP
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01BP.mapEmployersID AS VARCHAR)
			INNER JOIN camProducts AS CP ON CP.EmployersID = CE.EmployersID
				AND CP.ProductsID = CAST(H01BP.ProductsID AS INT)
WHERE	H01BP.mapEmployersID = @intEmployersID
AND		H01BP.mapJobsID = @intJobsID



update dataOutBAFFDependents set dependentstatusid='1' 
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
and 		dependentstatusid is null


--According to Spec we send Code=0 for MaritalStatus2/28/02
UPDATE	DataOutBAFFEmployees
SET		MaritalStatusID= 0
WHERE		mapEmployersID = @intEmployersID
		AND mapJobsID = @intJobsID
		AND MaritalStatusID is null


--According to Spec we send Code=0 for MaritalStatus2/28/02
UPDATE	DataOutBAFFDependents
SET		MaritalStatusID= 0
WHERE		mapEmployersID = @intEmployersID
		AND mapJobsID = @intJobsID
		AND MaritalStatusID is null


--According to Spec we send Code=0 for SalutationID 2/28/02
UPDATE	DataOutBAFFEmployees
SET		SalutationID= 0
WHERE		mapEmployersID = @intEmployersID
		AND mapJobsID = @intJobsID
		AND SalutationID is null
		
--This has been taken from PRECEPT FE needs verification 2/28/02
UPDATE	DataOutBAFFDependentCoverage
SET	PCPName1 = NULL
WHERE	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID
AND	PCPName1 = '-1'
		
		
		
		
/*************************************************************************
ORG FIELDS INFORMATION
*************************************************************************/
-- Delete the Old Org Field Data
DELETE 
FROM 	DataOutBAFFOrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID

-- Insert OrgField1 Data
INSERT	INTO DataOutBAFFOrgField(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- [RecordID],
	-- [PersonsID],
	[RecordType],
	[OrgFieldCode],
	[OgrFieldCodeDesc],
	[ErrorFlag],
	[ActionFlag])
	SELECT
		@intEmployersID,
		@intJobsID,
		@intFileLoadLogID,
		-- [RecordID],
		-- [PersonsID],
		'O1',
		COFV.EmployerKey,
		COFV.OrgFieldValue,
		Null,
		Null

	FROM	camOrgFieldsValues31 AS COFV
			INNER JOIN camEmployers AS CE ON CE.EmployersID = COFV.EmployersID
				AND Upper(LTRIM(RTRIM(CE.OrgField1Label)))=Upper(LTRIM(RTRIM(COFV.OrgFieldLabel)))
	WHERE	CE.EmployerKey = CAST(@intEmployersID AS VARCHAR)
	ORDER BY
			COFV.OrgFieldValue

-- Insert OrgField2 Data
INSERT	INTO DataOutBAFFOrgField(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- [RecordID],
	-- [PersonsID],
	[RecordType],
	[OrgFieldCode],
	[OgrFieldCodeDesc],
	[ErrorFlag],
	[ActionFlag])
	SELECT
		@intEmployersID,
		@intJobsID,
		@intFileLoadLogID,
		-- [RecordID],
		-- [PersonsID],
		'O2',
		COFV.EmployerKey,
		COFV.OrgFieldValue,
		Null,
		Null
	FROM	camOrgFieldsValues31 AS COFV
			INNER JOIN camEmployers AS CE ON CE.EmployersID = COFV.EmployersID
				AND Upper(LTRIM(RTRIM(CE.OrgField2Label)))=Upper(LTRIM(RTRIM(COFV.OrgFieldLabel)))
	WHERE	CE.EmployerKey = CAST(@intEmployersID AS VARCHAR)
	ORDER BY
			COFV.OrgFieldValue

-- Insert OrgField3 Data
INSERT	INTO DataOutBAFFOrgField(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- [RecordID],
	-- [PersonsID],
	[RecordType],
	[OrgFieldCode],
	[OgrFieldCodeDesc],
	[ErrorFlag],
	[ActionFlag])
	SELECT
		@intEmployersID,
		@intJobsID,
		@intFileLoadLogID,
		-- [RecordID],
		-- [PersonsID],
		'O3',
		COFV.EmployerKey,
		COFV.OrgFieldValue,
		Null,
		Null
	FROM	camOrgFieldsValues31 AS COFV
			INNER JOIN camEmployers AS CE ON CE.EmployersID = COFV.EmployersID
				AND Upper(LTRIM(RTRIM(CE.OrgField3Label)))=Upper(LTRIM(RTRIM(COFV.OrgFieldLabel)))
	WHERE	CE.EmployerKey = CAST(@intEmployersID AS VARCHAR)
	ORDER BY
			COFV.OrgFieldValue

-- Insert OrgField4 Data
INSERT	INTO DataOutBAFFOrgField(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- [RecordID],
	-- [PersonsID],
	[RecordType],
	[OrgFieldCode],
	[OgrFieldCodeDesc],
	[ErrorFlag],
	[ActionFlag])
	SELECT
		@intEmployersID,
		@intJobsID,
		@intFileLoadLogID,
		-- [RecordID],
		-- [PersonsID],
		'O4',
		COFV.EmployerKey,
		COFV.OrgFieldValue,
		Null,
		Null
	FROM	camOrgFieldsValues31 AS COFV
			INNER JOIN camEmployers AS CE ON CE.EmployersID = COFV.EmployersID
				AND Upper(LTRIM(RTRIM(CE.OrgField4Label)))=Upper(LTRIM(RTRIM(COFV.OrgFieldLabel)))
	WHERE	CE.EmployerKey = CAST(@intEmployersID AS VARCHAR)
	ORDER BY
			COFV.OrgFieldValue

-- Insert OrgField5 Data
INSERT	INTO DataOutBAFFOrgField(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- [RecordID],
	-- [PersonsID],
	[RecordType],
	[OrgFieldCode],
	[OgrFieldCodeDesc],
	[ErrorFlag],
	[ActionFlag])
	SELECT
		@intEmployersID,
		@intJobsID,
		@intFileLoadLogID,
		-- [RecordID],
		-- [PersonsID],
		'O5',
		COFV.EmployerKey,
		COFV.OrgFieldValue,
		Null,
		Null
	FROM	camOrgFieldsValues31 AS COFV
			INNER JOIN camEmployers AS CE ON CE.EmployersID = COFV.EmployersID
				AND Upper(LTRIM(RTRIM(CE.OrgField5Label)))=Upper(LTRIM(RTRIM(COFV.OrgFieldLabel)))
	WHERE	CE.EmployerKey = CAST(@intEmployersID AS VARCHAR)
	ORDER BY
			COFV.OrgFieldValue

-- Insert OrgField6 Data
INSERT	INTO DataOutBAFFOrgField(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- [RecordID],
	-- [PersonsID],
	[RecordType],
	[OrgFieldCode],

	[OgrFieldCodeDesc],
	[ErrorFlag],
	[ActionFlag])
	SELECT
		@intEmployersID,
		@intJobsID,
		@intFileLoadLogID,
		-- [RecordID],
		-- [PersonsID],
		'O6',
		COFV.EmployerKey,
		COFV.OrgFieldValue,
		Null,
		Null
	FROM	camOrgFieldsValues31 AS COFV
			INNER JOIN camEmployers AS CE ON CE.EmployersID = COFV.EmployersID
				AND Upper(LTRIM(RTRIM(CE.OrgField6Label)))=Upper(LTRIM(RTRIM(COFV.OrgFieldLabel)))
	WHERE	CE.EmployerKey = CAST(@intEmployersID AS VARCHAR)
	ORDER BY
			COFV.OrgFieldValue

-- Insert OrgField7 Data
INSERT	INTO DataOutBAFFOrgField(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- [RecordID],
	-- [PersonsID],
	[RecordType],

	[OrgFieldCode],
	[OgrFieldCodeDesc],
	[ErrorFlag],
	[ActionFlag])
	SELECT
		@intEmployersID,
		@intJobsID,
		@intFileLoadLogID,
		-- [RecordID],
		-- [PersonsID],
		'O7',
		COFV.EmployerKey,
		COFV.OrgFieldValue,
		Null,
		Null
	FROM	camOrgFieldsValues31 AS COFV
			INNER JOIN camEmployers AS CE ON CE.EmployersID = COFV.EmployersID
				AND Upper(LTRIM(RTRIM(CE.OrgField7Label)))=Upper(LTRIM(RTRIM(COFV.OrgFieldLabel)))
	WHERE	CE.EmployerKey = CAST(@intEmployersID AS VARCHAR)
	ORDER BY
			COFV.OrgFieldValue

-- Insert OrgField8 Data
INSERT	INTO DataOutBAFFOrgField(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- [RecordID],
	-- [PersonsID],
	[RecordType],
	[OrgFieldCode],
	[OgrFieldCodeDesc],
	[ErrorFlag],
	[ActionFlag])
	SELECT
		@intEmployersID,
		@intJobsID,
		@intFileLoadLogID,
		-- [RecordID],
		-- [PersonsID],
		'O8',
		COFV.EmployerKey,
		COFV.OrgFieldValue,
		Null,
		Null
	FROM	camOrgFieldsValues31 AS COFV
			INNER JOIN camEmployers AS CE ON CE.EmployersID = COFV.EmployersID
				AND Upper(LTRIM(RTRIM(CE.OrgField8Label)))=Upper(LTRIM(RTRIM(COFV.OrgFieldLabel)))
	WHERE	CE.EmployerKey = CAST(@intEmployersID AS VARCHAR)
	ORDER BY
			COFV.OrgFieldValue

-- Insert OrgField9 Data
INSERT	INTO DataOutBAFFOrgField(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- [RecordID],
	-- [PersonsID],
	[RecordType],
	[OrgFieldCode],
	[OgrFieldCodeDesc],
	[ErrorFlag],
	[ActionFlag])
	SELECT
		@intEmployersID,
		@intJobsID,
		@intFileLoadLogID,
		-- [RecordID],
		-- [PersonsID],
		'O9',
		COFV.EmployerKey,
		COFV.OrgFieldValue,
		Null,
		Null
	FROM	camOrgFieldsValues31 AS COFV
			INNER JOIN camEmployers AS CE ON CE.EmployersID = COFV.EmployersID
				AND Upper(LTRIM(RTRIM(CE.OrgField9Label)))=Upper(LTRIM(RTRIM(COFV.OrgFieldLabel)))
	WHERE	CE.EmployerKey = CAST(@intEmployersID AS VARCHAR)
	ORDER BY
			COFV.OrgFieldValue






/*************************************************************************
BUSINESS RULES
*************************************************************************/
--Update Dates to the Correct format
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'DateOfBirth', 		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'HireDate', 			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'AdjustedHireDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'TerminationDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'RetirementDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'LOADate',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'DeathDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'ClassDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'OrgDate1',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'OrgDate2',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'OrgDate3',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'OrgDate4',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'OrgDate5',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'AddressChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'LOAReturnDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'MedicareABeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'MedicareAEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'MedicareBBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'MedicareBEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'LocationChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'LTDDate',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'LTDReturnDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployees', 'DataChangeDate',		1000


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeCoverage', 'CoverageBeginDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeCoverage', 'CoverageChangeDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeCoverage', 'CoverageEndDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeCoverage', 'COBRABeginDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeCoverage', 'COBRAEndDate',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeCoverage', 'COBRAPaidThruDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeCoverage', 'EventDate',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeCoverage', 'DataChangeDate',			1000
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeCoverage', 'ProductStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeCoverage', 'CarrierStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeCoverage', 'CarrierTerminationDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeCoverage', 'ProdOptCovTerminationDate',101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeCoverage', 'CoverageCostChangeDate',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeePendingCoverage', 'CoverageBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeePendingCoverage', 'CoverageChangeDate',101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeePendingCoverage', 'CoverageEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeePendingCoverage', 'COBRABeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeePendingCoverage', 'COBRAEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeePendingCoverage', 'COBRAPaidThruDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeePendingCoverage', 'EventDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeePendingCoverage', 'DataChangeDate',	1000
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeePendingCoverage', 'ProductStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeePendingCoverage', 'CarrierStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeePendingCoverage', 'CarrierTerminationDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeePendingCoverage', 'ProdOptCovTerminationDate',101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeePendingCoverage', 'CoverageCostChangeDate',	101


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'CoverageBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'CoverageChangeDate',101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'CoverageEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'COBRABeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'COBRAEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'COBRAPaidThruDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'EventDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'DataChangeDate',	1000
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'ProductStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'CarrierStartDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'CarrierTerminationDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'ProdOptCovTerminationDate',101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'CoverageCostChangeDate',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependents', 'DateOfBirth', 		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependents', 'MedicareABeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependents', 'MedicareAEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependents', 'MedicareBBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependents', 'MedicareBEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependents', 'DataChangeDate',		1000

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentCoverage', 'CoverageBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentCoverage', 'CoverageChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentCoverage', 'CoverageEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentCoverage', 'COBRABeginDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentCoverage', 'COBRAEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentCoverage', 'COBRAPaidThruDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentCoverage', 'EventDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentCoverage', 'DataChangeDate',		1000

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentTerminationCoverage', 'CoverageBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentTerminationCoverage', 'CoverageChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentTerminationCoverage', 'CoverageEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentTerminationCoverage', 'COBRABeginDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentTerminationCoverage', 'COBRAEndDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentTerminationCoverage', 'COBRAPaidThruDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentTerminationCoverage', 'EventDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentTerminationCoverage', 'DataChangeDate',		1000

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFBeneficiaryCoveragePercents', 'DataChangeDate',	1000

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFOrgField', 'DataChangeDate',	1000


/********************************************************************
Call the proc to do the Standard Converion from the Conversion Table
*********************************************************************/
exec sp_Conversion_Standard_DataOutBAFF_Tables	@intEmployersID, @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP name
	SELECT	@varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the Converions for BAFF 4.0'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN



go
dba.stagetodbo
go
