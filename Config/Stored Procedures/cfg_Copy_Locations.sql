SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/********************************************************************

Name: cfg_Copy_Locations

Author: Ron Phillips

Date created: 06/21/2002

Function Description: Copy EmployersLocations from one 
                        company to another
                           
Parameters: 

            SourceSvrID  int         Source Server ID in stp_S_CampusDatabaseName
            DestSvrID    int         Destination Server ID in stp_S_CampusDatabaseName
            SourceID     int         employer id to use as the source for reports to copy.
            DestID       int         destination employerid
            LocationID   int         Optional location ID to copy
            Employerkey  varchar(30) used by outside processing programs. 
            AuditLogonID int     Value to fill the AuditLogonID field with. 

Modification History:
Date			Modified By		Description
<<none>>     					
8/11/2005		yogesh			Added the FastAppLocationFlag as part of release 6.6

********************************************************************/


create procedure stage.cfg_Copy_Locations  (
    @SourceSvrID   int, 
    @DestSvrID     int,
    @SourceID      int , 
    @DestID        int , 
    @LocationID    int = null,
    @EmployerKey   varchar(30) = null,
    @AuditLogonID  int,
    @JobNumber     int           output,
    @Message       nvarchar(255) output, 
    @RetVal        tinyint       output
)

As

DECLARE @Error int

DECLARE @status int
DECLARE @Result int
DECLARE @SourceDB varchar(160)
DECLARE @DestDB varchar(160)
DECLARE @stmt nvarchar(750)
DECLARE @cmd nvarchar(2048)

DECLARE @paramdef nvarchar(127)

declare @EmployersLocationKey    int
declare @EmpLocationAdminKey     int

/* create some vars to stow each cursor row to copy */
declare @WrEmployersLocationID    int
declare @WrAdministrationID	int

DECLARE @MessageNum int
DECLARE @Myname varchar(50)

declare @SourceGroupID    int
declare @DestGroupID      int

declare @StartTrans       int
set @StartTrans = @@TRANCOUNT

SET @MyName = Object_Name(@@ProcID)

SET QUOTED_IDENTIFIER ON
SET NOCOUNT ON
SET @status=0

/* resolve the serverids to database names */
EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@SourceSvrID, @CampDBName=@SourceDB OUTPUT

EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@DestSvrID, @CampDBName=@DestDB OUTPUT

if @@TRANCOUNT = 0
    begin transaction @MyName
else
    save transaction @MyName

IF (@SourceID IS NULL OR @SourceDB='' OR @DestDB='' OR @AuditLogonID IS NULL ) 
    BEGIN
        SELECT @Status = 1
        SET @Message = 'Invalid parameter(s)'
        GOTO error_handler
    END

   /* Make sure the employers exist  */

   Set @stmt=N''+' (SELECT TOP 1 @result=EMPLOYERSID, @SourceGroupID=GroupEmployerID FROM ['+ltrim(@SourceDB)+'].dbo.[Employers] WHERE EmployersID=' + ltrim(@SourceID) + ')' 	            
   Set @paramdef=N' @result int OUTPUT, @SourceGroupID int output ' 
   EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT, @SourceGroupID output

   IF @Result IS NULL 
      BEGIN

        /* Either the source or destination employer does not exist */
        SELECT @Status = 1
        SET @Messagenum = 2
        GOTO error_handler
   
      END

   Set @stmt=N''+' (SELECT TOP 1 @result=EMPLOYERSID, @DestGroupID=GroupEmployerID FROM  ['+ltrim(@DestDB)+'].dbo.[Employers] WHERE EmployersID=' + ltrim(@DestID) + ')' 	            
   Set @paramdef=N' @result int OUTPUT, @DestGroupID int output ' 
   EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT, @DestGroupID output

   IF @result IS NULL 
      BEGIN

        /* Either the source or destination employer does not exist */
        SELECT @Status = 1
        SET @Messagenum = 3
        GOTO error_handler
   
      END

   /* open a cursor on the source to copy */    
    Set @cmd=N''+ 'DECLARE SUMCURSOR CURSOR FAST_FORWARD FOR SELECT EmployersLocationID FROM [' + @SourceDB + '].[dbo].[EmployersLocation] WHERE EmployersID=' + ltrim(@SourceID) + ' '

    if @LocationID is not null
        Set @Cmd = @cmd + ' and EmployersLocationID = ' + ltrim(@LocationID) + ' '

   EXEC sp_executeSQL @cmd

   /* Check for an error */
   SELECT @Error = @@Error
   IF ( @Error<>0 )
      BEGIN
         SELECT @Status=10
         GOTO error_handler
      END

   OPEN sumCursor

   FETCH NEXT FROM Sumcursor INTO @WrEmployersLocationID
       
   /* walk the cursor*/
   WHILE @@FETCH_STATUS = 0
      BEGIN  

        /* grab the highest EmployersLocationid to use as a key */
        Set @stmt=N''+' SET @result= (SELECT isnull(MAX(EMPLOYERSLOCATIONID), 0) + 1 As SomeKey FROM  ['+ltrim(@DestDB)+'].[dbo].[EmployersLocation] with(READUNCOMMITTED) )'
        Set @paramdef=N' @result int OUTPUT ' 
        EXEC sp_executesql @stmt, @paramdef, @EmployersLocationKey OUTPUT

         /* Check for an error */
        SELECT @Error = @@Error
        IF ( @Error<>0 )
        BEGIN
            SELECT @Status=10
            GOTO error_handler
        END

        /* Check to make sure this location name doesn't already exist for that employer */
        Set @stmt=N''+' SET @result= (SELECT TOP 1 D.EMPLOYERSID FROM  ['+ltrim(@DestDB)+'].dbo.[EmployersLocation] D inner join ['+ltrim(@SourceDB)+'].dbo.[EmployersLocation] S on ltrim(rtrim(upper(D.Name))) = ltrim(rtrim(upper(S.Name))) WHERE D.EmployersID=' + ltrim(@DestID) + ' and S.EmployersID=' + ltrim(@SourceID) + ' and S.EmployersLocationID = ' + ltrim(@WrEmployersLocationID)+ ' ) ' 	            
        Set @paramdef=N' @result int OUTPUT ' 
        EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

         /* Check for an error */
        SELECT @Error = @@Error
        IF ( @Error<>0 )
        BEGIN
            SELECT @Status=10
            GOTO error_handler
        END

        SET @cmd = N'' + 'INSERT INTO [' + ltrim(@DestDB) + '].dbo.[EmployersLocation] ( EmployersLocationID, EmployersID, Name, Address, Address2, City, State, Zip, County, Country, Phone, Fax, WEbsite, LocationFlag, AdminEmailID, AdminContactName, EmployerKey, AuditLogonID,FastAppLocationFlag ) select ' 
                       + ltrim(@EmployersLocationKey) + ' as EmployersLocationID, '
                       + ltrim(@DestID) + ' as EmployersID, '

        if @Result is not null
            set @Cmd = @Cmd + 'Name + ''_Copy'' as Name, '
        else
            set @Cmd = @Cmd + 'Name, '

        set @Cmd = @Cmd + 'Address, Address2, City, State, Zip, County, Country, Phone, Fax, WEbsite, LocationFlag, AdminEmailID, AdminContactName, '
                    
        if @EmployerKey is not null
        begin
            set @Cmd = @cmd + char(39) + @EmployerKey + char(39) + ' as EmployerKey, ' 
        end
        else
        begin
            set @Cmd = @Cmd + 'null as EmployerKey, ' 
        end

        set @cmd = @cmd + ltrim(@AuditLogonID) + ' as AuditLogonID,FastAppLocationFlag '
                        + 'from [' + @SourceDB + '].[dbo].[EmployersLocation] '
                        + 'where EmployersLocationID = ' + ltrim(@WrEmployersLocationID) + ' '

        EXEC sp_executesql @cmd

         /* Check for an error */
        SELECT @Error = @@Error
        IF ( @Error<>0 )
        BEGIN
            SELECT @Status=10
            GOTO error_handler
        END

        if @sourceGroupID = @DestGroupID and @SourceSvrID = @DestSvrID
        begin
            Set @cmd=N''+ 'DECLARE SumCursor2 CURSOR FAST_FORWARD FOR SELECT AdministrationID FROM [' + @SourceDB + '].[dbo].[EmpLocationAdmin] WHERE EmployersID=' + ltrim(@SourceID) + ' and EmployersLocationID = ' + ltrim(@WrEmployersLocationID) + ' '
            EXEC sp_executeSQL @cmd

            SELECT @Error = @@Error
            IF ( @Error<>0 )
            BEGIN
                SELECT @Status=10
                GOTO error_handler
            END

            OPEN SumCursor2

            fetch next from SumCursor2 into @WrAdministrationID

            while @@FETCH_STATUS = 0
            begin

                Set @stmt=N''+' SET @result= (SELECT isnull(MAX(EmpLocationAdminID), 0) + 1 As SomeKey FROM  ['+ltrim(@DestDB)+'].[dbo].[EmpLocationAdmin] with(READUNCOMMITTED) )'
                Set @paramdef=N' @result int OUTPUT ' 
                EXEC sp_executesql @stmt, @paramdef, @EmpLocationAdminKey OUTPUT

                SELECT @Error = @@Error
                IF ( @Error<>0 )
                BEGIN
                    SELECT @Status=10
                    GOTO error_handler
                END

                SET @cmd=N''+ 'insert into [' + ltrim(@DestDB) + '].[dbo].[EmpLocationAdmin] (EmpLocationAdminID, EmployersID,  EmployersLocationID, AdministrationID, EmployerKey, AuditLogonID) VALUES ( ' 
                + ltrim(@EmpLocationAdminKey) + ' , ' +
                + ltrim(@DestID) + ' , ' +
                + ltrim(@EmployersLocationKey) + ' , ' +
                + ltrim(@WrAdministrationID) + ' , '

                if @EmployerKey is not null
                    set @Cmd = @cmd + char(39) + @EmployerKey + char(39) + ', ' 
                else
                    set @Cmd = @Cmd + 'null , ' 

                set @cmd = @cmd + ltrim(@AuditLogonID) + ' )' + ''             

                EXEC sp_executesql @cmd 

                 /* Check for an error */
                SELECT @Error = @@Error
                IF ( @Error<>0 )
                BEGIN
                    SELECT @Status=10
                    GOTO error_handler
                END

                fetch next from SumCursor2 into @WrAdministrationID
            end

            deallocate SumCursor2
        end


        --MAP LOCATIONS
        IF (@JobNumber IS NOT NULL)
            insert into dbo.CNF_CopyAdditionalInfo (JobID, CNFTableKeysID, SourceID, DestinationID) values (@Jobnumber, 9, @WrEmployersLocationID, @EmployersLocationKey)
        
        FETCH NEXT FROM SumCursor INTO 
            @WrEmployersLocationID
      END

    DEALLOCATE sumCursor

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

    if CURSOR_STATUS('global', 'sumCursor2') <> -3
       deallocate sumCursor2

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

