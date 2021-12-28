SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Copy_Reports') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Copy_Reports
GO

/********************************************************************

Name: cfg_Copy_Reports

Author: Ron Phillips

Date created: 05/29/2002

Function Description: Two purposes 1. Copy all reports from one 
                                      company to another
                                   2. Copy one report within a company
  
Parameters: 

            SourceSvrID  int     Source Server ID in stp_S_CampusDatabaseName

            DestSvrID    int     Destination Server ID in stp_S_CampusDatabaseName

            SourceID     int     If AllOrOne=1, this is the employer id 
                                    to use as the source for reports to copy.
                                 If AllOrOne=0, this is the reportid that is 
                                    to be copied.

            DestID       int     If AllOrOne=1 this is the destination employerid
                                 If AllOrOne=0 this is ignored 

            AllOrOne     tinyint 1 = Copy All  0 = Copy one report   Default=All

            EmployerKey  varchar(30)     EmployerKey to use for external programs, 
                                 optional when copying AllOrOne = 0.

            AuditLogonID int     Value to fill the AuditLogonID field with. 

Modification History:
Date			Modified By		Description
<<none>>     					


********************************************************************/


create procedure dbo.cfg_Copy_Reports  (
    @SourceSvrID int, 
    @DestSvrID int,
    @SourceID int, 
    @DestID int, 
    @ReportsID int = null, 
    @EmployerKey varchar(30) =  null,
    @AuditLogonID int,
    @JobNumber int output,
    @Message nvarchar(255) output, 
    @RetVal tinyint OUTPUT
)

WITH ENCRYPTION 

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

    If @StartTrans = 0  -- Begins a Transaction onlyif the copy paycycle is not a part of the parent employer copy.
	BEGIN TRANSACTION  @MyName

    Set @cmd=N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM ['+ltrim(@SourceDB)+'].dbo.[Employers] WHERE EmployersID=' + ltrim(@SourceID) + ')' 	            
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
        /* Either the source or destination employer does not exist */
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
        /* Either the source or destination employer does not exist */
        SELECT @Status = 1
        SET @Messagenum = 3
        GOTO error_handler
    END

    if @ReportsID is not null
    begin
        /* make sure the source exists */
        Set @cmd=N''+' SET @result= (SELECT ReportsID FROM ['+ltrim(@SourceDB)+'].dbo.[Reports] WHERE ReportsID=' + ltrim(@ReportsID) + ')' 	            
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
            /* We are being asked to copy a report which does not exist. */
            SELECT @Status = 1
            SELECT @Messagenum = 11
            GOTO error_handler
        END
    end

	/* This Code has been added as it avoid any problems related to the GroupEmployerID being different from that of the Source Employer-- 09/04/2002 -- Yogesh P */
	Set @cmd = N''+' Select @GroupEmployerID = GroupEmployerID from ['+ltrim(@DestDB)+'].[dbo].[Employers] Where EmployersID = '+ltrim(@DestID)+''
	Set @paramdef = N' @GroupEmployerID int Output '
	Exec sp_executesql @cmd,@paramdef,@GroupEmployerID Output
	
    SET @cmd = N'' + 'INSERT INTO [' + @DestDB + '].[dbo].[ReportsDescriptions] (ReportsID, GroupEmployerID, EmployersID, ReportName, ReportPageTitle, ReportDescription, AuditLogonID) '
                   + 'select '
                   + 'RD.ReportsID, '
                   + ltrim(@GroupEmployerID)+' as GroupEmployerID, '
                   + ltrim(@DestID) + ' as EmployersID, '
                   + 'RD.ReportName, RD.ReportPageTitle, RD.ReportDescription, '
                   + ltrim(@AuditLogonID) + ' as AuditLogonID '
                   + 'from [' + @SourceDB + '].[dbo].[ReportsDescriptions] RD '
                   + 'inner join [' + @SourceDB + '].[dbo].[Reports] R on RD.ReportsID = R.ReportsID and R.ReportGenericSpecificFlag = 0 and R.GroupEmployerFlag = 0 '
                   + 'where RD.EmployersID=' + ltrim(@SourceID) + ' '
                   + 'and RD.ReportsID not in (select ReportsID from [' + @DestDB + '].[dbo].[ReportsDescriptions] where EmployersID = ' + ltrim(@DestID) + ' ) '
                   
                 /*This Code is Commented as there is no Column in the Reports table with EmployersID -- 09/04/2002 -- Yogesh P Bug Reported By Raymond*/
                   --+ 'and RD.ReportsID in (select ReportsID from [' + @DestDB + '].[dbo].[Reports] where EmployersID = ' + ltrim(@DestID) + ' ) '

    if @ReportsID is not null
        set @Cmd = @Cmd + 'and RD.ReportsID = ' + ltrim(@ReportsID) + ' '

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
            /* A status of 10 means SQL server reported an error.  Fetch the error description from the sysmessages table. */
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