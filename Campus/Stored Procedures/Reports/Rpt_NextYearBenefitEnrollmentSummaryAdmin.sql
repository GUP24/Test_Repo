SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


/**************************************************************************************************
FOR:		NextYear Benefit Enrollment Summary Admin
CAMPUS VERSION:	4.5.2
DATE CREATED:	[Date] 
AUTHOR: 	[Author]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/16/2002	Jchospail	Incorporate changes for version 4.5 
11/7/2002	Jchospail	Made changes according to the new spec version 1.2 
3/29/2003	sdarisipudi	Modified for Ver5.0 
11/18/2004	Carlis		Removed With Encryption and cleaned up commented code.
8/27/2010	sdarisipudi	Functionality for no records found
***************************************************************************************************/

CREATE PROCEDURE stage.Rpt_NextYearBenefitEnrollmentSummaryAdmin  
		@AdministrationID int,
		@EmployersID int, 
		@GroupID int

AS

SET NOCOUNT ON

Declare @tmp table(ProductName varchar(50), ProductsID int, OptionName varchar(255), CoverageLevelDescription varchar(50), NumberEnrolled int, Location varchar(50))

Insert into @tmp(ProductName, ProductsID, OptionName, CoverageLevelDescription, NumberEnrolled, Location)
SELECT 	P.ProductName, P.ProductsID,
	O.OptionName,
	OC.CoverageName AS CoverageLevelDescription,
	COUNT(PC.PersonsCoverageID) AS NumberEnrolled,
	E.Name AS Location
FROM	NextYearPersoncoverage PC 
	INNER JOIN Employers E ON PC.EmployersID = E.EmployersID
	INNER JOIN NextYearProducts P ON PC.ProductsID = P.ProductsID
	INNER JOIN NextYearOptions O ON O.OptionsID = PC.OptionsID
	INNER JOIN Persons ON Persons.Personsid = PC.Personsid
	Left Outer JOIN NextYearOptionsCvgLevels OC ON OC.eecoveragelevelsid = PC.eecoveragelevelsid AND OC.OptionsID = O.OptionsID
WHERE 	Persons.EmployersLocationID IN (Select EmployersLocationID From EmpLocationAdmin Where AdministrationID = @AdministrationID)
	AND PC.EmployersID = @EmployersID
	AND ((PC.CoverageEndDate > PC.CoverageChangeDate  AND PC.CoverageEndDate > P.ProductPlanStartDate) OR PC.CoverageEndDate IS NULL) -- 11/7/2002
GROUP BY 
	P.Productname,
	P.ProductsID,
	O.Optionname,
	OC.coveragename,
	E.Name
ORDER BY 
	P.Productname,
	o.OptionName,
	oc.coveragename


If (select count(*) from @tmp) = 0
	Select 	''[ProductName], ''[ProductsID], ''[OptionName], ''[CoverageLevelDescription], ''[NumberEnrolled], 'No Records Found'[Location]
else
	select * from @tmp

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO
