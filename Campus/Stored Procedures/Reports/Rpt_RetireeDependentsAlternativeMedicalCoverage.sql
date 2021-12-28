if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_RetireeDependentsAlternativeMedicalCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_RetireeDependentsAlternativeMedicalCoverage]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


/********************************************************************************
*								*	     
*	CREATED BY:     Wil Wong				*
*								*
*	DATE:		3/6/02				            	*
*								*	
*	VERSION:	1.2 (Last revised on 7/19/02)		*	
*								*
*								*
*	PURPOSE:  	PLIC needs a report that lists alternate	*
*			medical coverage for spouses and	*
*			dependents of retirees.  Dependents 	*
*			of retirees can have different medical 	*
*			coverage than those options		*
*			offered by PLIC.  This report will		*
*			capture that information as entered 	*
*			in CAMPUS by the employees and/or	*	
*			administrators				*
*								*
********************************************************************************/
/********* MODIFICATION HISTORY*******/	

-- Modified By Jchospail on 7/19/2002
-- Incorporate changes for version 4.5
-- Added EmployersID and GroupID parameters to the stored procedure. OrgField Values come from PersonOrgValue instead of Persons table. OrgDate values come from the PersonOrgDateValue table.

--Modified by Jchospail on 8/7/2002
--LEFT JOIN with PersonOrgValue  and PersonOrgDateValue tables and again LEFT JOIN with orgvalue  and orgdatevalue tables.

CREATE PROCEDURE dbo.Rpt_RetireeDependentsAlternativeMedicalCoverage (@AdministrationID int, @RunDate DateTime, @EmployersID int, @GroupID int) AS


SET NOCOUNT ON


IF @RunDate IS NULL
	SET @RunDate = GETDATE()

SELECT 	Persons.LastName AS EmployeeLastName,
		Persons.FirstName AS EmployeeFirstName,
		Persons.SSN,
		Options.OptionName AS EmployeeMedicalOption,
		OptionsCoverageLevels.CoverageName AS EECoverage,
		--PersonCoverage.CoverageBeginDate AS EffectiveDate,
		PersonCoverage.CoverageChangeDate AS EffectiveDate, -- jchospail 7/17/02 ttweb #1787
		PersonCoverage.CoverageEndDate AS TermDate,
		Dependents.LastName AS DependentLastName,
		Dependents.FirstName AS DependentFirstName,
		Dependents.SSN AS DependentSSN,
		RetireeAlternativeOption.OrgFieldValue AS AlternativeOption,
		AlternativeOptionFlag.OrgFieldValue AS OptionFlag,
		--Persons.OrgDate2 AS OptionEffectiveDate,
		--Persons.OrgDate3 AS OptionTermDate
		PD.OrgDate2 AS OptionEffectiveDate,
		PD.OrgDate3 AS OptionTermDate
	
FROM 		Persons INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
		--INNER JOIN OrgFieldsValues RetireeAlternativeOption ON Persons.OrgField4ID = RetireeAlternativeOption.OrgFieldID
		--INNER JOIN OrgFieldsValues AlternativeOptionFlag ON Persons.OrgField5ID = AlternativeOptionFlag.OrgFieldID
		--INNER JOIN PersonOrgValue PO ON PO.PersonsID = Persons.PersonsID
		--INNER JOIN PersonOrgDateValue PD ON PD.PersonsID = Persons.PersonsID
		--INNER JOIN OrgFieldsValues RetireeAlternativeOption ON PO.OrgField4ID = RetireeAlternativeOption.OrgFieldID
		--INNER JOIN OrgFieldsValues AlternativeOptionFlag ON PO.OrgField5ID = AlternativeOptionFlag.OrgFieldID 
		INNER JOIN Classes ON Classes.eeClassID = Persons.eeClassID  AND Classes.EmployersID = Persons.EmployersID
		INNER JOIN PersonCoverage ON PersonCoverage.PersonsID = Persons.PersonsID
		INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID AND Products.EmployersID = PersonCoverage.EmployersID
		INNER JOIN Options ON Options.OptionsID = PersonCoverage.OptionsID AND Options.EmployersID = PersonCoverage.EmployersID AND Options.ProductsID = PersonCoverage.ProductsID
		LEFT JOIN OptionsCoverageLevels ON PersonCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID AND PersonCoverage.OptionsID = OptionsCoverageLevels.OptionsID
		INNER JOIN Dependents ON Dependents.PersonsID = Persons.PersonsID
		LEFT JOIN PersonOrgValue PO ON PO.PersonsID = Persons.PersonsID
		LEFT JOIN PersonOrgDateValue PD ON PD.PersonsID = Persons.PersonsID
		LEFT JOIN OrgFieldsValues RetireeAlternativeOption ON PO.OrgField4ID = RetireeAlternativeOption.OrgFieldID
		LEFT JOIN OrgFieldsValues AlternativeOptionFlag ON PO.OrgField5ID = AlternativeOptionFlag.OrgFieldID 
WHERE 		
		EmpLocationAdmin.AdministrationID = @AdministrationID 
		--AND (Persons.OrgDate3 IS NULL OR Persons.OrgDate3 >= @RunDate) --jchospail 5/16/2002 required as in spec
		--AND (Persons.OrgDate2 <= @RunDate) --jchospail 5/16/2002 required  as in spec
		AND (PD.OrgDate3 IS NULL OR PD.OrgDate3 >= @RunDate) --jchospail 5/16/2002 required as in spec
		AND (PD.OrgDate2 <= @RunDate) --jchospail 5/16/2002 required  as in spec
		AND RetireeAlternativeOption.EmployerKey <> '0'
		AND AlternativeOptionFlag.EmployerKey <> '0'--jchospail 5/16/2002  filter out 'not applicable' options
		AND Classes.EmployerKey IN ('12','13','14','15','16','17','18','19','20')
		AND Products.EmployerKey = '1'
		AND Persons.EmployersID = @EmployersID -- restrict count to specific employer

ORDER BY 	EmployeeLastName,
		EmployeeFirstName,
	 	Persons.SSN,
		EmployeeMedicalOption,
		EECoverage,
	 	EffectiveDate,
	 	TermDate,
	 	DependentLastName,
		DependentFirstName,
	 	DependentSSN,
	 	AlternativeOption,
		OptionFlag,
	 	OptionEffectiveDate,
	 	OptionTermDate

















GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_RetireeDependentsAlternativeMedicalCoverage]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_RetireeDependentsAlternativeMedicalCoverage]  TO [Dev4_Reports]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_RetireeDependentsAlternativeMedicalCoverage]  TO [Config]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_RetireeDependentsAlternativeMedicalCoverage]  TO [configuser]
GO

