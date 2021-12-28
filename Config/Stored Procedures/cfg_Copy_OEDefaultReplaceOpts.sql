SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Copy_OEDefaultReplaceOpts') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Copy_OEDefaultReplaceOpts
GO

/********************************************************************

Name: cfg_Copy_Products

Author: Yevgeniy Belov

Date created: 08/15/2002

Function Description: Copy OEDefaultReplaceOptions from one Employer to another               
                           

Modification History:
Date			Modified By		Description
<<none>>     					

********************************************************************/


create procedure dbo.cfg_Copy_OEDefaultReplaceOpts  (
    @SourceSvrID int, 
    @DestSvrID int,
    @SourceID int , 
    @DestID int , 
    --@SourceProdID int = null, --will use it later when handle it in ProductWrapper
    @EmployerKey varchar(30) = null,
    @AuditLogonID int,
    @JobNumber           int output,
    @Message             nvarchar(255) output, 
    @RetVal              tinyint OUTPUT
)
WITH ENCRYPTION 

AS

DECLARE @Error int

DECLARE @status int    --job status (0=success, 1=failure)
DECLARE @result int
DECLARE @SourceDB varchar(160)
DECLARE @DestDB varchar(160)
DECLARE @cmd nvarchar(4000)
DECLARE @paramdef nvarchar(127)

DECLARE @MessageNum int
DECLARE @Myname varchar(50)

declare @StartTrans int

    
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

    Set @cmd = N''+' set @result = (SELECT TOP 1 EMPLOYERSID FROM ['+ltrim(@SourceDB)+'].[dbo].[Employers] WHERE EmployersID=' + ltrim(@SourceID) + ')'
    Set @paramdef = N' @result int OUTPUT' 
    EXEC sp_executesql @cmd, @paramdef, @result output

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
        SELECT @Messagenum = 2
        GOTO error_handler
    END

    Set @cmd = N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM ['+ltrim(@DestDB)+'].[dbo].[Employers] WHERE EmployersID=' + ltrim(@DestID) + ')' 	            
    Set @paramdef = N' @result int OUTPUT ' 
    EXEC sp_executesql @cmd, @paramdef, @result OUTPUT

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


/* copy OEDefaultReplaceOptions */
    set @cmd = N'' + 'insert into [' + @DestDB + '].[dbo].[OEDefaultReplaceOptions] '
                   + '(ProductsID, OptionsID, ReplaceOptionsID, EmployersID, AuditLogonID) '
                   + 'select '
                   + 'P.DestinationID as ProductsID, '
                   + 'O.DestinationID as OptionsID, '
                   + 'RO.DestinationID as ReplaceOptionsID, '
                   + ltrim(@DestID) + ' as EmployersID, '
                   + ltrim(@AuditLogonID) + 'as AuditLogonID '
                   + 'from [' + @SourceDB + '].[dbo].[OEDefaultReplaceOptions] as OEDR '
                   + 'inner join dbo.CNF_CopyAdditionalInfo as P on P.SourceID = OEDR.ProductsID and P.JobID = ' + ltrim(@JobNumber) + ' and P.CNFTableKeysID = 1 '
                   + 'inner join dbo.CNF_CopyAdditionalInfo as O on O.SourceID = OEDR.OptionsID and O.JobID = ' + ltrim(@JobNumber) + ' and O.CNFTableKeysID = 2 '
                   + 'inner join dbo.CNF_CopyAdditionalInfo as RO on RO.SourceID = OEDR.ReplaceOptionsID and RO.JobID = ' + ltrim(@JobNumber) + ' and RO.CNFTableKeysID = 2 '
                   + 'where EmployersID = ' + ltrim(@SourceID) + ' '

        exec sp_executeSQL @Cmd
    
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end



    /* completed ok */ 
    exec cfg_Copy_LogHeader 0, @MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName, 0, 0, @AuditLogonID, @Jobnumber output

    if @StartTrans = 0
        commit transaction @MyName

    if @Message is not null
        set @Message = @Message + ' ' + char(13)
    else 
        set @Message = ''

    set @Message= '' + @Message + (select CNFMessage from CNF_CopyMessages_Sys where CNFMessageType=0 AND CNFMessageNumber = 0)

    set @RetVal=0

    if @StartTrans = 0
        exec dbo.cfg_Copy_GetLoggedInfo @Jobnumber=@Jobnumber
return 

error_handler:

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

