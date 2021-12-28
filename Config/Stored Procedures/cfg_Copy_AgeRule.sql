SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Copy_AgeRule') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Copy_AgeRule
GO

/********************************************************************

Name: cfg_Copy_AgeRule

Author: Ron Phillips

Date created: 06/14/2002

Function Description: Copy Employer Wait rules from one 
                        company to another
                           
Parameters: 

       SourceSvrID  int         Source Server ID in stp_S_CampusDatabaseName
       DestSvrID    int         Destination Server ID in stp_S_CampusDatabaseName
       SourceID     int         employer id to use as the source for reports to copy.
       DestID       int         destination employerid
       SourceAgeReduceID int      optional  limit copy to just this age rule ID
       SourceProdID int         optional Limit copy to just this product
       DestProdID   int         optional. Destination product id If SourceProdID is supplied this is mandatory.      
       EmployerKey  varchar(30) optional. Used by outside programs
       AuditLogonID int     Value to fill the AuditLogonID field with. 

Modification History:
Date			Modified By		Description
2/27/2004		yogesh			added new field as a part of the 5.5 release : AgeRuleTypeFlag     					


********************************************************************/


create procedure dbo.cfg_Copy_AgeRule  (
    @SourceSvrID int, 
    @DestSvrID int,
    @SourceID int , 
    @DestID int , 
    @SourceProdID int,
    @DestProdID int,
    @SourceAgeReduceID int = null, 
    @AuditLogonID int,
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
DECLARE @NewKeyValue int

DECLARE @paramdef nvarchar(127)

DECLARE @OldKey int
DECLARE @NewChildKey int

DECLARE @cmd2 nvarchar(1000)

/* create some vars to stow each cursor row to copy */
DECLARE @WrAgeReduceRuleName varchar(50)
DECLARE @wrUseCovLevelFlag tinyint

DECLARE @WrAge int
DECLARE @WrPercentReduce float
DECLARE @WreeCoverageLevelsID int

DECLARE @MessageNum int

DECLARE @Myname varchar(50)
declare @StartTrans int

declare @PartOfEmployerCopy          tinyint

    
    set @StartTrans = @@TRANCOUNT

    SET NOCOUNT ON

    SET @MyName = Object_Name(@@ProcID)

    SET @status=0

    exec @PartOfEmployerCopy = dbo.cfg_Copy_PartOfEmployerCopy @SourceID, @DestID, @JobNumber

    /* resolve the serverids to database names */
    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@SourceSvrID, @CampDBName=@SourceDB OUTPUT

    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@DestSvrID, @CampDBName=@DestDB OUTPUT

    IF (@SourceDB='' OR @DestDB='' OR @AuditLogonID IS NULL OR @SourceID IS NULL OR @DestID is null or @SourceProdID IS NULL or @DestProdID IS NULL or (@SourceID = @DestID and @SourceProdID = @DestPRodID and @SourceSvrID = @DestSvrID and @SourceAgeReduceID is null)) 
    BEGIN
        SELECT @Status = 1
        SELECT @Messagenum = 4
        GOTO error_handler
    END

    if @StartTrans = 0
        begin transaction @MyName

   /* Make sure the employers exist  */

   Set @stmt=N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM ['+ltrim(@SourceDB)+'].dbo.[Employers] WHERE EmployersID=' + ltrim(@SourceID) + ')' 	            
   Set @paramdef=N' @result int OUTPUT ' 
   EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

   /* Check for an error */
    Select @Error = @@ERROR
    IF ( @Error<>0 )
    BEGIN
        SELECT @Status=10
        GOTO error_handler
    END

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
    Select @Error = @@ERROR
    IF ( @Error<>0 )
    BEGIN
        SELECT @Status=10
        GOTO error_handler
    END

   IF @result IS NULL 
      BEGIN

        /* Either the source or destination employer does not exist */
        SELECT @Status = 1
        SELECT @Messagenum = 3
        GOTO error_handler
   
      END

    Set @stmt=N''+' set @Result = (select distinct AllProducts.ProductsID from (select ProductsID, EmployersID from ['+ltrim(@SourceDB)+'].dbo.[Products] union select ProductsID, EmployersID from ['+ltrim(@SourceDB)+'].dbo.[NextYearProducts]) as AllProducts where AllProducts.ProductsID = ' + ltrim(@SourceProdID) + ' and AllProducts.EmployersID = ' + ltrim(@SourceID) + ' )'
    Set @paramdef=N' @result int OUTPUT' 
    EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

    /* Check for an error */
    Select @Error = @@ERROR
    IF ( @Error<>0 )
    BEGIN
        SELECT @Status=10
        GOTO error_handler
    END

    IF @result IS NULL 
    BEGIN
          /* rule id */
        SELECT @Status = 1
        SELECT @Messagenum = 9
        GOTO error_handler
    END   

    Set @stmt=N''+' set @Result = (select distinct AllProducts.ProductsID from (select ProductsID, EmployersID from ['+ltrim(@DestDB)+'].dbo.[Products] union select ProductsID, EmployersID from ['+ltrim(@DestDB)+'].dbo.[NextYearProducts]) as AllProducts where AllProducts.ProductsID = ' + ltrim(@DestProdID) + ' and AllProducts.EmployersID = ' + ltrim(@DestID) + ' )'
    Set @paramdef=N' @result int OUTPUT' 
    EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

   /* Check for an error */
    Select @Error = @@ERROR
    IF ( @Error<>0 )
    BEGIN
        SELECT @Status=10
        GOTO error_handler
    END

    IF @result IS NULL 
    BEGIN
          /* rule id */
        SELECT @Status = 1
        SELECT @Messagenum = 9
        GOTO error_handler
    END   

    IF @SourceAgeReduceID IS NOT NULL
    BEGIN
        Set @stmt=N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM ['+ltrim(@SourceDB)+'].dbo.[AgeReduceRules] WHERE EmployersID=' + ltrim(@SourceID) + ' AND AgeReduceRulesID=' + ltrim(@SourceAgeReduceID) + ')'
        Set @paramdef=N' @result int OUTPUT ' 
        EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

        /* Check for an error */
        Select @Error = @@ERROR
        IF ( @Error<>0 )
        BEGIN
            SELECT @Status=10
            GOTO error_handler
        END

        IF @result IS NULL 
        BEGIN
            /* rule id */
            SELECT @Status = 1
            SELECT @Messagenum = 6
            GOTO error_handler
        END   
    END

   /* build a select statement for what we want to copy from */    
   Set @Stmt = N'' + ' SELECT AgeReduceRulesID FROM [' + @SourceDB + '].[dbo].[AgeREduceRules] where ProductsID=' + ltrim(@SourceProdID) + ' ' 
    
   IF @SourceAgeREduceID IS NOT NULL
      BEGIN
         SET @Stmt = @Stmt + ' and AgeReduceRulesID=' + ltrim(@SourceAgeREduceID)  +   ' '
      END

   /* open a cursor on the source to copy */    

   Set @cmd=N''+ 'DECLARE sumCursor CURSOR SCROLL FOR ' + @Stmt + ''
   EXEC sp_executesql @cmd

   /* Check for an error */
   SELECT @Error = @@Error
   IF ( @Error<>0 )
      BEGIN
         SELECT @Status=10
         GOTO error_handler
      END

   OPEN sumCursor

   FETCH NEXT FROM sumCursor INTO @OldKey
       
   /* walk the cursor*/
   WHILE @@FETCH_STATUS = 0
      BEGIN  

         /* Get new id   */
         Set @stmt=N''+' SET @result= (SELECT isnull(Max(AGEREDUCERULESID), 0) + 1 As NewID FROM  ['+ltrim(@DestDB)+'].dbo.[AgeReduceRules] with (READUNCOMMITTED) )  ' + ''
         Set @paramdef=N' @result int OUTPUT ' 
         EXEC sp_executesql @stmt, @paramdef, @NewKeyValue OUTPUT

         Select @Error = @@ERROR
         IF ( @Error<>0 )
         BEGIN
             SELECT @Status=10
             GOTO error_handler
         END

         SET @cmd = N'' + 'INSERT INTO [' + ltrim(@DestDB) + '].dbo.[AgeReduceRules] ( AgeReduceRulesID, EmployersID, ProductsID, AgeReduceRuleName, UseCovLevelFlag, AuditLogonID ,RuleTypeFlag) select ' 
                        + ltrim(@NewKeyValue) +  ' as AgeReduceRulesID, ' 
                        + ltrim(@DestID) + ' as EmployersID, ' 
                        + ltrim(@DestProdID) +  ' as ProductsID, ' 

         if @SourceAgeREduceID is not null and @DestSvrID = @SourceSvrID and @DestID = @SourceID and @DestProdID = @SourceProdID
            set @Cmd = @Cmd + 'AgeReduceRuleName + ''''_Copy'''' as AgeReduceRuleName, '
         else 
            set @Cmd = @Cmd + 'AgeReduceRuleName, '

         set @cmd = @Cmd + 'UseCovLevelFlag, '
                         + ltrim(@AuditLogonID) + ' as AuditLogonID,RuleTypeFlag ' 
                         + 'from [' + @SourceDB + '].[dbo].[AgeREduceRules] '
                         + 'where AgeReduceRulesID = ' + ltrim(@OldKey) + ' '

         EXEC sp_executesql @cmd

         /* Check for an error */
            SELECT @Error = @@Error
            IF ( @Error<>0 )
               BEGIN
                  SELECT @Status=10
                  GOTO error_handler
               END

        if @JobNumber is not null
            insert into dbo.CNF_CopyAdditionalInfo (JobID, CNFTableKeysID, SourceID, DestinationID) values (@Jobnumber, 10, @OldKey, @NewKeyValue)

	/* insert the children */

        Set @cmd=N''+ 'DECLARE kidCursor CURSOR SCROLL FOR SELECT  Age, PercentReduce, eeCoverageLEvelsID FROM [' + @SourceDB + '].[dbo].[AgeReduceValues] WHERE AgeReduceRulesID=' + ltrim(@OldKey)  + ''
        EXEC sp_executesql @cmd

        /* Check for an error */
        SELECT @Error = @@Error
        IF ( @Error<>0 )
           BEGIN
              SELECT @Status=10
              GOTO error_handler
           END

        OPEN kidCursor
       
        FETCH NEXT FROM kidCursor INTO 
          @WrAge, @WrPercentReduce, @WreeCoverageLEvelsID 

        /* walk the cursor*/
        WHILE @@FETCH_STATUS = 0
           BEGIN  
  
             /* Get new child id   */
             Set @stmt=N''+' SET @result= (SELECT isnull(Max(AGERECORDID), 0) + 1 As NewID FROM  ['+ltrim(@DestDB)+'].dbo.[AgeReduceValues] with(READUNCOMMITTED) )  ' + ''
             Set @paramdef=N' @result int OUTPUT ' 
             EXEC sp_executesql @stmt, @paramdef, @NewChildKey OUTPUT

              Select @Error = @@ERROR
              IF ( @Error<>0 )
              BEGIN
                  SELECT @Status=10
                  GOTO error_handler
              END

              /* insert the new record */  
             
              SET @cmd=N''+ 'INSERT INTO [' + ltrim(@DestDB) + '].dbo.[AgeReduceValues] ( AgeRecordID, AgeReduceRulesID, Age, EmployersID, PercentReduce, eeCoverageLevelsID,  AuditLogonID ) VALUES ( ' 
                              + ltrim(@NewChildKey) + ', ' + ltrim(@NewKeyValue) +  ', ' +  ltrim(@WrAge) + ', ' + ltrim(@DestID) +  ', ' + ltrim(@WrPercentReduce)  + ', ' +  ltrim(@WreeCoverageLEvelsID) + ', ' + ltrim(@AuditLogonID) + ' )' + ''             

              EXEC sp_executesql @cmd

              /* Check for an error */
                 SELECT @Error = @@Error
                 IF ( @Error<>0 )
                    BEGIN
                       SELECT @Status=10
                       GOTO error_handler
                    END

              /* get the values */

              FETCH NEXT FROM kidCursor INTO 
              @WrAge, @WrPercentReduce, @WreeCoverageLEvelsID 

           END

          DEALLOCATE kidCursor

         /* get the values */

         FETCH NEXT FROM sumCursor INTO @OldKey

      END

DEALLOCATE sumCursor
SET @cmd=''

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


