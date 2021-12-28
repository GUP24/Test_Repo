if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_BlueOvalEmployeesNotEnrolled]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_BlueOvalEmployeesNotEnrolled]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO



/**************************************************************************************************
FOR:		Blue Oval Employees Not Enrolled Report
CAMPUS VERSION:	4.5 
DATE CREATED:	[9/18/02] 
AUTHOR: 	[Jigmet Chospail]
DESCRIPTION:	Display eligible employees who have not made enrollment elections
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
10/8/2002	Jchospail 	Put in correct BAFF codes for classes
04/102003	Sdarisipudi	Changes to V50
**************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_BlueOvalEmployeesNotEnrolled 
(@RunDate DateTime, @LocationID int, @AdminID int, @EmployersID int, @GroupID int)
WITH ENCRYPTION
AS

DECLARE 	@AsOfDate DateTime

SET		@AsOfDate = 	CAST(CAST(DATEPART(mm,@RunDate) AS varchar) + '/' + '1/' + CAST(DATEPART(YYYY,@RunDate) AS varchar) AS DateTime)

SELECT	P.LastName + ', ' + P.FirstName AS [Employee Name],
		P.SSN AS [Employee SSN],
		P.HireDate AS [Date Of Hire],
		CASE 
			WHEN 	DATEPART(DD,DATEADD(DD,120,P.HireDate)) = 1 THEN
				DATEADD(DD,120,P.HireDate)
			ELSE
				CAST(CAST(DATEPART(mm,DATEADD(mm,1,P.HireDate +120)) AS varchar) + '/' + '1/' + CAST(DATEPART(YYYY,DATEADD(mm,1,P.HireDate +120)) AS varchar) AS DateTime) 
		END
		AS [Effective Date],
		Employers.Name AS [Employer],
		@AsOfDate AS [As Of Date]

FROM		
		Persons P
		INNER JOIN Classes ON P.eeClassID = Classes.eeClassID 
		AND Classes.EmployersID = P.EmployersID
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
WHERE 
		EA.AdministrationID = @AdminID
		AND EA.EmployersLocationID = @LocationID
		AND P.EmployersId = @EmployersID
		--AND Classes.EmployerKey IN ('001','002','003','004','005')		
		AND Classes.EmployerKey IN ('1','2','3','4','5')	-- 10/8/2002	
		AND P.PersonsID NOT IN 	(
							SELECT 	PersonsID
							FROM		PersonCoverage PC 
							WHERE	EmployersID = @EmployersID
						)
		AND P.eeClassID IN 		(
							SELECT 	eeClassID
							FROM		ClassesOptions 
							WHERE	EmployersID = @EmployersID
						)		
		AND	(((DATEDIFF(dd,@AsOfDate,P.TerminationDate) = 0  OR DATEDIFF(dd,@AsOfDate,P.TerminationDate) > 0 ) AND (DATEDIFF(dd,GetDate(),P.TerminationDate) = 0  OR DATEDIFF(dd,GetDate(),P.TerminationDate) > 0 )) OR P.TerminationDate IS NULL    	)
		AND 	(DATEDIFF(dd,P.HireDate,@AsOfDate-120 ) = 0 OR DATEDIFF(dd,P.HireDate,@AsOfDate-120 ) > 0)
















GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_BlueOvalEmployeesNotEnrolled]  TO [Campus_Reports]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_BlueOvalEmployeesNotEnrolled]  TO [eeCampus]
GO

