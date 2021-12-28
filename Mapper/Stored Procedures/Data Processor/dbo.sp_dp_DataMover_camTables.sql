create procedure stage.sp_dp_DataMover_camTables
								(
								@intCampusEmployersID as int, 
								@intJobsID 	as int,
								@intNextYearMode as int
								)


AS
/******************************************************************
Purpose :	This Procedure will perform the following functions:
				1. 	Transform camEmployers45, camEmployerOrgLabel45, camEmployerInfoLabel45, camEmployerSalaryLabel45
					into camEmployers.
				2.	Set Current and Next Year Plan Start Dates in campEmployers
				3.	Move data from NY tables in CY Tables for Products, and Options
					if we are running in NY Mode.

Inputs  :   EmployersID
			JobID
			NextYearMode
		
Returns :   None

Authors	:	Richard W Collins		01/16/2006

History:	Richard W Collins		05/22/2006
			Moved Logic for PayCalendar and PayCycle NY to sp_dp_DataMover_camTables_YearLogic
			
			Richard W Collins		06/23/2006
			Added logic to NULL any empty strings in camEmployer Table insert
			
			
			Richard W Collins		11/21/2007	TD #2370 (BAEDI) and ITG #67960
			-- Added registry Key to preserve coverages in camCYProducts, camCYOptions table
			
			Anthony Bowman			03/28/2008	TD #2221
			Added option to move camNextYearClassesOptions data to camClassesOptions when in NY 
			
			Richard W Collins		02/09/2009	TD #3119
			Removed restriction of joins on EmployersID so Override of DataMovers will work
			
			Anthony Bowman			11/02/2009	TD #3654
			Added option to move camNextYearOptionsCvgLevels data to camOptionsCoverageLevels when in NY 
			
			Gopala					12/04/2009	TD #3689
			Added option to move camNextYearOptionsLevels data to camOptionsLevels when in NY 
			
			
Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int
DECLARE		@intNextYearMode	int

SET			@intEmployersID = xx
SET			@intJobsID 		= xxx
SET			@intEmployersID = x


exec 		sp_dp_DataMover_camEmployers	@intEmployersID, @intJobsID 
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varJobKeyValue			varchar(255)
DECLARE @intEmployersID			int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE @intNextYearMode	int
	
	SET 	@intEmployersID 	= xx
	SET 	@intJobsID 			= xxx
	SET 	@intNextYearMode 	= x
*/

SET NOCOUNT ON


SELECT	@intEmployersID = CAST(E.EmployerKey as int)
FROM	camEmployers E
WHERE	E.EmployersID = @intCampusEmployersID


DELETE FROM camCYProducts

DELETE FROM camCYOptions


DELETE FROM camEmployers

INSERT INTO [camEmployers] 
				(
				[EmployersID],
				[ConfigID],
				[Name],
				[FEDID],
				[EmployerKey],
				[EmployerURL],
				[CurrentBenefitFlag],
				[BeneficiaryShowFlag],
				[DependentShowFlag],
				[EncryptPasswordFlag],
				[DomesticPartnerFlag],
				[AddressChangeFlag],
				[ShowPremiumCostFlag],
				[ReInstatementMaxDays],
				[NotReInstatementMaxDays],
				[HomePageMessage],
				[HomePageColor],
				[LogonSecurityFlag],
				[UniqueKey],
				[AutomaticDependentCovFlag],
				[UserIDPWDChangeFlag],
				[ForcedSeqStepFlag],
				[AddlDependentDataFlag],
				[GroupEmployerID],
				[FromEmailName],
				[FromEmailID],
				[SICCode],
				[BenefitBankType],
				[BenefitBankDescription],
				[CensusLoadUserFlag],
				[DefaultUserPwdFlag],
				[GroupEmployerTypeFlag],
				[TemplateFlag],
				[CYBenefitSummaryTemplate],
				[NYBenefitSummaryTemplate],
				[SalaryIllustrationFlag],
				[SignatureTypeFlag],
				[CurrentBenefitShowFlag],
				[OrgField1Label],
				[OrgField2Label],
				[OrgField3Label],
				[OrgField4Label],
				[OrgField5Label],
				[OrgField6Label],
				[OrgField7Label],
				[OrgField8Label],
				[OrgField9Label],
				[OrgFieldDate1Label],
				[OrgFieldDate2Label],
				[OrgFieldDate3Label],
				[OrgFieldDate4Label],
				[OrgFieldDate5Label],
				[InfoField1Label],
				[InfoField2Label],
				[InfoField3Label],
				[InfoField4Label],
				[InfoField5Label],
				[InfoField6Label],
				[InfoField7Label],
				[InfoField8Label],
				[Salary1Label],
				[Salary2Label],
				[Salary3Label],
				[Salary4Label],
				[Salary5Label],
				[Salary6Label],
				[Salary7Label],
				[DataChangeDate],
				[AuditLogonID] 
				)
			SELECT	
				E.[EmployersID],
				E.[ConfigID],
				E.[Name],
				E.[FEDID],
				E.[EmployerKey],
				E.[EmployerURL],
				E.[CurrentBenefitFlag],
				E.[BeneficiaryShowFlag],
				E.[DependentShowFlag],
				E.[EncryptPasswordFlag],
				E.[DomesticPartnerFlag],
				E.[AddressChangeFlag],
				E.[ShowPremiumCostFlag],
				E.[ReInstatementMaxDays],
				E.[NotReInstatementMaxDays],
				E.[HomePageMessage],
				E.[HomePageColor],
				E.[LogonSecurityFlag],
				E.[UniqueKey],
				E.[AutomaticDependentCovFlag],
				E.[UserIDPWDChangeFlag],
				E.[ForcedSeqStepFlag],
				E.[AddlDependentDataFlag],
				E.[GroupEmployerID],
				E.[FromEmailName],
				E.[FromEmailID],
				E.[SICCode],
				E.[BenefitBankType],
				E.[BenefitBankDescription],
				E.[CensusLoadUserFlag],
				E.[DefaultUserPwdFlag],
				E.[GroupEmployerTypeFlag],
				E.[TemplateFlag],
				E.[CYBenefitSummaryTemplate],
				E.[NYBenefitSummaryTemplate],
				E.[SalaryIllustrationFlag],
				E.[SignatureTypeFlag],
				E.[CurrentBenefitShowFlag],
				CASE WHEN LTRIM(RTRIM(EL.[OrgField1Label])) = '' THEN NULL ELSE EL.[OrgField1Label] END,
				CASE WHEN LTRIM(RTRIM(EL.[OrgField2Label])) = '' THEN NULL ELSE EL.[OrgField2Label] END,
				CASE WHEN LTRIM(RTRIM(EL.[OrgField3Label])) = '' THEN NULL ELSE EL.[OrgField3Label] END,
				CASE WHEN LTRIM(RTRIM(EL.[OrgField4Label])) = '' THEN NULL ELSE EL.[OrgField4Label] END,
				CASE WHEN LTRIM(RTRIM(EL.[OrgField5Label])) = '' THEN NULL ELSE EL.[OrgField5Label] END,
				CASE WHEN LTRIM(RTRIM(EL.[OrgField6Label])) = '' THEN NULL ELSE EL.[OrgField6Label] END,
				CASE WHEN LTRIM(RTRIM(EL.[OrgField7Label])) = '' THEN NULL ELSE EL.[OrgField7Label] END,
				CASE WHEN LTRIM(RTRIM(EL.[OrgField8Label])) = '' THEN NULL ELSE EL.[OrgField8Label] END,
				CASE WHEN LTRIM(RTRIM(EL.[OrgField9Label])) = '' THEN NULL ELSE EL.[OrgField9Label] END,
				
				CASE WHEN LTRIM(RTRIM(ED.[OrgFieldDate1Label])) = '' THEN NULL ELSE ED.[OrgFieldDate1Label] END,
				CASE WHEN LTRIM(RTRIM(ED.[OrgFieldDate2Label])) = '' THEN NULL ELSE ED.[OrgFieldDate2Label] END,
				CASE WHEN LTRIM(RTRIM(ED.[OrgFieldDate3Label])) = '' THEN NULL ELSE ED.[OrgFieldDate3Label] END,
				CASE WHEN LTRIM(RTRIM(ED.[OrgFieldDate4Label])) = '' THEN NULL ELSE ED.[OrgFieldDate4Label] END,
				CASE WHEN LTRIM(RTRIM(ED.[OrgFieldDate5Label])) = '' THEN NULL ELSE ED.[OrgFieldDate5Label] END,
				
				CASE WHEN LTRIM(RTRIM(EI.[InfoField1Label])) = '' THEN NULL ELSE EI.[InfoField1Label] END,
				CASE WHEN LTRIM(RTRIM(EI.[InfoField2Label])) = '' THEN NULL ELSE EI.[InfoField2Label] END,
				CASE WHEN LTRIM(RTRIM(EI.[InfoField3Label])) = '' THEN NULL ELSE EI.[InfoField3Label] END,
				CASE WHEN LTRIM(RTRIM(EI.[InfoField4Label])) = '' THEN NULL ELSE EI.[InfoField4Label] END,
				CASE WHEN LTRIM(RTRIM(EI.[InfoField5Label])) = '' THEN NULL ELSE EI.[InfoField5Label] END,
				CASE WHEN LTRIM(RTRIM(EI.[InfoField6Label])) = '' THEN NULL ELSE EI.[InfoField6Label] END,				
				CASE WHEN LTRIM(RTRIM(EI.[InfoField7Label])) = '' THEN NULL ELSE EI.[InfoField7Label] END,
				CASE WHEN LTRIM(RTRIM(EI.[InfoField8Label])) = '' THEN NULL ELSE EI.[InfoField8Label] END,
				
				CASE WHEN LTRIM(RTRIM(ES.[Salary1Label])) = '' THEN NULL ELSE ES.[Salary1Label] END,
				CASE WHEN LTRIM(RTRIM(ES.[Salary2Label])) = '' THEN NULL ELSE ES.[Salary2Label] END,
				CASE WHEN LTRIM(RTRIM(ES.[Salary3Label])) = '' THEN NULL ELSE ES.[Salary3Label] END,
				CASE WHEN LTRIM(RTRIM(ES.[Salary4Label])) = '' THEN NULL ELSE ES.[Salary4Label] END,
				CASE WHEN LTRIM(RTRIM(ES.[Salary5Label])) = '' THEN NULL ELSE ES.[Salary5Label] END,
				CASE WHEN LTRIM(RTRIM(ES.[Salary6Label])) = '' THEN NULL ELSE ES.[Salary6Label] END,				
				CASE WHEN LTRIM(RTRIM(ES.[Salary7Label])) = '' THEN NULL ELSE ES.[Salary7Label] END,

				Getdate(),
				E.[AuditLogonID] 
				
			FROM 	camEmployers45 E
					LEFT JOIN camEmployerOrgLabel45 EL ON E.EmployersID = EL.EmployersID
					LEFT JOIN camEmployerInfoLabel45 EI ON E.EmployersID = EI.EmployersID
					LEFT JOIN camEmployerOrgDateLabel45 ED ON E.EmployersID = ED.EmployersID
					LEFT JOIN camEmployerSalaryLabel45 ES ON E.EmployersID = ES.EmployersID
			--WHERE E.EmployersID = @intCampusEmployersID
			

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*********************************************
	Set Current and Next Year Plan Start Dates
*********************************************/
	
UPDATE	camEmployers
SET		CurrentYearPlanStartDate = (
									SELECT 	MAX(ProductPlanStartDate)
									FROM	camProducts PROD
											INNER JOIN camEmployers E ON PROD.EmployersID = E.EmployersID
									WHERE -- E.EmployersID = @intCampusEmployersID
									--AND	
											ProductPlanStartDate IS NOT NULL
									AND		(ProductPlanEndDate IS NULL OR ProductPlanEndDate > GetDate())
									),
		NextYearPlanStartDate = 	(
									SELECT 	MAX(ProductPlanStartDate)
									FROM	camNextYearProducts PROD
											INNER JOIN camEmployers E ON PROD.EmployersID = E.EmployersID
									WHERE --E.EmployersID = @intCampusEmployersID
									--AND		
											ProductPlanStartDate IS NOT NULL
									AND		(ProductPlanEndDate IS NULL OR ProductPlanEndDate > GetDate())
									)
													
													
	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END



/*********************************************
	Set camProducts to NY if we are in NYMode
*********************************************/	
	
if(@intNextYearMode = 1)
	BEGIN
	
		-- Check to see if Registry Key DP_PreserveCYCoverage = 1
		-- to Preserve CYPersonCoverageCampus
		EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DP_PreserveCYCoverage', @varJobKeyValue OUTPUT
		
		IF(@varJobKeyValue = '1')
		BEGIN
		
			INSERT INTO [camCYProducts]
			 (
				[ProductsID],
				[eeProductTypeID],
				[EmployersID],
				[ProductName],
				[ProductLongName],
				[ProductOrder],
				[MaxProdVolumeCombinedID],
				[GuaranteedIssue],
				[GuaranteedIssueSalMultiple],
				[MaximumVolume],
				[MinimumVolume],
				[MaxVolSalMultiple],
				[SalaryTypesID],
				[RoundingSalaryRuleID],
				[RoundingVolumeRuleID],
				[RoundingCostRuleID],
				[NewHireMaxVolume],
				[NewHireMaxVolSalMultiple],
				[NewHireGI],
				[NewHireGISalMultiple],
				[EOIProcessFlag],
				[EOIStepLimitProcessFlag],
				[ProductView],
				[Prorate],
				[COBRA_Flag],
				[DependentFlag],
				[BeneficiaryFlag],
				[ShowVolumeFlag],
				[ShowDuplicateCovAmtFlag],
				[ViewCostFlag],
				[TaxBasis],
				[IsAutomatic],
				[DependentCheckFlag],
				[ApplyMaxSalaryFlag],
				[MaxSalary],
				[BaseDateForCostAgeCalculationID],
				[BaseDateForProductAvailibilityID],
				[ProductAvailibilityYears],
				[ProductStartAppFlag],
				[ProductStartDate],
				[ProductTerminationAppFlag],
				[ProductTerminationDate],
				[TaxSelectionFlag],
				[GrandFatherProductFlag],
				[ProductCampusTypeFlag],
				[BeneficiaryEmployeeFlag],
				[ProductPlanStartDate],
				[ProductPlanEndDate],
				[ConfirmationPageFlag],
				[SalaryEligibilityFlag],
				[SalaryMinCheckFlag],
				[SalaryEligibilityMinAmount],
				[SalaryEligibilityMinProcessFlag],
				[SalaryMaxCheckFlag],
				[SalaryEligibilityMaxAmount],
				[SalaryEligibilityMaxProcessFlag],
				[HireDateUseFlag],
				[SalaryCorridor],
				[GeneralPurposeFlag],
				[GeneralPurposeDate],
				[GeneralPurposeID],
				[GeneralPurposeString],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID]
				)
			SELECT 	
				PROD.[ProductsID],
				PROD.[eeProductTypeID],
				PROD.[EmployersID],
				PROD.[ProductName],
				PROD.[ProductLongName],
				PROD.[ProductOrder],
				PROD.[MaxProdVolumeCombinedID],
				PROD.[GuaranteedIssue],
				PROD.[GuaranteedIssueSalMultiple],
				PROD.[MaximumVolume],
				PROD.[MinimumVolume],
				PROD.[MaxVolSalMultiple],
				PROD.[SalaryTypesID],
				PROD.[RoundingSalaryRuleID],
				PROD.[RoundingVolumeRuleID],
				PROD.[RoundingCostRuleID],
				PROD.[NewHireMaxVolume],
				PROD.[NewHireMaxVolSalMultiple],
				PROD.[NewHireGI],
				PROD.[NewHireGISalMultiple],
				PROD.[EOIProcessFlag],
				PROD.[EOIStepLimitProcessFlag],
				PROD.[ProductView],
				PROD.[Prorate],
				PROD.[COBRA_Flag],
				PROD.[DependentFlag],
				PROD.[BeneficiaryFlag],
				PROD.[ShowVolumeFlag],
				PROD.[ShowDuplicateCovAmtFlag],
				PROD.[ViewCostFlag],
				PROD.[TaxBasis],
				PROD.[IsAutomatic],
				PROD.[DependentCheckFlag],
				PROD.[ApplyMaxSalaryFlag],
				PROD.[MaxSalary],
				PROD.[BaseDateForCostAgeCalculationID],
				PROD.[BaseDateForProductAvailibilityID],
				PROD.[ProductAvailibilityYears],
				PROD.[ProductStartAppFlag],
				PROD.[ProductStartDate],
				PROD.[ProductTerminationAppFlag],
				PROD.[ProductTerminationDate],
				PROD.[TaxSelectionFlag],
				PROD.[GrandFatherProductFlag],
				PROD.[ProductCampusTypeFlag],
				PROD.[BeneficiaryEmployeeFlag],
				PROD.[ProductPlanStartDate],
				PROD.[ProductPlanEndDate],
				PROD.[ConfirmationPageFlag],
				PROD.[SalaryEligibilityFlag],
				PROD.[SalaryMinCheckFlag],
				PROD.[SalaryEligibilityMinAmount],
				PROD.[SalaryEligibilityMinProcessFlag],
				PROD.[SalaryMaxCheckFlag],
				PROD.[SalaryEligibilityMaxAmount],
				PROD.[SalaryEligibilityMaxProcessFlag],
				PROD.[HireDateUseFlag],
				PROD.[SalaryCorridor],
				PROD.[GeneralPurposeFlag],
				PROD.[GeneralPurposeDate],
				PROD.[GeneralPurposeID],
				PROD.[GeneralPurposeString],
				PROD.[EmployerKey],
				PROD.[DataChangeDate],
				PROD.[AuditLogonID]
			FROM camProducts PROD			
			

		INSERT INTO [camCYOptions] 
				(
				[OptionsID],
				[ProductsID],
				[EmployersID],
				[OptionName],
				[OptionDisplayOrder],
				[OptionProcessOrder],
				[CarriersID],
				[HomeZipEligibiltyType],
				[WorkZipEligibilityType],
				[LocationZipEligibilityType],
				[DependencyProductFlag],
				[LockInMonths],
				[LockOutMonths],
				[SalaryMultiple],
				[FlatAmount],
				[EOI_Step_Limit],
				[MaximumStep],
				[OptOutFlag],
				[GrandFatherOptionFlag],
				[PCP1Flag],
				[PCP2Flag],
				[CarrierLink],
				[CarrierLinkDescription],
				[PhysicianFindLink],
				[EmployerKey],
				[SalaryFreezeFlag],
				[CreditCostFlag],
				[AgeReduceRuleID],
				[CostAgeReduceRuleID],
				[SegmentedCoverageAmountRuleID],
				[SegmentedCoverageAmountFlag],
				[StudentAge],
				[NonStudentAge],
				[OptionStartAppFlag],
				[OptionStartDate],
				[OptionTerminationAppFlag],
				[OptionTerminationDate],
				[PolicyNumber],
				[GroupNumber],
				[SalaryEligibilityFlag],
				[SalaryMinCheckFlag],
				[SalaryEligibilityMinAmount],
				[SalaryEligibilityMinProcessFlag],
				[SalaryMaxCheckFlag],
				[SalaryEligibilityMaxAmount],
				[SalaryEligibilityMaxProcessFlag],
				[GeneralPurposeFlag],
				[GeneralPurposeDate],
				[GeneralPurposeID],
				[GeneralPurposeString],
				[DataChangeDate],
				[AuditLogonID]
				)
			SELECT	
				OPT.[OptionsID],
				OPT.[ProductsID],
				OPT.[EmployersID],
				OPT.[OptionName],
				OPT.[OptionDisplayOrder],
				OPT.[OptionProcessOrder],
				OPT.[CarriersID],
				OPT.[HomeZipEligibiltyType],
				OPT.[WorkZipEligibilityType],
				OPT.[LocationZipEligibilityType],
				OPT.[DependencyProductFlag],
				OPT.[LockInMonths],
				OPT.[LockOutMonths],
				OPT.[SalaryMultiple],
				OPT.[FlatAmount],
				OPT.[EOI_Step_Limit],
				OPT.[MaximumStep],
				OPT.[OptOutFlag],
				OPT.[GrandFatherOptionFlag],
				OPT.[PCP1Flag],
				OPT.[PCP2Flag],
				OPT.[CarrierLink],
				OPT.[CarrierLinkDescription],
				OPT.[PhysicianFindLink],
				OPT.[EmployerKey],
				OPT.[SalaryFreezeFlag],
				OPT.[CreditCostFlag],
				OPT.[AgeReduceRuleID],
				OPT.[CostAgeReduceRuleID],
				OPT.[SegmentedCoverageAmountRuleID],
				OPT.[SegmentedCoverageAmountFlag],
				OPT.[StudentAge],
				OPT.[NonStudentAge],
				OPT.[OptionStartAppFlag],
				OPT.[OptionStartDate],
				OPT.[OptionTerminationAppFlag],
				OPT.[OptionTerminationDate],
				OPT.[PolicyNumber],
				OPT.[GroupNumber],
				OPT.[SalaryEligibilityFlag],
				OPT.[SalaryMinCheckFlag],
				OPT.[SalaryEligibilityMinAmount],
				OPT.[SalaryEligibilityMinProcessFlag],
				OPT.[SalaryMaxCheckFlag],
				OPT.[SalaryEligibilityMaxAmount],
				OPT.[SalaryEligibilityMaxProcessFlag],
				OPT.[GeneralPurposeFlag],
				OPT.[GeneralPurposeDate],
				OPT.[GeneralPurposeID],
				OPT.[GeneralPurposeString],
				OPT.[DataChangeDate],
				OPT.[AuditLogonID]
	
			FROM camOptions OPT			
		
		END
		
		
		DELETE FROM camProducts	
	
		INSERT INTO [camProducts]
			 (
				[ProductsID],
				[eeProductTypeID],
				[EmployersID],
				[ProductName],
				[ProductLongName],
				[ProductOrder],
				[MaxProdVolumeCombinedID],
				[GuaranteedIssue],
				[GuaranteedIssueSalMultiple],
				[MaximumVolume],
				[MinimumVolume],
				[MaxVolSalMultiple],
				[SalaryTypesID],
				[RoundingSalaryRuleID],
				[RoundingVolumeRuleID],
				[RoundingCostRuleID],
				[NewHireMaxVolume],
				[NewHireMaxVolSalMultiple],
				[NewHireGI],
				[NewHireGISalMultiple],
				[EOIProcessFlag],
				[EOIStepLimitProcessFlag],
				[ProductView],
				[Prorate],
				[COBRA_Flag],
				[DependentFlag],
				[BeneficiaryFlag],
				[ShowVolumeFlag],
				[ShowDuplicateCovAmtFlag],
				[ViewCostFlag],
				[TaxBasis],
				[IsAutomatic],
				[DependentCheckFlag],
				[ApplyMaxSalaryFlag],
				[MaxSalary],
				[BaseDateForCostAgeCalculationID],
				[BaseDateForProductAvailibilityID],
				[ProductAvailibilityYears],
				[ProductStartAppFlag],
				[ProductStartDate],
				[ProductTerminationAppFlag],
				[ProductTerminationDate],
				[TaxSelectionFlag],
				[GrandFatherProductFlag],
				[ProductCampusTypeFlag],
				[BeneficiaryEmployeeFlag],
				[ProductPlanStartDate],
				[ProductPlanEndDate],
				[ConfirmationPageFlag],
				[SalaryEligibilityFlag],
				[SalaryMinCheckFlag],
				[SalaryEligibilityMinAmount],
				[SalaryEligibilityMinProcessFlag],
				[SalaryMaxCheckFlag],
				[SalaryEligibilityMaxAmount],
				[SalaryEligibilityMaxProcessFlag],
				[HireDateUseFlag],
				[SalaryCorridor],
				[GeneralPurposeFlag],
				[GeneralPurposeDate],
				[GeneralPurposeID],
				[GeneralPurposeString],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID]
				)
			SELECT 	
				PROD.[ProductsID],
				PROD.[eeProductTypeID],
				PROD.[EmployersID],
				PROD.[ProductName],
				PROD.[ProductLongName],
				PROD.[ProductOrder],
				PROD.[MaxProdVolumeCombinedID],
				PROD.[GuaranteedIssue],
				PROD.[GuaranteedIssueSalMultiple],
				PROD.[MaximumVolume],
				PROD.[MinimumVolume],
				PROD.[MaxVolSalMultiple],
				PROD.[SalaryTypesID],
				PROD.[RoundingSalaryRuleID],
				PROD.[RoundingVolumeRuleID],
				PROD.[RoundingCostRuleID],
				PROD.[NewHireMaxVolume],
				PROD.[NewHireMaxVolSalMultiple],
				PROD.[NewHireGI],
				PROD.[NewHireGISalMultiple],
				PROD.[EOIProcessFlag],
				PROD.[EOIStepLimitProcessFlag],
				PROD.[ProductView],
				PROD.[Prorate],
				PROD.[COBRA_Flag],
				PROD.[DependentFlag],
				PROD.[BeneficiaryFlag],
				PROD.[ShowVolumeFlag],
				PROD.[ShowDuplicateCovAmtFlag],
				PROD.[ViewCostFlag],
				PROD.[TaxBasis],
				PROD.[IsAutomatic],
				PROD.[DependentCheckFlag],
				PROD.[ApplyMaxSalaryFlag],
				PROD.[MaxSalary],
				PROD.[BaseDateForCostAgeCalculationID],
				PROD.[BaseDateForProductAvailibilityID],
				PROD.[ProductAvailibilityYears],
				PROD.[ProductStartAppFlag],
				PROD.[ProductStartDate],
				PROD.[ProductTerminationAppFlag],
				PROD.[ProductTerminationDate],
				PROD.[TaxSelectionFlag],
				PROD.[GrandFatherProductFlag],
				PROD.[ProductCampusTypeFlag],
				PROD.[BeneficiaryEmployeeFlag],
				PROD.[ProductPlanStartDate],
				PROD.[ProductPlanEndDate],
				PROD.[ConfirmationPageFlag],
				PROD.[SalaryEligibilityFlag],
				PROD.[SalaryMinCheckFlag],
				PROD.[SalaryEligibilityMinAmount],
				PROD.[SalaryEligibilityMinProcessFlag],
				PROD.[SalaryMaxCheckFlag],
				PROD.[SalaryEligibilityMaxAmount],
				PROD.[SalaryEligibilityMaxProcessFlag],
				PROD.[HireDateUseFlag],
				PROD.[SalaryCorridor],
				PROD.[GeneralPurposeFlag],
				PROD.[GeneralPurposeDate],
				PROD.[GeneralPurposeID],
				PROD.[GeneralPurposeString],
				PROD.[EmployerKey],
				PROD.[DataChangeDate],
				PROD.[AuditLogonID]
			FROM camNextYearProducts PROD

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 3
			GOTO ERRORHANDLER
		END	

/*********************************************
	Set camOptions to NY if we are in NYMode
*********************************************/	
	
		DELETE FROM camOptions
		
		INSERT INTO [camOptions] 
				(
				[OptionsID],
				[ProductsID],
				[EmployersID],
				[OptionName],
				[OptionDisplayOrder],
				[OptionProcessOrder],
				[CarriersID],
				[HomeZipEligibiltyType],
				[WorkZipEligibilityType],
				[LocationZipEligibilityType],
				[DependencyProductFlag],
				[LockInMonths],
				[LockOutMonths],
				[SalaryMultiple],
				[FlatAmount],
				[EOI_Step_Limit],
				[MaximumStep],
				[OptOutFlag],
				[GrandFatherOptionFlag],
				[PCP1Flag],
				[PCP2Flag],
				[CarrierLink],
				[CarrierLinkDescription],
				[PhysicianFindLink],
				[EmployerKey],
				[SalaryFreezeFlag],
				[CreditCostFlag],
				[AgeReduceRuleID],
				[CostAgeReduceRuleID],
				[SegmentedCoverageAmountRuleID],
				[SegmentedCoverageAmountFlag],
				[StudentAge],
				[NonStudentAge],
				[OptionStartAppFlag],
				[OptionStartDate],
				[OptionTerminationAppFlag],
				[OptionTerminationDate],
				[PolicyNumber],
				[GroupNumber],
				[SalaryEligibilityFlag],
				[SalaryMinCheckFlag],
				[SalaryEligibilityMinAmount],
				[SalaryEligibilityMinProcessFlag],
				[SalaryMaxCheckFlag],
				[SalaryEligibilityMaxAmount],
				[SalaryEligibilityMaxProcessFlag],
				[GeneralPurposeFlag],
				[GeneralPurposeDate],
				[GeneralPurposeID],
				[GeneralPurposeString],
				[DataChangeDate],
				[AuditLogonID]
				)
			SELECT	
				OPT.[OptionsID],
				OPT.[ProductsID],
				OPT.[EmployersID],
				OPT.[OptionName],
				OPT.[OptionDisplayOrder],
				OPT.[OptionProcessOrder],
				OPT.[CarriersID],
				OPT.[HomeZipEligibiltyType],
				OPT.[WorkZipEligibilityType],
				OPT.[LocationZipEligibilityType],
				OPT.[DependencyProductFlag],
				OPT.[LockInMonths],
				OPT.[LockOutMonths],
				OPT.[SalaryMultiple],
				OPT.[FlatAmount],
				OPT.[EOI_Step_Limit],
				OPT.[MaximumStep],
				OPT.[OptOutFlag],
				OPT.[GrandFatherOptionFlag],
				OPT.[PCP1Flag],
				OPT.[PCP2Flag],
				OPT.[CarrierLink],
				OPT.[CarrierLinkDescription],
				OPT.[PhysicianFindLink],
				OPT.[EmployerKey],
				OPT.[SalaryFreezeFlag],
				OPT.[CreditCostFlag],
				OPT.[AgeReduceRuleID],
				OPT.[CostAgeReduceRuleID],
				OPT.[SegmentedCoverageAmountRuleID],
				OPT.[SegmentedCoverageAmountFlag],
				OPT.[StudentAge],
				OPT.[NonStudentAge],
				OPT.[OptionStartAppFlag],
				OPT.[OptionStartDate],
				OPT.[OptionTerminationAppFlag],
				OPT.[OptionTerminationDate],
				OPT.[PolicyNumber],
				OPT.[GroupNumber],
				OPT.[SalaryEligibilityFlag],
				OPT.[SalaryMinCheckFlag],
				OPT.[SalaryEligibilityMinAmount],
				OPT.[SalaryEligibilityMinProcessFlag],
				OPT.[SalaryMaxCheckFlag],
				OPT.[SalaryEligibilityMaxAmount],
				OPT.[SalaryEligibilityMaxProcessFlag],
				OPT.[GeneralPurposeFlag],
				OPT.[GeneralPurposeDate],
				OPT.[GeneralPurposeID],
				OPT.[GeneralPurposeString],
				OPT.[DataChangeDate],
				OPT.[AuditLogonID]
	
			FROM camNextYearOptions OPT
			
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 4
				GOTO ERRORHANDLER
		END
		

/*********************************************
	Set camClassesOptions to NY if we are in NYMode
*********************************************/	
	
		DELETE FROM camClassesOptions
		
		INSERT INTO [camClassesOptions] 
				(
				[eeClassID],
				[EmployersID],
				[ProductsID],
				[OptionsID],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID]
				)
			SELECT	
				NYCOPT.[eeClassID],
				NYCOPT.[EmployersID],
				NYCOPT.[ProductsID],
				NYCOPT.[OptionsID],
				NYCOPT.[EmployerKey],
				NYCOPT.[DataChangeDate],
				NYCOPT.[AuditLogonID]
	
			FROM camNextYearClassesOptions NYCOPT
			
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 7
				GOTO ERRORHANDLER
		END	
		
/*********************************************
	Set camOptionsCoverageLevels to NY if we are in NYMode
*********************************************/	
	
		DELETE FROM camOptionsCoverageLevels
		
		INSERT INTO [camOptionsCoverageLevels] 
				(
				[eeCoverageLevelsID],
				[OptionsID],
				[EmployersID],
				[CoverageName],
				[CoverageDisplayOrder],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[MinMonthHSAAmount],
				[MaxMonthHSAAmount],
				[EmployerHSAContribution]
				)
			SELECT	
				NYOCL.[eeCoverageLevelsID],
				NYOCL.[OptionsID],
				NYOCL.[EmployersID],
				NYOCL.[CoverageName],
				NYOCL.[CoverageDisplayOrder],
				NYOCL.[EmployerKey],
				NYOCL.[DataChangeDate],
				NYOCL.[AuditLogonID],
				NYOCL.[MinMonthHSAAmount],
				NYOCL.[MaxMonthHSAAmount],
				NYOCL.[EmployerHSAContribution]
	
			FROM camNextYearOptionsCvgLevels NYOCL
			
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 7
				GOTO ERRORHANDLER
		END	
		


/*********************************************
	Set camOptionsLevels to NY if we are in NYMode
	TD #3689
*********************************************/	
	
		DELETE FROM camOptionsLevels
		
		INSERT INTO [camOptionsLevels] 
				(
					OptionsLevelsID,
					OptionsID,
					ProductsID,
					EmployersID,
					LevelFlag,
					LevelName,
					LevelDisplayOrder,
					LevelProcessOrder,
					MinimumVolume,
					MaximumVolume,
					MaxVolSalMultiple,
					IncrementalAmount,
					VolumeFlag,
					EmployerKey,
					DataChangeDate,
					AuditLogonID
				)
			SELECT	
					OptionsLevelsID,
					OptionsID,
					ProductsID,
					EmployersID,
					LevelFlag,
					LevelName,
					LevelDisplayOrder,
					LevelProcessOrder,
					MinimumVolume,
					MaximumVolume,
					MaxVolSalMultiple,
					IncrementalAmount,
					VolumeFlag,
					EmployerKey,
					DataChangeDate,
					AuditLogonID
			FROM camNextYearOptionsLevels NYOL
			
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 7
				GOTO ERRORHANDLER
		END	
		
		
	END	
	
RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error transforming data into camEmployers45'
			WHEN 2 THEN 'Error updating PlanYearStartDates'
			WHEN 3 THEN 'Error Inserting camProducts from camNextYearProducts'
			WHEN 4 THEN 'Error Inserting camOptions from camNextYearOptions'
			WHEN 5 THEN 'Error Inserting camPayCycle from camNextYearPayCycle'
			WHEN 6 THEN 'Error Inserting camPayCalendar from camNextPayCalendar'
			WHEN 7 THEN 'Error Inserting camClassesOptions from camNextYearClassesOptions'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
