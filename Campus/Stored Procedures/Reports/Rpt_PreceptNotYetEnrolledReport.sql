if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_PreceptNotYetEnrolledReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_PreceptNotYetEnrolledReport]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



/**************************************************************************************************
FOR:		Rpt_PreceptNotYetEnrolledReport
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[Date] 
AUTHOR: 	[JChospail]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
		JChospail	ttweb 2398
4/22/2003	sdarisipudi	Changed to V5.0
***************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_PreceptNotYetEnrolledReport 
(@AdminID int, @EmployersID int, @GroupID int)
WITH ENCRYPTION
AS

SELECT 	DISTINCT P.LastName,
		P.FirstName,
		P.MiddleName,
		P.SSN,
		P.DateOfBirth,
		CASE P.eeGenderID 
			WHEN '1' THEN 'M'
			WHEN '2' THEN 'F'
		END AS Gender,
		P.State,
		P.Zip,
		PS.Salary1Value,
		PS.Salary2Value,
		P.HireDate,
		PR.ProductName ,
		(Select Name From Employers Where EmployersID = @EmployersID) AS EmployerName
FROM 		
		Persons	P
		INNER JOIN ClassesOptions CO ON P.eeClassID = CO.eeClassID
		INNER JOIN Products PR ON P.EmployersID = PR.EmployersID
		AND CO.EmployersID = P.EmployersID
		LEFT JOIN PersonSalaryValue PS ON PS.PersonsID = P.PersonsID
		
WHERE			
		P.PersonsID NOT IN 
		(
		SELECT 	PC.PersonsID 
		FROM 		PersonCoverage PC
		WHERE 	PC.ProductsID = PR.ProductsID
		)
		AND P.PersonsID NOT IN
		(
		SELECT 	PC.PersonsID 
		FROM 		AppPersonCoverage PC
		WHERE 	PC.ProductsID = PR.ProductsID
		)
		AND CO.ProductsID IN (Select DIstinct ProductsID FROM Products Where ProductsID = PR.ProductsID AND Products.EmployersID = P.EmployersID) -- jchospail 6/5/02
		AND P.EmployersID= @EmployersID
		AND P.EmployersLocationID IN (Select EmployersLocationID From EmplocationAdmin where AdministrationID = @AdminID)
		AND PR.IsAutomatic = 0
		AND PR.ProductsID  IN (SELECT DISTINCT ProductsID From Options WHERE OptOutFlag = 1)
		AND PR.eeProductTypeID <> '7' --Not an Amount based product
		AND (P.TerminationDate >= GetDate() OR P.TerminationDate IS NULL) --ttweb 2398
ORDER BY 	
		PR.ProductName,P.LastName

		




























GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_PreceptNotYetEnrolledReport]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_PreceptNotYetEnrolledReport]  TO [Campus_Reports]
GO

