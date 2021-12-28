if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_SapientInsurancePlan]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_SapientInsurancePlan]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


/**************************************************************************************************
FOR:		Rpt_SapientInsurancePlan
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[7/24/02] 
AUTHOR: 	[Jigmet Chospail]
DESCRIPTION:	Return deduction amounts for all active enrollments
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
4/22/2003	sdarisipudi	Changed to V5.0
***************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_SapientInsurancePlan 
(@RunDate DateTime , @AdminID int , @EmployersID int, @GroupID int)
WITH ENCRYPTION
AS

SELECT	P.FirstName,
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
		P.DateOfBirth,
		Options.OptionName,
		OC.CoverageName AS CoverageName,
		PC.CoverageChangeDate AS [Effective Date],
		O1.OrgFieldValue AS Office,
		Employers.Name As EmployerName,
		eePersonStatus.Description AS Status,
		CASE PC.TaxFlag 
			WHEN '1' THEN PC.PayPeriodCostPre 
			ELSE PC.PayPeriodCostPost
		END AS PayPeriodCost
FROM
		Persons P
		INNER JOIN EmpLocationAdmin EA ON P.EmployersLocationID = EA.EmployersLocationID
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
		INNER JOIN PersonCoverage PC ON PC.PersonsID = P.PersonsID
		INNER JOIN eePersonStatus ON eePersonStatus.eePersonStatusID = P.eePersonStatusID
		INNER JOIN Options ON PC.OptionsID = Options.OptionsID
		LEFT JOIN PersonOrgValue PO ON PO.PersonsID = P.PersonsID
		--LEFT JOIN OrgFieldsValues O1 ON O1.OrgFieldID = P.OrgField1ID
		LEFT JOIN OrgFieldsValues O1 ON O1.OrgFieldID = PO.OrgField1ID
		LEFT OUTER JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
		AND OC.OptionsID = Options.OptionsID
WHERE
		EA.AdministrationID = @AdminID
		AND PC.CoverageChangeDate <= @RunDate
		AND (PC.CoverageEndDate >=@RunDate OR PC.CoverageEndDate IS NULL)	
		AND Options.OptOutFlag <> 1 -- Filter out optout records	
		AND P.EmployersID = @EmployersID
















GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_SapientInsurancePlan]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_SapientInsurancePlan]  TO [Campus_Reports]
GO

