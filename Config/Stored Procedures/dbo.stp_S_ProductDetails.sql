SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

Create Procedure stage.stp_S_ProductDetails
	@ProductsID int,
	@EmployersID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 3/15/2002
	Created By		: This Procedure returns the details of a Product defined in the CY\NY
	Description		:

	Modification Date	: 6/18/2002
	Modified By		: Yogesh P
	Description		: This script has been modified for Campus ver 4.5 compliance.
	
	Modification Date	: 1/8/2003
	Modified By		: Yogesh P
	Description		: This script has been modified for Campus ver 5.0 compliance. Added BenForceFlag and removed NewHireDefaultCoverageAmount
	
	Modification Date	: 3/1/2004
	Modified By		: Yogesh P
	Description		:  added 5.5 changes

	Modification Date	: 7/22/2004
	Modified By		: Yogesh P
	Description		:  added 5.6 changes, FrozenCostFlag

	Modification Date	: 1/31/2005
	Modified By		: Carlis
	Description		: added 6.5 changes, PremiumProcessingOrder

	Modification Date	: 8/11/2005
	Modified By		: Yogesh P
	Description		: added new fields as a part of 6.6 release, FastAppUseedFlag,FastAppProductType

	Modification Date	: 3/5/2009
	Modified By		: Subhash
	Description		: added new fields as a part of 9.05 release: ShowEmployerContributionFlag 

	Modification Date	: 3/25/2010
	Modified By		: Subhash
	Description		: added new fields as a part of 10.05 release: CheckRejectedEOIFlag 
	
		
**/

/** Test Variable Definition

Declare @ProductsID int
Declare @EmployersID int
Declare @NYFlag tinyint
Declare @CNFServerInfoID int

Set @ProductsID = 7
Set @EmployersID = 1
Set @NYFlag = 0
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(7500)
Declare @TableName varchar(50)
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	
	If @NYFlag = 0
		Set @TableName = 'Products'
	Else if @NYFlag = 1
		Set @TableName = 'NextYearProducts'
	Else
		Set @TableName = 'Products'

	
	Set @cmd = 'Select p.ProductsID, p.eeProductTypeID, 
			eePT.ProductTypeName as eeProductType,
			p.EmployersID,p.ProductName,p.ProductLongName,p.ProductOrder,p.MaxProdVolumeCombinedID,
			(Select p1.ProductName from '+ltrim(@CampDBName)+'.dbo.Products p1 
				where p1.ProductsID = p.MaxProdVolumeCombinedID) as MaxProdVolumeCombine,
			p.GuaranteedIssue,p.GuaranteedIssueSalMultiple,p.MaximumVolume,p.MinimumVolume,p.MaxVolSalMultiple,p.SalaryTypesID,
			p.RoundingSalaryRuleID,
			(Select eeRR.RoundingLabel from '+ltrim(@CampDBName)+'.dbo.eeRoundingRules eeRR 
				where eeRR.eeRoundingRulesID = p.RoundingSalaryRuleID) as RoundingSalaryLabel,
			(Select eeRD.Name from '+ltrim(@CampDBName)+'.dbo.eeRoundingDirections eeRD 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeRoundingRules eeRR ON eeRR.eeRoundingDirectionsID = eeRD.eeRoundingDirectionsID
				where eeRR.eeRoundingRulesID = p.RoundingSalaryRuleID )as RoundingSalaryDirections,
			(Select eeRR.RoundingPrecision from '+ltrim(@CampDBName)+'.dbo. eeRoundingRules eeRR 
				where eeRR.eeRoundingRulesID = p.RoundingSalaryRuleID) as RoundingSalaryPrecision,
		  	p.RoundingVolumeRuleID,
			(Select eeRR.RoundingLabel from '+ltrim(@CampDBName)+'.dbo.eeRoundingRules eeRR 
				where eeRR.eeRoundingRulesID = p.RoundingVolumeRuleID) as RoundingVolumeLabel,
			(Select eeRD.Name from '+ltrim(@CampDBName)+'.dbo.eeRoundingDirections eeRD 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeRoundingRules eeRR ON eeRR.eeRoundingDirectionsID = eeRD.eeRoundingDirectionsID
				where eeRR.eeRoundingRulesID = p.RoundingVolumeRuleID )as RoundingVolumeDirections,
			(Select eeRR.RoundingPrecision from '+ltrim(@CampDBName)+'.dbo.eeRoundingRules eeRR 
				where eeRR.eeRoundingRulesID = p.RoundingVolumeRuleID) as RoundingVolumePrecision,
			p.RoundingCostRuleID,
			(Select eeRR.RoundingLabel from '+ltrim(@CampDBName)+'.dbo.eeRoundingRules eeRR 
				where eeRR.eeRoundingRulesID = p.RoundingCostRuleID) as RoundingCostLabel,
			(Select eeRD.Name from '+ltrim(@CampDBName)+'.dbo.eeRoundingDirections eeRD 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeRoundingRules eeRR ON eeRR.eeRoundingDirectionsID = eeRD.eeRoundingDirectionsID
				where eeRR.eeRoundingRulesID = p.RoundingCostRuleID )as RoundingCostDirections,
			(Select eeRR.RoundingPrecision from '+ltrim(@CampDBName)+'.dbo.eeRoundingRules eeRR 
				where eeRR.eeRoundingRulesID = p.RoundingCostRuleID) as RoundingCostPrecision,
			p.NewHireMaxVolume,p.NewHireMaxVolSalMultiple,p.NewHireGI,p.NewHireGISalMultiple,p.BenForceFlag,
			p.EOIProcessFlag,p.EOIStepLimitProcessFlag,p.ProductView,p.Prorate,p.COBRA_Flag,
			p.DependentFlag,p.BeneficiaryFlag,p.ShowVolumeFlag,P.ShowDuplicateCovAmtFlag,p.ViewCostFlag,p.TaxBasis, 
			p.IsAutomatic,p.DependentCheckFlag,p.ApplyMaxSalaryFlag,p.MaxSalary,p.BaseDateForCostAgeCalculationID,
			(Select eeAF.AgeFieldName from '+ltrim(@CampDBName)+'.dbo.eeAgeField eeAF where eeAF.AgeFieldID = p.BaseDateForCostAgeCalculationID) as AgeFieldName,
			p.EmployerKey,p.AuditLogonID,p.DataChangeDate,
			p.TaxSelectionFlag,p.GrandFatherProductFlag,p.ProductCampusTypeFlag,p.BeneficiaryEmployeeFlag,p.ProductPlanStartDate,p.ProductPlanEndDate,
			p.ConfirmationPageFlag,p.SalaryEligibilityFlag,p.SalaryMinCheckFlag,p.SalaryEligibilityMinAmount,p.SalaryEligibilityMinProcessFlag,p.HireDateUseFlag,
			p.SalaryMaxCheckFlag,p.SalaryEligibilityMaxAmount,p.SalaryEligibilityMaxProcessFlag,p.GeneralPurposeFlag,p.GeneralPurposeDate,p.GeneralPurposeID,
			p.GeneralPurposeString,p.ProductStartAppFlag,p.ProductStartDate,p.ProductTerminationAppFlag,p.ProductTerminationDate,p.SalaryCorridor,p.ProductAvailibilityYears,p.BaseDateForProductAvailibilityID,
			(Select ColonialBenefitGroupID from CNF_ColonialBenefitGroupName INNER JOIN '+ltrim(@CampDBName)+'.dbo.ExternalPluginColumnMap on 
			ColonialBenefitGroupName = substring(ExternalValue, charindex("_",ExternalValue,1) + 1,len(ExternalValue)- charindex("_",ExternalValue,1) ) and Value = convert(varchar(50),p.ProductsID)) as ColonialBenefitGroupID,
			(Select ColonialBenefitGroupName from CNF_ColonialBenefitGroupName INNER JOIN '+ltrim(@CampDBName)+'.dbo.ExternalPluginColumnMap on 
				ColonialBenefitGroupName = substring(ExternalValue, charindex("_",ExternalValue,1) + 1,len(ExternalValue)- charindex("_",ExternalValue,1) ) and Value = convert(varchar(50),p.ProductsID)) as ColonialBenefitGroupName,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 
					where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
					where CNFLogonID = p.AuditlogonID)) as LastLogonName,
			(Select count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearProducts Where ProductsID = '+ltrim(@ProductsID)+') as NYFlag,
			p.EarnCreditsFlag,p.AllocateCreditsFlag,p.ExcessCreditsFlag,p.CreditsEarnedByFlag,p.AgeReductionTimingFlag,
			p.RoundingReducedVolumeRuleID,
			(Select eeRR.RoundingLabel from '+ltrim(@CampDBName)+'.dbo.eeRoundingRules eeRR 
				where eeRR.eeRoundingRulesID = p.RoundingReducedVolumeRuleID) as RoundingReducedVolumeLabel,
			(Select eeRD.Name from '+ltrim(@CampDBName)+'.dbo.eeRoundingDirections eeRD 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeRoundingRules eeRR ON eeRR.eeRoundingDirectionsID = eeRD.eeRoundingDirectionsID
				where eeRR.eeRoundingRulesID = p.RoundingReducedVolumeRuleID )as RoundingReducedVolumeDirections,
			(Select eeRR.RoundingPrecision from '+ltrim(@CampDBName)+'.dbo.eeRoundingRules eeRR 
				where eeRR.eeRoundingRulesID = p.RoundingReducedVolumeRuleID) as RoundingReducedVolumePrecision,
			p.VolumeReductionFlag,
			(select FlexCreditUsageFlag from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = p.EmployersID) as AllowFlexProcessing,p.FrozenCostFlag,
			PremiumProcessingOrder,
			p.AmountEntryType,p.FastAppUsedFlag,p.FastAppProductType,p.ETSProductName, p.ShowEmployerContributionFlag, p.CheckRejectedEOIFlag   
			from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' p  INNER JOIN  '+ltrim(@CampDBName)+'.dbo.eeProductType eept
				 ON p.eeProductTypeID = eept.eeProductTypeID
			where p.ProductsID = '+ltrim(@ProductsID)+' and p.EmployersID = '+ltrim(@EmployersID)
	Exec (@cmd)
END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 

