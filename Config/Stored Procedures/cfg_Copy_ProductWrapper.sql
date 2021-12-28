SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


/********************************************************************

Name: dbo.cfg_CopyProductWrapper

Author: Simon Shortman

Date created: 05/29/2002

Function Description: To copy Employer Products
                      
Parameters: 

            SourceSvrID  int         Source Server ID in stp_S_CampusDatabaseName
            DestSvrID    int         Destination Server ID in stp_S_CampusDatabaseName
            SourceID     int         EmployerID to copy products from.
            DestID       int         EmployerID to copy to. 
            Employerkey  varchar(30) used by outside processing programs. 
            AuditLogonID int         Value to fill the AuditLogonID field with. 

Output Parameter: 

            Message      nvarchar(255)
            This will contain  : "Job 123456" 
            if the job failed a business rule or validation, this will also contain the errOR number and text from CNF_CopyMessages_SYS.
            if the job encountered a SQL Server errOR, this will also contain the SQL Server @@ERROR value  and the errOR description from master.[dbo].sysmessages.
             
            NewEmployersID int   ID of the new employer just created

            RetVal   
                0=Completed OK
                1=Failed 

Modification History:
Date			Modified By		Description
1/8/2003 Yogesh				The NewHireDefaultOption logic is commented as the Column is no longer configured in Products
7/27/2009		Subhash		Option Waiting Rules configured, call for the stp. included. Release 9.08

********************************************************************/


create procedure stage.cfg_CopyProductWrapper  (
    @SourceSvrID    int, 
    @DestSvrID      int,
    @SourceID       int, 
    @DestID         int,
    @EmployerKey    varchar(30) = null,
    @AuditLogonID   int,
    @SourceProdID   int = null, 
    @CopyNextYear   tinyint = 0,
    @NewProductsID  int           output,
    @JobNumber      int           output,
    @Message        nvarchar(255) output, 
    @RetVal         tinyint       output
)



As

declare @Error                       int
declare @SourceDB                    varchar(160)
declare @DestDB                      varchar(160)
declare @Status                      int
declare @MessageNum                  int
declare @MyName                      varchar(50)
declare @DestProdID                  int
declare @NewOptionsID                int

declare @NewDepProductsID            int
declare @WrDepProductsID             int

declare @WrCNFMessageNumber	     int
declare @WrCNFSysErrorMessage	     int
declare @WrCNFParam1Name             varchar(30)

declare @NotProcessedProduct         tinyint
declare @DestinationID               int

declare @TableName                   nvarchar(30)
declare @DependencyProductsTable     nvarchar(30)
declare @OptionsTable                nvarchar(30)
declare @EmployerNegativeOptionsTable nvarchar(30)

declare @Result                      int
declare @stmt                        nvarchar(1024)
declare @paramdef                    nvarchar(128)
declare @cmd                         nvarchar(2048)
declare @StartTrans                  int

declare @WrSourceProdID              int
declare @WrCopyNextYear              tinyint

DECLARE @tempDestProdID  int
DECLARE @tempMaxCombID int
DECLARE @tempNewHireID int

declare @PartOfEmployerCopy          tinyint
declare @Stage                       tinyint
declare @LastStage                   tinyint

set @StartTrans = @@TRANCOUNT

SET NOCOUNT ON

SET @MyName = Object_Name(@@ProcID)

SET @Status=0
set @MessageNum = 0

    /* resolve the serverids to database names */
    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@SourceSvrID, @CampDBName=@SourceDB OUTPUT

    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@DestSvrID, @CampDBName=@DestDB OUTPUT

    exec @PartOfEmployerCopy = dbo.cfg_Copy_PartOfEmployerCopy @SourceID, @DestID, @JobNumber

    IF (@SourceID IS NULL OR @SourceDB='' OR @DestDB='' OR @AuditLogonID IS NULL OR @AuditLogonID=0) 
        BEGIN
            SELECT @Status = 1
            SELECT @Messagenum = 4
            GOTO error_handler
        END

    if @StartTrans = 0
        begin transaction @MyName

   /* make sure the source exists */

    Set @stmt=N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM ['+ltrim(@SourceDB)+'].dbo.[Employers] WHERE EmployersID=' + ltrim(@SourceID) + ')' 	            
    Set @paramdef=N' @result int OUTPUT ' 
    EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

    IF @result IS NULL 
    BEGIN
        /* Either the source or destination employer does not exist */
        SELECT @Status = 1
        SELECT @Messagenum = 3
        GOTO error_handler
   
    END

    Set @stmt=N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM  ['+ltrim(@DestDB)+'].dbo.[Employers] WHERE EmployersID=' + ltrim(@DestID) + ')' 	            
    Set @paramdef=N' @result int OUTPUT ' 
    EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

    IF @result IS NULL 
    BEGIN
         /* Either the source or destination employer does not exist */
         SELECT @Status = 1
         SELECT @Messagenum = 4
         GOTO error_handler
    END

    if @PartOfEmployerCopy = 1
    begin
        Set @cmd=N''+ 'DECLARE productCursor CURSOR FAST_FORWARD FOR '
                    + 'select '
                    + '    distinct AllProducts.ProductsID, '
                    + '    case '
                    + '        when NYP.ProductsID is not null and P.ProductsID is null then 1 '
                    + '        else 0 '
                    + '    end as CopyNextYear '
                    + 'from '
                    + '    (select ProductsID, EmployersID from [' + @SourceDB + ' ].[dbo].[Products]  union select ProductsID, EmployersID from [' + @SourceDB + ' ].[dbo].[NextYearProducts]) as AllProducts '
                    + '        left outer join [' + @SourceDB + ' ].[dbo].[NextYearProducts] as NYP on AllProducts.ProductsID = NYP.ProductsID '
                    + '        left outer join [' + @SourceDB + ' ].[dbo].[Products] as P on AllProducts.ProductsID = P.ProductsID '
                    + 'where '
                    + '    AllProducts.EmployersID = ' + ltrim(@SourceID) + ' '

        if @SourceProdID is not null
            set @Cmd = @Cmd + 'and AllProducts.ProductsID = ' + ltrim(@SourceProdID) + ' '

    set @Cmd = @Cmd + 'order by '
                    + '    AllProducts.ProductsID '

    end
    else
    begin

        if @CopyNextYear = 1
            set @TableName = N'' + 'NextYearProducts'
        else
            set @TableName = N'' + 'Products'

        Set @cmd=N''+ 'DECLARE productCursor CURSOR FAST_FORWARD FOR select productsID, ' + ltrim(@CopyNextYear) + ' as CopyNextYear from [' + @SourceDB + ' ].[dbo].[' + @TableName + '] where EmployersID=' + ltrim(@SourceID) + ' '
        if @SourceProdID is not null
            set @Cmd = @Cmd + 'and ProductsID = ' + ltrim(@SourceProdID)
    end

    exec sp_executeSQL @Cmd
  /* Check for an error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

    open productCursor

    fetch next from productCursor into @WrSourceProdID, @WrCopyNextYear

    set @NotProcessedProduct = 1

    while @@FETCH_STATUS = 0
    begin
        
        exec dbo.cfg_Copy_Products @SourceSvrID, @DestSvrID, @SourceID, @DestID, @WrSourceProdID, @EmployerKey, @AuditLogonID, @PartOfEmployerCopy, @WrCopyNextYear, @NewProductsID output, @JobNumber output, @Message output, @RetVal output

        /* Check for an error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        if ( @RetVal<>0 )
        /* error in the stp called above */
        begin
            goto exit_stp
        end

        Set @DestProdID = @NewProductsID

        exec dbo.cfg_Copy_AgeRule @SourceSvrID, @DestSvrID, @SourceID, @DestID, @WrSourceProdID, @DestProdID, null, @AuditLogonID, @JobNumber output, @Message output, @RetVal output

        /* Check for an error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        if ( @RetVal<>0 )
        /* error in the stp called above */
        begin
            goto exit_stp
        end

        exec dbo.cfg_Copy_SegmentRule @SourceSvrID, @DestSvrID, @SourceID, @DestID, @WrSourceProdID, @DestProdID, null, @AuditLogonID, @WrCopyNextYear, @JobNumber output, @Message output, @RetVal output

        /* Check for an error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        if ( @RetVal<>0 )
        /* error in the stp called above */
        begin
            goto exit_stp
        end

        exec dbo.cfg_Copy_OptionsWrapper @SourceSvrID, @DestSvrID, @SourceID, @DestID, @WrSourceProdID, @DestProdID, @EmployerKey, @AuditLogonID, null, @WrCopyNextYear, @NewOptionsID output, @JobNumber output, @Message output, @RetVal output

        /* Check for an error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        if ( @RetVal<>0 )
        /* error in the stp called above */
        begin
            goto exit_stp
        end

        exec dbo.cfg_Copy_AgeCarrier @SourceSvrID, @DestSvrID, @SourceID, @DestID, @WrSourceProdID, @DestProdID, @EmployerKey, @AuditLogonID, @WrCopyNextYear, @JobNumber output, @Message output, @RetVal output

        /* Check for an error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        if ( @RetVal<>0 )
        /* error in the stp called above */
        begin
            goto exit_stp
        end

        exec dbo.cfg_Copy_EventProduct @SourceSvrID, @DestSvrID, @SourceID, @DestID, @WrSourceProdID, @DestProdID, null, @EmployerKey, @AuditLogonID, @WrCopyNextYear, @JobNumber output, @Message output, @RetVal output

        /* Check for an error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        if ( @RetVal<>0 )
        /* error in the stp called above */
        begin
            goto exit_stp
        end

        exec dbo.cfg_Copy_EmpWaitRule @SourceSvrID, @DestSvrID, @SourceID, @DestID, @WrSourceProdID, @DestProdID, null, @EmployerKey, @AuditLogonID, @WrCopyNextYear, @JobNumber output, @Message output, @RetVal output

        /* Check for an error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        if ( @RetVal<>0 )
        /* error in the stp called above */
        begin
            goto exit_stp
        end

		exec dbo.cfg_Copy_EmpOptionWaitRule @SourceSvrID, @DestSvrID, @SourceID, @DestID, @WrSourceProdID, @DestProdID, null, @EmployerKey, @AuditLogonID, @WrCopyNextYear, @JobNumber output, @Message output, @RetVal output

        /* Check for an error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        if ( @RetVal<>0 )
        /* error in the stp called above */
        begin
            goto exit_stp
        end

        exec dbo.cfg_Copy_Costs @SourceSvrID, @DestSvrID, @SourceID, @DestID, @WrSourceProdID, @DestProdID, @EmployerKey, @AuditLogonID, @WrCopyNextYear, 1, @JobNumber output, @Message output, @RetVal output

        /* Check for an error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        if ( @RetVal<>0 )
        /* error in the stp called above */
        begin
            goto exit_stp
        end

        exec dbo.cfg_Copy_CustomMsg @SourceSvrID, @DestSvrID, @SourceID, @DestID, @WrSourceProdID, @DestProdID, @AuditLogonID, @JobNumber output, @Message output, @RetVal output

        /* Check for an error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        if ( @RetVal<>0 )
        /* error in the stp called above */
        begin
            goto exit_stp
        end

        fetch next from productCursor into @WrSourceProdID, @CopyNextYear

        Set @NotProcessedProduct = 0
    end

    close productCursor
    deallocate productCursor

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
            set @TableName                   = N'' + 'NextYearProducts'
            set @DependencyProductsTable     = N'' + 'NextYearDependencyProducts'
            set @OptionsTable                = N'' + 'NextYearOptions'
            set @EmployerNegativeOptionsTable= N'' + 'NextYearEmpNegOptions'
        end
        else
        begin
            set @TableName                   = N'' + 'Products'
            set @DependencyProductsTable     = N'' + 'DependencyProducts'
            set @OptionsTable                = N'' + 'Options'
            set @EmployerNegativeOptionsTable= N'' + 'EmployersNegativesOptions'
        end


-- Fixup MaxProdVolumeCombinedID
        set @stmt = N'' + 'select DP.DestinationID, VC.DestinationID '
                        + 'from [' + @SourceDB + '].[dbo].[' + @TableName + '] as S '
                        + 'inner join dbo.CNF_CopyAdditionalInfo as VC on VC.SourceID = S.MaxProdVolumeCombinedID and VC.JobID = ' + ltrim(@JobNumber) + ' and VC.CNFTableKeysID = 1 '
                        + 'inner join dbo.CNF_CopyAdditionalInfo as DP on DP.SourceID = S.ProductsID and DP.JobID = ' + ltrim(@JobNumber) + ' and DP.CNFTableKeysID = 1 '
                        + 'inner join [' + @DestDB + '].[dbo].[' + @TableName + '] as D on D.ProductsID = DP.DestinationID '
                        + 'where D.MaxProdVolumeCombinedID = -1'

        Set @cmd = N''+ 'DECLARE productCursor CURSOR FAST_FORWARD FOR ' + @stmt + ' '
        exec sp_executeSQL @Cmd
    
        /* Check for an error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        open productCursor
        fetch next from productCursor into @tempDestProdID, @tempMaxCombID

        while @@FETCH_STATUS = 0
        begin
    	    set @stmt = N'' + 'update [' + @DestDB + '].[dbo].[' + @TableName + '] '
                            + 'set MaxProdVolumeCombinedID =  ' + ltrim(@tempMaxCombID)
                            + 'where ProductsID = ' + ltrim(@tempDestProdID)

            EXEC sp_executesql @stmt
            /* Check for an error */
            SELECT @Error = @@Error
            IF ( @Error<>0 )
            BEGIN
                SELECT @Status=10
                GOTO error_handler
            END
            
            fetch next from productCursor into @tempDestProdID, @tempMaxCombID
        end

        close productCursor
        deallocate productCursor



-- Fix-up 'NewHireDefaultOptionID's on Destination database for this job
/** New Hire Default Option is no longer configured in the Products table **/
/**
        set @stmt = N'' + 'select DP.DestinationID, DO.DestinationID '
                        + 'from [' + @SourceDB + '].[dbo].[' + @TableName + '] as S '
                        + 'inner join dbo.CNF_CopyAdditionalInfo as DO on DO.SourceID = S.NewHireDefaultOptionID and DO.JobID = ' + ltrim(@JobNumber) + ' and DO.CNFTableKeysID = 2 '
                        + 'inner join dbo.CNF_CopyAdditionalInfo as DP on DP.SourceID = S.ProductsID and DP.JobID = ' + ltrim(@JobNumber) + ' and DP.CNFTableKeysID = 1 '
                        + 'inner join [' + @DestDB + '].[dbo].[' + @TableName + '] as D on D.ProductsID = DP.DestinationID '
                        + 'where D.NewHireDefaultOptionID = -1'


        Set @cmd = N''+ 'DECLARE productCursor CURSOR FAST_FORWARD FOR ' + @stmt + ' '
        exec sp_executeSQL @Cmd

        Check for an error
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        open productCursor

        fetch next from productCursor into @tempDestProdID, @tempNewHireID

        while @@FETCH_STATUS = 0
        begin
    	    set @stmt = N'' + 'update [' + @DestDB + '].[dbo].[' + @TableName + '] '
                            + 'set NewHireDefaultOptionID =  ' + ltrim(@tempNewHireID)
                            + 'where ProductsID = ' + ltrim(@tempDestProdID)
    
	    EXEC sp_executesql @stmt
 
            Check for an error 
            SELECT @Error = @@Error
            IF ( @Error<>0 )
            BEGIN
                SELECT @Status=10
                GOTO error_handler
            END
           
            fetch next from productCursor into @tempDestProdID, @tempNewHireID
        end

        close productCursor
        deallocate productCursor**/

-- Fix-up 'EmployerNegativeOptions
        set @cmd = N'' + 'insert into [' + @DestDB + '].[dbo].[' + @EmployerNegativeOptionsTable + '] ('
                       + 'EmployersID, ProductsID, OptionsID, NegativeOptionsID, AuditLogonID '
                       + ') '
                       + 'select '
                       + ltrim(@DestID) + ' as EmployersID, '
                       + 'P.DestinationID as ProductsID, '
                       + 'O.DestinationID as OptionsID, '
                       + 'N.DestinationID as NegativeOptionsID, '
                       + ltrim(@AuditLogonID) + 'as AuditLogonID '
                       + 'from [' + @SourceDB + '].[dbo].[' + @EmployerNegativeOptionsTable + '] as ENO '
                       + 'inner join dbo.CNF_CopyAdditionalInfo as P on P.SourceID = ENO.ProductsID and P.JobID = ' + ltrim(@JobNumber) + ' and P.CNFTableKeysID = 1 '
                       + 'inner join dbo.CNF_CopyAdditionalInfo as O on O.SourceID = ENO.OptionsID and O.JobID = ' + ltrim(@JobNumber) + ' and O.CNFTableKeysID = 2 '
                       + 'inner join dbo.CNF_CopyAdditionalInfo as N on N.SourceID = ENO.NegativeOptionsID and N.JobID = ' + ltrim(@JobNumber) + ' and N.CNFTableKeysID = 2 '
                       + 'where EmployersID = ' + ltrim(@SourceID) + ' '

        exec sp_executeSQL @Cmd
    
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

-- Fix-up 'DependantProducts on destination for this job'

        if @SourceProdID is null -- We're copying all products for an employer
        begin

            Set @cmd = N''+ 'DECLARE productCursor CURSOR FAST_FORWARD FOR select DepProductsID from [' + @SourceDB + ' ].[dbo].[' + @DependencyProductsTable + '] where EmployersID=' + ltrim(@SourceID) + ' '

            exec sp_executeSQL @Cmd
  
            /* Check for an error */
            select @Error = @@ERROR
            if ( @Error<>0 )
            begin
                select @Status=10
                goto error_handler
            end
    
            open productCursor
        
            fetch next from productCursor into @WrDepProductsID

            while @@FETCH_STATUS = 0
            begin

                /* Get new Record id   */
                if @partOfEmployerCopy = 1 and @Stage = 1
                begin
                    set @NewDepProductsID = (select DestinationID from dbo.CNF_CopyAdditionalInfo where JobID = @JobNumber  and CNFTableKeysID = 13 and SourceID = @WrDepProductsID)
                end

                if not (@partOfEmployerCopy = 1 and @Stage = 1) or (@NewDepProductsID is null)
                begin
                    Set @stmt=N''+' SET @result = (select max(MaxID) + 1 as MaxID from (select isnull(max(DepProductsID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[DependencyProducts] with (READUNCOMMITTED) union select isnull(max(DepProductsID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[NextYearDependencyProducts] with (READUNCOMMITTED) ) As MaxIDs)'
    
                    Set @paramdef=N' @result int OUTPUT ' 
                    EXEC sp_executesql @stmt, @paramdef, @NewDepProductsID OUTPUT

                    Select @Error = @@ERROR
                    IF ( @Error<>0 )
                    BEGIN
                        SELECT @Status=10
                        GOTO error_handler
                    END

                     --insert mapping info		
                    if @JobNumber is not null and @WrDepProductsID is not null
                        insert into dbo.CNF_CopyAdditionalInfo (JobID, CNFTableKeysID, SourceID, DestinationID) values (@Jobnumber, 13, @WrDepProductsID, @NewDepProductsID)
                end

                set @cmd = N'' + 'insert [' + ltrim(@DestDB) + '].[dbo].[' + @DependencyProductsTable + '] ('
                               + 'DepProductsID, EmployersID, PrimaryProductID, DependencyProductID, PrimaryOptionsID, DependencyOptionsID, DependencyPercentage, AuditLogonID'
                               + ') '
                               + 'select '
                               + ltrim(@NewDepProductsID) + ' as DepProductsID, ' 
                               + ltrim(@DestID) + ' as EmployersID, '
                               + 'PrimaryProduct.DestinationID   as PrimaryProductID, '
                               + 'DependantProduct.DestinationID as DependencyProductID, ' 
                               + 'PrimaryOption.DestinationID    as PrimaryOptionsID, '
                               + 'DepandantOption.DestinationID  as DependencyOptionsID, '
                               + 'DependencyPercentage, '
                               + ltrim(@AuditLogonID) + ' as AuditLogonID '
                               + 'from [' + ltrim(@sourceDB) + '].[dbo].[' + @DependencyProductsTable + '] as DependancyProduct '
                               + 'inner      join dbo.CNF_CopyAdditionalInfo as PrimaryProduct   on DependancyProduct.PrimaryProductID    = PrimaryProduct.SourceID   and PrimaryProduct.JobID   = ' + ltrim(@JobNumber) + ' and PrimaryProduct.CNFTableKeysID   = 1 '
                               + 'inner      join dbo.CNF_CopyAdditionalInfo as DependantProduct on DependancyProduct.DependencyProductID = DependantProduct.SourceID and DependantProduct.JobID = ' + ltrim(@JobNumber) + ' and DependantProduct.CNFTableKeysID = 1 '
                               + 'left outer join dbo.CNF_CopyAdditionalInfo as PrimaryOption    on DependancyProduct.PrimaryOptionsID    = PrimaryOption.SourceID    and PrimaryOption.JobID    = ' + ltrim(@JobNumber) + ' and PrimaryOption.CNFTableKeysID    = 2 '
                               + 'left outer join dbo.CNF_CopyAdditionalInfo as DepandantOption  on DependancyProduct.DependencyOptionsID = DepandantOption.SourceID  and DepandantOption.JobID  = ' + ltrim(@JobNumber) + ' and DepandantOption.CNFTableKeysID  = 2 '
                               + 'where '
                               + 'DependancyProduct.DepProductsID = ' + ltrim(@WrDepProductsID) + ' '

                EXEC sp_executesql @cmd

                /* Check for an error */
                SELECT @Error = @@Error
                IF ( @Error<>0 )
                BEGIN
                    SELECT @Status=10
                    GOTO error_handler
                END

                fetch next from productCursor into @WrDepProductsID
            end

            close productCursor
            deallocate productCursor
        end

        set @Stage = @Stage + 1
    end

    /* completed ok */ 

    exec cfg_Copy_LogHeader 0,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName , @NotProcessedProduct, @MessageNum, @AuditLogonID, @Jobnumber output

    if @Message is not null
        set @Message = @Message + ' ' + char(13)
    else 
        set @Message = ''

    set @Message= '' + @Message + (select CNFMessage from CNF_CopyMessages_Sys where CNFMessageType=1 AND CNFMessageNumber = 0)

    if @startTrans = 0
        commit transaction @MyName

    set @RetVal=0

    if @StartTrans = 0
        exec dbo.cfg_Copy_GetLoggedInfo @Jobnumber=@Jobnumber

return 

error_handler:

    if CURSOR_STATUS('global', 'productCursor') <> -3
       deallocate productCursor
    
    if @Status=10
    /* A status of 10 means SQL server reported an error.  Fetch the error description from the sysmessages table. */
    begin
    /* SQL Server internal (system) errOR : */
        exec cfg_Copy_LogHeader 1,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName , 1000, @Error, @AuditLogonID, @Jobnumber output
        if @Message is not null
            set @Message = @Message + ' ' + char(13)
        else 
            set @Message = ''

        select @Message = '' + @Message + (select CNFMessage from CNF_CopyMessages_Sys where CNFMessageType=1 AND CNFMessageNumber = 1000)

    end
    else 
    begin    
    /* business rule or logic violation : */ 
        exec cfg_Copy_LogHeader 1,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName , @MessageNum, 0, @AuditLogonID, @Jobnumber output
        if @Message is not null
            set @Message = @Message + ' ' + char(13)
        else 
            set @Message = ''

        select @Message = '' + @Message + (select CNFMessage from CNF_CopyMessages_SYS where CNFMessageType=1 AND CNFMessageNumber = @MessageNum)
    end
 
    set @RetVal=1


exit_stp:

    if @StartTrans = 0
    begin
        set @Cmd=N''+ 'declare LogCursor cursor static for select CNFMessageNumber, CNFSysErrorMessage, CNFParam1Name from [dbo].[CNF_CopyLogMessages] with (READUNCOMMITTED) where CNFCopyJobLogID=' + ltrim(@JobNumber) + ' order by CNFSequence ASC '
        exec sp_executesql @Cmd

        if @@Error = 0
        begin
            open LogCursor

            fetch first from LogCursor into @WrCNFMessageNumber, @WrCNFSysErrorMessage, @WrCNFParam1Name

            rollback transaction @MyName

            while @@FETCH_STATUS = 0
            begin
                exec cfg_Copy_LogHeader 1, @MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @WrCNFParam1Name , @WrCNFMessageNumber, @WrCNFSysErrorMessage, @AuditLogonID, @Jobnumber output        
  
                fetch next from LogCursor into @WrCNFMessageNumber, @WrCNFSysErrorMessage, @WrCNFParam1Name
            end

            close LogCursor
            deallocate LogCursor
        end
        else
        begin
            rollback transaction @MyName
        end 

        exec dbo.cfg_Copy_GetLoggedInfo @Jobnumber=@Jobnumber
    end


return
GO
 
