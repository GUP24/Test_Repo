
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



/**************************************************************************************************
FOR:		DE_CampusCensusWithoutTerms
CAMPUS VERSION:	5.5 
DATE CREATED:	[04/29/2004] 
AUTHOR: 	[Al LaMontagne]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
4/29/2004	Al LaMontagne	Created
8/18/2004	Carlis Knight	Broke up DE_CampusCensus into 2 de's for terms and without terms
9/01/2009	Subhash			Add OrgValues & Org Dates to the Data Extract QC# 6551
***************************************************************************************************/


CREATE PROCEDURE stage.DE_CampusCensusWithoutTerms 
(@AdminID int, @EmployersID int, @GroupID int)

AS

SELECT	P.LastName AS [Last Name],
	P.FirstName AS [First Name],
	P.MiddleName AS [Middle Name],
	CASE P.eeGenderID 
		WHEN "1" THEN "M"
		WHEN "2" THEN "F"
		ELSE "U"
	END AS Gender,
	P.SSN AS [SSN],
	Convert(varchar, P.DateOfBirth, 101) AS [Birth Date],	
	EM.MaritalStatusName AS [Marital Status],	
	P.Address AS [Address1],
	P.Address2 AS [Address2],
	P.City AS [City],
	P.State AS [State],
	P.Zip AS [Zip],
	P.HomePhone AS [Home Phone],
	EPS.PersonStatusName AS [Person Status],
	Convert(varchar, P.HireDate, 101) AS [Hire Date],
	Convert(varchar, P.AdjustedHireDate, 101) AS [Adj Hire Date],
	Convert(varchar, P.ClassDate, 101) AS [Class Date],
	Convert(varchar, P.TerminationDate, 101) AS [Termination Date],
	Convert(varchar, P.RetirementDate, 101) AS [Retire Date],
	Convert(varchar, P.LeaveOfAbsenceDate, 101) AS [LOA Date],
	Convert(varchar, P.LTDDate, 101) AS [LTD Date],
	EC.ClassName AS [Class],
	EL.Name AS [Location],
	P.Title AS [Title],
	P.Department AS [Department],
	P.Email AS [Email],
	CASE P.HandicapStatus 
		WHEN "0" THEN "Not Handicap"
		WHEN "1" THEN "Handicap"
		ELSE "Unknown"
	END AS [Handicap],
	PC.PayCycleName AS [Pay Cycle],
	PS.Salary1Value AS Salary1,
	PS.Salary2Value AS Salary2,
	PS.Salary3Value AS Salary3,
	PS.Salary4Value AS Salary4,
	PS.Salary5Value AS Salary5,
	PS.Salary6Value AS Salary6,
	PS.Salary7Value AS Salary7,
	PI.InfoField1 AS Info1,
	PI.InfoField2 AS Info2,
	PI.InfoField3 AS Info3,
	PI.InfoField4 AS Info4,
	PI.InfoField5 AS Info5,
	PI.InfoField6 AS Info6,
	PI.InfoField7 AS Info7,
	PI.InfoField8 AS Info8,
	OFV1.OrgFieldValue AS OrgField1,
	OFV2.OrgFieldValue AS OrgField2,
	OFV3.OrgFieldValue AS OrgField3,
	OFV4.OrgFieldValue AS OrgField4,
	OFV5.OrgFieldValue AS OrgField5,
	OFV6.OrgFieldValue AS OrgField6,
	OFV7.OrgFieldValue AS OrgField7,
	OFV8.OrgFieldValue AS OrgField8,
	OFV9.OrgFieldValue AS OrgField9,
	Convert(varchar, POD.OrgDate1,101) AS OrgDate1,
	Convert(varchar, POD.OrgDate2,101) AS OrgDate2,
	Convert(varchar, POD.OrgDate3,101) AS OrgDate3,
	Convert(varchar, POD.OrgDate4,101) AS OrgDate4,
	Convert(varchar, POD.OrgDate5,101) AS OrgDate5
FROM	Persons	 P
	INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
	INNER JOIN EmployerPersonStatus EPS ON EPS.eePersonStatusID = P.eePersonStatusID
		AND EPS.EmployersID = P.EmployersID
	INNER JOIN Classes EC ON EC.eeClassID = P.eeClassID
		AND EC.EmployersID = P.EmployersID
	INNER JOIN eeMaritalStatus EM ON EM.eeMaritalStatusID = P.eeMaritalStatusID
	INNER JOIN EmployersLocation EL ON EL.EmployersID = P.EmployersID
		AND EL.EmployersLocationID = P.EmployersLocationID
	INNER JOIN PayCycle PC ON PC.EmployersID = P.EmployersID
		AND PC.PayCycleID = P.PayCycleID 
	LEFT OUTER  JOIN PersonSalaryValue PS ON PS.PersonsID = P.PersonsID
	LEFT OUTER  JOIN PersonInfoValue PI ON PI.PersonsID = P.PersonsID
	LEFT OUTER JOIN (PersonOrgValue POV 
					LEFT JOIN OrgFieldsValues OFV1 ON POV.OrgField1ID = OFV1.OrgFieldID
					LEFT JOIN OrgFieldsValues OFV2 ON POV.OrgField2ID = OFV2.OrgFieldID
					LEFT JOIN OrgFieldsValues OFV3 ON POV.OrgField3ID = OFV3.OrgFieldID
					LEFT JOIN OrgFieldsValues OFV4 ON POV.OrgField4ID = OFV4.OrgFieldID
					LEFT JOIN OrgFieldsValues OFV5 ON POV.OrgField5ID = OFV5.OrgFieldID
					LEFT JOIN OrgFieldsValues OFV6 ON POV.OrgField6ID = OFV6.OrgFieldID
					LEFT JOIN OrgFieldsValues OFV7 ON POV.OrgField7ID = OFV7.OrgFieldID
					LEFT JOIN OrgFieldsValues OFV8 ON POV.OrgField8ID = OFV8.OrgFieldID
					LEFT JOIN OrgFieldsValues OFV9 ON POV.OrgField9ID = OFV9.OrgFieldID
					)ON POV.PersonsID = P.PersonsID
	LEFT OUTER JOIN PersonOrgDateValue POD ON POD.PersonsID = P.PersonsID
WHERE	EA.AdministrationID = @AdminID 
	AND P.EmployersID = @EmployersID	
	AND P.TerminationDate IS NULL 
ORDER BY P.LastName, P.FirstName, P.MiddleName 

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO
