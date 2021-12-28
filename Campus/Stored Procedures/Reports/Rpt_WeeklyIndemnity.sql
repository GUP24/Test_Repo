if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_WeeklyIndemnity]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_WeeklyIndemnity]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


/********************************************************************************
*								*	     
*	CREATED BY:     Wil Wong				*
*								*
*	DATE:		12/6/01			            	*
*								*
*	VERSION:	1.0 (Last Revised On 7/18/02)		*
*								*
*	DATABASE:	4.5					*	
*								*
*	PURPOSE:  	Calculate the monthly fee for the 		*	
*			Weekly Indemnity Benefit		*
*								*
********************************************************************************/

/********* MODIFICATION HISTORY*******/	

-- Modified By Jchospail on 7/18/2002
-- Incorporate changes for version 4.5

CREATE PROCEDURE dbo.Rpt_WeeklyIndemnity (@AdministrationID int, @RunDate DateTime, @EmployersID int, @GroupID int) AS

IF @RunDate IS NULL
	SET @RunDate = GetDate()

SELECT 	COUNT(PC.PersonsCoverageID) AS CoveredAgents, 
		CAST(4.15 AS MONEY) AS PEPM,
		CAST(4.15 AS MONEY) * COUNT(PC.PersonsCoverageID) AS WIFee

FROM Persons 	INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
		INNER JOIN PersonCoverage PC ON Persons.PersonsID = PC.PersonsID
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID AND Products.EmployersID = PC.EmployersID
		INNER JOIN Options ON Options.ProductsID = Products.ProductsID AND Options.OptionsID = PC.OptionsID AND Options.EmployersID = PC.EmployersID


WHERE	 (PC.CoverageEndDate IS NULL OR PC.CoverageEndDate >= @RunDate)
	  	AND PC.CoverageChangeDate <= @RunDate --jchospail 4/29/2002
		AND EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND Products.EmployerKey = '5'  --  Product is "Weekly Indemnity" 
		AND Options.OptOutFlag <> 1
		AND Persons.EmployersID = @EmployersID

GROUP BY 	PC.ProductsID,
		EmpLocationAdmin.AdministrationID










GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_WeeklyIndemnity]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_WeeklyIndemnity]  TO [Dev4_Reports]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_WeeklyIndemnity]  TO [Config]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_WeeklyIndemnity]  TO [configuser]
GO

