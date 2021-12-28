/**************************************************************************************************
FOR:		Enrollments Requiring QLE Approvals Reports 
CAMPUS VERSION:	4.5 
DATE CREATED:	[6/20/2002] 
AUTHOR: 	[JChospail]
DESCRIPTION:	The report will return person's enrollments, which are pending QLE approvals
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
8/7/02		JChospail	Dont restrict for any event, eventname should come from custom table.
3/20/2003	sdarisipudi	Modified for Ver5.0; New Assignment Date added instead DataChangeDate
2/18/2010	Carlis		Return a "no data" message when no rows are returned.
***************************************************************************************************/

CREATE PROCEDURE stage.Rpt_EnrollmentsRequiringQLEApproval 
(@AdminID int, @EmployersID int, @GroupID int )

AS

SELECT P.LastName + ', ' + P.FirstName As [Employee Name],
	P.SSN,
	Products.ProductName AS Benefit,
	Options.OptionName AS Options,
	AC.Volume AS [Elected Coverage Amount],
	CASE AC.TaxFlag 
		WHEN '1' THEN AC.PayPeriodCostPre
		ELSE AC.PayPeriodCostPost
		END
	AS [Pay Period Cost],
	AC.AssignmentDate AS [Date Elected],
	OC.CoverageName AS [Coverage Level],
	EE.EmployersEventName AS EventName,	
	Employers.Name	  
INTO #QLE
FROM Persons P 
	INNER JOIN AppPersoncoverage AC ON P.PersonsID = AC.PersonsID
	INNER JOIN Products ON Products.ProductsID = AC.ProductsID
	INNER JOIN Options ON Options.OptionsID = AC.OptionsID
	INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
	INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
	--INNER JOIN eeEvents ON AC.eeEventID = eeEvents.eeEventsID
	INNER JOIN EmployersEvents EE ON EE.eeEventsID = AC.eeEventID --8/7/02
	AND EE.EmployersID = AC.EmployersID	
	LEFT OUTER JOIN OptionsCoverageLevels OC ON OC.OptionsID = Options.OptionsID	
	AND OC.eeCoveragelevelsID = AC.eeCoverageLevelsID		
WHERE
	EA.AdministrationID = @AdminID
	AND AC.eeApprovalFlagID = 2
	AND ( AC.CoverageEndDate IS NULL OR AC.CoverageEndDate >= GetDate())
	--AND ( eeEvents.eeEventsID NOT IN (2,31) )  -- 8/7/02 Jchospail
	AND P.EmployersID = @EmployersID

If ((SELECT COUNT(*) FROM #QLE) = 0)
	INSERT INTO #QLE ([Employee Name],SSN,Benefit,Options,[Elected Coverage Amount],[Pay Period Cost],[Date Elected],[Coverage Level],EventName,[Name]) 
	Values ('','','','',0,0,'',0,'','No Data To Report')

SELECT * FROM #QLE
DROP TABLE #QLE