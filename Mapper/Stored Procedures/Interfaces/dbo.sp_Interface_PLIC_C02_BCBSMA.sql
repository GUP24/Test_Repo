CREATE PROCEDURE stage.sp_Interface_PLIC_C02_BCBSMA(	@intEmployersID as int,
															@intJobsID as int)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for sp_Interface_PLIC_C02_BCBSMA

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui	12/11/2001

History:	Hung Bui	12/11/2001	Created
			Hung Bui	12/17/2001	Modified
									Added code to remove dependents that has IsBeneficiary = 1
			Hung Bui	02/15/2001	Remove Medical Option 9 per Sharon Sneed		
*******************************************************************/

DECLARE	@intError					int
DECLARE	@varMessage					varchar(255)
DECLARE	@varSPName					varchar(50)
	
DECLARE @intErrorCode 				int 
DECLARE @intLogLoadID				int

DECLARE @dteForSP					smalldatetime
	
DECLARE @dteBeginDate				smalldatetime
DECLARE	@dteEndDate					smalldatetime
DECLARE @intCountEmployees			int
DECLARE @intCountEmployeeCoverage	int
DECLARE @intCountDependents			int
DECLARE @intCountDependentCoverage	int
DECLARE @intCountBenCovgPct			int
DECLARE @intCountOrgField1			int
DECLARE @intCountOrgField2			int
DECLARE @intCountOrgField3			int
DECLARE @intCountOrgField4			int
DECLARE @intCountOrgField5			int
DECLARE @intCountOrgField6			int
DECLARE @intCountOrgField7			int
DECLARE @intCountOrgField8			int
DECLARE @intCountOrgField9			int

DECLARE @varLSServerName			varchar(255)
DECLARE @varLSDatabaseName			varchar(255)
DECLARE @intLSCurrentDatabase		int
DECLARE @intLSServerAddressesID		int
DECLARE @varLSPrefix				varchar(255)

DECLARE @varSQL						varchar(8000)
DECLARE @varFileName				varchar(255)

DECLARE @intPersonsID				int

DECLARE @intTestMode				int
DECLARE @intCampusEmployersID		int
DECLARE @intNextYearMode			int
DECLARE	@intTrackChanges			int
/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID = 49
	SET @intJobsID = 207
*/

SET NOCOUNT ON


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	Do not update Campus in Test Mode
	DO Not Update Changes Only Images
*************************************************************************/
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT

IF @@ERROR != 0 
	BEGIN
	SET		@intError = 2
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
	SET		@intError = 3
	GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
	SET		@intError = 4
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
	SET		@intError = 5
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
	SET		@intError = 6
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

--Move the Data from Campus to ...40 Tables
exec sp_get_Mapper40_Tables			@intEmployersID,
									@intJobsID
									
IF @@ERROR != 0 
	BEGIN
	SET		@intError = 7
	GOTO 	ERRORHANDLER
	END

/*************************************************************************
Delete data that are not 
	active					eePersonStatusID = 14
	retirees				eePersonStatusID = 3
	direct pay employees
	medical options codes of 6, 20
	Orgfield4ID values of 6, 20
*************************************************************************/

-- Delete data from BeneficiaryCoveragePercents
/*
DELETE
FROM	BeneficiaryCoveragePercentsCampus
WHERE	mapEmployersID = @intEmployersID
AND		DependentsID NOT IN
(
SELECT	D.DependentsID
FROM	DependentsCampus AS D
			INNER JOIN PersonsCampus AS P ON P.mapEmployersID = D.mapEmployersID
				AND P.PersonsID = D.PersonsID
			INNER JOIN PersonCoverageCampus AS PC ON PC.mapEmployersID = P.mapEmployersID
				AND PC.PersonsID = P.PersonsID
			INNER JOIN camEmployers AS E ON E.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
			INNER JOIN camClasses AS C ON C.EmployersID = E.EmployersID
				AND C.eeClassID = P.eeClassID
			INNER JOIN camProducts AS CP ON CP.EmployersID = PC.EmployersID
				AND CP.ProductsID = PC.ProductsID
			INNER JOIN camOptions AS CO ON CO.EmployersID = PC.EmployersID
				AND CO.ProductsID = PC.ProductsID
				AND CO.OptionsID = PC.OptionsID
			INNER JOIN camOrgFieldsValues31 AS COFV ON COFV.EmployersID = E.EmployersID
				AND COFV.OrgFieldID = P.OrgField4ID
WHERE	D.mapEmployersID = @intEmployersID
AND		((P.eePersonStatusID = 14) OR 
			(P.eePersonStatusID = 3) OR 			
			(C.EmployerKey IN ('5', '6', '12', '13', '14', '15', '16', '19', '20')))
AND		CP.EmployerKey = '1'
AND		((CO.EmployerKey IN ('6', '20')) OR
		(COFV.EmployerKey IN ('6', '20')))
)

-- Delete data from DependentCoverageCampus
DELETE
FROM	DependentCoverageCampus
WHERE	mapEmployersID = @intEmployersID
AND		DependentsID NOT IN
(
SELECT	D.DependentsID
FROM	DependentsCampus AS D
			INNER JOIN PersonsCampus AS P ON P.mapEmployersID = D.mapEmployersID
				AND P.PersonsID = D.PersonsID
			INNER JOIN PersonCoverageCampus AS PC ON  PC.mapEmployersID = P.mapEmployersID
				AND PC.PersonsID = P.PersonsID
			INNER JOIN camEmployers AS E ON E.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
			INNER JOIN camClasses AS C ON C.EmployersID = E.EmployersID
				AND C.eeClassID = P.eeClassID
			INNER JOIN camProducts AS CP ON CP.EmployersID = PC.EmployersID
				AND CP.ProductsID = PC.ProductsID
			INNER JOIN camOptions AS CO ON CO.EmployersID = PC.EmployersID
				AND CO.ProductsID = PC.ProductsID
				AND CO.OptionsID = PC.OptionsID
			INNER JOIN camOrgFieldsValues31 AS COFV ON COFV.EmployersID = E.EmployersID
				AND COFV.OrgFieldID = P.OrgField4ID
WHERE	D.mapEmployersID = @intEmployersID
AND		((P.eePersonStatusID = 14) OR 
			(P.eePersonStatusID = 3) OR 			
			(C.EmployerKey IN ('5', '6', '12', '13', '14', '15', '16', '19', '20')))
AND		CP.EmployerKey = '1'
AND		((CO.EmployerKey IN ('6', '20')) OR
		(COFV.EmployerKey IN ('6', '20')))
)

-- Delete data from DependentsCampus
DELETE
FROM	DependentsCampus
WHERE	mapEmployersID = @intEmployersID
AND		DependentsID NOT IN
(
SELECT	D.DependentsID
FROM	DependentsCampus AS D
			INNER JOIN PersonsCampus AS P ON P.mapEmployersID = D.mapEmployersID
				AND P.PersonsID = D.PersonsID
			INNER JOIN PersonCoverageCampus AS PC ON  PC.mapEmployersID = P.mapEmployersID
				AND PC.PersonsID = P.PersonsID
			INNER JOIN camEmployers AS E ON E.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
			INNER JOIN camClasses AS C ON C.EmployersID = E.EmployersID
				AND C.eeClassID = P.eeClassID
			INNER JOIN camProducts AS CP ON CP.EmployersID = PC.EmployersID
				AND CP.ProductsID = PC.ProductsID
			INNER JOIN camOptions AS CO ON CO.EmployersID = PC.EmployersID
				AND CO.ProductsID = PC.ProductsID
				AND CO.OptionsID = PC.OptionsID
			INNER JOIN camOrgFieldsValues31 AS COFV ON COFV.EmployersID = E.EmployersID
				AND COFV.OrgFieldID = P.OrgField4ID
WHERE	D.mapEmployersID = @intEmployersID
AND		((P.eePersonStatusID = 14) OR 
			(P.eePersonStatusID = 3) OR 			
			(C.EmployerKey IN ('5', '6', '12', '13', '14', '15', '16', '19', '20')))
AND		CP.EmployerKey = '1'
AND		((CO.EmployerKey IN ('6', '20')) OR
		(COFV.EmployerKey IN ('6', '20')))
)

-- Delete data from DependentsCampus
DELETE
FROM	DependentsCampus
WHERE	mapEmployersID = @intEmployersID
AND		IsBeneficiary = 1

-- Delete data from PersonCoverageCampus
DELETE
FROM	PersonCoverageCampus
WHERE	mapEmployersID = @intEmployersID
AND		PersonsID NOT IN
(
SELECT	P.PersonsID
FROM	PersonsCampus AS P
			INNER JOIN PersonCoverageCampus AS PC ON PC.mapEmployersID = P.mapEmployersID
				AND PC.PersonsID = P.PersonsID
			INNER JOIN camEmployers AS E ON E.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
			INNER JOIN camClasses AS C ON C.EmployersID = E.EmployersID
				AND C.eeClassID = P.eeClassID
			INNER JOIN camProducts AS CP ON CP.EmployersID = PC.EmployersID
				AND CP.ProductsID = PC.ProductsID
			INNER JOIN camOptions AS CO ON CO.EmployersID = PC.EmployersID
				AND CO.ProductsID = PC.ProductsID
				AND CO.OptionsID = PC.OptionsID
			INNER JOIN camOrgFieldsValues31 AS COFV ON COFV.EmployersID = E.EmployersID
				AND COFV.OrgFieldID = P.OrgField4ID
WHERE	P.mapEmployersID = @intEmployersID
AND		((P.eePersonStatusID = 14) OR 
			(P.eePersonStatusID = 3) OR 			
			(C.EmployerKey IN ('5', '6', '12', '13', '14', '15', '16', '19', '20')))
AND		CP.EmployerKey = '1'
AND		((CO.EmployerKey IN ('6', '20')) OR
		(COFV.EmployerKey IN ('6', '20')))
)

-- Delete data from PersonsCampus
DELETE
FROM	PersonsCampus
WHERE	mapEmployersID = @intEmployersID
AND		PersonsID NOT IN
(
SELECT	P.PersonsID
FROM	PersonsCampus AS P
			INNER JOIN PersonCoverageCampus AS PC ON PC.mapEmployersID = P.mapEmployersID
				AND PC.PersonsID = P.PersonsID
			INNER JOIN camEmployers AS E ON E.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
			INNER JOIN camClasses AS C ON C.EmployersID = E.EmployersID
				AND C.eeClassID = P.eeClassID
			INNER JOIN camProducts AS CP ON CP.EmployersID = PC.EmployersID
				AND CP.ProductsID = PC.ProductsID
			INNER JOIN camOptions AS CO ON CO.EmployersID = PC.EmployersID
				AND CO.ProductsID = PC.ProductsID
				AND CO.OptionsID = PC.OptionsID
			INNER JOIN camOrgFieldsValues31 AS COFV ON COFV.EmployersID = E.EmployersID
				AND COFV.OrgFieldID = P.OrgField4ID
WHERE	P.mapEmployersID = @intEmployersID
AND		((P.eePersonStatusID = 14) OR 
			(P.eePersonStatusID = 3) OR 			
			(C.EmployerKey IN ('5', '6', '12', '13', '14', '15', '16', '19', '20')))
AND		CP.EmployerKey = '1'
AND		((CO.EmployerKey IN ('6', '20')) OR
		(COFV.EmployerKey IN ('6', '20')))
)
*/

/*************************************************************************
**************************************************************************
**************************************************************************
*************************************************************************/

/*************************************************************************
CAMPUS V2 Tables
Get the Information into the Person, PersonCoverage...Tables 
Move the information to tables that we have the interface built for
*************************************************************************/
exec sp_dt_Out_MapperCampusToMapper 	@intEmployersID, @intJobsID, 1, 1, 1, 1, 1


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_BAFF11_PLIC_C02_BCBSMA_Interface	@intEmployersID, @intJobsID


/*************************************************************************
CONVERSION
*************************************************************************/
-- exec sp_Conversion	@intEmployersID, @intJobsID, '$TableNameSubscriber'
-- exec sp_Conversion 	@intEmployersID, @intJobsID, '$TableNameDependent'

-- Location Name
UPDATE	H01E
SET		LocationName = CEL.EmployerKey
FROM	DataOutBAFF11Employees AS H01E
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01E.mapEmployersID AS VARCHAR)
			INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersID = CE.EmployersID
				AND CEL.EmployersLocationID = H01E.LocationName
WHERE	H01E.mapEmployersID = @intEmployersID
AND		H01E.mapJobsID = @intJobsID

-- Class ID
UPDATE	H01E
SET		ClassID = CC.EmployerKey
FROM	DataOutBAFF11Employees AS H01E
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01E.mapEmployersID AS VARCHAR)
			INNER JOIN camClasses AS CC ON CC.EmployersID = CE.EmployersID
				AND H01E.ClassID = CC.eeClassID
WHERE	H01E.mapEmployersID = @intEmployersID
AND		H01E.mapJobsID = @intJobsID

-- PayCycleID
UPDATE	H01E
SET		PayCycleID = CPC.EmployerKey
FROM	DataOutBAFF11Employees AS H01E
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01E.mapEmployersID AS VARCHAR)
			INNER JOIN camPayCycle AS CPC ON CPC.EmployersID = CE.EmployersID
				AND H01E.PayCycleID = CPC.PayCycleID
WHERE	H01E.mapEmployersID = @intEmployersID
AND		H01E.mapJobsID = @intJobsID

-- Gender
-- DataOutBAFF11Employees
UPDATE	H01E
SET		Gender =
			CASE UPPER(Gender)
				WHEN 'M' THEN '1'
				WHEN 'F' THEN '2'
				ELSE Gender
			END
FROM	DataOutBAFF11Employees AS H01E
WHERE	H01E.mapEmployersID = @intEmployersID
AND		H01E.mapJobsID = @intJobsID

-- Gender
-- DataOutBAFF11Dependents
UPDATE	H01D
SET		Gender =
			CASE UPPER(Gender)
				WHEN 'M' THEN '1'
				WHEN 'F' THEN '2'
				ELSE Gender
			END
FROM	DataOutBAFF11Dependents AS H01D
WHERE	H01D.mapEmployersID = @intEmployersID
AND		H01D.mapJobsID = @intJobsID

-- OrgFieldsValues
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgField1'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgField2'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgField3'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgField4'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgField5'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgField6'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgField7'

-- OptionsID
-- DataOutBAFF11EmployeeCoverage
UPDATE	H01EC
SET		OptionsID = CO.EmployerKey
FROM	DataOutBAFF11EmployeeCoverage AS H01EC
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01EC.mapEmployersID AS VARCHAR)
			INNER JOIN camOptions AS CO ON CO.EmployersID = CE.EmployersID
				AND CO.ProductsID = CAST(H01EC.ProductsID AS INT)
				AND	CO.OptionsID = CAST(H01EC.OptionsID AS INT)
WHERE	H01EC.mapEmployersID = @intEmployersID
AND		H01EC.mapJobsID = @intJobsID

-- DataOutBAFF11DependentCoverage
UPDATE	H01DC
SET		OptionsID = CO.EmployerKey
FROM	DataOutBAFF11DependentCoverage AS H01DC
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01DC.mapEmployersID AS VARCHAR)
			INNER JOIN camOptions AS CO ON CO.EmployersID = CE.EmployersID
				AND CO.ProductsID = CAST(H01DC.ProductsID AS INT)
				AND	CO.OptionsID = CAST(H01DC.OptionsID AS INT)
WHERE	H01DC.mapEmployersID = @intEmployersID
AND		H01DC.mapJobsID = @intJobsID

-- DataOutBAFF11BeneficiaryCoveragePercents
UPDATE	H01BP
SET		OptionsID = CO.EmployerKey
FROM	DataOutBAFF11BeneficiaryCoveragePercents AS H01BP
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01BP.mapEmployersID AS VARCHAR)
			INNER JOIN camOptions AS CO ON CO.EmployersID = CE.EmployersID
				AND CO.ProductsID = CAST(H01BP.ProductsID AS INT)
				AND	CO.OptionsID = CAST(H01BP.OptionsID AS INT)
WHERE	H01BP.mapEmployersID = @intEmployersID
AND		H01BP.mapJobsID = @intJobsID

-- ProductsID
-- DataOutBAFF11EmployeeCoverage
UPDATE	H01EC
SET		ProductsID = CP.EmployerKey
FROM	DataOutBAFF11EmployeeCoverage AS H01EC
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01EC.mapEmployersID AS VARCHAR)
			INNER JOIN camProducts AS CP ON CP.EmployersID = CE.EmployersID
				AND CP.ProductsID = CAST(H01EC.ProductsID AS INT)
WHERE	H01EC.mapEmployersID = @intEmployersID
AND		H01EC.mapJobsID = @intJobsID

-- DataOutBAFF11DependentCoverage
UPDATE	H01DC
SET		ProductsID = CP.EmployerKey
FROM	DataOutBAFF11DependentCoverage AS H01DC
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01DC.mapEmployersID AS VARCHAR)
			INNER JOIN camProducts AS CP ON CP.EmployersID = CE.EmployersID
				AND CP.ProductsID = CAST(H01DC.ProductsID AS INT)
WHERE	H01DC.mapEmployersID = @intEmployersID
AND		H01DC.mapJobsID = @intJobsID

-- DataOutBAFF11BeneficiaryCoveragePercents
UPDATE	H01BP
SET		ProductsID = CP.EmployerKey
FROM	DataOutBAFF11BeneficiaryCoveragePercents AS H01BP
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01BP.mapEmployersID AS VARCHAR)
			INNER JOIN camProducts AS CP ON CP.EmployersID = CE.EmployersID
				AND CP.ProductsID = CAST(H01BP.ProductsID AS INT)
WHERE	H01BP.mapEmployersID = @intEmployersID
AND		H01BP.mapJobsID = @intJobsID


EXEC sp_Conversion_Reverse	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeCoverage'


/*************************************************************************
BUSINESS RULES
*************************************************************************/
-- exec sp_br_AppendVarCharToField	@intEmployersID, @intJobsID, '$TableNameSubscriber','PartSSN',' '

-- Add Parens to Phone Number
/*
UPDATE $TableNameSubscriber
SET Phone = '(' + SUBSTRING(Phone,1,3) + ')' + SUBSTRING(Phone,5,8)
WHERE Phone is NOT NULL and Phone NOT Like '%(%)%'
*/


/*************************************************************************
EDIT CHECKS
*************************************************************************/
/*
--Identify the people whose CoverageBeginDate > CoverageEndDate

-- Flag people that were termd more than 3 months ago
Update 	$TableNameSubscriber
SET 	ErrorFlag = -1
WHERE 	CAST(QEDate as datetime) < DATEADD(m,-3,GetDate())


-- Check Dependents with NO SSN
Update 	$TableNameSubscriber
SET 	ErrorFlag = 1
WHERE 	RecordSource = 'D' AND SSN IS NULL AND mapJobsID = @intJobsID

INSERT 	INTO mapErrors
Select 	mapJobsID, 50000, RecordID, 'SSN', '$TableNameSubscriber', NULL, 'E', 0,1
FROM 	$TableNameSubscriber
WHERE 	RecordSource = 'D' AND SSN IS NULL AND mapJobsID = @intJobsID
*/


/*************************************************************************
ORG FIELDS INFORMATION
*************************************************************************/
-- Delete the Old Org Field Data
DELETE 
FROM 	DataOutBAFF11OrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID

-- Insert OrgField1 Data
INSERT	INTO DataOutBAFF11OrgField(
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
		@intLogLoadID,
		-- [RecordID],
		-- [PersonsID],
		'O1',
		COFV.EmployerKey,
		COFV.OrgFieldValue,
		Null,
		Null
	FROM	camOrgFieldsValues31 AS COFV
			INNER JOIN camEmployers AS CE ON CE.EmployersID = COFV.EmployersID
				AND UPPER(CE.OrgField1Label) = UPPER(COFV.OrgFieldLabel)
	WHERE	CE.EmployerKey = CAST(@intEmployersID AS VARCHAR)
	ORDER BY
			COFV.OrgFieldValue

-- Insert OrgField2 Data
INSERT	INTO DataOutBAFF11OrgField(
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
		@intLogLoadID,
		-- [RecordID],
		-- [PersonsID],
		'O2',
		COFV.EmployerKey,
		COFV.OrgFieldValue,
		Null,
		Null
	FROM	camOrgFieldsValues31 AS COFV
			INNER JOIN camEmployers AS CE ON CE.EmployersID = COFV.EmployersID
				AND UPPER(CE.OrgField2Label) = UPPER(COFV.OrgFieldLabel)
	WHERE	CE.EmployerKey = CAST(@intEmployersID AS VARCHAR)
	ORDER BY
			COFV.OrgFieldValue

-- Insert OrgField3 Data
INSERT	INTO DataOutBAFF11OrgField(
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
		@intLogLoadID,
		-- [RecordID],
		-- [PersonsID],
		'O3',
		COFV.EmployerKey,
		COFV.OrgFieldValue,
		Null,
		Null
	FROM	camOrgFieldsValues31 AS COFV
			INNER JOIN camEmployers AS CE ON CE.EmployersID = COFV.EmployersID
				AND UPPER(CE.OrgField3Label) = UPPER(COFV.OrgFieldLabel)
	WHERE	CE.EmployerKey = CAST(@intEmployersID AS VARCHAR)
	ORDER BY
			COFV.OrgFieldValue

-- Insert OrgField4 Data
INSERT	INTO DataOutBAFF11OrgField(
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
		@intLogLoadID,
		-- [RecordID],
		-- [PersonsID],
		'O4',
		COFV.EmployerKey,
		COFV.OrgFieldValue,
		Null,
		Null
	FROM	camOrgFieldsValues31 AS COFV
			INNER JOIN camEmployers AS CE ON CE.EmployersID = COFV.EmployersID
				AND UPPER(CE.OrgField4Label) = UPPER(COFV.OrgFieldLabel)
	WHERE	CE.EmployerKey = CAST(@intEmployersID AS VARCHAR)
	ORDER BY
			COFV.OrgFieldValue

-- Insert OrgField5 Data
INSERT	INTO DataOutBAFF11OrgField(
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
		@intLogLoadID,
		-- [RecordID],
		-- [PersonsID],
		'O5',
		COFV.EmployerKey,
		COFV.OrgFieldValue,
		Null,
		Null
	FROM	camOrgFieldsValues31 AS COFV
			INNER JOIN camEmployers AS CE ON CE.EmployersID = COFV.EmployersID
				AND UPPER(CE.OrgField5Label) = UPPER(COFV.OrgFieldLabel)
	WHERE	CE.EmployerKey = CAST(@intEmployersID AS VARCHAR)
	ORDER BY
			COFV.OrgFieldValue

-- Insert OrgField6 Data
INSERT	INTO DataOutBAFF11OrgField(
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
		@intLogLoadID,
		-- [RecordID],
		-- [PersonsID],
		'O6',
		COFV.EmployerKey,
		COFV.OrgFieldValue,
		Null,
		Null
	FROM	camOrgFieldsValues31 AS COFV
			INNER JOIN camEmployers AS CE ON CE.EmployersID = COFV.EmployersID
				AND UPPER(CE.OrgField6Label) = UPPER(COFV.OrgFieldLabel)
	WHERE	CE.EmployerKey = CAST(@intEmployersID AS VARCHAR)
	ORDER BY
			COFV.OrgFieldValue

-- Insert OrgField7 Data
INSERT	INTO DataOutBAFF11OrgField(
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
		@intLogLoadID,
		-- [RecordID],
		-- [PersonsID],
		'O7',
		COFV.EmployerKey,
		COFV.OrgFieldValue,
		Null,
		Null
	FROM	camOrgFieldsValues31 AS COFV
			INNER JOIN camEmployers AS CE ON CE.EmployersID = COFV.EmployersID
				AND UPPER(CE.OrgField7Label) = UPPER(COFV.OrgFieldLabel)
	WHERE	CE.EmployerKey = CAST(@intEmployersID AS VARCHAR)
	ORDER BY
			COFV.OrgFieldValue

-- Insert OrgField8 Data
INSERT	INTO DataOutBAFF11OrgField(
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
		@intLogLoadID,
		-- [RecordID],
		-- [PersonsID],
		'O8',
		COFV.EmployerKey,
		COFV.OrgFieldValue,
		Null,
		Null
	FROM	camOrgFieldsValues31 AS COFV
			INNER JOIN camEmployers AS CE ON CE.EmployersID = COFV.EmployersID
				AND UPPER(CE.OrgField8Label) = UPPER(COFV.OrgFieldLabel)
	WHERE	CE.EmployerKey = CAST(@intEmployersID AS VARCHAR)
	ORDER BY
			COFV.OrgFieldValue

-- Insert OrgField9 Data
INSERT	INTO DataOutBAFF11OrgField(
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
		@intLogLoadID,
		-- [RecordID],
		-- [PersonsID],
		'O9',
		COFV.EmployerKey,
		COFV.OrgFieldValue,
		Null,
		Null
	FROM	camOrgFieldsValues31 AS COFV
			INNER JOIN camEmployers AS CE ON CE.EmployersID = COFV.EmployersID
				AND UPPER(CE.OrgField9Label) = UPPER(COFV.OrgFieldLabel)
	WHERE	CE.EmployerKey = CAST(@intEmployersID AS VARCHAR)
	ORDER BY
			COFV.OrgFieldValue


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/
--Delete the Old Header
DELETE 
FROM 	DataOutBAFF11Header
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
	
--Get the Date Of the Last Success
SELECT 	@dteBeginDate = ISNULL(MAX(CompletedDateTime), GetDate())	
FROM 	mapFileLoadLog
WHERE 	mapJobsID = @intJobsID 
AND 	LoadSuccess = 1

--Insert the New Header
INSERT INTO DataOutBAFF11Header(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- [RecordID],
	[PersonsID],
	[RecordType],
	[SenderID],
	[ReceiverID],
	[ControlID],
	[FileCreationDateTime],
	[DataAsOfDate],
	[VersionNumber],
	[ErrorFlag],
	[ActionFlag])
	VALUES(@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		Null,
		'HD',
		'62-1848256',
		'06-0493340',
		'15',
		convert(varchar, @dteBeginDate, 101) + 
		right('0' + cast(datepart(hh, @dteBeginDate) as varchar), 2) + 
		':' +
		right('0' + cast(datepart(mi, @dteBeginDate) as varchar), 2) + 
		':' +
		right('0' + cast(datepart(ss, @dteBeginDate) as varchar), 2),
		convert(varchar, getdate(), 101) + 
		right('0' + cast(datepart(hh, getdate()) as varchar), 2) + 
		':' +
		right('0' + cast(datepart(mi, getdate()) as varchar), 2) + 
		':' +
		right('0' + cast(datepart(ss, getdate()) as varchar), 2),
		'BAFF_1_1',
		Null,
		Null)


/**********************************************************************************
Track Changes
*************************************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_BAFF_Coverage_Options	@intEmployersID,
											@intJobsID,
											@intTestMode,
											@intLogLoadID
ELSE
	BEGIN
	
	DELETE
	FROM	DataOutBAFF11EmployeeTerminationCoverage
	WHERE	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	
	DELETE
	FROM	DataOutBAFF11DependentTerminationCoverage
	WHERE	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	
	END

/**********************************************************************************
Delete data that are not 
	active					eePersonStatusID = 14
	retirees				eePersonStatusID = 3
	direct pay employees
	medical options codes of 6, 20
	Orgfield4ID values of 6, 20
*************************************************************************/

DELETE	
FROM	DataOutBAFF11BeneficiaryCoveragePercents
WHERE	mapJobsID = @intJobsID
AND		DependentsID NOT IN
	(
	SELECT	D.DependentsID
	FROM	DataOutBAFF11Dependents D
			INNER JOIN DataOutBAFF11DependentCoverage AS DC ON D.mapJobsID = DC.mapJobsID
													AND D.DependentsID = DC.DependentsID
			INNER JOIN DataOutBAFF11Employees AS P ON P.mapJobsID = D.mapJobsID
													AND P.PersonsID = D.PersonsID
			INNER JOIN DataOutBAFF11EmployeeCoverage AS PC ON PC.mapJobsID = P.mapJobsID
													AND PC.PersonsID = P.PersonsID
	WHERE	D.mapEmployersID = @intEmployersID
	AND		D.mapJobsID = @intJobsID
	AND		(
				(
				P.PersonStatusID IN ('14','3') 
				OR	P.ClassID IN ('5', '6', '12', '13', '14', '15', '16', '19', '20')
				)
			)
	AND		
			(
				(
				PC.ProductsID = '1'
				AND	PC.OptionsID IN ('6','20')
				)
			OR
				(
				P.OrgField4 IN ('6','20')
				)
			)
		
	)

-- Delete data from DependentCoverageCampus
DELETE	
FROM	DataOutBAFF11DependentCoverage 
WHERE	mapJobsID = @intJobsID
AND		DependentsID NOT IN 
	(
	SELECT	D.DependentsID
	
	FROM	DataOutBAFF11Dependents AS D
				INNER JOIN DataOutBAFF11Employees AS P ON P.mapJobsID = D.mapJobsID
													AND P.PersonsID = D.PersonsID
				INNER JOIN DataOutBAFF11EmployeeCoverage AS PC ON PC.mapEmployersID = P.mapEmployersID
													AND PC.PersonsID = P.PersonsID
	WHERE	D.mapEmployersID = @intEmployersID
	AND		D.mapJobsID = @intJobsID
	AND		(
				(
				P.PersonStatusID IN ('14','3') 
				OR	P.ClassID IN ('5', '6', '12', '13', '14', '15', '16', '19', '20')
				)
			)
	AND		
			(
				(
				PC.ProductsID = '1'
				AND	PC.OptionsID IN ('6','20')
				)
			OR
				(
				P.OrgField4 IN ('6','20')
				)
			)
	)

-- Delete data from DependentsCampus
--DELETE	
UPDATE	DataOutBAFF11Dependents
SET		ErrorFlag = -99
--FROM	DataOutBAFF11Dependents
WHERE	mapJobsID = @intJobsID
AND		DependentsID NOT IN
	(
	SELECT	D.DependentsID
	FROM	DataOutBAFF11Dependents AS D
				INNER JOIN DataOutBAFF11Employees AS P ON P.mapJobsID = D.mapJobsID
													AND P.PersonsID = D.PersonsID
				INNER JOIN DataOutBAFF11EmployeeCoverage AS PC ON PC.mapEmployersID = P.mapEmployersID
													AND PC.PersonsID = P.PersonsID
	WHERE	D.mapEmployersID = @intEmployersID
	AND		D.mapJobsID = @intJobsID
	AND		(
				(
				P.PersonStatusID IN ('14','3') 
				OR	P.ClassID IN ('5', '6', '12', '13', '14', '15', '16', '19', '20')
				)
			)
	AND		
			(
				(
				PC.ProductsID = '1'
				AND	PC.OptionsID IN ('6','20')
				)
			OR
				(
				P.OrgField4 IN ('6','20')
				)
			)
	)


-- Delete data from DependentsCampus
DELETE
FROM	DataOutBAFF11Dependents
WHERE	mapJobsID = @intJobsID
AND		IsBeneficiary = 1

-- Delete data from PersonCoverageCampus
DELETE	
FROM	DataOutBAFF11EmployeeCoverage 
WHERE	mapJobsID = @intJobsID
AND		PersonsID NOT IN
	(
	SELECT	P.PersonsID
	FROM	DataOutBAFF11Employees P
			INNER JOIN DataOutBAFF11EmployeeCoverage AS PC ON PC.mapEmployersID = P.mapEmployersID
													AND PC.PersonsID = P.PersonsID
	WHERE	PC.mapEmployersID = @intEmployersID
	AND		PC.mapJobsID = @intJobsID
	AND		(
				(
				P.PersonStatusID IN ('14','3') 
				OR	P.ClassID IN ('5', '6', '12', '13', '14', '15', '16', '19', '20')
				)
			)
	AND		
			(
				(
				PC.ProductsID = '1'
				AND	PC.OptionsID IN ('6','20')
				)
			OR
				(
				P.OrgField4 IN ('6','20')
				)
			)
	)
		
-- Delete data from PersonsCampus
--DELETE	
UPDATE	DataOutBAFF11Employees
SET		ErrorFlag = -99
--FROM	DataOutBAFF11Employees 
WHERE	mapJobsID = @intJobsID
AND		PersonsID NOT IN 
	(
	SELECT	P.PersonsID
	FROM	DataOutBAFF11Employees P
			left JOIN DataOutBAFF11EmployeeCoverage AS PC ON PC.mapEmployersID = P.mapEmployersID
													AND PC.PersonsID = P.PersonsID
	WHERE	P.mapEmployersID = @intEmployersID
	AND		P.mapJobsID = @intJobsID
	AND		(
				(
				P.PersonStatusID IN ('14','3') 
				OR	P.ClassID IN ('5', '6', '12', '13', '14', '15', '16', '19', '20')
				)
			)
	AND		
			(
				(
				PC.ProductsID = '1'
				AND	PC.OptionsID IN ('6','20')
				)
			OR
				(
				P.OrgField4 IN ('6','20')
				)
			)
	)


DELETE
FROM	DataOutBAFF11DependentTerminationCoverage
WHERE	mapJobsID = @intJobsID
AND		ProductsID != '1'

DELETE
FROM	DataOutBAFF11DependentTerminationCoverage
WHERE	mapJobsID = @intJobsID
AND		OptionsID NOT IN ('6','20')

DELETE
FROM	DataOutBAFF11DependentCoverage
WHERE	mapJobsID = @intJobsID
AND		ProductsID != '1'

DELETE
FROM	DataOutBAFF11DependentCoverage
WHERE	mapJobsID = @intJobsID
AND		OptionsID NOT IN ('6','20')

DELETE
FROM	DataOutBAFF11EmployeeTerminationCoverage
WHERE	mapJobsID = @intJobsID
AND		ProductsID != '1'

DELETE
FROM	DataOutBAFF11EmployeeTerminationCoverage
WHERE	mapJobsID = @intJobsID
AND		OptionsID NOT IN ('6','20')

DELETE
FROM	DataOutBAFF11EmployeeCoverage
WHERE	mapJobsID = @intJobsID
AND		ProductsID != '1'

DELETE
FROM	DataOutBAFF11EmployeeCoverage
WHERE	mapJobsID = @intJobsID
AND		OptionsID NOT IN ('6','20')


DELETE	D
FROM	DataOutBAFF11Dependents D
		LEFT JOIN DataOutBAFF11DependentTerminationCoverage DT ON D.DependentsID = DT.DependentsID
															AND	D.mapJobsID = DT.mapJobsID
WHERE	D.mapJobsID = @intJobsID
AND		D.ErrorFlag = -99
AND		DT.mapJobsID IS NULL

DELETE	E
FROM	DataOutBAFF11Employees E
		LEFT JOIN DataOutBAFF11EmployeeTerminationCoverage ET ON E.SSN = ET.SSN
															AND	E.mapJobsID = ET.mapJobsID
WHERE	E.mapJobsID = @intJobsID
AND		E.ErrorFlag = -99
AND		ET.mapJobsID IS NULL


/**********************
*****	Trailer  ******
**********************/
--Delete the Old Trailer
DELETE 
FROM 	DataOutBAFF11Trailer
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID

--Get Counts of the Records
SELECT 	@intCountEmployees = ISNULL(Count(*), 0)
FROM 	DataOutBAFF11Employees
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)
	
SELECT 	@intCountEmployeeCoverage = ISNULL(Count(*), 0)
FROM 	DataOutBAFF11EmployeeCoverage
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)
	
SELECT 	@intCountDependents = ISNULL(Count(*), 0)
FROM 	DataOutBAFF11Dependents
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountDependentCoverage = ISNULL(Count(*), 0)
FROM 	DataOutBAFF11DependentCoverage
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountBenCovgPct = ISNULL(Count(*), 0)
FROM 	DataOutBAFF11BeneficiaryCoveragePercents
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountOrgField1 = ISNULL(Count(*), 0)
FROM 	DataOutBAFF11OrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		RecordType = 'O1'
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountOrgField2 = ISNULL(Count(*), 0)
FROM 	DataOutBAFF11OrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		RecordType = 'O2'
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountOrgField3 = ISNULL(Count(*), 0)
FROM 	DataOutBAFF11OrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		RecordType = 'O3'
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountOrgField4 = ISNULL(Count(*), 0)
FROM 	DataOutBAFF11OrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		RecordType = 'O4'
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountOrgField5 = ISNULL(Count(*), 0)
FROM 	DataOutBAFF11OrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		RecordType = 'O5'
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountOrgField6 = ISNULL(Count(*), 0)
FROM 	DataOutBAFF11OrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		RecordType = 'O6'
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountOrgField7 = ISNULL(Count(*), 0)
FROM 	DataOutBAFF11OrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		RecordType = 'O7'
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountOrgField8 = ISNULL(Count(*), 0)
FROM 	DataOutBAFF11OrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		RecordType = 'O8'
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountOrgField9 = ISNULL(Count(*), 0)
FROM 	DataOutBAFF11OrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		RecordType = 'O9'
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

--Insert the new Trailer
INSERT INTO DataOutBAFF11Trailer(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	RecordType,
	EmpRecordType,
	EmpRecordCount,
	EmpCovgRecordType,
	EmpCovgRecordCount,
	DepRecordType,
	DepRecordCount,
	DepCovgRecordType,
	DepCovgRecordCount,
	BenCovgPctRecordType,
	BenCovgPctRecordCount)
	VALUES(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'TR',
		'EE',
		CAST(@intCountEmployees AS VARCHAR),
		'EC',
		CAST(@intCountEmployeeCoverage AS VARCHAR),
		'DE',
		CAST(@intCountDependents AS VARCHAR),
		'DC',
		CAST(@intCountDependentCoverage AS VARCHAR),
		'BP',
		CAST(@intCountBenCovgPct AS VARCHAR))


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--Update Dates to the Correct format
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'DateOfBirth', 		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'HireDate', 			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'AdjustedHireDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'TerminationDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'RetirementDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'LOADate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'DeathDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'ClassDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgDate1',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgDate2',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgDate3',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgDate4',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgDate5',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'AddressChangeDate',			101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeCoverage', 'CoverageBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeCoverage', 'CoverageChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeCoverage', 'CoverageEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeCoverage', 'COBRABeginDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeCoverage', 'COBRAEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeCoverage', 'COBRAPaidThruDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeCoverage', 'EventDate',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeTerminationCoverage', 'CoverageBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeTerminationCoverage', 'CoverageChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeTerminationCoverage', 'COBRABeginDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeTerminationCoverage', 'COBRAEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeTerminationCoverage', 'COBRAPaidThruDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeTerminationCoverage', 'EventDate',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Dependents', 'DateOfBirth', 		101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentCoverage', 'CoverageBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentCoverage', 'CoverageChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentCoverage', 'CoverageEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentCoverage', 'COBRABeginDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentCoverage', 'COBRAEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentCoverage', 'COBRAPaidThruDate',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentTerminationCoverage', 'CoverageBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentTerminationCoverage', 'CoverageChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentTerminationCoverage', 'COBRABeginDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentTerminationCoverage', 'COBRAEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentTerminationCoverage', 'COBRAPaidThruDate',	101

--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, @intJobsID


--UPDATE FILENAME


--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = 'PLIC_BCBSMA_BAFF_err.txt'
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	



RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error getting mapJob Pref Information'
			WHEN 3 THEN 'Error getting the Log Log ID'
			WHEN 4 THEN 'Error Deleting the Error Table'
			WHEN 5 THEN 'Error getting the Linked Server Information'
			WHEN 6 THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 11 THEN 'Error updating the Trailer Record'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
