if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_SapientExpectedPayrollDeduction]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_SapientExpectedPayrollDeduction]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



/**************************************************************************************************
FOR:		Rpt_SapientExpectedPayrollDeduction
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[7/24/02] 
AUTHOR: 	[Jigmet Chospail]
DESCRIPTION:	isplays expected deductions between two user-defined dates
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
8/26/2002	JChospail	ttweb 2347
4/22/2003	sdarisipudi	Changed to V5.0
***************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_SapientExpectedPayrollDeduction 
(@BeginDate DateTime, @EndDate DateTime,@AdminID int, @EmployersID int, @GroupID int)
WITH ENCRYPTION
AS

SELECT 	eePersonStatus.Description,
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
		(	Select 	Count(*) 
			From 	PayCalendar 
			Where 	PayCalendar.PayrollSnapDate 	BETWEEN (	
										CASE 
											WHEN @BeginDate > PC.CoverageChangeDate THEN 
												@BeginDate 
											ELSE PC.CoverageChangeDate 
										END
									     ) 
								AND 	     (	
										CASE 
											WHEN @EndDate < PC.CoverageEndDate OR  PC.CoverageEndDate IS NULL THEN
												@EndDate
											ELSE  PC.CoverageEndDate
										END
									     )
				AND PayCalendar.PayCycleID = PayCycle.PayCycleID
		) * (CASE TaxFlag WHEN '1' THEN PayPeriodCostPre ELSE PayPeriodCostPost END) AS [Expected Contribution],
		Options.OptionName,
		O1.OrgFieldValue AS Location,
		Employers.Name AS EmployerName
			
FROM		
		Persons P 
		INNER JOIN EmpLocationAdmin EA ON P.EmployersLocationID = EA.EmployersLocationID
		INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID
		INNER JOIN Options ON Options.OptionsID = PC.OptionsID
		INNER JOIN eePersonStatus ON eePersonStatus.eePersonStatusID = P.eePersonStatusID
		INNER JOIN PayCycle ON PayCycle.PayCycleID = P.PayCycleID
			AND PayCycle.EmployersID = P.EmployersID	
		LEFT JOIN PersonOrgValue PO ON PO.PersonsID = P.PersonsID
		--LEFT JOIN OrgFieldsValues O1 ON O1.OrgFieldID = P.OrgField1ID		
		LEFT JOIN OrgFieldsValues O1 ON O1.OrgFieldID = PO.OrgField1ID
WHERE 
		--P.EmployersLocationID IN (Select EmployersLocationID From EmpLocationAdmin Where AdministrationID = @AdminID)
		EA.AdministrationID = @AdminID
		AND PC.CoverageChangeDate <= @EndDate
		AND (PC.CoverageEndDate >= @BeginDate OR PC.CoverageEndDate IS NULL)
		AND Options.OptOutFlag <> 1
		AND Products.EmployerKey <> '50'
		AND PC.EmployersID = @EmployersID



























GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_SapientExpectedPayrollDeduction]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_SapientExpectedPayrollDeduction]  TO [Campus_Reports]
GO

