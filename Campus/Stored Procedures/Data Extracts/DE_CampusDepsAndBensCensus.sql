/**************************************************************************************************
FOR:		DE_CampusDepsAndBensCensus
CAMPUS VERSION:	5.5 
DATE CREATED:	[06/23/2004] 
AUTHOR: 	[Al LaMontagne]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
6/23/2004	Al LaMontagne	Created
8/18/2004	Carlis Knight	TD #1352 - Change SSN column heading to DEP SSN and Status to DEP STATUS
				Also removed dynamic query structure and tweaked the FROM clause
				to not include extra join criteria such as employersID in dependents
				table join to persons table.
***************************************************************************************************/

CREATE PROCEDURE stage.DE_CampusDepsAndBensCensus 
(@AdminID int, @EmployersID int, @ShowTerms int)

AS

SELECT	P.SSN AS [EE SSN],	
		P.LastName AS [EE LAST NAME],
		P.FirstName AS [EE FIRST NAME],
		P.MiddleName AS [EE MIDDLE NAME],
		EPS.PersonStatusName AS [EMPLOYEE STATUS],
		EC.ClassName AS [CLASS],
		EL.Name AS [LOCATION],
		Convert(varchar, P.HireDate, 101) AS [HIRE DATE],
		Convert(varchar, P.TerminationDate, 101) AS [TERMINATION DATE],
		Convert(varchar, P.RetirementDate, 101) AS [RETIRE DATE],
		Convert(varchar, P.LeaveOfAbsenceDate, 101) AS [LOA DATE],
		Convert(varchar, P.LTDDate, 101) AS [LTD DATE],
		D.SSN AS [DEP SSN],
		D.LastName AS [LAST NAME],
		D.FirstName AS [FIRST NAME],
		D.MiddleName AS [MIDDLE NAME],
		CASE D.IsBeneficiary 
			WHEN '1' THEN 'Beneficiary'
			WHEN '2' THEN 'Dependent'
			WHEN '3' THEN 'Both'
			WHEN '4' THEN 'None'
			ELSE 'Unknown'
		END AS [DEPEND/BEN],
		CASE D.eeGenderID 
			WHEN '1' THEN 'M'
			WHEN '2' THEN 'F'
			ELSE 'U'
		END AS [GENDER],
		Convert(varchar, D.DateOfBirth, 101) AS [BIRTH DATE],
		ED.RelationShipName AS [RELATIONSHIP],
		CASE D.eeDependentStatusID
			WHEN	'2' THEN 'Handicap'
			WHEN	'3' THEN 'Student'
			WHEN	'4' THEN 'Handicap-Student'
			ELSE 	NULL
		END AS [DEP STATUS],
		CASE D.SameAddressAsPerson 
			WHEN '0' THEN D.Address
			ELSE P.Address
		END AS [ADDRESS],
		CASE D.SameAddressAsPerson 
			WHEN '0' THEN D.Address2
			ELSE P.Address2
		END AS [ADDRESS2],
		CASE D.SameAddressAsPerson 
			WHEN '0' THEN D.City
			ELSE P.City
		END AS [CITY],
		CASE D.SameAddressAsPerson 
			WHEN '0' THEN D.State
			ELSE P.State
		END AS [STATE],
		CASE D.SameAddressAsPerson 
			WHEN '0' THEN D.Zip
			ELSE P.Zip	
		END AS [ZIP CODE],
		CASE D.SameAddressAsPerson 
			WHEN '0' THEN D.HomePhone
			ELSE P.HomePhone
		END AS [HOME PHONE],
		CASE D.SameAddressAsPerson 
			WHEN '0' THEN D.WorkPhone
			ELSE P.WorkPhone
		END AS [WORK PHONE]
INTO	#RESULTS
FROM	Persons	 P  
		INNER JOIN Dependents D ON D.PersonsID = P.PersonsID
		INNER JOIN EmployerPersonStatus EPS ON EPS.eePersonStatusID = P.eePersonStatusID
			AND EPS.EmployersID = P.EmployersID
		INNER JOIN Classes EC ON EC.eeClassID = P.eeClassID
			AND EC.EmployersID = P.EmployersID
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
			AND EA.EmployersID = P.EmployersID
		INNER JOIN eeDependentRelation ED ON D.eeDependentRelationID = ED.eeDependentRelationID
WHERE	EA.AdministrationID = @AdminID AND P.EmployersID = @EmployersID	
ORDER BY P.LastName, P.FirstName, P.MiddleName 

If (@ShowTerms = 1)
	SELECT * FROM #RESULTS
Else
	SELECT * FROM #RESULTS WHERE [TERMINATION DATE] IS NULL OR [TERMINATION DATE] > getdate()

DROP TABLE #RESULTS

