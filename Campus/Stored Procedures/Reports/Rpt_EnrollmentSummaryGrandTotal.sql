if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_EnrollmentSummaryGrandTotal]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_EnrollmentSummaryGrandTotal]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


CREATE PROCEDURE dbo.Rpt_EnrollmentSummaryGrandTotal (@RunDate DateTime, @AdministrationID int, @EmployersID int, @GroupID int)  AS



/********************************************************************************
*								*	     
*	CREATED BY:     Wil Wong				*
*								*
*	DATE:		 7/16/02			             	*
*								*
*	VERSION	1.0 (Last Revised On 7/16/02)		*
*								*
*	DATABASE:	4.5					*	
*								*
*	PURPOSE:  	Count of all current elections, including      *
*			declines				             *
*								*
********************************************************************************/

/*		MODIFICATION HISTORY		            */

--	Modified By Jchospail on 7/16/02 for version 4.5 changes

IF @RunDate IS NULL
	SET @RunDate = GetDate()

SELECT	
		Products.ProductName AS Product, 
		Options.OptionName, 
		OptionsCoverageLevels.CoverageName  AS CoverageLevelDescription, 
		COUNT(PersonCoverage.PersonsCoverageID) AS NumberEnrolled,
		Options.OptionDisplayOrder,
		OptionsCoverageLevels.eeCoverageLevelsID


FROM		Persons INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN PersonCoverage ON Persons.personsid = PersonCoverage.PersonsID
		INNER JOIN Products ON PersonCoverage.ProductsID = Products.ProductsID
		INNER JOIN Options ON PersonCoverage.OptionsID = Options.OptionsID
		INNER JOIN EmpLocationAdmin ON Persons.EmployersLocationID = EmpLocationAdmin.EmployersLocationID
		LEFT JOIN OptionsCoverageLevels ON PersonCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID AND PersonCoverage.OptionsID = OptionsCoverageLevels.OptionsID

WHERE	(PersonCoverage.CoverageEndDate IS NULL OR PersonCoverage.CoverageEndDate>= @RunDate)  
		AND PersonCoverage.CoverageChangeDate <= @RunDate --jchospail 4/29/2002
		AND EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND Persons.EmployersID = @EmployersID -- Restrict records only for the specific company 

GROUP BY	Products.ProductName, 
		Options.OptionName, 
		OptionsCoverageLevels.eeCoverageLevelsID, 
		Products.ProductOrder, 
		Options.OptionDisplayOrder,
		OptionsCoverageLevels.CoverageName
		
ORDER BY 	Products.ProductOrder, 
		Options.OptionDisplayOrder DESC,
		OptionsCoverageLevels.CoverageName









GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_EnrollmentSummaryGrandTotal]  TO [Config]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_EnrollmentSummaryGrandTotal]  TO [configuser]
GO

