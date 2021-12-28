SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE Procedure stage.stp_I_Products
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
	@ShowEmployerContributionFlag tinyint =0,
	@CheckRejectedEOIFlag tinyint = 0,
	@ReturnCode int Output,
	@NewID int Output

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/13/2002
	Created By		: Yogesh P
	Description		: This procedure inserts a new products in the Products and/or NextYearProducts table

	Modification Date	: 4\16\2002
	Modified By		: Yogesh P
	Description		: This Procedure is modifed to manage the Default Message for the ProductSpecific Messages.
	
	Modification Date	: 11/25/2002
	Modified By		: Yogesh P
	Description		: This Procedure is modifed to save the Increment Volume in Product Type 5 & 6 in the GeneralPurposeString Column. This is used
	in the Options table and the condition is that all options in the Increment type procedure should have the same incremental volume
	
	Modification Date	: 1/8/2003
	Modified By		: Yogesh P
	Description		: 	 Added a new field BenForceFlag to the Parameters list and removed NewHireDefaultCoverageAmount from the list

	Modification Date	: 3/15/2003
	Modified By		: Yogesh P
	Description		:	modified the Custom Message statement to handle Product Type id = 8
	
	Modification Date	: 3/1/2004
	Modified By		: Yogesh P
	Description		: added new fields as a part of 5.5 release

	Modification Date	: 7/22/2004
	Modified By		: Yogesh P
	Description		: added new fields as a part of 5.6 release, FrozenCostFlag

	Modification Date	: 2/1/2005
	Modified By		: Carlis
	Description		: added new fields as a part of 6.5 release, PremiumProcessingOrder

	Modification Date	: 8/11/2005
	Modified By		: Yogesh P
	Description		: added new fields as a part of 6.6 release, FastAppUsedFlag,FastAppProductType
	
	Modification Date	: 3/5/2009
	Modified By		: Subhash
	Description		: added new fields as a part of 9.5 release: ShowEmployerContributionFlag

	Modification Date	: 3/25/2010
	Modified By		: Subhash
	Description		: added new fields as a part of 10.5 release: CheckRejectedEOIFlag
	
**/

/**Test Variable Definition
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
DECLARE	@NewID int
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
Declare		@BenForceFlag tinyint,
	@EarnCreditsFlag tinyint  ,
	@AllocateCreditsFlag tinyint,
	@ExcessCreditsFlag tinyint,
	@CreditsEarnedByFlag tinyint,
	@AgeReductionTimingFlag tinyint,
	@RoundingReducedVolumeRuleID int,
	@VolumeReductionFlag tinyint

--Set @ProductsID  = 108
Set @eeProductTypeID = 12
Set @ProductName = "acc"
Set @EmployersID = 37
Set @ProductLongName = "acc"
Set @ProductOrder = 55
Set @AuditLogonID = 3
Set @CNFServerInfoID = 1
Set @NYFlag = 0
Set @EarnCreditsFlag = 1
Set @productPlanStartDate = '1/1/2004'
Set @ProductPlanEndDate = '12/31/2004'

--Set @NotReinstatementWaitingRuleID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50), @cmd varchar(3000), @Str1 varchar(50), @cmd1 nvarchar(500),  @paramdef nvarchar(100)
Declare @ProductOrderCount int,  @NewProductsID int
Declare @TableName varchar(50),  @WhereClause varchar(50),  @CustomMessageCount int
Declare @RecordID int, @ColonialBenefitGroupName varchar(50),@ExternalValue varchar(50),@CampusStatusFlag tinyint
Declare @DefaultColonialFlag tinyint
Declare @BeneficiaryShowFlag tinyint,@DependentShowFlag tinyint
Declare @TransactionName varchar(50) 

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0
Set @WhereClause = ' '

Set @TransactionName  = object_name(@@ProcID)

BEGIN
	SET NOCOUNT ON
	Set XACT_ABORT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

--	SELECT 'Got Here'
	If @CampDBName ! = ""
		BEGIN
			If @NYFlag = 0
				Set @TableName = 'Products'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearProducts'
			Else
				BEGIN
					Set @ReturnCode = -1
					Set @NewID = 0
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
			
			/** For Product Type 5 and 6 the GeneralPurposeString is used to store the Increment Volume. This field needs to be 
			 populated for this Product Types**/
			If (@eeProductTypeID in (5,6)) and (@GeneralPurposeString = "" or @GeneralPurposeString is NULL OR len(@GeneralPurposeString) = 0)
				BEGIN
					Set @ReturnCode = 4
					Set @NewID  =0
					GOTO ReturnResult
				END
					
			Set @cmd1 = N''+'select @NewProductsID = max(MaxID) from (select isnull(max(ProductsID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.Products
				union select isnull(max(ProductsID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.NextYearProducts) As MaxIDs'
				Set @paramdef = N' @NewProductsID int Output '
				Exec sp_executesql @cmd1,@paramdef,@NewProductsID Output

				If @NewProductsID is NULL
					Set @NewProductsID = 1
					
			BEGIN TRANSACTION @TransactionName

			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
					(ProductsID,eeProductTypeID,EmployersID,ProductName,ProductLongName,
					ProductOrder,MaxProdVolumeCombinedID,GuaranteedIssue,GuaranteedIssueSalMultiple,
					MaximumVolume,MinimumVolume,MaxVolSalMultiple,SalaryTypesID,RoundingSalaryRuleID,
					RoundingVolumeRuleID,RoundingCostRuleID,NewHireMaxVolume,NewHireMaxVolSalMultiple,
					NewHireGI,NewHireGISalMultiple,EOIProcessFlag,EOIStepLimitProcessFlag,ProductView,Prorate,
					BenForceFlag,COBRA_Flag,DependentFlag,BeneficiaryFlag,ShowVolumeFlag,
					ShowDuplicateCovAmtFlag,ViewCostFlag,TaxBasis,IsAutomatic,DependentCheckFlag,
					ApplyMaxSalaryFlag,MaxSalary,BaseDateForCostAgeCalculationID,EmployerKey,AuditLogonID,
					TaxSelectionFlag,GrandFatherProductFlag,ProductCampusTypeFlag,BeneficiaryEmployeeFlag,
					ProductPlanStartDate,ProductPlanEndDate,ConfirmationPageFlag,SalaryEligibilityFlag,SalaryMinCheckFlag,
					SalaryEligibilityMinAmount,SalaryEligibilityMinProcessFlag,SalaryMaxCheckFlag,SalaryEligibilityMaxAmount,
					SalaryEligibilityMaxProcessFlag,GeneralPurposeFlag,GeneralPurposeDate,GeneralPurposeID,GeneralPurposeString,
					HireDateUseFlag,ProductStartAppFlag,ProductStartDate,ProductTerminationAppFlag,ProductTerminationDate,
					SalaryCorridor,BaseDateForProductAvailibilityID,ProductAvailibilityYears,EarnCreditsFlag,AllocateCreditsFlag,
					ExcessCreditsFlag,CreditsEarnedByFlag,AgeReductionTimingFlag,RoundingReducedVolumeRuleID,
					VolumeReductionFlag,FrozenCostFlag,PremiumProcessingOrder,AmountEntryType,FastAppUsedFlag,FastAppProductType,
					ETSProductName, ShowEmployerContributionFlag, CheckRejectedEOIFlag)
					Values	('+ltrim(@NewProductsID)+','+ltrim(@eeProductTypeID)+','+ltrim(@EmployersID)+',"'+ltrim(@ProductName)+'",
					"'+ltrim(@ProductLongName)+'",'+ltrim(@ProductOrder)+','+isnull(ltrim(str(@MaxProdVolumeCombinedID)),0)+',
					'+isnull(ltrim(@GuaranteedIssue),0)+','+isnull(ltrim(@GuaranteedIssueSalMultiple),0)+','+isnull(ltrim(@MaximumVolume),0)+',
					'+isnull(ltrim(@MinimumVolume),0)+','+isnull(ltrim(@MaxVolSalMultiple),0)+','+isnull(ltrim(str(@SalaryTypesID)),0)+',
					'+isnull(ltrim(str(@RoundingSalaryRuleID)),@Str1)+','+isnull(ltrim(str(@RoundingVolumeRuleID)),@Str1)+',
					'+isnull(ltrim(str(@RoundingCostRuleID)),@Str1)+',	'+isnull(ltrim(@NewHireMaxVolume),0)+',
					'+isnull(ltrim(@NewHireMaxVolSalMultiple),0)+','+isnull(ltrim(@NewHireGI),0)+','+isnull(ltrim(@NewHireGISalMultiple),0)+',
					'+isnull(ltrim(str(@EOIProcessFlag)),0)+','+isnull(ltrim(str(@EOIStepLimitProcessFlag)),0)+','+isnull(ltrim(str(@ProductView)),1)+',
					'+isnull(ltrim(str(@Prorate)),0)+','+isnull(ltrim(str(@BenForceFlag)),0)+','+isnull(ltrim(str(@COBRA_Flag)),0)+',
					'+isnull(ltrim(str(@DependentFlag)),0)+','+isnull(ltrim(str(@BeneficiaryFlag)),0)+','+isnull(ltrim(str(@ShowVolumeFlag)),0)+',
					'+isnull(ltrim(str(@ShowDuplicateCovAmtFlag)),0)+','+isnull(ltrim(str(@ViewCostFlag)),0)+','+isnull(ltrim(str(@TaxBasis)),0)+',
					'+isnull(ltrim(str(@IsAutomatic)),0)+','+isnull(ltrim(str(@DependentCheckFlag)),0)+','+isnull(ltrim(str(@ApplyMaxSalaryFlag)),0)+',
					'+isnull(ltrim(@MaxSalary),0)+','+isnull(ltrim(str(@BaseDateForCostAgeCalculationID)),@Str1)+','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+',
					'+isnull(ltrim(str(@TaxSelectionFlag)),0)+','+isnull(ltrim(str(@GrandFatherProductFlag)),0)+','+isnull(ltrim(str(@ProductCampusTypeFlag)),0)+',
					'+isnull(ltrim(str(@BeneficiaryEmployeeFlag)),0)+','+isnull('"'+ltrim(@ProductPLanStartDate)+'"',@Str1)+','+isnull('"'+ltrim(@ProductPlanEndDate)+'"',@Str1)+',
					'+isnull(ltrim(str(@ConfirmationPageFlag)),0)+','+isnull(ltrim(str(@SalaryEligibilityFlag)),0)+','+isnull(ltrim(str(@SalaryMinCheckFlag)),0)+',
					'+isnull(ltrim(@SalaryEligibilityMinAmount),0)+','+isnull(ltrim(str(@SalaryEligibilityMinProcessFlag)),0)+','+isnull(ltrim(str(@SalaryMaxCheckFlag)),0)+',
					'+isnull(ltrim(@SalaryEligibilityMaxAmount),0)+','+isnull(ltrim(str(@SalaryEligibilityMaxProcessFlag)),0)+','+isnull(ltrim(str(@GeneralPurposeFlag)),0)+',
					'+isnull('"'+ltrim(@GeneralPurposeDate)+'"',@Str1)+','+isnull(ltrim(str(@GeneralPurposeID)),0)+','+isnull('"'+ltrim(@GeneralPurposeString)+'"',@Str1)+',
					'+isnull(ltrim(str(@HireDateUseFlag)),0)+','+isnull(ltrim(str(@ProductStartAppFlag)),0)+','+isnull('"'+ltrim(@ProductStartDate)+'"',@Str1)+',
					'+isnull(ltrim(str(@ProductTerminationAppFlag)),0)+','+isnull('"'+ltrim(@ProductTerminationDate)+'"',@Str1)+',
					'+isnull(ltrim(@SalaryCorridor),0)+','+isnull(ltrim(str(@BaseDateForProductAvailibilityID)),0)+','+isnull(ltrim(str(@ProductAvailibilityYears)),0)+',
					'+isnull(ltrim(str(@EarnCreditsFlag)),0)+','+isnull(ltrim(str(@AllocateCreditsFlag)),0)+','+isnull(ltrim(str(@ExcessCreditsFlag)),0)+',
					'+isnull(ltrim(str(@CreditsEarnedByFlag)),0)+','+isnull(ltrim(str(@AgeReductionTimingFlag)),0)+','+isnull(ltrim(str(@RoundingReducedVolumeRuleID)),0)+',
					'+isnull(ltrim(str(@VolumeReductionFlag)),0)+','+isnull(ltrim(str(@FrozenCostFlag)),0)+','+isnull(ltrim(str(@PremiumProcessingOrder)),0)+',
					'+isnull(ltrim(str(@AmountEntryType)),0)+',
					'+isnull(ltrim(str(@FastAppUsedFlag)),0)+','+isnull(ltrim(str(@FastAppProductType)),0)+',
					'+isnull('"'+ltrim(@ETSProductName)+'"',@Str1)+','+ isnull(ltrim(str(@ShowEmployerContributionFlag)),0) +','+ isnull(ltrim(str(@CheckRejectedEOIFlag)),0) + ')'

			Exec (@cmd)
--			print @cmd
--			Select @@Error
--			Select @@RowCount
			--Select * from v50_Campus.dbo.products where ProductsID = @NewProductsID
--			If @@RowCount = 0
--				Begin
--				Select 'warning'
--				End
			If (@@Error != 0  OR @@RowCount <= 0 )
				Begin
--				Select @@Error, @@RowCount
				GOTO RollbackTransaction
				End
			If (@cmd is Null) OR (@cmd = "")
				Begin
--				Select '2'
				GOTO RollbackTransaction
				End
			Set @cmd = ""				
			/** 315/2003 START **/
			If (@eeProductTypeID NOT IN(8,9,10)) OR (@eeProductTypeID = 8 and @NYFlag = 0)
				BEGIN
					Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage
						(EmployersID,eeASPPageID,eeASPSectionID,eeASPSectionName,eeFeaturesID,
						BenDepFlag,CurrentAEFlag,PersonsAdminFlag,ProductsID,Message,AuditLogonID)
						Select '+ltrim(@EmployersID)+',eeASPPageID,eeASPSectionID,eeASPSectionName,eeFeaturesID,
						BenDepFlag,CurrentAEFlag,PersonsAdminFlag,'+ltrim(@NewProductsID)+',Message,'+ltrim(@AuditLogonID)+' from 
						'+ltrim(@CampDBName)+'.dbo.eeDefaultMessage Where ProductTypeID = '+ltrim(@eeProductTypeID)+' and
						eeASPPageID IN (Select CNFASPPageID from CNF_CustomMessageLookup_SYS Where CNFProductTypeID = '+ltrim(@eeProductTypeID)+' and
						CNFAEFlag = Case '+ltrim(@NYFlag)+' When 0 then 0 when 1 then 1 End and 
						CNFBeneficiaryFlag = Case '+ltrim(@eeProductTypeID)+' when 3 then '+isnull(ltrim(str(@BeneficiaryFlag)),0)+'
						when 4 then '+isnull(ltrim(str(@BeneficiaryFlag)),0)+' when 5 then '+isnull(ltrim(str(@BeneficiaryFlag)),0)+' when 6 then '+isnull(ltrim(str(@BeneficiaryFlag)),0)+'
						when 11 then '+isnull(ltrim(str(@BeneficiaryFlag)),0) + ' Else 0 End )'
			/** 3/15/2003 END **/
					Exec (@cmd)

			--		Select @@RowCount
					If (@@Error != 0  OR @@RowCount <= 0 )
						Begin
						GOTO RollbackTransaction
						End
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction
				END
--				print @cmd
			/* Colonal Product Configuration */					
			Set @cmd1 = N''+'Select @CampusStatusFlag  = CampusConfigFlag from '+ltrim(@CampDBName)+'.dbo.eeCampusConfig'+''
			Set @paramdef = N' @CampusStatusFlag int Output '
			Exec sp_executesql @cmd1,@paramdef,@CampusStatusFlag Output
	--		Select '3'
			If @CampusStatusFlag = 1 and @ColonialBenefitGroupID > 0
				BEGIN
					Set @cmd1 = N''+'Select @RecordID = isnull(max(RecordID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.ExternalPluginColumnMap'
					Set @paramdef = N' @RecordID int Output '
					Exec sp_executesql @cmd1,@paramdef,@RecordID Output

					Select @ColonialBenefitGroupName = ColonialBenefitGroupName,@DefaultColonialFlag = DefaultFlag  from CNF_ColonialBenefitGroupName Where ColonialBenefitGroupID = @ColonialBenefitGroupID
					If @DefaultColonialFlag != 1
						BEGIN
							Set @ExternalValue = ''+ltrim(@EmployersID)+'_'+ltrim(@ColonialBenefitGroupName)
							Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.ExternalPluginColumnMap (RecordID,Name,Value,ExternalValue,AuditLogonID)
								Values('+ltrim(@RecordID)+',"ProductIDToBenefitName","'+ltrim(convert(varchar(50),@NewProductsID))+'","'+ltrim(@ExternalValue)+'",'+ltrim(@AuditLogonID)+')'
							Exec (@cmd)
--							Print @Cmd
							If @@Error != 0  OR @@RowCount <= 0 
								GOTO RollbackTransaction
							If (@cmd is Null) OR (@cmd = "")
								GOTO RollbackTransaction
						END
				END
							
			Goto CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			Set @NewID = 0
			GOTO ReturnResult
		END
		
RollBackTransaction:
	If @@TranCount > 0
		ROLLBACK TRANSACTION @TransactionName
	Set @ReturnCode = 1
	Set @NewID = 0
	Goto ReturnResult
CommitandComplete:
if @@Trancount > 0
	COMMIT TRANSACTION @TransactionName
Set @ReturnCode = 0
Set @NewID = @NewProductsID
ReturnResult:
Set XACT_ABORT OFF
--	Select @ReturnCode
--	Select @NewID
END	


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 
