if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_QLEReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_QLEReport]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO



/**************************************************************************************************
FOR:		QLE Report
CAMPUS VERSION:	4.5 
DATE CREATED:	[11/11/02] 
AUTHOR: 	[Author]
DESCRIPTION:	List any Life Events initiated by employee or census file		
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
_________________________________________________________________________________
3/26/2003	sdarisipudi	Modified for Ver5.0 and converted to Standard Report.
3/10/2005	Carlis Knight	Added logic to get correct employer where admin is a group admin
***************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_QLEReport 
(@FromDate DateTime, @ToDate DateTime, @AdminID int, @EmployersID int, @GroupID int)

AS

SELECT 	P.LastName + ', ' + P.FirstName AS [Employee Name],
		P.SSN AS [Employee SSN],
		Classes.ClassName, 
		EE.EmployersEventName AS Event,
		ET.EventDate AS [Event Date],
		ET.DateOpened AS [Date Event Reported],
		Employers.Name AS Employer,
		RD.ReportPageTitle AS [Title] 
		
FROM		Persons P
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
		INNER JOIN Classes ON P.eeClassID = Classes.eeClassID 
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID AND Classes.EmployersID = P.EmployersID
		LEFT JOIN EventTracker ET ON ET.PersonsID = P.PersonsID AND ET.EmployersID = P.EmployersID
		LEFT JOIN EmployersEvents EE ON EE.eeEventsID = ET.eeEventsID AND EE.EmployersID = P.EmployersID 
		INNER JOIN ReportsDescriptions RD ON RD.EmployersID = P.EmployersID 
		INNER JOIN Reports R ON R.ReportsID = RD.ReportsID AND ltrim(R.ReportFileName) = 'QLEReport.rpt' 
		
WHERE
		Employers.EmployersID = @EmployersID
		AND EA.AdministrationID = @AdminID
		AND DATEDIFF(DD,ET.DateOpened,@FromDate) <= 0 
		AND DATEDIFF(DD,ET.DateOpened,@ToDate) >= 0 	
		
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
