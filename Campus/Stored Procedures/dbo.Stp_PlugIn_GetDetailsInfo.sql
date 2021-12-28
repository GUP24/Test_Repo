
if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_PlugIn_GetDetailsInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_PlugIn_GetDetailsInfo]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.Stp_PlugIn_GetDetailsInfo
(
@lPersonsID int, @lEmployersID int, @lProductsID int, @lDependentsID int,  @iInfoFlag int)

WITH ENCRYPTION
AS

/**************************************************************************************************
FOR:		[PlugIn]
CAMPUS VERSION: [5.0]
DATE CREATED:	[1/21/2003]
AUTHOR: 	[sdarisipudi]
DESCRIPTION:	PlugIn stored procedure. when calling the function FormXMLRequest(FName, n, rParamArray),
		the input required for different XML is given by this procedure through object.

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
___________________________________________________________________________________________________
03/14/2003	tamara		Added Case SalaryTypesName inside case 8
03/27/2003	sdarisipudi	DependentsID returned for case 11 and case ELSE
04/02/2003	sdarisipudi	Dependents MapperID returned for cases 10,11,12 and ELSE; SalaryTypesName for type 7
04/03/2003	sdarisipudi	Based on Same Address Flag for Dep and AddDep, Address is returned for cases 10,11,12,else
**************************************************************************************************/


DECLARE @cmd 			varchar(8000),
	@SalaryTypesID 		int,
	@NYSalaryTypesID 	int

Select @SalaryTypesID = SalaryTypesID  from Products where ProductsID = ltrim(@lProductsID)
Select @NYSalaryTypesID = SalaryTypesID  from NextYearProducts where ProductsID = ltrim(@lProductsID)
	
set @cmd = ''
SELECT @cmd = 
CASE @iInfoFlag  
WHEN	1	THEN	-- Person Personal Information
	'SELECT     Persons.FirstName, Persons.LastName, Persons.MiddleName, Persons.eeSalutationID, eeSalutation.Description, Persons.NameSuffix, Persons.eeGenderID, 
                      eeGender.GenderName, Persons.eeMaritalStatusID, eeMaritalStatus.MaritalStatusName, Persons.Email, Persons.HomePhone, Persons.Fax, 
                      Persons.Address, Persons.Address2, Persons.City, Persons.State, Persons.Zip, Persons.County, Persons.Country, Persons.SSN, Persons.TaxID, 
                      Persons.DateOfBirth, Persons.BirthState, Persons.WorkPhone, Persons.CellularPhone, Persons.HireDate, Persons.ClassDate, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),Persons.DataChangeDate) as DataChangeDate 
	FROM         Persons INNER JOIN
                      eeSalutation ON Persons.eeSalutationID = eeSalutation.eeSalutationID INNER JOIN
                      eeMaritalStatus ON Persons.eeMaritalStatusID = eeMaritalStatus.eeMaritalStatusID INNER JOIN
                      eeGender ON Persons.eeGenderID = eeGender.eeGenderID
	WHERE 	PERSONS.PERSONSID = ' + ltrim(@lPersonsID)

WHEN	2	THEN	-- Person Company Related Info
	'SELECT       Employers.Name as EmployersName, Persons.EmployersLocationID, EmployersLocation.Name as EmployersLocationName, Persons.eeClassID, Classes.ClassName, 
                      Persons.PreviouseeClassID, Persons.eePersonStatusID, EmployerPersonStatus.PersonStatusName, Persons.Title, Persons.OccupationCode, 
                      Persons.PayCheckFreq, Persons.HoursWorkedPerWeek, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),Persons.DataChangeDate) as DataChangeDate 
	FROM          Persons INNER JOIN
                      Employers ON Persons.EmployersID = Employers.EmployersID INNER JOIN
                      EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID AND 
                      Persons.EmployersID = EmployersLocation.EmployersID INNER JOIN
                      Classes ON Persons.EmployersID = Classes.EmployersID AND Persons.EmployersID = Classes.EmployersID AND 
                      Persons.eeClassID = Classes.eeClassID INNER JOIN
                      EmployerPersonStatus ON Persons.eePersonStatusID = EmployerPersonStatus.eePersonStatusID AND 
                      Persons.EmployersID = EmployerPersonStatus.EmployersID
	WHERE 	PERSONSID =  ' + ltrim(@lPersonsID)

WHEN	3	THEN	-- Person Company Additional info
	'SELECT     PersonInfoValue.InfoField1, PersonInfoValue.InfoField2, PersonInfoValue.InfoField3, PersonInfoValue.InfoField4, PersonInfoValue.InfoField5, 
                      PersonInfoValue.InfoField6, PersonInfoValue.InfoField7, PersonInfoValue.InfoField8, PersonOrgDateValue.OrgDate1, PersonOrgDateValue.OrgDate2, 
                      PersonOrgDateValue.OrgDate3, PersonOrgDateValue.OrgDate4, PersonOrgDateValue.OrgDate5, PersonOrgValue.OrgField1ID, 
                      PersonOrgValue.OrgField2ID, PersonOrgValue.OrgField3ID, PersonOrgValue.OrgField4ID, PersonOrgValue.OrgField5ID, PersonOrgValue.OrgField6ID, 
                      PersonOrgValue.OrgField7ID, PersonOrgValue.OrgField8ID, PersonOrgValue.OrgField9ID, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),PersonInfoValue.DataChangeDate) as DataChangeDate ,
		      dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),PersonOrgValue.DataChangeDate) as DataChangeDate , dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),PersonOrgDateValue.DataChangeDate) as DataChangeDate 
	FROM         Persons LEFT OUTER JOIN PersonInfoValue ON Persons.PersonsID = PersonInfoValue.PERSONSID
			LEFT OUTER JOIN PersonOrgValue ON Persons.PersonsID = PersonOrgValue.PersonsID 
			LEFT OUTER JOIN PersonOrgDateValue ON Persons.PersonsID = PersonOrgDateValue.PersonsID
	WHERE	Persons.PersonsID = ' + ltrim(@lPersonsID)

WHEN	4	THEN	-- Person Benefits Related Info
	'SELECT     BirthState, HandiCapStatus, HCEFlag, MedicareABeginDate, MedicareAEndDate, MedicareBBegindate, MedicareBEndDate, MedicareNumber, 
                      MedicareReason, OverrideEligibilityFlag, OverrideState, OverrideZip, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),DataChangeDate) as DataChangeDate 
	FROM         Persons
	WHERE	PERSONSID = ' + ltrim(@lPersonsID)

WHEN	5	THEN	-- Person Current Salary Info
	'SELECT     PayCycle.PayCycleID, PayCycle.PayCycleName, PayCycle.NbOfPayChecks, PersonSalaryValue.Salary1Value, PersonSalaryValue.Salary2Value, 
                      PersonSalaryValue.Salary3Value, PersonSalaryValue.Salary4Value, PersonSalaryValue.Salary5Value, PersonSalaryValue.Salary6Value, 
                      PersonSalaryValue.Salary7Value, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),PersonSalaryValue.DataChangeDate) as DataChangeDate 
	FROM         PersonSalaryValue INNER JOIN
                      Persons ON PersonSalaryValue.PersonsID = Persons.PersonsID AND PersonSalaryValue.EmployersID = Persons.EmployersID INNER JOIN
                      PayCycle ON Persons.PayCycleID = PayCycle.PayCycleID AND Persons.EmployersID = PayCycle.EmployersID
	WHERE	PERSONS.PERSONSID = ' + ltrim(@lPersonsID)

WHEN	6	THEN	-- Person Next Year Salary Info
	'SELECT     NextYearPayCycle.PayCycleID, NextYearPayCycle.PayCycleName, NextYearPayCycle.NbOfPayChecks, NextYearSalaries.Salary1Value, 
                      NextYearSalaries.Salary2Value, NextYearSalaries.Salary3Value, NextYearSalaries.Salary4Value, NextYearSalaries.Salary5Value, 
                      NextYearSalaries.Salary6Value, NextYearSalaries.Salary7Value, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),NextYearSalaries.DataChangeDate) as DataChangeDate 
	FROM         NextYearSalaries INNER JOIN
                      NextYearPayCycle ON NextYearSalaries.PayCycleID = NextYearPayCycle.PayCycleID
	WHERE NEXTYEARSALARIES.PERSONSID = ' + ltrim(@lPersonsID)

WHEN	7	THEN	-- Next Year Product Info

	'SELECT     ProductsID, eeProductTypeID, ProductName, ProductLongName, MaxProdVolumeCombinedID, GuaranteedIssue, GuaranteedIssueSalMultiple, 
                      MaximumVolume, MinimumVolume, MaxVolSalMultiple, SalaryTypesID, RoundingSalaryRuleID, RoundingVolumeRuleID, RoundingCostRuleID, 
                      NewHireMaxVolume, NewHireMaxVolSalMultiple, NewHireGI, NewHireGISalMultiple, EOIProcessFlag, EOIStepLimitProcessFlag, ProductView, Prorate, 
                      COBRA_Flag, DependentFlag, BeneficiaryFlag, ShowVolumeFlag, ShowDuplicateCovAmtFlag, ViewCostFlag, BenForceFlag, TaxBasis, IsAutomatic, 
                      DependentCheckFlag, ApplyMaxSalaryFlag, MaxSalary, BaseDateForCostAgeCalculationID, BaseDateForProductAvailibilityID, ProductAvailibilityYears,
                       ProductStartAppFlag, ProductStartDate, ProductTerminationAppFlag, ProductTerminationDate, TaxSelectionFlag, GrandFatherProductFlag, 
                      ProductCampusTypeFlag, BeneficiaryEmployeeFlag, ProductPlanStartDate, ProductPlanEndDate, ConfirmationPageFlag, SalaryEligibilityFlag, 
                      SalaryMinCheckFlag, SalaryEligibilityMinAmount, SalaryEligibilityMinProcessFlag, SalaryMaxCheckFlag, SalaryEligibilityMaxAmount, 
                      SalaryEligibilityMaxProcessFlag, HireDateUseFlag, SalaryCorridor, GeneralPurposeFlag, GeneralPurposeDate, GeneralPurposeID, 
                      GeneralPurposeString, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),DataChangeDate) as DataChangeDate , 
			SalaryTypesName = case ' +  ltrim(@NYSalaryTypesID) + 
				' when 1 then (Select Salary1Label from NextYearSalLabels where EmployersID = ' + ltrim(@lEmployersID) + ')
				when 2 then (Select Salary2Label from NextYearSalLabels where EmployersID = ' + ltrim(@lEmployersID) + ')
				when 3 then (Select Salary3Label from NextYearSalLabels where EmployersID = ' + ltrim(@lEmployersID) + ')
				when 4 then (Select Salary4Label from NextYearSalLabels where EmployersID = ' + ltrim(@lEmployersID) + ')
				when 5 then (Select Salary5Label from NextYearSalLabels where EmployersID = ' + ltrim(@lEmployersID) + ')
				when 6 then (Select Salary6Label from NextYearSalLabels where EmployersID = ' + ltrim(@lEmployersID) + ')
				when 7 then (Select Salary7Label from NextYearSalLabels where EmployersID = ' + ltrim(@lEmployersID) + ')
			END 
	FROM         NextYearProducts
	WHERE	PRODUCTSID = ' + ltrim(@lProductsID)

WHEN	8	THEN	-- Current Year Product Info
	'SELECT     ProductsID, ProductName, eeProductTypeID, ProductLongName, MaxProdVolumeCombinedID, GuaranteedIssue, GuaranteedIssueSalMultiple, 
                      MaximumVolume, MinimumVolume, MaxVolSalMultiple, SalaryTypesID, RoundingSalaryRuleID, RoundingVolumeRuleID, RoundingCostRuleID, 
                      NewHireMaxVolume, NewHireMaxVolSalMultiple, NewHireGI, NewHireGISalMultiple, EOIProcessFlag, EOIStepLimitProcessFlag, ProductView, Prorate, 
                      COBRA_Flag, DependentFlag, BeneficiaryFlag, ShowVolumeFlag, ShowDuplicateCovAmtFlag, ViewCostFlag, BenForceFlag, TaxBasis, IsAutomatic, 
                      DependentCheckFlag, ApplyMaxSalaryFlag, MaxSalary, BaseDateForCostAgeCalculationID, BaseDateForProductAvailibilityID, ProductAvailibilityYears,
                      ProductStartAppFlag, ProductStartDate, ProductTerminationAppFlag, ProductTerminationDate, TaxSelectionFlag, GrandFatherProductFlag, 
                      ProductCampusTypeFlag, BeneficiaryEmployeeFlag, ProductPlanStartDate, ProductPlanEndDate, ConfirmationPageFlag, SalaryEligibilityFlag, 
                      SalaryMinCheckFlag, SalaryEligibilityMinAmount, SalaryEligibilityMinProcessFlag, SalaryMaxCheckFlag, SalaryEligibilityMaxAmount, 
                      SalaryEligibilityMaxProcessFlag, HireDateUseFlag, SalaryCorridor, GeneralPurposeFlag, GeneralPurposeDate, GeneralPurposeID, 
                      GeneralPurposeString, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),DataChangeDate) as DataChangeDate ,
		      SalaryTypesName = case ' +  ltrim(@SalaryTypesID) + 
				' when 1 then (Select Salary1Label from EmployerSalaryLabel where EmployersID = ' + ltrim(@lEmployersID) + ')
				when 2 then (Select Salary2Label from EmployerSalaryLabel where EmployersID = ' + ltrim(@lEmployersID) + ')
				when 3 then (Select Salary3Label from EmployerSalaryLabel where EmployersID = ' + ltrim(@lEmployersID) + ')
				when 4 then (Select Salary4Label from EmployerSalaryLabel where EmployersID = ' + ltrim(@lEmployersID) + ')
				when 5 then (Select Salary5Label from EmployerSalaryLabel where EmployersID = ' + ltrim(@lEmployersID) + ')
				when 6 then (Select Salary6Label from EmployerSalaryLabel where EmployersID = ' + ltrim(@lEmployersID) + ')
				when 7 then (Select Salary7Label from EmployerSalaryLabel where EmployersID = ' + ltrim(@lEmployersID) + ')
       		      End  
	FROM         Products
	WHERE	PRODUCTSID = ' + ltrim(@lProductsID)

WHEN	9	THEN	-- Employer Info
	'SELECT     EmployersID, Name, FEDID, EmployerURL, CurrentBenefitFlag, BeneficiaryShowFlag, DependentShowFlag, EncryptPasswordFlag, 
                      DomesticPartnerFlag, AddressChangeFlag, ShowPremiumCostFlag, ReInstatementMaxDays, NotReInstatementMaxDays, LogonSecurityFlag, 
                      UniqueKey, AutomaticDependentCovFlag, UserIDPWDChangeFlag, ForcedSeqStepFlag, AddlDependentDataFlag, AddlDepHealthDataFlag, 
                      AddlDepSchoolDataFlag, AddlDepCustodialDataFlag, AddlDepMailDataFlag, AddlDepEmpInfoDataFlag, GroupEmployerID, FromEmailName, 
                      FromEmailID, SICCode, BenefitBankType, BenefitBankDescription, CensusLoadUserFlag, DefaultUserPwdFlag, GroupEmployerTypeFlag, 
                      TemplateFlag, CYBenefitSummaryTemplate, NYBenefitSummaryTemplate, SalaryIllustrationFlag, SignatureTypeFlag, 
		      CurrentBenefitShowFlag, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),DataChangeDate) as DataChangeDate 	     
	FROM         Employers
	WHERE EMPLOYERSID = ' + ltrim(@lEmployersID)

WHEN	10	THEN	-- Dependent Info

CASE WHEN (Select SameAddressAsPerson from dependents where DependentsID = @lDependentsID) <> 1 THEN

	'select  d.DependentsID, d.FirstName, d.LastName, d.MiddleName, d.MapperID, 
		d.IsBeneficiary, d.eeGenderID, G.GenderName,  d.SSN , d.TaxID,
		d.DateOfBirth, d.eeMaritalStatusID, MS.MaritalStatusName, d.SameAddressAsPerson,
		d.Address, d.Address2, d.County, d.State, d.Country, d.Zip,
		d.HomePhone, d.WorkPhone, d.Email,  d.eeSalutationID, S.Description,  
		d.NameSuffix, d.eeDependentRelationID, DR.RelationShipName, d.eeDependentStatusID,
		DS.DependentStatusName,  d.MedicareABeginDate, d.MedicareAEndDate, d.MedicareBBeginDate,
		d.MedicareBEndDate, d.MedicareNumber, d.MedicareReason, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),d.DataChangeDate) as DataChangeDate     
	from Dependents d Left Outer Join eeGender G on d.eeGenderID = G.eeGenderID
		Left Outer Join eeMaritalStatus MS on d.eeMaritalStatusID = MS.eeMaritalStatusID
		Left Outer Join eeSalutation S on d.eeSalutationID = S.eeSalutationID
		Left Outer Join eeDependentRelation DR on d.eeDependentRelationID = DR.eeDependentRelationID
		Left Outer Join eeDependentStatus DS on d.eeDependentStatusID = DS.eeDependentStatusID
	where d.DependentsID = ' + ltrim(@lDependentsID) 
ELSE
	'select  d.DependentsID, d.FirstName, d.LastName, d.MiddleName, d.MapperID, 
		d.IsBeneficiary, d.eeGenderID, G.GenderName,  d.SSN , d.TaxID,
		d.DateOfBirth, d.eeMaritalStatusID, MS.MaritalStatusName, d.SameAddressAsPerson,
		P.Address, P.Address2, P.County, P.State, P.Country, P.Zip,
		d.HomePhone, d.WorkPhone, d.Email,  d.eeSalutationID, S.Description,  
		d.NameSuffix, d.eeDependentRelationID, DR.RelationShipName, d.eeDependentStatusID,
		DS.DependentStatusName,  d.MedicareABeginDate, d.MedicareAEndDate, d.MedicareBBeginDate,
		d.MedicareBEndDate, d.MedicareNumber, d.MedicareReason, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),d.DataChangeDate) as DataChangeDate        
	from Dependents d 
		INNER JOIN PERSONS P ON d.PersonsID = P.PersonsID 
		Left Outer Join eeGender G on d.eeGenderID = G.eeGenderID
		Left Outer Join eeMaritalStatus MS on d.eeMaritalStatusID = MS.eeMaritalStatusID
		Left Outer Join eeSalutation S on d.eeSalutationID = S.eeSalutationID
		Left Outer Join eeDependentRelation DR on d.eeDependentRelationID = DR.eeDependentRelationID
		Left Outer Join eeDependentStatus DS on d.eeDependentStatusID = DS.eeDependentStatusID
	where d.DependentsID = ' + ltrim(@lDependentsID) 
END

WHEN	11	THEN	-- Additional Dependent Info 

CASE WHEN EXISTS (Select * from DependentsAdditionalInfo where DependentsID = @lDependentsID) THEN 
	CASE WHEN (Select SameMailingAddressFlag from DependentsAdditionalInfo where DependentsID = @lDependentsID) <> 1 THEN
	'select	Dep.DependentsID, Dep.MapperID, DA.BirthState, DA.GrossAnnualPay, DA.HoursWorkedPerWeek, DA.JobTitle, DA.HireDate, DA.EmpName, DA.EmpAddress, DA.EmpAddress1, DA.EmpCity, DA.EmpState, 
		DA.EmpZip, DA.EmpPhone, DA.EmpFTID, DA.CurrentlyWorking, DA.OccupationCode, DA.NamePrefix, DA.HealthRelatedCode, DA.Height, DA.Weight, DA.SameMailingAddressFlag,
		DA.MailAddress, DA.MailAddress1, DA.MailCity, DA.MailState, DA.MailZip, DA.MailCounty, DA.MailCountry, DA.SchoolName, DA.SchoolAddress, DA.SchoolAddress1,
		DA.SchoolCity, DA.SchoolState, DA.SchoolZip, DA.SchoolPhone, DA.CustodialFlag, DA.ResponsiblePersonCode, DA.CustodialFirstName, DA.CustodialLastName, 
		DA.CustodialAddress, DA.CustodialAddress1, DA.CustodialCity, DA.CustodialState, DA.CustodialZip, DA.CustodialPhone, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),DA.DataChangeDate) as DataChangeDate 
	from Dependents Dep Left Outer Join DependentsAdditionalInfo DA on Dep.DependentsID = DA.Dependentsid
	where Dep.DependentsID = ' + ltrim(@lDependentsID)
	ELSE
	'select	Dep.DependentsID, Dep.MapperID, DA.BirthState, DA.GrossAnnualPay, DA.HoursWorkedPerWeek, DA.JobTitle, DA.HireDate, DA.EmpName, DA.EmpAddress, DA.EmpAddress1, DA.EmpCity, DA.EmpState, 
		DA.EmpZip, DA.EmpPhone, DA.EmpFTID, DA.CurrentlyWorking, DA.OccupationCode, DA.NamePrefix, DA.HealthRelatedCode, DA.Height, DA.Weight, DA.SameMailingAddressFlag,
		P.Address AS [MailAddress], P.Address2 AS [MailAddress1], P.City AS [MailCity], P.State AS [MailState], P.Zip AS [MailZip], P.County AS [MailCounty], P.Country AS [MailCountry], DA.SchoolName, DA.SchoolAddress, DA.SchoolAddress1,
		DA.SchoolCity, DA.SchoolState, DA.SchoolZip, DA.SchoolPhone, DA.CustodialFlag, DA.ResponsiblePersonCode, DA.CustodialFirstName, DA.CustodialLastName, 
		DA.CustodialAddress, DA.CustodialAddress1, DA.CustodialCity, DA.CustodialState, DA.CustodialZip, DA.CustodialPhone, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),DA.DataChangeDate) as DataChangeDate 
	from 	Dependents Dep 
		INNER JOIN Persons P ON Dep.PersonsID = P.PersonsID 
		Left Outer Join DependentsAdditionalInfo DA on Dep.DependentsID = DA.Dependentsid 
	where 	Dep.DependentsID = ' + ltrim(@lDependentsID)
	END 
ELSE
	'select	Dep.DependentsID, Dep.MapperID, DA.BirthState, DA.GrossAnnualPay, DA.HoursWorkedPerWeek, DA.JobTitle, DA.HireDate, DA.EmpName, DA.EmpAddress, DA.EmpAddress1, DA.EmpCity, DA.EmpState, 
		DA.EmpZip, DA.EmpPhone, DA.EmpFTID, DA.CurrentlyWorking, DA.OccupationCode, DA.NamePrefix, DA.HealthRelatedCode, DA.Height, DA.Weight, DA.SameMailingAddressFlag,
		DA.MailAddress, DA.MailAddress1, DA.MailCity, DA.MailState, DA.MailZip, DA.MailCounty, DA.MailCountry, DA.SchoolName, DA.SchoolAddress, DA.SchoolAddress1,
		DA.SchoolCity, DA.SchoolState, DA.SchoolZip, DA.SchoolPhone, DA.CustodialFlag, DA.ResponsiblePersonCode, DA.CustodialFirstName, DA.CustodialLastName, 
		DA.CustodialAddress, DA.CustodialAddress1, DA.CustodialCity, DA.CustodialState, DA.CustodialZip, DA.CustodialPhone, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),DA.DataChangeDate) as DataChangeDate  
	from Dependents Dep Left Outer Join DependentsAdditionalInfo DA on Dep.DependentsID = DA.Dependentsid
	where Dep.DependentsID = ' + ltrim(@lDependentsID)
END

WHEN	12	THEN	-- All Dependent Beneficiary Info for Person

CASE WHEN (Select SameAddressAsPerson from dependents where DependentsID = @lDependentsID) <> 1 THEN 

	'SELECT     Dependents.DependentsID, Dependents.MapperID, Dependents.FirstName, Dependents.LastName, Dependents.MiddleName, Dependents.IsBeneficiary, 
                      Dependents.NameSuffix, Dependents.eeGenderID, eeGender.GenderName, Dependents.SSN, Dependents.TaxID, Dependents.DateOfBirth, Dependents.eeMaritalStatusID, 
                      eeMaritalStatus.MaritalStatusName, Dependents.SameAddressAsPerson, Dependents.Address, Dependents.Address2, Dependents.City, 
                      Dependents.State, Dependents.Zip, Dependents.Email, Dependents.Title, Dependents.County, Dependents.Country, Dependents.HomePhone, 
                      Dependents.WorkPhone, Dependents.DeathDate, Dependents.eeSalutationID, eeSalutation.Description, Dependents.eeDependentRelationID, 
                      eeDependentRelation.RelationShipName, Dependents.eeDependentStatusID, eeDependentStatus.DependentStatusName, 
                      Dependents.MedicareABeginDate, Dependents.MedicareAEndDate, Dependents.MedicareBBeginDate, Dependents.MedicareBEndDate, 
                      Dependents.MedicareNumber, Dependents.MedicareReason, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),Dependents.DataChangeDate) as DataChangeDate 
	FROM         Dependents LEFT OUTER JOIN
                      eeMaritalStatus ON Dependents.eeMaritalStatusID = eeMaritalStatus.eeMaritalStatusID LEFT OUTER JOIN
                      eeSalutation ON Dependents.eeSalutationID = eeSalutation.eeSalutationID LEFT OUTER JOIN
                      eeDependentStatus ON Dependents.eeDependentStatusID = eeDependentStatus.eeDependentStatusID LEFT OUTER JOIN
                      eeDependentRelation ON Dependents.eeDependentRelationID = eeDependentRelation.eeDependentRelationID LEFT OUTER JOIN
		      eeGender ON Dependents.eeGenderID = eeGender.eeGenderID 
	WHERE 	DEPENDENTSID = ' + ltrim(@lDependentsID)
ELSE 
	'SELECT     Dependents.DependentsID, Dependents.MapperID, Dependents.FirstName, Dependents.LastName, Dependents.MiddleName, Dependents.IsBeneficiary, 
                      Dependents.NameSuffix, Dependents.eeGenderID, eeGender.GenderName, Dependents.SSN, Dependents.TaxID, Dependents.DateOfBirth, Dependents.eeMaritalStatusID, 
                      eeMaritalStatus.MaritalStatusName, Dependents.SameAddressAsPerson, P.Address, P.Address2, P.City, 
                      P.State, P.Zip, Dependents.Email, Dependents.Title, P.County, P.Country, Dependents.HomePhone, 
                      Dependents.WorkPhone, Dependents.DeathDate, Dependents.eeSalutationID, eeSalutation.Description, Dependents.eeDependentRelationID, 
                      eeDependentRelation.RelationShipName, Dependents.eeDependentStatusID, eeDependentStatus.DependentStatusName, 
                      Dependents.MedicareABeginDate, Dependents.MedicareAEndDate, Dependents.MedicareBBeginDate, Dependents.MedicareBEndDate, 
                      Dependents.MedicareNumber, Dependents.MedicareReason, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),Dependents.DataChangeDate) as DataChangeDate 
	FROM         Dependents 
			INNER JOIN PERSONS P ON Dependents.PersonsID = P.PersonsID 
			LEFT OUTER JOIN eeMaritalStatus ON Dependents.eeMaritalStatusID = eeMaritalStatus.eeMaritalStatusID 
			LEFT OUTER JOIN eeSalutation ON Dependents.eeSalutationID = eeSalutation.eeSalutationID 
			LEFT OUTER JOIN eeDependentStatus ON Dependents.eeDependentStatusID = eeDependentStatus.eeDependentStatusID 
			LEFT OUTER JOIN eeDependentRelation ON Dependents.eeDependentRelationID = eeDependentRelation.eeDependentRelationID 
			LEFT OUTER JOIN eeGender ON Dependents.eeGenderID = eeGender.eeGenderID 
	WHERE 	DEPENDENTSID = ' + ltrim(@lDependentsID)
end


ELSE	-- All Dependent and Beneficiary Additional Info
	/*'SELECT	Dep.DependentsID, Dep.MapperID, DA.BirthState, DA.GrossAnnualPay, DA.HoursWorkedPerWeek, DA.JobTitle, DA.HireDate, DA.EmpName, DA.EmpAddress, DA.EmpAddress1, DA.EmpCity, DA.EmpState, 
		DA.EmpZip, DA.EmpPhone, DA.EmpFTID, DA.CurrentlyWorking, DA.OccupationCode, DA.NamePrefix, DA.HealthRelatedCode, DA.Height, DA.Weight, DA.SameMailingAddressFlag, 
		DA.MailAddress, DA.MailAddress1, DA.MailCity, DA.MailState, DA.MailZip, DA.MailCounty, DA.MailCountry, DA.SchoolName, DA.SchoolAddress, DA.SchoolAddress1, DA.SchoolCity, 
		DA.SchoolState, DA.SchoolZip, DA.SchoolPhone, DA.CustodialFlag, DA.ResponsiblePersonCode, DA.CustodialFirstName, DA.CustodialLastName, DA.CustodialAddress, 
		DA.CustodialAddress1, DA.CustodialCity, DA.CustodialState, DA.CustodialZip, DA.CustodialPhone, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),d.DataChangeDate) as DataChangeDate DA.DataChangeDate 
	FROM	Dependents Dep Left Outer Join DependentsAdditionalInfo DA On Dep.DependentsID = DA.DependentsID
	WHERE	Dep.DEPENDENTSID = ' + ltrim(@lDependentsID)*/
CASE WHEN EXISTS (Select * from DependentsAdditionalInfo where DependentsID = @lDependentsID) THEN 
	CASE WHEN (Select SameMailingAddressFlag from DependentsAdditionalInfo where DependentsID = @lDependentsID) <> 1 THEN
	'select	Dep.DependentsID, Dep.MapperID, DA.BirthState, DA.GrossAnnualPay, DA.HoursWorkedPerWeek, DA.JobTitle, DA.HireDate, DA.EmpName, DA.EmpAddress, DA.EmpAddress1, DA.EmpCity, DA.EmpState, 
		DA.EmpZip, DA.EmpPhone, DA.EmpFTID, DA.CurrentlyWorking, DA.OccupationCode, DA.NamePrefix, DA.HealthRelatedCode, DA.Height, DA.Weight, DA.SameMailingAddressFlag,
		DA.MailAddress, DA.MailAddress1, DA.MailCity, DA.MailState, DA.MailZip, DA.MailCounty, DA.MailCountry, DA.SchoolName, DA.SchoolAddress, DA.SchoolAddress1,
		DA.SchoolCity, DA.SchoolState, DA.SchoolZip, DA.SchoolPhone, DA.CustodialFlag, DA.ResponsiblePersonCode, DA.CustodialFirstName, DA.CustodialLastName, 
		DA.CustodialAddress, DA.CustodialAddress1, DA.CustodialCity, DA.CustodialState, DA.CustodialZip, DA.CustodialPhone, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),DA.DataChangeDate) as DataChangeDate 
	from Dependents Dep Left Outer Join DependentsAdditionalInfo DA on Dep.DependentsID = DA.Dependentsid
	where Dep.DependentsID = ' + ltrim(@lDependentsID)
	ELSE
	'select	Dep.DependentsID, Dep.MapperID, DA.BirthState, DA.GrossAnnualPay, DA.HoursWorkedPerWeek, DA.JobTitle, DA.HireDate, DA.EmpName, DA.EmpAddress, DA.EmpAddress1, DA.EmpCity, DA.EmpState, 
		DA.EmpZip, DA.EmpPhone, DA.EmpFTID, DA.CurrentlyWorking, DA.OccupationCode, DA.NamePrefix, DA.HealthRelatedCode, DA.Height, DA.Weight, DA.SameMailingAddressFlag,
		P.Address AS [MailAddress], P.Address2 AS [MailAddress1], P.City AS [MailCity], P.State AS [MailState], P.Zip AS [MailZip], P.County AS [MailCounty], P.Country AS [MailCountry], DA.SchoolName, DA.SchoolAddress, DA.SchoolAddress1,
		DA.SchoolCity, DA.SchoolState, DA.SchoolZip, DA.SchoolPhone, DA.CustodialFlag, DA.ResponsiblePersonCode, DA.CustodialFirstName, DA.CustodialLastName, 
		DA.CustodialAddress, DA.CustodialAddress1, DA.CustodialCity, DA.CustodialState, DA.CustodialZip, DA.CustodialPhone, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),DA.DataChangeDate) as DataChangeDate 
	from 	Dependents Dep 
		INNER JOIN Persons P ON Dep.PersonsID = P.PersonsID 
		Left Outer Join DependentsAdditionalInfo DA on Dep.DependentsID = DA.Dependentsid 
	where 	Dep.DependentsID = ' + ltrim(@lDependentsID)
	END 
ELSE
	'select	Dep.DependentsID, Dep.MapperID, DA.BirthState, DA.GrossAnnualPay, DA.HoursWorkedPerWeek, DA.JobTitle, DA.HireDate, DA.EmpName, DA.EmpAddress, DA.EmpAddress1, DA.EmpCity, DA.EmpState, 
		DA.EmpZip, DA.EmpPhone, DA.EmpFTID, DA.CurrentlyWorking, DA.OccupationCode, DA.NamePrefix, DA.HealthRelatedCode, DA.Height, DA.Weight, DA.SameMailingAddressFlag,
		DA.MailAddress, DA.MailAddress1, DA.MailCity, DA.MailState, DA.MailZip, DA.MailCounty, DA.MailCountry, DA.SchoolName, DA.SchoolAddress, DA.SchoolAddress1,
		DA.SchoolCity, DA.SchoolState, DA.SchoolZip, DA.SchoolPhone, DA.CustodialFlag, DA.ResponsiblePersonCode, DA.CustodialFirstName, DA.CustodialLastName, 
		DA.CustodialAddress, DA.CustodialAddress1, DA.CustodialCity, DA.CustodialState, DA.CustodialZip, DA.CustodialPhone, dateadd(mi,datediff(mi,getdate(),GETUTCDATE()),DA.DataChangeDate) as DataChangeDate 
	from Dependents Dep Left Outer Join DependentsAdditionalInfo DA on Dep.DependentsID = DA.Dependentsid
	where Dep.DependentsID = ' + ltrim(@lDependentsID)
END

END

EXEC(@cmd)

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Stp_PlugIn_GetDetailsInfo]  TO [eeCampus]
GO
