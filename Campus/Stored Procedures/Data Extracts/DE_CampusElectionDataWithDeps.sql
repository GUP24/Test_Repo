SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO
/**************************************************************************************************
FOR:		DE_CampusElectionDataWithDeps
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[Date] 
AUTHOR: 	[Al LaMontagne]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
7/20/2004	C.Knight	Changed @NextYear to check for 2 to match infrastructure
9/23/2004	C.Knight	TD #1700 - The employerPersonStatus.Name was declared as 40 characters in the temp table
				The actual table was 50 characters - causing a truncate error.  I also rewrote the code
				to not use cursors to gain some effiencies.  I was able to reduce the run time in PFix
				from 57:46 to 05:09.
9/29/2004	C.Knight	Changed to dynamic SQL in order to use the new parameters.
				Added check for number of rows for TD #1727.
12/14/2004	C.Knight	TD #2524 - NY dependent information returning null because @selectPersons was used
				instead of @selectDependents
12/29/2005	yogesh		Problem with the inner select related to pending volume, it was incorrectly looking 
						at only the NextYear table
1/19/2006	C.Knight	Added @ShowOptOut parameter.  TD #5454.
10/17/2007	C.Knight	TD 7715 - Add Address Lines 1 and 2 and Home Phone Number and PCP info
9/1/2009	Subhash		QC #9791 - Updated the Dependent Status values.
1/13/2010	Subhash		QC# 10202 - Include EEs with Term with Severance Status
___________________________________________________________________________________________________
***************************************************************************************************/

CREATE PROCEDURE stage.DE_CampusElectionDataWithDeps 
(@AdminID int , @EmployersID int, @GroupID int, @NextYear int, @ShowOptOut int, @ShowTerms int)

AS

SET NOCOUNT ON

--Begin Test Data
--Declare @AdminID int , @EmployersID int, @GroupID int, @NextYear int
--Select @AdminID = 609 , @EmployersID = 45, @GroupID = 20, @NextYear = 2
--End Test Data


DECLARE @cmd nvarchar(4000)
DECLARE @selectPersons varchar(1500)
DECLARE @selectDependents varchar(2000)
DECLARE @from varchar(2000)
DECLARE @where varchar(1000)
Declare @PendingTable varchar(50)

If @NextYear = 2
	Set @PendingTable = 'NextYearPendingPersCoverage'
Else
	Set @PendingTable = 'PendingPersCoverage'
	
CREATE TABLE #TEMP(
			PersonsID int,
			PersonFlag int,
			EESSN varchar(11),
			EELastName varchar(50),
			EEFirstName varchar(50),
			EEMiddleName varchar (15),
			EEBirthDate datetime,
			EEGender char,
			EEState varchar(2),
			EEZip varchar(10),
			EEStatus varchar(50),
			EELocation varchar(50),
			EEClass varchar(50),
			EEHireDate datetime,
			EETerminationDate datetime,
			EERetirementDate datetime,
			DepSSN varchar(11),
			DepLastName varchar(50),
			DepFirstName varchar(50),
			DepMiddleName varchar(15),
			DepRelationship varchar(50),
			DepStatus varchar(50),
			DepBirthDate datetime,
			DepGender char,
			EEEffectiveDate datetime,
			DepEffectiveDate datetime,
			EEAssignmentDate datetime,
			DepAssignmentDate datetime,
			ProductName varchar(50),
			OptionName varchar(255),
			CoverageLevel varchar(50),
			CoverageAmount dec(18, 2),
			PendingAmount dec(18, 2),
			GoalAmount dec(18, 2),
			PayPeriodCost dec(18, 2),
			MonthlyEECost dec(18, 2),
			MonthlyERCost dec(18, 2),
			MonthlyPremium dec(18, 2),
			EventDate datetime,
			EventName varchar(100),
			Credits dec(18, 2),
			OriginalVolume dec(18, 2),
			VolumeAge int,
			Salary1 dec(18, 2),
			Salary2 dec(18, 2),
			Salary3 dec(18, 2),
			Salary4 dec(18, 2),
			Salary5 dec(18, 2),
			Salary6 dec(18, 2),
			Salary7 dec(18, 2),
			MLProdLevel1 varchar(50),
			MLProdLevel2 varchar(50),
			MLProdLevel3 varchar(50),
			MLProdLevel4 varchar(50),
			MLProdLevel5 varchar(50),
			MLProdLevel6 varchar(50),
			MLProdLevel7 varchar(50),
			MLProdLevel8 varchar(50),
			MLProdLevel9 varchar(50),
			ProductType int,
			PersonsCoverageID int,
			Address varchar(50),
			Address2 varchar(50),
			HomePhone varchar(20),
			PCPName1 varchar(100),
			PCPName2 varchar(100),
			City varchar(40))

-- This Insert/Select statement is used in both current year and next year for persons
SET @selectPersons = '
	INSERT INTO 	#TEMP		
	SELECT	P.PersonsID,
		1,
		P.SSN,
		P.LastName,
		P.FirstName,
		P.MiddleName,
		P.DateOfBirth,
		CASE P.eeGenderID 
			WHEN "1" THEN "M"
			WHEN "2" THEN "F"
			ELSE "U"
		END AS Gender,
		P.State,
		P.Zip,
		EPS.PersonStatusName,
		EL.Name,
		EC.ClassName,
		P.HireDate,
		P.TerminationDate,
		P.RetirementDate,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		PC.CoverageBeginDate,
		NULL,
		PC.AssignmentDate,
		NULL,
		PR.ProductName,
		O.OptionName,
		OC.CoverageName,
		PC.Volume,
		(	
			Select  		TOP 1 (PP.Volume )
			From 		'+ltrim(@PendingTable)+' PP 
			Where 		PP.PersonsCoverageID = PC.PersonsCoverageID
			Order By  	PP.DataChangeDate Desc	

		) AS PendingVolume,
		PC.GoalAmount,
		PC.PayPeriodCostPre + PC.PayPeriodCostPost,
		PC.MonthlyCostPre + PC.MonthlyCostPost,
		PC.MonthlyPremium - (PC.MonthlyCostPre + PC.MonthlyCostPost),
		PC.MonthlyPremium,
		PC.EventDate,
		CASE ' + ltrim(@NextYear) + '
			WHEN 2 THEN "Annual Enrollment"
			ELSE EE.EmployersEventName
		END,
		PC.Credits,
		PC.OriginalVolume,
		PC.VolumeAge,
		PS.Salary1Value,
		PS.Salary2Value,
		PS.Salary3Value,
		PS.Salary4Value,
		PS.Salary5Value,
		PS.Salary6Value,
		PS.Salary7Value,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		PR.EEProductTypeID,
		PC.PersonsCoverageID,
		P.Address,
		P.Address2,
		P.HomePhone,
		PC.PCPName1,
		PC.PCPName2,
		P.City'

-- This Insert/Select statement is used in both current year and next year for dependents
SET @selectDependents = '
	INSERT INTO 	#TEMP
	SELECT	P.PersonsID,
		0,
		P.SSN,
		P.LastName,
		P.FirstName,
		P.MiddleName,
		P.DateOfBirth,
		CASE P.eeGenderID 
			WHEN "1" THEN "M"
			WHEN "2" THEN "F"
			ELSE "U"
		END AS Gender,
		P.State,
		P.Zip,
		EPS.PersonStatusName,
		EL.Name,
		EC.ClassName,
		P.HireDate,
		P.TerminationDate,
		P.RetirementDate,
		D.SSN,
		D.LastName,
		D.FirstName,
		D.MiddleName,
		ED.RelationShipName,
		CASE D.eeDependentStatusID
			WHEN	"2" THEN "Disabled"
			WHEN	"3" THEN "College/Trade School Student"
			WHEN	"4" THEN "Disabled-College/Trade School Student"
			ELSE 	"None"
		END AS DepStatus,
		D.DateOfBirth,	
		CASE D.eeGenderID 
			WHEN "1" THEN "M"
			WHEN "2" THEN "F"
			ELSE "U"
		END AS DepGender,
		NULL,
		DCH.CoverageBeginDate,
		NULL,
		DCH.AssignmentDate,
		PR.ProductName,
		O.OptionName,
		OC.CoverageName,
		PC.Volume,
		(	
			Select  		TOP 1 (PP.Volume )
			From 		'+ltrim(@PendingTable)+' PP 
			Where 		PP.PersonsCoverageID = PC.PersonsCoverageID
			Order By  	PP.DataChangeDate Desc	

		) AS PendingVolume,
		PC.GoalAmount,
		PC.PayPeriodCostPre + PC.PayPeriodCostPost,
		PC.MonthlyCostPre + PC.MonthlyCostPost,
		PC.MonthlyPremium - (PC.MonthlyCostPre + PC.MonthlyCostPost),
		PC.MonthlyPremium,
		PC.EventDate,
		CASE ' + ltrim(@NextYear) + '
			WHEN 2 THEN "Annual Enrollment"
			ELSE EE.EmployersEventName
		END,
		PC.Credits,
		PC.OriginalVolume,
		PC.VolumeAge,
		PS.Salary1Value,
		PS.Salary2Value,
		PS.Salary3Value,
		PS.Salary4Value,
		PS.Salary5Value,
		PS.Salary6Value,
		PS.Salary7Value,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		PR.EEProductTypeID,
		PC.PersonsCoverageID,
		P.Address,
		P.Address2,
		P.HomePhone,
		PC.PCPName1,
		PC.PCPName2,
		P.City'	

-- This where clause is used in each insert to #temp.  
SET @where = '
	WHERE		
		EA.AdministrationID = ' + ltrim(@AdminID) + '
		AND P.EmployersID = ' + ltrim(@EmployersID) + '
		AND (PC.CoverageEndDate >= GetDate() OR PC.CoverageEndDate IS NULL) '

/*
-- Append to the where clause if a productsID is passed in
If @productsID > 0
	SET @where = @where + ' AND PR.ProductsID = ' + ltrim(@productsID)

-- Append to the where clause if a locationID is passed in
If @locationID > 0
	SET @where = @where + ' AND EL.EmployersLocationID = ' + ltrim(@locationID)
*/

If @ShowOptOut = 0
	SET @where = @where + ' and O.OptOutFlag = 0'

IF @NextYear = 2 -- Process Next Year
BEGIN
	-- The generic From clause for next year.  Dependent insert appends extra tables to this from clause
	SET @from = '
		FROM		
			Persons	 P
			INNER JOIN NextYearPersonCoverage PC ON P.PersonsID = PC.PersonsID
			INNER JOIN NextYearProducts PR ON PR.ProductsID = PC.ProductsID
			INNER JOIN NextYearOptions O ON O.OptionsID = PC.OptionsID
			INNER JOIN NextYearSalaries PS ON PS.PersonsID = P.PersonsID
			INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				AND EA.EmployersID = P.EmployersID
			INNER JOIN EmployersLocation EL ON EL.EmployersID = P.EmployersID
				AND EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN Classes EC ON EC.eeClassID = P.eeClassID
				AND EC.EmployersID = P.EmployersID
			INNER JOIN EmployersEvents EE ON EE.eeEventsID = PC.eeEventID
				AND EE.EmployersID = PC.EmployersID
			INNER JOIN EmployerPersonStatus EPS ON EPS.eePersonStatusID = P.eePersonStatusID
				AND EPS.EmployersID = P.EmployersID
			LEFT JOIN NextYearOptionsCvgLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
				AND OC.OptionsID = O.OptionsID ' 

	-- Get the multi level products only.  I do it this way to avoid a cursor.
	SET @cmd = CAST(@selectPersons + @from + @where + ' AND PR.eeProductTypeID = 11' AS NVARCHAR(4000))
	exec sp_executesql @cmd

	-- Update the level names for the multi level products
	UPDATE 	t
	SET	MLPRODLEVEL1 = LevelName
	FROM 	#TEMP t
		INNER JOIN NextYearPersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID
		INNER JOIN NextYearOptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID
			AND plc.LevelFlag = ol.LevelFlag
	WHERE 	ol.LevelFlag = 1

	UPDATE 	t
	SET	MLPRODLEVEL2 = LevelName
	FROM 	#TEMP t
		INNER JOIN NextYearPersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID
		INNER JOIN NextYearOptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID
			AND plc.LevelFlag = ol.LevelFlag
	WHERE 	ol.LevelFlag = 2

	UPDATE 	t
	SET	MLPRODLEVEL3 = LevelName
	FROM 	#TEMP t
		INNER JOIN NextYearPersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID
		INNER JOIN NextYearOptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID
			AND plc.LevelFlag = ol.LevelFlag
	WHERE 	ol.LevelFlag = 3

	UPDATE 	t
	SET	MLPRODLEVEL4 = LevelName
	FROM 	#TEMP t
		INNER JOIN NextYearPersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID
		INNER JOIN NextYearOptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID
			AND plc.LevelFlag = ol.LevelFlag
	WHERE 	ol.LevelFlag = 4

	UPDATE 	t
	SET	MLPRODLEVEL5 = LevelName
	FROM 	#TEMP t
		INNER JOIN NextYearPersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID
		INNER JOIN NextYearOptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID
			AND plc.LevelFlag = ol.LevelFlag
	WHERE 	ol.LevelFlag = 5

	UPDATE 	t
	SET	MLPRODLEVEL6 = LevelName
	FROM 	#TEMP t
		INNER JOIN NextYearPersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID
		INNER JOIN NextYearOptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID
			AND plc.LevelFlag = ol.LevelFlag
	WHERE 	ol.LevelFlag = 6

	UPDATE 	t
	SET	MLPRODLEVEL7 = LevelName
	FROM 	#TEMP t
		INNER JOIN NextYearPersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID
		INNER JOIN NextYearOptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID
			AND plc.LevelFlag = ol.LevelFlag
	WHERE 	ol.LevelFlag = 7

	UPDATE 	t
	SET	MLPRODLEVEL8 = LevelName
	FROM 	#TEMP t
		INNER JOIN NextYearPersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID
		INNER JOIN NextYearOptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID
			AND plc.LevelFlag = ol.LevelFlag
	WHERE 	ol.LevelFlag = 8

	UPDATE 	t
	SET	MLPRODLEVEL9 = LevelName
	FROM 	#TEMP t
		INNER JOIN NextYearPersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID
		INNER JOIN NextYearOptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID
			AND plc.LevelFlag = ol.LevelFlag
	WHERE 	ol.LevelFlag = 9

	-- Get the rest of the products
	SET @cmd = CAST(@selectPersons + @from + @where + ' AND PR.eeProductTypeID != 11' AS NVARCHAR(4000))
	exec sp_executesql @cmd

	-- Get the dependent coverages
	SET @cmd = CAST(@selectDependents + @from + '
		INNER JOIN Dependents D ON P.PersonsID = D.PersonsID
		INNER JOIN NextYearDependentCoverage DCH ON DCH.DependentsID = D.DependentsID
			AND DCH.PersonsCoverageID = PC.PersonsCoverageID
		INNER JOIN EmployerDependentRelation ED ON ED.eeDependentRelationID = D.eeDependentRelationID
			AND ED.EmployersID = P.EmployersID
		INNER JOIN eeDependentStatus DS ON DS.eeDependentStatusID = D.eeDependentStatusID ' +
		@where + ' AND  (DCH.CoverageEndDate >= GetDate() OR DCH.CoverageEndDate IS NULL) ' AS NVARCHAR(4000))
	exec sp_executesql @cmd
END
ELSE
BEGIN -- Current Year 
	-- The generic from statement used in each insert
	SET @from = '
		FROM		
			Persons	 P
			INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
			INNER JOIN Products PR ON PR.ProductsID = PC.ProductsID
			INNER JOIN Options O ON O.OptionsID = PC.OptionsID
			INNER JOIN PersonSalaryValue PS ON PS.PersonsID = P.PersonsID
			INNER JOIN EmployersEvents EE ON EE.eeEventsID = PC.eeEventID
				AND EE.EmployersID = PC.EmployersID
			INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
			INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN Classes EC ON EC.eeClassID = P.eeClassID
				AND EC.EmployersID = P.EmployersID
			INNER JOIN EmployerPersonStatus EPS ON EPS.eePersonStatusID = P.eePersonStatusID
				AND EPS.EmployersID = P.EmployersID
			LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
				AND OC.OptionsID = O.OptionsID '

	-- Insert all elections for person for multi level product
	SET @cmd = CAST(@selectPersons + @from + @where + ' AND PR.eeProductTypeID = 11' AS NVARCHAR(4000))
	EXEC sp_executesql @cmd

	-- Set the level names for multi level products
	UPDATE 	t
	SET	MLPRODLEVEL1 = LevelName
	FROM 	#TEMP t
		INNER JOIN PersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID
		INNER JOIN OptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID
			AND plc.LevelFlag = ol.LevelFlag
	WHERE 	ol.LevelFlag = 1

	UPDATE 	t
	SET	MLPRODLEVEL2 = LevelName
	FROM 	#TEMP t
		INNER JOIN PersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID
		INNER JOIN OptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID
			AND plc.LevelFlag = ol.LevelFlag
	WHERE 	ol.LevelFlag = 2

	UPDATE 	t
	SET	MLPRODLEVEL3 = LevelName
	FROM 	#TEMP t
		INNER JOIN PersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID
		INNER JOIN OptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID
			AND plc.LevelFlag = ol.LevelFlag
	WHERE 	ol.LevelFlag = 3

	UPDATE 	t
	SET	MLPRODLEVEL4 = LevelName
	FROM 	#TEMP t
		INNER JOIN PersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID
		INNER JOIN OptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID
			AND plc.LevelFlag = ol.LevelFlag
	WHERE 	ol.LevelFlag = 4

	UPDATE 	t
	SET	MLPRODLEVEL5 = LevelName
	FROM 	#TEMP t
		INNER JOIN PersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID
		INNER JOIN OptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID
			AND plc.LevelFlag = ol.LevelFlag
	WHERE 	ol.LevelFlag = 5

	UPDATE 	t
	SET	MLPRODLEVEL6 = LevelName
	FROM 	#TEMP t
		INNER JOIN PersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID
		INNER JOIN OptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID
			AND plc.LevelFlag = ol.LevelFlag
	WHERE 	ol.LevelFlag = 6

	UPDATE 	t
	SET	MLPRODLEVEL7 = LevelName
	FROM 	#TEMP t
		INNER JOIN PersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID
		INNER JOIN OptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID
			AND plc.LevelFlag = ol.LevelFlag
	WHERE 	ol.LevelFlag = 7

	UPDATE 	t
	SET	MLPRODLEVEL8 = LevelName
	FROM 	#TEMP t
		INNER JOIN PersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID
		INNER JOIN OptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID
			AND plc.LevelFlag = ol.LevelFlag
	WHERE 	ol.LevelFlag = 8

	UPDATE 	t
	SET	MLPRODLEVEL9 = LevelName
	FROM 	#TEMP t
		INNER JOIN PersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID
		INNER JOIN OptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID
			AND plc.LevelFlag = ol.LevelFlag
	WHERE 	ol.LevelFlag = 9

	-- Insert the rest of the products for the person
	SET @cmd = CAST(@selectPersons + @from + @where + ' AND PR.eeProductTypeID != 11' AS NVARCHAR(4000))
	EXEC sp_executesql @cmd

	-- Insert the records for the dependents
	SET @cmd = CAST(@selectDependents + @from + '
		INNER JOIN Dependents D ON P.PersonsID = D.PersonsID
		INNER JOIN DependentCoverage DCH ON DCH.DependentsID = D.DependentsID
			AND DCH.PersonsCoverageID = PC.PersonsCoverageID
		INNER JOIN EmployerDependentRelation ED ON ED.eeDependentRelationID = D.eeDependentRelationID
			AND ED.EmployersID = P.EmployersID
		INNER JOIN eeDependentStatus DS ON DS.eeDependentStatusID = D.eeDependentStatusID ' +
		@where + ' AND  (DCH.CoverageEndDate >= GetDate() OR DCH.CoverageEndDate IS NULL) ' AS NVARCHAR(4000))
	EXEC sp_executesql @cmd

END
   
SELECT 	EESSN AS [EE SSN],
		EELASTNAME AS [LAST NAME],
		EEFIRSTNAME AS [FIRST NAME],
		EEMIDDLENAME AS [MIDDLE NAME],
		Convert (varchar, EEBIRTHDATE, 101) AS [BIRTH DATE],
		EEGENDER AS [GENDER],
		EESTATE AS [STATE],
		EEZIP AS [ZIP],
		EESTATUS AS [STATUS],
		EELOCATION AS [LOCATION],
		EECLASS AS [CLASS],
		Convert (varchar, EEHIREDATE, 101) AS [HIRE DATE],
		Convert (varchar, EETERMINATIONDATE, 101) AS [TERM DATE],
		Convert (varchar, EERETIREMENTDATE, 101) AS [RETIRE DATE],
		DEPSSN AS [DEP SSN],
		DEPLASTNAME AS [DEP LAST NAME],
		DEPFIRSTNAME AS [DEP FIRST NAME],
		DEPMIDDLENAME AS [DEP MIDDLE NAME],
		DEPRELATIONSHIP AS [DEP RELATIONSHIP],
		DEPSTATUS AS [DEPEND STATUS],
		Convert (varchar,DEPBIRTHDATE, 101) AS [DEP BIRTH DATE],
		DEPGENDER AS [DEP GENDER],
		Convert (varchar, EEEFFECTIVEDATE, 101) AS [EE EFFECTIVE],
		Convert (varchar, DEPEFFECTIVEDATE, 101) AS [DEP EFFECTIVE],
		Convert (varchar, EEASSIGNMENTDATE, 101) AS [EE DATE ELECTED],
		Convert (varchar, DEPASSIGNMENTDATE, 101) AS [DEP DATE ELECTED],
		PRODUCTNAME AS [PRODUCT],
		OPTIONNAME AS [OPTION NAME],
		COVERAGELEVEL AS [COVERAGE LEVEL],
		COVERAGEAMOUNT AS [COVERAGE AMOUNT],
		PENDINGAMOUNT AS [PENDING AMOUNT],
		GOALAMOUNT AS [GOAL AMOUNT],
		PAYPERIODCOST AS [PAY PERIOD COST],
		MONTHLYEECOST AS [MO. EE COST],
		MONTHLYERCOST AS [MO. ER COST],
		MONTHLYPREMIUM AS [MO. PREMIUM],
		Convert (varchar, EVENTDATE, 101) AS [EVENT DATE],
		EVENTNAME AS [EVENT NAME],
		CREDITS AS [CREDITS],
		ORIGINALVOLUME AS [ORG. VOLUME],
		VOLUMEAGE AS [REDUCTION AGE],
		SALARY1 AS [SALARY1],
		SALARY2 AS [SALARY2],
		SALARY3 AS [SALARY3],
		SALARY4 AS [SALARY4],
		SALARY5 AS [SALARY5],
		SALARY6 AS [SALARY6],
		SALARY7 AS [SALARY7],
		MLPRODLEVEL1 AS [OPT LEVEL-1],
		MLPRODLEVEL2 AS [OPT LEVEL-2],
		MLPRODLEVEL3 AS [OPT LEVEL-3],
		MLPRODLEVEL4 AS [OPT LEVEL-4],
		MLPRODLEVEL5 AS [OPT LEVEL-5],
		MLPRODLEVEL6 AS [OPT LEVEL-6],
		MLPRODLEVEL7 AS [OPT LEVEL-7],
		MLPRODLEVEL8 AS [OPT LEVEL-8],
		MLPRODLEVEL9 AS [OPT LEVEL-9],
		Address AS [ADDRESS],
		Address2 AS [ADDRESS2],
		HomePhone AS [HOME PHONE],
		PCPName1 AS [PCP Name 1],
		PCPName2 AS [PCP Name 2],
		City AS [CITY]
INTO	#RESULTS
FROM 	#TEMP
ORDER BY 	EELastName,EEFirstName,EEMiddleName, ProductName, PersonFlag desc	

DROP TABLE #TEMP

If (@ShowTerms = 1)
	SELECT * FROM #RESULTS ORDER BY [EE SSN], [LAST NAME], [FIRST NAME], [MIDDLE NAME]
Else
	SELECT R.* FROM #RESULTS R
		INNER JOIN PERSONS P ON R.[EE SSN]=P.SSN AND P.EMPLOYERSID = @EmployersID
	WHERE P.EEPERSONSTATUSID = 13 OR 
		(P.EEPERSONSTATUSID != 13 AND ([TERM DATE] IS NULL OR [TERM DATE] > getdate()))
	ORDER BY [EE SSN], [LAST NAME], [FIRST NAME], [MIDDLE NAME]

DROP TABLE #RESULTS

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

