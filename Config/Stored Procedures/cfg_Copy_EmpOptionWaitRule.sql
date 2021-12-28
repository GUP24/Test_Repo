SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/********************************************************************

Name: cfg_Copy_EmpOptionWaitRule

Author: Subhash

Date created: 07/01/2009

Function Description: Copy Employer Option Wait rules from one 
                        company to another
                           
Parameters: 

            SourceSvrID  int         Source Server ID in stp_S_CampusDatabaseName
            DestSvrID    int         Destination Server ID in stp_S_CampusDatabaseName
            SourceID     int         employer id to use as the source for reports to copy.
            DestID       int         destination employerid
            SourceProdID int         optional Limit copy to just these products
            DestProdID   int         optional. Destination product id If SourceProdID is supplied this is mandatory. 
            eeEventID    int         optional Limit copy to just these eeEVentsID. 
                                     If sourceprodid is provided this param is mandatory
            EmployerKey  varchar(30) optional. Used by outside programs
            AuditLogonID int     Value to fill the AuditLogonID field with. 

Modification History:
Date			Modified By		Description
4/21/2009		Subhash			ptypeid = 14 options do not have classes eligibilites. updated the cursor query to exclude the join table.


********************************************************************/
create procedure stage.cfg_Copy_EmpOptionWaitRule  (
    @SourceSvrID int, 
    @DestSvrID int,
    @SourceID int , 
    @DestID int , 
    @SourceProdID int,
    @DestProdID int,
    @eeEventID int = null,
    @EmployerKey varchar(30) = null,
    @AuditLogonID int,
    @CopyNextYear int = 0,
    @JobNumber int output,
    @Message nvarchar(255) output, 
    @RetVal tinyint OUTPUT
)

As

DECLARE @Error int

DECLARE @status int
DECLARE @Result int
DECLARE @SourceDB varchar(160)
DECLARE @DestDB varchar(160)
DECLARE @stmt nvarchar(750)
DECLARE @cmd nvarchar(4000)
DECLARE @NewKeyValue int

DECLARE @paramdef nvarchar(127)

declare @EmployersOptionWaitingRuleTable nvarchar(50)
declare @EventsProductsConfigTable nvarchar(50)
declare @ClassesOptionsTable nvarchar(50)
declare @ProductsTable nvarchar(50)
declare @EmpWRTable nvarchar(50)

/* create some vars to stow each cursor row to copy */
DECLARE @WrEmployerWaitingRuleID int
Declare @SWrEmpWRID int
Declare @DestEmpWRID int
Declare @SOptionsID int
Declare @DestOptionsID int

DECLARE @MessageNum int
DECLARE @Myname varchar(50)
declare @StartTrans                  int

declare @PartOfEmployerCopy          tinyint
declare @Stage                       tinyint
declare @LastStage                   tinyint

declare @ptypeid int


    set @StartTrans = @@TRANCOUNT

    SET NOCOUNT ON

    SET @MyName = Object_Name(@@ProcID)
    
    SET @status=0

    /* resolve the serverids to database names */
    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@SourceSvrID, @CampDBName=@SourceDB OUTPUT

    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@DestSvrID, @CampDBName=@DestDB OUTPUT

    exec @PartOfEmployerCopy = dbo.cfg_Copy_PartOfEmployerCopy @SourceID, @DestID, @JobNumber

    if @CopyNextYear = 1
    begin
        set @EmployersOptionWaitingRuleTable = N'' + 'NextYearEmployersOptionWaitingRule'
        set @EventsProductsConfigTable = N'' + 'NextYearEventsProductsConfig'
        set @ClassesOptionsTable       = N'' + 'NextYearClassesOptions'
        set @ProductsTable             = N'' + 'NextYearProducts'
		set @EmpWRTable					= N'' +'NextYearEmployersWaitingRule'
    end
    else
    begin
        set @EmployersOptionWaitingRuleTable = N'' + 'EmployersOptionWaitingRule'
        set @EventsProductsConfigTable = N'' + 'EventsProductsConfig'
        set @ClassesOptionsTable       = N'' + 'ClassesOptions'
        set @ProductsTable             = N'' + 'Products'
		set @EmpWRTable					= N'' +'EmployersWaitingRule'
    end

    IF (@SourceID IS NULL OR @DestID is NULL or @SourceProdID is null or @DestProdId is null or @SourceDB='' OR @DestDB='' OR @AuditLogonID IS NULL ) 
    BEGIN
        SELECT @Status = 1
        SELECT @Messagenum = 4
        GOTO error_handler
    END

    if @StartTrans = 0
        begin transaction @MyName

   /* Make sure the employers exist  */

   Set @stmt=N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM ['+ltrim(@SourceDB)+'].dbo.[Employers] WHERE EmployersID=' + ltrim(@SourceID) + ')' 
   Set @paramdef=N' @result int OUTPUT ' 
   EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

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

   IF @result IS NULL 
      BEGIN

        /* Either the source or destination employer does not exist */
        SELECT @Status = 1
        SELECT @Messagenum = 3
        GOTO error_handler
   
      END

    if @PartOfEmployerCopy = 1
        Set @stmt=N''+' set @Result = (select distinct AllProducts.ProductsID from (select ProductsID, EmployersID from ['+ltrim(@SourceDB)+'].dbo.[Products] union select ProductsID, EmployersID from ['+ltrim(@SourceDB)+'].dbo.[NextYearProducts]) as AllProducts 
			where AllProducts.ProductsID = ' + ltrim(@SourceProdID) + ' and AllProducts.EmployersID = ' + ltrim(@SourceID) + ' )'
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
        Set @stmt=N''+' set @Result = (select distinct AllProducts.ProductsID from (select ProductsID, EmployersID from ['+ltrim(@DestDB)+'].dbo.[Products] union select ProductsID, EmployersID from ['+ltrim(@DestDB)+'].dbo.[NextYearProducts]) as AllProducts 
			where AllProducts.ProductsID = ' + ltrim(@DestProdID) + ' and AllProducts.EmployersID = ' + ltrim(@DestID) + ' )'
    else
        Set @stmt=N''+' set @result = (SELECT TOP 1 PRODUCTSID FROM  ['+ltrim(@DestDB)+'].dbo.[' + @ProductsTable + '] WHERE EmployersID=' + ltrim(@DestID) + ' AND ProductsID=' + ltrim(@DestProdID) + ')'

    Set @paramdef=N' @result int OUTPUT ' 
    EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

    IF @result IS NULL 
    BEGIN
        /* rule id */
        SELECT @Status = 1
        SELECT @Messagenum = 9
        GOTO error_handler
    END   

    IF @eeEventID IS NOT NULL
    BEGIN
        Set @stmt=N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM  ['+ltrim(@SourceDB)+'].dbo.[' + @EmployersOptionWaitingRuleTable + '] WHERE EmployersID=' + ltrim(@SourceID) + ' AND eeEventID=' + ltrim(@eeEventID) + ')'
        Set @paramdef=N' @result int OUTPUT ' 
        EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

        IF @result IS NULL 
        BEGIN
            /* rule id */
            SELECT @Status = 1
            SELECT @Messagenum = 8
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
            set @EmployersOptionWaitingRuleTable = N'' + 'NextYearEmployersOptionWaitingRule'
            set @EventsProductsConfigTable = N'' + 'NextYearEventsProductsConfig'
            set @ClassesOptionsTable       = N'' + 'NextYearClassesOptions'
            set @ProductsTable             = N'' + 'NextYearProducts'
			set @EmpWRTable					= N'' +'NextYearEmployersWaitingRule'
        end
        else
        begin
            set @EmployersOptionWaitingRuleTable = N'' + 'EmployersOptionWaitingRule'
            set @EventsProductsConfigTable = N'' + 'EventsProductsConfig'
            set @ClassesOptionsTable       = N'' + 'ClassesOptions'
            set @ProductsTable             = N'' + 'Products'
			set @EmpWRTable					= N'' +'EmployersWaitingRule'
        end

		Set @stmt=N''+' SET @ptypeid= (SELECT eeProducttypeid FROM  ['+ltrim(@SourceDB)+'].dbo.[' + @ProductsTable + '] WHERE EmployersID=' + ltrim(@SourceID) + ' AND ProductsID=' + ltrim(@SourceProdID) + ')'
        Set @paramdef=N' @ptypeid int OUTPUT ' 
        EXEC sp_executesql @stmt, @paramdef, @ptypeid OUTPUT


       /* open a cursor on the source to copy */    

		if @ptypeid = 14
			Set @cmd=N''+ 'DECLARE sumCursor CURSOR FAST_FORWARD FOR SELECT eow.EmployersOptionWaitingRuleID, eow.EmployerWaitingRuleID, eow.OptionsID FROM [' + @SourceDB + '].[dbo].[' + @EmployersOptionWaitingRuleTable + '] eow '
						+ 'INNER JOIN [' + @SourceDB + '].[dbo].[' + @EmpWRTable + '] ewr ON eow.EmployerWaitingRuleID = ewr.EmployerWaitingRuleID '
						+ 'where eow.EmployersID = ' + ltrim(@SourceID) + ' and ewr.ProductID=' + ltrim(@SourceProdID) + ' and ' 
						+ 'ewr.eeEventID in ( select  eeEventID from [' + ltrim(@DestDB) + '].dbo.[' + @EventsProductsConfigTable + '] where EmployersID = ' + ltrim(@DestID) + ' and ProductsID = ' + ltrim(@DestProdID) + ' )'
		else

			Set @cmd=N''+ 'DECLARE sumCursor CURSOR FAST_FORWARD FOR SELECT EmployersOptionWaitingRuleID, eow.EmployerWaitingRuleID, eow.OptionsID FROM [' + @SourceDB + '].[dbo].[' + @EmployersOptionWaitingRuleTable + '] eow '
						+ 'INNER JOIN [' + @SourceDB + '].[dbo].[' + @EmpWRTable + '] ewr ON eow.EmployerWaitingRuleID = ewr.EmployerWaitingRuleID '
						+ 'where eow.EmployersID = ' + ltrim(@SourceID) + ' and ewr.ProductID=' + ltrim(@SourceProdID) + ' and ' 
						+ 'ewr.eeEventID in ( select  eeEventID from [' + ltrim(@DestDB) + '].dbo.[' + @EventsProductsConfigTable + '] where EmployersID = ' + ltrim(@DestID) + ' and ProductsID = ' + ltrim(@DestProdID) + ' ) and '
						+ 'ewr.RangeClassIDFrom in ( select eeClassID from [' + ltrim(@DestDB) + '].dbo.[' + @ClassesOptionsTable + '] where EmployersID = ' + ltrim(@DestID) + ' and ProductsID = ' + ltrim(@DestProdID) + ' ) and '
						+ 'ewr.RangeClassIDTo in ( select eeClassID from [' + ltrim(@DestDB) + '].dbo.[' + @ClassesOptionsTable + '] where EmployersID = ' + ltrim(@DestID) + ' and ProductsID = ' + ltrim(@DestProdID) + ' ) '


        IF @eeEventID IS NOT NULL
            set @Cmd = @Cmd + 'and eeEventID=' + ltrim(@eeEventID) + ' '

        EXEC sp_executeSQL @cmd

        /* Check for an error */
        SELECT @Error = @@Error
        IF ( @Error<>0 )
        BEGIN
            SELECT @Status=10
            GOTO error_handler
        END

        OPEN sumCursor

        /* get the values */

        FETCH NEXT FROM sumCursor INTO @WrEmployerWaitingRuleID, @SWrEmpWRID, @SOptionsID

        /* walk the cursor*/
        WHILE @@FETCH_STATUS = 0
        BEGIN  

            /* Get new Employer Waiting Rule id   */
            if @partOfEmployerCopy = 1 and @Stage = 1
            begin
                set @NewKeyValue = (select DestinationID from dbo.CNF_CopyAdditionalInfo where JobID = @JobNumber  and CNFTableKeysID = 20 and SourceID = @WrEmployerWaitingRuleID)
            end
            else
                set @NewKeyValue = null

            if not (@partOfEmployerCopy = 1 and @Stage = 1) or (@NewKeyValue is null)
            begin
                Set @stmt=N''+' SET @result= (select max(MaxID) + 1 as MaxID from (select isnull(max(EmployersOptionWaitingRuleID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[EmployersOptionWaitingRule] with(READUNCOMMITTED) union 
							select isnull(max(EmployersOptionWaitingRuleID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[NextYearEmployersOptionWaitingRule] with(READUNCOMMITTED) ) As MaxIDs)' + ''

                Set @paramdef=N' @result int OUTPUT ' 
                EXEC sp_executesql @stmt, @paramdef, @result OUTPUT

                set @NewKeyValue = @Result

                Select @Error = @@ERROR
                IF ( @Error<>0 )
                BEGIN
                    SELECT @Status=10
                    GOTO error_handler
                END

                 --insert mapping info		
                if @JobNumber is not null and @WrEmployerWaitingRuleID is not null
                    insert into dbo.CNF_CopyAdditionalInfo (JobID, CNFTableKeysID, SourceID, DestinationID) values (@Jobnumber, 20, @WrEmployerWaitingRuleID, @NewKeyValue)
            end

			select @DestEmpWRID = DestinationID from dbo.CNF_CopyAdditionalInfo where JobID = @JobNumber  and CNFTableKeysID = 14 and SourceID = @SWrEmpWRID
			select @DestOptionsID = DestinationID from dbo.CNF_CopyAdditionalInfo where JobID = @JobNumber  and CNFTableKeysID = 2 and SourceID = @SOptionsID

            SET @cmd = N'' + 'insert into [' + ltrim(@DestDB) + '].dbo.[' + @EmployersOptionWaitingRuleTable + '] ( ' 
                           + 'EmployersOptionWaitingRuleID, OptionsID, EmployersID, EmployerWaitingRuleID, RangeClassIDFrom, RangeClassIDTo, EffectiveWaitingRuleID,  AuditLogonID'
                           + ') '
                           + 'select ' 
                           + ltrim(@NewKeyValue) + ' as EmployersOptionWaitingRuleID, '
                           + ltrim(@DestOptionsID) +' as OptionsID, '
                           + ltrim(@DestID) + ' as EmployersID, '
						   + ltrim(@DestEmpWRID) + ' as EmployerWaitingRuleID, '
                           + 'RangeClassIDFrom, RangeClassIDTo, EffectiveWaitingRuleID, '
                           + ltrim(@AuditLogonID) + ' as AuditLogonID '
                           + 'from [' + ltrim(@SourceDB) + '].dbo.[' + @EmployersOptionWaitingRuleTable + '] where '
                           + 'EmployersOptionWaitingRuleID = ' + ltrim(@WrEmployerWaitingRuleID) + ' '

            EXEC sp_executesql @cmd

            /* Check for an error */
            SELECT @Error = @@Error
            IF ( @Error<>0 )
            BEGIN
                SELECT @Status=10
                GOTO error_handler
            END

            /* get the values */

            FETCH NEXT FROM sumCursor INTO @WrEmployerWaitingRuleID, @SWrEmpWRID, @SOptionsID
  
        END

        DEALLOCATE sumCursor
        SET @cmd=''

        set @Stage = @Stage + 1
    end

    /* completed ok */ 

    if @StartTrans = 0
        commit transaction @MyName

    exec cfg_Copy_LogHeader 0, @MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName, 0, 0, @AuditLogonID, @Jobnumber output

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

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO