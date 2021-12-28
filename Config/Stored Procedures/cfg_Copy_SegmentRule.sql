SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Copy_SegmentRule') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Copy_SegmentRule
GO

/********************************************************************

Name: cfg_Copy_SegmentRule

Author: Ron Phillips

Date created: 05/29/2002

Function Description: Copy Employer Wait rules from one 
                        company to another
                           
Parameters: 

       SourceSvrID  int         Source Server ID in stp_S_CampusDatabaseName
       DestSvrID    int         Destination Server ID in stp_S_CampusDatabaseName
       SourceID     int         employer id to use as the source for reports to copy.
       DestID       int         destination employerid
       SourceSegmentID int      optional  limit copy to just this segmentedcoverageamountid
       SourceProdID int         optional Limit copy to just this product
       DestProdID   int         optional. Destination product id If SourceProdID is supplied this is mandatory. 
       EmployerKey  varchar(30) optional. Used by outside programs
       AuditLogonID int     Value to fill the AuditLogonID field with. 

Modification History:
Date			Modified By		Description
<<none>>     					


********************************************************************/


create procedure dbo.cfg_Copy_SegmentRule  (
    @SourceSvrID int, 
    @DestSvrID int,
    @SourceID int , 
    @DestID int , 
    @SourceProdID int,
    @DestProdID int,
    @SourceSegmentAmountID int = null, 
    @AuditLogonID int,
    @CopyNextYear tinyint = 0,
    @JobNumber int output,
    @Message nvarchar(255) output, 
    @RetVal tinyint OUTPUT
)

WITH ENCRYPTION 

As

DECLARE @Error int

DECLARE @status int
DECLARE @Result int
DECLARE @SourceDB varchar(160)
DECLARE @DestDB varchar(160)
DECLARE @stmt nvarchar(750)
DECLARE @cmd nvarchar(1000)

declare @NewSegmentedCoverageAmountID int
DECLARE @NewSegmentedCoverageRecordID int
declare @CurentAmountId int

DECLARE @paramdef nvarchar(127)
DECLARE @NeedAnAnd tinyint
DECLARE @flag tinyint

/* create some vars to stow each cursor row to copy */
DECLARE @WrSegmentedCoverageAmountID int
declare @WrSegmentedCoverageRecordID int

declare @ProductsTable nvarchar(50)
declare @SegCovAmtTable nvarchar(50)

DECLARE @MessageNum int
DECLARE @Myname varchar(50)
declare @StartTrans int
    
declare @PartOfEmployerCopy          tinyint
declare @Stage                       tinyint
declare @LastStage                   tinyint

    set @StartTrans = @@TRANCOUNT

    SET NOCOUNT ON

    SET @MyName = Object_Name(@@ProcID)

    SET @status=0

    /* resolve the serverids to database names */
    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@SourceSvrID, @CampDBName=@SourceDB OUTPUT

    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@DestSvrID, @CampDBName=@DestDB OUTPUT

    exec @PartOfEmployerCopy = dbo.cfg_Copy_PartOfEmployerCopy @SourceID, @DestID, @JobNumber

    if @StartTrans = 0
        begin transaction @MyName

    IF (@SourceDB = '' OR @DestDB = '' or @SourceID IS NULL OR @DestID is null OR @AuditLogonID IS NULL OR @SourceProdID IS NULL OR @DestPRodID IS NULL or (@SourceID = @DestID and @SourceProdID = @DestPRodID and @SourceSvrID = @DestSvrID and @SourceSegmentAmountID is null))
    BEGIN
        SELECT @Status = 1
        SELECT @Messagenum = 4
        GOTO error_handler
    END

    if @CopyNextYear = 1
    begin
        set @ProductsTable = N'' + 'NextYearProducts'
        set @SegCovAmtTable = N'' + 'NextYearSegmentedCoverageAmount'
    end
    else
    begin
        set @ProductsTable = N'' + 'Products'
        set @SegCovAmtTable = N'' + 'SegmentedCoverageAmount'
    end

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

    if @PartOfEmployerCopy = 1
        Set @stmt=N''+' set @Result = (select distinct AllProducts.ProductsID from (select ProductsID, EmployersID from ['+ltrim(@SourceDB)+'].dbo.[Products] union select ProductsID, EmployersID from ['+ltrim(@SourceDB)+'].dbo.[NextYearProducts]) as AllProducts where AllProducts.ProductsID = ' + ltrim(@SourceProdID) + ' and AllProducts.EmployersID = ' + ltrim(@SourceID) + ' )'
    else
        Set @stmt=N''+' set @result = (SELECT TOP 1 PRODUCTSID FROM  ['+ltrim(@SourceDB)+'].dbo.[' + @ProductsTable + '] WHERE EmployersID=' + ltrim(@SourceID) + ' AND ProductsID=' + ltrim(@SourceProdID) + ')'

    Set @paramdef=N' @result int OUTPUT' 
    EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

   /* Check for an error */
    Select @Error = @@ERROR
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
        Set @stmt=N''+' set @result = (SELECT TOP 1 PRODUCTSID FROM  ['+ltrim(@DestDB)+'].dbo.[' + @ProductsTable + '] WHERE EmployersID=' + ltrim(@DestID) + ' AND ProductsID=' + ltrim(@DestProdID) + ')'

    Set @paramdef=N' @result int OUTPUT' 
    EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

   /* Check for an error */
    Select @Error = @@ERROR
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

   IF @SourceSegmentAmountID IS NOT NULL
      BEGIN

         Set @stmt=N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM  ['+ltrim(@SourceDB)+'].dbo.[' + @SegCovAmtTable + '] WHERE EmployersID=' + ltrim(@SourceID) + ' AND SegmentedCoverageAmountID=' + ltrim(@SourceSegmentAmountID) + ')'
         Set @paramdef=N' @result int OUTPUT ' 
         EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

         IF @result IS NULL 
            BEGIN

              /* rule id */
              SELECT @Status = 1
              SELECT @Messagenum = 12
              GOTO error_handler
            END   
      END

    /* work out how many times to loop */
    if @CopyNextYear = 0
    begin
        /* Check for an error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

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
            set @ProductsTable = N'' + 'NextYearProducts'
            set @SegCovAmtTable = N'' + 'NextYearSegmentedCoverageAmount'
        end
        else
        begin
            set @ProductsTable = N'' + 'Products'
            set @SegCovAmtTable = N'' + 'SegmentedCoverageAmount'
        end

        /* build a select statement for what we want to copy from */    
        Set @Stmt = N'' + ' SELECT SegmentedCoverageAmountID, SegmentedCoverageRecordID FROM [' + @SourceDB + '].[dbo].[' + @SegCovAmtTable + '] WHERE ProductsID=' + ltrim(@SourceProdID) + ' '
    
        IF @SourceSegmentAmountID IS NOT NULL
            SET @Stmt = @Stmt + ' and SegmentedCoverageAmountID=' + ltrim(@SourceSegmentAmountID)  +   ' '

        Set @Stmt = @Stmt + ' order by SegmentedCoverageAmountID, SegmentedCoverageRecordID '

        /* open a cursor on the source to copy */    

        Set @cmd=N''+ 'DECLARE sumCursor CURSOR SCROLL FOR ' + @Stmt + ''
        EXEC sp_executesql @cmd

        /* Check for an error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        OPEN sumCursor

        /* get the values */
        FETCH NEXT FROM sumCursor INTO 
            @WrSegmentedCoverageAmountID, @WrSegmentedCoverageRecordID

        SET @flag = 0
        SET @CurentAmountId = 0
 
        /* walk the cursor*/
        WHILE @@FETCH_STATUS = 0
        BEGIN  
            /* Get new Record id   */
            if @partOfEmployerCopy = 1 and @Stage = 1
            begin
                set @NewSegmentedCoverageRecordID = (select DestinationID from dbo.CNF_CopyAdditionalInfo where JobID = @JobNumber  and CNFTableKeysID = 12 and SourceID = @WrSegmentedCoverageRecordID)
            end

            if not (@partOfEmployerCopy = 1 and @Stage = 1) or (@NewSegmentedCoverageRecordID is null)
            begin
                Set @stmt=N''+' SET @result= (select max(MaxID) + 1 as MaxID from (select isnull(max(SegmentedCoverageRecordID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[SegmentedCoverageAmount] with (READUNCOMMITTED) union select isnull(max(SegmentedCoverageRecordID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[NextYearSegmentedCoverageAmount] with (READUNCOMMITTED) ) As MaxIDs)' + ''

                Set @paramdef=N' @result int OUTPUT ' 
                EXEC sp_executesql @stmt, @paramdef, @NewSegmentedCoverageRecordID OUTPUT

                Select @Error = @@ERROR
                IF ( @Error<>0 )
                BEGIN
                    SELECT @Status=10
                    GOTO error_handler
                END

                 --insert mapping info		
                if @JobNumber is not null and @WrSegmentedCoverageRecordID is not null
                    insert into dbo.CNF_CopyAdditionalInfo (JobID, CNFTableKeysID, SourceID, DestinationID) values (@Jobnumber, 12, @WrSegmentedCoverageRecordID, @NewSegmentedCoverageRecordID)
            end

            if @CurentAmountId <> @WrSegmentedCoverageAmountID
	    begin
                set @CurentAmountId = @WrSegmentedCoverageAmountID

                /* Get new Amount id   */
                if @partOfEmployerCopy = 1 and @Stage = 1
                begin
                    set @NewSegmentedCoverageAmountID = (select DestinationID from dbo.CNF_CopyAdditionalInfo where JobID = @JobNumber  and CNFTableKeysID = 11 and SourceID = @WrSegmentedCoverageAmountID)
                end

                if not (@partOfEmployerCopy = 1 and @Stage = 1) or (@NewSegmentedCoverageAmountID is null)
                begin
                    Set @stmt=N''+' SET @result= (select max(MaxID) + 1 as MaxID from (select isnull(max(SegmentedCoverageAmountID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[SegmentedCoverageAmount] with (READUNCOMMITTED) union select isnull(max(SegmentedCoverageAmountID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[NextYearSegmentedCoverageAmount] with (READUNCOMMITTED) ) As MaxIDs)' + ''

                    Set @paramdef=N' @result int OUTPUT ' 
                    EXEC sp_executesql @stmt, @paramdef, @NewSegmentedCoverageAmountID OUTPUT

                   /* Check for an error */
                    Select @Error = @@ERROR
                    IF ( @Error<>0 )
                    BEGIN
                        SELECT @Status=10
                        GOTO error_handler
                    END

                    --insert mapping info		
                    if @JobNumber is not null and @WrSegmentedCoverageAmountID is not null
           	        insert into dbo.CNF_CopyAdditionalInfo (JobID, CNFTableKeysID, SourceID, DestinationID) values (@Jobnumber, 11, @WrSegmentedCoverageAmountID, @NewSegmentedCoverageAmountID)
                end
            end         

            SET @cmd = N'' + 'INSERT INTO [' + ltrim(@DestDB) + '].dbo.[' + @SegCovAmtTable + '] ( SegmentedCoverageRecordID, SegmentedCoverageAmountID, EmployersID, ProductsID, CostAgeCoverageReduceRuleID, SegmentedCoverageName, SegmentedCoverageAmount, SalaryMultiple, ProcessOrder, AuditLogonID ) select ' 
                           + ltrim(@NewSegmentedCoverageRecordID) + 'as SegmentedCoverageRecordID, ' 
                           + ltrim(@NewSegmentedCoverageAmountID) + ' as SegmentedCoverageAmountID, ' 
                           + ltrim(@DestID) + ' as EmployersID, ' 
                           + ltrim(@DestProdID) +  ' as ProductsID, ' 
                           + 'isnull(CACRR.DestinationID, 0) as CostAgeCoverageReduceRuleID, '

            if @SourceSegmentAmountID is not null and @DestSvrID = @SourceSvrID and @DestID = @SourceID and @DestProdID = @SourceProdID
                set @cmd = @Cmd + 'SCA.SegmentedCoverageName + ''_Copy'' as SegmentedCoverageName, '
            else
                set @cmd = @Cmd + 'SCA.SegmentedCoverageName, '
                
            set @Cmd = @Cmd + 'SCA.SegmentedCoverageAmount, SCA.SalaryMultiple, SCA.ProcessOrder, ' 
                            + ltrim(@AuditLogonID) + ' as AuditLogonID ' 
                            + 'from [' + ltrim(@SourceDB) + '].dbo.[' + @SegCovAmtTable + '] SCA '
                            + 'left outer join CNF_CopyAdditionalInfo CACRR on CACRR.SourceID = SCA.CostAgeCoverageReduceRuleID and CACRR.CNFTableKeysID = 10 and CACRR.JobID = ' + ltrim(isnull(@JobNumber,-1)) + ' '
                            + 'where SCA.SegmentedCoverageRecordID = ' + ltrim(@WrSegmentedCoverageRecordID) + ' and SCA.SegmentedCoverageAmountID = ' + ltrim(@WrSegmentedCoverageAmountID) + ' '

            EXEC sp_executesql @cmd

            /* Check for an error */
            SELECT @Error = @@Error
            IF ( @Error<>0 )
            BEGIN
                SELECT @Status=10
                GOTO error_handler
            END

            FETCH NEXT FROM sumCursor INTO 
                @WrSegmentedCoverageAmountID, @WrSegmentedCoverageRecordID
        END

        DEALLOCATE sumCursor
        SET @cmd=''

        set @Stage = @Stage + 1
    end

    /* completed ok */ 
    exec cfg_Copy_LogHeader 0, @MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName, 0, 0, @AuditLogonID, @Jobnumber output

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

    if CURSOR_STATUS('global', 'kidCursor') <> -3
       deallocate kidCursor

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
