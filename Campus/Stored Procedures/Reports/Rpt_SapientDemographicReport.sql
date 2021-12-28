if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_SapientDemographicReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_SapientDemographicReport]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


/**************************************************************************************************
FOR:		Rpt_SapientDemographicReport
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[Date] 
AUTHOR: 	[JChospail]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
4/22/2003	sdarisipudi	Changed to V5.0
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_SapientDemographicReport 
(@RunDate DateTime, @AdminID int , @EmployersID int, @GroupID int)
WITH ENCRYPTION 
AS

SELECT	eePersonStatus.Description AS Status,
		P.FirstName,
		P.LastName,
		P.Address,
		P.Address2,
		P.City,
		P.State,
		P.Zip,
		P.SSN,
		CASE P.eeGenderID 
			WHEN '1' THEN 'M'
			WHEN '2' THEN 'F'
			WHEN '0' THEN 'Unknown'
		END AS Gender,
		(CASE WHEN ((DATEPART(mm, P.DateOfBirth) > DATEPART(mm, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime)))) OR ((DATEPART(mm, P.DateOfBirth) = DATEPART(mm, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime))) AND (DATEPART(dd, P.DateOfBirth) > DATEPART(dd, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime))))
			THEN (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime) - 365) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
				ELSE (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime)) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
		END) AS Age ,
		eeMaritalStatus.MaritalStatusName,
		Classes.ClassName AS Category,
		O1.OrgFieldValue AS Office,
		Employers.Name As EmployerName		
FROM
		Persons P
		INNER JOIN EmpLocationAdmin EA ON P.EmployersLocationID = EA.EmployersLocationID
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
		INNER JOIN eePersonStatus ON eePersonStatus.eePersonStatusID = P.eePersonStatusID
		INNER JOIN eeMaritalStatus ON eeMaritalStatus.eeMaritalStatusID = P.eeMaritalStatusID
		INNER JOIN Classes ON Classes.eeClassID = P.eeClassID AND Classes.EmployersID = P.EmployersID
		LEFT JOIN PersonOrgValue PO ON PO.PersonsID = P.PersonsID
		--LEFT JOIN OrgFieldsValues O1 ON O1.OrgFieldID = P.OrgField1ID
		LEFT JOIN OrgFieldsValues O1 ON O1.OrgFieldID = PO.OrgField1ID
WHERE
		EA.AdministrationID = @AdminID
		AND CONVERT(char,P.LocationChangeDate,101) <= @Rundate
		AND P.EmployersID = @EmployersID
	
















GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_SapientDemographicReport]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_SapientDemographicReport]  TO [Campus_Reports]
GO

