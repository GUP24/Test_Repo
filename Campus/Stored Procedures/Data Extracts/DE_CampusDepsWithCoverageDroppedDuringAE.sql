if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[DE_CampusDepsWithCoverageDroppedDuringAE]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[DE_CampusDepsWithCoverageDroppedDuringAE]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


/**************************************************************************************************
FOR:		DE_CampusDepsWithCoverageDroppedDuringAE
CAMPUS VERSION:	5.5 
DATE CREATED:	[Date] 
AUTHOR: 	[Al LaMontagne]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
8/27/2004	Carlis Knight	Removed the temporary table from the query
___________________________________________________________________________________________________
***************************************************************************************************/


CREATE PROCEDURE dbo.DE_CampusDepsWithCoverageDroppedDuringAE 
(@AdminID int , @EmployersID int, @GroupID int)

AS

--Begin Test Data
--Declare @AdminID int , @EmployersID int
--Select @AdminID = 122 , @EmployersID = 26
--End Test Data

SET NOCOUNT ON

SELECT	P.SSN AS [EE SSN],
	P.LastName AS [LAST NAME],
	P.FirstName AS [FIRST NAME],
	P.MiddleName AS [MIDDLE NAME],
	EPS.PersonStatusName AS [STATUS],
	Convert (varchar, P.HireDate, 101) AS [HIRE DATE],
	Convert (varchar, P.TerminationDate, 101) AS [TERM DATE],
	Convert (varchar, P.RetirementDate, 101) AS [RETIRE DATE],
	Convert (varchar, P.LeaveOfAbsenceDate, 101) AS [LOA DATE],
	Convert (varchar, P.LTDDate, 101) AS [LTD DATE],
	NYPR.ProductName AS [NY PRODUCT],
	NYO.OptionName AS [NY OPTION],
	NYOC.CoverageName AS [NY COVERAGE LEVEL],
	D.SSN AS [DEP SSN],
	D.LastName AS [DEP LAST NAME],
	D.FirstName AS [DEP FIRST NAME],
	D.MiddleName AS [DEP MIDDLE NAME],
	CASE D.IsBeneficiary
		WHEN	'1' THEN 'Beneficiary'
		WHEN	'2' THEN 'Dependent'
		WHEN	'3' THEN 'Both'
		ELSE 	'None'
	END AS [DEPEND/BENE],
	CASE D.eeGenderID 
		WHEN '1' THEN 'M'
		WHEN '2' THEN 'F'
		ELSE 'U'
	END AS [GENDER],
	Convert (varchar,D.DateOfBirth, 101) AS [BIRTH DATE],	
	ED.RelationShipName AS [RELATIONSHIP],
	CASE D.eeDependentStatusID
		WHEN	'2' THEN 'Handicap'
		WHEN	'3' THEN 'Student'
		WHEN	'4' THEN 'Handicap-Student'
		ELSE 	NULL
	END AS [DEP. STATUS],
	CASE D.SameAddressAsPerson 
		WHEN "0" THEN D.Address
		ELSE P.Address
	END AS [ADDRESS1],
	CASE D.SameAddressAsPerson 
		WHEN "0" THEN D.Address2
		ELSE P.Address2
	END AS [ADDRESS2],
	CASE D.SameAddressAsPerson 
		WHEN "0" THEN D.City
		ELSE P.City
	END AS [CITY],
	CASE D.SameAddressAsPerson 
		WHEN "0" THEN D.State
		ELSE P.State
	END AS [STATE],
	CASE D.SameAddressAsPerson 
		WHEN "0" THEN D.Zip
		ELSE P.Zip	
	END AS [ZIP CODE],
	CASE D.SameAddressAsPerson 
		WHEN "0" THEN D.HomePhone
		ELSE P.HomePhone
	END AS [HOME PHONE],
	CASE D.SameAddressAsPerson 
		WHEN "0" THEN D.WorkPhone
		ELSE P.WorkPhone
	END AS [WORK PHONE],
	PR.ProductName AS [PRODUCT],
	O.OptionName AS [OPTION],
	Convert (varchar, DCH.CoverageChangeDate, 101) AS [DEP EFFECTIVE]
FROM 
	Persons P 
	INNER JOIN PersonCoverage PC ON PC.PersonsID = P.PersonsID
		AND PC.EmployersID = P.EmployersID
	INNER JOIN Dependents D ON P.PersonsID = D.PersonsID
	INNER JOIN DependentCoverage DCH ON DCH.DependentsID = D.DependentsID
		AND DCH.PersonsCoverageID = PC.PersonsCoverageID
	INNER JOIN EmployerDependentRelation ED ON ED.eeDependentRelationID = D.eeDependentRelationID
		AND ED.EmployersID = P.EmployersID
	INNER JOIN eeDependentStatus DS ON DS.eeDependentStatusID = D.eeDependentStatusID
	INNER JOIN Products PR ON PR.ProductsID = PC.ProductsID
		AND PR.EmployersID = PC.EmployersID
	INNER JOIN Options O ON O.OptionsID = PC.OptionsID
		AND O.ProductsID = PC.ProductsID
		AND O.EmployersID = PC.EmployersID
	INNER JOIN EmployersLocation EL ON EL.EmployersID = P.EmployersID
		AND EL.EmployersLocationID = P.EmployersLocationID
	INNER JOIN Classes EC ON EC.eeClassID = P.eeClassID
		AND EC.EmployersID = P.EmployersID
	INNER JOIN EmployerPersonStatus EPS ON EPS.eePersonStatusID = P.eePersonStatusID
		AND EPS.EmployersID = P.EmployersID
	INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		AND EA.EmployersID = P.EmployersID
	LEFT OUTER JOIN NextYearPersonCoverage NYPC ON NYPC.PersonsID = P.PersonsID
		AND NYPC.ProductsID = PC.ProductsID
	LEFT OUTER JOIN NextYearProducts NYPR ON NYPR.ProductsID = NYPC.ProductsID
		AND NYPR.EmployersID = NYPC.EmployersID
	LEFT OUTER JOIN NextYearOptions NYO ON NYO.ProductsID = NYPC.ProductsID
		AND NYO.OptionsID = NYPC.OptionsID
		AND NYO.EmployersID = NYPC.EmployersID
	LEFT OUTER JOIN NextYearOptionsCvgLevels NYOC ON NYOC.eeCoverageLevelsID = NYPC.eeCoverageLevelsID
		AND NYOC.OptionsID = NYPC.OptionsID
		AND NYOC.EmployersID = NYPC.EmployersID  
	LEFT OUTER JOIN NextYearDependentCoverage NYDCH ON NYDCH.DependentsID = D.DependentsID
		AND NYDCH.PersonsCoverageID = NYPC.PersonsCoverageID
WHERE		
	EA.AdministrationID = @AdminID
	AND P.EmployersID = @EmployersID	
	AND DCH.CoverageEndDate IS NULL
	AND NYDCH.CoverageChangeDate IS NULL

SET NOCOUNT OFF

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO
