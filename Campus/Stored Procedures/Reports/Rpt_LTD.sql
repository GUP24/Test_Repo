if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_LTD]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_LTD]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


/**************************************************************************************************
FOR:		Rpt_LTD
CAMPUS VERSION:	x.x 
DATE CREATED:	[12/7/01] 
AUTHOR: 	[Wil Wong]
DESCRIPTION:	Summary by Location of actual LTD recipients, $140 per LTD claim, and count     	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/19/2002	Jchospail 	Added EmployersID and GroupID parameters to the stored procedure. 
				OrgField Values come from PersonOrgValue instead of Persons table.
8/7/2002	Jchospail	LEFT JOIN with PersonOrgValue  tables and again LEFT JOIN with orgvalue table table.
8/8/2002	Jchospail	ttweb #2168
1/7/2002	sdarisipudi	Update the admin fee from $140 for 2002 to $150 for 2003. ttweb #3478;
				as per document on shared folder on engineering/report spec/ptek/.
5/12/2003	sdarisipudi	Modified for Ver 5.0; changed OrgFieldLabel value to 'Accounting Codes'
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_LTD 
(@AdministrationID int, @RunDate DateTime, @EmployersID int, @GroupID int) 
WITH ENCRYPTION
AS

SET NOCOUNT ON

IF @RunDate IS NULL
	SET @RunDate = GETDATE()

SELECT 	DISTINCT
		CASE 
			WHEN O1.EmployerKey IS NULL THEN EmployersLocation.EmployerKey
			ELSE EmployersLocation.EmployerKey + ' - ' + O1.EmployerKey
		END  AS Location, --8/8/02
		CAST(150 AS MONEY) AS Fee, -- 1/7/2003
		COUNT(Persons.PersonsID) AS CoveredParticipants,
		CAST(150 AS MONEY) * COUNT(Persons.PersonsID) AS TotalCost

FROM 		Persons INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
		LEFT JOIN PersonOrgValue PO ON PO.PersonsID = Persons.PersonsID 
		LEFT JOIN OrgFieldsValues O1 ON PO.OrgField1ID = O1.OrgFieldID
		LEFT JOIN OrgFieldsValues O3 ON PO.OrgField3ID = O3.OrgFieldID
WHERE 	
		EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND (Persons.TerminationDate IS NULL OR Persons.TerminationDate >= @RunDate)
		AND O3.OrgFieldLabel = 'Accounting Codes' AND O3.EmployerKey = '5'  --  "LTD"	
		AND Persons.EmployersID = @EmployersID
		AND Persons.HireDate <= @RunDate -- JChospail added on 7/26/02 ttweb 1923

GROUP BY 	EmployersLocation.EmployerKey,
		O1.EmployerKey

ORDER BY 	Location





GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_LTD]  TO [Campus_Reports]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_LTD]  TO [eeCampus]
GO