SET QUOTED_IDENTIFIER OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[cfg_Copy_Payroll]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[cfg_Copy_Payroll]
GO

Create Procedure dbo.cfg_Copy_Payroll
    @SourceSvrID    int, 
    @DestSvrID      int,
    @SourceID       int, 
    @DestID  	    int,
    @EmployerKey varchar(30) = null,
    @AuditLogonID int,
    @CopyNextYear   tinyint = 0,
    @JobNumber      int    output,
    @Message        nvarchar(255) output, 
    @RetVal         tinyint       output
WITH ENCRYPTION
as

DECLARE @Error int

DECLARE @status int
DECLARE @Result int
DECLARE @SourceDB varchar(160)
DECLARE @DestDB varchar(160)
DECLARE @stmt nvarchar(750)
DECLARE @cmd nvarchar(1000)

DECLARE @paramdef nvarchar(127)

declare @PayCalendarTable nvarchar(30)
declare @PayCycleTable nvarchar(30)
Declare @SPayCycleID int
Declare @SPayCalendarID int

declare @NewPayCycleID int
declare @NewPayCalendarID int

Declare @PCPayrollSnapDate smalldatetime
Declare @PCPayrollFeedDate smalldatetime
Declare @PCPayYearDate smalldatetime
Declare @PCEmployerKey varchar(30)

Declare @MyName varchar(50)
Declare @StartTrans int
Declare @MessageNum int

declare @PartOfEmployerCopy          tinyint
declare @Stage                       tinyint
declare @LastStage                   tinyint

SET NOCOUNT ON

Set @StartTrans = @@TranCount
SET @MyName = Object_Name(@@ProcID)
Set @Status = 0

	-- basic information checking and gathering	
    If (@SourceSvrID is NULL OR @SourceSvrID = 0) OR (@DestSvrID is NULL OR @DestSvrID  = 0)
    BEGIN
        SELECT @Status = 1
	SET @MessageNum = 4
	GOTO error_handler
    END		

    If (@SourceID is NULL OR @SourceID = 0) OR (@DESTID IS NULL OR @DestID = 0)
    BEGIN
	SELECT @Status = 1
	SET @MessageNum = 2
	GOTO error_handler
    END

    Exec stp_S_CampusDatabaseName @SourceSvrID, @SourceDB Output
    Exec stp_S_CampusDatabaseName @DestSvrID, @DestDB Output
	
    If @StartTrans = 0 
	BEGIN TRANSACTION @MyName

   /* Make sure the employers exist  */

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

    /* work ot how many times to loop */
    if @CopyNextYear = 0
    begin

        exec @PartOfEmployerCopy = dbo.cfg_Copy_PartOfEmployerCopy @SourceID, @DestID, @JobNumber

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
            set @PayCalendarTable = N'' + 'NextYearPayCalendar'
            set @PayCycleTable    = N'' + 'NextYearPayCycle'
        end
        else
        begin
            set @PayCalendarTable = N'' + 'PayCalendar'
            set @PayCycleTable    = N'' + 'PayCycle'
        end	

        set @cmd  = 'declare sumCursor cursor fast_forward for Select PayCycleID from [' + @SourceDB + '].[dbo].[' + @PayCycleTable + '] Where EmployersID = '+ltrim(@SourceID)
	
        Exec sp_executeSQL @cmd

        /* Check for an error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        Open sumCursor

        Fetch Next from sumCursor into @SPayCycleID
	
        While @@Fetch_Status = 0
        BEGIN

            if @partOfEmployerCopy = 1 and @Stage = 1
            begin
                set @NewPayCycleID = (select DestinationID from dbo.CNF_CopyAdditionalInfo where JobID = @JobNumber  and CNFTableKeysID = 17 and SourceID = @SPayCycleID)
            end

            if not (@partOfEmployerCopy = 1 and @Stage = 1) or (@NewPayCycleID is null)
            begin

                Set @cmd = N'' + 'SET @result= (select max(MaxID) + 1 as MaxID from (select isnull(max(PayCycleID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[PayCycle] with (READUNCOMMITTED) union select isnull(max(PayCycleID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[NextYearPayCycle] with (READUNCOMMITTED) ) As MaxIDs)' + ''
	        Set @paramdef = N' @result int Output '
    	        Exec sp_executesql @cmd,@paramdef, @NewPayCycleID Output
			
                /* Check for an error */
                select @Error = @@ERROR
                if ( @Error<>0 )
                begin
                    select @Status=10
                    goto error_handler
                end

                if @JobNumber is not null
                    insert into dbo.CNF_CopyAdditionalInfo (JobID, CNFTableKeysID, SourceID, DestinationID) values (@Jobnumber, 17, @SPayCycleID, @NewPayCycleID)
            end

            Set @cmd = N'' + 'Insert into [' + @DestDB + '].[dbo].[' + @PayCycleTable + '] (PayCycleID, EmployersID, PayCycleName, NbofPayChecks,EmployerKey,AuditLogonID) '
                           + 'select '
                           + ltrim(@NewPayCycleID) + ' as PayCycleID, ' 
                           + ltrim(@DestID)+' as EmployerID, '
                           + 'PayCycleName, NbofPayChecks, '
	    		
            if @EmployerKey is not null
                set @Cmd = @Cmd + char(34) + @EmployerKey + char(34) + ' as EmployerID, '
            else
                set @Cmd = @Cmd + 'null EmployerID, '
    
            set @cmd = @cmd + ltrim(@AuditLogonID) + 'as AuditLogonID '
                            + 'from [' + @SourceDB + '].[dbo].[' + @PayCycleTable + '] Where PayCycleID = ' + ltrim(@SPayCycleID) + ' '

            Exec sp_executeSQL @cmd

            select @Error = @@ERROR
            if ( @Error<>0 )
            begin
                select @Status=10
                goto error_handler
            end
					
    	    Set @cmd = 'declare kidCursor cursor fast_forward for Select PayCalendarID from [' + @SourceDB + '].[dbo].[' + @PayCalendarTable + '] Where PayCycleID = '+ltrim(@SPayCycleID)
	    Exec sp_executeSQL @cmd

            select @Error = @@ERROR
            if ( @Error<>0 )
            begin
                select @Status=10
                goto error_handler
            end

            Open kidCursor

            Fetch NEXT FROM kidCursor into @SPayCalendarID
			
            While @@Fetch_Status = 0
            BEGIN

                if @partOfEmployerCopy = 1 and @Stage = 1
                begin
                    set @NewPayCalendarID = (select DestinationID from dbo.CNF_CopyAdditionalInfo where JobID = @JobNumber  and CNFTableKeysID = 18 and SourceID = @SPayCalendarID)
                end

                if not (@partOfEmployerCopy = 1 and @Stage = 1) or (@NewPayCycleID is null)
                begin

                    Set @cmd = N'' + 'SET @result = (select max(MaxID) + 1 as MaxID from (select isnull(max(PayCalendarID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[PayCalendar] with (READUNCOMMITTED) union select isnull(max(PayCalendarID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[NextYearPayCalendar] with (READUNCOMMITTED) ) As MaxIDs)' + ''
                    Set @paramdef = N' @result int Output '
                    Exec sp_executesql @cmd,@paramdef, @NewPayCalendarID Output

                    select @Error = @@ERROR
                    if ( @Error<>0 )
                    begin
                        select @Status=10
                        goto error_handler
                    end

                    if @JobNumber is not null
                        insert into dbo.CNF_CopyAdditionalInfo (JobID, CNFTableKeysID, SourceID, DestinationID) values (@Jobnumber, 18, @SPayCalendarID, @NewPayCalendarID)
                end
					/** Added EmployersID to the Statement **/
                Set @cmd = N'' + 'Insert into [' + @DestDB + '].[dbo].[' + @PayCalendarTable + '] ( PayCalendarID, PayCycleID, PayrollSnapDate, PayrollFeedDate, PayYearDate,EmployersID, EmployerKey, AuditLogonID) '
                               + 'select '
                               + ltrim(@NewPayCalendarID) + ' as PayCalendarID, '
                               + ltrim(@NewPayCycleID) + ' as PayCycleID, '
                               + 'PayrollSnapDate, PayrollFeedDate, PayYearDate,'+ltrim(@DestID)+','
    
                if @EmployerKey is not null
                    set @Cmd = @Cmd + char(34) + @EmployerKey + char(34) + ' as EmployerKey, '
                else
                    set @Cmd = @Cmd + 'null as EmployerKey, '
        
                set @cmd = @cmd + ltrim(@AuditLogonID) + 'as AuditLogonID '
                                + 'from [' + @SourceDB + '].[dbo].[' + @PayCalendarTable + '] Where PayCalendarID = ' + ltrim(@SPayCalendarID) + ' '
					
                Exec sp_executeSQL @cmd
                select @Error = @@ERROR
                if ( @Error<>0 )
                begin
                    select @Status=10
                    goto error_handler
                end

                Fetch NEXT FROM kidCursor into @SPayCalendarID
            END
	
	    Close kidCursor
            Deallocate kidCursor
			
            Fetch Next from sumCursor into @SPayCycleID
        END

        Close sumCursor
        Deallocate sumCursor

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
GO
Grant Execute on cfg_Copy_Payroll to configuser
GO
 
