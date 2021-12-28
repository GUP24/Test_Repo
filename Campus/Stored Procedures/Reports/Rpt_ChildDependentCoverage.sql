if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_ChildDependentCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_ChildDependentCoverage]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


CREATE PROCEDURE dbo.Rpt_ChildDependentCoverage (@AdministrationID int, @Quarter int, @Year int, @EmployersID int,@GroupID int )  AS

/************************************************************
*						*
*	Author :	Campus				*
*	 					*
*	Version :	1.1			*	
*						*
*	Database : Version 4.5			*
*						*
*	Last Modified : 7/9/02			*	
*						*
*	Description: Detail report listing covered 	*
*		      child dependents turning age  *
*		      24 within a specified quarter	*	
*						*
************************************************************/

/********* MODIFICATION HISTORY*******/	

-- Modified By Jchospail on 7/9/2002
-- Incorporate changes for version 4.5

DECLARE @QuarterBeginDate DateTime
DECLARE @QuarterEndDate DateTime

IF @Quarter = 1 

BEGIN 
	SET @QuarterBeginDate = '1/1/' + CAST(@Year AS VarChar)  
	SET @QuarterEndDate = '3/31/' + CAST(@Year AS VarChar)
END

IF @Quarter = 2

BEGIN 
	SET @QuarterBeginDate = '4/1/' + CAST(@Year AS VarChar)
	SET @QuarterEndDate = '6/30/' + CAST(@Year AS VarChar)
END

IF @Quarter = 3

BEGIN 
	SET @QuarterBeginDate = '7/1/' + CAST(@Year AS VarChar)
	SET @QuarterEndDate = '9/30/' + CAST(@Year AS VarChar)
END

IF @Quarter = 4

BEGIN 
	SET @QuarterBeginDate = '10/1/' + CAST(@Year AS VarChar)
	SET @QuarterEndDate = '12/31/' + CAST(@Year AS VarChar)
END


SELECT	DISTINCT @QuarterBeginDate AS BeginDate,
		@QuarterEndDate AS EndDate,
		Persons.SSN,
		Persons.LastName + ', ' + Persons.FirstName AS EmployeeName,
		Persons.Email,  -- Line inserted on 3/19/02
		EmployersLocation.Name As Location, -- Line inserted on 3/19/02 
		Dependents.LastName + ', ' + Dependents.FirstName AS DependentName,
		Dependents.DateOfBirth AS DOB,
		Products.ProductName AS Products,Dependents.DependentsID

FROM 		(Persons INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
		INNER JOIN Dependents ON Persons.PersonsID = Dependents.PersonsID)
		INNER JOIN (PersonCoverage INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID AND Products.EmployersID = PersonCoverage.EmployersID
		INNER JOIN DependentCoverage ON DependentCoverage.PersonsCoverageID = PersonCoverage.PersonsCoverageID) ON Persons.PersonsID = PersonCoverage.PersonsID 
		AND Dependents.DependentsID = DependentCoverage.DependentsID -- jchospail added on 5/9/02 
	
WHERE 	EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND ((DependentCoverage.CoverageEndDate IS NULL OR DependentCoverage.CoverageEndDate >= @QuarterEndDate) AND (PersonCoverage.CoverageEndDate IS NULL OR PersonCoverage.CoverageEndDate >= @QuarterEndDate))
		AND Dependents.eeDependentRelationID IN (1,39)  --  The relationship of the dependent to the subscriber is either that of a "Child" or "Domestic Partner's Child"
		AND DATEADD(yyyy, 24, CAST(Dependents.DateOfBirth AS DateTime)) BETWEEN @QuarterBeginDate AND @QuarterEndDate  --  Dependent becomes 24 years old within the specified quarter and year
		AND Products.EmployerKey IN ('1','2','3')  --  Product is "Medical", "Dental", or "Vision"
		AND Persons.EmployersID = @EmployersID -- Jchospail 7/9/02

ORDER BY	 
		
		Dependents.DateOfBirth ASC, --Added by Ron Samardar to incorprate the sort ordering by data of birth ascending
		EmployeeName,
		DependentName,
		Products.ProductName








GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_ChildDependentCoverage]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_ChildDependentCoverage]  TO [Dev4_Reports]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_ChildDependentCoverage]  TO [Config]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_ChildDependentCoverage]  TO [configuser]
GO

