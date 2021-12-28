if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_PremiumCarrierReportGrandTotal]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_PremiumCarrierReportGrandTotal]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


CREATE PROCEDURE dbo.Rpt_PremiumCarrierReportGrandTotal 
(@AdministrationID int, @RunDate DateTime, @OptionsID int,@EmployersID int, @GroupID int) 
WITH ENCRYPTION
AS



/**************************************************************************************************
FOR:		PremiumCarrierReport
CAMPUS VERSION:	4.5 
DATE CREATED:	[12/7/01] 
AUTHOR: 	[Wil Wong]
DESCRIPTION:	Detail listing of participants enrolled in an HMO Plan or Vision Plan showing coverage level, 
		employer premium,and any changes to coverage or coverage level	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/16/2002	JChospail	Incorporate changes for version 4.5
8/7/2002	JChospail	LEFT JOIN with PersonOrgValue  tables and again LEFT JOIN with orgvalue table table.
4/15/2003	sdarisipudi	Modified for Ver5.0 
***************************************************************************************************/

SET NOCOUNT ON


IF @RunDate IS NULL
	SET @RunDate = GETDATE()

SELECT 	DISTINCT EmployersLocation.EmployerKey AS Location,
		COUNT(Persons.SSN) AS RecordCount,
		SUM(CAST(ISNULL(PC.MonthlyPremium, 0) AS MONEY)) AS Premium
		
FROM 		(Persons
		INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
		INNER JOIN Classes ON Classes.eeClassID = Persons.eeClassID  AND Classes.EmployersID = Persons.EmployersID
		--INNER JOIN PersonOrgValue ON PersonOrgValue.PersonsID = Persons.PersonsID
		--INNER JOIN OrgFieldsValues ON PersonOrgValue.OrgField3ID = OrgFieldsValues.OrgFieldID
		)
		INNER JOIN (PersonCoverage PC INNER JOIN Options ON PC.OptionsID = Options.OptionsID LEFT JOIN OptionsCoverageLevels ON OptionsCoverageLevels.eeCoverageLevelsID = PC.eeCoverageLevelsID AND OptionsCoverageLevels.OptionsID = PC.OptionsID) ON Persons.PersonsID = PC.PersonsID
		LEFT JOIN PersonOrgValue ON PersonOrgValue.PersonsID = Persons.PersonsID
		LEFT JOIN OrgFieldsValues ON PersonOrgValue.OrgField3ID = OrgFieldsValues.OrgFieldID
WHERE 	
		EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND (PC.CoverageChangeDate <= @RunDate ) -- jchospail line included according to ttweb 1374
		AND (PC.CoverageEndDate IS NULL OR PC.CoverageEndDate >= @RunDate) -- jchospail 4/29/2002
		AND PC.OptionsID = @OptionsID	
		AND PC.EmployersID = @EmployersID	

GROUP BY 	EmployersLocation.EmployerKey
		

ORDER BY 	Location
























GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


GRANT  EXECUTE  ON [dbo].[Rpt_PremiumCarrierReportGrandTotal]  TO [Campus_Reports]
GO

