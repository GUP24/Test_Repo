if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_WheelsTravelandAccidentInsuranceReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_WheelsTravelandAccidentInsuranceReport]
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
4/11/2003	sdarisipudi	Modified for Ver5.0;
***************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_WheelsTravelandAccidentInsuranceReport 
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
		O1.OrgFieldValue,
		Employers.Name AS [Employer],
		P.Title,
		Classes.ClassName

FROM
		Persons P
		INNER JOIN Classes ON Classes.eeClassID = P.eeClassID
			AND Classes.EmployersID = P.EmployersID
		INNER JOIN PersonOrgValue PO ON P.PersonsID = PO.PersonsID
		INNER JOIN OrgFieldsValues O1 ON O1.OrgFieldID = PO.OrgField1ID
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
		
WHERE 	
		UPPER(O1.OrgFieldValue) = 'YES'
		AND P.EmployersID = @EmployersID
		AND EA.AdministrationID = @AdminID
		AND (DATEDIFF(DD, P.TerminationDate ,GetDate()) = 0 OR DATEDIFF(DD, P.TerminationDate ,GetDate()) < 0 OR P.TerminationDate IS NULL)
		





















GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_WheelsTravelandAccidentInsuranceReport]  TO [Campus_Reports]
GO

