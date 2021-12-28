/**************************************************************************************************
FOR:		Enrollments Requiring EOI Approvals Reports 
CAMPUS VERSION:	4.5 
DATE CREATED:	[Date] 
AUTHOR: 	[Author]
DESCRIPTION:	The report will return person's enrollments, which are pending EOI approvals
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
3/20/2003	sdarisipudi	Modified for Ver5.0; New Assignment Date added instead DataChangeDate
1/5/2009	Carlis		Added eeApprovalFlagID of 3 for pending payment
2/23/2010	Carlis		Return a "no data" message when no rows are returned.
***************************************************************************************************/

CREATE PROCEDURE stage.Rpt_EnrollmentsRequiringEOIApprovals 
(@AdministrationID int,@EmployersID int, @GroupID int) 

AS

SELECT  DISTINCT 
		Persons.LastName + ', ' + Persons.FirstName AS EmployeeName,
		Persons.SSN,
		Products.ProductName AS Benefit,
		Options.OptionName,
		PendingPersCoverage.Volume AS ElectedCoverageAmount,
		CASE PendingPersCoverage.TaxFlag 
			WHEN '1' THEN ISNULL(PayPeriodCostPre,0)
			ELSE ISNULL(PayPeriodCostPost,0)
		END AS PayPeriodCost,			
		PendingPersCoverage.AssignmentDate AS [Date Elected],
		Employers.Name AS CompanyName
INTO	#EOI
FROM 	Persons INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
		INNER JOIN Employers ON Employers.EmployersID = Persons.EmployersID
		INNER JOIN PendingPersCoverage ON Persons.PersonsID = PendingPersCoverage.PersonsID 
		INNER JOIN Products ON Products.ProductsID = PendingPersCoverage.ProductsID
		INNER JOIN Options ON Options.OptionsID = PendingPersCoverage.OptionsID

WHERE 	EmpLocationAdmin.AdministrationID = @AdministrationID
	 	AND Persons.EmployersID = @EmployersID
		AND PendingPersCoverage.eeApprovalFlagID IN (2,3)
		AND (PendingPersCoverage.CoverageEndDate IS NULL OR PendingPersCoverage.CoverageEndDate >= GetDate())

ORDER BY 	EmployeeName

If ((SELECT COUNT(*) FROM #EOI) = 0)
	INSERT INTO #EOI (EmployeeName,SSN,Benefit,OptionName,ElectedCoverageAmount,PayPeriodCost,[Date Elected],CompanyName) 
	Values ('','','','',0,0,'','No Data To Report')

SELECT * FROM #EOI
DROP TABLE #EOI