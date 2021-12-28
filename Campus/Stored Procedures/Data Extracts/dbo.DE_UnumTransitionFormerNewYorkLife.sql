if exists (select * from sysobjects where id = object_id(N'[dbo].[DE_UnumTransitionFormerNewYorkLife]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[DE_UnumTransitionFormerNewYorkLife]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE [dbo].[DE_UnumTransitionFormerNewYorkLife]   
(@AdminID int , @EmployersID int, @GroupID int, @NextYear int)  
  
AS  

/********************************************************************************
FOR:		Unum Transition Former NewYork Life
CAMPUS VERSION: 7.7
DATE CREATED:	6/5/2013
AUTHOR: 	Subhash Darisipudi

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/

set nocount on

--Begin Test Data
--Declare @AdminID int , @EmployersID int, @GroupID int, @NextYear int
--Select @AdminID = 5503 , @EmployersID = 68, @GroupID = 34, @NextYear = 1
--End Test Data

DECLARE @cmd nvarchar(4000)
DECLARE @selectPersons varchar(1500)
DECLARE @from varchar(2000)
DECLARE @where varchar(1000)
DECLARE @PendingTable varchar(50)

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

SET NOCOUNT ON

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
			From 		' + ltrim(@PendingTable) + ' PP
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
		AND (PC.CoverageEndDate >= GetDate() OR PC.CoverageEndDate IS NULL)
AND PR.ProductsID = 2636 AND O.OptionsID = 9925'

IF @NextYear = 2 -- Process Next Year
BEGIN
	-- The generic From clause for next year.  Dependent insert appends extra tables to this from clause
	SET @from = '
		FROM
			Persons	P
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

	
	-- Get the rest of the products
	SET @cmd = CAST(@selectPersons + @from + @where + ' AND PR.eeProductTypeID != 11' AS NVARCHAR(4000))
	exec sp_executesql @cmd

END
ELSE
BEGIN -- Current Year 
	-- The generic from statement used in each insert
	SET @from = '
		FROM
			Persons	P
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

	-- Insert the rest of the products for the person
	SET @cmd = CAST(@selectPersons + @from + @where + ' AND PR.eeProductTypeID != 11' AS NVARCHAR(4000))
	EXEC sp_executesql @cmd

END
   
SET NOCOUNT OFF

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
		Convert (varchar, EEEFFECTIVEDATE, 101) AS [EE EFFECTIVE],
		Convert (varchar, EEASSIGNMENTDATE, 101) AS [EE DATE ELECTED],
		PRODUCTNAME AS [PRODUCT],
		OPTIONNAME AS [OPTION NAME],
		COVERAGELEVEL AS [COVERAGE LEVEL],
		COVERAGEAMOUNT AS [COVERAGE AMOUNT],
		PENDINGAMOUNT AS [PENDING EOI AMOUNT],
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
		o1.orgfieldvalue as [ORG_FIELD1], 
		o2.orgfieldvalue as [ORG_FIELD2], 
		o3.orgfieldvalue as [ORG_FIELD3], 
		o4.orgfieldvalue as [ORG_FIELD4], 
		o5.orgfieldvalue as [ORG_FIELD5], 
		o6.orgfieldvalue as [ORG_FIELD6], 
		o7.orgfieldvalue as [ORG_FIELD7], 
		o8.orgfieldvalue as [ORG_FIELD8], 
		o9.orgfieldvalue as [ORG_FIELD9], 
		Pod.OrgDate1 as [ORG_DATE1], 
		Pod.OrgDate2 as [ORG_DATE2], 
		Pod.OrgDate3 as [ORG_DATE3], 
		Pod.OrgDate4 as [ORG_DATE4], 
		Pod.OrgDate5 as [ORG_DATE5],
		T.Address AS [ADDRESS],
		T.Address2 AS [ADDRESS2],
		T.HomePhone AS [HOME PHONE],
		T.PCPName1 AS [PCP Name 1],
		T.PCPName2 AS [PCP Name 2],
		T.City AS [City]
INTO	#RESULTS
FROM 	#TEMP T
		left outer join PersonOrgDateValue Pod on Pod.personsid = T.personsid
		left outer join PersonOrgValue Pov on Pov.personsid = T.personsid
		left outer join OrgFieldsValues o1 on o1.Orgfieldid = Pov.Orgfield1ID
		left outer join OrgFieldsValues o2 on o2.Orgfieldid = Pov.Orgfield2ID
		left outer join OrgFieldsValues o3 on o3.Orgfieldid = Pov.Orgfield3ID
		left outer join OrgFieldsValues o4 on o4.Orgfieldid = Pov.Orgfield4ID
		left outer join OrgFieldsValues o5 on o5.Orgfieldid = Pov.Orgfield5ID
		left outer join OrgFieldsValues o6 on o6.Orgfieldid = Pov.Orgfield6ID
		left outer join OrgFieldsValues o7 on o7.Orgfieldid = Pov.Orgfield7ID
		left outer join OrgFieldsValues o8 on o8.Orgfieldid = Pov.Orgfield8ID
		left outer join OrgFieldsValues o9 on o9.Orgfieldid = Pov.Orgfield9ID
ORDER BY 	EESSN, EELastName,EEFirstName,EEMiddleName

DROP TABLE #TEMP

SELECT R.* FROM #RESULTS R
	INNER JOIN PERSONS P ON R.[EE SSN]=P.SSN AND P.EMPLOYERSID = @EmployersID
WHERE (P.EEPERSONSTATUSID in (3,4,14) AND ([TERM DATE] IS NULL OR [TERM DATE] > getdate()))
ORDER BY [EE SSN], [LAST NAME], [FIRST NAME], [MIDDLE NAME]

DROP TABLE #RESULTS


SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO