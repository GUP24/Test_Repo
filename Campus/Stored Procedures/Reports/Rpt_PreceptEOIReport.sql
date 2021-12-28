if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_PreceptEOIReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_PreceptEOIReport]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



/**************************************************************************************************
FOR:		Rpt_PreceptEOIReport
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[02/26/2003] 
AUTHOR: 	[JChospail]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
8/30/2002	Jchospail	ttweb 2399
4/22/2003	sdarisipudi	Changed to V5.0
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_PreceptEOIReport 
(@AdministrationID int,@EmployersID int, @GroupID int)
WITH ENCRYPTION
AS

SELECT 
		Persons.LastName ,
		Persons.FirstName ,
		Persons.MiddleName ,
		Persons.SSN AS [Employee SSN],
		Persons.DateOfBirth AS DOB,
		CASE Persons.eeGenderID 
			WHEN '1' THEN 'M'
			WHEN '2' THEN 'F'
		END AS Gender,
		Persons.State,
		Persons.Zip,
		PS.Salary1Value,
		PS.Salary2Value,
		Products.ProductName AS Benefit,
		Options.OptionName,
		PC.Volume AS [Current Amount],
		PendingPersCoverage.Volume  AS [Pending Amount],
		PC.CoverageChangeDate AS [Coverage Effective Date],
		PendingPersCoverage.CoverageChangeDate  AS [Pending Coverage Effective Date],
		CASE PC.TaxFlag 
			WHEN '1' THEN ISNULL(PC.MonthlyCostPre,0)
			 ELSE ISNULL(PC.MonthlyCostPost,0)
		END AS [Employee Monthly Cost],
		CASE PendingPersCoverage.TaxFlag 
			WHEN '1' THEN ISNULL(PendingPersCoverage.MonthlyCostPre,0)
			 ELSE ISNULL(PendingPersCoverage.MonthlyCostPost,0)
		END AS [Pending Employee Monthly Cost],						
		Employers.Name AS CompanyName

FROM 		Persons INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
		INNER JOIN Employers ON Employers.EmployersID = Persons.EmployersID
		INNER JOIN PendingPersCoverage ON Persons.PersonsID = PendingPersCoverage.PersonsID 
		INNER JOIN Products ON Products.ProductsID = PendingPersCoverage.ProductsID
		INNER JOIN Options ON Options.OptionsID = PendingPersCoverage.OptionsID
		INNER JOIN eeEvents ON eeEvents.eeEventsID = PendingPersCoverage.eeEventID
		LEFT JOIN PersonSalaryValue PS ON PS.PersonsID = Persons.PersonsID
		LEFT JOIN PersonCoverage PC ON Persons.PersonsID = PC.PersonsID 
		AND PendingPersCoverage.PersonsCoverageID = PC.PersonsCoverageID
WHERE 	EmpLocationAdmin.AdministrationID = @AdministrationID
	 	AND Persons.EmployersID = @EmployersID
		AND PendingPersCoverage.eeApprovalFlagID = 2  --  Not approved/rejected
		AND PendingPersCoverage.CoverageChangeDate <= GetDate() 
		AND (PendingPersCoverage.CoverageEndDate >= GetDate() OR PendingPersCoverage.CoverageEndDate IS NULL) -- ttweb 2399
	 	

















GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_PreceptEOIReport]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_PreceptEOIReport]  TO [Campus_Reports]
GO
