SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************

Name: cfg_Copy_DepRelation

Author: Ron Phillips

Date created: 06/21/2002

Function Description: Copy EmployerDependentRelation from one 
                        company to another
                           
Parameters: 

            SourceSvrID      int         Source Server ID in stp_S_CampusDatabaseName
            DestSvrID        int         Destination Server ID in stp_S_CampusDatabaseName
            SourceID         int         employer id to use as the source for reports to copy.
            DestID           int         destination employerid
            Employerkey      varchar(30) used by outside processing programs. 
            AuditLogonID     int         Value to fill the AuditLogonID field with. 
            PartOfParentCopy tinyint     Flag to identify if this is part of a bigger copy

Modification History:
Date			Modified By		Description
<<none>>     					


********************************************************************/


create procedure stage.cfg_Copy_DepRelation  (
    @SourceSvrID         int, 
    @DestSvrID           int,
    @SourceID            int , 
    @DestID              int , 
    @EmployerKey         varchar(30) = null,
    @AuditLogonID        int,
    @PartOfParentCopy    tinyint = 0,
    @JobNumber           int           output,
    @Message             nvarchar(255) output, 
    @RetVal              tinyint       output
)

As

DECLARE @Error int

DECLARE @status int
DECLARE @Result int
DECLARE @SourceDB varchar(160)
DECLARE @DestDB varchar(160)
DECLARE @stmt nvarchar(750)
DECLARE @cmd nvarchar(1000)

DECLARE @paramdef nvarchar(127)

declare @DomesticPartnerFlag tinyint

/* create some vars to stow each cursor row to copy */
DECLARE @WrEEDependentRelationID int
DECLARE @WrRelationshipName varchar(50)

DECLARE @MessageNum int
DECLARE @Othernum int
DECLARE @Myname varchar(50)
declare @StartTrans int

set @StartTrans = @@TRANCOUNT
SET @MyName = Object_Name(@@ProcID)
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
        SET @Messagenum = 4
        GOTO error_handler
    END

   /* Make sure the employers exist  */

   Set @stmt=N''+' SET @result= (SELECT TOP 1 EmployersID FROM ['+ltrim(@SourceDB)+'].dbo.[Employers] WHERE EmployersID=' + ltrim(@SourceID) + ')' 	            
   Set @paramdef=N' @result int OUTPUT ' 
   EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

   IF @Result IS NULL 
      BEGIN

        /* Either the source or destination employer does not exist */
        SELECT @Status = 1
        SET @Messagenum = 2
        GOTO error_handler
   
      END

   Set @stmt=N''+' (SELECT TOP 1 @result=EmployersID, @DomesticPartnerFlag=DomesticPartnerFlag FROM  ['+ltrim(@DestDB)+'].dbo.[Employers] WHERE EmployersID=' + ltrim(@DestID) + ')' 	            
   Set @paramdef=N' @result int output, @DomesticPartnerFlag tinyint output ' 
   EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT, @DomesticPartnerFlag OUTPUT

   IF @result IS NULL 
      BEGIN

        SELECT @Status = 1
        SET @Messagenum = 3
        GOTO error_handler
   
      END
    
    SET @cmd = N'' + 'INSERT INTO [' + ltrim(@DestDB) + '].[dbo].[EmployerDependentRelation] ( eeDependentRelationID, RelationshipName, EmployersID, AuditLogonID, EmployerKey) select ' 
                   + 'EDR.eeDependentRelationID, '  
                   + 'EDR.RelationshipName, ' 
                   + ltrim(@DestID) + ' as EmployersID, ' 
                   + ltrim(@AuditLogonID) + ' as AuditLogonID, '

    if @EmployerKey is not null
        set @Cmd = @Cmd + char(34) + @EmployerKey + char(34) + ' as EmployerKey '
    else
        set @Cmd = @Cmd + 'null as EmployerKey '

    set @Cmd = @Cmd + 'from [' + @SourceDB + '].[dbo].[EmployerDependentRelation] EDR inner join [' + @SourceDB + '].[dbo].[eeDependentRelation] EEDR on EEDR.eeDependentRelationID = EDR.eeDependentRelationID '
                    + 'where EmployersID=' + ltrim(@SourceID) + ' '

    if @PartOfParentCopy = 0 and @DomesticPartnerFlag = 0
        set @Cmd = @Cmd + ' and EEDR.RelationType not in (3,5) '

    EXEC sp_executeSQL @cmd

    /* Check for an error */
    SELECT @Error = @@Error
    IF ( @Error<>0 )
    BEGIN
        SELECT @Status=10
        GOTO error_handler
    END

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

