SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Copy_OEDefaults') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Copy_OEDefaults
GO

/********************************************************************

Name: cfg_Copy_Products

Author: Yevgeniy Belov

Date created: 08/15/2002

Function Description: Copy OEDefaults from one Employer to another               
                           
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
<<none>>     					
2/28/2003 yogesh changed the OEDefault Insert statement according to the 5.0 table design

********************************************************************/


create procedure dbo.cfg_Copy_OEDefaults  (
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


/* copy OEDefaults */
/** 2/28/2003 START**/
    set @cmd = N'' + 'insert into [' + @DestDB + '].[dbo].[OEDefaults] '
                   + '(ProductsID, EmployersID, OEDefaultCoverageFlag,  CYtoNYEOIRuleFlag, AuditLogonID) '
                   + 'select '
                   + 'P.DestinationID as ProductsID, '
                   + ltrim(@DestID) + ' as EmployersID, '
                   + 'OEDefaultCoverageFlag,CYtoNYEOIRuleFlag, '
                   + ltrim(@AuditLogonID) + 'as AuditLogonID '
                   + 'from [' + @SourceDB + '].[dbo].[OEDefaults] as OED '
                   + 'inner join dbo.CNF_CopyAdditionalInfo as P on P.SourceID = OED.ProductsID and P.JobID = ' + ltrim(@JobNumber) + ' and P.CNFTableKeysID = 1 '
                   + 'where EmployersID = ' + ltrim(@SourceID) + ' '
/** 2/28/2003 END**/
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

GO
Grant Execute on cfg_Copy_OEDefaults to configuser
GO
 
