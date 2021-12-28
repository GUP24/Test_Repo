SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************

Name: cfg_Copy_Features

Author: Ron Phillips

Date created: 06/10/2002

Function Description: Copy EmployersFeatures from one 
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
2/28/2003	yogesh	 the featuredescription field was removed from the feature insert statement
11/15/2004	yogesh		upgraded the stored procedure for 6.0	
********************************************************************/


create procedure stage.cfg_Copy_Features  (
    @SourceSvrID int, 
    @DestSvrID int,
    @SourceID int , 
    @DestID int , 
    @EmployerKey varchar(30) = null,
    @AuditLogonID int,
    @CopyPersonFeatures tinyint = 0,
    @CopySubFeatures tinyint = 0,
    @PartOfParentCopy    tinyint = 0,
    @JobNumber int output,
    @Message nvarchar(255) output, 
    @RetVal tinyint OUTPUT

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

DECLARE @NewKey int
declare @SourceGroupID int
declare @DestGroupID int

/* create some vars to stow each cursor row to copy */
DECLARE @WrEmpFeatureRecordID int

DECLARE @MessageNum int
DECLARE @Myname varchar(50)
declare @StartTrans int
    
    set @StartTrans = @@TRANCOUNT

    SET @MyName = Object_Name(@@ProcID)

    SET @status=0

    SET NOCOUNT ON

    /* resolve the serverids to database names */
    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@SourceSvrID, @CampDBName=@SourceDB OUTPUT

    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@DestSvrID, @CampDBName=@DestDB OUTPUT

    if @StartTrans = 0
        begin transaction @MyName

    IF (@SourceID IS NULL OR @SourceDB='' OR @DestDB='' OR @AuditLogonID IS NULL ) 
    BEGIN
        SELECT @Status = 1
        SET @Messagenum = 4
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



   /* build a select statement for what we want to copy from */    
   Set @Stmt = N'' + ' SELECT EmpFeatureRecordID FROM [' + @SourceDB + '].[dbo].[EmployersFeatures] as EF inner join [' + @SourceDB + '].[dbo].[eeFeatures] as eeEF on eeEF.eeFeaturesID = EF.eeFeaturesID'
                   + ' WHERE EmployersID=' + ltrim(@SourceID) + ' '

    if @PartOfParentCopy <> 1
    begin
        if @CopyPersonFeatures = 1 and @CopySubFeatures <> 1
            set @Stmt = @Stmt + 'and eeEF.CategoryID = 2'

        if @CopyPersonFeatures = 1 and (@CopySubFeatures = 1 and @SourceGroupID = @DestGroupID)
            set @Stmt = @Stmt + 'and ((eeEF.CategoryID = 2) or (eeEF.CategoryID = 3 and eeEF.FeatureBelongToID <> 0))'

        if @CopyPersonFeatures <> 1 and (@CopySubFeatures = 1 and @SourceGroupID = @DestGroupID)
            set @Stmt = @Stmt + 'and eeEF.CategoryID = 3 and eeEF.FeatureBelongToID <> 0'
    end

   /* open a cursor on the source to copy */    

   Set @cmd=N''+ 'DECLARE sumCursor CURSOR FAST_FORWARD FOR ' + @Stmt + ''
   EXEC sp_executeSQL @cmd

   /* Check for an error */
   SELECT @Error = @@Error
   IF ( @Error<>0 )
      BEGIN
         SELECT @Status=10
         GOTO error_handler
      END

   OPEN sumCursor

   FETCH NEXT FROM sumCursor INTO @WrEmpFeatureRecordID

   /* walk the cursor*/
   WHILE @@FETCH_STATUS = 0
   BEGIN  
  
       /* grab the highest optionsid to use as a key */
       Set @stmt=N''+' SET @result= (SELECT isnull(max(EMPFEATURERECORDID), 0) + 1 As SomeKey FROM  ['+ltrim(@DestDB)+'].dbo.[EmployersFeatures] with(READUNCOMMITTED) ) + 1'
       Set @paramdef=N' @result int OUTPUT ' 
       EXEC sp_executesql @stmt, @paramdef, @NewKey OUTPUT

       /* Check for an error */
       SELECT @Error = @@Error
       IF ( @Error<>0 )
       BEGIN
           SELECT @Status=10
           GOTO error_handler
       END

        /* get the values */
			/** 2/28/2003 START**/
       SET @cmd = N'' + 'INSERT INTO [' + ltrim(@DestDB) + '].dbo.[EmployersFeatures] ( EmpFeatureRecordID, EmployersID, eeFEaturesID, GroupEmployerID, EmployersFeaturesName, FeaturesDisplayOrder,EmployersShortFeatureName,
       				EmployerKey, AuditLogonID ) select ' 
                      + ltrim(@NewKey) + ' as EmpFeatureRecordID, ' 
                      + ltrim(@DestID) + ' as EmployersID, ' 
                      + 'eeFEaturesID, '+ltrim(@DestGroupID)+', EmployersFeaturesName, FeaturesDisplayOrder,EmployersShortFeatureName,  '
			/** 2/28/2003 END **/
       if @EmployerKey is not null
           set @cmd = @cmd + char(34) + @EmployerKey + char(34) + ' as EmployerKey, ' 
       else
           set @cmd = @cmd + 'null as EmployerKey, ' 

       set @Cmd = @Cmd + ltrim(@AuditLogonID) + ' as AuditLogonID '              
                       + 'from  [' + @SourceDB + '].[dbo].[EmployersFeatures] '
                       + 'where EmpFeatureRecordID = ' + ltrim(@WrEmpFeatureRecordID) + ' '

       EXEC sp_executesql @cmd

       /* Check for an error */
       SELECT @Error = @@Error
       IF ( @Error<>0 )
       BEGIN
           SELECT @Status=10
           GOTO error_handler
       END

       FETCH NEXT FROM sumCursor INTO @WrEmpFeatureRecordID
  
    END

DEALLOCATE sumCursor
SET @cmd=''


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
 

