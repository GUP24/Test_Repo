if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_FSAandCERAGrandTotal]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_FSAandCERAGrandTotal]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


/********************************************************************************
*								*	     
*	CREATED BY:     Wil Wong				*
*								*
*	DATE:		12/7/01			            	*
*								*
*	VERSION:  	1.1 (Last revised on 7/18/02)		*
*								*
*	DATABASE:	4.5					*	
*								*
*	PURPOSE:  	Display ASO fees for FSA and CERA	*
*			plans					*
*								*
********************************************************************************/
/********* MODIFICATION HISTORY*******/	

-- Modified By Jchospail on 7/18/2002
-- Incorporate changes for version 4.5
-- Added EmployersID and GroupID parameters to the stored procedure. OrgField Values come from PersonOrgValue instead of Persons table.

-- Modified by Jchospail on 8/7/2002
-- LEFT JOIN with PersonOrgValue  tables and again LEFT JOIN with orgvalue table 

-- Modified by pphillips on 12/15/2003
-- Per TTWEB #5047, Change Fee of FSA to 3.75 and remove products "Parking FSA" and "Transportation FSA"

CREATE PROCEDURE dbo.Rpt_FSAandCERAGrandTotal 
(@AdministrationID int, @RunDate DateTime,@EmployersID int,@GroupID int) 
WITH ENCRYPTION
AS

SET NOCOUNT ON

IF @RunDate IS NULL
 SET @RunDate = GetDate()

SELECT  DISTINCT	'Group1' AS GroupID, 
  			EmployersLocation.EmployerKey AS Location,
  			OrgFieldsValues.OrgFieldValue AS AccountGroup,
 			Products.ProductName, 
 			COUNT(PC.PersonsCoverageID) AS CoverageCount,
			CAST(3.75 AS MONEY) AS Fee,
			CAST(3.75 AS MONEY) * COUNT(PC.PersonsCoverageID) AS TotalCost 
INTO #Group
FROM   		(Persons INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
			 INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
			--INNER JOIN OrgFieldsValues ON Persons.OrgField3ID = OrgFieldsValues.OrgFieldID) INNER JOIN
			--INNER JOIN PersonOrgValue PO ON PO.PersonsID = Persons.PersonsID
			--INNER JOIN OrgFieldsValues ON PO.OrgField3ID = OrgFieldsValues.OrgFieldID) 
			INNER JOIN
			 (PersonCoverage PC INNER JOIN Products ON Products.ProductsID = PC.ProductsID INNER JOIN Options ON PC.OptionsID = Options.OptionsID) ON Persons.PersonsID = PC.PersonsID
			LEFT JOIN PersonOrgValue PO ON PO.PersonsID = Persons.PersonsID
			LEFT JOIN OrgFieldsValues ON PO.OrgField3ID = OrgFieldsValues.OrgFieldID) 
WHERE 		(PC.CoverageEndDate IS NULL OR PC.CoverageEndDate >= @RunDate) 
			AND PC.CoverageChangeDate <=  @RunDate -- jchospail 4/29/2002
			--AND PC.OptionsID NOT IN (69,71)  --  Does not count those that have declined coverage jchospail 4/20/02
		              AND Options.OptOutFlag = 0    -- Don't count those that have opt out ... the above line doesn't work on all servers (kbeke 4/2/02)
			AND EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
			AND Products.EmployerKey IN (17,18)  --  Product is "Health Care Flexible Spending Account" and "Dependent Care Flexible Spending Account" jchospail 4/20/02
			AND Persons.EmployersID = @EmployersID --Only count coverages for the specified employer

GROUP BY 		EmployersLocation.EmployerKey, 
			OrgFieldsValues.OrgFieldValue, 
			Persons.EmployersLocationID,
			Products.ProductName,  
			PC.ProductsID,
			EmpLocationAdmin.AdministrationID

/*
INSERT INTO #Group

SELECT  DISTINCT 	'Group2', 
			EmployersLocation.EmployerKey AS Location,
			OrgFieldsValues.OrgFieldValue AS AccountGroup,
			Products.ProductName, 
			COUNT(PC.PersonsCoverageID) AS CoverageCount,
			CAST(5.25 AS MONEY) AS Fee,
			CAST(5.25 AS MONEY) * COUNT(PC.PersonsCoverageID) AS TotalCost 

FROM 			(Persons  INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
			  INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
			 --INNER JOIN PersonOrgValue PO ON PO.PersonsID = Persons.PersonsID	
			 --LEFT JOIN OrgFieldsValues ON Persons.OrgField3ID = OrgFieldsValues.OrgFieldID) INNER JOIN
			 --LEFT JOIN OrgFieldsValues ON PO.OrgField3ID = OrgFieldsValues.OrgFieldID) 
			 INNER JOIN  		
			 (PersonCoverage PC INNER JOIN Products ON Products.ProductsID = PC.ProductsID INNER JOIN Options ON PC.OptionsID = Options.OptionsID) ON Persons.PersonsID = PC.PersonsID
			 LEFT JOIN PersonOrgValue PO ON PO.PersonsID = Persons.PersonsID	
			 LEFT JOIN OrgFieldsValues ON PO.OrgField3ID = OrgFieldsValues.OrgFieldID) 
WHERE 		 
			(PC.CoverageEndDate IS NULL OR PC.CoverageEndDate >= @RunDate)   
		   	 AND PC.CoverageChangeDate <=  @RunDate -- jchospail 4/29/2002
			--AND PC.OptionsID NOT IN (36,72)  --  Does not count those that have declined coverage jchospail 4/20/02
		              AND Options.OptOutFlag = 0    -- Don't count those that have opt out ... the above line doesn't work on all servers (kbeke 4/2/02)
		   	AND EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
			AND Products.EmployerKey IN (19,20)  --   Product is "Parking Reimbursement Account" and "Mass Transit Reimbursement Account" jchospail 4/20/02
			AND Persons.EmployersID = @EmployersID --Only count coverages for the specified employer

 GROUP BY  		EmployersLocation.EmployerKey, 
			OrgFieldsValues.OrgFieldValue, 
			Persons.EmployersLocationID,
			Products.ProductName,  
			PC.ProductsID,
			EmpLocationAdmin.AdministrationID

*/
SET NOCOUNT OFF

SELECT   		#Group.ProductName,
			SUM(#Group.CoverageCount) AS CoverageCount,
			#Group.Fee,
			SUM(#Group.TotalCost) AS TotalCost 
FROM  #Group
GROUP BY  		#Group.ProductName,
			#Group.Fee

ORDER BY		#Group.ProductName

DROP TABLE #Group












GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_FSAandCERAGrandTotal]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_FSAandCERAGrandTotal]  TO [Campus_Reports]
GO

