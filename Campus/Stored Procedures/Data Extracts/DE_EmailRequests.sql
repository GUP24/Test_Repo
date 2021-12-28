SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[DE_EmailRequests]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[DE_EmailRequests]
GO




CREATE PROCEDURE dbo.DE_EmailRequests
	@EmployersID int,
	@AdministrationID int,
	@EndDateRange smalldatetime = null, 
    	@NumberOfDays int = 7

AS
--********************************************************************************
--Purpose :	This query will return the emails that have been requested during 
--    		the specified date range, along with basic info & send status 
--
--Inputs  :   	@EndDateRange - defaults to getdate()
--            	@NumberOfDates - num of days counting backwards from @EndDateRange
--		
--Authors	:	Karen Beke     	6/10/2003
--
--History:	Carlis Knight	1/27/2006 TD #5523 - Converting to a Data Extract
--
--********************************************************************************

SET NOCOUNT ON

If @EndDateRange IS NULL
	SET @EndDateRange = GetDate()


SELECT 	p.PersonsID, e.Name AS [Employer], el.Name AS [Location], p.FirstName, p.LastName, 
	t.EmailTypeDescription, r.EnteredTime, 
	(CASE 	r.SentFlag 
		WHEN 0 THEN 'Not Sent'
		WHEN 1 THEN 'Send Successful'
	       	WHEN 2 THEN 'Error Sending'
	      	WHEN 3 THEN 'Not Configured to Send'
	       	WHEN 5 THEN 'Not Sent - Config Issue'
	      	ELSE 'Send Fail'
	END) AS [Send Status], 
	r.SentTime, r.ToRecipient, r.ccRecipient, r.bccRecipient, cl.ClassName, eps.PersonStatusName
FROM 	EmailRequests r 
	INNER JOIN eeEmailTypes t on r.eeEmailTypeID = t.eeEMailTypesID
	INNER JOIN Persons p on r.PersonsID = p.PersonsID 
	INNER JOIN Employers e on p.EmployersID = e.EmployersID
	INNER JOIN EmployersLocation el on p.EmployersLocationID = el.EMployersLocationID
	INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID
	INNER JOIN Classes cl on p.EmployersID = cl.EMployersID and p.eeClassID = cl.eeClassID
	LEFT JOIN EmployerPersonStatus eps on p.EmployersID = eps.EmployersID and p.eePersonStatusID = eps.eePersonStatusID
WHERE	p.EmployersID = @EmployersID
	AND ela.AdministrationID = @AdministrationID
	AND EnteredTime BETWEEN DATEADD(day, -ABS(@NumberOfDays) + 1, @EndDateRange) AND DATEADD(day, 1, @EndDateRange)
ORDER BY e.EmployersID, el.EMployersLocationID, p.LastName, p.FirstName, r.EnteredTime



GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO