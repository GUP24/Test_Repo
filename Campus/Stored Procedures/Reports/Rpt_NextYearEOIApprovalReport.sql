
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


/**************************************************************************************************
FOR:		Next Year EOI Approval Report
CAMPUS VERSION:	1.1 
DATE CREATED:	[Date] 
AUTHOR: 	[Author]
DESCRIPTION:	List all the Pending, Approved or Rejected Enrollments
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
8/29/2002	Jchospail	Include reject reason for rejected records ttweb #2389
11/7/2002	Jchospail	Made changes according to the new spec version 1.1
3/30/2003	sdarisipudi	Modified for Ver5.0 
8/31/2010	sdarisipudi	Functionality for no records found
***************************************************************************************************/

CREATE PROCEDURE stage.Rpt_NextYearEOIApprovalReport 
(@AdminID int, @EmployersID int, @GroupID int )

AS

set nocount on

Declare @tmp table(Name varchar(100), SSN varchar(11), ProductName varchar(50),OptionName varchar(50),Volume decimal(18,2),PayPeriodCost decimal(18,2),Status varchar(50),ApprovalDate smalldatetime,Employer varchar(50),RejectReason varchar(200))

Insert into @tmp
SELECT 	P.LastName + ', ' + P.FirstName AS Name,
		P.SSN,
		NP.ProductName,
		NO.OptionName,
		PC.Volume,
		CASE PC.TaxFlag
			WHEN '1' THEN PC.PayPeriodCostPre
			ELSE PC.PayPeriodCostPost
		END AS PayPeriodCost,
		CASE PC.eeApprovalFlagID 
			WHEN '1' THEN 'Approved'
			WHEN '2' THEN 'Pending'
		END AS Status,
		PC.ApprovalDate,
		Employers.Name AS Employer,
		' ' AS RejectReason
FROM		
		Persons P
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
		INNER JOIN NextYearPendingPersCoverage PC ON P.PersonsID = PC.PersonsID
		INNER JOIN NextYearProducts NP ON NP.ProductsID = PC.ProductsID
		INNER JOIN NextYearOptions NO ON NO.OptionsID = PC.OptionsID
WHERE
		EA.AdministrationID = @AdminID	
		AND P.EmployersID = @EmployersID
		--AND (P.TerminationDate IS NULL OR P.TerminationDate >= GetDate())
		--AND (PC.CoverageEndDate > PC.CoverageChangeDate OR PC.CoverageEndDate IS NULL) -- 11/6/2002	
		AND ((PC.CoverageEndDate > PC.CoverageChangeDate  AND PC.CoverageEndDate > NP.ProductPlanStartDate) OR PC.CoverageEndDate IS NULL) -- 11/7/2002


UNION 

SELECT 	P.LastName + ', ' + P.FirstName AS Name,
		P.SSN,
		NP.ProductName,
		NO.OptionName,
		PC.Volume,
		CASE PC.TaxFlag
			WHEN '1' THEN PC.PayPeriodCostPre
			ELSE PC.PayPeriodCostPost
		END AS PayPeriodCost,
		'Rejected' AS Status,
		PC.DataChangeDate,
		Employers.Name AS Employer,
		PC.RejectionReason AS RejectReason
FROM		
		Persons P
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID	
		INNER JOIN RejectedNYPendingPersCoverage PC ON P.PersonsID = PC.PersonsID
		INNER JOIN NextYearProducts NP ON NP.ProductsID = PC.ProductsID
		INNER JOIN NextYearOptions NO ON NO.OptionsID = PC.OptionsID
WHERE
		EA.AdministrationID = @AdminID	
		AND P.EmployersID = @EmployersID
		--AND (P.TerminationDate IS NULL OR P.TerminationDate >= GetDate())
		--AND (PC.CoverageEndDate > PC.CoverageChangeDate OR PC.CoverageEndDate IS NULL) -- 11/6/2002	
		AND ((PC.CoverageEndDate > PC.CoverageChangeDate  AND PC.CoverageEndDate > NP.ProductPlanStartDate) OR PC.CoverageEndDate IS NULL) -- 11/7/2002


If (select count(*) from @tmp) = 0
	select '' [Name], '' [SSN], '' [ProductName], '' [OptionName], '' [Volume], '' [PayPeriodCost], '' [Status], '' [ApprovalDate], 'No Records Found' [Employer], '' [RejectReason]
else
	select * from @tmp


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


