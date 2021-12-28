SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
/****** Object:  Stored Procedure dbo.stp_I_Options    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_Options]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_Options]
GO
/****** Object:  Stored Procedure dbo.stp_I_Options    Script Date: 05/01/2002 3:06:56 PM ******/
CREATE Procedure dbo.stp_I_Options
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
	--	 @IsNewHireDefaultOption tinyint = 0, The NewHireDefaultOption is no longer available in the Products table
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
	@ReturnCode int Output,
	@NewID int Output
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  4/2/2002
	Created By		: Yogesh P
	Description		: This Procedure inserts data in the Options table

	Modification Date	: 6/18/2002
	Modified By		: Yogesh P
	Description		: This procedure has been updated for Campus 4.5 compliance.
	
	Modification Date	: 12/16/2002
	Modified By		: Yogesh P
	Description		: This procedure has been updated as the DependencyProduct changes are handled on a seperate page
	
	Modification Date	: 12/19/2002
	Modified By		: Yogesh P
	Description		: This procedure has been updated as the CostAgeReduceRuleID,AgeReduceRuleID,SegmentedCoverage is configured on a
	seperate page

	Modification Date	: 1/7/2003
	Modified By		: Yogesh P
	Description		: In case the Product that this option is being dfined for is Grandfathered then the Option also needs to be grandfathered

	Modification Date	: 1/8/2003
	Modified By		: Yogesh P
	Description		: Removed the logic related to the NewHireDefaultOption settings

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
DECLARE 	 @NewID int

--Set @OptionsID = 259
Set @ProductsID = 129
Set @EmployersID = 2
Set @OptionName = "Whole Life -- Opt Out"
Set @OptionDisplayOrder = 1
Set @OptionProcessOrder =1
Set @CarriersProductsID = 44
Set @CarriersOptionsID = 117
--Set @StudentAge = 0
--Set @NonStudentAge = 0
--Set @CarrierLink = "Carrier Link"
--Set @CarrierLinkDescription = "Carrier Desc"
Set @OptOutFlag = 1
--Set @PCP1Flag = 1
--Set @PCP2Flag = 0
--Set @PhysicianFindLink = "Link"
--Set @LockInMonths = 0
--Set @LockOutMonths = 0
--Set @SalaryMultiple = 0
--Set @FlatAmount = 0
--Set @EmployerKey = "Tested"
--Set @SegmentedCoverageAmountRuleID = 0
--Set @SegmentedCoverageAmountFlag = 0

--Set @CarriersID = 1
--Set @HomeZipEligibiltyType = 1
--Set @WorkZipEligibilityType = 0
--Set @LocationZipEligibilityType = 0
--Set @DependencyProductFlag = 0
--Set @EOI_Step_Limit = 0
--Set @MaximumStep = 0
--Set @DeductionCode = 0

--Set @CreditCostFlag = 0
--Set @SalaryFreezeFlag = 0
--Set @AgeReduceRuleID = 0
--Set @CostAgeReduceRuleID = 0
--Set @IsNewHireDefaultOption = 1
--Set @HasNegativeOption = 1
--Set @NegativeOptionsID = 259
--Set @PreviousNegativeOptionsID = 0
Set @AuditLogonID = 3333
Set @CNFServerInfoID = 3
Set @NYFlag = 0

End Test Variable Definition **/

Declare @CampDBName varchar(50), @cmd varchar(3000), @Str1 varchar(50), @cmd1 nvarchar(1000), @paramdef nvarchar(250), @TableName varchar(50)
Declare @ProductTypeCount int, @TotalCount int, @OptOutCount int, @RetVal int
Declare @NewOptionsID int, @ProcessFlag int, @ProductsTableName varchar(50)
Declare @DefRetVal int,@PreDependencyProductFlag tinyint,@OptionCount int,@DepRetVal int
Declare @TransactionName varchar(50)
Declare @ProductTypeID int, @IncrementVolume decimal(18,8)
Declare @DepFlag int
Declare @GrandFatherProductFlag tinyint
Declare @ProductTerminationDate smalldatetime


Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0
Set @ProcessFlag = 0
Set @DepRetVal = -1

Set @TransactionName = object_name(@@ProcID)

BEGIN
	SET NOCOUNT ON
	SET XACT_ABORT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
--			Select 'Got Here'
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
			Else
				BEGIN
					Set @ReturnCode = -1
					Set @NYFlag = 0
					GOTO ReturnResult
				END
				
			/** This Logic is also applicable to ProductType = 10. It validates that there are only two options defined for this ProductType and that one of them is an OptOut **/
			Set @cmd1 = N''+'Select @ProductTypeCount = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' Where ProductsID = '+ltrim(@ProductsID)+' 
			and EmployersID = '+ltrim(@EmployersID)+' and eeProductTypeID IN (9,10) '
			Set @paramdef = N' @ProductTypeCount int Output'
			Exec sp_executesql @cmd1, @paramdef, @ProductTypeCount Output

			If @ProductTypeCount > 0
				BEGIN

					Set @cmd1 = N''+'Select  @TotalCount = count(*) , @OptOutCount = (Select count(*)   from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' o INNER JOIN
					 '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' P ON o.ProductsID = p.ProductsID and o.EmployersID = p.EmployersID 
					and P.EmployersID = '+ltrim(@EmployersID)+' and p.eeProductTypeID IN (9,10)  and p.ProductsID = '+ltrim(@ProductsID)+'
					and OptOutFlag = 1)  from  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' o1
					INNER JOIN  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+'  p1 ON o1.ProductsID = p1.ProductsID and o1.EmployersID = p1.EmployersID 
					and p1.EmployersID = '+ltrim(@EmployersID)+'  and p1.eeProductTypeID IN (9,10)  and p1.ProductsID = '+ltrim(@ProductsID)
					Set @paramdef = N' @TotalCount int Output, @OptOutCount int Output '
					Exec sp_executesql @cmd1,@paramdef, @TotalCount Output, @OptOutCount Output
					
					If @TotalCount  = 1
						If (@OptOutCount = 1 and @OptOutFlag = 1) OR (@OptOutCount = 0 and @OptOutFlag = 0)
							GOTO ReturnOptionResult
					Else if @TotalCount  = 2
							GOTO ReturnOptionResult
				END
			
			/* Incremental Volume should be same for all options of ProductType 5 & 6 */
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
					
				
			/** 	In case the Product Dependency has been defined to either Volume or Coverage it should be propogated to this Option also**/
			Set @cmd1 = N''+' Select Distinct @DepFlag  =  DependencyProductFlag  from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where
				ProductsID = '+ltrim(@ProductsID)+' and DependencyProductFlag  in(2,3) '
			Set @paramdef = N' @DepFlag int Output'
			Exec sp_executesql @cmd1,@paramdef,@DepFlag Output
			
			If @DepFlag in (2,3) and @OptOutFlag = 0
				Set @DependencyProductFlag = @DepFlag
			Else
				Set @DependencyProductFlag = 0
			
			/* New Options ID */			
			Set @cmd1 = N''+' Select @NewOptionsID = max(MaxID) from (select isnull(max(OptionsID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.Options 
			union select isnull(max(OptionsID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.NextYearOptions) As MaxIDs'
			Set @paramdef = N' @NewOptionsID int Output '
			Exec sp_executesql @cmd1,@paramdef,@NewOptionsID Output
					
			If @NewOptionsID is NULL
				Set @NewOptionsID = 1

			/* Start Transaction */
			BEGIN TRANSACTION @TransactionName

			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
			(OptionsID,ProductsID,EmployersID,OptionName,OptionDisplayOrder,OptionProcessOrder,CarriersID,HomeZipEligibiltyType,
			WorkZipEligibilityType,LocationZipEligibilityType,
			LockInMonths,LockOutMonths,SalaryMultiple,FlatAmount,EOI_Step_Limit,MaximumStep,OptOutFlag,PCP1Flag,
			PCP2Flag,CarrierLink,CarrierLinkDescription,PhysicianFindLink,EmployerKey,SalaryFreezeFlag,
			CreditCostFlag,StudentAge,NonStudentAge,AuditLogonID,GrandFatherOptionFlag,PolicyNumber,GroupNumber,
			GeneralPurposeFlag,GeneralPurposeDate,GeneralPurposeID,GeneralPurposeString,OptionStartAppFlag,OptionStartDate,
			OptionTerminationAppFlag,OptionTerminationDate,SalaryEligibilityFlag,SalaryMinCheckFlag,SalaryEligibilityMinAmount,SalaryEligibilityMinProcessFlag,
			SalaryMaxCheckFlag,SalaryEligibilityMaxAmount,SalaryEligibilityMaxProcessFlag,DependencyProductFlag, HIPAAPlanName,PolicyNumber2, HighDeductibleFlag) 
			Values (' + ltrim(@NewOptionsID) + ',' + ltrim(@ProductsID) + ',' + ltrim(@EmployersID) + ',"' + ltrim(@OptionName) + '",' + ltrim(@OptionDisplayOrder) + ',
			' + ltrim(@OptionProcessOrder) + ',' + ltrim(@CarriersID) + ',' + isnull(ltrim(str(@HomeZipEligibiltyType)),0) + ',
			' + isnull(ltrim(str(@WorkZipEligibilityType)),0) + ',' + isnull(ltrim(str(@LocationZipEligibilityType)),0) + ',
			' + isnull(ltrim(str(@LockInMonths)),0) + ',' + isnull(ltrim(str(@LockOutMonths)),0) + ',' + isnull(ltrim(@SalaryMultiple),0) + ',
			' + isnull(ltrim(@FlatAmount),0) + ',' + isnull(ltrim(@EOI_Step_Limit),0) + ',' + isnull(ltrim(@MaximumStep),0) + ',
			' + isnull(ltrim(str(@OptOutFlag)),0) + ',' + isnull(ltrim(str(@PCP1Flag)),0) + ',' + isnull(ltrim(str(@PCP2Flag)),0) + ',
			' + isnull('"' + ltrim(@CarrierLink) + '"',@Str1) + ',' + isnull('"' + ltrim(@CarrierLinkDescription) + '"',@Str1) + ',' + isnull('"' + ltrim(@PhysicianFindLink) + '"',@Str1) + ',
			' + isnull('"' + ltrim(@EmployerKey) + '"',@Str1) + ',' + isnull(ltrim(str(@SalaryFreezeFlag)),0) + ',' + isnull(ltrim(str(@CreditCostFlag)),0) + ',' + isnull(ltrim(str(@StudentAge)),0) + ',' + isnull(ltrim(str(@NonStudentAge)),0) + ',' + ltrim(@AuditLogonID) + ',
			' + isnull(ltrim(str(@GrandFatherOptionFlag)),0) + ',' + isnull('"' + ltrim(@PolicyNumber) + '"',@Str1) + ',' + isnull('"' + ltrim(@GroupNumber) + '"',@Str1) + ',
			' + isnull(ltrim(str(@GeneralPurposeFlag)),0) + ',' + isnull('"' + ltrim(@GeneralPurposeDate) + '"',@Str1) + ',' + isnull(ltrim(str(@GeneralPurposeID)),0) + ',
			' + isnull('"' + ltrim(@GeneralPurposeString) + '"',@Str1) + ',' + isnull(ltrim(str(@OptionStartAppFlag)),0) + ',' + isnull('"' + ltrim(@OptionStartDate) + '"',@Str1) + ',
			' + isnull(ltrim(str(@OptionTerminationAppFlag)),0) + ',' + isnull('"' + ltrim(@OptionTerminationDate) + '"',@Str1) + ',' + isnull(ltrim(str(@SalaryEligibilityFlag)),0) + ',
			' + isnull(ltrim(str(@SalaryMinCheckFlag)),0) + ',' + isnull(ltrim(@SalaryEligibilityMinAmount),0) + ',' + isnull(ltrim(str(@SalaryEligibilityMinProcessFlag)),0) + ',
			' + isnull(ltrim(str(@SalaryMaxCheckFlag)),0)+',' + isnull(ltrim(@SalaryEligibilityMaxAmount),0) + ',' + isnull(ltrim(str(@SalaryEligibilityMaxProcessFlag)),0) + ',
			' + isnull(ltrim(str(@DependencyProductFlag)), 0) + ', ' + isnull('"' + ltrim(@HIPAAPlanName) + '"', @Str1) + ', ' + isnull('"' + ltrim(@PolicyNumber2) + '"', @Str1) + ','+isnull(ltrim(str(@HighDeductibleFlag)),0)+')'
			
			/** These fields are now configured on a seperate page
			SegmentedCoverageAmountRuleID,
			SegmentedCoverageAmountFlag,
			AgeReduceRuleID,CostAgeReduceRuleID,
			DependencyProductFlag,'+isnull(ltrim(str(@DependencyProductFlag)),0)+',
			'+isnull(ltrim(str(@AgeReduceRuleID)),0)+',
						'+isnull(ltrim(str(@CostAgeReduceRuleID)),0)+','+isnull(ltrim(str(@SegmentedCoverageAmountRuleID)),0)+',		
			'+isnull(ltrim(str(@SegmentedCoverageAmountFlag)),0)+', **/
			
--					print @cmd
			Exec (@cmd)
			If @@Error != 0  OR @@RowCount <= 0 
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction
			
			/** Handled at different Location**/
			--Exec stp_V_DependencyProducts @ProductsID,@EmployersID,@NewOptionsID,@DependencyProductFlag,NULL,@NYFlag,@CNFServerInfoID,@DepRetVal Output							
						
		/**New Hire Default Option settings not available on Options**/
		/**	Exec stp_U_NewHireDefaultOption @NewOptionsID,@ProductsID,@IsNewHireDefaultOption,@OptOutFlag,@AuditLogonID,
																	@NYFlag,@CNFServerInfoID,@DefRetVal Output**/

			If @HasNegativeOption = 1 and @NegativeOptionsID is NOT NULL
				BEGIN
					Exec stp_I_EmployersNegativeOptions @EmployersID,@ProductsID,@NewOptionsID,@NegativeOptionsID,
											@EmployerKey,@AuditLogonID,@CNFServerInfoID,@NYFlag,@RetVal Output
					If @RetVal !=  0 
						GOTO RollbackTransaction
				END

			Goto CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			Set @NewID = 0
			GOTO ReturnResult
		END			

ReturnOptionResult:
	Set @ReturnCode = 3
	Set @NewID = -1
	GOTO ReturnResult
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
	Set @NewID = @NewOptionsID
ReturnResult:
Set XACT_ABORT OFF
--	Select @ReturnCode
--	Select @NewID
END	
GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
