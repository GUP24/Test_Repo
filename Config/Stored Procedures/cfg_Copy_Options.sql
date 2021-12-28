SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
if exists (select * from sysobjects where id = object_id(N'cfg_Copy_Options') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure cfg_Copy_Options
GO

/********************************************************************

Name: cfg_Copy_Options

Date created: 06/10/2002

Function Description: Copy options from one 
                        company to another
                           
Parameters: 

            SourceSvrID  int         Source Server ID in stp_S_CampusDatabaseName
            DestSvrID    int         Destination Server ID in stp_S_CampusDatabaseName
            SourceID     int         employer id to use as the source for reports to copy.
            DestID       int         destination employerid
            SourceProdID int         optional Limit copy to just these products
            OptionsID    int         optional Limit copy to just this OptionID. 
            DestProdID   int         optional. Destination product id If SourceProdID is supplied this is mandatory.             
            Employerkey  varchar(30) used by outside processing programs. 
            AuditLogonID int     Value to fill the AuditLogonID field with. 

Modification History:
Date			Modified By		Description
1/8/2003 Yogesh 				Added EmployersID field to the insert of EmployersLocationOptions table.

Date			Modified By		Description
5/19/2005 		Steven			Added HIPAAPlanName field
8/11/2005		yogesh			Added PolicyNumber2 field as a part of 6.6	
3/26/2009		Subhash			added new field HighDeductibleFlag  for Release 9.05		
********************************************************************/


create procedure cfg_Copy_Options  (
    @SourceSvrID int, 
    @DestSvrID int,
    @SourceID int , 
    @DestID int , 
    @SourceProdID int,
    @DestProdID int,
    @SourceOptionsID int,
    @AuditLogonID int,
    @EmployerKey varchar(30) = null,
    @CopyNextYear int = 0,
    @NewOptionID int output,
    @JobNumber int output,
    @Message nvarchar(255) output, 
    @RetVal tinyint OUTPUT
)

As

DECLARE @Error int

DECLARE @status int
DECLARE @Result int
DECLARE @SourceDB nvarchar(255)
DECLARE @DestDB nvarchar(255)
DECLARE @stmt nvarchar(4000)
DECLARE @cmd nvarchar(4000)

DECLARE @paramdef nvarchar(1000)

declare @ProductsTable nvarchar(100)
declare @OptionsTable nvarchar(100)
declare @ClassesOptionsTable nvarchar(100)
declare @EmployersZipCodeOptionsTable nvarchar(100)
declare @EmployersStateOptionsTable nvarchar(100)
declare @EmployersLocationOptionsTable nvarchar(100)
declare @EmployersZipCodesTable nvarchar(100)

DECLARE @NewEmployerStatesOptionsID int

declare @WrEmployersStatesOptionsID int

DECLARE @MessageNum int
DECLARE @Myname varchar(100)
declare @StartTrans int

declare @PartOfEmployerCopy          tinyint
declare @Stage                       tinyint
declare @LastStage                   tinyint

    SET NOCOUNT ON
    
    set @StartTrans = @@TRANCOUNT

    SET @MyName = Object_Name(@@ProcID)

    SET @status=0

    exec @PartOfEmployerCopy = cfg_Copy_PartOfEmployerCopy @SourceID, @DestID, @JobNumber

    /* resolve the serverids to database names */
    EXEC stp_S_CampusDatabaseName @CNFServerInfoID=@SourceSvrID, @CampDBName=@SourceDB OUTPUT

    EXEC stp_S_CampusDatabaseName @CNFServerInfoID=@DestSvrID, @CampDBName=@DestDB OUTPUT

    if @StartTrans = 0
        begin transaction @MyName

    IF (@SourceID IS NULL OR @SourceDB='' OR @DestDB='' OR @AuditLogonID IS NULL OR (@SourceOptionsID IS NOT NULL AND @DestProdID IS NULL)) 
    BEGIN
        SELECT @Status = 1
        SELECT @Messagenum = 4
        GOTO error_handler
    END

   /* Make sure the employers exist  */

    Set @stmt=N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM ['+ltrim(@SourceDB)+'].dbo.[Employers] WHERE EmployersID=' + ltrim(@SourceID) + ')' 	            
    Set @paramdef=N' @result int OUTPUT ' 
    EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

    /* Check for an error */
    SELECT @Error = @@Error
    IF ( @Error<>0 )
    BEGIN
        SELECT @Status=10
        GOTO error_handler
    END

    IF @Result IS NULL 
    BEGIN
        /* Either the source or destination employer does not exist */
        SELECT @Status = 1
        SELECT @Messagenum = 2
        GOTO error_handler
    END

    Set @stmt=N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM  ['+ltrim(@DestDB)+'].dbo.[Employers] WHERE EmployersID=' + ltrim(@DestID) + ')' 	            
    Set @paramdef=N' @result int OUTPUT ' 
    EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

    /* Check for an error */
    SELECT @Error = @@Error
    IF ( @Error<>0 )
    BEGIN
        SELECT @Status=10
        GOTO error_handler
    END

    IF @result IS NULL 
    BEGIN
        /* Either the source or destination employer does not exist */
        SELECT @Status = 1
        SELECT @Messagenum = 3
        GOTO error_handler
    END

    if @CopyNextYear = 1
        set @ProductsTable                = N'' + 'NextYearProducts'
    else
        set @ProductsTable                = N'' + 'Products'

    if @PartOfEmployerCopy = 1
        Set @stmt=N''+' set @Result = (select distinct AllProducts.ProductsID from (select ProductsID, EmployersID from ['+ltrim(@SourceDB)+'].dbo.[Products] union select ProductsID, EmployersID from ['+ltrim(@SourceDB)+'].dbo.[NextYearProducts]) as AllProducts where AllProducts.ProductsID = ' + ltrim(@SourceProdID) + ' and AllProducts.EmployersID = ' + ltrim(@SourceID) + ' )'
    else
        Set @stmt=N''+' SET @result= (SELECT TOP 1 PRODUCTSID FROM  ['+ltrim(@SourceDB)+'].dbo.[' + @ProductsTable + '] WHERE EmployersID=' + ltrim(@SourceID) + ' AND ProductsID=' + ltrim(@SourceProdID) + ')'

    Set @paramdef=N' @result int OUTPUT ' 
    EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

    /* Check for an error */
    SELECT @Error = @@Error
    IF ( @Error<>0 )
    BEGIN
        SELECT @Status=10
        GOTO error_handler
    END

    IF @result IS NULL 
    BEGIN
        /* rule id */
        SELECT @Status = 1
        SELECT @Messagenum = 9
        GOTO error_handler
    END   

    if @PartOfEmployerCopy = 1
        Set @stmt=N''+' set @Result = (select distinct AllProducts.ProductsID from (select ProductsID, EmployersID from ['+ltrim(@DestDB)+'].dbo.[Products] union select ProductsID, EmployersID from ['+ltrim(@DestDB)+'].dbo.[NextYearProducts]) as AllProducts where AllProducts.ProductsID = ' + ltrim(@DestProdID) + ' and AllProducts.EmployersID = ' + ltrim(@DestID) + ' )'
    else
        Set @stmt=N''+' SET @result= (SELECT TOP 1 PRODUCTSID FROM  ['+ltrim(@DestDB)+'].dbo.[' + @ProductsTable + '] WHERE EmployersID=' + ltrim(@DestID) + ' AND ProductsID=' + ltrim(@DestProdID) + ')'
    
    Set @paramdef=N' @result int OUTPUT ' 
    EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

    /* Check for an error */
    SELECT @Error = @@Error
    IF ( @Error<>0 )
    BEGIN
        SELECT @Status=10
        GOTO error_handler
    END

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
        begin
            set @ProductsTable                = N'' + 'NextYearProducts'
            set @OptionsTable                 = N'' + 'NextYearOptions'
            set @ClassesOptionsTable          = N'' + 'NextYearClassesOptions'
            set @EmployersZipCodeOptionsTable = N'' + 'NextYearEmpZipCodesOpts'
            set @EmployersStateOptionsTable   = N'' + 'NextYearEmpStateOpts'
            set @EmployersLocationOptionsTable= N'' + 'NextYearEmpLocationOptions'
            set @EmployersZipCodesTable       = N'' + 'NextYearEmployersZipCodes'
        end
        else
        begin
            set @ProductsTable                = N'' + 'Products'
            set @OptionsTable                 = N'' + 'Options'
            set @ClassesOptionsTable          = N'' + 'ClassesOptions'
            set @EmployersZipCodeOptionsTable = N'' + 'EmployersZipCodesOptions'
            set @EmployersStateOptionsTable   = N'' + 'EmployersStateOptions'
            set @EmployersLocationOptionsTable= N'' + 'EmployersLocationOptions'
            set @EmployersZipCodesTable       = N'' + 'EmployersZipCodes'
        end

       /* grab the highest optionsid to use as a key */
        if @partOfEmployerCopy = 1 and @Stage = 1
        begin
            set @NewOptionID = (select DestinationID from CNF_CopyAdditionalInfo where JobID = @JobNumber  and CNFTableKeysID = 2 and SourceID = @SourceOptionsID)
        end

        if not (@partOfEmployerCopy = 1 and @Stage = 1) or (@NewOptionID is null)
        begin

            /*  Get a new key value */
            Set @stmt=N''+'  SET @result= (select max(MaxID) + 1 as MaxID from (select isnull(max(OptionsID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[Options] with (READUNCOMMITTED) union select isnull(max(OptionsID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[NextYearOptions] with (READUNCOMMITTED) ) As MaxIDs)' + ''
            Set @paramdef=N' @result int OUTPUT ' 
            EXEC sp_executesql @stmt, @paramdef, @NewOptionID OUTPUT

          /* Check for an error */
            select @Error = @@ERROR
            if ( @Error<>0 )
            begin
                select @Status=10
                goto error_handler
            end

            if @jobNumber is not null
                insert into CNF_CopyAdditionalInfo (JobID, CNFTableKeysID, SourceID, DestinationID) values (@Jobnumber, 2, @SourceOptionsID, @NewOptionID)
        end

        Set @Cmd =  N''     + 'Insert into [' + @DestDB + '].[dbo].[' + @OptionsTable + '] ( ' 
                            + 'OptionsID, ProductsID, EmployersID, OptionName, OptionDisplayOrder, OptionProcessOrder, CarriersID, HomeZipEligibiltyType, WorkZipEligibilityType, LocationZipEligibilityType, '
                            + 'DependencyProductFlag, LockInMonths, LockOutMonths, SalaryMultiple, FlatAmount, EOI_Step_Limit, MaximumStep, OptOutFlag, GrandfatherOptionFlag, PCP1Flag, PCP2Flag, '
                            + 'CarrierLink, CarrierLinkDescription, PhysicianFindLink, SalaryFreezeFlag, CreditCostFlag, AgeReduceRuleID, CostAgeReduceRuleID, SegmentedCoverageAmountRuleID, '
                            + 'SegmentedCoverageAmountFlag, StudentAge, NonStudentAge, OptionStartAppFlag, OptionStartDate, OptionTerminationAppFlag, OptionTerminationDate, PolicyNumber, GroupNumber, '
                            + 'GeneralPurposeFlag, GeneralPurposeDate, GeneralPurposeID, GeneralPurposeString, SalaryEligibilityFlag, SalaryMinCheckFlag, SalaryEligibilityMinAmount, '
                            + 'SalaryEligibilityMinProcessFlag, SalaryMaxCheckFlag, SalaryEligibilityMaxAmount, SalaryEligibilityMaxProcessFlag,  EmployerKey, AuditLogonID,HIPAAPlanName,PolicyNumber2, '
                            + 'HighDeductibleFlag)'
                            + 'select '
                            + ltrim(@NewOptionID) + ' as OptionsID, '
                            + ltrim(@DestProdID) + ' as ProductsID, '
                            + ltrim(@DestID) + ' as EmployersID, '

        if @DestSvrID = @SourceSvrID and @DestID = @SourceID and @DestProdID = @SourceProdID
            set @Cmd = @Cmd + 'OptionName + ''_Copy'' as OptionName, '
        else
            set @Cmd = @Cmd + 'OptionName, '

        Set @Cmd = @Cmd     + 'OptionDisplayOrder, OptionProcessOrder, CarriersID, HomeZipEligibiltyType, WorkZipEligibilityType, LocationZipEligibilityType, '
                            + 'DependencyProductFlag, LockInMonths, LockOutMonths, SalaryMultiple, FlatAmount, EOI_Step_Limit, MaximumStep, OptOutFlag, GrandfatherOptionFlag, PCP1Flag, PCP2Flag, '
                            + 'CarrierLink, CarrierLinkDescription, PhysicianFindLink, SalaryFreezeFlag, CreditCostFlag, '

        if @DestSvrID = @SourceSvrID and @DestID = @SourceID and @DestProdID = @SourceProdID
            set @Cmd = @Cmd + 'AgeReduceRuleID, CostAgeReduceRuleID, SegmentedCoverageAmountRuleID'
        else
            set @Cmd = @Cmd + 'isnull(AgeReduceRule.DestinationID, 0) as AgeReduceRuleID, '
                            + 'isnull(CostAgeReduceRule.DestinationID, 0) as CostAgeReduceRuleID, '
                            + 'isnull(SegmentedCoverageAmountRule.DestinationID, 0) as SegmentedCoverageAmountRuleID, '

        Set @Cmd = @Cmd     + 'SegmentedCoverageAmountFlag, StudentAge, NonStudentAge, OptionStartAppFlag, OptionStartDate, OptionTerminationAppFlag, OptionTerminationDate, PolicyNumber, GroupNumber, '
                            + 'GeneralPurposeFlag, GeneralPurposeDate, GeneralPurposeID, GeneralPurposeString, SalaryEligibilityFlag, SalaryMinCheckFlag, SalaryEligibilityMinAmount, '
                            + 'SalaryEligibilityMinProcessFlag, SalaryMaxCheckFlag, SalaryEligibilityMaxAmount, SalaryEligibilityMaxProcessFlag,  '

        if @EmployerKey is not null
            set @Cmd = @Cmd + char(34) + @EmployerKey + char(34) + ' as EmployerKey, '
        else
            set @Cmd = @Cmd + 'null as EmployerKey, '

        Set @Cmd = @Cmd     + ltrim(@AuditLogonID) + ' as AuditLogonID,HIPAAPlanName,PolicyNumber2, HighDeductibleFlag  '
                            + 'from [' + @SourceDB + '].[dbo].[' + @OptionsTable + '] as Options '
                            + 'left outer join CNF_CopyAdditionalInfo as AgeReduceRule on Options.AgeReduceRuleID = AgeReduceRule.SourceID and AgeReduceRule.JobID = ' + ltrim(isnull(@JobNumber, -1)) + ' and AgeReduceRule.CNFTableKeysID = 10 '
                            + 'left outer join CNF_CopyAdditionalInfo as CostAgeReduceRule on Options.CostAgeReduceRuleID = CostAgeReduceRule.SourceID and CostAgeReduceRule.JobID = ' + ltrim(isnull(@JobNumber, -1)) + ' and CostAgeReduceRule.CNFTableKeysID = 10 '
                            + 'left outer join CNF_CopyAdditionalInfo as SegmentedCoverageAmountRule on Options.SegmentedCoverageAmountRuleID =  SegmentedCoverageAmountRule.SourceID and SegmentedCoverageAmountRule.JobID = ' + ltrim(isnull(@JobNumber, -1)) + ' and SegmentedCoverageAmountRule.CNFTableKeysID = 11 '
                            + 'where '
                            + 'Options.OptionsID = ' + ltrim(@SourceOptionsID) + ' and '
                            + 'Options.ProductsID = ' + ltrim(@SourceProdID) + ' and '
                            + 'Options.EmployersID = ' + ltrim(@SourceID) + ' '

--return

        EXEC sp_executeSQL @cmd

        /* Check for an error */
        SELECT @Error = @@Error
        IF ( @Error<>0 )
        BEGIN
            SELECT @Status=10
            GOTO error_handler
        END

        /* Grab the ClassesOptions for the old record and write them for the new one */
        SET @cmd = N'' + 'insert into [' + ltrim(@DestDB) + '].[dbo].[' + @ClassesOptionsTable + '] ( '
                       + 'eeClassID, EmployersID, ProductsID, OptionsID, AuditLogonID '
                       + ') '
                       + 'select '
                       + 'eeClassID, '
                       + ltrim(@DestID) + ' as EmployersID, '
                       + ltrim(@DestProdID) + ' as ProductsID, '
                       + ltrim(@NewOptionID) + ' as OptionsID, '
                       + ltrim(@AuditLogonID) + ' as AuditLogonID '
                       + 'from [' + @SourceDB  + '].dbo.[' + @ClassesOptionsTable + '] ' 
                       + 'where EmployersID=' + ltrim(@SourceID) + ' and ProductsID=' + ltrim(@SourceProdID) + ' AND OptionsID=' + ltrim(@SourceOptionsID)  + ' '
                       + 'and eeClassID in ( select eeClassID from [' + ltrim(@DestDB) + '].[dbo].[Classes] where EmployersID=' + ltrim(@DestID) + ' ) '
--                     + 'and OptionsID not in ( select SourceID from CNF_CopyAdditionalInfo where JobID = ' + ltrim(isnull(@JobNumber, -1)) + ' and CNFTableKeysID = 2 ) '

        EXEC sp_executesql @cmd

        /* Check for an error */
        SELECT @Error = @@Error
        IF ( @Error<>0 )
        BEGIN
            SELECT @Status=10
            GOTO error_handler
        END
 
        Set @cmd = N'' + 'insert into [' + ltrim(@DestDB) + '].[dbo].[' + @EmployersZipCodeOptionsTable + '] ( '
                       + 'EmployersID, OptionsID, EmployersZipCodes, HomeWorkFlag, AuditLogonID'
                       + ') '
                       + 'select '
                       + ltrim(@DestID) + ' as EmployersID, ' 
                       + ltrim(@NewOptionID) + ' as OptionsID, ' 
                       + 'EmployersZipCodes, ' 
                       + 'HomeWorkFlag, ' 
                       + ltrim(@AuditLogonID) + ' as AuditLogonID ' 
                       + 'from [' + @SourceDB  + '].dbo.[' + @EmployersZipCodeOptionsTable + '] '
                       + 'where EmployersID=' + ltrim(@SourceID) + ' AND OptionsID=' + ltrim(@SourceOptionsID)  + ' '
                       + 'and EmployersZipCodes in ( select EmployersZipCodes from [' + ltrim(@DestDB) + '].[dbo].[' + @EmployersZipCodesTable + '] where EmployersID=' + ltrim(@DestID) + ' ) '
--                     + 'and OptionsID not in ( select SourceID from CNF_CopyAdditionalInfo where JobID = ' + ltrim(isnull(@JobNumber, -1)) + ' and CNFTableKeysID = 2 ) '

        EXEC sp_executesql @cmd

        /* Check for an error */
        SELECT @Error = @@Error
        IF ( @Error<>0 )
        BEGIN
            SELECT @Status=10
            GOTO error_handler
        END

        Set @cmd = N''+ 'DECLARE sumCursor CURSOR FAST_FORWARD FOR select EmployersStatesOptionsID from [' + @SourceDB + ' ].[dbo].[' + @EmployersStateOptionsTable + '] where EmployersID=' + ltrim(@SourceID) + ' and OptionsID=' + ltrim(@SourceOptionsID)  + ' '

        exec sp_executeSQL @Cmd
  
        /* Check for an error */
        SELECT @Error = @@Error
        IF ( @Error<>0 )
        BEGIN
            SELECT @Status=10
            GOTO error_handler
        END

        open sumCursor
        
        fetch next from sumCursor into @WrEmployersStatesOptionsID

        while @@FETCH_STATUS = 0
        begin

            if @partOfEmployerCopy = 1 and @Stage = 1
            begin
                set @NewEmployerStatesOptionsID = (select DestinationID from CNF_CopyAdditionalInfo where JobID = @JobNumber  and CNFTableKeysID = 16 and SourceID = @WrEmployersStatesOptionsID)
            end

            if not (@partOfEmployerCopy = 1 and @Stage = 1) or (@NewEmployerStatesOptionsID is null)
            begin

                /*  Get a new key value */
                Set @stmt=N''+'  SET @result = (select max(MaxID) + 1 as MaxID from (select isnull(max(EmployersStatesOptionsID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[EmployersStateOptions] with (READUNCOMMITTED) union select isnull(max(EmployersStatesOptionsID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[NextYearEmpStateOpts] with (READUNCOMMITTED) ) As MaxIDs)'
                Set @paramdef=N' @result int OUTPUT ' 
                EXEC sp_executesql @stmt, @paramdef, @NewEmployerStatesOptionsID OUTPUT

              /* Check for an error */
                select @Error = @@ERROR
                if ( @Error<>0 )
                begin
                    select @Status=10
                    goto error_handler
                end

                 --insert mapping info		
                if @JobNumber is not null and @WrEmployersStatesOptionsID is not null
                    insert into CNF_CopyAdditionalInfo (JobID, CNFTableKeysID, SourceID, DestinationID) values (@Jobnumber, 16, @WrEmployersStatesOptionsID, @NewEmployerStatesOptionsID)
            end

            set @cmd = N'' + 'insert into [' + ltrim(@DestDB) + '].[dbo].[' + @EmployersStateOptionsTable + '] ( '
                           + 'EmployersStatesOptionsID, EmployersID, OptionsID, eeStatesID, HomeWorkFlag, AuditLogonID '
                           + ') '
                           + 'select '
                           + ltrim(@NewEmployerStatesOptionsID) + ' as EmployersStatesOptionsID, ' 
                           + ltrim(@DestID) + ' as EmployersID, ' 
                           + ltrim(@NewOptionID) + ' as OptionsID, ' 
                           + 'eeStatesID, '
                           + 'HomeWorkFlag, ' 
                           + ltrim(@AuditLogonID) + ' as AuditLogonID '
                           + 'from [' + ltrim(@SourceDB) + '].[dbo].[' + @EmployersStateOptionsTable + '] '
                           + 'where '
                           + 'EmployersStatesOptionsID =' + ltrim(@WrEmployersStatesOptionsID)

            exec sp_executesql @cmd

            /* Check for an error */
            SELECT @Error = @@Error
            IF ( @Error<>0 )
            BEGIN
                SELECT @Status=10
                GOTO error_handler
            END

            fetch next from sumCursor into @WrEmployersStatesOptionsID
        END
  
        close sumCursor
        deallocate sumCursor

-- EmployersLocationOptions
/** Added EmployersID for the Insert statement --1/8/2003 Yogesh P **/
        set @cmd = N'' + 'insert into [' + ltrim(@DestDB) + '].[dbo].[' + @EmployersLocationOptionsTable + '] ( '
                       + 'EmployersLocationID, OptionsID,EmployersID, AuditLogonID '
                       + ') '
                       + 'select ' 
                       + 'EmployersLocation.DestinationID as EmployersLocationID, '  
                       + ltrim(@NewOptionID) + ' as OptionsID, ' 
                       +ltrim(@DestID)+' as EmployersID,'
                       + ltrim(@AuditLogonID) + ' as AuditLogonID ' 
                       + 'from [' + ltrim(@SourceDB) + '].[dbo].[' + @EmployersLocationOptionsTable + '] as LocationOptions '
                       + 'inner join CNF_CopyAdditionalInfo as EmployersLocation on LocationOptions.EmployersLocationID = EmployersLocation.SourceID and EmployersLocation.JobID = ' + ltrim(@JobNumber) + ' and EmployersLocation.CNFTableKeysID = 9 '
                       + 'where OptionsID = ' + ltrim(@SourceOptionsID) + ' '
--                     + 'and OptionsID not in ( select SourceID from CNF_CopyAdditionalInfo where JobID = ' + ltrim(isnull(@JobNumber, -1)) + ' and CNFTableKeysID = 2 ) '

        EXEC sp_executesql @cmd

        /* Check for an error */
        SELECT @Error = @@Error
        IF ( @Error<>0 )
        BEGIN
            SELECT @Status=10
            GOTO error_handler
        END

        set @Stage = @Stage + 1
    end
  
    /* completed ok */ 
    exec cfg_Copy_LogHeader 0, @MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName, 0, 0, @AuditLogonID, @Jobnumber output

    if not exists (select JobID from CNF_CopyAdditionalInfo where JobID = @JobNumber and SourceID = @SourceOptionsID and CNFTableKeysID = 2)
        insert into CNF_CopyAdditionalInfo (JobID, CNFTableKeysID, SourceID, DestinationID) values (@Jobnumber, 2, @SourceOptionsID, @NewOptionID)

    if @StartTrans = 0
        commit transaction @MyName

    if @Message is not null
        set @Message = @Message + ' ' + char(13)
    else 
        set @Message = ''

    set @Message= '' + @Message + (select CNFMessage from CNF_CopyMessages_Sys where CNFMessageType=1 AND CNFMessageNumber = 0)

    set @RetVal=0

    if @StartTrans = 0
        exec cfg_Copy_GetLoggedInfo @Jobnumber=@Jobnumber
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
                  exec cfg_Copy_LogHeader 1,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName , 1000, @Error, @AuditLogonID, @Jobnumber output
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
        exec cfg_Copy_GetLoggedInfo @Jobnumber=@Jobnumber

return 
GO
 
