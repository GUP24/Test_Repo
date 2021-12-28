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
9/24/2009	Carlis		Convert to DE
***************************************************************************************************/

CREATE PROCEDURE stage.DE_QLEReport 
	@FromDate DateTime, 
	@ToDate DateTime, 
	@AdminID int, 
	@EmployersID int

AS

SET NOCOUNT ON

SELECT 	P.LastName + ', ' + P.FirstName AS [Employee Name],
		P.SSN AS [Employee SSN],
		Classes.ClassName, 
		EE.EmployersEventName AS [Event],
		ET.EventDate AS [Event Date],
		ET.DateOpened AS [Date Event Reported]
FROM	Persons P
		INNER JOIN Classes ON P.eeClassID = Classes.eeClassID 
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID AND Classes.EmployersID = P.EmployersID
		LEFT JOIN EventTracker ET ON ET.PersonsID = P.PersonsID AND ET.EmployersID = P.EmployersID
		LEFT JOIN EmployersEvents EE ON EE.eeEventsID = ET.eeEventsID AND EE.EmployersID = P.EmployersID 
WHERE	P.EmployersID = @EmployersID
		AND EA.AdministrationID = @AdminID
		AND DATEDIFF(DD,ET.DateOpened,@FromDate) <= 0 
		AND DATEDIFF(DD,ET.DateOpened,@ToDate) >= 0 	
