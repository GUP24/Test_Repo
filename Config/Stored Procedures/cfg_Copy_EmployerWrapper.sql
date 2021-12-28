SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Copy_EmployerWrapper') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Copy_EmployerWrapper
GO

/********************************************************************

Name: dbo.cfg_Copy_EmployerWrapper

Author: Simon Shortman

Date created: 05/29/2002

Function Description: To copy Employer Custom Messages
                      
Parameters: 

            SourceSvrID  int         Source Server ID in stp_S_CampusDatabaseName
            DestSvrID    int         Destination Server ID in stp_S_CampusDatabaseName
            SourceID     int         EmployerID to copy messages from.
            DestName     varchar(50) New name to copy to. 
            DestFedID    int         Federal ID of new employer
            DestUniqKey  varchar(8)  Unique Key field fOR new employer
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
<<none>>     					


********************************************************************/


create procedure dbo.cfg_Copy_EmployerWrapper  (
    @SourceSvrID    int, 
    @DestSvrID      int,
    @SourceID       int, 
    @DestName       varchar(50),
    @DestFedID      int, 
    @DestUniqKey    varchar(8),
    @AuditLogonID   int,
    @EmployerKey    varchar(30) = null,
    @TemplateFlag   tinyint = null,
    @JobNumber      int           output,
    @Message        nvarchar(255) output, 
    @NewEmployersID int           output, 
    @RetVal         tinyint       output
)

WITH ENCRYPTION 

As

declare @Error                       int
declare @SourceDB                    varchar(160)
declare @DestDB                      varchar(160)
declare @Status                      int
declare @MessageNum                  int
declare @MyName                      varchar(50)

declare @NewEmployerID               int
declare @DestId                      int

declare @WrCNFMessageNumber	     int
declare @WrCNFSysErrorMessage	     int
declare @WrCNFParam1Name             varchar(30)
declare @WrOeEmployerPlanInfoID      int

declare @cmd                         nvarchar(1024)
declare @paramdef                    nvarchar(128)
declare @StartTrans                  int
set @StartTrans = @@TRANCOUNT

SET NOCOUNT ON

SET @MyName = Object_Name(@@ProcID)

SET @Status=0
set @MessageNum = 0

    /* resolve the serverids to database names */
    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@SourceSvrID, @CampDBName=@SourceDB OUTPUT

    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@DestSvrID, @CampDBName=@DestDB OUTPUT
   
    IF (@SourceID IS NULL OR @SourceDB='' OR @DestDB='' OR @AuditLogonID IS NULL OR @AuditLogonID=0) 
        BEGIN
            SELECT @Status = 1
            SELECT @Messagenum = 4
            GOTO error_handler
        END

    if @StartTrans = 0
        begin transaction @MyName

    exec dbo.cfg_Copy_Employer @SourceSvrID, @DestSvrID, @SourceID, @DestName, @DestFedID, @DestUniqKey, @AuditLogonID, @NewEmployersID output, @JobNumber output, @Message output, @RetVal output
 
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


    Set @DestID = @NewEmployersID


    exec dbo.cfg_Copy_DepRelation @SourceSvrID, @DestSvrID, @SourceID, @DestID, @EmployerKey, @AuditLogonID, 1, @JobNumber output, @Message output, @RetVal output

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


    exec dbo.cfg_Copy_CustomMsg @SourceSvrID, @DestSvrID, @SourceID, @DestID, null, null, @AuditLogonID, @JobNumber output, @Message output, @RetVal output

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

    exec dbo.cfg_Copy_Email @SourceSvrID, @DestSvrID, @SourceID, @DestID, null, @AuditLogonID, @JobNumber output, @Message output, @RetVal output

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

    exec dbo.cfg_Copy_Locations @SourceSvrID, @DestSvrID, @SourceID, @DestID, null, @EmployerKey, @AuditLogonID, @JobNumber output, @Message output, @RetVal output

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

    exec dbo.cfg_Copy_DynamicCols  @SourceSvrID, @DestSvrID, @SourceID, @DestID, @EmployerKey, @AuditLogonID, @JobNumber output, @Message output, @RetVal output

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

    exec dbo.cfg_Copy_Features @SourceSvrID, @DestSvrID, @SourceID, @DestID, @EmployerKey, @AuditLogonID, 0, 0, 1, @JobNumber output, @Message output, @RetVal output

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

    exec dbo.cfg_Copy_Classes @SourceSvrID, @DestSvrID, @SourceID, @DestID, @EmployerKey, @AuditLogonID, null, @JobNumber output, @Message output, @RetVal output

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

    exec dbo.cfg_Copy_Event @SourceSvrID, @DestSvrID, @SourceID, @DestID, @EmployerKey, @AuditLogonID, @JobNumber output, @Message output, @RetVal output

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

    exec dbo.cfg_CopyProductWrapper @SourceSvrID, @DestSvrID, @SourceID, @DestID, @EmployerKey, @AuditLogonID, null, 0, null, @JobNumber output, @Message output, @RetVal output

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

    exec dbo.cfg_Copy_Payroll @SourceSvrID, @DestSvrID, @SourceID, @DestID, @EmployerKey, @AuditLogonID, 0, @JobNumber output, @Message output, @RetVal output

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
    
    exec dbo.cfg_Copy_Reports  @SourceSvrID, @DestSvrID, @SourceID, @DestID, null, @EmployerKey, @AuditLogonID, @JobNumber output, @Message output, @RetVal output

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

    exec dbo.cfg_Copy_StartHereMessage @SourceSvrID, @DestSvrID, @SourceID, @DestID, @AuditLogonID, @JobNumber output, @Message output, @RetVal output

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

    exec dbo.cfg_Copy_OEDefaults @SourceSvrID, @DestSvrID, @SourceID, @DestID, @EmployerKey, @AuditLogonID, @JobNumber output, @Message output, @RetVal output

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

    exec dbo.cfg_Copy_OEDefaultReplaceOpts @SourceSvrID, @DestSvrID, @SourceID, @DestID, @EmployerKey, @AuditLogonID, @JobNumber output, @Message output, @RetVal output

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

    exec dbo.cfg_Copy_OEEmployerPlanInfo @SourceSvrID, @DestSvrID, @SourceID, @DestID, @EmployerKey, @AuditLogonID, @JobNumber output, @Message output, @RetVal output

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

    if @TemplateFlag is not null

    begin
        set @cmd = N'' + 'update [' + @DestDB + '].[dbo].[Employers] set TemplateFlag = case @TemplateFlag when 1 then 1 else 0 end where EmployersID = @EmployersID '

        Set @paramdef = N'@TemplateFlag tinyint, @EmployersID int' 

        exec sp_ExecuteSQL @cmd, @paramdef, @TemplateFlag, @NewEmployersID

        set @Error = @@ERROR
        if @error <> 0
        begin
            set @status = 10
            goto error_handler
        end

    end

    /* completed ok */ 

    exec cfg_Copy_LogHeader 0, @MyName, @SourceSvrID, @DestSvrID, @SourceID, @NewEmployersID, @MyName , @MessageNum, 0, @AuditLogonID, @Jobnumber output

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

    if @Status=10   
    /* A status of 10 means SQL server reported an error.  Fetch the error description from the sysmessages table. */
    begin
    /* SQL Server internal (system) error : */
        exec cfg_Copy_LogHeader 1,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @NewEmployersID, @MyName , 1000, @Error, @AuditLogonID, @Jobnumber output
        if @Message is not null
            set @Message = @Message + ' ' + char(13)
        else 
            set @Message = ''

        set @Message = '' + @Message + (select CNFMessage from CNF_CopyMessages_Sys where CNFMessageType=1 AND CNFMessageNumber = 1000)

    end
    else 
    begin    
    /* business rule or logic violation : */ 
        exec cfg_Copy_LogHeader 1,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @NewEmployersID, @MyName , @MessageNum, 0, @AuditLogonID, @Jobnumber output
        if @Message is not null
            set @Message = @Message + ' ' + char(13)
        else 
            set @Message = ''

        set @Message = '' + @Message + (select CNFMessage from CNF_CopyMessages_SYS where CNFMessageType=1 AND CNFMessageNumber = @MessageNum)
    end
 
    set @RetVal=1
    

exit_stp:

    if @StartTrans = 0
    /* REINSERT log info after rollback */ 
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
