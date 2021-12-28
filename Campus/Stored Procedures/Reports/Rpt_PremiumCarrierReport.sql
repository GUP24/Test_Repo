if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_PremiumCarrierReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_PremiumCarrierReport]
GO

SET QUOTED_IDENTIFIER  OFF SET ANSI_NULLS  ON 
GO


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
4/12/2003	sdarisipudi	Modified for Ver5.0 
9/4/2003	pphillips	Added four fields per TTWEB #4802
***************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_PremiumCarrierReport 
(@AdministrationID int, @RunDate DateTime, @OptionsID int,@EmployersID int, @GroupID int) 
WITH ENCRYPTION
AS


SET NOCOUNT ON


IF @RunDate IS NULL
	SET @RunDate = GETDATE()
create table #OrgValueLookup
(PersonsID int, ValueID int, OrgFieldValue varchar(100))

insert into #OrgValueLookup 
select Persons.PersonsID, 3, OrgFieldsValues.OrgFieldValue  
from Persons
inner join PersonOrgValue on PersonOrgValue.PersonsID = Persons.PersonsID
inner join OrgFieldsValues on OrgFieldsValues.OrgFieldID = PersonOrgValue.OrgField3ID
where  Persons.EmployersID = 4
UNION
select Persons.PersonsID, 4, OrgFieldsValues.OrgFieldValue  
from Persons
inner join PersonOrgValue on PersonOrgValue.PersonsID = Persons.PersonsID
inner join OrgFieldsValues on OrgFieldsValues.OrgFieldID = PersonOrgValue.OrgField4ID
where  Persons.EmployersID = 4
UNION
select Persons.PersonsID, 5, OrgFieldsValues.OrgFieldValue  
from Persons
inner join PersonOrgValue on PersonOrgValue.PersonsID = Persons.PersonsID
inner join OrgFieldsValues on OrgFieldsValues.OrgFieldID = PersonOrgValue.OrgField5ID
where  Persons.EmployersID = 4

order by Persons.PersonsID

SELECT 	DISTINCT Options.OptionName AS ProductOptionName, 
		EmployersLocation.EmployerKey AS Location,
		OVL3.OrgFieldValue As AccountGroup,
		Persons.SSN,
		CASE WHEN Persons.MiddleName IS NULL THEN Persons.LastName + ', ' + Persons.FirstName ELSE Persons.LastName + ', ' + Persons.FirstName + ' ' + Persons.MiddleName END AS EmployeeName,
		Classes.ClassName AS BenefitEligibleClass,
		OptionsCoverageLevels.CoverageName AS CoverageLevel,
		PC.CoverageBeginDate AS CoverageEffectiveDate,
		PC.CoverageChangeDate,
		CAST(ISNULL(PC.MonthlyPremium, 0) AS MONEY) AS MonthlyPremium, -- jchospail  added the MonthlyPremium label which was blank earlier
		OVL4.OrgFieldValue As RetireeAlternativeOption,
		OVL5.OrgFieldValue As AlternativeOptionFlag,
		AlternativeOptionStartDate = PersonOrgDateValue.OrgDate2,
		AlternativeOptionEndDate = PersonOrgDateValue.OrgDate3		
		
FROM 		(Persons
		INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
		INNER JOIN Classes ON Classes.eeClassID = Persons.eeClassID  AND Classes.EmployersID = Persons.EmployersID)
		--INNER JOIN PersonOrgValue ON PersonOrgValue.PersonsID = Persons.PersonsID
		--INNER JOIN OrgFieldsValues ON PersonOrgValue.OrgField3ID = OrgFieldsValues.OrgFieldID)
		INNER JOIN (PersonCoverage PC INNER JOIN Options ON PC.OptionsID = Options.OptionsID LEFT JOIN OptionsCoverageLevels ON OptionsCoverageLevels.eeCoverageLevelsID = PC.eeCoverageLevelsID AND OptionsCoverageLevels.OptionsID = PC.OptionsID) ON Persons.PersonsID = PC.PersonsID
--		LEFT JOIN PersonOrgValue ON PersonOrgValue.PersonsID = Persons.PersonsID
--		LEFT JOIN OrgFieldsValues ON PersonOrgValue.OrgField3ID = OrgFieldsValues.OrgFieldID
		inner join #OrgValueLookup OVL3 on OVL3.PersonsID = Persons.PersonsID and OVL3.ValueID = 3
		inner join #OrgValueLookup OVL4 on OVL4.PersonsID = Persons.PersonsID and OVL4.ValueID = 4
		inner join #OrgValueLookup OVL5 on OVL5.PersonsID = Persons.PersonsID and OVL5.ValueID = 5
		inner join PersonOrgDateValue on PersonOrgDateValue.PersonsID = Persons.PersonsID

		
WHERE 	
		EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND (PC.CoverageChangeDate <= @RunDate ) -- jchospail  according to ttweb 1374 this line was included
		AND (PC.CoverageEndDate IS NULL OR PC.CoverageEndDate >= @RunDate) -- jchospail  4/29/2002
		AND PC.OptionsID = @OptionsID
		AND PC.EmployersID = @EmployersID		

/* GROUP BY 	EmployersLocation.EmployerKey,
		OrgFieldsValues.OrgFieldValue,
		Options.OptionName,
		CAST(ISNULL(PC.MonthlyPremium, 0) AS MONEY),
		Persons.SSN,
		Persons.LastName,
		Persons.FirstName,
		Persons.MiddleName,
		Classes.ClassName,
		OptionsCoverageLevels.CoverageName,
		PC.CoverageBeginDate,
		PC.CoverageChangeDate
*/

ORDER BY 	Location, 
		AccountGroup, 
		ProductOptionName


DROP TABLE #OrgValueLookup

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_PremiumCarrierReport]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_PremiumCarrierReport]  TO [Campus_Reports]
GO
