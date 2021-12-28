SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[cfg_Copy_StartHereMessage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[cfg_Copy_StartHereMessage]
GO
Create Procedure dbo.cfg_Copy_StartHereMessage
    @SourceSvrID    int, 
    @DestSvrID      int,
    @SourceID       int, 
    @DestID 	    int,
    @AuditLogonID   int,
    @JobNumber      int    output,
    @Message        nvarchar(255) output, 
    @RetVal         tinyint       output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 7/18/2002
	Created By			: Yogesh P
	Description			: This Procedure copies all the StartHereMessages from the Source Employer to the Destination Employer. This procedure does 
								not allow an individual Message Copy. It can either be invoked for a specific Employer or as a part of the Complete Employer Copy.

	Modification Date	:
	Modified By			:
	Description			:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @SourceDB varchar(50)
Declare @DestDB varchar(50)
Declare @cmd nvarchar(1000)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)

Declare @NewCustomizeMessageID int
Declare @CustomizeMessageID int
Declare @DestMessageCount int

Declare @MyName varchar(50)
Declare @StartTrans int
Declare @MessageNum int
Declare @Result int
Declare @Status int
Declare @Error int

    Set @StartTrans = @@TranCount
    SET @MyName = Object_Name(@@ProcID)
    Set @MessageNum = 0

    SET NOCOUNT ON    

    Exec stp_S_CampusDatabaseName @SourceSvrID, @SourceDB Output
    Exec stp_S_CampusDatabaseName @DestSvrID, @DestDB Output

    If @StartTrans = 0 
	BEGIN TRANSACTION @MyName

    -- basic information checking and gathering	
    If (@SourceSvrID is NULL OR @SourceSvrID = 0) OR (@DestSvrID is NULL OR @DestSvrID  = 0)
    BEGIN
	SELECT @Status = 1
	SET @MessageNum = 4
	GOTO error_handler
    END		

    If (@SourceID is NULL OR @SourceID = 0) OR (@DESTID IS NULL OR @DestID = 0) or (@SourceID = @DestID)
    BEGIN
	SELECT @Status = 1
	SET @MessageNum = 2
	GOTO error_handler
    END

    set @cmd1 = N'' + 'Select @Result = count(*) from ['+ltrim(@SourceDB)+'].[dbo].[Employers] Where EmployersID = '+ltrim(@SourceID)+''
    Set @paramdef = N'' + ' @Result int Output '
    Exec sp_executesql @cmd1,@paramdef,@Result Output

    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

    If @Result is NULL OR @Result = 0
    BEGIN
        SET @Status = 1
	SET @MessageNum = 2
        GOTO error_handler
    END

    Set @cmd1 = N'' + ' Select @Result = count(*) from '+ltrim(@DestDB)+'.dbo.Employers Where EmployersID = '+ltrim(@DestID)+''
    Set @paramdef = N'' + ' @Result int Output '
    Exec sp_executesql @cmd1,@paramdef,@Result Output

    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

    If @Result is NULL OR @Result = 0
    BEGIN
	SET @Status = 1
	SET @MessageNum = 14
        GOTO error_handler
    END

    Set @cmd1 = N''+' Select @DestMessageCount  = count(*) from '+ltrim(@DestDB)+'.dbo.StartHereCustomizeMessage Where EmployersID = '+ltrim(@DestID)+''
    Set @paramdef = N'' + ' @DestMessageCount int Output '
    Exec sp_executesql @cmd1,@paramdef,@DestMessageCount Output
	
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

    If @DestMessageCount > 0
    begin
	set @MessageNum = 1
    end 
    else
    begin

	Set @cmd = N'' + 'Declare Csr_ForStartHereMessageCopy CURSOR FAST_FORWARD FOR Select CustomizeMessageID from '+ltrim(@SourceDB)+'.dbo.StartHereCustomizeMessage Where EmployersID = '+ltrim(@SourceID)
	Exec sp_executeSQL @cmd

        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

	Open Csr_ForStartHereMessageCopy
	
	Fetch Next from Csr_ForStartHereMessageCopy into @CustomizeMessageID
	
        While @@Fetch_Status = 0
        BEGIN

            Set @cmd1 = N''+' Select @NewCustomizeMessageID = max(isnull(CustomizeMessageID,0)) + 1 from '+ltrim(@DestDB)+'.dbo.StartHereCustomizeMessage with(READUNCOMMITTED)' + ' '
	    Set @paramdef = N'' + '@NewCustomizeMessageID int Output '
            Exec sp_executesql @cmd1,@paramdef, @NewCustomizeMessageID Output
    
            select @Error = @@ERROR
            if ( @Error<>0 )
            begin
                select @Status=10
                goto error_handler
            end

            Set @cmd = N'' + 'insert into [' + @DestDB + '].[dbo].[StartHereCustomizeMessage] (CustomizeMessageID, eeStartHereMessageID, EmployersID, CustomizeMessage, AuditLogonID) ' 
                           + 'select '
                           + ltrim(@NewCustomizeMessageID) + ' as CustomizeMessageID, '
                           + 'eeStartHereMessageID, '
                           + ltrim(@DestID) + ' as EmployersID, '
                           + 'CustomizeMessage, '
		           + ltrim(@AuditLogonID) + ' as AuditLogonID '
                           + 'from [' + @SourceDB + '].[dbo].[StartHereCustomizeMessage] Where CustomizeMessageID = ' + ltrim(@CustomizeMessageID) + ' '

            Exec sp_executeSQL @cmd

            select @Error = @@ERROR
            if ( @Error<>0 )
            begin
                select @Status=10
                goto error_handler
            end
			
    	    Fetch Next from Csr_ForStartHereMessageCopy into @CustomizeMessageID
           
        END
	
        Close Csr_ForStartHereMessageCopy
        Deallocate Csr_ForStartHereMessageCopy
    END

    exec cfg_Copy_LogHeader 0,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName, @MessageNum, 0, @AuditLogonID, @JobNumber output

    If @StartTrans =  0 
	COMMIT TRANSACTION @MyName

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

    if CURSOR_STATUS('global', 'Csr_ForStartHereMessageCopy') <> -3 
       deallocate Csr_ForStartHereMessageCopy

    if @StartTrans = 0
        rollback transaction @MyName

     if @Status <> 0 
       begin     
            /* A status of 10 means SQL server reported an error.  Fetch the error description from the sysmessages table. */
            if @Status=10
               begin

                  /* SQL Server internal (system) errOR : */
                  exec dbo.cfg_Copy_LogHeader 1,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName , 1000, @Error, @AuditLogonID, @JobNumber Output
                  if @Message is not null
                     set @Message = @Message + ' ' + char(13)
                  else 
                     set @Message = ''

                  set @Message = @Message + (select CNFMessage from CNF_CopyMessages_Sys where CNFMessageType=1 AND CNFMessageNumber = 1000)

               end
            else 
               begin    
               /* business rule or logic violation : */ 

                  exec cfg_Copy_LogHeader 1,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName , @MessageNum, 0, @AuditLogonID, @JobNumber output
                  if @Message is not null
                     set @Message = @Message + ' ' + char(13)
                  else 
                     set @Message = ''

                  set @Message = @Message + (select CNFMessage from CNF_CopyMessages_SYS where CNFMessageType=1 AND CNFMessageNumber = @MessageNum)
               end
        end 
 
 	set @RetVal=1

    if @StartTrans = 0
        exec dbo.cfg_Copy_GetLoggedInfo @Jobnumber=@Jobnumber

return 

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

