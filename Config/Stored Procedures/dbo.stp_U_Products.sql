SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE Procedure stage.stp_U_Products
	@ProductsID int = NULL,
	@eeProductTypeID int,
	@EmployersID int,
	@ProductName varchar(50),
	@ProductOrder tinyint,
	@MaxProdVolumeCombinedID int = 0,
	@GuaranteedIssue decimal(18,8) = 0,
	@MaximumVolume decimal(18,8) = 0,
	@MinimumVolume decimal(18,8) = 0,
	@SalaryTypesID tinyint ,
	@RoundingSalaryRuleID int = Null,
	@RoundingVolumeRuleID int = Null,
	@RoundingCostRuleID int = Null,
	@TaxSelectionFlag  tinyint = 0,
	@GrandFatherProductFlag  tinyint = 0,
	@EOIProcessFlag tinyint = 0,
	@ProductView tinyint = 0,
	@Prorate tinyint = 0,
	@EOIStepLimitProcessFlag tinyint = 0,
	@COBRA_Flag tinyint = 0,
	@ProductCampusTypeFlag tinyint = 0,
	@DependentFlag tinyint = 0,
	@BeneficiaryFlag tinyint = 0,
	@ShowVolumeFlag tinyint = 0,
	@ViewCostFlag tinyint = 0,
	@TaxBasis tinyint = 0,
	@BeneficiaryEmployeeFlag  tinyint = 0,
	@IsAutomatic tinyint = 0,
	@DependentCheckFlag tinyint = 0,
	@GuaranteedIssueSalMultiple decimal(18,8) = 0,
	@ApplyMaxSalaryFlag tinyint = 0,
	@MaxSalary decimal(18,8) = 0,
	@BaseDateForCostAgeCalculationID int = Null,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@ProductLongName varchar(100),
	@MaxVolSalMultiple decimal(18,8) = 0,
	@NewHireMaxVolume decimal(18,8) = 0,
	@NewHireMaxVolSalMultiple decimal(18,8) = 0,
	@NewHireGI decimal(18,8) = 0,
	@NewHireGISalMultiple decimal(18,8) = 0,
	@ShowDuplicateCovAmtFlag tinyint = 0,
	@BenForceFlag tinyint = 0,
	@CNFServerInfoID int,
	@NYFlag tinyint = 0,
	@ProductPlanStartDate smalldatetime = Null,
	@ProductPlanEndDate smalldatetime = Null,
	@ConfirmationPageFlag tinyint = 0,
	@SalaryEligibilityFlag tinyint = 0,
	@SalaryMinCheckFlag tinyint = 0,
	@SalaryEligibilityMinAmount decimal(18,8) = 0,
	@SalaryEligibilityMinProcessFlag tinyint = 0,
	@SalaryMaxCheckFlag tinyint = 0,
	@SalaryEligibilityMaxAmount decimal(18,8) = 0,
	@SalaryEligibilityMaxProcessFlag  tinyint = 0,
	@GeneralPurposeFlag tinyint = 0,
	@GeneralPurposeDate smalldatetime  = Null,
	@GeneralPurposeID int = 0,
	@GeneralPurposeString  varchar(50) = Null,
	@HireDateUseFlag tinyint = 0,
	@ProductStartAppFlag tinyint = 0,
	@ProductStartDate smalldatetime = NULL,
	@ProductTerminationAppFlag tinyint = 0,
	@ProductTerminationDate smalldatetime  = Null,
	@SalaryCorridor decimal(18,8) = 0,
	@ProductAvailibilityYears int = 0,	
	@BaseDateForProductAvailibilityID	int = 0,
	@ColonialBenefitGroupID int = 0,
	@EarnCreditsFlag tinyint  = 0,
	@AllocateCreditsFlag tinyint = 0,
	@ExcessCreditsFlag tinyint = 0,
	@CreditsEarnedByFlag tinyint = 0,
	@AgeReductionTimingFlag tinyint = 0,
	@RoundingReducedVolumeRuleID int = null,
	@VolumeReductionFlag tinyint = 0,
	@FrozenCostFlag tinyint = 0,
	@PremiumProcessingOrder tinyint = 0,
	@AmountEntryType int,
	@FastAppUsedFlag tinyint = 0,
	@FastAppProductType tinyint = 0,
	@ETSProductName varchar(100) = Null,
	@ShowEmployerContributionFlag tinyint = 0,	
	@CheckRejectedEOIFlag tinyint = 0,
	@ReturnCode int Output

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 3/14/2002
	Created By		: Yogesh P
	Description		: This Procedure updates the record in the Current Year Products Table and based on the flag information and record existince in the 
									Next Year Products inserts/updates it.

	Modification Date	: 6/18/2002
	Modified By		: Yogesh P 
	Description		: This script has been modified to add new fields for the Campus ver 4.5. It also evaluates the criteria for the BeneficiaryFlag and performs
										the necessary operation

	Modification Date	: 1/6/2003
	Modified By		: Yogesh P 
	Description		: In case the Product has the GrandFatherProductFlag set to Yes then all Options related to this Product will have the GrandFatherFlag set to Yes
		With the ProductTerminationDate set to the Product's TerminationDate.
									
	Modification Date	: 1/8/2003
	Modified By		: Yogesh P 
	Description		:As a part of Campus 5.0 change , Added BenForceFlag and removed NewHireDefaultCoverageAmount								
	
	Modification Date	: 3/3/2003
	Modified By		: Yogesh P 
	Description		: This procedure now handles the Levels related to Product Type 11
	
	Modification Date	: 3/1/2004
	Modified By		: Yogesh P
	Description		: added new fields as a part of 5.5 release

	Modification Date	: 3/3/2004
	Modified By		: Subhash Darisipudi
	Description		: Multi-level EOI is set to handle Options Levels based on Product EOI (for Product Type 11)

	Modification Date	: 7/22/2004
	Modified By		: Yogesh P
	Description		: added new fields as a part of 5.6 release, FrozenCostFlag

	Modification Date	: 2/1/2005
	Modified By		: Carlis
	Description		: added new fields as a part of 6.5 release, PremiumProcessingOrder

	Modification Date	: 8/11/2005
	Modified By		: Yogesh P
	Description		: added new fields as a part of 6.6 release, FastAppUsedFlag,FastAppProductType
	
	Modification Date	: 3/25/2010
	Modified By		: Subhash
	Description		: added new fields as a part of 10.05 release, CheckRejectedEOIFlag

	
**/

/** Test Variable Definition
DECLARE	@ProductsID int 
DECLARE	@eeProductTypeID int
DECLARE	@EmployersID int
DECLARE	@ProductName varchar(50)
DECLARE	@ProductOrder tinyint
DECLARE	@MaxProdVolumeCombinedID int
DECLARE	@GuaranteedIssue decimal(18,8)
DECLARE	@MaximumVolume decimal(18,8)
DECLARE	@MinimumVolume decimal(18,8)
DECLARE	@SalaryTypesID int 
DECLARE	@RoundingSalaryRuleID int 
DECLARE	@RoundingVolumeRuleID int 
DECLARE	@RoundingCostRuleID int 
DECLARE	@EOI_Salary_Flag tinyint
DECLARE	@EOI_NewHireMax tinyint 
DECLARE	@EOIProcessFlag tinyint 
DECLARE	@ProductView tinyint 
DECLARE	@Prorate tinyint
DECLARE	@EmployerProvided tinyint 
DECLARE	@COBRA_Flag tinyint 
DECLARE	@HIPAA_Flag tinyint 
DECLARE	@DependentFlag tinyint 
DECLARE	@BeneficiaryFlag tinyint 
DECLARE	@ShowVolumeFlag tinyint 
DECLARE	@ViewCostFlag tinyint 
DECLARE	@TaxBasis tinyint 
DECLARE	@TermCode tinyint 
DECLARE	@IsAutomatic tinyint
DECLARE	@DependentCheckFlag tinyint
DECLARE	@ApplyMaxSalaryFlag tinyint
DECLARE	@MaxSalary decimal(18,8) 
DECLARE	@BaseDateForCostAgeCalculationID int
DECLARE	@EmployerKey varchar(30)
DECLARE	@AuditLogonID int
DECLARE	@ProductLongName varchar(100)
DECLARE	@GuaranteedIssueSalMultiple decimal(18,8)
DECLARE	@NewHireDefaultCovAmount decimal(18,8) 
DECLARE	@MaxVolSalMultiple decimal(18,8)
DECLARE	@NewHireMaxVolume decimal(18,8) 
DECLARE	@NewHireMaxVolSalMultiple decimal(18,8)
DECLARE	@NewHireGI decimal(18,8)
DECLARE	@NewHireGISalMultiple decimal(18,8)
DECLARE	@EOIStepLimitProcessFlag tinyint 
DECLARE	@ShowDuplicateCovAmtFlag tinyint 
DECLARE	@NotReInstatementWaitingRuleID int 
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int 
DECLARE	@ProductPlanStartDate smalldatetime
DECLARE	@ProductPlanEndDate smalldatetime 
DECLARE	@ConfirmationPageFlag tinyint 
DECLARE	@SalaryEligibilityFlag tinyint 
DECLARE	@SalaryMinCheckFlag tinyint
DECLARE	@SalaryEligibilityMinAmount decimal(18,8)
DECLARE	@SalaryEligibilityMinProcessFlag tinyint 
DECLARE	@SalaryMaxCheckFlag tinyint 
DECLARE	@SalaryEligibilityMaxAmount decimal(18,8) 
DECLARE	@SalaryEligibilityMaxProcessFlag  tinyint 
DECLARE	@GeneralPurposeFlag tinyint
DECLARE	@GeneralPurposeDate smalldatetime
DECLARE	@GeneralPurposeID int 
DECLARE	@GeneralPurposeString  varchar(50)
DECLARE	@HireDateUseFlag tinyint
DECLARE	@ProductStartAppFlag tinyint 
DECLARE	@ProductStartDate smalldatetime 
DECLARE	@ProductTerminationAppFlag tinyint
DECLARE	@ProductTerminationDate smalldatetime
DECLARE	@SalaryCorridor decimal(18,8) 
DECLARE	@BaseDateForProductAvailibilityID int
DECLARE	@ProductAvailibilityYears int 
DECLARE 	@TaxSelectionFlag tinyint
DECLARE 	@GrandFatherProductFlag tinyint
DECLARE 	@ProductCampusTypeFlag tinyint
DECLARE 	@BeneficiaryEmployeeFlag tinyint
Declare 	@ColonialBenefitGroupID int
Set @ProductsID  = 205
Set @eeProductTypeID = 3
Set @ProductName = "Volumet Product"
Set @EmployersID = 17
Set @ProductLongName = "Volumet Product"
Set @ProductOrder = 32
Set @AuditLogonID = 3
Set @CNFServerInfoID = 1
Set @BeneficiaryFlag = 0
Set @NYFlag = 0
--Set @ColonialBenefitGroupID = 0

--Set @NotReinstatementWaitingRuleID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50), @cmd varchar(3000), @Str1 varchar(50), @cmd1 nvarchar(500), @paramdef nvarchar(250)
Declare @ProductOrderCount int,  @TableName varchar(50)
Declare @PreBeneficiaryFlag tinyint,@BeneficiaryShowFlag tinyint,@DependentShowFlag tinyint
Declare @RecordID int, @ColonialBenefitGroupName varchar(50),@ExternalValue varchar(50),@CampusStatusFlag tinyint
Declare @DefaultColonialFlag tinyint
Declare @TransactionName varchar(50),@ProductNameCount int
Declare @PreGPString varchar(50),@OptionTableName varchar(50),@PreGrandFatherProductFlag tinyint
Declare @PreTerminationDate smalldatetime
Declare @OptionsLevelsTextTableName varchar(50)

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @TransactionName = object_name(@@ProcID)

BEGIN
	SET NOCOUNT ON
	Set XACT_ABORT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			If @NYFlag = 0
				BEGIN
					Set @TableName = 'Products'
					Set @OptionTableName = 'Options'
					Set @OptionsLevelsTextTableName = 'OptionsLevelsText'
				END
			Else if @NYFlag = 1
				BEGIN
					Set @TableName = 'NextYearProducts'
					Set @OptionTableName = 'NextYearOptions'
					Set @OptionsLevelsTextTableName = 'NextYearOptionsLevelsText'
				END
			Else
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END

			/* Verify Unique Product Order  AND Product Name*/
			Set @cmd1 = N''+' Select @ProductOrderCount  = count(*),@ProductNameCount = (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where
			ProductsID != '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)+' and ProductName = "'+ltrim(@ProductName)+'" ) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where
			ProductsID != '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)+' and ProductOrder = '+ltrim(@ProductOrder)
			Set @paramdef = N' @ProductOrderCount int Output, @ProductNameCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@ProductOrderCount Output, @ProductNameCount Output
			
			If @ProductOrderCount > 0 OR @ProductNameCount > 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END
				
			/* The DependentFlag and BeneficiaryFlag fields in the Products table depend on the DependentShowFlag and BeneficiaryShowFlag fromt he Employers table resp
				If the flags in the Employers table are set to 0 then the corresponding flags in the Products table whould also be 0**/
			Set @cmd1 = N''+' Select @BeneficiaryShowFlag = BeneficiaryShowFlag ,@DependentShowFlag = DependentShowFlag from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)
			Set @paramdef = N' @BeneficiaryShowFlag tinyint Output, @DependentShowFlag tinyint Output '
			Exec sp_executesql @cmd1,@paramdef,@BeneficiaryShowFlag Output, @DependentShowFlag Output
			
			If @BeneficiaryShowFlag = 0
				Set @BeneficiaryFlag = 0
			If @DependentShowFlag = 0
				Set @DependentFlag = 0

			Set @cmd1 = N''+' Select @PreGrandFatherProductFlag = GrandFatherProductFlag,@PreTerminationDate = ProductTerminationDate from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where ProductsID = '+ltrim(@ProductsID)
			Set @paramdef = N' @PreGrandFatherProductFlag tinyint Output , @PreTerminationDate smalldatetime Output '
			Exec sp_executesql @cmd1,@paramdef,@PreGrandFatherProductFlag Output ,@PreTerminationDate Output
			
			If @PreBeneficiaryFlag is NULL
				BEGIN
					Set @cmd1 = N''+' SELECT @PreBeneficiaryFlag = BeneficiaryFlag,@PreGPString = GeneralPurposeString  from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where ProductsID = '+ltrim(@ProductsID)+''
					Set @paramdef = N' @PreBeneficiaryFlag tinyint Output, @PreGPString  varchar(50) Output '
					Exec sp_executesql @cmd1,@paramdef,@PreBeneficiaryFlag Output, @PreGPString Output
				END

			Set @cmd1 = N''+'Select @CampusStatusFlag  = CampusConfigFlag from '+ltrim(@CampDBName)+'.dbo.eeCampusConfig'+''
			Set @paramdef = N' @CampusStatusFlag int Output '
			Exec sp_executesql @cmd1,@paramdef,@CampusStatusFlag Output

			BEGIN TRANSACTION	@TransactionName

					Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' 
									Set 		ProductName  = "'+ltrim(@ProductName)+'",ProductLongName  = "'+ltrim(@ProductLongName)+'",
											ProductOrder  = '+ltrim(@ProductOrder)+',MaxProdVolumeCombinedID = '+isnull(ltrim(str(@MaxProdVolumeCombinedID)),0)+',
											GuaranteedIssue = '+isnull(ltrim(@GuaranteedIssue),0)+',GuaranteedIssueSalMultiple = '+isnull(ltrim(@GuaranteedIssueSalMultiple),0)+',
											MaximumVolume = '+isnull(ltrim(@MaximumVolume),0)+',MinimumVolume = '+isnull(ltrim(@MinimumVolume),0)+',
											MaxVolSalMultiple = '+isnull(ltrim(@MaxVolSalMultiple),0)+',SalaryTypesID = '+isnull(ltrim(str(@SalaryTypesID)),0)+',
											RoundingSalaryRuleID = '+isnull(ltrim(str(@RoundingSalaryRuleID)),@Str1)+',RoundingVolumeRuleID = '+isnull(ltrim(str(@RoundingVolumeRuleID)),@Str1)+',
											RoundingCostRuleID = '+isnull(ltrim(str(@RoundingCostRuleID)),@Str1)+',EOIProcessFlag = '+isnull(ltrim(str(@EOIProcessFlag)),0)+',
											EOIStepLimitProcessFlag = '+isnull(ltrim(str(@EOIStepLimitProcessFlag)),0)+',ProductView = '+isnull(ltrim(str(@ProductView)),1)+',
											NewHireMaxVolume = '+isnull(ltrim(@NewHireMaxVolume),0)+',Prorate = '+isnull(ltrim(str(@Prorate)),0)+',COBRA_Flag = '+isnull(ltrim(str(@COBRA_Flag)),0)+',
											NewHireMaxVolSalMultiple = '+isnull(ltrim(@NewHireMaxVolSalMultiple),0)+',NewHireGI = '+isnull(ltrim(@NewHireGI),0)+',
											NewHireGISalMultiple = '+isnull(ltrim(@NewHireGISalMultiple),0)+',BenForceFlag =  '+isnull(ltrim(str(@BenForceFlag)),0)+',
											DependentFlag = '+isnull(ltrim(str(@DependentFlag)),0)+',BeneficiaryFlag = '+isnull(ltrim(str(@BeneficiaryFlag)),0)+',
											ShowVolumeFlag = '+isnull(ltrim(str(@ShowVolumeFlag)),0)+',ShowDuplicateCovAmtFlag = '+isnull(ltrim(str(@ShowDuplicateCovAmtFlag)),0)+',
											ViewCostFlag = '+isnull(ltrim(str(@ViewCostFlag)),0)+',TaxBasis = '+isnull(ltrim(str(@TaxBasis)),0)+',
											IsAutomatic = '+isnull(ltrim(str(@IsAutomatic)),0)+',DependentCheckFlag = '+isnull(ltrim(str(@DependentCheckFlag)),0)+',
											ApplyMaxSalaryFlag = '+isnull(ltrim(str(@ApplyMaxSalaryFlag)),0)+',MaxSalary = '+isnull(ltrim(@MaxSalary),0)+',
											EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',AuditLogonID = '+ltrim(@AuditLogonID)+',
											TaxSelectionFlag = '+isnull(ltrim(str(@TaxSelectionFlag)),0)+',GrandFatherProductFlag = '+isnull(ltrim(str(@GrandFatherProductFlag)),0)+',
											ProductCampusTypeFlag = '+isnull(ltrim(str(@ProductCampusTypeFlag)),0)+',BeneficiaryEmployeeFlag = '+isnull(ltrim(str(@BeneficiaryEmployeeFlag)),0)+',
											ProductPlanStartDate = '+isnull('"'+ltrim(@ProductPLanStartDate)+'"',@Str1)+',ProductPlanEndDate = '+isnull('"'+ltrim(@ProductPlanEndDate)+'"',@Str1)+',
											ConfirmationPageFlag = '+isnull(ltrim(str(@ConfirmationPageFlag)),0)+',SalaryEligibilityFlag = '+isnull(ltrim(str(@SalaryEligibilityFlag)),0)+',
											SalaryMinCheckFlag = '+isnull(ltrim(str(@SalaryMinCheckFlag)),0)+',SalaryEligibilityMinAmount = '+isnull(ltrim(@SalaryEligibilityMinAmount),0)+',
											SalaryEligibilityMinProcessFlag = '+isnull(ltrim(str(@SalaryEligibilityMinProcessFlag)),0)+',SalaryMaxCheckFlag = '+isnull(ltrim(str(@SalaryMaxCheckFlag)),0)+',
											SalaryEligibilityMaxAmount = '+isnull(ltrim(@SalaryEligibilityMaxAmount),0)+',SalaryEligibilityMaxProcessFlag = '+isnull(ltrim(str(@SalaryEligibilityMaxProcessFlag)),0)+',
											GeneralPurposeFlag = '+isnull(ltrim(str(@GeneralPurposeFlag)),0)+',GeneralPurposeDate = '+isnull('"'+ltrim(@GeneralPurposeDate)+'"',@Str1)+',
											GeneralPurposeID = '+isnull(ltrim(str(@GeneralPurposeID)),0)+',GeneralPurposeString = '+isnull('"'+ltrim(@GeneralPurposeString)+'"',@Str1)+',
											HireDateUseFlag = '+isnull(ltrim(str(@HireDateUseFlag)),0)+',ProductStartAppFlag = '+isnull(ltrim(str(@ProductStartAppFlag)),0)+',
											ProductStartDate = '+isnull('"'+ltrim(@ProductStartDate)+'"',@Str1)+',ProductTerminationAppFlag = '+isnull(ltrim(str(@ProductTerminationAppFlag)),0)+',
											ProductTerminationDate = '+isnull('"'+ltrim(@ProductTerminationDate)+'"',@Str1)+',SalaryCorridor = '+isnull(ltrim(@SalaryCorridor),0)+',
											ProductAvailibilityYears = '+isnull(ltrim(str(@ProductAvailibilityYears)),0)+',BaseDateForProductAvailibilityID = '+isnull(ltrim(str(@BaseDateForProductAvailibilityID)),0)+',
											EarnCreditsFlag = '+isnull(ltrim(str(@EarnCreditsFlag)),0)+', AllocateCreditsFlag = '+isnull(ltrim(str(@AllocateCreditsFlag)),0)+',
											ExcessCreditsFlag = '+isnull(ltrim(str(@ExcessCreditsFlag)),0)+', CreditsEarnedByFlag = '+isnull(ltrim(str(@CreditsEarnedByFlag)),0)+',
											AgeReductionTimingFlag = '+isnull(ltrim(str(@AgeReductionTimingFlag)),0)+', RoundingReducedVolumeRuleID = '+isnull(ltrim(str(@RoundingReducedVolumeRuleID)),0)+',
											VolumeReductionFlag = '+isnull(ltrim(str(@VolumeReductionFlag)),0)+',FrozenCostFlag = '+isnull(ltrim(str(@FrozenCostFlag)),0)+',
											PremiumProcessingOrder = '+isnull(ltrim(str(@PremiumProcessingOrder)),0)+', AmountEntryType = '+isnull(ltrim(str(@AmountEntryType)),0)+',
											FastAppUsedFlag = '+isnull(ltrim(str(@FastAppUsedFlag)),0)+', FastAppProductType = '+isnull(ltrim(str(@FastAppProductType)),0)+',
											ETSProductName = '+isnull('"'+ltrim(@ETSProductName)+'"',@Str1)+ ',ShowEmployerContributionFlag = ' + isnull(ltrim(str(@ShowEmployerContributionFlag)),0) +',
											CheckRejectedEOIFlag = ' + isnull(ltrim(str(@CheckRejectedEOIFlag)),0) +'
									Where	 ProductsID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)
					Exec (@cmd)
					If @@Error != 0 OR @@RowCount <= 0
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction
--BaseDateForCostAgeCalculationID = '+isnull(ltrim(str(@BaseDateForCostAgeCalculationID)),@Str1)+',
					/** This Processing is specific for the change in the BeneficiaryFlag setting of the Product. In case there is a change in the flag, the previous message will have to be deleted and
							a new message created for the Product
							The BeneficiaryFlag is not applicable to Option and OptionCoverage type of Product**/
				If @eeProductTypeID NOT IN (1,2,8,9,10)
					BEGIN
						If (@PreBeneficiaryFlag  = 0 and @BeneficiaryFlag = 1) OR (@PreBeneficiaryFlag = 1 and @BeneficiaryFlag = 0) 
						BEGIN
							Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage Where ProductsID = '+ltrim(@ProductsID)+' and
							eeASPPageID IN (Select CNFASPPageID from CNF_CustomMessageLookup_SYS Where CNFProductTypeID = '+ltrim(@eeProductTypeID)+' and
							CNFAEFlag = '+ltrim(@NYFlag)+'  and CNFBeneficiaryFlag = Case '+ltrim(@eeProductTypeID)+' When 1 then 0 
							when 2 then 0 when 3 then '+isnull(ltrim(str(@PreBeneficiaryFlag)),0)+' when 4 then '+isnull(ltrim(str(@PreBeneficiaryFlag)),0)+' when 5 then 
							'+isnull(ltrim(str(@PreBeneficiaryFlag)),0)+' when 6 then '+isnull(ltrim(str(@PreBeneficiaryFlag)),0)+' When 7 then 0  When 11 Then '+isnull(ltrim(str(@PreBeneficiaryFlag)),0)+'  End )'
							Exec(@cmd)
							If @@Error != 0 
								GOTO RollbackTransaction
							If (@cmd is Null) OR (@cmd = "")
								GOTO RollbackTransaction

							Set @cmd = ""
							Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage
							(EmployersID,eeASPPageID,eeASPSectionID,eeASPSectionName,eeFeaturesID,
							BenDepFlag,CurrentAEFlag,PersonsAdminFlag,ProductsID,Message,AuditLogonID)
							Select '+ltrim(@EmployersID)+',eeASPPageID,eeASPSectionID,eeASPSectionName,eeFeaturesID,
							BenDepFlag,CurrentAEFlag,PersonsAdminFlag,'+ltrim(@ProductsID)+',Message,'+ltrim(@AuditLogonID)+' from 
							'+ltrim(@CampDBName)+'.dbo.eeDefaultMessage eedm Where ProductTypeID = '+ltrim(@eeProductTypeID)+' and
							eeASPPageID IN (Select CNFASPPageID from CNF_CustomMessageLookup_SYS Where CNFProductTypeID = '+ltrim(@eeProductTypeID)+' and
							CNFAEFlag = '+ltrim(@NYFlag)+' and CNFBeneficiaryFlag = Case '+ltrim(@eeProductTypeID)+' When 1 then 0 
							when 2 then 0 when 3 then '+isnull(ltrim(str(@BeneficiaryFlag)),0)+' when 4 then '+isnull(ltrim(str(@BeneficiaryFlag)),0)+' when 5 then 
							'+isnull(ltrim(str(@BeneficiaryFlag)),0)+' when 6 then '+isnull(ltrim(str(@BeneficiaryFlag)),0)+' When 7 then 0  When 11 Then '+isnull(ltrim(str(@BeneficiaryFlag)),0)+' End )
							and (Select  count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage Where EmployersID = '+ltrim(@EmployersID)+' and ProductsID = '+ltrim(@ProductsID)+'
							and eeASPPageID = eedm.eeASPPageID and eeASPSectionID = eedm.eeASPSectionID and eeFeaturesID = eedm.eeFeaturesID) = 0 '
							
			--						print @cmd
							Exec (@cmd)
							If @@Error != 0  
								GOTO RollbackTransaction
							If (@cmd is Null) OR (@cmd = "")
								GOTO RollbackTransaction
						END
					END
					
					/* ProductType 5 and 6 will have the same Increment Volume for all Options including OptOut.
					The GeneralPurposeString should be provided for these Product Types**/
					-- OptOutFlag = 0 condition was removed on 2/4/2003 for product type 5,6 -- SD
					If (@eeProductTypeID in (5,6)) and (@PreGPString != @GeneralPurposeString) and (@GeneralPurposeString != "") and (convert(decimal(18,8),@GeneralPurposeString) > 0) and (@GeneralPurposeString is NOT NULL)
						BEGIN
								Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+' 
								Set SalaryMultiple = '+isnull(ltrim(@GeneralPurposeString),0)+'
								Where ProductsID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID) --+' and OptOutFlag  = 0 '
								Exec (@cmd)
								If @@Error != 0
									GOTO RollbackTransaction
						END
					Else If (@eeProductTypeID in (5,6)) and (@GeneralPurposeString = "" or @GeneralPurposeString is NULL OR len(@GeneralPurposeString) = 0)
						BEGIN
							Set @ReturnCode = 4
							GOTO RollbackTransaction
						END

					/** 3/3/2003 START **/
					If (@eeProductTypeID  = 11) and (@PreGPString != @GeneralPurposeString) and (@GeneralPurposeString != "") and (@GeneralPurposeString > 0) and (@GeneralPurposeString is NOT NULL)
						BEGIN
								Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+' 
								Set CreditCostFlag = '+isnull(ltrim(@GeneralPurposeString),0)+'
								Where ProductsID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)+' and OptOutFlag  = 0 '
								Exec (@cmd)
								If @@Error != 0
									GOTO RollbackTransaction
						END
					Else If (@eeProductTypeID = 11) and (@GeneralPurposeString = "" or @GeneralPurposeString is NULL OR len(@GeneralPurposeString) = 0)
						BEGIN
							Set @ReturnCode = 4
							GOTO RollbackTransaction
						END
					/** 3/3/2003 END **/
					/** 3/3/2004 EOI Start **/
					/** When Product level EOI set to 'None' set Options Levels EOI to 'None'**/
					If (@eeProductTypeID  = 11) and (@EOIProcessFlag = 0)
						BEGIN
							Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsLevelsTextTableName)+' 
								Set EOIProcessFlag = 0, EOIAmountFlag = 0 
								Where ProductsID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)
								Exec (@cmd)
								If @@Error != 0
									GOTO RollbackTransaction
						END
					/** 3/3/2004 EOI End **/

					/** GrandFatherProduct Logic **/
					/** If OptionTerminationDate > ProductTerminationDate then it should overwrite**/
					If (@GrandFatherProductFlag = 1) 
						BEGIN
							Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+'
							Set GrandFatherOptionFlag = '+ltrim(@GrandFatherProductFlag)+',
							OptionTerminationDate = '+isnull('"'+ltrim(@ProductTerminationDate)+'"',@Str1)+',
							OptionTerminationAppFlag = 1
							Where ProductsID = '+ltrim(@ProductsID)+' and OptOutFlag = 0'-- and "'+ltrim(@ProductTerminationDate)+'" <= Case GrandFatherOptionFlag When 1 Then OptionTerminationDate Else getdate() End ' --Removed for TD 1557 (Release 6.6)
							Exec (@cmd)
							If @@Error != 0 
								GOTO RollbackTransaction
						END
					Else If (@PreGrandFatherProductFlag = 1 and @GrandFatherProductFlag = 0)
						BEGIN
							Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+'
							Set GrandFatherOptionFlag = '+ltrim(@GrandFatherProductFlag)+',
							OptionTerminationDate = NULL,
							OptionTerminationAppFlag = 0
							Where ProductsID = '+ltrim(@ProductsID)+' and OptOutFlag = 0'-- and "'+ltrim(@PreTerminationDate)+'" <= Case GrandFatherOptionFlag When 1 Then OptionTerminationDate Else getdate() End ' --Removed for TD 1557 (Release 6.6)
							Exec (@cmd)
							If @@Error != 0 
								GOTO RollbackTransaction
						END
						
					/* Colonial Product Mapping Code*/
	--			Select @CampusStatusFlag
					If @CampusStatusFlag = 1  
						BEGIN
							Set @cmd1 = N''+'Select @RecordID = RecordID from '+ltrim(@CampDBName)+'.dbo.ExternalPluginColumnMap Where Value = '+ltrim(convert(varchar(50),@ProductsID))+' and Name = "ProductIDToBenefitName"'
							Set @paramdef = N' @RecordID int Output'
							Exec sp_executesql @cmd1,@paramdef,@RecordID Output

							If (@RecordID is NOT NULL AND @RecordID != 0) 
								BEGIN
									If @ColonialBenefitGroupID = 0
										BEGIN
											Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.ExternalPluginColumnMap Where RecordID = '+ltrim(@RecordID)
											Exec (@cmd)
											If @@Error != 0  OR @@RowCount <= 0 
												GOTO RollbackTransaction
											If (@cmd is Null) OR (@cmd = "")
												GOTO RollbackTransaction
										END
									Else
										BEGIN
											Select @ColonialBenefitGroupName = ColonialBenefitGroupName from CNF_ColonialBenefitGroupName Where ColonialBenefitGroupID = @ColonialBenefitGroupID
											Set @ExternalValue = ''+ltrim(@EmployersID)+'_'+ltrim(@ColonialBenefitGroupName)
											Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.ExternalPluginColumnMap 
											Set ExternalValue = "'+ltrim(@ExternalValue)+'" Where RecordID = '+ltrim(@RecordID)
											Exec (@cmd)
											If @@Error != 0  OR @@RowCount <= 0 
												GOTO RollbackTransaction
											If (@cmd is Null) OR (@cmd = "")
												GOTO RollbackTransaction
										END
								END
							Else
								BEGIN
									If @ColonialBenefitGroupID > 0
										BEGIN
												Set @cmd1 = N''+'Select @RecordID = isnull(max(RecordID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.ExternalPluginColumnMap'
												Set @paramdef = N' @RecordID int Output '
												Exec sp_executesql @cmd1,@paramdef,@RecordID Output

												Select @ColonialBenefitGroupName = ColonialBenefitGroupName from CNF_ColonialBenefitGroupName Where ColonialBenefitGroupID = @ColonialBenefitGroupID
												Set @ExternalValue = ''+ltrim(@EmployersID)+'_'+ltrim(@ColonialBenefitGroupName)

												Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.ExternalPluginColumnMap (RecordID,Name,Value,ExternalValue,AuditLogonID)
													Values('+ltrim(@RecordID)+',"ProductIDToBenefitName","'+ltrim(convert(varchar(50),@ProductsID))+'","'+ltrim(@ExternalValue)+'",'+ltrim(@AuditLogonID)+')'
												Exec (@cmd)
												If @@Error != 0  OR @@RowCount <= 0 
													GOTO RollbackTransaction
												If (@cmd is Null) OR (@cmd = "")
													GOTO RollbackTransaction
										END
								END
						END
				
				GOTO CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END

RollBackTransaction:
If @@TranCount > 0
	ROLLBACK TRANSACTION @TransactionName
	If @ReturnCode != 4
		Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
	IF @@Trancount > 0
		COMMIT TRANSACTION @TransactionName
	Set @ReturnCode = 0
ReturnResult:
Set XACT_ABORT OFF
--	Select @ReturnCode
END	

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
