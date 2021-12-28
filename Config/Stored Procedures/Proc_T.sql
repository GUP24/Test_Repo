SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO

Create Procedure stage.stp_T_CYtoNYData
	@JobID int,
	@ReturnCode int Output

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 8/13/2002
	Created By		: Yogesh P
	Description		: This Procedure transfer Current Year Data to the Next Year

	Modification Date	: 3/4/2003
	Modified By		: yogesh
	Description		: Modified stored procedure for 5.0 upgrade
	
	Modification Date	: 9/24/2003
	Modified By		: yogesh
	Description		: Modified stored procedure for ttweb 4989

	Modification Date	: 3/1/2004
	Modified By		: yogesh
	Description		: added 5.5 related changes

	Modification Date	: 3/17/2004
	Modified By		: subhash
	Description		: added 5.5 related changes for OptionsLevels tables

	Modification Date	: 2/15/2005
	Modified By		: scudd
	Description		: Added cleanup code to clean out NY messages that are left over to prevent errors

	Modification Date	: 8/11/2005
	Modified By		: Yogesh P
	Description		: added new fields as a part of 6.6 release, FastAppUsedFlag,FastAppProductType,ETSProductName,
						PolicyNumber2,HIPAAPlanName
						
	Modification Date	: 2/10/2006
	Modified By		: Yogesh P
	Description		: added FrozenCostFlag to the NextYearProducts insert statement.

	Modification Date	: 3/11/2009
	Modified By		: Subhash
	Description		: Added HSA changes for Rel 9.05

	Modification Date	: 7/14/2009
	Modified By		: Subhash
	Description		: Added Option Waiting Rules changes for Rel 9.08

	Modification Date	: 3/25/2010
	Modified By		: Subhash
	Description		: Added new fields in Products for Rel 10.05 CheckRejectedEOIFlag
						
	
**/

/** Test Variable Definition
Declare @ReturnCode int
Declare @JobID int
Set @JobID = 132
End Test Variable Definition **/
/** Test Variable Definition
Declare @ReturnCode int
Declare @JobID int
Set @JobID = 132
End Test Variable Definition **/
Declare @CampDBName varchar(50)
Declare @cmd varchar(7000)
Declare @Str1 varchar(5)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @CYFormulaValuesID int
Declare @DataTransferLogID int
Declare @DataTransferJobID int, @ErrorCode int,@ErrorSequence int,@CustomErrorMessage varchar(1000)
Declare @MyName varchar(50)
Declare @MessageNum int
Declare @Result int
Declare @RowCount int
Declare @DefaultCount int
Declare @SQLClause varchar(2000)

SET @MyName = Object_Name(@@ProcID)
Set @Str1 = 'Null'
Set @DefaultCount = 0
Set @SQLClause = ''
Declare @ProductsID int
Declare @EmployersID int
Declare @OptionsID int
Declare @CNFServerInfoID int
Declare @AuditLogonID int
Declare @Error int
Declare @CYProductName varchar(50)
Declare @CYOptionName varchar(50)
Declare @CYOptionsID int
Declare @NYOptionCount int
Declare @DependencyProductFlag tinyint
Declare @eeProductTypeID int

BEGIN
	SET NOCOUNT ON
	--SET XACT_ABORT ON
	BEGIN TRANSACTION @MyName
	
	If Not (@JobID is NULL  OR @JobID  = 0)
		Select @EmployersID = EmployersID, @ProductsID = ProductsID, @OptionsID = OptionsID,  @CNFServerInfoID = ServerID,@AuditLogonID = AuditLogonID
		from CNF_DataTransfer Where DataTransferJobID = @JobID
	Else
		BEGIN
			Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) 	Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5003
			GOTO ErrorHandler
		END

	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'delete ecm
	from	' + ltrim(@CampDBName) + '.dbo.employerscustomizemessage ecm
		inner join ' + ltrim(@CampDBName) + '.dbo.eedefaultmessage edm on ecm.eeasppageid = edm.eeasppageid and ecm.eeaspsectionid = edm.eeaspsectionid and ecm.eefeaturesid = edm.eefeaturesid
	where	employersid = ' + ltrim(@employersid) + '
		and edm.currentaeflag = 1
		and productsid > 0
		and (select count(*) from '+ltrim(@CampDBName)+'.dbo.nextyearproducts where productsid = ecm.productsid) = 0'

	exec (@cmd)

  	Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.NextYearEmployersZipCodes(EmployersID,EmployersZipCodes,EmployerKey,AuditLogonID)
  	Select EmployersID,EmployersZipCodes,EmployerKey,'+ltrim(@AuditLogonID)+' from '+ltrim(@CampDBName)+'.dbo.EmployersZipCodes Where EmployersID = '+ltrim(@EmployersID)+' and
  		 EmployersZipCodes not IN (Select EmployersZipCodes from '+ltrim(@CampDBName)+'.dbo.NextYearEmployersZipCodes Where EmployersID = '+ltrim(@EmployersID)+')'
	Exec (@cmd)
	Select @RowCount = @@RowCount, @Error = @@Error
	If @@Error != 0 
			BEGIN
					Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 1000
					GOTO ErrorHandler
				END
	If @RowCount > 0
				Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,'The ZipCodes were successfully transferred to Annual Enrollment')
  		 
	Set @cmd1 = N''+'Select @Result = count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearProducts Where ProductsID = '+ltrim(@ProductsID)+''
	Set @paramdef = N' @Result int Output '
	Exec sp_executesql @cmd1,@paramdef,@Result Output

	If @Result > 0 and (@OptionsID is NOT NULL AND @OptionsID > 0)
		BEGIN
			Set @cmd1 = N''+' Select @NYOptionCount = count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearOptions Where ProductsID = '+ltrim(@ProductsID)+' and OptionsID = '+ltrim(@OptionsID)+''
			Set @paramdef = N' @NYOptionCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@NYOptionCount Output
				
			If @NYOptionCount > 0
				BEGIN
					Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5002
					GOTO ErrorHandler
				END
		END
	Else If @Result > 0 and (@OptionsID is NULL OR @OptionsID = 0)
		BEGIN
			Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) 	Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5001
			GOTO ErrorHandler
		END
	
	
	
	Set @cmd1 = N''+' Select @CYProductName =ProductName, @eeProductTypeID = eeProductTypeID From '+ltrim(@CampDBName)+'.dbo.Products Where ProductsID = '+ltrim(@ProductsID)+''
	Set @paramdef = N' @CYProductName varchar(50) Output, @eeProductTypeID int Output '
	Exec sp_executesql @cmd1,@paramdef,@CYProductName Output, @eeProductTypeID Output

/** On 02/19/2003 **/
/** 2 NewHireDefaultCovAmount removed from the SQL statement **/
/** NewHireDefaultCovAmount,COBRA_Flag,DependentFlag,BeneficiaryFlag,ShowVolumeFlag,ShowDuplicateCovAmtFlag,ViewCostFlag,TaxBasis,IsAutomatic,DependentCheckFlag, **/

/** NewHireDefaultCovAmount,COBRA_Flag,DependentFlag,BeneficiaryFlag,ShowVolumeFlag,ShowDuplicateCovAmtFlag,ViewCostFlag,TaxBasis,IsAutomatic,DependentCheckFlag, **/

	If @Result <= 0
		BEGIN
			Set @cmd = ' Insert into '+ltrim(@CampDBName)+'.dbo.NextYearProducts (ProductsID,eeProductTypeID,EmployersID,ProductName,ProductLongName,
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
					VolumeReductionFlag,AmountEntryType,FastAppUsedFlag,FastAppProductType,ETSProductName,FrozenCostFlag, ShowEmployerContributionFlag, 
					CheckRejectedEOIFlag) 
					
					Select  ProductsID,eeProductTypeID,EmployersID,ProductName,ProductLongName,
					ProductOrder,MaxProdVolumeCombinedID,GuaranteedIssue,GuaranteedIssueSalMultiple,
					MaximumVolume,MinimumVolume,MaxVolSalMultiple,SalaryTypesID,RoundingSalaryRuleID,
					RoundingVolumeRuleID,RoundingCostRuleID,NewHireMaxVolume,NewHireMaxVolSalMultiple,
					NewHireGI,NewHireGISalMultiple,EOIProcessFlag,EOIStepLimitProcessFlag,ProductView,Prorate,
					BenForceFlag,COBRA_Flag,DependentFlag,BeneficiaryFlag,ShowVolumeFlag,
					ShowDuplicateCovAmtFlag,ViewCostFlag,TaxBasis,IsAutomatic,DependentCheckFlag,
					ApplyMaxSalaryFlag,MaxSalary,BaseDateForCostAgeCalculationID,EmployerKey,'+ltrim(@AuditLogonID)+',
					TaxSelectionFlag,GrandFatherProductFlag,ProductCampusTypeFlag,BeneficiaryEmployeeFlag,
					ProductPlanStartDate,ProductPlanEndDate,ConfirmationPageFlag,SalaryEligibilityFlag,SalaryMinCheckFlag,
					SalaryEligibilityMinAmount,SalaryEligibilityMinProcessFlag,SalaryMaxCheckFlag,SalaryEligibilityMaxAmount,
					SalaryEligibilityMaxProcessFlag,GeneralPurposeFlag,GeneralPurposeDate,GeneralPurposeID,GeneralPurposeString,
					HireDateUseFlag,ProductStartAppFlag,ProductStartDate,ProductTerminationAppFlag,ProductTerminationDate,
					SalaryCorridor,BaseDateForProductAvailibilityID,ProductAvailibilityYears,EarnCreditsFlag,AllocateCreditsFlag,
					ExcessCreditsFlag,CreditsEarnedByFlag,AgeReductionTimingFlag,RoundingReducedVolumeRuleID,
					VolumeReductionFlag,AmountEntryType,FastAppUsedFlag,FastAppProductType,ETSProductName,FrozenCostFlag, ShowEmployerContributionFlag,
					CheckRejectedEOIFlag  
					from '+ltrim(@CampDBName)+'.dbo.Products Where ProductsID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)
			Exec (@cmd)
			If @@Error != 0 
				BEGIN
					Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5004
					GOTO ErrorHandler
				END
			If (@eeProductTypeID = 14)
			begin
				Set @cmd = 'Insert Into '+ltrim(@CampDBName)+'.dbo.NextYearEmployersQuestion (eeQuestionID, EmployersID, ProductsID,  QuestionText,ConfirmationPageFlag, AuditLogonID)
							
							select eeQuestionID, EmployersID, ProductsID,  QuestionText,ConfirmationPageFlag, AuditLogonID
							from '+ltrim(@CampDBName)+'.dbo.EmployersQuestion Where ProductsID = '+ltrim(@ProductsID)
				Exec (@cmd)
				If @@Error != 0 
					BEGIN
						Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5020
						GOTO ErrorHandler
					END
			end
			Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,'The ' +ltrim(@CYProductName)+' Product was successfully transferred to Annual Enrollment')
		
			Set @cmd = ' Insert into '+ltrim(@CampDBName)+'.dbo.NextYearSegmentedCoverageAmount 
			(SegmentedCoverageRecordID,SegmentedCoverageAmountID,EmployersID,ProductsID,
			SegmentedCoverageName,SegmentedCoverageAmount,SalaryMultiple,CostAgeCoverageReduceRuleID,
			ProcessOrder,EmployerKey,AuditLogonID) 
			Select SegmentedCoverageRecordID,SegmentedCoverageAmountID,EmployersID,ProductsID,
			SegmentedCoverageName,SegmentedCoverageAmount,SalaryMultiple,CostAgeCoverageReduceRuleID,
			ProcessOrder,EmployerKey,'+ltrim(@AuditLogonID)+'  from '+ltrim(@CampDBName)+'.dbo.SegmentedCoverageAmount 
			Where ProductsID = '+ltrim(@ProductsID)+' and SegmentedCoverageRecordID NOT IN 
			(Select SegmentedCoverageRecordID from '+ltrim(@CampDBName)+'.dbo.NextYearSegmentedCoverageAmount 
			Where ProductsID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)+')'
			Exec (@cmd)
			Select @RowCount = @@RowCount, @Error = @@Error
			If @Error != 0 
				BEGIN
					Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5005
					GOTO ErrorHandler
				END
			If @RowCount > 0
				Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,''+ltrim(@RowCount)+' Segmented Rules For '+ltrim(@CYProductName)+' were successfully transferred to Annual Enrollment')
				
		END

		Set @cmd = 'Declare Csr_ForOptionsCopytoNextYear Cursor For Select OptionsID,OptionName from '+ltrim(@CampDBName)+'.dbo.Options Where ProductsID = '+ltrim(@ProductsID)+' AND
			OptionsID NOT IN (Select OptionsID from '+ltrim(@CampDBName)+'.dbo.NextYearOptions Where ProductsID = '+ltrim(@ProductsID)+' ) '
	
		If @OptionsID is NOT NULL
			Set @cmd = @cmd + 'and OptionsID = '+ltrim(@OptionsID)
	
		Exec (@cmd)
		Open Csr_ForOptionsCopytoNextYear
		Fetch Next from Csr_ForOptionsCopytoNextYear into @CYOptionsID,@CYOptionName
	
		While @@Fetch_Status = 0
			BEGIN
--			Select ' No 1'
				Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.NextYearOptions 
				(OptionsID,ProductsID,EmployersID,OptionName,OptionDisplayOrder,OptionProcessOrder,
				CarriersID,HomeZipEligibiltyType,WorkZipEligibilityType,LocationZipEligibilityType,
				LockInMonths,LockOutMonths,SalaryMultiple,FlatAmount,EOI_Step_Limit,MaximumStep,OptOutFlag,PCP1Flag,
				PCP2Flag,CarrierLink,CarrierLinkDescription,PhysicianFindLink,EmployerKey,SalaryFreezeFlag,
				CreditCostFlag,StudentAge,NonStudentAge,AuditLogonID,GrandFatherOptionFlag,PolicyNumber,GroupNumber,
				GeneralPurposeFlag,GeneralPurposeDate,GeneralPurposeID,GeneralPurposeString,OptionStartAppFlag,OptionStartDate,
				OptionTerminationAppFlag,OptionTerminationDate,SalaryEligibilityFlag,SalaryMinCheckFlag,SalaryEligibilityMinAmount,SalaryEligibilityMinProcessFlag,
				SalaryMaxCheckFlag,SalaryEligibilityMaxAmount,SalaryEligibilityMaxProcessFlag,DependencyProductFlag,HIPAAPlanName,PolicyNumber2, HighDeductibleFlag) 
				Select OptionsID,ProductsID,EmployersID,OptionName,OptionDisplayOrder,OptionProcessOrder,
				CarriersID,HomeZipEligibiltyType,WorkZipEligibilityType,LocationZipEligibilityType,
				LockInMonths,LockOutMonths,SalaryMultiple,FlatAmount,EOI_Step_Limit,MaximumStep,OptOutFlag,PCP1Flag,
				PCP2Flag,CarrierLink,CarrierLinkDescription,PhysicianFindLink,EmployerKey,SalaryFreezeFlag,
				CreditCostFlag,StudentAge,NonStudentAge,'+ltrim(@AuditLogonID)+',GrandFatherOptionFlag,PolicyNumber,GroupNumber,
				GeneralPurposeFlag,GeneralPurposeDate,GeneralPurposeID,GeneralPurposeString,OptionStartAppFlag,OptionStartDate,
				OptionTerminationAppFlag,OptionTerminationDate,SalaryEligibilityFlag,SalaryMinCheckFlag,SalaryEligibilityMinAmount,SalaryEligibilityMinProcessFlag,
				SalaryMaxCheckFlag,SalaryEligibilityMaxAmount,SalaryEligibilityMaxProcessFlag,DependencyProductFlag,HIPAAPlanName,PolicyNumber2, HighDeductibleFlag 
				from '+ltrim(@CampDBName)+'.dbo.Options Where OptionsID = '+ltrim(@CYOptionsID)
				Exec (@cmd)
				Select @RowCount = @@RowCount, @Error = @@Error
				If @Error != 0 
					BEGIN
						Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5006
						GOTO ErrorHandler
					END
				Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,' '+ltrim(@CYOptionName)+' was successfully transferred to Annual Enrollment')
			/** Options Coverages **/			
--			Select ' No 2'
				Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.NextYearOptionsCvgLevels 
				(eeCoverageLevelsID,OptionsID,EmployersID,CoverageName,CoverageDisplayOrder,
				EmployerKey,AuditLogonID, MinMonthHSAAmount,MaxMonthHSAAmount,EmployerHSAContribution )
				Select eeCoverageLevelsID,OptionsID,EmployersID,CoverageName,CoverageDisplayOrder,
				EmployerKey,'+ltrim(@AuditLogonID)+',MinMonthHSAAmount, MaxMonthHSAAmount,EmployerHSAContribution  
				from '+ltrim(@CampDBName)+'.dbo.OptionsCoverageLevels Where OptionsID = '+ltrim(@CYOptionsID)
				Exec (@cmd)
				Select @RowCount = @@RowCount, @Error = @@Error
				If @Error != 0 
					BEGIN
						Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5008
						GOTO ErrorHandler
					END
				If @RowCount > 0					
					Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,' '+ltrim(@RowCount)+' Coverages were  successfully transferred  for '+ltrim(@CYOptionName)+' Option to Annual Enrollment')

				/** 3/4/2003 START **/
				/** Options Levels and Text Transfer **/
				--select * from OptionsLevelsText where 0=1
				Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.NextYearOptionsLevelsText 
				(ProductsID,OptionsID,EmployersID,LevelFlag,LevelTypeFlag,LevelText,EmployerKey,AuditLogonID,EOIProcessFlag, EOIAmountFlag, EOIPermittedAmount, NewHireEOIPermittedAmount)
				Select ProductsID,OptionsID,EmployersID,LevelFlag,LevelTypeFlag,LevelText,EmployerKey,'+ltrim(@AuditLogonID)+', EOIProcessFlag, EOIAmountFlag, EOIPermittedAmount, NewHireEOIPermittedAmount  
				from '+ltrim(@CampDBName)+'.dbo.OptionsLevelsText Where ProductsID = '+ltrim(@ProductsID)+' and OptionsID = '+ltrim(@CYOptionsID)
				Exec (@cmd)
				Select @RowCount = @@RowCount, @Error = @@Error
				If @Error != 0 
					BEGIN
						Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5018
						GOTO ErrorHandler
					END
				If @RowCount > 0					
					Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,' '+ltrim(@RowCount)+' Levels Text  were  successfully transferred  for '+ltrim(@CYOptionName)+' Option to Annual Enrollment')
				
				-- select * from OptionsLevels where 0=1
				Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.NextYearOptionsLevels
				(OptionsLevelsID,ProductsID,EmployersID,OptionsID,LevelFlag,LevelName,LevelDisplayOrder,LevelProcessOrder,
				MinimumVolume,MaximumVolume,MaxVolSalMultiple,IncrementalAmount,VolumeFlag,EmployerKey,AuditLogonID, NewHireMinimumVolume, NewHireMaximumVolume)
				Select OptionsLevelsID,ProductsID,EmployersID,OptionsID,LevelFlag,LevelName,LevelDisplayOrder,LevelProcessOrder,
				MinimumVolume,MaximumVolume,MaxVolSalMultiple,IncrementalAmount,VolumeFlag,EmployerKey,AuditLogonID, NewHireMinimumVolume, NewHireMaximumVolume from
				'+ltrim(@CampDBName)+'.dbo.OptionsLevels Where ProductsID = '+ltrim(@ProductsID)+' and OptionsID = '+ltrim(@CYOptionsID)+'
				and OptionsLevelsID NOT IN (Select OptionsLevelsID from '+ltrim(@CampDBName)+'.dbo.NextYearOptionsLevels)'
				Exec (@cmd)
				Select @RowCount = @@RowCount, @Error = @@Error
				If @Error != 0 
					BEGIN
						Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5019
						GOTO ErrorHandler
					END
				If @RowCount > 0					
					Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,' '+ltrim(@RowCount)+' Levels  were  successfully transferred  for '+ltrim(@CYOptionName)+' Option to Annual Enrollment')
				
				/** 3/4/2003 END **/
				/** End of OptionsLevels Transfer code**/
				
				
				/** 3/4/2003 START **/
				/* The New Hire Default Setting is not changed during the Product transfer process but when the Option is getting transferred. 
				 If the Option is the New Hire Default in the Current Year then during the Option transfer the New Hire for the Product will be set*/
				/* ttweb Item :2762 . 10/13/2002 . Yogesh P*/
				/**Set @cmd1 = N''+' Select @DefaultCount = count(*) from '+ltrim(@CampDBName)+'.dbo.Products Where NewHireDefaultOptionID = '+ltrim(@CYOptionsID)+' and ProductsID = '+ltrim(@ProductsID)
				Set @paramdef = N' @DefaultCount int Output '
				Exec sp_executesql @cmd1,@paramdef,@DefaultCount Output
				
				If @DefaultCount > 0
					BEGIN
						Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.NextYearProducts 
						 Set NewHireDefaultOptionID = p.NewHireDefaultOptionID,NewHireDefaultCoverageID = p.NewHireDefaultCoverageID
						from '+ltrim(@CampDBName)+'.dbo.Products p INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearProducts nyp ON p.ProductsID = nyp.ProductsID
						Where p.ProductsID = '+ltrim(@ProductsID)
						Exec (@cmd)
					END**/
				/** The Default Option Setting has now moved into a seperate table **/

				/** Default Product Coverage Transfer **/				
				Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.NextYearDefaultProductCoverage 
				(EmployersID,ProductsID,ProcessOrder,DefaultOptionsID,DefaultCoverageLevelsID,
				DefaultCoverageAmount,EmployerKey,AuditLogonID)
				Select EmployersID,ProductsID,ProcessOrder,DefaultOptionsID,DefaultCoverageLevelsID,
				DefaultCoverageAmount,EmployerKey,'+ltrim(@AuditLogonID)+' 
				from '+ltrim(@CampDBName)+'.dbo.DefaultProductCoverage Where ProductsID = '+ltrim(@ProductsID)+' and
				EmployersID = '+ltrim(@EmployersID)+' and DefaultOptionsID = '+ltrim(@CYOptionsID)
				Exec (@cmd)
				Select @RowCount = @@RowCount, @Error = @@Error
				If @Error != 0 
					BEGIN
						Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5017
						GOTO ErrorHandler
					END
				If @RowCount > 0					
					Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,' '+ltrim(@RowCount)+' Default Coverages were  successfully transferred  for '+ltrim(@CYOptionName)+' Option to Annual Enrollment')
				/** 3/4/2003 END**/				
					
			/** ClassesOptions **/
				Set @cmd = ' Insert into '+ltrim(@CampDBName)+'.dbo.NextYearClassesOptions(eeClassID,EmployersID,ProductsID,OptionsID,EmployerKey,AuditLogonID)
					Select eeClassID,EmployersID,ProductsID,OptionsID,EmployerKey,'+ltrim(@AuditLogonID)+' from '+ltrim(@CampDBName)+'.dbo.ClassesOptions Where OptionsID = '+ltrim(@CYOptionsID)
				Exec (@cmd)
				Select @RowCount = @@RowCount, @Error = @@Error
				If @Error != 0 
					BEGIN
						Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5007
						GOTO ErrorHandler
					END
				If @RowCount > 0
					Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,' '+ltrim(@RowCount)+' Class Eligibilities  were  successfully transferred  for '+ltrim(@CYOptionName)+' Option to Annual Enrollment')
					
			/** ZipCode Options **/
				Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.NextYearEmpZipCodesOpts (EmployersID,EmployersZipCodes,OptionsID,HomeWorkFlag,EmployerKey,AuditLogonID)
				Select EmployersID,EmployersZipCodes,OptionsID,HomeWorkFlag,EmployerKey,'+ltrim(@AuditLogonID)+' from '+ltrim(@CampDBName)+'.dbo.EmployersZipCodesOptions 
				Where OptionsID = '+ltrim(@CYOptionsID)+' and EmployersZipCodes Not in (Select EmployersZipCodes from '+ltrim(@CampDBName)+'.dbo.NextYearEmpZipCodesOpts Where
				OptionsID = ' +ltrim(@CYOptionsID)+' )'
				Exec (@cmd)
				Select @RowCount = @@RowCount, @Error = @@Error
				If @Error != 0 
					BEGIN
						Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5009
						GOTO ErrorHandler
					END
				If @RowCount > 0					
					Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,' '+ltrim(@RowCount)+' ZipCode Eligibilities  were  successfully transferred  for '+ltrim(@CYOptionName)+' Option to Annual Enrollment')
					
			/** Negative Options**/			
				Set @cmd = ' Insert into '+ltrim(@CampDBName)+'.dbo.NextYearEmpNegOptions (EmployersID,ProductsID,OptionsID,NegativeOptionsID,EmployerKey,AuditLogonID)
					Select eno.EmployersID,eno.ProductsID,eno.OptionsID,eno.NegativeOptionsID,eno.EmployerKey,'+ltrim(@AuditLogonID)+' from '+ltrim(@CampDBName)+'.dbo.EmployersNegativesOptions eno INNER JOIN
					'+ltrim(@CampDBName)+'.dbo.NextYearOptions nyo ON nyo.OptionsID = eno.NegativeOptionsID Where eno.OptionsID =  '+ltrim(@CYOptionsID)+' and eno.EmployersID = '+ltrim(@EmployersID)
				Exec (@cmd)
				Select @RowCount = @@RowCount, @Error = @@Error
				If @Error != 0 
					BEGIN
						Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5010
						GOTO ErrorHandler
					END
				If @RowCount > 0	
					Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,' '+ltrim(@RowCount)+' NegativeOptions  were  successfully transferred  for '+ltrim(@CYOptionName)+' Option to Annual Enrollment')
					
--			Select 'No 3'
			/** State Options **/
				Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.NextYearEmpStateOpts(EmployersStatesOptionsID,EmployersID,eeStatesID,OptionsID,HomeWorkFlag,EmployerKey,AuditLogonID)
					Select EmployersStatesOptionsID,EmployersID,eeStatesID,OptionsID,HomeWorkFlag,EmployerKey,'+ltrim(@AuditLogonID)+' from '+ltrim(@CampDBName)+'.dbo.EmployersStateOptions Where OptionsID = '+ltrim(@CYOptionsID)+' and
					EmployersID = '+ltrim(@EmployersID)
				Exec (@cmd)
				Select @RowCount = @@RowCount, @Error = @@Error
				If @Error != 0 
					BEGIN
						Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5011
						GOTO ErrorHandler
					END
				If @RowCount > 0					
					Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,' '+ltrim(@RowCount)+' State Eligibilities  were  successfully transferred  for '+ltrim(@CYOptionName)+' Option to Annual Enrollment')
--				Select * from CNF_DataTransferLog
				--Select 'NY'
				
			/** DependencyProduct **/
				Set @cmd1 = N''+' Select @DependencyProductFlag = DependencyProductFlag from '+ltrim(@CampDBName)+'.dbo.Options Where OptionsID = '+ltrim(@CYOptionsID)+''
				Set @paramdef = N' @DependencyProductFlag tinyint Output '
				Exec sp_executesql @cmd1,@paramdef,@DependencyProductFlag Output
				
				If @DependencyProductFlag > 0
					BEGIN
						Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.NextYearDependencyProducts(DepProductsID,EmployersID,PrimaryProductID,DependencyProductID,PrimaryOptionsID,DependencyOptionsID,DependencyPercentage,EmployerKey,AuditLogonID)
						Select  dp.DepProductsID,dp.EmployersID,dp.PrimaryProductID,dp.DependencyProductID,dp.PrimaryOptionsID,dp.DependencyOptionsID,dp.DependencyPercentage,dp.EmployerKey,'+ltrim(@AuditLogonID)+' from '+ltrim(@CampDBName)+'.dbo.DependencyProducts dp
												INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearProducts nyp ON nyp.ProductsID = dp.PrimaryProductID '
						
						If @DependencyProductFlag  = 1
							Set @cmd = @cmd + ' INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearOptions nyo ON dp.PrimaryOptionsID =  nyo.OptionsID '
						Else If @DependencyProductFlag in (2,3)
							Set @cmd =  @cmd + ' INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearProducts nyp1 ON nyp1.ProductsID = dp.DependencyProductID '
						
						Set @cmd = @cmd + '	Where	dp.EmployersID = '+ltrim(@EmployersID)+' and PrimaryProductID = '+ltrim(@ProductsID)+' and  dp.DepProductsID NOT IN (Select DepProductsID from '+ltrim(@CampDBName)+'.dbo.NextYearDependencyProducts)  '

						Exec (@cmd)
						Select @RowCount = @@RowCount, @Error = @@Error
						If @Error != 0 
							BEGIN
		--						Select ' Here I am'
								Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5012
								GOTO ErrorHandler
							END
						If @RowCount > 0					
							Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,' '+ltrim(@RowCount)+' Dependencies  were  successfully transferred  for '+ltrim(@CYOptionName)+' Option to Annual Enrollment')
					END
					
			/** LocationOptions **/
				Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.NextYearEmpLocationOptions(EmployersLocationID,OptionsID,EmployersID,EmployerKey,AuditLogonID)
				Select EmployersLocationID,OptionsID,EmployersID,EmployerKey,'+ltrim(@AuditLogonID)+' from '+ltrim(@CampDBName)+'.dbo.EmployersLocationOptions Where OptionsID = '+ltrim(@CYOptionsID)
				Exec (@cmd)
				Select @RowCount = @@RowCount, @Error = @@Error
				If @Error != 0 
					BEGIN
						Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5013
						GOTO ErrorHandler
					END
				If @RowCount > 0					
					Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,' '+ltrim(@RowCount)+' Location Eligibilities  were  successfully transferred  for '+ltrim(@CYOptionName)+' Option to Annual Enrollment')
			
				Fetch Next from Csr_ForOptionsCopytoNextYear into @CYOptionsID,@CYOptionName
			END
		Close Csr_ForOptionsCopytoNextYear
		Deallocate Csr_ForOptionsCopytoNextYear
		
	-- Transfers all Product specific information to NextYear
	If @Result <= 0
		BEGIN
			-- Age Carrier Insert
			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.NextYearAgeEmpProductCarrier(AgeEmpProdID,ProductsID,EmployersID,CarriersID,AgeField1ID,AgeField2ID,AgeField3ID,LaterofFlag,BeforeFlag,EmployerKey,AuditLogonID,AgeCalculationFlag)
			Select AgeEmpProdID,aepc.ProductsID,aepc.EmployersID,aepc.CarriersID,AgeField1ID,AgeField2ID,AgeField3ID,LaterofFlag,BeforeFlag,aepc.EmployerKey,'+ltrim(@AuditLogonID)+',AgeCalculationFlag from '+ltrim(@CampDBName)+'.dbo.AgeEmpProductCarrier aepc
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearOptions nyo on aepc.ProductsID = nyo.ProductsID and aepc.CarriersID = nyo.CarriersID Where
			AgeEmpProdID not in (Select AgeEmpProdID from '+ltrim(@CampDBName)+'.dbo.NextYearAgeEmpProductCarrier Where EmployersID = '+LTRIM(@EmployersID)+')
			and aepc.ProductsID = '+ltrim(@ProductsID)+' and aepc.EmployersID = '+ltrim(@EmployersID)
			Exec (@cmd)
			Select @RowCount = @@RowCount, @Error = @@Error
			If @Error != 0 
				BEGIN
					Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5015
					GOTO ErrorHandler
				END
			If @RowCount > 0				
				Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,' '+ltrim(@RowCount)+' Carrier Age Rules  were  successfully transferred  for '+ltrim(@CYProductName)+' Product to Annual Enrollment')
			
		 -- Formula Insert
		 	Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.NextYearFormula (ProductsID,KeyCombinationID,EmployersID,EmployerKey,AuditLogonID)
		 		Select ProductsID,KeyCombinationID,EmployersID,EmployerKey,'+ltrim(@AuditLogonID)+' from '+ltrim(@CampDBName)+'.dbo.Formula Where ProductsID = '+ltrim(@ProductsID)
			Exec (@cmd)
			Select @RowCount = @@RowCount, @Error = @@Error
			If @Error != 0 
				BEGIN
					
					Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5014
					GOTO ErrorHandler
				END
			If @RowCount > 0				
				Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,' '+ltrim(@RowCount)+' Coverage Cost Formula   were  successfully transferred  for '+ltrim(@CYProductName)+' Product to Annual Enrollment')
			
			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage (EmployersID,eeASPPageID,eeAspSectionID,eeAspSectionName,eeFeaturesID,BenDepFlag,
			ProductsID,CurrentAEFlag,PersonsAdminFlag,Message,AuditLogonID) 
			Select  '+ltrim(@EmployersID)+',dml.NYMessageID,ecm.eeASPSectionID,ecm.eeAspSectionName,ecm.eeFeaturesID,ecm.BenDepFlag,'+ltrim(@ProductsID)+',
			1,ecm.PersonsAdminFlag,ecm.Message,'+ltrim(@AuditLogonID)+' from 
			'+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage ecm INNER JOIN CNF_DefaultMessageMap_Sys dml ON  ecm.eeASPPageID = dml.CYMessageID
			Where ecm.ProductsID = '+ltrim(@ProductsID)+' and ecm.EmployersID = '+ltrim(@EmployersID)			
			
			Exec (@cmd)
			Select @RowCount = @@RowCount, @Error = @@Error
			If @Error != 0 
				BEGIN
					Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5016
					GOTO ErrorHandler
				END
			If @RowCount > 0				
				Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,' '+ltrim(@RowCount)+' Custom Messages  were  successfully transferred  for '+ltrim(@CYProductName)+' Product to Annual Enrollment')
			
			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.NextYearEmployersWaitingRule(EmployerWaitingRuleID,eeEventID,ProductID,EmployersID,RangeClassIDFrom,RangeClassIDTo,EffectiveWaitingRuleID,TerminateFlag,TerminateWaitingRuleID,EmployerKey,AuditLogonID)
			Select EmployerWaitingRuleID,eeEventID,ProductID,EmployersID,RangeClassIDFrom,RangeClassIDTo,EffectiveWaitingRuleID,TerminateFlag,TerminateWaitingRuleID,EmployerKey,'+ltrim(@AuditLogonID)+' from '+ltrim(@CampDBName)+'.dbo.EmployersWaitingRule Where
			ProductID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)+' and EmployerWaitingRuleID NOT IN (Select EmployerWaitingRuleID from '+ltrim(@CampDBName)+'.dbo.NextYearEmployersWaitingRule) '
			Exec (@cmd)
			Select @RowCount = @@RowCount, @Error = @@Error
			If @Error != 0 
				BEGIN
					Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 1000
					GOTO ErrorHandler
				END
			If @RowCount > 0				
				Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,' '+ltrim(@RowCount)+' Waiting Rules  were  successfully transferred  for '+ltrim(@CYProductName)+' Product to Annual Enrollment')
				
			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.NextYearEventsProductsConfig(eeEventsID,ProductsID,EmployersID,ChangeAll,ToOptOut,FromOptOut,IncreaseOption,DecreaseOption,IncreaseCoverage,DecreaseCoverage,EmployerKey,AuditLogonID)
			Select eeEventsID,ProductsID,EmployersID,ChangeAll,ToOptOut,FromOptOut,IncreaseOption,DecreaseOption,IncreaseCoverage,DecreaseCoverage,EmployerKey,'+ltrim(@AuditLogonID)+' from '+ltrim(@CampDBName)+'.dbo.EventsProductsConfig Where
			ProductsID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)+' and ProductsID not in (Select Distinct ProductsID from '+ltrim(@CampDBName)+'.dbo.NextYearEventsProductsConfig) '
			Exec (@cmd)
			Select @RowCount = @@RowCount, @Error = @@Error
			If @Error != 0 
				BEGIN
					Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 1000
					GOTO ErrorHandler
				END
			If @RowCount > 0				
				Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,' '+ltrim(@RowCount)+' Event Products  were  successfully transferred  for '+ltrim(@CYProductName)+' Product to Annual Enrollment')
		END
		
		-- need to insert code to handle the costs related to specific option. validate eetablekeysid = 2,3,4
		If @OptionsID > 0
			BEGIN
				-- move the option waiting rules
				Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.NextYearEmployersOptionWaitingRule(EmployersOptionWaitingRuleID,OptionsID,EmployersID,EmployerWaitingRuleID,RangeClassIDFrom,RangeClassIDTo,EffectiveWaitingRuleID,EmployerKey,AuditLogonID)
				Select EmployersOptionWaitingRuleID,OptionsID,EmployersID,EmployerWaitingRuleID,RangeClassIDFrom,RangeClassIDTo,EffectiveWaitingRuleID,EmployerKey,'+ltrim(@AuditLogonID)+' from '+ltrim(@CampDBName)+'.dbo.EmployersOptionWaitingRule Where
				OptionsID = '+ltrim(@OptionsID)+' and EmployersID = '+ltrim(@EmployersID)+' and EmployersOptionWaitingRuleID NOT IN (Select EmployersOptionWaitingRuleID from '+ltrim(@CampDBName)+'.dbo.NextYearEmployersOptionWaitingRule) '
				Exec (@cmd)
				Select @RowCount = @@RowCount, @Error = @@Error
				If @Error != 0 
					BEGIN
						Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 1000
						GOTO ErrorHandler
					END
				If @RowCount > 0				
					Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,' '+ltrim(@RowCount)+' Option Waiting Rules  were  successfully transferred  for '+ltrim(@CYProductName)+' Product to Annual Enrollment')

				-- Checks whether OptionsID is part of the cost key
				Set @cmd1 = N''+' Select @Result  = count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearFormula nyf INNER JOIN '+ltrim(@CampDBName)+'.dbo.KeyCombination kc On nyf.KeyCombinationID = kc.KeyCombinationID Where
				nyf.ProductsID = '+ltrim(@ProductsID)+' and kc.eeTableKeysID = 2'
				Set @paramdef = N' @Result int Output '
				Exec sp_executesql @cmd1,@paramdef,@Result Output

				If @Result > 0
					Set @SQLClause = @SQLClause + ' and fvc.formulavaluesid in  (Select formulavaluesid from '+ltrim(@CampDBName)+'.dbo.FormulaValues fv Where ProductsID = '+ltrim(@ProductsID)+' and eeTableKeysID = 2 and KeyValue = '+ltrim(@OptionsID)+')'

				Set @Result = 0

				-- Checks  whether eeClassID is part of the cost key
				Set @cmd1 = N''+' Select @Result  = count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearFormula nyf INNER JOIN '+ltrim(@CampDBName)+'.dbo.KeyCombination kc On nyf.KeyCombinationID = kc.KeyCombinationID Where
				nyf.ProductsID = '+ltrim(@ProductsID)+' and kc.eeTableKeysID = 3'
				Set @paramdef = N' @Result int Output '
				Exec sp_executesql @cmd1,@paramdef,@Result Output

				If @Result > 0
					Set @SQLClause = @SQLClause + ' and fvc.formulavaluesid in (Select formulavaluesid from '+ltrim(@CampDBName)+'.dbo.FormulaValues fv Where ProductsID = '+ltrim(@ProductsID)+' and eeTableKeysID = 3 and KeyValue in 
					(Select eeClassID from '+ltrim(@CampDBName)+'.dbo.ClassesOptions where productsID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)+' and OptionsID = '+ltrim(@OptionsID)+'))'

				Set @Result = 0

				-- Checks whether eeCoverageLevelsID is part of the Cost Key
				Set @cmd1 = N''+' Select @Result  = count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearFormula nyf INNER JOIN '+ltrim(@CampDBName)+'.dbo.KeyCombination kc On nyf.KeyCombinationID = kc.KeyCombinationID Where
				nyf.ProductsID = '+ltrim(@ProductsID)+' and kc.eeTableKeysID = 4'
				Set @paramdef = N' @Result int Output '
				Exec sp_executesql @cmd1,@paramdef,@Result Output

				If @Result > 0
					Set @SQLClause = @SQLClause + ' and fvc.formulavaluesid in (Select formulavaluesid from '+ltrim(@CampDBName)+'.dbo.FormulaValues fv Where ProductsID = '+ltrim(@ProductsID)+' and eeTableKeysID = 4 and KeyValue in 
					(Select eeCoverageLevelsID from '+ltrim(@CampDBName)+'.dbo.OptionsCoverageLevels where EmployersID = '+ltrim(@EmployersID)+' and OptionsID = '+ltrim(@OptionsID)+'))'

			END
			
		Set @cmd = 'Declare Csr_CopyCostsfromCYtoNY Cursor For Select fvc.FormulaValuesID from '+ltrim(@CampDBName)+'.dbo.FormulaValuesCosts fvc INNER JOIN '+ltrim(@CampDBName)+'.dbo.FormulaValues fv ON fvc.FormulaValuesID = fv.FormulaValuesID and fv.EmployersID = fvc.EmployersID and fv.ProductsID = '+ltrim(@ProductsID)+' 
			Where fvc.FormulaValuesID NOT IN (Select FormulaValuesID from '+ltrim(@CampDBName)+'.dbo.NextYearFormulaValCosts Where EmployersID = '+ltrim(@EmployersID)+')'
		Set @cmd = @cmd + @SQLClause
--			print @cmd
--			print @SQLClause
		Exec (@cmd)
		Open Csr_CopyCostsFromCYtoNY
		Set @RowCount = @@Cursor_Rows
		Fetch Next from Csr_CopyCostsFromCYtoNY into @CYFormulaValuesID
			
		While @@Fetch_Status = 0
			BEGIN
				Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.NextYearFormulaValCosts(FormulaValuesID,Premium,EmployeeCost,COBRA,AnnualFactor,RatePer,EmployersID,EmployerKey,AuditLogonID,Credits)
				Select FormulaValuesID,Premium,EmployeeCost,COBRA,AnnualFactor,RatePer,EmployersID,EmployerKey,'+ltrim(@AuditLogonID)+',Credits  from '+ltrim(@CampDBName)+'.dbo.FormulaValuesCosts where FormulaValuesID = '+ltrim(@CYFormulaValuesID)
				Exec (@cmd)
				If @@Error != 0 
					BEGIN
						Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5014
						GOTO ErrorHandler
					END

				Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.NextYearFormulaValues(FormulaValuesID,ProductsID,KeyCombinationID,eeTableKeysID,KeyValue,EmployersID,EmployerKey,AuditLogonID)
				Select FormulaValuesID,ProductsID,KeyCombinationID,eeTableKeysID,KeyValue,EmployersID,EmployerKey,'+ltrim(@AuditLogonID)+' from '+ltrim(@CampDBName)+'.dbo.FormulaValues Where
				FormulaValuesID  = '+ltrim(@CYFormulaValuesID)
				--+' and FormulaValuesID NOT IN (Select FormulaValuesID from '+ltrim(@CampDBName)+'.dbo.NextYearFormulaValues)'

				Exec (@cmd)
				If @@Error != 0 
					BEGIN
						Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode) Select @JobID,CNFMessageNumber from CNF_CopyMessages_SYS Where CNFMessageNumber = 5014
						GOTO ErrorHandler
					END

				Fetch Next from Csr_CopyCostsFromCYtoNY into @CYFormulaValuesID
				END
		Close Csr_CopyCostsFromCYtoNY
		Deallocate Csr_CopyCostsFromCYtoNY
		If @RowCount > 0
			Insert into CNF_DataTransferLog (DataTransferJobID,ErrorCode,CustomErrorMessage) Values(@JobID,0,' '+ltrim(@RowCount)+' Costs  were  successfully transferred to Annual Enrollment')

		GOTO CommitandComplete
ErrorHandler:
	 if CURSOR_STATUS('global', 'Csr_ForOptionsCopytoNextYear') <> -3 
	      deallocate Csr_ForOptionsCopytoNextYear
	Set @cmd = ' Declare Csr_DataTransferMsg Cursor Static for Select DataTransferLogID,DataTransferJobID,ErrorCode,ErrorSequence,CustomErrorMessage from CNF_DataTransferLog Where DataTransferJobID ='+ ltrim(@JobID)
	Exec (@cmd)
    
    	If @@Error = 0
		BEGIN
    			Open Csr_DataTransferMsg
    			Fetch First from Csr_DataTransferMsg into @DataTransferLogID,@DataTransferJobID,@ErrorCode,@ErrorSequence,@CustomErrorMessage
			SET IDENTITY_INSERT CNF_DataTransferLog ON
			--Select 'I am Here '
	    		If @@TranCount > 0
				ROLLBACK TRANSACTION  @MyName
			
			While @@Fetch_Status = 0
				BEGIN
					--Select 'got Here '
					Insert into CNF_DataTransferLog (DataTransferLogID,DataTransferJobID,ErrorCode,ErrorSequence,CustomErrorMessage)Values (@DataTransferLogID,@DataTransferJobID,@ErrorCode,@ErrorSequence,@CustomErrorMessage)
					
					Fetch Next  from Csr_DataTransferMsg into @DataTransferLogID,@DataTransferJobID,@ErrorCode,@ErrorSequence,@CustomErrorMessage
				END
			Close Csr_DataTransferMsg
			Deallocate Csr_DataTransferMsg
			SET IDENTITY_INSERT CNF_DataTransferLog OFF
		END
	Else
		BEGIN
			If @@TranCount > 0
				ROLLBACK TRANSACTION  @MyName
		END
	Update CNF_DataTransfer Set TransferStatus = 1,	CompletionDate = getdate() Where DataTransferJobID = @JobID
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
If @@TranCount > 0
	COMMIT TRANSACTION  @MyName
	Set @ReturnCode = 0	
Update CNF_DataTransfer Set TransferStatus = 2,	CompletionDate = getdate() Where DataTransferJobID = @JobID
ReturnResult:
--Select @ReturnCode
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 
