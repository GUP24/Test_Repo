SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
/****** Object:  Stored Procedure dbo.stp_U_Options    Script Date: 6/5/2002 2:49:26 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_Options]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_Options]
GO
CREATE Procedure dbo.stp_U_Options
	@OptionsID int = Null,
	@ProductsID int,
	@EmployersID int,
	@OptionName varchar(255),
	@OptionDisplayOrder int,
	@OptionProcessOrder int,
	@PolicyNumber varchar(30) = Null, 
	@GroupNumber varchar(30) = Null,
	@CarriersID int = Null,
	@HomeZipEligibiltyType tinyint = 0,
	@WorkZipEligibilityType tinyint = 0,
	@LocationZipEligibilityType tinyint = 0,
	@DependencyProductFlag tinyint = 0,
	@LockInMonths int  = 0,
	@LockOutMonths int = 0,
	@SalaryMultiple decimal(18,8) = 0,
	@FlatAmount decimal(18,8) = 0,
	@EOI_Step_Limit decimal(18,8) = 0,
	@MaximumStep decimal(18,8) = 0,
	@OptOutFlag tinyint = 0,
	@PCP1Flag tinyint = 0,
	@PCP2Flag tinyint = 0,
	@GrandFatherOptionFlag int  = 0,
	@CarrierLink varchar(100) = Null,
	@CarrierLinkDescription varchar(100) = Null,
	@PhysicianFindLink varchar(100) = Null,
	@EmployerKey varchar(30) = Null,
	@SalaryFreezeFlag tinyint = 0,
	@CreditCostFlag tinyint = 0,
	@AgeReduceRuleID int = Null,
	@CostAgeReduceRuleID int = Null,
	@SegmentedCoverageAmountRuleID int = Null,
	@SegmentedCoverageAmountFlag tinyint = 0,
	--@IsNewHireDefaultOption tinyint = 0, Not in Use
	@NegativeOptionsID int  = Null,
	@AuditLogonID int,
	@StudentAge int = 0,
	@NonStudentAge int = 0,
	@HasNegativeOption tinyint = 0,
	@PreviousNegativeOptionsID int = NULL,
	@CNFServerInfoID int,
	@NYFlag tinyint = 0,
	@GeneralPurposeFlag tinyint = 0,
	@GeneralPurposeDate smalldatetime  = Null,
	@GeneralPurposeID int = 0,
	@GeneralPurposeString  varchar(50) = Null,
	@OptionStartAppFlag tinyint = 0,
	@OptionStartDate smalldatetime = NULL,
	@OptionTerminationAppFlag tinyint = 0,
	@OptionTerminationDate smalldatetime = NULL,
	@SalaryEligibilityFlag tinyint = 0,
	@SalaryMinCheckFlag tinyint = 0,
	@SalaryEligibilityMinAmount decimal(18,8)  = 0,
	@SalaryEligibilityMinProcessFlag tinyint = 0,
	@SalaryMaxCheckFlag tinyint = 0,
	@SalaryEligibilityMaxAmount decimal(18,8) = 0,
	@SalaryEligibilityMaxProcessFlag tinyint = 0,
	@HIPAAPlanName varchar(255) = NULL,
	@PolicyNumber2 varchar(30) = Null,
	@HighDeductibleFlag tinyint = 0,
	@ReturnCode int Output
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  4/2/2002
	Created By		: Yogesh P
	Description		:  This Procedure updates the existing option

	Modification Date	: 12/16/2002 
	Modified By		: Yogesh P
	Description		: The dependency product logic has been moved to seperate logic
	
	Modification Date	: 12/19/2002 
	Modified By		: Yogesh P
	Description		: The AgeRule,CostAgeRule and SegRule  logic has been moved to seperate logic

	Modification Date	: 1/7/2003 
	Modified By		: Yogesh P
	Description		: In case the Product is Grandfathered then the Option also should be Grandfathered

	Modification Date	: 1/8/2003 
	Modified By		: Yogesh P
	Description		:  Removed the NewHireDefaultOption logic from the Options as this field is no longer available in Products table

	Modification Date	: 3/3/2003
	Modified By		: Yogesh P
	Description		: The CreditCostFlag value for ProductType 11 is stored in the GeneralPurposeID of the Products table

	Modification Date	: 5/19/2005
	Modified By		: Steven
	Description		: Added the Hipaa Plan Name column

	Modification Date	: 8/11/2005
	Modified By		: Yogesh P
	Description		: Added the PolicyNumber2 field as a part of release 6.6

	Modification Date	: 3/10/2009
	Modified By		: Subhash
	Description		: Added the HighDeductibleFlag field as a part of release 9.05
	
**/

/** Test Variable Definition

DECLARE	 @OptionsID int 
DECLARE	 @ProductsID int
DECLARE	 @EmployersID int
DECLARE	 @OptionName varchar(255)
DECLARE	 @OptionDisplayOrder int
DECLARE	 @OptionProcessOrder int
DECLARE	 @CarriersProductsID int
DECLARE	 @CarriersOptionsID int
DECLARE	 @CarriersID int 
DECLARE	 @HomeZipEligibiltyType tinyint
DECLARE	 @WorkZipEligibilityType tinyint 
DECLARE	 @LocationZipEligibilityType tinyint
DECLARE	 @DependencyProductFlag tinyint 
DECLARE	 @LockInMonths int 
DECLARE	 @LockOutMonths int 
DECLARE	 @SalaryMultiple decimal(18,8) 
DECLARE	 @FlatAmount decimal(18,8) 
DECLARE	 @EOI_Step_Limit decimal(18,8) 
DECLARE	 @MaximumStep decimal(18,8) 
DECLARE	 @OptOutFlag tinyint 
DECLARE	 @PCP1Flag tinyint 
DECLARE	 @PCP2Flag tinyint 
DECLARE	 @DeductionCode int 
DECLARE	 @CarrierLink varchar(100)
DECLARE	 @CarrierLinkDescription varchar(100) 
DECLARE	 @PhysicianFindLink varchar(100) 
DECLARE	 @EmployerKey varchar(30) 
DECLARE	 @SalaryFreezeFlag tinyint 
DECLARE	 @CreditCostFlag tinyint 
DECLARE	 @AgeReduceRuleID int 
DECLARE	 @CostAgeReduceRuleID int 
DECLARE	 @SegmentedCoverageAmountRuleID int
DECLARE	 @SegmentedCoverageAmountFlag	tinyint 
DECLARE	 @IsNewHireDefaultOption tinyint
DECLARE	 @NegativeOptionsID int 
DECLARE	 @AuditLogonID int
DECLARE	 @StudentAge int
DECLARE	 @NonStudentAge int 
DECLARE	 @HasNegativeOption tinyint 
DECLARE	 @PreviousNegativeOptionsID int 
DECLARE 	 @CNFServerInfoID int
DECLARE	 @NYFlag tinyint
DECLARE	 @ReturnCode int 


Set @OptionsID = 261
Set @ProductsID = 129
Set @EmployersID = 2
Set @OptionName = "Whole Life Option"
Set @OptionDisplayOrder = 2
Set @OptionProcessOrder =2
Set @CarriersProductsID = 44
Set @CarriersOptionsID = 117
--Set @CarriersID = 1
Set @HomeZipEligibiltyType = 0
Set @WorkZipEligibilityType = 0
Set @LocationZipEligibilityType = 0
Set @DependencyProductFlag = 0
Set @LockinMonths = 0
Set @LockOutMonths = 0
Set @SalaryMultiple = 2
--Set @FlatAmount = 0
--Set @EOI_Step_Limit = 0
--Set @MaximumStep = 0
Set @OptOutFlag = 1
Set @PCP1Flag = 0
--Set @PCP2Flag = 0
--Set @DeductionCode = 0
Set @EmployerKey = "Test"
Set @CreditCostFlag = 0
--Set @SalaryFreezeFlag = 0
--Set @AgeReduceRuleID = 0
--Set @CostAgeReduceRuleID = 0
--Set @SegmentedCoverageAmountRuleID = 19
--Set @SegmentedCoverageAmountFlag = 1
--Set @IsNewHireDefaultOption = 1
Set @HasNegativeOption = 0
--Set @NegativeOptionsID = 
--Set @PreviousNegativeOptionsID = 268
Set @AuditLogonID = 3333
--Set @StudentAge = 0
--Set @NonStudentAge = 0
Set @CNFServerInfoID = 3
Set @NYFlag = 0
--Set @CarrierLink = "Link"
--Set @CarrierLinkDescription = "Test Link"
--Set @PhysicianFindLink = "Linked"
End Test Variable Definition **/

Declare @CampDBName varchar(50),@cmd varchar(2000), @Str1 varchar(50), @cmd1 nvarchar(2000), @paramdef nvarchar(250)
Declare @ProductTypeCount int, @TotalCount int, @OptOutCount int, @NegRetVal int
Declare @ProductsTableName varchar(50), @TableName varchar(50)
Declare @DefaultOptionCount int,@DefRetVal int,@PreCarriersID int,@CarrRetVal int
Declare @PreDependencyProductFlag tinyint,@DepRetVal int
Declare @TransactionName varchar(50)
Declare @PTypeOptionsID int,@OptOutOptionsID int,@RegOptionsID int
Declare @IncrementVolume decimal(18,8)
Declare @ProductTypeID int
Declare @GrandFatherProductFlag tinyint
Declare @ProductTerminationDate smalldatetime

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
					Set @TableName = 'Options'
					Set @ProductsTableName = 'Products'
				END
			Else If @NYFlag = 1
				BEGIN
					Set @TableName = 'NextYearOptions'
					Set @ProductsTableName = 'NextYearProducts'
				END

			Set @cmd1 = N''+'Select @ProductTypeCount = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' Where ProductsID = '+ltrim(@ProductsID)+' 
					and EmployersID = '+ltrim(@EmployersID)+' and eeProductTypeID IN (9,10) '
			Set @paramdef = N' @ProductTypeCount int Output'
			Exec sp_executesql @cmd1, @paramdef, @ProductTypeCount Output

			If @ProductTypeCount > 0
				BEGIN
					Set @cmd1 =  N''+'Select  @TotalCount = count(*) , @OptOutCount = (Select count(*)   from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' o INNER JOIN
					 '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' P ON o.ProductsID = p.ProductsID and o.EmployersID = p.EmployersID 
					and P.EmployersID = '+ltrim(@EmployersID)+' and p.eeProductTypeID IN (9,10) and p.ProductsID = '+ltrim(@ProductsID)+'
					and OptOutFlag = 1),@OptOutOptionsID = (Select OptionsID   from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' o INNER JOIN
					 '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' P ON o.ProductsID = p.ProductsID and o.EmployersID = p.EmployersID 
					and P.EmployersID = '+ltrim(@EmployersID)+' and p.eeProductTypeID IN (9,10) and p.ProductsID = '+ltrim(@ProductsID)+' and OptOutFlag = 1),
					@RegOptionsID = (Select OptionsID   from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' o INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' P 
					ON o.ProductsID = p.ProductsID and o.EmployersID = p.EmployersID  and P.EmployersID = '+ltrim(@EmployersID)+' and p.eeProductTypeID IN (9,10) and
					p.ProductsID = '+ltrim(@ProductsID)+' and OptOutFlag != 1)	from  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' o1 INNER JOIN  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' p1
					ON o1.ProductsID = p1.ProductsID and o1.EmployersID = p1.EmployersID and p1.EmployersID = '+ltrim(@EmployersID)+'
					and p1.eeProductTypeID IN (9,10) and p1.ProductsID = '+ltrim(@ProductsID)
					--PRINT @cmd
					Set @paramdef = N' @TotalCount int Output, @OptOutCount int Output,@OptOutOptionsID int Output,@RegOptionsID int Output '
					Exec sp_executesql @cmd1,@paramdef, @TotalCount Output, @OptOutCount Output,@PTypeOptionsID Output,@RegOptionsID Output
		
					If @TotalCount = 2	
						BEGIN
								If @OptOutFlag = 1 and @OptOutCount  = 1 and @OptOutOptionsID != @OptionsID
									BEGIN
										Set @ReturnCode = 3
										GOTO ReturnResult
									END
								Else If @OptOutFlag  = 0 and @RegOptionsID != @OptionsID
										BEGIN
											Set @ReturnCode = 3
											GOTO ReturnResult
										END
						END
				END
			
			/** For Product Type 5 & 6 , the Increment Volume has to be same for all options not including Opt Out.**/
			Set @cmd1 = N''+' Select @ProductTypeID = eeProductTypeID ,@IncrementVolume = convert(decimal(18,8),GeneralPurposeString),@GrandFatherProductFlag  = GrandFatherProductFlag,
			@ProductTerminationDate = ProductTerminationDate from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+'
			Where ProductsID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)
			Set @paramdef = N' @ProductTypeID int Output, @IncrementVolume decimal(18,8) Output,@GrandFatherProductFlag tinyint Output,@ProductTerminationDate smalldatetime Output '
			Exec sp_executesql @cmd1,@paramdef,@ProductTypeID Output, @IncrementVolume Output,@GrandFatherProductFlag Output,@ProductTerminationDate Output
			
			-- OptOutFlag = 0 condition was removed on 2/4/2003 for product type 5,6 -- SD
			If @ProductTypeID in (5,6) --and @OptOutFlag = 0
				Set @SalaryMultiple = @IncrementVolume

			/** 3/3/2003 START**/
			If @ProductTypeID = 11  and @OptOutFlag = 0 
				Set @CreditCostFlag = @IncrementVolume
			/** 3/3/2003 END **/	

			/** Settings for GrandFatherProductFlag changes **/
			If @GrandFatherProductFlag = 1 and @GrandFatherOptionFlag = 0 and @OptOutFlag = 0
				Set @GrandFatherOptionFlag = 1
			
			If @GrandFatherProductFlag = 1 and (@OptionTerminationDate is NULL OR @OptionTerminationDate = "") and @OptOutFlag = 0
				BEGIN
					Set @OptionTerminationDate = @ProductTerminationDate
					Set @OptionTerminationAppFlag = 1
				END

			BEGIN TRANSACTION	@TransactionName

--							Select 'Loop Entry '
--							Select @TableName
			Set @cmd1 = N''+' Select @PreCarriersID = CarriersID,@PreDependencyProductFlag = DependencyProductFlag from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where OptionsID = '+ltrim(@OptionsID)
			Set @paramdef = N' @PreCarriersID int Output,@PreDependencyProductFlag tinyint Output '
			Exec sp_executesql @cmd1,@paramdef,@PreCarriersID Output,@PreDependencyProductFlag Output
					
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'  Set  OptionName = "'+ltrim(@OptionName)+'",
			OptionDisplayOrder = '+ltrim(@OptionDisplayOrder)+',OptionProcessOrder = '+ltrim(@OptionProcessOrder)+',CarriersID = '+ltrim(@CarriersID)+',
			HomeZipEligibiltyType = '+isnull(ltrim(str(@HomeZipEligibiltyType)),0)+',WorkZipEligibilityType = '+isnull(ltrim(str(@WorkZipEligibilityType)),0)+',
			LocationZipEligibilityType = '+isnull(ltrim(str(@LocationZipEligibilityType)),0)+',
			LockInMonths = '+isnull(ltrim(str(@LockInMonths)),0)+',LockOutMonths = '+isnull(ltrim(str(@LockOutMonths)),0)+',SalaryMultiple = '+isnull(ltrim(@SalaryMultiple),0)+',
			FlatAmount = '+isnull(ltrim(@FlatAmount),0)+',EOI_Step_Limit = '+isnull(ltrim(@EOI_Step_Limit),0)+',MaximumStep = '+isnull(ltrim(@MaximumStep),0)+',
			OptOutFlag = '+isnull(ltrim(str(@OptOutFlag)),0)+',PCP1Flag = '+isnull(ltrim(str(@PCP1Flag)),0)+',PCP2Flag = '+isnull(ltrim(str(@PCP2Flag)),0)+',
			CarrierLink = '+isnull('"'+ltrim(@CarrierLink)+'"',@Str1)+',CarrierLinkDescription = '+isnull('"'+ltrim(@CarrierLinkDescription)+'"',@Str1)+',
			PhysicianFindLink = '+isnull('"'+ltrim(@PhysicianFindLink)+'"',@Str1)+',EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
			SalaryFreezeFlag = '+isnull(ltrim(str(@SalaryFreezeFlag)),0)+',CreditCostFlag = '+isnull(ltrim(str(@CreditCostFlag)),0)+',StudentAge = '+isnull(ltrim(str(@StudentAge)),0)+',
			NonStudentAge = '+isnull(ltrim(str(@NonStudentAge)),0)+',AuditLogonID = '+ltrim(@AuditLogonID)+',GrandFatherOptionFlag = '+isnull(ltrim(str(@GrandFatherOptionFlag)),0)+',
			PolicyNumber = '+isnull('"'+ltrim(@PolicyNumber)+'"',@Str1)+',GroupNumber = '+isnull('"'+ltrim(@GroupNumber)+'"',@Str1)+',GeneralPurposeFlag= '+isnull(ltrim(str(@GeneralPurposeFlag)),0)+',
			GeneralPurposeDate = '+isnull('"'+ltrim(@GeneralPurposeDate)+'"',@Str1)+',GeneralPurposeID = '+isnull(ltrim(str(@GeneralPurposeID)),0)+',
			GeneralPurposeString = '+isnull('"'+ltrim(@GeneralPurposeString)+'"',@Str1)+',OptionStartAppFlag = '+isnull(ltrim(str(@OptionStartAppFlag)),0)+',OptionStartDate = '+isnull('"'+ltrim(@OptionStartDate)+'"',@Str1)+',
			OptionTerminationAppFlag = '+isnull(ltrim(str(@OptionTerminationAppFlag)),0)+',OptionTerminationDate = '+isnull('"'+ltrim(@OptionTerminationDate)+'"',@Str1)+',
			SalaryEligibilityFlag = '+isnull(ltrim(str(@SalaryEligibilityFlag)),0)+',SalaryMinCheckFlag = '+isnull(ltrim(str(@SalaryMinCheckFlag)),0)+',SalaryEligibilityMaxProcessFlag = '+isnull(ltrim(str(@SalaryEligibilityMaxProcessFlag)),0)+',
			SalaryEligibilityMinAmount = '+isnull(ltrim(@SalaryEligibilityMinAmount),0)+',SalaryEligibilityMinProcessFlag = '+isnull(ltrim(str(@SalaryEligibilityMinProcessFlag)),0)+',
			SalaryMaxCheckFlag = ' + isnull(ltrim(str(@SalaryMaxCheckFlag)), 0) + ', SalaryEligibilityMaxAmount = ' + isnull(ltrim(@SalaryEligibilityMaxAmount), 0) + ',
			HIPAAPlanName = ' + isnull('"' + ltrim(@HIPAAPlanName)+'"', @Str1) + ',
			PolicyNumber2 = ' + isnull('"' + ltrim(@PolicyNumber2)+'"', @Str1) + ', HighDeductibleFlag = ' + isnull(ltrim(str(@HighDeductibleFlag)),0) +' 
			Where	OptionsID = ' + ltrim(@OptionsID) + ' and EmployersID = ' + ltrim(@EmployersID)
								
--					print @cmd
			Exec (@cmd)
			If @@Error != 0 OR @@RowCount <= 0
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction
			--		Select 'Got Here'

			/** These fields are not configured here.
			DependencyProductFlag = '+isnull(ltrim(str(@DependencyProductFlag)),0)+',
			AgeReduceRuleID = '+isnull(ltrim(str(@AgeReduceRuleID)),0)+',
						CostAgeReduceRuleID = '+isnull(ltrim(str(@CostAgeReduceRuleID)),0)+',SegmentedCoverageAmountRuleID = '+isnull(ltrim(str(@SegmentedCoverageAmountRuleID)),0)+',	
			SegmentedCoverageAmountFlag = '+isnull(ltrim(str(@SegmentedCoverageAmountFlag)),0)+',**/
			/* Carrier is being changed and there could be some data in the Carrier Age table. This procedure evaluates the
			 condition and may proceed with the delete -- 9/27/2002  */
			If @CarriersID != @PreCarriersID
				Exec stp_M_Carriers @PreCarriersID,@ProductsID,@NYFlag,@CNFServerInfoID, @CarrRetVal Output
			
			/**Handled seperately **/
			--If @PreDependencyProductFlag != @DependencyProductFlag
			--	Exec stp_V_DependencyProducts @ProductsID,@EmployersID,@OptionsID,@DependencyProductFlag,@PreDependencyProductFlag,@NYFlag,@CNFServerInfoID,@DepRetVal Output
			
			/** New Hire Default Configuration no longer in use **/
			/**Exec stp_U_NewHireDefaultOption @OptionsID,@ProductsID,@IsNewHireDefaultOption,@OptOutFlag,@AuditLogonID,
																@NYFlag,@CNFServerInfoID,@DefRetVal Output**/

			If @HasNegativeOption = 1 and @NegativeOptionsID is NOT NULL and @PreviousNegativeOptionsID is  NULL
				BEGIN
					Exec stp_I_EmployersNegativeOptions @EmployersID,@ProductsID,@OptionsID,@NegativeOptionsID,
											@EmployerKey,@AuditLogonID,@CNFServerInfoID,@NYFlag,@NegRetVal Output
					If @NegRetVal !=  0 
						GOTO RollbackTransaction
				END
			Else 	If @HasNegativeOption = 1 and @NegativeOptionsID is NOT NULL and @PreviousNegativeOptionsID is NOT NULL
				BEGIN
					Exec stp_U_EmployersNegativeOptions @EmployersID,@ProductsID,@OptionsID,@NegativeOptionsID,
											@EmployerKey,@AuditLogonID,@CNFServerInfoID,@NYFlag,@NegRetVal Output
					If @NegRetVal !=  0 
						GOTO RollbackTransaction
				END
			Else If @HasNegativeOption = 0 and @NegativeOptionsID is NULL and  @PreviousNegativeOptionsID is NOT NULL
				BEGIN
					Exec stp_D_EmployersNegativeOptions @EmployersID,@ProductsID,@OptionsID,@NegativeOptionsID,
											@CNFServerInfoID,@NYFlag,@NegRetVal Output
					If @NegRetVal !=  0 
						GOTO RollbackTransaction
				END

				GOTO CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END

RollBackTransaction:
	If @@Trancount > 0
		ROLLBACK TRANSACTION @TransactionName
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
	If @@Trancount > 0
		COMMIT TRANSACTION @TransactionName
	Set @ReturnCode = 0
	GOTO ReturnResult
ReturnResult:
--	Select @ReturnCode
END	
GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
