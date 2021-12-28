SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
/****** Object:  Stored Procedure dbo.stp_S_OptionsDetails    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OptionsDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OptionsDetails]
GO
/****** Object:  Stored Procedure dbo.stp_S_OptionsDetails    Script Date: 05/01/2002 3:08:18 PM ******/
CREATE Procedure dbo.stp_S_OptionsDetails
	@OptionsID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/2/2002
	Created By		: Yogesh P
	Description		: This Procedure details the Options

	Modification Date	: 12/19/2002
	Modified By		: Yogesh P
	Description		: This procedure does not return the AgeRule,CostAgeRule and the Segmented Rule Information as they are configured on a seperate page.

	Modification Date	: 5/4/2005
	Modified By		: Steven
	Description		: Added HIPAAPlanName

	Modification Date	: 8/11/2005
	Modified By		: Yogesh P
	Description		: Added the PolicyNumber2 field as a part of release 6.6

	Modification Date	: 3/10/2009
	Modified By		: Subhash
	Description		: Added the HighDeductibleFlag field as a part of release 9.05
**/

/** Test Variable Definition
Declare @OptionsID int
Declare @NYFlag tinyint
Declare @CNFServerInfoID int

Set @OptionsID = 259
Set @NYFlag = 0
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(4000)
Declare @ProductsTableName varchar(50)
Declare @TableName varchar(50)
Declare @SegCvgTableName varchar(50)
Declare @NegOptionTableName varchar(50)
-- Added for New table in Campus5.0 DefaultProductCoverage, sdarisipudi on 1/28/03
-- Also added 'dbo' prefix to create stored procedure name
Declare @DefaultCvgTableName varchar(50)
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0
		BEGIN
			Set @ProductsTableName = 'Products'
			Set @TableName = 'Options'
			Set @SegCvgTableName = 'SegmentedCoverageAmount'
			Set @NegOptionTableName = 'EmployersNegativesOptions'
			Set @DefaultCvgTableName = 'DefaultProductCoverage'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @ProductsTableName = 'NextYearProducts'
			Set @TableName = 'NextYearOptions'
			Set @SegCvgTableName = 'NextYearSegmentedCoverageAmount'
			Set @NegOptionTableName = 'NextYearEmpNegOptions'
			Set @DefaultCvgTableName = 'NextYearDefaultProductCoverage'
		END
	Else
		BEGIN
			Set @ProductsTableName = 'Products'
			Set @TableName = 'Options'
			Set @SegCvgTableName = 'SegmentedCoverageAmount'
			Set @NegOptionTableName = 'EmployersNegativesOptions'
			Set @DefaultCvgTableName = 'DefaultProductCoverage'
		END


	Set @cmd = 	'Select o.OptionsID, o.ProductsID, p.ProductName, p.BaseDateForCostAgeCalculationID, o.EmployersID,
			o.OptionName,o.OptionDisplayOrder, o.OptionProcessOrder,
			o.CarriersID, eec.Name as eeCarrierName, o.HomeZipEligibiltyType, o.WorkZipEligibilityType,
			o.LocationZipEligibilityType, o.LockInMonths, o.LockOutMonths,
			o.SalaryMultiple, o.FlatAmount, o.EOI_Step_Limit, o.MaximumStep,
			o.OptOutFlag, o.PCP1Flag, o.PCP2Flag,
			o.CarrierLink, o.CarrierLinkDescription, o.PhysicianFindLink, o.EmployerKey, StudentAge, NonStudentAge,
			o.SalaryFreezeFlag, o.CreditCostFlag, o.AuditLogonID, o.DataChangeDate,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon where CNFLogonID = o.AuditlogonID)) as LastLogonName,
			(Select count(*) from  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' cp INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@DefaultCvgTableName)+' d ON cp.ProductsID = d.ProductsID AND cp.EmployersID = d.EmployersID where cp.EmployersID = o.EmployersID and cp.ProductsID = o.ProductsID and d.DefaultOptionsID = o.OptionsID) as NewHireDefaultOption,
			(Select count(*)  from  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@NegOptionTableName)+' eno where eno.OptionsID = o.OptionsID and eno.EmployersID = o.EmployersID and eno.ProductsiD = o.ProductsID) as HasNegativeOption,
			(Select eno.NegativeOptionsID from  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@NegOptionTableName)+' eno where eno.OptionsID = o.OptionsID and eno.EmployersID = o.EmployersID and eno.ProductsiD = o.ProductsID) as NegativeOptionsID,
			(Select op.OptionName from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'  op  INNER JOIN  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@NegOptionTableName)+' eno 
			ON eno.OptionsID = op.OptionsID and eno.EmployersID = op.EmployersID and eno.ProductsiD = op.ProductsID and
			eno.OptionsID = o.OptionsID and eno.EmployersID = o.EmployersID and eno.ProductsiD = o.ProductsID) as NegativeOptionName,
			(Select count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearOptions Where OptionsID = o.OptionsID) as NYFlag,
			(Select DependentFlag from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+'  Where ProductsID = o.ProductsID) as IsAgeRequired,
			o.GrandFatherOptionFlag, o.PolicyNumber, o.GroupNumber, o.GeneralPurposeID, o.GeneralPurposeFlag, o.GeneralPurposeString, o.GeneralPurposeDate, o.SalaryEligibilityFlag, o.SalaryMinCheckFlag, o.SalaryEligibilityMinAmount, o.SalaryEligibilityMinAmount,
			o.SalaryEligibilityMinProcessFlag, o.SalaryMaxCheckFlag, o.SalaryEligibilityMaxAmount, o.SalaryEligibilityMaxProcessFlag, OptionStartAppFlag, OptionStartDate, OptionTerminationAppFlag, OptionTerminationDate,
			o.HIPAAPlanName,o.PolicyNumber2, o.HighDeductibleFlag
			From  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' o 
			INNER JOIN  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+'  p ON o.ProductsID = p.ProductsID and o.EmployersID = p.EmployersID 
			INNER JOIN  '+ltrim(@CampDBName)+'.dbo.Carriers eec ON o.CarriersID = eec.CarriersID
			Where o.OptionsID=  '+ltrim(@OptionsID)
			
			/**The fields are no longer in use on thi spage .They are configured on a Seperate page**/
			/**
			o.DependencyProductFlag,
			o.AgeReduceRuleID,
						(Select AgeReduceRuleName from '+ltrim(@CampDBName)+'.dbo.AgeReduceRules where AgeReduceRulesID = o.AgeReduceRuleID and EmployersID = o.EmployersID) as AgeReduceRuleName,
						o.CostAgeReduceRuleID, 
						(Select AgeReduceRuleName from  '+ltrim(@CampDBName)+'.dbo.AgeReduceRules where AgeReduceRulesID = o.CostAgeReduceRuleID and EmployersID = o.EmployersID) as CostAgeReduceRuleName,
						o.SegmentedCoverageAmountRuleID,
						(Select Distinct SegmentedCoverageName from  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@SegCvgTableName)+' Where SegmentedCoverageAmountID = o.SegmentedCoverageAmountRuleID and EmployersID = o.EmployersID) as SegmentedCoverageName,
			o.SegmentedCoverageAmountFlag,**/
	--print @cmd
	Exec (@cmd)
END



GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
 

