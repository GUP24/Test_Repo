SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************

Name: cfg_Copy_CustomMsg

Author: Ron Phillips

Date created: 05/29/2002

Function Description: To copy Employer Custom Messages
                      
Parameters: 

            SourceSvrID        int     Source Server ID in stp_S_CampusDatabaseName
            DestSvrID          int     Destination Server ID in stp_S_CampusDatabaseName
            SourceID           int     EmployerID to copy messages from.
            DestID             int     EmployerID to copy messages to. 
            SourceProductsID   int     Optional, ProductsID to limit copies source. 
            DestProductsID     int     Optional, ProductsID to limit copies destination. 
            AuditLogonID       int     Value to fill the AuditLogonID field with. 

Modification History:
Date			Modified By		Description
<<none>>     					


********************************************************************/


create procedure stage.cfg_Copy_CustomMsg  (
    @SourceSvrID int, 
    @DestSvrID int,
    @SourceID int, 
    @DestID int, 
    @SourceProductsID int = null,
    @DestProductsID int = null,
    @AuditLogonID int,
    @JobNumber int output,
    @Message nvarchar(255) output, 
    @RetVal tinyint OUTPUT
)

As

DECLARE @Error int
DECLARE @SourceDB varchar(160)
DECLARE @DestDB varchar(160)
DECLARE @cmd nvarchar(2048)
DECLARE @paramdef nvarchar(127)
DECLARE @result int

DECLARE @SelectPart nvarchar(255)
DECLARE @AnyStmt nvarchar(1000)

DECLARE @Stmt nvarchar(1000)

DECLARE @status int

DECLARE @WriteeeASPPageID int
DECLARE @WriteeeASPSEctionID int
DECLARE @WriteeeFeaturesID int
DECLARE @WriteProductsID int
DECLARE @WriteeeASPSectionName varchar(50)
DECLARE @WriteBenDepFlag tinyint
DECLARE @WriteCurrentAEFlag tinyint
DECLARE @WritePersonsAdminFlag tinyint
DECLARE @WriteMessage varchar(3000)

DECLARE @MessageNum int
DECLARE @Myname varchar(50)

declare @StartTrans int
set @StartTrans = @@TRANCOUNT

SET QUOTED_IDENTIFIER ON 
SET NOCOUNT ON

SET @MyName = Object_Name(@@ProcID)

SET @status=0

/* resolve the serverids to database names */
EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@SourceSvrID, @CampDBName=@SourceDB OUTPUT

EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@DestSvrID, @CampDBName=@DestDB OUTPUT

if @StartTrans = 0
    begin transaction @MyName

if (@SourceID is null or @SourceDB='' or @DestDB='')
    BEGIN
        SELECT @Status = 1
        SELECT @Messagenum = 4
        GOTO error_handler
    END

IF ((@SourceProductsID is null and (@SourceID=@DestID and @SourceDB=@DestDB)) or 
    (@SourceProductsID is null and @DestProductsID is not null) or 
    (@SourceProductsID is not null and @DestProductsID is null) or 
    (@SourceProductsID is not null and @SourceProductsID = @DestProductsID)
   )
    BEGIN
        SELECT @Status = 1
        SELECT @Messagenum = 4
        GOTO error_handler
    END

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

    if @SourceProductsID is not null
    begin   
        Set @stmt=N''+' set @Result = (select distinct AllProducts.ProductsID from (select ProductsID, EmployersID from ['+ltrim(@SourceDB)+'].dbo.[Products] union select ProductsID, EmployersID from ['+ltrim(@SourceDB)+'].dbo.[NextYearProducts]) as AllProducts where AllProducts.ProductsID = ' + ltrim(@SourceProductsID) + ' and AllProducts.EmployersID = ' + ltrim(@SourceID) + ' )'
        set @paramdef=N' @result int output ' 
        exec sp_executesql @stmt, @paramdef, @Result output

        if @result is null
        begin
            /* Either the source or destination employer does not exist */
            select @Status = 1
            select @Messagenum = 3
            goto error_handler
        end
    end


    if @DestProductsID is not null
    begin
        Set @stmt=N''+' set @Result = (select distinct AllProducts.ProductsID from (select ProductsID, EmployersID from ['+ltrim(@DestDB)+'].dbo.[Products] union select ProductsID, EmployersID from ['+ltrim(@DestDB)+'].dbo.[NextYearProducts]) as AllProducts where AllProducts.ProductsID = ' + ltrim(@DestProductsID) + ' and AllProducts.EmployersID = ' + ltrim(@DestID) + ' )'
        set @paramdef=N' @result int output ' 
        exec sp_executesql @stmt, @paramdef, @Result output

        if @result is null
        begin
            /* Either the source or destination employer does not exist */
            select @Status = 1
            select @Messagenum = 4
            goto error_handler   
        end
    end

   /* walk the cursor*/

    SET @cmd=N''+ 'INSERT INTO [' + ltrim(@DestDB) + '].[dbo].[EmployersCustomizeMessage] ( EmployersID, eeASPPageID, eeASPSectionID, eeFeaturesID, ProductsID, eeASPSectionName, BenDepFlag, CurrentAEFlag, PersonsAdminFlag, Message, AuditLogonID ) '
                + 'select '
                + ltrim(@DestID) + ' as EmployersID, '
                + 'eeASPPageID, eeASPSectionID, eeFeaturesID, '
                + isnull(ltrim(@DestProductsID), '0') + ' as ProductsID, '
                + 'eeASPSectionName, BenDepFlag, CurrentAEFlag, PersonsAdminFlag, Message, '
                + ltrim(@AuditLogonID) + ' as AuditLogonID '
                + 'from [' + ltrim(@SourceDB) + '].[dbo].[EmployersCustomizeMessage]'
                + 'where EmployersID = ' + ltrim(@SourceID) + ' '

    if @SourceProductsID is not null
        set @cmd = @cmd + ' and ProductsID=' + ltrim(@SourceProductsID) + ' '
    else
        set @cmd = @cmd + ' and ProductsID = 0 ' -- copy only generic messages

    EXEC sp_executesql @cmd

    /* Check for an error */
    SELECT @Error = @@Error
    IF ( @Error<>0 )
    BEGIN
        SELECT @Status=10
        GOTO error_handler
    END

    /* completed ok */ 

    if @StartTrans = 0
        commit transaction @MyName

    exec cfg_Copy_LogHeader 0,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName, 0, 0, @AuditLogonID, @Jobnumber output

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

