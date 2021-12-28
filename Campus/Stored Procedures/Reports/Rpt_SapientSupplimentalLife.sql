if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_SapientSupplimentalLife]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_SapientSupplimentalLife]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO





/**********************************************************************
*							*		
*	AUTHOR 	:Jigmet Chospail			*
*							*
*	VERSION	:1.1				*
*							*
*	DATABASE	:4.0				*
*							*
*	CREATED ON	:7/24/02			*	
*							*
*	DESCRIPTION	:Displays employee's age and	*
*			 Supplimental Life coverage 	*
*			 amount, including pending	* 
*			 amount if present		*		
**********************************************************************/

CREATE PROCEDURE dbo.Rpt_SapientSupplimentalLife (@RunDate DateTime, @AdminID int, @EmployersID int, @GroupID int) AS

SELECT 	P.FirstName,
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
		PC.Volume,
		(	
			Select  		TOP 1 (PP.Volume )
			From 		PendingPersCoverage PP 
			Where 		PP.PersonsCoverageID = PC.PersonsCoverageID
			Order By  	PP.DataChangeDate Desc	

		) AS PendingVolume,
		O1.OrgFieldValue AS Location,
		Employers.Name AS EmployerName
FROM
		Persons P
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID
		INNER JOIN Options ON Options.OptionsID = PC.OptionsID
		INNER JOIN PersonOrgValue PO ON PO.PersonsID = P.PersonsID
		--LEFT JOIN OrgFieldsValues O1 ON O1.OrgFieldID = P.OrgField1ID
		LEFT JOIN OrgFieldsValues O1 ON O1.OrgFieldID = PO.OrgField1ID
WHERE 
		--P.EmployersLocationID IN (Select EmployersLocationID From EmpLocationAdmin Where AdministrationID = @AdminID)
		EA.AdministrationID = @AdminID
		AND PC.CoverageChangeDate <= @RunDate
		AND (PC.CoverageEndDate >= @RunDate OR PC.CoverageEndDate IS NULL)
		AND Products.EmployerKey = '14' -- Supplimental Life
		AND Options.OptOutFlag <> 1 -- filter out optout records
		AND P.EmployersID = @EmployersID
		
















GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_SapientSupplimentalLife]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_SapientSupplimentalLife]  TO [Dev4_Reports]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_SapientSupplimentalLife]  TO [Config]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_SapientSupplimentalLife]  TO [configuser]
GO

