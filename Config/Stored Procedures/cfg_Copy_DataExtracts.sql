SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Copy_DataExtracts') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Copy_DataExtracts
GO

/********************************************************************
Name: 		cfg_Copy_DataExtracts
Author: 	Carlis Knight
Date created: 	5/20/2004
Function Description: Two purposes 1. Copy all DataExtracts from one 
                                      company to another
                                   2. Copy one DataExtract within a company
Modification History:
Date			Modified By		Description


********************************************************************/
create procedure dbo.cfg_Copy_DataExtracts  (
    @SourceSvrID int, 
    @DestSvrID int,
    @SourceID int, 
    @DestID int, 
    @DataExtractsID int = null, 
    @AuditLogonID int,
    @JobNumber int output,
    @Message nvarchar(255) output, 
    @RetVal tinyint OUTPUT
)

As

DECLARE @Error int
DECLARE @NewKeyValue int
DECLARE @NewChildKeyValue int
DECLARE @EmployerID int
DECLARE @SourceDB varchar(160)
DECLARE @DestDB varchar(160)
DECLARE @cmd nvarchar(1024)
DECLARE @paramdef nvarchar(127)
DECLARE @result int
DECLARE @NewFileName nvarchar(100)
DECLARE @Monthpart char(2)
DECLARE @Daypart char(2)

DECLARE @RptName varchar(100)
DECLARE @RptFileName varchar(50)
DECLARE @DefaultTitle varchar(100)
DECLARE @RptDescrip varchar(1000)
DECLARE @RptID int
DECLARE @RptSpecific tinyint

DECLARE @status int
DECLARE @EmpUniqueKey int

DECLARE @GroupEmployerID int
DECLARE @MessageNum int
DECLARE @Myname varchar(50)
Declare @StartTrans int

    Set @StartTrans = @@TranCount
    SET @MyName = Object_Name(@@ProcID)
    SET @status=0
    set @MessageNum = 0

    SET NOCOUNT ON

    /* resolve the serverids to database names */
    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@SourceSvrID, @CampDBName=@SourceDB OUTPUT
    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@DestSvrID, @CampDBName=@DestDB OUTPUT

    SELECT @Status = 0

    IF (@SourceID = 0 OR @SourceDB='' OR @DestDB='' OR @AuditLogonID IS NULL OR @AuditLogonID=0 or @SourceID = @DestID) 
    BEGIN
        SELECT @Status = 1
        SELECT @Messagenum = 4
        GOTO error_handler
    END

    If @StartTrans = 0  
	BEGIN TRANSACTION  @MyName

    Set @cmd=N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM ['+ltrim(@SourceDB)+'].dbo.[Employers] 
				WHERE EmployersID=' + ltrim(@SourceID) + ')' 	            
    Set @paramdef=N' @result int OUTPUT ' 
    EXEC sp_executesql @cmd, @paramdef, @Result OUTPUT

    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

    IF @Result IS NULL 
    BEGIN
        /* The source employer does not exist */
        SELECT @Status = 1
        SET @Messagenum = 2
        GOTO error_handler
    END

    Set @cmd=N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM  ['+ltrim(@DestDB)+'].dbo.[Employers] WHERE EmployersID=' + ltrim(@DestID) + ')' 	            
    Set @paramdef=N' @result int OUTPUT ' 
    EXEC sp_executesql @cmd, @paramdef, @Result OUTPUT

    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

    IF @result IS NULL 
    BEGIN
        /* The destination employer does not exist */
        SELECT @Status = 1
        SET @Messagenum = 3
        GOTO error_handler
    END

    if @DataExtractsID is not null
      begin
        /* make sure the source exists */
        Set @cmd=N''+' SET @result= (SELECT DataExtractsID FROM ['+ltrim(@SourceDB)+'].dbo.[DataExtracts] WHERE DataExtractsID=' + ltrim(@DataExtractsID) + ')' 	            
        Set @paramdef=N' @result int OUTPUT ' 

        EXEC sp_executesql @cmd, @paramdef, @Result OUTPUT

        /* Check for an error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        IF @result IS NULL 
        BEGIN
            /* We are being asked to copy a DataExtract which does not exist. */
            SELECT @Status = 1
            SELECT @Messagenum = 11
            GOTO error_handler
        END
      end

    SET @cmd = N'' + 
		'INSERT INTO [' + @DestDB + '].[dbo].[DataExtractDescription] 
			(DataExtractsID, EmployersID, DataExtractName, Description, AuditLogonID) 
               	 Select ded.DataExtractsID,'+ ltrim(@DestID) +',ded.DataExtractName,ded.Description,'+ ltrim(@AuditLogonID) +'
		 From [' + @SourceDB + '].[dbo].[DataExtractDescription] ded
                 Where ded.EmployersID=' + ltrim(@SourceID) + ' and ded.DataExtractsID not in 
			(select DataExtractsID from [' + @DestDB + '].[dbo].[DataExtractsDescriptions] 
			where EmployersID = ' + ltrim(@DestID) + ' ) '

    if @DataExtractsID is not null
        set @Cmd = @Cmd + 'and ded.DataExtractsID = ' + ltrim(@DataExtractsID) 

    EXEC sp_executeSQL @cmd

    /* Check for an error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

/* completed ok */ 

    exec cfg_Copy_LogHeader 0, @MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName, @MessageNum, 0, @AuditLogonID, @JobNumber output

    If @StartTrans =  0 
        COMMIT TRANSACTION  @MyName

    if @Message is not null
        set @Message = @Message + ' ' + char(13)
    else 
        set @Message = ''

    set @Message= '' + @Message + (select CNFMessage from CNF_CopyMessages_Sys where CNFMessageType=1 AND CNFMessageNumber = @MessageNum)

    set @RetVal=0

    if @StartTrans = 0
        exec dbo.cfg_Copy_GetLoggedInfo @Jobnumber=@Jobnumber

return 

error_handler:

    if CURSOR_STATUS('global', 'Csr_ForFormulaValuesCostsCopy') <> -3 
       deallocate Csr_ForFormulaValuesCostsCopy

    if @StartTrans = 0
        ROLLBACK TRANSACTION  @MyName

 if @Status <> 0 
       begin     
            /* A status of 10 means SQL server DataExtracted an error.  Fetch the error description from the sysmessages table. */
            if @Status=10
               begin

                  /* SQL Server internal (system) errOR : */
                  exec dbo.cfg_Copy_LogHeader 1,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName , 1000, @Error, @AuditLogonID, @JobNumber Output
                  if @Message is not null
                     set @Message = @Message + ' ' + char(13)
                  else 
                     set @Message = ''

                  select @Message = @Message + (select CNFMessage from CNF_CopyMessages_Sys where CNFMessageType=1 AND CNFMessageNumber = 1000)

               end
            else 
               begin    
               /* business rule or logic violation : */ 

                  exec cfg_Copy_LogHeader 1,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName , @MessageNum, 0, @AuditLogonID, @JobNumber output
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
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO