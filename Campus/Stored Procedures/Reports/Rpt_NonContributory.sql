if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_NonContributory]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_NonContributory]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


/**************************************************************************************************
FOR:		PLIC Non Contributory Report
CAMPUS VERSION:	4.0 
DATE CREATED:	[12/7/01] 
AUTHOR: 	[Wil Wong]
VERSION:	1.0 (Last Revised On 7/18/02; DB:4.5)
DESCRIPTION:	Summary by Account Group of Company paid (1 x Salary to $50,000) for those in eligible benefit class
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
07/18/2002	Jchospail	Incorporate changes for version 4.5
				Added EmployersID and GroupID parameters to the stored procedure. OrgField Values come from PersonOrgValue instead of Persons table. 
				Also Salary2 comes from the PersonSalaryValue table instead of Persons table
08/07/2002	Jchospail	LEFT JOIN with PersonOrgValue and PersonSalaryValue tables and again LEFT JOIN with orgvalue table 
08/08/2002	Jchospail	ttweb 2168
07/11/2002	PaulPhillips	fee changed from 0.151 to 0.123 as per spec V1.2
08/28/2003	sdarisipudi	Benefit records eliminated for terminated person and coverage not ended #4521
10/01/2003	sdarisipudi	fee changed from 0.123 to 0.098 for the clients request #5048; (this change is for next year**)
06/15/2004	cknight		Ver 1.4  Change sorting/grouping by Location and CLASS not by Location and Accounting Code
				Simplify the logic for calculate non-contrib. volume.
***************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_NonContributory (@RunDate DateTime, @AdministrationID int, @EmployersID int, @GroupID int)  

AS

--Declare @RunDate DateTime, @AdministrationID int, @EmployersID int, @GroupID int
--Select @RunDate = '6/15/2004', @AdministrationID = 24, @EmployersID = 4, @GroupID = 4

SET NOCOUNT ON

IF @RunDate IS NULL
	SET @RunDate = GETDATE()

SELECT 	DISTINCT EmployersLocation.Name  AS AccountGroup,
		SUM(CASE 	WHEN (PS.Salary2Value > 50000) THEN 50000
			ELSE (ROUND(IsNull(PS.Salary2Value,0) + 499.99,-3)) -- This causes it to round up
		END) AS Volume,

		SUM(((CASE 	WHEN (PS.Salary2Value > 50000) THEN 50000
			ELSE (ROUND(IsNull(PS.Salary2Value,0) + 499.99,-3)) -- This causes it to round up
		END) / 1000) * 0.098) AS CostofNonContrib,

		COUNT(PC.PersonsCoverageID) AS CoverageCount,
		ClassName	
		
FROM 		Persons 	
		INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
		INNER JOIN Classes ON Classes.eeClassID = Persons.eeClassID  AND Classes.EmployersID = Persons.EmployersID
		INNER JOIN PersonCoverage PC ON Persons.PersonsID = PC.PersonsID
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID 
		INNER JOIN Options ON Options.OptionsID = PC.OptionsID
		LEFT JOIN PersonSalaryValue PS ON Persons.PersonsID = PS.PersonsID
	
WHERE 	EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND (PC.CoverageEndDate IS NULL OR PC.CoverageEndDate >= @RunDate)
		AND PC.CoverageChangeDate <=  @RunDate -- jchospail 4/29/2002
		AND Products.EmployerKey = '13'  -- Product is "Group Life"
		AND Classes.EmployerKey IN ('1','2','4','8','9') --  Class is "Full Time Employees", "Part Time Employees - Subsidized", "Agents", "LTD-Regular", "LTD-Medicare"
		AND Persons.EmployersID = @EmployersID -- Only count coverages for the specific employer
		AND NOT (Persons.TerminationDate is NOT NULL AND PC.CoverageEndDate IS NULL) -- #4521, SD, 8/28/03
		AND Options.EmployerKey != '8'
		
GROUP BY 	EmployersLocation.Name,ClassName
	
ORDER BY 	AccountGroup

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

