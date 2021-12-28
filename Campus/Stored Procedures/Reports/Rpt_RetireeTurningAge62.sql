if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_RetireeTurningAge62]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_RetireeTurningAge62]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


/**************************************************************************************************
FOR:		Rpt_RetireeTurningAge62
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[12/7/01] 
AUTHOR: 	[Wil Wong]
DESCRIPTION:	Detail report listing retirees turning age 62 within the specified quarter
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/18/2002	Jchospail	Incorporate changes for version 4.5
				Added EmployersID and GroupID parameters to the stored procedure.
03/02/2003	Sdarisipudi	Included Classes EmployerKey according to modified specifications (10,11,17,18)
4/22/2003	sdarisipudi	Changed to V5.0
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_RetireeTurningAge62  
(@AdministrationID int, @Quarter int, @Year int,@EmployersID int,@GroupID int)
WITH ENCRYPTION
AS

SET NOCOUNT ON --jchospail 3/13/2002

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



CREATE TABLE #RetireeTurning62 (RetireeSSN VarChar(11), LastName VarChar(30), FirstName VarChar(30), DOB DateTime,  MedOption VarChar(40), MedLevel VarChar(40), DentOption VarChar(40), DentLevel VarChar(40)) --jchospail 3/13/2002

INSERT INTO    #RetireeTurning62
SELECT	DISTINCT  
		P.SSN ,
		P.LastName, 
		P.FirstName,
		P.DateOfBirth AS DOB,
		--(SELECT Options.OptionName FROM PersonCoverage INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID AND Products.EmployersID = PersonCoverage.EmployersID INNER JOIN Options ON PersonCoverage.OptionsID = Options.OptionsID WHERE PersonCoverage.PersonsID = P.PersonsID AND Products.EmployerKey = 1) AS MedOption,
		(SELECT Options.OptionName FROM PersonCoverage INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID AND Products.EmployersID = PersonCoverage.EmployersID INNER JOIN Options ON PersonCoverage.OptionsID = Options.OptionsID WHERE PersonCoverage.PersonsID = P.PersonsID AND Products.EmployerKey = 1 AND Options.Employerkey not in (12,13))  , --jchospail 5/13/2002
		(SELECT OptionsCoverageLevels.CoverageName FROM PersonCoverage INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID AND Products.EmployersID = PersonCoverage.EmployersID LEFT JOIN OptionsCoverageLevels ON PersonCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID AND PersonCoverage.OptionsID = OptionsCoverageLevels.OptionsID WHERE PersonCoverage.PersonsID = P.PersonsID AND Products.EmployerKey = 1) ,
		--(SELECT Options.OptionName FROM PersonCoverage INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID AND Products.EmployersID = PersonCoverage.EmployersID INNER JOIN Options ON PersonCoverage.OptionsID = Options.OptionsID WHERE PersonCoverage.PersonsID = P.PersonsID AND Products.EmployerKey = 2) AS DentOption,
		(SELECT Options.OptionName FROM PersonCoverage INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID AND Products.EmployersID = PersonCoverage.EmployersID INNER JOIN Options ON PersonCoverage.OptionsID = Options.OptionsID WHERE PersonCoverage.PersonsID = P.PersonsID AND Products.EmployerKey = 2 AND Options.Employerkey not in (5,6)) , --jchospail 5/13/2002
		(SELECT OptionsCoverageLevels.CoverageName FROM PersonCoverage INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID AND Products.EmployersID = PersonCoverage.EmployersID LEFT JOIN OptionsCoverageLevels ON PersonCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID AND PersonCoverage.OptionsID = OptionsCoverageLevels.OptionsID WHERE PersonCoverage.PersonsID = P.PersonsID AND Products.EmployerKey = 2) 

FROM 		Persons P INNER JOIN EmployersLocation ON P.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = P.EmployersLocationID
		INNER JOIN Classes ON Classes.eeClassID = P.eeClassID AND Classes.EmployersID = P.EmployersID
		INNER JOIN PersonCoverage ON P.PersonsID = PersonCoverage.PersonsID 
		INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID AND Products.EmployersID = PersonCoverage.EmployersID
	
WHERE 	EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND (PersonCoverage.CoverageEndDate IS NULL OR PersonCoverage.CoverageEndDate >= @QuarterEndDate)
		AND DATEADD(yyyy, 62, CAST(P.DateOfBirth AS VarChar)) BETWEEN @QuarterBeginDate AND @QuarterEndDate  --  Subscriber becomes 62 years old within the specified quarter and year
		AND Products.EmployerKey IN ('1','2')	 --  Product is "Medical" and/or "Dental"
		AND Classes.EmployerKey IN ('5','6','12','13','14','15','16','19','20','10','11','17','18')  --  Class is in "Direct Pay" or any Retiree class
		AND P.EmployersID = @EmployersID -- Only count coverages for the specific employers for the Administrator

ORDER BY 	P.LastName, 
		P.FirstName, 
		P.SSN,
		P.DateOfBirth ASC --Added by Ron Samardar to incorprate the sort ordering by data of birth ascending

DELETE FROM  #RetireeTurning62
WHERE MedOption IS NULL AND DentOption IS NULL -- jchospail 3/13/2002


SELECT @QuarterBeginDate AS BeginDate,
	 @QuarterEndDate AS EndDate,
	*
FROM #RetireeTurning62

DROP  TABLE  #RetireeTurning62


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_RetireeTurningAge62]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_RetireeTurningAge62]  TO [Campus_Reports]
GO

