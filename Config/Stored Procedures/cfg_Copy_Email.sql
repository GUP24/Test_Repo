SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Copy_Email') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Copy_Email
GO

/********************************************************************

Name: cfg_Copy_Email

Date created: 06/21/2002

Function Description: Copy EmailTo records from one 
                        company to another
                           
Parameters: 

            SourceSvrID  int         Source Server ID in stp_S_CampusDatabaseName

            DestSvrID    int         Destination Server ID in stp_S_CampusDatabaseName

            SourceID     int         employer id to use as the source for reports to copy.

            DestID       int         destination employerid

            SourceEmail  int         optional Restrict copy to just this EmailID 

            AuditLogonID int     Value to fill the AuditLogonID field with. 

Modification History:
Date			Modified By		Description
1/9/2003  Yogesh 				Modifications to the Copy due to change in the data model for Email


********************************************************************/


create procedure dbo.cfg_Copy_Email  (
    @SourceSvrID int, 
    @DestSvrID int,
    @SourceID int , 
    @DestID int , 
    @EmailID int = null, 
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
DECLARE @cmd nvarchar(1000)


Declare @SourceEmailTemplateID int
Declare @NewEmailTemplateID int
Declare @TextCount int
Declare @cmd1 nvarchar(500)

DECLARE @paramdef nvarchar(127)

DECLARE @NewKey int

/* create some vars to stow each cursor row to copy */
declare @WrEmailId int
DECLARE @WrMailReminderDay int
DECLARE @WrEmailTestFlag tinyint

DECLARE @MessageNum int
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

IF (@SourceID IS NULL OR @SourceDB='' OR @DestDB='' OR @AuditLogonID IS NULL or (@SourceSvrID = @DestSvrID and @SourceID = @DestID) )
    BEGIN
        SELECT @Status = 1
        SET @Message = 'Invalid parameter(s)'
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
        SET @Messagenum = 2
        GOTO error_handler
   
      END

   Set @stmt=N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM  ['+ltrim(@DestDB)+'].dbo.[Employers] WHERE EmployersID=' + ltrim(@DestID) + ')' 	            
   Set @paramdef=N' @result int OUTPUT ' 
   EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

   IF @result IS NULL 
      BEGIN

        /* Either the source or destination employer does not exist */
        SELECT @Status = 1
        SET @Messagenum = 3
        GOTO error_handler
   
      END

   IF @EmailID IS NOT NULL
      BEGIN 

         Set @stmt=N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM  ['+ltrim(@SourceDB)+'].dbo.[EmailTo] WHERE EmployersID=' + ltrim(@SourceID) + ' AND EmailID=' + ltrim(@EmailID) + ')'	            
         Set @paramdef=N' @result int OUTPUT ' 
         EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

         IF @result IS NULL 
            BEGIN

              SELECT @Status = 1
              SET @Messagenum = 7
              GOTO error_handler
   
            END
      END
	/** Changes to this code based on the new table design**/
	
	Set @cmd = ' Declare Csr_EmailCnfgCopy Cursor For Select EmailTemplateID from ['+ltrim(@SourceDB)+'].[dbo].[EmailTemplates] Where EmployersID = '+ltrim(@SourceID)
	Exec (@cmd)
	
	If @@Error != 0
		BEGIN
		  SET @Messagenum = 1000
		  GOTO error_handler
		END	
	
	Open Csr_EmailCnfgCopy
	Fetch Next from Csr_EmailCnfgCopy into @SourceEmailTemplateID
	
	While @@Fetch_Status = 0
		BEGIN
			Set @cmd = N' Select @NewEmailTemplateID  = isnull(max(EmailTemplateID),0) + 1 from ['+ltrim(@DestDB)+'].[dbo].[EmailTemplates] '
			Set @paramdef = N' @NewEmailTemplateID int Output '
			Exec sp_executesql @cmd1,@paramdef,@NewEmailTemplateID Output
			
			If @NewEmailTemplateID > 0
				BEGIN
					Set @cmd = N''+' Insert into ['+ltrim(@DestDB)+'].[dbo].[EmailTemplates] (EmailTemplateID,EmployersID,eeEmailTypesID,Subject,MailReminderDay,EmailTestFlag,AuditLogonID)
						Select  '+ltrim(@NewEmailTemplateID)+','+ltrim(@DestID)+',eeEmailTypesID,Subject,MainReminderDay,EmailTestFlag,'+ltrim(@AuditLogonID)+'
						from ['+ltrim(@SourceDB)+'].[dbo].[EmailTemplates] Where EmailTemplateID = '+ltrim(@SourceEmailTemplateID)
						
					 EXEC sp_executeSQL @cmd

					 /* Check for an error */
					 SELECT @Error = @@Error
					 IF ( @Error<>0 )
					 BEGIN
						  SELECT @Status=10
						  GOTO error_handler
					 END
		
					Set @cmd = N''+' Select @TextCount  = count(*) from ['+ltrim(@SourceDB)+'].[dbo].[EmailTemplateText]  Where EmailTemplateID = '+ltrim(@SourceEmailTemplateID)
					Set @paramdef = N' @TextCount int Output '
					Exec sp_executesql @cmd,@paramdef,@TextCount Output
					
					If @TextCount > 0
						BEGIN
							Set @cmd = N''+' Insert into ['+ltrim(@DestDB)+'].[dbo].[EmailTemplateText] (EmailTemplateID,OrderNum,EmployersID,EmailText,AuditLogonID)
							Select '+ltrim(@NewEmailTemplateID)+',OrderNum,'+ltrim(@DestID)+',EmailText,'+ltrim(@AuditLogonID)+' from ['+ltrim(@SourceDB)+'].[dbo].[EmailTemplateText]
							Where EmailTemplateID = '+ltrim(@SourceEmailTemplateID)

							 EXEC sp_executeSQL @cmd

							 /* Check for an error */
							 SELECT @Error = @@Error
							 IF ( @Error<>0 )
							 BEGIN
								  SELECT @Status=10
								  GOTO error_handler
							 END
							 
							 Set @cmd = N''+' Insert into '+ltrim(@DestDB)+'.dbo.EmailTemplateParameters(EmailTemplateID,eeEmailParametersID,EmployerKey,AuditLogonID)
							 Select '+ltrim(@NewEmailTemplateID)+',eeEmailParametersID,EmployerKey,'+ltrim(@AuditLogonID)+' from '+ltrim(@SourceDB)+'.dbo.EmailTemplateParameters Where
							 EmailTemplateID = '+ltrim(@SourceEmailTemplateID)
							 

							 EXEC sp_executeSQL @cmd

							 /* Check for an error */
							 SELECT @Error = @@Error
							 IF ( @Error<>0 )
							 BEGIN
								  SELECT @Status=10
								  GOTO error_handler
							 END
						END
					
					
				END			
				Fetch Next from Csr_EmailCnfgCopy into @SourceEmailTemplateID
		END
	
	Close Csr_EmailCnfgCopy
	Deallocate Csr_EmailCnfgCopy
	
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

	if CURSOR_STATUS('global','Csr_EmailCnfgCopy') <> -3
		deallocate Csr_EmailCnfgCopy
		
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
Grant Execute on cfg_Copy_Email to configuser
GO
 

