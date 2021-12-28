
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/**************************************************************************************************
FOR:		New Hires Report
CAMPUS VERSION:	3.1 
DATE CREATED:	[2/15/02] 
AUTHOR: 	[Wil Wong]
DESCRIPTION:	Provide a standard report on Campus to show new hire employees within a range of hire dates 
		along with any benefits they have elected from 	Current Year benefits.	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/19/2002	Jchospail	Incorporate changes for version 4.5, Added EmployersID and GroupID parameters to the stored procedure.
9/30/2002	Jchospail	pull status from custom table termination date should be greater than or equal to current date
3/31/2003	sdarisipudi	Modified for Ver5.0 
04/08/2003	sdarisipudi	terminated employees excluded as of the entered date.
05/22/2003	sdarisipudi	include the employees with no benefits
8/31/2010	sdarisipudi	Functionality for no records found
***************************************************************************************************/


CREATE PROCEDURE stage.Rpt_NewHiresReport 
(@BeginDate DateTime, @EndDate DateTime, @AdministrationID int, @EmployersID int, @GroupID int) 

AS

SET NOCOUNT ON


IF @EndDate IS NULL
	SET @EndDate = GetDate()

Declare @temp table(
		Division varchar(50),
		EmployeeName varchar(150),
		SSN varchar(11),
		ClassName varchar(50),
		HireDate smalldatetime,
		Status varchar(50),
		BenefitPlan varchar(100),
		OptionPlan varchar(255),
		CoverageLevel varchar(50),
		EffectiveDate smalldatetime,
		ProductOrder int,
		Employer varchar(50),
		[End Date] smalldatetime,
		[Enrollment Date] smalldatetime,
		[Approval Status] varchar(20)
		)

INSERT INTO @Temp
SELECT
	 	DISTINCT EmployersLocation.Name,
		CASE WHEN Persons.MiddleName IS NULL THEN Persons.LastName + ', ' + Persons.FirstName ELSE Persons.LastName + ', ' + Persons.FirstName + ' ' + Persons.MiddleName END,
		Persons.SSN,
		Classes.ClassName,
		Persons.HireDate,
		--eePersonStatus.Description AS Status, -- 9/30/2002
		ES.PersonStatusName,
		Products.ProductName,
		Options.OptionName,
		OptionsCoverageLevels.CoverageName,
		PersonCoverage.CoverageChangeDate, 
		Products.ProductOrder,
		Employers.Name, 
		PersonCoverage.CoverageEndDate, 
		PersonCoverage.AssignmentDate, 
		'Approved'
FROM 
		Persons 	
		INNER JOIN Employers ON Employers.EmployersID = Persons.EmployersID
		INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
		--INNER JOIN eePersonStatus ON eePersonStatus.eePersonStatusID = Persons.eePersonStatusID -- 9/30/2002 pull from custom table
		INNER JOIN EmployerPersonStatus ES ON ES.eePersonStatusID = Persons.eePersonStatusID AND ES.EmployersID = Persons.EmployersID
		INNER JOIN Classes ON Classes.eeClassID = Persons.eeClassID  AND Classes.EmployersID = Persons.EmployersID
		LEFT JOIN (PersonCoverage	INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID AND Products.EmployersID = PersonCoverage.EmployersID 
									INNER JOIN Options ON Options.OptionsID = PersonCoverage.OptionsID AND Options.ProductsID = PersonCoverage.ProductsID AND Options.EmployersID = PersonCoverage.EmployersID
										LEFT JOIN OptionsCoverageLevels ON PersonCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID AND PersonCoverage.OptionsID = OptionsCoverageLevels.OptionsID) ON PersonCoverage.PersonsID = Persons.PersonsID 

WHERE 	
		EmpLocationAdmin.AdministrationID =  @AdministrationID 
		--AND Persons.HireDate BETWEEN @BeginDate AND @EndDate -- 9/30/2002
		AND (DATEDIFF(DD,Persons.HireDate,@BeginDate) < 0 OR DATEDIFF(DD,Persons.HireDate,@BeginDate) = 0)
		AND (DATEDIFF(DD,Persons.HireDate,@EndDate) > 0 OR DATEDIFF(DD,Persons.HireDate,@EndDate) = 0)	
		AND Persons.EmployersID = @EmployersID -- restrict count to specific employer
		AND (DATEDIFF(DD,GetDate(),Persons.TerminationDate)  > 0 OR Persons.TerminationDate IS NULL) -- 9/30/2002 



INSERT INTO @Temp 
SELECT
	 	DISTINCT EmployersLocation.Name,
		CASE WHEN Persons.MiddleName IS NULL THEN Persons.LastName + ', ' + Persons.FirstName ELSE Persons.LastName + ', ' + Persons.FirstName + ' ' + Persons.MiddleName END,
		Persons.SSN,
		Classes.ClassName,
		Persons.HireDate,
		--eePersonStatus.Description AS Status, -- 9/30/2002
		ES.PersonStatusName,
		Products.ProductName,
		Options.OptionName,
		OptionsCoverageLevels.CoverageName,
		AppPersonCoverage.CoverageChangeDate, 
		Products.ProductOrder,
		Employers.Name, 
		AppPersonCoverage.CoverageEndDate, 
		AppPersonCoverage.AssignmentDate, 
		CASE AppPersonCoverage.eeApprovalFlagID
			WHEN 1 THEN 'Approved' 
			WHEN 2 THEN 'Pending'
			WHEN 4 THEN 'Rejected'
		END 
FROM 
		Persons 	
		INNER JOIN Employers ON Employers.EmployersID = Persons.EmployersID
		INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
		--INNER JOIN eePersonStatus ON eePersonStatus.eePersonStatusID = Persons.eePersonStatusID -- 9/30/2002 pull from custom table
		INNER JOIN EmployerPersonStatus ES ON ES.eePersonStatusID = Persons.eePersonStatusID AND ES.EmployersID = Persons.EmployersID
		INNER JOIN Classes ON Classes.eeClassID = Persons.eeClassID  AND Classes.EmployersID = Persons.EmployersID
		LEFT JOIN (AppPersonCoverage	INNER JOIN Products ON Products.ProductsID = AppPersonCoverage.ProductsID AND Products.EmployersID = AppPersonCoverage.EmployersID 
										INNER JOIN Options ON Options.OptionsID = AppPersonCoverage.OptionsID AND Options.ProductsID = AppPersonCoverage.ProductsID AND Options.EmployersID = AppPersonCoverage.EmployersID
											LEFT JOIN OptionsCoverageLevels ON AppPersonCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID AND AppPersonCoverage.OptionsID = OptionsCoverageLevels.OptionsID) ON AppPersonCoverage.PersonsID = Persons.PersonsID 

WHERE 	
		EmpLocationAdmin.AdministrationID =  @AdministrationID 
		--AND Persons.HireDate BETWEEN @BeginDate AND @EndDate -- 9/30/2002
		AND (DATEDIFF(DD,Persons.HireDate,@BeginDate) < 0 OR DATEDIFF(DD,Persons.HireDate,@BeginDate) = 0)
		AND (DATEDIFF(DD,Persons.HireDate,@EndDate) > 0 OR DATEDIFF(DD,Persons.HireDate,@EndDate) = 0)	
		AND Persons.EmployersID = @EmployersID -- restrict count to specific employer
		AND (DATEDIFF(DD,GetDate(),Persons.TerminationDate)  > 0 OR Persons.TerminationDate IS NULL) -- 9/30/2002 
		AND Products.ProductName IS NOT NULL

INSERT INTO @Temp
SELECT
	 	DISTINCT EmployersLocation.Name,
		CASE WHEN Persons.MiddleName IS NULL THEN Persons.LastName + ', ' + Persons.FirstName ELSE Persons.LastName + ', ' + Persons.FirstName + ' ' + Persons.MiddleName END,
		Persons.SSN,
		Classes.ClassName,
		Persons.HireDate,
		--eePersonStatus.Description AS Status, -- 9/30/2002
		ES.PersonStatusName,
		Products.ProductName,
		Options.OptionName,
		OptionsCoverageLevels.CoverageName,
		PendingPersCoverage.CoverageChangeDate, 
		Products.ProductOrder,
		Employers.Name, 
		PendingPersCoverage.CoverageEndDate, 
		PendingPersCoverage.AssignmentDate, 
		CASE PendingPersCoverage.eeApprovalFlagID
			WHEN 1 THEN 'Approved' 
			WHEN 2 THEN 'Pending'
			WHEN 4 THEN 'Rejected'
		END
FROM 
		Persons 	
		INNER JOIN Employers ON Employers.EmployersID = Persons.EmployersID
		INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
		--INNER JOIN eePersonStatus ON eePersonStatus.eePersonStatusID = Persons.eePersonStatusID -- 9/30/2002 pull from custom table
		INNER JOIN EmployerPersonStatus ES ON ES.eePersonStatusID = Persons.eePersonStatusID AND ES.EmployersID = Persons.EmployersID
		INNER JOIN Classes ON Classes.eeClassID = Persons.eeClassID  AND Classes.EmployersID = Persons.EmployersID
		LEFT JOIN (PendingPersCoverage	INNER JOIN Products ON Products.ProductsID = PendingPersCoverage.ProductsID AND Products.EmployersID = PendingPersCoverage.EmployersID 
										INNER JOIN Options ON Options.OptionsID = PendingPersCoverage.OptionsID AND Options.ProductsID = PendingPersCoverage.ProductsID AND Options.EmployersID = PendingPersCoverage.EmployersID
										LEFT JOIN OptionsCoverageLevels ON PendingPersCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID AND PendingPersCoverage.OptionsID = OptionsCoverageLevels.OptionsID) ON PendingPersCoverage.PersonsID = Persons.PersonsID 

WHERE 	
		EmpLocationAdmin.AdministrationID =  @AdministrationID 
		--AND Persons.HireDate BETWEEN @BeginDate AND @EndDate -- 9/30/2002
		AND (DATEDIFF(DD,Persons.HireDate,@BeginDate) < 0 OR DATEDIFF(DD,Persons.HireDate,@BeginDate) = 0)
		AND (DATEDIFF(DD,Persons.HireDate,@EndDate) > 0 OR DATEDIFF(DD,Persons.HireDate,@EndDate) = 0)	
		AND Persons.EmployersID = @EmployersID -- restrict count to specific employer
		AND (DATEDIFF(DD,GetDate(),Persons.TerminationDate)  > 0 OR Persons.TerminationDate IS NULL) -- 9/30/2002 
		AND Products.ProductName IS NOT NULL


--Delete from @Temp where BenefitPlan IS NULL -- included on 5/22/2003 for issue #4497

If (select count(*) from @Temp) = 0
	Select ''[Division], ''[EmployeeName], ''[SSN], ''[ClassName], ''[HireDate], ''[Status], ''[BenefitPlan], ''[OptionPlan], ''[CoverageLevel], ''[EffectiveDate], ''[ProductOrder], 'No Records Found'[Employer], ''[End Date], ''[Enrollment Date], ''[Approval Status]
else
	Select * from @Temp 
	ORDER BY Division,
		 EmployeeName,
		 SSN,
		 ProductOrder,
		 ClassName,
		 HireDate,
		 Status,
		 BenefitPlan,
		 OptionPlan,
		 CoverageLevel,
		 EffectiveDate

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

