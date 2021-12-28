CREATE PROCEDURE stage.sp_Interface_PRECEPT_DI(	@intEmployersID as int,
						@intJobsID as int)

AS

/***********************************************************************************************
Purpose :   This Proc will process most of the information for Precept DI 

Inputs  :   	EmployersID
		JobID
		
Returns :   	None

Authors	:	Ron Samardar		
 
History:	Christopher Richards	3/2/2002
		1.	Created View 
			vw_BAFF_MaxPersonCoverageDataChangeDate
			This view will be a Standard BAFF View to get
			The Max DataChange Date for the PersonCoverage Records
		2.	Updating CoverageBegin/CoverageChangeDate to 
			PlanYearStartDate or NextYearPlanStartDate depending 
			on Next Year Mode
		3.	Deleted Duplicate mapJobs in mapJobsPrefs Table
				208 and 209 were duplicated in this table
		4.	Changed TaxID from 77049314 to 77-0493142
		5.	Changed Control ID from Hardcode of 15 to @intLogLoadID (increasing)
		6.	Added proper flow for PendingPersonCoverage Table
			a.	Campus Loads to PendingPersCoveargeCampus
			b.	Moves from PendingPersCoverageCampus to PendingPersCoverage
			c.	Moves from PendingPersCoverage to DataOutBAFF11PendingPersCoverage
		7.	Added Logic to Pull NextYear Pending Coverage Table
		8.	Added Support for TE / TD Records
			a.	Added mapTables Entries for 
					DataOutBAFF11EmployeePendingCoverage 		(249)
					DataOutBAFF11EmployeeTerminationCoverage	(250)
					DataOutBAFF11DependentTerminationCoverage	(251)
			b.	Added mapFileFormats Entries for
					DataOut BAFF1.1 Employee Pending Coverage	(250)
					DataOut BAFF 1.1 Employee Termination		(251)
					DataOut BAFF 1.1 Dependent Termination		(252)
			c.	Added mapFieldFormats for the following Tables
					DataOutBAFF11EmployeePendingCoverage 		(249)
					DataOutBAFF11EmployeeTerminationCoverage	(250)
					DataOutBAFF11DependentTerminationCoverage	(251)
			d.	Added mapJobsFileFormats for all the BAFF Tables and the 
				DI Job
			e.	Fixed the mapFieldFormats for BAFF TD Records
				The Term Dependent Records was the same layout as the Term Emp (TE)
		9.	Changed sp_DATAOUT_Precept to sp_DATAOUT_BAFF_Standard
			in the DATAOUT_Precept, the CP Records were hard coded to pull FE Data
		10.	Added all the fields to the DATAOUT Employee Section
			Missing:
				Salary3Value
				County
				TerminationReason
				LOAReason
				LOAReturnDate
				MedicareABeginDate
				MedicareAEndDate
				MedicareBBeginDate
				MedicareBEndDate
				MedicareNumber
				MedicareReason
				InfoField4
				InfoField5
				InfoField6
				InfoField7
				InfoField8
				InfoField9
				IVRPin
		11.	Added Options EmployerKey for Current Year and Next Year
			There were 6 Options that did not have the EmployerKey Set
				(5 Medical, 1 Dependent Life Insurance)
		12.	BenCoveragePercents
			was pulling 0, now 347
		13.	PendingPersonCoverage
			Was pulling 0, now 7
	Data Related Issues:
		1.	Had to ReCalc Production Costs, as many people had 0 for MonthlyCost
		2.	More people to double click situation.
			Nora Byrd - Voluntary Life Spouse (Basic Life Option)
					Waiting on Tina for what to do about the coverage
					(I Deleted the Coverage Record on the Test file to Michael on 3/8/2002
			Michael Morgan - Voluntary Life Spouse ($20,000 Voluntary AD&D - Employee Option)
					I deleted the bad coverage

	Nathan Johnson		03/17/2005	Modified
	Added the @intJobsID parameter to the Consolidation procs, for Concurrency.
		
***********************************************************************************************/

DECLARE @intErrorCode 			int 
DECLARE @intLogLoadID			int

DECLARE @dteForSP			smalldatetime

DECLARE @dteBeginDate			smalldatetime
DECLARE	@dteEndDate			smalldatetime
DECLARE @intCountEmployees		int
DECLARE @intCountEmployeeCoverage	int
DECLARE @intCountEmployeeTerminationCoverage	int
DECLARE @intCountEmployeePendingCoverage int
DECLARE @intCountDependents		int
DECLARE @intCountDependentCoverage	int
DECLARE @intCountDependentTerminationCoverage	int
DECLARE @intCountBenCovgPct		int
DECLARE @intCountOrgField1		int
DECLARE @intCountOrgField2		int
DECLARE @intCountOrgField3		int
DECLARE @intCountOrgField4		int
DECLARE @intCountOrgField5		int
DECLARE @intCountOrgField6		int
DECLARE @intCountOrgField7		int
DECLARE @intCountOrgField8		int
DECLARE @intCountOrgField9		int

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase		int
DECLARE @intLSServerAddressesID		int
DECLARE @varLSPrefix			varchar(255)

DECLARE @varSQL				varchar(8000)
DECLARE @varFileName			varchar(255)

DECLARE @intPersonsID			int

DECLARE @intTestMode			int
DECLARE @intCampusEmployersID		int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE	@dteCoverageDate 		datetime
DECLARE	@dteCoverageDateBeginingYear	datetime

DECLARE	@varReturn		varchar(50)
DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID = 54
	SET @intJobsID = 209
*/

SET NOCOUNT ON


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	Do not update Campus in Test Mode
	DO Not Update Changes Only Images
*************************************************************************/
SELECT 	@intTestMode = TestMode, 
	@intNextYearMode = NextYearMode,
	@intTrackChanges = OutBoundChangesOnly
FROM 	mapJobsPrefs
WHERE 	mapJobsID = @intJobsID

--PRINT 'TEST MODE = ' + cast(@intTestMode as varchar)


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect @intEmployersID, @intJobsID, NULL, NULL, NULL, NULL


/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkServer  @intJobsID, DEFAULT, @varLSServerName OUTPUT, @varLSDatabaseName OUTPUT, @intLSCurrentDatabase OUTPUT, @intLSServerAddressesID OUTPUT

IF @intLSCurrentDatabase = 1
	SET @varLSPrefix = ''
ELSE	
	SET @varLSPrefix = '[' + @varLSServerName + '].[' + @varLSDatabaseName + '].[dbo].'
	
--select @varLSPrefix 

/*************************************************************************
GET CAMPUS TABLES

******* YOU NEED TO GET THE TRUE EMPLOYERID FROM CAMPUS TO BE USED WITH CONSOLIDATE **********

*************************************************************************/
--print @varlsprefix
exec sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate  @intEmployersID, @intJobsID, @varLSPrefix, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1
	
SELECT 	@intCampusEmployersID = EmployersID
FROM 	camEmployers
WHERE 	EmployerKey = @intEmployersID


/*************************************************************************
BUSINESS RULES
SP Run from Production Server
*************************************************************************/
SET @varSQL =  @varLSPrefix + '[stp_CalculateMonthlyCosts] ' + CAST(@intCampusEmployersID as varchar)
--EXEC (@varSQL)


/*************************************************************************
CAMPUS CLONE TABLES
Load the PersonCampus, PersonCoverageCampus.... Tables
*************************************************************************/
EXEC sp_dt_Out_GetCampusPersonTableEmployerKey_Truncate 	@intEmployersID, @intJobsID, @intLogLoadID
EXEC sp_dt_Out_GetCampusDependentsTableEmployerKey_Truncate 	@intEmployersID, @intJobsID, @intLogLoadID


/*************************************************************************
CONSOLIDATE CAMPUS TABLES
*************************************************************************/
/*************************************************************************
	CAMPUS CLONE TABLES
	Get the Consolidated Tables 

	** Get either the Consolidated Tables or the Normal Tables
		We put the Consolidate SP Next to the Pull to minimize risk
		of other processes stepping on each other
	--If NextYearMode = 2 then we use 1/1/NextYear
	--If NextYearMode = 1 then we pull NextYearTables
		
*************************************************************************/
/*************************************************************************
**************************************************************************
**************************************************************************
*************************************************************************/
-- *************   Consolidate PersonCoverage   ****************

--Calc the Date to use for the Consolidate
SET @dteForSP = GetDate()

--See what date we should be using for the consolidation
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePlusMonth', @varReturn OUTPUT
IF	@varReturn IS NOT NULL
	BEGIN
	IF	ISNUMERIC(@varReturn) = 1 
		SET	@dteForSP = DATEADD(m,CAST(@varReturn as int),GetDate())
	ELSE
		BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
		END
	END
ELSE
	BEGIN
	
	exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePlusDay', @varReturn OUTPUT
	
	IF	@varReturn IS NOT NULL
		BEGIN
		IF	ISNUMERIC(@varReturn) = 1 
			SET	@dteForSP = DATEADD(d,CAST(@varReturn as int),GetDate())
		ELSE
			BEGIN
			SET		@intError = 2
			GOTO 	ERRORHANDLER
			END
		END
	ELSE
		BEGIN
		SET	@dteForSP = GetDate()
		END
	
	END

IF @intNextYearMode = 2
	SET @dteForSP = '1/1/' + CAST(YEAR(GETDATE()) + 1 AS varchar)
	

SET @varSQL = @varLSPrefix + '[eMap_ConsolidatePerAndAppPerCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)+ ', ' + cast(@intJobsID as varchar)

EXEC (@varSQL)

-- *************   Pull Data    ****************
EXEC sp_dt_Out_GetCampusConsolidatedPerCovTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID
-- EXEC sp_dt_Out_GetCampusPersonCoverageTableEmployerKey_Truncate 	@intEmployersID, @intJobsID, @intLogLoadID


-- EXEC sp_dt_Out_GetCampusConsolidatedPendingPerCovTableEmployerKey_Truncate	@intEmployersID, @intJobsID
--CCR Added functionality to pull Pending / Next Year Pending Coverage
EXEC sp_dt_Out_GetCampusPendingPerCovTableEmployerKey_Truncate		@intEmployersID, @intJobsID, @intLogLoadID, @intNextYearMode

-- *************   Consolidate DependentCoverage  ****************
SET @varSQL = @varLSPrefix + '[eMap_ConsolidateDepAndAppDepCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)+ ', ' + cast(@intJobsID as varchar)

EXEC (@varSQL)

-- *************   Pull Data    ****************
EXEC sp_dt_Out_GetCampusConsolidatedDepCovTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID
-- EXEC sp_dt_Out_GetCampusDependentCoverageTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID

IF @intNextYearMode = 1
	BEGIN
	EXEC sp_dt_Out_GetCampusNextYearPersonCoverageTableEmployerKey_Truncate 	@intEmployersID, @intJobsID, @intLogLoadID
	EXEC sp_dt_Out_GetCampusNextYearDependentCoverageTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID
	END

-- *************   Pull Data    ****************
EXEC sp_dt_Out_GetCampusBeneficiaryCoveragePercentsTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID

/*************************************************************************
**************************************************************************
**************************************************************************
*************************************************************************/

/*************************************************************************
CAMPUS V2 Tables
Get the Information into the Person, PersonCoverage...Tables 
Move the information to tables that we have the interface built for
*************************************************************************/
exec sp_dt_Out_MapperCampusToMapper 	@intEmployersID, @intJobsID, 1, 1, 1, 1, 1, 1

/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/

--print @intEmployersID
exec sp_DATAOUT_BAFF11_Standard		@intEmployersID, @intJobsID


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


/*
--DataOutBAFF11EmployeeCoverage
UPDATE	H01D
SET		CoverageLevelsID =
			CASE CoverageLevelsID
				--WHEN '4' THEN '2'
				ELSE CoverageLevelsID
			END
FROM	DataOutBAFF11EmployeeCoverage AS H01D
WHERE	H01D.mapEmployersID = @intEmployersID
AND		H01D.mapJobsID = @intJobsID

--DataOutBAFF11EmployeePendingCoverage

UPDATE	H01D
SET		CoverageLevelsID =
			CASE DataOutBAFF11EmployeePendingCoverage
				--WHEN '4' THEN '2'
				ELSE CoverageLevelsID
			END
FROM	DataOutBAFF11EmployeePendingCoverage AS H01D
WHERE	H01D.mapEmployersID = @intEmployersID
AND		H01D.mapJobsID = @intJobsID

*/



-- OrgFieldsValues

EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgField1'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgField2'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgField3'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgField4'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgField5'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgField6'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgField7'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgField8'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgField9'

-- Take care of null values in the OrgFields
-- DataOutBAFF11Employees

-- According to Sharon and Hung we should not put default values in the OrgFields
-- And that is part of Campus or the Setting up the customer during the Configuration
-- with Config app.  2/28/02
/*
UPDATE	DataOutBAFF11Employees
SET		OrgField1 = 2
WHERE	OrgField1 is null
		AND mapEmployersID = @intEmployersID
		AND mapJobsID = @intJobsID

UPDATE	DataOutBAFF11Employees
SET		OrgField2 = 3
WHERE	OrgField2 is null
		AND mapEmployersID = @intEmployersID
		AND mapJobsID = @intJobsID

UPDATE	DataOutBAFF11Employees
SET		OrgField3 = 4
WHERE	OrgField3 is null
		AND mapEmployersID = @intEmployersID
		AND mapJobsID = @intJobsID

*/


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

-- DataOutBAFF11EmployeePendingCoverage
UPDATE	H01PC
SET		OptionsID = CO.EmployerKey
FROM	DataOutBAFF11EmployeePendingCoverage AS H01PC
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01PC.mapEmployersID AS VARCHAR)
			INNER JOIN camOptions AS CO ON CO.EmployersID = CE.EmployersID
				AND CO.ProductsID = CAST(H01PC.ProductsID AS INT)
				AND	CO.OptionsID = CAST(H01PC.OptionsID AS INT)
WHERE	H01PC.mapEmployersID = @intEmployersID
AND		H01PC.mapJobsID = @intJobsID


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

-- DataOutBAFF11EmployeePendingCoverage
UPDATE	H01PC
SET		ProductsID = CP.EmployerKey
FROM	DataOutBAFF11EmployeePendingCoverage AS H01PC
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01PC.mapEmployersID AS VARCHAR)
			INNER JOIN camProducts AS CP ON CP.EmployersID = CE.EmployersID
				AND CP.ProductsID = CAST(H01PC.ProductsID AS INT)
WHERE	H01PC.mapEmployersID = @intEmployersID
AND		H01PC.mapJobsID = @intJobsID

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



update dataOutBAFF11Dependents set dependentstatusid='1' 
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
and 		dependentstatusid is null


--According to Spec we send Code=0 for MaritalStatus2/28/02
UPDATE	DataOutBAFF11Employees
SET		MaritalStatusID= 0
WHERE		mapEmployersID = @intEmployersID
		AND mapJobsID = @intJobsID
		AND MaritalStatusID is null


--According to Spec we send Code=0 for MaritalStatus2/28/02
UPDATE	DataOutBAFF11Dependents
SET		MaritalStatusID= 0
WHERE		mapEmployersID = @intEmployersID
		AND mapJobsID = @intJobsID
		AND MaritalStatusID is null


--According to Spec we send Code=0 for SalutationID 2/28/02
UPDATE	DataOutBAFF11Employees
SET		SalutationID= 0
WHERE		mapEmployersID = @intEmployersID
		AND mapJobsID = @intJobsID
		AND SalutationID is null
		
--This has been taken from PRECEPT FE needs verification 2/28/02
UPDATE	DataOutBAFF11DependentCoverage
SET	PCPName1 = NULL
WHERE	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID
AND	PCPName1 = '-1'
		

--This has been taken from PRECEPT FE needs verification.  Based on the Spec this is for field OrgDate1 2/28/02
--UPDATE THE ORGDATE1 - CCR

-- HTB
--UPDATE THE ORGDATE1

/*
UPDATE 	H01EC
SET		OrgDate1 = MaxDataChangeDate
from	vw_BAFF_MaxPersonCoverageDataChangeDate as orgdate1view
			inner join DataOutBAFF11Employees as H01EC on H01EC.personsid = orgdate1view.personsid
WHERE 	H01EC.mapjobsid = @intJobsID 
AND		H01EC.mapemployersid = @intEmployersID
*/

update	E
set		orgdate1 =	(
					select	MAX(EventDate)
					from	PersonCoverage AS PC
					where	PC.PersonsID = E.PersonsID
					and		PC.eeElectionTypeID = 1
					)
from	DataOutBAFF11Employees AS E
where	E.mapEmployersID = @intEmployersID
and		E.mapJobsID = @intJobsID

update	E
set		orgdate1 =	(
					select	MAX(DataChangeDate)
					from	PersonCoverage AS PC
					where	PC.PersonsID = E.PersonsID
					)
from	DataOutBAFF11Employees AS E
where	E.mapEmployersID = @intEmployersID
and		E.mapJobsID = @intJobsID
and		E.OrgDate1 IS Null

--CCR
/*********************************
Get the Dates that we are supposed
to be using from the Plan Start Dates
*********************************/
IF	@intNextYearMode = 0
	BEGIN
	SELECT 	@dteCoverageDate = CurrentYearPlanStartDate
	FROM	camEmployers
	WHERE	EmployerKey = @intEmployersID
	END
ELSE
	BEGIN
	SELECT 	@dteCoverageDate = NextYearPlanStartDate
	FROM	camEmployers
	WHERE	EmployerKey = @intEmployersID
	END

--Get the Begining of the Year Date	
SET 	@dteCoverageDateBeginingYear = '1/1/' + CAST(DATEPART(yyyy,@dteCoverageDate) as varchar)
	

UPDATE	DataOutBAFF11EmployeeCoverage
SET	CoverageBeginDate = @dteCoverageDate,
	CoverageChangeDate = @dteCoverageDate
WHERE	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID
AND	CAST(CoverageBeginDate as datetime) < @dteCoverageDate
AND	(CoverageEndDate IS NULL
	OR CAST(CoverageEndDate as datetime) > @dteCoverageDate)

UPDATE	DataOutBAFF11DependentCoverage
SET	CoverageBeginDate = @dteCoverageDate,
	CoverageChangeDate = @dteCoverageDate
WHERE	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID
AND	CAST(CoverageBeginDate as datetime) < @dteCoverageDate
AND	(CoverageEndDate IS NULL
	OR CAST(CoverageEndDate as datetime) > @dteCoverageDate)


--exec sp_Conversion_Reverse	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployeeCoverage'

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
				AND Upper(LTRIM(RTRIM(CE.OrgField1Label)))=Upper(LTRIM(RTRIM(COFV.OrgFieldLabel)))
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
				AND Upper(LTRIM(RTRIM(CE.OrgField2Label)))=Upper(LTRIM(RTRIM(COFV.OrgFieldLabel)))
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
				AND Upper(LTRIM(RTRIM(CE.OrgField3Label)))=Upper(LTRIM(RTRIM(COFV.OrgFieldLabel)))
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
				AND Upper(LTRIM(RTRIM(CE.OrgField4Label)))=Upper(LTRIM(RTRIM(COFV.OrgFieldLabel)))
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
				AND Upper(LTRIM(RTRIM(CE.OrgField5Label)))=Upper(LTRIM(RTRIM(COFV.OrgFieldLabel)))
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
				AND Upper(LTRIM(RTRIM(CE.OrgField6Label)))=Upper(LTRIM(RTRIM(COFV.OrgFieldLabel)))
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
				AND Upper(LTRIM(RTRIM(CE.OrgField7Label)))=Upper(LTRIM(RTRIM(COFV.OrgFieldLabel)))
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
				AND Upper(LTRIM(RTRIM(CE.OrgField8Label)))=Upper(LTRIM(RTRIM(COFV.OrgFieldLabel)))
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
				AND Upper(LTRIM(RTRIM(CE.OrgField9Label)))=Upper(LTRIM(RTRIM(COFV.OrgFieldLabel)))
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
/* -CCR
SELECT 	@dteBeginDate = ISNULL(MAX(CompletedDateTime), GetDate())	
FROM 	mapFileLoadLog
WHERE 	mapJobsID = @intJobsID 
AND 	LoadSuccess = 1
*/
SET	@dteBeginDate = GetDate() -- CCR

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
		'77-0493142',
		--'15',  -CCR
		@intLogLoadID,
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



/*************************************************************************
BUSINESS RULES
*************************************************************************/
--Update Dates to the Correct format
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'DateOfBirth', 		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'HireDate', 		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'AdjustedHireDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'TerminationDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'RetirementDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'LOADate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'DeathDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'ClassDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgDate1',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgDate2',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgDate3',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgDate4',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'OrgDate5',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Employees', 'AddressChangeDate',		101


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeCoverage', 'CoverageBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeCoverage', 'CoverageChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeCoverage', 'CoverageEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeCoverage', 'COBRABeginDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeCoverage', 'COBRAEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeCoverage', 'COBRAPaidThruDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeCoverage', 'EventDate',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeePendingCoverage', 'CoverageBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeePendingCoverage', 'CoverageChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeePendingCoverage', 'CoverageEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeePendingCoverage', 'COBRABeginDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeePendingCoverage', 'COBRAEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeePendingCoverage', 'COBRAPaidThruDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeePendingCoverage', 'EventDate',	101


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeTerminationCoverage', 'CoverageBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeTerminationCoverage', 'CoverageChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeTerminationCoverage', 'CoverageEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeTerminationCoverage', 'COBRABeginDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeTerminationCoverage', 'COBRAEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeTerminationCoverage', 'COBRAPaidThruDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeTerminationCoverage', 'EventDate',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11Dependents', 'DateOfBirth', 		101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentCoverage', 'CoverageBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentCoverage', 'CoverageChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentCoverage', 'CoverageEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentCoverage', 'COBRABeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentCoverage', 'COBRAEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentCoverage', 'COBRAPaidThruDate',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentTerminationCoverage', 'CoverageBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentTerminationCoverage', 'CoverageChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentTerminationCoverage', 'CoverageEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentTerminationCoverage', 'COBRABeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentTerminationCoverage', 'COBRAEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11DependentTerminationCoverage', 'COBRAPaidThruDate',	101

/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_BAFF_Coverage_Options @intEmployersID, @intJobsID, @intTestMode, @intLogLoadID
ELSE
	BEGIN
	
	DELETE
	FROM	DataOutBAFF11EmployeeTerminationCoverage
	WHERE	mapEmployersID = @intEmployersID
	AND	mapJobsID = @intJobsID
	
	DELETE
	FROM	DataOutBAFF11DependentTerminationCoverage
	WHERE	mapEmployersID = @intEmployersID
	AND	mapJobsID = @intJobsID
	
	END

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
	
SELECT 	@intCountEmployeePendingCoverage = ISNULL(Count(*), 0)
FROM 	DataOutBAFF11EmployeePendingCoverage
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountEmployeeTerminationCoverage = ISNULL(Count(*), 0)
FROM 	DataOutBAFF11EmployeeTerminationCoverage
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

SELECT 	@intCountDependentTerminationCoverage = ISNULL(Count(*), 0)
FROM 	DataOutBAFF11DependentTerminationCoverage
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
	BenCovgPctRecordCount,
	[OrgField1Type],
	[OrgField1Count],
	[OrgField2Type],
	[OrgField2Count],
	[OrgField3Type],
	[OrgField3Count],
	[OrgField4Type],
	[OrgField4Count],
	[OrgField5Type],
	[OrgField5Count],
	[OrgField6Type],
	[OrgField6Count],
	[OrgField7Type],
	[OrgField7Count],
	[OrgField8Type],

	[OrgField8Count],
	[OrgField9Type],
	[OrgField9Count],
	EmpPendCovgRecordType,
	EmpPendCovgRecordCount,

	EmpTermCovgRecordType,
	EmpTermCovgRecordCount,
	DepTermCovgRecordType,
	DepTermCovgRecordCount

	)
	
	VALUES(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'TR',
		'EM',
		CAST(@intCountEmployees AS VARCHAR),
		'EC',
		CAST(@intCountEmployeeCoverage AS VARCHAR),
		'DE',
		CAST(@intCountDependents AS VARCHAR),
		'DC',
		CAST(@intCountDependentCoverage AS VARCHAR),
		'BP',
		CAST(@intCountBenCovgPct AS VARCHAR),
		'O1',
		CAST(@intCountOrgField1 AS VARCHAR),
		'O2',
		CAST(@intCountOrgField2 AS VARCHAR),
		'O3',
		CAST(@intCountOrgField3 AS VARCHAR),
		'O4',
		CAST(@intCountOrgField4 AS VARCHAR),
		'O5',
		CAST(@intCountOrgField5 AS VARCHAR),
		'O6',
		CAST(@intCountOrgField6 AS VARCHAR),
		'O7',
		CAST(@intCountOrgField7 AS VARCHAR),
		'O8',
		CAST(@intCountOrgField8 AS VARCHAR),
		'O9',
		CAST(@intCountOrgField9 AS VARCHAR),
		'CP',
		CAST(@intCountEmployeePendingCoverage AS VARCHAR),
		'TE',
		CAST(@intCountEmployeeTerminationCoverage AS VARCHAR),
		'TD',
		CAST(@intCountDependentTerminationCoverage AS VARCHAR))
		

/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, @intJobsID



--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = 'PRECEPT_Load_Errors.txt'
WHERE 	mapJobsID = @intJobsID

--UPDATE THE CAMPUS with People that have been sent to COBRA
--Do Not Update the Campus if We are in TEST MODE
	
/*	
IF @intTestMode = 0
BEGIN
	-- Move the items to the Archive Table 
	INSERT INTO ArchiveDataOutBAFF11Header
		SELECT * FROM DataOutBAFF11Header
		
	INSERT INTO ArchiveDataOutBAFF11Employees
		SELECT * FROM DataOutBAFF11Employees
	
	INSERT INTO ArchiveDataOutBAFF11EmployeeCoverage
		SELECT * FROM DataOutBAFF11EmployeeCoverage
	
	INSERT INTO ArchiveDataOutBAFF11EmployeePendingCoverage
		SELECT * FROM DataOutBAFF11EmployeePendingCoverage

	INSERT INTO ArchiveDataOutBAFF11Dependents
		SELECT * FROM DataOutBAFF11Dependents
	
	INSERT INTO ArchiveDataOutBAFF11DependentCoverage
		SELECT * FROM DataOutBAFF11DependentCoverage
	
	INSERT INTO ArchiveDataOutBAFF11BeneficiaryCoveragePercents
		SELECT * FROM DataOutBAFF11BeneficiaryCoveragePercents
	
END
*/


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


--UPDATE FILENAME
SET @varFileName = 'DIGITAL_H01_' + SUBSTRING(CONVERT(varchar, GetDate(),1),1,2) + SUBSTRING(CONVERT(varchar, GetDate(),1),4,2) + SUBSTRING(CONVERT(varchar, GetDate(),1),7,2) + '.mdb'
UPDATE mapFileCreator
SET FileName = @varFileName
WHERE mapJobsID = @intJobsID


RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Getting the BAFF Standard BAFF Tables'
			WHEN 2 THEN 'Error The number stored in the mapEmployerRegistry Table was not Numeric for ConsolidatePlusMonth or Day'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
