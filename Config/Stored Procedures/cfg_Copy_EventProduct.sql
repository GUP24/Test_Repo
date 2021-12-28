SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Copy_EventProduct') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Copy_EventProduct
GO

/********************************************************************

Name: cfg_Copy_EventProduct

Author: Ron Phillips

Date created: 06/05/2002

Function Description: Copy eventproductconfig records from one 
                        company to another
                           
Parameters: 

            SourceSvrID  int         Source Server ID in stp_S_CampusDatabaseName
            DestSvrID    int         Destination Server ID in stp_S_CampusDatabaseName
            SourceID     int         employer id to use as the source for reports to copy.
            DestID       int         destination employerid
            SourceProdID int         Source Product ID
            DestProdID   int         Destination product id 
            eeEventID    int         optional Limit copy to just these eeEVentID. 
            Employerkey  varchar(30) used by outside processing programs. 
            AuditLogonID int     Value to fill the AuditLogonID field with. 

Modification History:
Date			Modified By		Description
<<none>>     					


********************************************************************/
create procedure dbo.cfg_Copy_EventProduct  (
    @SourceSvrID int, 
    @DestSvrID int,
    @SourceID int , 
    @DestID int , 
    @SourceProdID int,
    @DestProdID int,
    @eeEVentID int = null,
    @EmployerKey varchar(30) = null,
    @AuditLogonID int,
    @CopyNextYear int = 0,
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

DECLARE @paramdef nvarchar(127)

declare @EventsProductsConfigTable as nvarchar(30)
declare @ProductsTable as nvarchar(30)

DECLARE @MessageNum int
DECLARE @Myname varchar(50)
declare @StartTrans int

declare @PartOfEmployerCopy          tinyint
declare @Stage                       tinyint
declare @LastStage                   tinyint

    
    set @StartTrans = @@TRANCOUNT
    SET @MyName = Object_Name(@@ProcID)
    SET @status=0
    
    SET NOCOUNT ON

    /* resolve the serverids to database names */
    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@SourceSvrID, @CampDBName=@SourceDB OUTPUT

    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@DestSvrID, @CampDBName=@DestDB OUTPUT

    exec @PartOfEmployerCopy = dbo.cfg_Copy_PartOfEmployerCopy @SourceID, @DestID, @JobNumber

    if @StartTrans = 0
        begin Transaction @MyName

    if @CopyNextYear = 1
        set @ProductsTable             = N'' + 'NextYearProducts'
    else
        set @ProductsTable             = N'' + 'Products'

    IF (@SourceID IS NULL or @DestID is null or  @SourceDB='' OR @DestDB='' OR @AuditLogonID IS NULL) 
    BEGIN
        SELECT @Status = 1
        SELECT @Message = "Invalid parameter(s)"
        GOTO error_handler
    END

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

    Set @paramdef=N' @result int OUTPUT ' 
    EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

    IF @result IS NULL 
    BEGIN
        /* rule id */
        SELECT @Status = 1
        SELECT @Messagenum = 9
        GOTO error_handler
    END   

    /* work out how many times to loop */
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
            set @EventsProductsConfigTable = N'' + 'NextYearEventsProductsConfig'
        else
            set @EventsProductsConfigTable = N'' + 'EventsProductsConfig'

        /* build a select statement for what we want to copy from */    
        Set @cmd = N'' + 'insert into [' + ltrim(@DestDB) + '].[dbo].[' + @EventsProductsConfigTable + '] (eeEventsID, EmployersID, ProductsID, ChangeAll, ToOptOut, FromOptOut, IncreaseOption, DecreaseOption, IncreaseCoverage, DecreaseCoverage, AuditLogonID) '
                       + ' select '
                       + 'eeEventsID, '
                       + ltrim(@DestID) + ' as EmployersID, '
                       + ltrim(@DestProdID) + ' as ProductsID, '
                       + 'ChangeAll, ToOptOut, FromOptOut, IncreaseOption, DecreaseOption, IncreaseCoverage, DecreaseCoverage, '
                       + ltrim(@AuditLogonID) + ' asAuditLogonID '
                       + 'from [' + @SourceDB + '].[dbo].[' + @EventsProductsConfigTable + '] '
                       + 'where EmployersID=' + ltrim(@SourceID) + ' and '
                       + 'ProductsID = ' + ltrim(@SourceProdID) + ' and '  
                       + 'eeEventsID in ( select eeEventsID from [' + ltrim(@DestDB) + '].[dbo].[EmployersEvents] where EmployersID = ' + ltrim(@DestID) + ' and eeEventsID not in ( ' 
                       + 'select eeEventsID from [' + ltrim(@DestDB) + '].[dbo].[' + @EventsProductsConfigTable + '] '
                       + 'where EmployersID=' + ltrim(@DestID) + ' and '
                       + 'ProductsID = ' + ltrim(@DestProdID) + ') )' 
    
        IF @eeEventID IS NOT NULL
            SET @cmd = @cmd + ' and eeEventsID=' + ltrim(@eeEventID)  +   ' '

       /* open a cursor on the source to copy */    
        EXEC sp_executeSQL @cmd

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

