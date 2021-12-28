
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


/**************************************************************************************************
FOR:		Next Year EOI Approval Report
CAMPUS VERSION:	1.1 
DATE CREATED:	[Date] 
AUTHOR: 	[Author]
DESCRIPTION:	All benefits that have enrolled as OptOut, decline or waived 
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
11/7/2002	Jchospail	Made changes as per spec version 1.3
3/30/2003	sdarisipudi	Modified for Ver5.0 
8/31/2010	sdarisipudi	Functionality for no records found
***************************************************************************************************/


CREATE PROCEDURE stage.Rpt_OptOutReport 
(@AdminID int, @WhichYear int, @FromDate DateTime = NULL, @ToDate DateTime = NULL, @EmployersID int, @GroupID int )

AS

set nocount on

Declare @tmp table([Employee Name] varchar(100), SSN varchar(11), [Hire Date] smalldatetime, [Date Of Birth] smalldatetime,[Eligibility Class]  varchar(50),Location varchar(50),[Effective Date] smalldatetime,Benefit varchar(200),[Event] varchar(100),[Event Date] smalldatetime,ElectionName varchar(200), Name varchar(50))

IF @WhichYear = 1 -- Current Year

	BEGIN

	Insert into @tmp
	SELECT	P.LastName + ', ' + P.FirstName AS [Employee Name],
			P.SSN,
			P.HireDate AS [Hire Date],
			P.DateOfBirth AS [Date Of Birth],
			Classes.ClassName AS [Eligibility Class],
			EL.Name AS Location,
			CoverageChangeDate AS [Effective Date],
			Products.ProductName AS Benefit,
			EE.EmployersEventName AS [Event],
			PC.EventDate AS [Event Date],
			CASE eeElectionType.eeElectionTypeID
				WHEN '1' THEN 'Enrollment Entry'
				WHEN '2' THEN 'Data Load'
				WHEN '3' THEN 'Rule Assignment'
				WHEN '5' THEN 'Manual Update'
				ELSE 'System Generated'	
			END
			AS ElectionName,
			Employers.Name
	FROM
			Persons P
			INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
			INNER JOIN Products ON PC.ProductsID = Products.ProductsID
			INNER JOIN Options ON Options.OptionsID = PC.OptionsID
			INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
			INNER JOIN EmployersEvents EE ON EE.eeEventsID = PC.eeEventID AND EE.EmployersID = PC.EmployersID
			INNER JOIN Classes ON Classes.eeClassID = P.eeClassID AND Classes.EmployersID = P.EmployersID
			INNER JOIN eeElectionType ON eeElectionType.eeElectionTypeID = PC.eeElectionTypeID
			INNER JOIN Employers ON Employers.EmployersID = PC.EmployersID
	WHERE	
			EA.AdministrationID = @AdminID
			AND (PC.CoverageChangeDate >= @FromDate AND  PC.CoverageChangeDate <= @ToDate)
			AND (PC.CoverageEndDate >= @ToDate OR PC.CoverageEndDate IS NULL)	
			AND Options.OptOutFlag = 1
			AND P.TerminationDate IS NULL
			AND P.EmployersID = @EmployersID 

	UNION
	
	SELECT	P.LastName + ', ' + P.FirstName AS [Employee Name],
			P.SSN,
			P.HireDate AS [Hire Date],
			P.DateOfBirth AS [Date Of Birth],
			Classes.ClassName AS [Eligibility Class],
			EL.Name AS Location,
			CoverageChangeDate AS [Effective Date],
			Products.ProductName AS Benefit,
			EE.EmployersEventName AS [Event],
			PC.EventDate AS [Event Date],
			CASE eeElectionType.eeElectionTypeID
				WHEN '1' THEN 'Enrollment Entry'
				WHEN '2' THEN 'Data Load'
				WHEN '3' THEN 'Rule Assignment'
				WHEN '5' THEN 'Manual Update'
				ELSE 'System Generated'	
			END
			AS ElectionName,
			Employers.Name
	FROM
			Persons P
			INNER JOIN AppPersonCoverage PC ON P.PersonsID = PC.PersonsID
			INNER JOIN Products ON PC.ProductsID = Products.ProductsID
			INNER JOIN Options ON Options.OptionsID = PC.OptionsID
			INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
			INNER JOIN EmployersEvents EE ON EE.eeEventsID = PC.eeEventID AND EE.EmployersID = PC.EmployersID
			INNER JOIN Classes ON Classes.eeClassID = P.eeClassID AND Classes.EmployersID = P.EmployersID
			INNER JOIN eeElectionType ON eeElectionType.eeElectionTypeID = PC.eeElectionTypeID
			INNER JOIN Employers ON Employers.EmployersID = PC.EmployersID
	WHERE	
			EA.AdministrationID = @AdminID
			AND (PC.CoverageChangeDate >= @FromDate AND  PC.CoverageChangeDate <= @ToDate)
			AND (PC.CoverageEndDate >= @ToDate OR PC.CoverageEndDate IS NULL)	
			AND Options.OptOutFlag = 1
			AND P.TerminationDate IS NULL 
			AND P.EmployersID = @EmployersID 

	
	END

	ELSE 	-- Next Year

	BEGIN

	Insert into @tmp
	SELECT	P.LastName + ', ' + P.FirstName AS [Employee Name],
			P.SSN,
			P.HireDate AS [Hire Date],
			P.DateOfBirth AS [Date Of Birth],
			Classes.ClassName AS [Eligibility Class],
			EL.Name AS Location,
			CoverageChangeDate AS [Effective Date],
			NextYearProducts.ProductName AS Benefit,
			EE.EmployersEventName AS [Event],
			PC.EventDate AS [Event Date],
			CASE eeElectionType.eeElectionTypeID
				WHEN '1' THEN 'Enrollment Entry'
				WHEN '2' THEN 'Data Load'
				WHEN '3' THEN 'Rule Assignment'
				WHEN '5' THEN 'Manual Update'
				ELSE 'System Generated'	
			END
			AS ElectionName,
			Employers.Name
	FROM
			Persons P
			INNER JOIN NextYearPersonCoverage PC ON P.PersonsID = PC.PersonsID
			INNER JOIN NextYearProducts ON PC.ProductsID = NextYearProducts.ProductsID
			INNER JOIN NextYearOptions ON NextYearOptions.OptionsID = PC.OptionsID
			INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
			INNER JOIN EmployersEvents EE ON EE.eeEventsID = PC.eeEventID
				AND EE.EmployersID = PC.EmployersID
			INNER JOIN Classes ON Classes.eeClassID = P.eeClassID
				AND Classes.EmployersID = P.EmployersID
			INNER JOIN eeElectionType ON eeElectionType.eeElectionTypeID = PC.eeElectionTypeID
			INNER JOIN Employers ON Employers.EmployersID = PC.EmployersID
	WHERE	
			EA.AdministrationID = @AdminID
			AND NextYearOptions.OptOutFlag = 1
			--AND P.TerminationDate IS NULL
			--AND (PC.CoverageEndDate > PC.CoverageChangeDate  OR PC.CoverageEndDate IS NULL) -- 11/6/2002
			AND ((PC.CoverageEndDate > PC.CoverageChangeDate  AND PC.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR PC.CoverageEndDate IS NULL) -- 11/7/2002 
			AND P.EmployersID = @EmployersID 

	END


If (select count(*) from @tmp) = 0
	select '' [Employee Name], '' [SSN], '' [Hire Date], '' [Date Of Birth], '' [Eligibility Class], '' [Location], '' [Effective Date], '' [Benefit], '' [Event], '' [Event Date], '' [ElectionName], 'No Records Found' [Name]
else
	select * from @tmp


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

