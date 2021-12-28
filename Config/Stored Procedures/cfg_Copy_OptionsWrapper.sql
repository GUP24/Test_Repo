SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Copy_OptionsWrapper') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Copy_OptionsWrapper
GO

/********************************************************************

Name: dbo.cfg_Copy_OptionsWrapper

Author: Simon Shortman

Date created: 05/29/2002

Function Description: To copy Employer Product Options
                      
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

2/27/2003 Yogesh . Added the OptionLevels Copy to the Option Wrapper
3/4/2003		yogesh		Added DefaultCoverage and Billing Cycle and Rules to the Option Wrapper
********************************************************************/


create procedure dbo.cfg_Copy_OptionsWrapper  (
    @SourceSvrID    int, 
    @DestSvrID      int,
    @SourceID       int, 
    @DestID         int,
    @SourceProdID   int,
    @DestProdID     int,
    @EmployerKey    varchar(30) = null,
    @AuditLogonID   int,
    @SourceOptionID int = null, 
    @CopyNextYear   tinyint = 0,
    @NewOptionsID   int           output,
    @JobNumber      int           output,
    @Message        nvarchar(255) output, 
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
declare @DestOptionID                int

declare @WrCNFMessageNumber	     int
declare @WrCNFSysErrorMessage	     int
declare @WrCNFParam1Name             varchar(30)
declare @WrSourceOptionID            int
declare @WrCopyNextYear              int

declare @NotProcessedOption          tinyint
declare @DestinationID               int

declare @TableName                   nvarchar(30)
declare @Result                      int
declare @stmt                        nvarchar(1024)
declare @paramdef                    nvarchar(128)
declare @cmd                         nvarchar(2048)
declare @StartTrans                  int
declare @PartOfEmployerCopy          tinyint

set @StartTrans = @@TRANCOUNT

SET NOCOUNT ON

SET @MyName = Object_Name(@@ProcID)

SET @Status=0
Set @MessageNum = 0
    
    exec @PartOfEmployerCopy = dbo.cfg_Copy_PartOfEmployerCopy @SourceID, @DestID, @JobNumber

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
        begin transaction cfg_Copy_EmployerWrapper

   /* make sure the source exists */

   Set @stmt=N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM ['+ltrim(@SourceDB)+'].dbo.[Employers] WHERE EmployersID=' + ltrim(@SourceID) + ')' 	            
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

   Set @stmt=N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM  ['+ltrim(@DestDB)+'].dbo.[Employers] WHERE EmployersID=' + ltrim(@DestID) + ')' 	            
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
        SELECT @Messagenum = 4
        GOTO error_handler
   
   END

    if @PartOfEmployerCopy = 1
    begin
        Set @cmd=N''+ 'DECLARE optionCursor CURSOR FAST_FORWARD FOR '
                    + 'select '
                    + '    distinct AllOptions.OptionsID, '
                    + '    case '
                    + '        when NYO.OptionsID is not null and O.OptionsID is null then 1 '
                    + '        else 0 '
                    + '    end as CopyNextYear '
                    + 'from '
                    + '    (select OptionsID, ProductsID, EmployersID from [' + @SourceDB + ' ].[dbo].[Options] union select OptionsID, ProductsID, EmployersID from [' + @SourceDB + ' ].[dbo].[NextYearOptions]) as AllOptions '
                    + '         left outer join [' + @SourceDB + '].[dbo].[NextYearOptions] as NYO on AllOptions.OptionsID = NYO.OptionsID and AllOptions.ProductsID = NYO.ProductsID'
                    + '         left outer join [' + @SourceDB + '].[dbo].[Options] as O on AllOptions.OptionsID = O.OptionsID and AllOptions.ProductsID = O.ProductsID '
                    + 'where '
                    + '    AllOptions.EmployersID = ' + ltrim(@SourceID) + ' and '
                    + '    AllOptions.ProductsID = ' + ltrim(@SourceProdID) + ' '
                    + 'order by '
                    + '    AllOptions.OptionsID '

    end
    else
    begin
        if @CopyNextYear = 1
            set @TableName = N'' + 'NextYearOptions'
        else
            set @TableName = N'' + 'Options'

        Set @cmd=N''+ 'DECLARE optionCursor CURSOR FAST_FORWARD FOR select OptionsID, ' + ltrim(@CopyNextYear) + ' as CopyNextYear from [' + @SourceDB + ' ].[dbo].[' + @TableName + '] where EmployersID=' + ltrim(@SourceID) + ' and ProductsID= ' + ltrim(@SourceProdID) + ' '

        if @SourceOptionID is not null
            set @Cmd = @Cmd + 'and OptionsID = ' + ltrim(@SourceOptionID)
    end

    exec sp_executeSQL @Cmd
    /* Check for an error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

    open optionCursor

    fetch next from optionCursor into @WrSourceOptionID, @WrCopyNextYear

    set @NotProcessedOption = 1

    while @@FETCH_STATUS = 0
    begin

        exec dbo.cfg_Copy_Options @SourceSvrID, @DestSvrID, @SourceID, @DestID, @SourceProdID, @DestProdID, @WrSourceOptionID, @AuditLogonID, @EmployerKey, @WrCopyNextYear, @NewOptionsID output, @JobNumber output, @Message output, @RetVal output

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

        Set @DestOptionID = @NewOptionsID

        exec dbo.cfg_Copy_Coverage @SourceSvrID, @DestSvrID, @SourceID, @DestID, @WrSourceOptionID, @DestOptionID, null, @EmployerKey, @AuditLogonID, @WrCopyNextYear, @JobNumber output, @Message output, @RetVal output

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
				/** 2/27/2003 START**/
				
				exec dbo.stp_Copy_OptionsLevels @SourceSvrID, @DestSvrID, @SourceID, @DestID, @AuditLogonID, @SourceProdID, @WrSourceOptionID,
				@DestProdID,@DestOptionID, @PartofEmployerCopy,@WrCopyNextYear,@JobNumber output, @Message output, @RetVal output
				
				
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
				
				/** 2/27/2003 END**/
				
				/** 3/4/2003 START **/
				
				exec dbo.stp_Copy_BillingCycle @SourceSvrID,@DestSvrID,@SourceID,@DestID,@SourceProdID,@WrSourceOptionID,
				@DestProdID,@DestOptionID,@AuditLogonID,@PartofEmployerCopy,@JobNumber output,@Message output,@RetVal output
				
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
				
				exec dbo.stp_Copy_DefaultCoverage @SourceSvrID,@DestSvrID,@SourceID,@DestID,@SourceProdID,@WrSourceOptionID,
				@DestProdID,@DestOptionID,@AuditLogonID,@PartofEmployerCopy,@WrCopyNextYear,@JobNumber output,@Message output,@RetVal output
				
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
				
				/** 3/4/2003 END **/
        fetch next from optionCursor into @WrSourceOptionID, @WrCopyNextYear

        Set @NotProcessedOption = 0
    end

    close optionCursor
    deallocate optionCursor

    /* completed ok */ 

    exec cfg_Copy_LogHeader 0,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName , @NotProcessedOption, 0, @AuditLogonID, @Jobnumber output

    if @Message is not null
        set @Message = @Message + ' ' + char(13)
    else 
        set @Message = ''

    set @Message= '' + @Message + (select CNFMessage from CNF_CopyMessages_Sys where CNFMessageType=1 AND CNFMessageNumber = 0)

    if @startTrans = 0
        commit transaction cfg_Copy_EmployerWrapper

    set @RetVal=0

    if @StartTrans = 0
        exec dbo.cfg_Copy_GetLoggedInfo @Jobnumber=@Jobnumber
return 

error_handler:

    if CURSOR_STATUS('global', 'optionCursor') <> -3
       deallocate optionCursor
     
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
    /* REINSERT log info after rollback */ 
    begin
        set @Cmd=N''+ 'declare LogCursor cursor static for select CNFMessageNumber, CNFSysErrorMessage, CNFParam1Name from [dbo].[CNF_CopyLogMessages] with (READUNCOMMITTED) where CNFCopyJobLogID=' + ltrim(@JobNumber) + ' order by CNFSequence ASC '
        exec sp_executesql @Cmd

        if @@Error = 0
        begin
            open LogCursor

            fetch first from LogCursor into @WrCNFMessageNumber, @WrCNFSysErrorMessage, @WrCNFParam1Name

            rollback transaction cfg_Copy_EmployerWrapper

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
Grant Execute on cfg_Copy_OptionsWrapper to configuser
GO
 
