/**************************************************************************************************
FOR:		Benefit Enrollment Summary
CAMPUS VERSION:	3.1 
DATE CREATED:	[Date] 
AUTHOR: 	[Author]
DESCRIPTION:	List any Life Events initiated by employee or census file		
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/12/2002	Jchospail	version 4.5;
3/28/2003	sdarisipudi	Modified for Ver5.0, future benefits also considered
12/4/2003	sdarisipudi	CoverageEndDate is modified to consider datediff of the day
11/28/2005	Carlis Knight	TD #5188 - Change sorting to match NY report
10/22/2009	Carlis		Remove the request for the @Date parameter
8/30/2010	sdarisipudi	Functionality for no records found
***************************************************************************************************/

CREATE PROCEDURE stage.Rpt_BenefitEnrollmentSummaryAdmin 
	@AdministrationID int,
	@EmployersID int, 
	@GroupID int

AS

Declare @tmp table(ProductName varchar(50), ProductsID int, OptionName varchar(255), CoverageLevelDescription varchar(50), NumberEnrolled int, Location varchar(50))

DECLARE @Date DateTime
SET @Date = getdate()

Insert into @tmp(ProductName, ProductsID, OptionName, CoverageLevelDescription, NumberEnrolled, Location)
SELECT 	P.ProductName, P.ProductsID,
	O.OptionName,
	OC.CoverageName AS CoverageLevelDescription,
	COUNT(PC.PersonsCoverageID) AS NumberEnrolled,
	E.Name AS Location
FROM	Personcoverage PC 
	INNER JOIN Employers E ON PC.EmployersID = E.EmployersID
	INNER JOIN Products P ON PC.ProductsID = P.ProductsID
	INNER JOIN Options O ON O.OptionsID = PC.OptionsID
	INNER JOIN Persons ON Persons.Personsid = PC.Personsid
	Left Outer JOIN OptionsCoverageLevels OC ON OC.eecoveragelevelsid = PC.eecoveragelevelsid AND OC.OptionsID = O.OptionsID
WHERE 	Persons.EmployersLocationID IN (Select EmployersLocationID From EmpLocationAdmin Where AdministrationID = @AdministrationID)
	AND PC.EmployersID = @EmployersID
	AND PC.CoverageChangeDate <= @Date
	AND (datediff(day,@Date,PC.CoverageENDDate) >= 0 OR PC.CoverageENDDate IS NULL)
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