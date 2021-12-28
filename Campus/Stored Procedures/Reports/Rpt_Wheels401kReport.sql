if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_Wheels401kReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_Wheels401kReport]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


/**************************************************************************************************
FOR:		Wheels401kReport
CAMPUS VERSION:	4.5.04
DATE CREATED:	[9/23/02] 
AUTHOR: 	[Jigmet Chospail]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
10/11/2002	Jchospail	Get Date form OrgDate field instead of OrgField
4/11/2003	sdarisipudi	Modified for Ver5.0;
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_Wheels401kReport 
(@AdminID int, @EmployersID int, @GroupID int)
WITH ENCRYPTION
AS

SELECT	P.LastName + ', ' + P.FirstName AS [Name],
		P.SSN,
		P.Address,
		P.Address2,
		P.City,
		P.State,
		P.Zip,
		PO.OrgDate2 ,
		Employers.Name AS [Employer],
		Classes.ClassName
FROM
		Persons P
		--INNER JOIN PersonOrgValue PO ON P.PersonsID = PO.PersonsID
		--INNER JOIN OrgFieldsValues O2 ON O2.OrgFieldID = PO.OrgField2ID
		INNER JOIN PersonOrgDateValue PO ON PO.PersonsID = P.PersonsID
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
		INNER JOIN Classes ON Classes.eeClassID = P.eeClassID
			AND Classes.EmployersID = P.EmployersID
		
WHERE 	
		PO.OrgDate2  IS NOT NULL
		AND P.EmployersID = @EmployersID
		AND EA.AdministrationID = @AdminID
		AND (DATEDIFF(DD, P.TerminationDate ,GetDate()) = 0 OR DATEDIFF(DD, P.TerminationDate ,GetDate()) < 0 OR P.TerminationDate IS NULL)
		

























GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_Wheels401kReport]  TO [Campus_Reports]
GO

