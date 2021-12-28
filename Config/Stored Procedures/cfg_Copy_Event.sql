SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Copy_Event') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Copy_Event
GO

/********************************************************************

Name: cfg_Copy_Event

Author: Ron Phillips

Date created: 06/05/2002

Function Description: Copy Employer events from one 
                        company to another
                           
Parameters: 

            SourceSvrID  int         Source Server ID in stp_S_CampusDatabaseName
            DestSvrID    int         Destination Server ID in stp_S_CampusDatabaseName
            SourceID     int         employer id to use as the source for reports to copy.
            DestID       int         destination employerid
            Employerkey  varchar(30) used by outside processing programs. 
            AuditLogonID int     Value to fill the AuditLogonID field with. 

Modification History:
Date			Modified By		Description
<<none>>     					


********************************************************************/


create procedure dbo.cfg_Copy_Event  (
    @SourceSvrID int, 
    @DestSvrID int,
    @SourceID int , 
    @DestID int , 
    @EmployerKey varchar(30) = null,
    @AuditLogonID int,
    @JobNumber int output,
    @Message nvarchar(255) output, 
    @RetVal tinyint OUTPUT
)

WITH ENCRYPTION 
As

DECLARE @Error int

DECLARE @status int
DECLARE @Result int
DECLARE @SourceDB varchar(160)
DECLARE @DestDB varchar(160)
DECLARE @stmt nvarchar(750)

DECLARE @paramdef nvarchar(127)
DECLARE @cmd nvarchar(1000)

DECLARE @MessageNum int
DECLARE @Myname varchar(50)

declare @StartTrans int

    SET NOCOUNT ON
    
    set @StartTrans = @@TRANCOUNT

    SET @MyName = Object_Name(@@ProcID)
    SET @status=0

    /* resolve the serverids to database names */
    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@SourceSvrID, @CampDBName=@SourceDB OUTPUT

    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@DestSvrID, @CampDBName=@DestDB OUTPUT

    if @StartTrans = 0
        begin transaction @MyName

    IF (@SourceID IS NULL OR @SourceDB='' OR @DestDB='' OR @AuditLogonID IS NULL ) 
    BEGIN
        SELECT @Status = 1
        SELECT @Messagenum = 4
        GOTO error_handler
    END

   /* Make sure the employers exist  */

   Set @stmt=N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM ['+ltrim(@SourceDB)+'].dbo.[Employers] WHERE EmployersID=' + ltrim(@SourceID) + ')' 	            
   Set @paramdef=N' @result int OUTPUT ' 
   EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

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

   IF @result IS NULL 
      BEGIN

        /* Either the source or destination employer does not exist */
        SELECT @Status = 1
        SELECT @Messagenum = 3
        GOTO error_handler
   
      END

   /* build a select statement for what we want to copy from */    
    Set @Cmd = N'' + 'insert into [' + ltrim(@DestDB) + '].[dbo].[EmployersEvents] (eeEventsID, EmployersID, EmployersEventName, BenDepFlag, ASPPage, NavigationBarLabel, CertificationName, GracePeriod, GraceGoneMessage, ProofRequired, COBRAFlag, AuditLogonID) '
                   + 'select eeEventsID, '
                   + ltrim(@DestID) + ' as EmployersID, '
                   + 'EmployersEventName, BenDepFlag, ASPPage, NavigationBarLabel, CertificationName, GracePeriod, GraceGoneMessage, ProofRequired, COBRAFlag, '
                   + ltrim(@AuditLogonID) + ' as AuditLogonID '
                   + 'from [' + @SourceDB + '].[dbo].[EmployersEvents] where EmployersID=' + ltrim(@SourceID) + ' and '
                   + 'eeEventsID not in ( '
                   + 'select eeEventsID from [' + ltrim(@DestDB) + '].[dbo].[EmployersEvents] where EmployersID=' + ltrim(@DestID) + ') '

   EXEC sp_executesql @cmd


   /* Check for an error */
   SELECT @Error = @@Error
   IF ( @Error<>0 )
      BEGIN
         SELECT @Status=10
         GOTO error_handler
      END
       
    /* completed ok */ 
    exec cfg_Copy_LogHeader 0, @MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName, 0, 0, @AuditLogonID, @Jobnumber output

    if @StartTrans = 0
        commit transaction @MyName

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

