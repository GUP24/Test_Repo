SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/********************************************************************

Name: cfg_Copy_Products

Date created: 06/12/2002

Function Description: Copy Employer Wait rules from one 
                        company to another
                           
Parameters: 

            SourceSvrID  int         Source Server ID in stp_S_CampusDatabaseName
            DestSvrID    int         Destination Server ID in stp_S_CampusDatabaseName
            SourceID     int         employer id to use as the source for reports to copy.
            DestID       int         destination employerid
            SourceProdID int         optional Limit copy to just these products
            Employerkey  varchar(30) used by outside processing programs. 
            AuditLogonID int     Value to fill the AuditLogonID field with. 

Modification History:
Date			Modified By		Description
1/8/2003		Yogesh			Version 5.0 complaince. Added BenForceFlag to the statement and removed NewHireDefaultCoverageAmount
3/1/2004		yogesh			added new fields as a part of 5.5 release.
8/11/2005		yogesh			added new fields as a part of 6.6 release
3/26/2009		Subhash			added new fields and new table for Release 9.05
3/25/2010		Subhash			added new fields and new table for Release 10.05
********************************************************************/


create procedure stage.cfg_Copy_Products  (
    @SourceSvrID int, 
    @DestSvrID int,
    @SourceID int , 
    @DestID int , 
    @SourceProdID int,
    @EmployerKey varchar(30) = null,
    @AuditLogonID int,
    @PartOfEmployerCopy  tinyint = 0,
    @CopyNextYear        tinyint = 0,
    @NewProductsID       int output,
    @JobNumber           int output,
    @Message             nvarchar(255) output, 
    @RetVal              tinyint OUTPUT
)

 

As

DECLARE @Error int

DECLARE @status int
DECLARE @Result int
DECLARE @SourceDB varchar(160)
DECLARE @DestDB varchar(160)
DECLARE @stmt nvarchar(4000)
DECLARE @cmd nvarchar(4000)

DECLARE @paramdef nvarchar(127)

declare @TableName as nvarchar(30)

declare @MaxProdVolumeCombinedID int
DECLARE @OldProductsID int
DECLARE @OldMappedID int
DECLARE @NewMappedID int

DECLARE @MessageNum int
DECLARE @Myname varchar(50)

declare @StartTrans int

declare @Stage      tinyint
declare @LastStage  tinyint
declare @NewRecordID int
declare @EmpQuestionCount int
declare @EmployersQuestionTableName nvarchar(30)

    set @StartTrans = @@TRANCOUNT

    SET @MyName = Object_Name(@@ProcID)
    SET @status=0

    SET NOCOUNT ON

    /* resolve the serverids to database names */
    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@SourceSvrID, @CampDBName=@SourceDB OUTPUT

    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@DestSvrID, @CampDBName=@DestDB OUTPUT

    if @StartTrans = 0
        begin transaction @MyName

    IF (@SourceID IS NULL OR @SourceDB='' OR @DestDB='' OR @AuditLogonID IS NULL ) 
    BEGIN
        SELECT @Status = 1
        SELECT @Message = 'Invalid parameter(s)'
        GOTO error_handler
    END

   /* Make sure the employers exist  */

    Set @stmt=N''+' set @result = (SELECT TOP 1 EMPLOYERSID FROM ['+ltrim(@SourceDB)+'].[dbo].[Employers] WHERE EmployersID=' + ltrim(@SourceID) + ')'
    Set @paramdef=N' @result int OUTPUT' 
    EXEC sp_executesql @stmt, @paramdef, @Result output

  /* Check for an error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

    IF @Result IS NULL 
    BEGIN
        /* Either the source or destination employer does not exist */
        SELECT @Status = 1
        SELECT @Messagenum = 2
        GOTO error_handler
    END

    Set @stmt=N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM ['+ltrim(@DestDB)+'].[dbo].[Employers] WHERE EmployersID=' + ltrim(@DestID) + ')' 	            
    Set @paramdef=N' @result int OUTPUT ' 
    EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

  /* Check for an error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

    IF @result IS NULL 
    BEGIN
        /* Either the source or destination employer does not exist */
        SELECT @Status = 1
        SELECT @Messagenum = 3
        GOTO error_handler
     END

    if @PartOfEmployerCopy = 1
    begin
        Set @stmt=N''+' select distinct @Result = AllProducts.ProductsID, @MaxProdVolumeCombinedID = MaxProdVolumeCombinedID from (select ProductsID, EmployersID, MaxProdVolumeCombinedID from ['+ltrim(@SourceDB)+'].dbo.[Products] union select ProductsID, EmployersID, MaxProdVolumeCombinedID from ['+ltrim(@SourceDB)+'].dbo.[NextYearProducts] ) as AllProducts where AllProducts.ProductsID = ' + ltrim(@SourceProdID) + ' and AllProducts.EmployersID = ' + ltrim(@SourceID) + ' '
    end
    else
    begin
        if @CopyNextYear = 1
			BEGIN
				set @TableName = N'' + 'NextYearProducts'
				set @EmployersQuestionTableName = N'' + 'NextYearEmployersQuestion'
			END
        else
			BEGIN
				set @TableName = N'' + 'Products'
				set @EmployersQuestionTableName = N'' + 'EmployersQuestion'
			END
        
        Set @stmt=N''+' SELECT TOP 1 @result=PRODUCTSID, @MaxProdVolumeCombinedID = MaxProdVolumeCombinedID FROM  ['+ltrim(@SourceDB)+'].dbo.[' + ltrim(@TableName) + '] WHERE EmployersID=' + ltrim(@SourceID) + ' AND ProductsID=' + ltrim(@SourceProdID)
    end

    Set @paramdef=N' @result int OUTPUT, @MaxProdVolumeCombinedID int output ' 
    EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT, @MaxProdVolumeCombinedID output

  /* Check for an error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

    IF @result IS NULL 
    BEGIN
          /* rule id */
        SELECT @Status = 1
        SELECT @Messagenum = 9
        GOTO error_handler
    END   

    /* work ot how many times to loop */
    if @CopyNextYear = 0
    begin
        Set @Stage = 0
        if @PartOfEmployerCopy = 1         
            Set @LastStage = 1
        else
            Set @LastStage = 0
    end
    else
    begin
        Set @Stage = 1
        Set @LastStage = 1
    end

    while @Stage <= @LastStage
    begin
        if @Stage = 1
			BEGIN
            set @TableName = N'' + 'NextYearProducts'
			set @EmployersQuestionTableName = N'' + 'NextYearEmployersQuestion'
			END
        else
			BEGIN
            set @TableName = N'' + 'Products'
			set @EmployersQuestionTableName = N'' + 'EmployersQuestion'
			END

        if @partOfEmployerCopy = 1 and @Stage = 1
        begin
            set @NewProductsID = (select DestinationID from dbo.CNF_CopyAdditionalInfo where JobID = @JobNumber  and CNFTableKeysID = 1 and SourceID = @SourceProdID)
        end

        if not (@partOfEmployerCopy = 1 and @Stage = 1) or (@NewProductsID is null)
        begin

            /*  Get a new key value */
            Set @stmt=N''+' SET @result= (select max(MaxID) + 1 as MaxID from (select isnull(max(ProductsID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[Products] with (READUNCOMMITTED) union select isnull(max(ProductsID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[NextYearProducts] with (READUNCOMMITTED) ) As MaxIDs)' + ''
            Set @paramdef=N' @result int OUTPUT ' 
            EXEC sp_executesql @stmt, @paramdef, @NewProductsID OUTPUT

          /* Check for an error */
            select @Error = @@ERROR
            if ( @Error<>0 )
            begin
                select @Status=10
                goto error_handler
            end
            
            /** Colonial Requirement to populate the ExternalPluginColumnMap When Product is copied **/
            /** Changes to Code with addition of one additional parameter in the Where Clause for only "ProductIDToBenefitName" -- 12/10/2002**/
            
				Set @stmt = N''+' Select @NewRecordID = isnull(max(RecordID),0) + 1 from ['+ltrim(@DestDB)+'].[dbo].[ExternalPluginColumnMap] '
				Set @paramdef = N' @NewRecordID int Output'
				Exec sp_executesql @stmt,@paramdef,@NewRecordID Output

				If @NewRecordID > 0
					BEGIN
						Set @cmd = 'Insert into ['+ltrim(@DestDB)+'].[dbo].[ExternalPluginColumnMap](RecordID,Name,Value,ExternalValue,AuditLogonID)
						Select '+ltrim(@NewRecordID)+',Name,
						'+ltrim(convert(varchar(50),@NewProductsID))+',
					   replace(ExternalValue,'+convert(varchar(50),@SourceID)+','+convert(varchar(50),@DestID)+'),
					   '+ltrim(@AuditLogonID)+' 
					   from ['+ltrim(@SourceDB)+'].[dbo].[ExternalPluginColumnMap] Where Value = '+ convert(varchar(50),@SourceProdID)+' and Name = "ProductIDToBenefitName" '
						Exec (@cmd)
					END
        		Else
				  BEGIN
						SET @Status=10
						GOTO error_handler
				  END
            
            if @JobNumber is not null
                insert into dbo.CNF_CopyAdditionalInfo (JobID, CNFTableKeysID, SourceID, DestinationID) values (@Jobnumber, 1, @SourceProdID, @NewProductsID)
        end
			/** Added BenForceFlag as new field to the Statement **/
        Set @cmd = 'Insert into ['+ltrim(@DestDB)+'].[dbo].['+ltrim(@TableName) + '] ('
                 + 'EmployersID, '
                 + 'ProductsID, '
                 + 'AuditLogonID, '
                 + 'EmployerKey, '
                 + 'ProductName, ProductLongName, '
                 + 'MaxProdVolumeCombinedID, '
                 + 'eeProductTypeID, ProductOrder, GuaranteedIssue, GuaranteedIssueSalMultiple, '
                 + 'MaximumVolume,MinimumVolume,MaxVolSalMultiple,SalaryTypesID,RoundingSalaryRuleID, RoundingVolumeRuleID,RoundingCostRuleID,NewHireMaxVolume,NewHireMaxVolSalMultiple, '
                 + 'NewHireGI,NewHireGISalMultiple,EOIProcessFlag,EOIStepLimitProcessFlag,ProductView,Prorate, COBRA_Flag,DependentFlag,BeneficiaryFlag, '
                 + 'ShowVolumeFlag,ShowDuplicateCovAmtFlag,ViewCostFlag,TaxBasis,IsAutomatic,DependentCheckFlag, ApplyMaxSalaryFlag,MaxSalary,BaseDateForCostAgeCalculationID, '
                 + 'TaxSelectionFlag,GrandFatherProductFlag,ProductCampusTypeFlag,BeneficiaryEmployeeFlag, ProductPlanStartDate,ProductPlanEndDate, '
                 + 'ConfirmationPageFlag,SalaryEligibilityFlag,SalaryMinCheckFlag, SalaryEligibilityMinAmount,SalaryEligibilityMinProcessFlag,SalaryMaxCheckFlag,SalaryEligibilityMaxAmount, '
                 + 'SalaryEligibilityMaxProcessFlag,GeneralPurposeFlag,GeneralPurposeDate,GeneralPurposeID,GeneralPurposeString,HireDateUseFlag,ProductStartAppFlag,ProductStartDate, '
                 + 'ProductTerminationAppFlag,ProductTerminationDate,SalaryCorridor,BaseDateForProductAvailibilityID,ProductAvailibilityYears,BenForceFlag,'
                 + 'EarnCreditsFlag,AllocateCreditsFlag,ExcessCreditsFlag,CreditsEarnedByFlag,AgeReductionTimingFlag,RoundingReducedVolumeRuleID,VolumeReductionFlag,AmountEntryType,FastAppUsedFlag,
                 	FastAppProductType,ETSProductName, ShowEmployerContributionFlag, CheckRejectedEOIFlag ) '
                 + ' select '
                 + ltrim(@DestID) + ' as EmployersID, '
                 + ltrim(@NewProductsID) + ' as ProductsID, '
                 + ltrim(@AuditLogonID) + ' as AuditLogonID, '

        if @EmployerKey is not null
            set @cmd = @cmd + char(39) + @EmployerKey + char(39) + ' as EmployerKey'
        else
            set @cmd = @cmd + 'null as EmployerKey,'
            
        if @SourceID = @DestID
            set @cmd = @cmd + ' ProductName + ''_Copy'' As ProductName, ProductLongName +  ''_Copy'' As ProdcutLongName, '
        else
            set @cmd = @cmd + ' ProductName, ProductLongName, '
           
        if isnull(@MaxProdVolumeCombinedID, 0) = 0
            set @cmd = @cmd + '0 as MaxProdVolumeCombinedID, '
        else
            set @cmd = @cmd + '-1 as MaxProdVolumeCombinedID, '

        set @cmd = @cmd 
                 + 'eeProductTypeID, ProductOrder, GuaranteedIssue, GuaranteedIssueSalMultiple, '
                 + 'MaximumVolume,MinimumVolume,MaxVolSalMultiple,SalaryTypesID,RoundingSalaryRuleID, RoundingVolumeRuleID,RoundingCostRuleID,NewHireMaxVolume,NewHireMaxVolSalMultiple, '
                 + 'NewHireGI,NewHireGISalMultiple,EOIProcessFlag,EOIStepLimitProcessFlag,ProductView,Prorate,COBRA_Flag,DependentFlag,BeneficiaryFlag, '
                 + 'ShowVolumeFlag,ShowDuplicateCovAmtFlag,ViewCostFlag,TaxBasis,IsAutomatic,DependentCheckFlag, ApplyMaxSalaryFlag,MaxSalary,BaseDateForCostAgeCalculationID, '
                 + 'TaxSelectionFlag,GrandFatherProductFlag,ProductCampusTypeFlag,BeneficiaryEmployeeFlag, ProductPlanStartDate,ProductPlanEndDate, '
                 + 'ConfirmationPageFlag,SalaryEligibilityFlag,SalaryMinCheckFlag, SalaryEligibilityMinAmount,SalaryEligibilityMinProcessFlag,SalaryMaxCheckFlag,SalaryEligibilityMaxAmount, '
                 + 'SalaryEligibilityMaxProcessFlag,GeneralPurposeFlag,GeneralPurposeDate,GeneralPurposeID,GeneralPurposeString,HireDateUseFlag,ProductStartAppFlag,ProductStartDate, '
                 + 'ProductTerminationAppFlag,ProductTerminationDate,SalaryCorridor,BaseDateForProductAvailibilityID,ProductAvailibilityYears,BenForceFlag,
                 	EarnCreditsFlag,AllocateCreditsFlag,ExcessCreditsFlag,CreditsEarnedByFlag,AgeReductionTimingFlag,RoundingReducedVolumeRuleID,VolumeReductionFlag,AmountEntryType,
                 	FastAppUsedFlag,FastAppProductType,ETSProductName, ShowEmployerContributionFlag, CheckRejectedEOIFlag  '
                 + 'From ['+ltrim(@SourceDB)+'].[dbo].['+ltrim(@TableName) + '] where ProductsID = ' + ltrim(@SourceProdID) + ' and EmployersID = ' + ltrim(@SourceID)
    
        EXEC sp_executesql @cmd

        /* Check for an error */
        SELECT @Error = @@Error
        IF ( @Error<>0 )
        BEGIN
            SELECT @Status=10
            GOTO error_handler
        END

		/*check for employersquestion table and populate for the new product*/
		Set @stmt = N''+' Select @EmpQuestionCount = count(*) from ['+ltrim(@SourceDB)+'].[dbo].['+ltrim(@EmployersQuestionTableName) + '] Where Employersid = ' + ltrim(@SourceID) + ' and ProductsID = ' + ltrim(@SourceProdID)
		Set @paramdef = N' @EmpQuestionCount int Output'
		Exec sp_executesql @stmt,@paramdef,@EmpQuestionCount Output

		if @EmpQuestionCount > 0
		BEGIN
			Set @cmd = 'Insert into ['+ltrim(@DestDB)+'].[dbo].['+ltrim(@EmployersQuestionTableName) + '] ('
						+ 'eeQuestionID, EmployersID, ProductsID,  QuestionText, ConfirmationPageFlag, AuditLogonID)'
						+ ' Select  eeQuestionID, '
						+ ltrim(@DestID) + ' as EmployersID, '
						+ ltrim(@NewProductsID) + ' as ProductsID, '
						+ 'QuestionText, ConfirmationPageFlag, '
						+ ltrim(@AuditLogonID) + ' as AuditLogonID '
						+ 'From ['+ltrim(@SourceDB)+'].[dbo].['+ltrim(@EmployersQuestionTableName) + '] where ProductsID = ' + ltrim(@SourceProdID) + ' and EmployersID = ' + ltrim(@SourceID)

			EXEC sp_executesql @cmd

			/* Check for an error */
			SELECT @Error = @@Error
			IF ( @Error<>0 )
			BEGIN
				SELECT @Status=10
				GOTO error_handler
			END		
	
		END

        set @Stage = @Stage + 1
    end

        /* completed ok */ 
    exec cfg_Copy_LogHeader 0, @MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName, 0, 0, @AuditLogonID, @Jobnumber output

    if not exists (select JobID from dbo.CNF_CopyAdditionalInfo where JobID = @JobNumber and SourceID = @SourceProdID and CNFTableKeysID = 1)
        insert into dbo.CNF_CopyAdditionalInfo (JobID, CNFTableKeysID, SourceID, DestinationID) values (@Jobnumber, 1, @SourceProdID, @NewProductsID)

    if @StartTrans = 0
        commit transaction @MyName

    if @Message is not null
        set @Message = @Message + ' ' + char(13)
    else 
        set @Message = ''

    set @Message= '' + @Message + (select CNFMessage from CNF_CopyMessages_Sys where CNFMessageType=1 AND CNFMessageNumber = 0)

    set @RetVal=0

    if @StartTrans = 0
        exec dbo.cfg_Copy_GetLoggedInfo @Jobnumber=@Jobnumber
return 

error_handler:

    if CURSOR_STATUS('global', 'sumCursor') <> -3
       deallocate sumCursor

    if @StartTrans = 0
        rollback transaction @MyName

    if @Status <> 0 
       begin     
            /* A status of 10 means SQL server reported an error.  Fetch the error description from the sysmessages table. */
            if @Status=10
               begin

                  /* SQL Server internal (system) errOR : */
                  exec dbo.cfg_Copy_LogHeader 1,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName , 1000, @Error, @AuditLogonID, @Jobnumber output
                  if @Message is not null
                     set @Message = @Message + ' ' + char(13)
                  else 
                     set @Message = ''

                  select @Message = @Message + (select CNFMessage from CNF_CopyMessages_Sys where CNFMessageType=1 AND CNFMessageNumber = 1000)

               end
            else 
               begin    
               /* business rule or logic violation : */ 

                  exec cfg_Copy_LogHeader 1,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName , @MessageNum, 0, @AuditLogonID, @Jobnumber output
                  if @Message is not null
                     set @Message = @Message + ' ' + char(13)
                  else 
                     set @Message = ''

                  select @Message = @Message + (select CNFMessage from CNF_CopyMessages_SYS where CNFMessageType=1 AND CNFMessageNumber = @MessageNum)
               end
          end 
 

    set @RetVal=1

    if @StartTrans = 0
        exec dbo.cfg_Copy_GetLoggedInfo @Jobnumber=@Jobnumber

return 
GO
 
