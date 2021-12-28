SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Copy_Coverage') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Copy_Coverage
GO

/********************************************************************

Name: cfg_Copy_Coverage

Date created: 06/10/2002

Function Description: Copy OptionsCoverageLevels from one 
                        company to another
                           
Parameters: 

            SourceSvrID  int         Source Server ID in stp_S_CampusDatabaseName
            DestSvrID    int         Destination Server ID in stp_S_CampusDatabaseName
            SourceID     int         employer id to use as the source for reports to copy.
            DestID       int         destination employerid
            SourceOptID  int         optional Limit copy to just this options id
            DestOptID    int         optional. Destination options id If SourceoptID is supplied this is mandatory. 
            Employerkey  varchar(30) used by outside processing programs. 
            AuditLogonID int     Value to fill the AuditLogonID field with. 

Modification History:
Date			Modified By		Description
1/8/2003 Yogesh 				 Added CoverageDisplayOrder field to the Insert statement
3/26/2009		Subhash			added new fields for Release 9.05	
********************************************************************/


create procedure dbo.cfg_Copy_Coverage  (
    @SourceSvrID int, 
    @DestSvrID int,
    @SourceID int , 
    @DestID int , 
    @SourceOptionID int,
    @DestOptionID int,
    @SourceCoverageLevelID int = null,
    @EmployerKey varchar(30) = null,
    @AuditLogonID int,
    @CopyNextYear tinyint = 0,
    @jobNumber int output,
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

declare @OptionsTable    nvarchar(30)
declare @OptionsCoverageLevelsTable nvarchar(30)

DECLARE @MessageNum int
DECLARE @Myname varchar(50)
declare @StartTrans int

declare @PartOfEmployerCopy int
declare @Stage                       tinyint
declare @LastStage                   tinyint
    
    set @StartTrans = @@TRANCOUNT

    SET @MyName = Object_Name(@@ProcID)

    SET @status=0

    SET NOCOUNT ON

    exec @PartOfEmployerCopy = dbo.cfg_Copy_PartOfEmployerCopy @SourceID, @DestID, @JobNumber

    /* resolve the serverids to database names */
    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@SourceSvrID, @CampDBName=@SourceDB OUTPUT

    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@DestSvrID, @CampDBName=@DestDB OUTPUT

    if @StartTrans = 0
        begin transaction @MyName

    IF (@SourceID IS NULL or @DestID is null or @SourceOptionID is null or @DestOptionID is null or @SourceDB='' OR @DestDB='' OR @AuditLogonID IS NULL OR (@SourceSvrID = @DestSvrID and @SourceID = @DestID and @SourceOptionID = @DestOptionID)) 
    BEGIN
        SELECT @Status = 1
        SET @Messagenum = 4
        GOTO error_handler
    END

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
        SET @Messagenum = 2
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
        SET @Messagenum = 3
        GOTO error_handler
   
      END

    if @CopyNextYear = 1 
    begin
        set @OptionsTable               = N'' + 'NextYearOptions'
        set @OptionsCoverageLevelsTable = N'' + 'NextYearOptionsCvgLevels'
    end
    else
    begin
        set @OptionsTable               = N'' + 'Options'
        set @OptionsCoverageLevelsTable = N'' + 'OptionsCoverageLevels'
    end

   /* Make sure the option exist  */
   if @PartOfEmployerCopy = 1
        Set @stmt=N''+' set @Result = (select distinct AllOptions.OptionsID from (select OptionsID, EmployersID from ['+ltrim(@SourceDB)+'].dbo.[Options] union select OptionsID, EmployersID from ['+ltrim(@SourceDB)+'].dbo.[NextYearOptions]) as AllOptions where AllOptions.OptionsID = ' + ltrim(@SourceOptionID) + ' and AllOptions.EmployersID = ' + ltrim(@SourceID) + ' )'
    else
       Set @stmt=N''+' SET @result= (SELECT TOP 1 OptionsID FROM ['+ltrim(@SourceDB)+'].dbo.[' + @OptionsTable + '] WHERE EmployersID=' + ltrim(@SourceID) + ' and OptionsID=' + ltrim(@SourceOptionID) + ') '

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
        SET @Messagenum = 2
        GOTO error_handler
   
      END

   if @PartOfEmployerCopy = 1
        Set @stmt=N''+' set @Result = (select distinct AllOptions.OptionsID from (select OptionsID, ProductsID, EmployersID from ['+ltrim(@DestDB)+'].dbo.[Options] union select OptionsID, ProductsID, EmployersID from ['+ltrim(@DestDB)+'].dbo.[NextYearOptions]) as AllOptions where AllOptions.OptionsID = ' + ltrim(@DestOptionID) + ' and AllOptions.EmployersID = ' + ltrim(@DestID) + ' )'
    else
       Set @stmt=N''+' SET @result= (SELECT TOP 1 OptionsID FROM  ['+ltrim(@DestDB)+'].dbo.[' + @OptionsTable + '] WHERE EmployersID=' + ltrim(@DestID) + ' and OptionsID=' + ltrim(@DestOptionID) + ') '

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
        SET @Messagenum = 3
        GOTO error_handler
   
      END

    if @SourceCoverageLevelID is not null 
    begin
        Set @stmt=N''+' SET @result= (SELECT TOP 1 eeCoverageLevelsID FROM  ['+ltrim(@SourceDB)+'].dbo.[' + @OptionsCoverageLevelsTable + '] WHERE EmployersID=' + ltrim(@SourceID) + ' and OptionsID=' + ltrim(@SourceOptionID) + ') '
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
            SET @Messagenum = 3
            GOTO error_handler
        END
    end


    /* work ot how many times to loop */
    if @CopyNextYear = 0
    begin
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
            set @OptionsTable               = N'' + 'NextYearOptions'
            set @OptionsCoverageLevelsTable = N'' + 'NextYearOptionsCvgLevels'
        end
        else
        begin
            set @OptionsTable               = N'' + 'Options'
            set @OptionsCoverageLevelsTable = N'' + 'OptionsCoverageLevels'
        end
	/** Added CoverageDisplayOrder  1/8/2003**/
        SET @cmd = N''  + 'insert into [' + ltrim(@DestDB) + '].[dbo].[' + @OptionsCoverageLevelsTable + '] ( eeCoverageLevelsID, OptionsID, EmployersID, CoverageName, CoverageDisplayOrder,EmployerKey, AuditLogonID, MinMonthHSAAmount, MaxMonthHSAAmount, EmployerHSAContribution ) '
                        + ' select '
                        + ' eeCoverageLevelsID, '
                        + ltrim(@DestOptionID) + ' as OptionsID, '
                        + ltrim(@DestID) + ' as EmployersID, '
                        + 'CoverageName,CoverageDisplayOrder, '

        if @EmployerKey is not null
            set @Cmd = @Cmd + char(34) + @EmployerKey + char(34) + ' as EmployerKey, '
        else
            set @Cmd = @Cmd + ' null as EmployerKey, '

        set @Cmd = @Cmd + ltrim(@AuditLogonID) + ' as AuditLogonID, '
						+ 'MinMonthHSAAmount, MaxMonthHSAAmount, EmployerHSAContribution '
                        + 'from [' + ltrim(@SourceDB) + '].[dbo].[' + @OptionsCoverageLevelsTable + '] '
                        + 'where EmployersID = ' + ltrim(@SourceID) + ' and OptionsID = ' + ltrim(@SourceOptionID) + ' '
                        + 'and eeCoverageLevelsID not in ( '
                        + 'select eeCoverageLevelsID from [' + ltrim(@DestDB) + '].[dbo].[' + @OptionsCoverageLevelsTable + '] where EmployersID = ' + ltrim(@DestID) + ' and OptionsID = ' + ltrim(@DestOptionID) 
                        + ' ) '

        if @SourceCoverageLevelID is not null
            set @Cmd = @Cmd + ' and eeCoverageLevelsID = ' + ltrim(@SourceCoverageLevelID) + ' '
 
       EXEC sp_executesql @cmd

       /* Check for an error */
       SELECT @Error = @@Error
       IF ( @Error<>0 )
       BEGIN
           SELECT @Status=10
           GOTO error_handler
       END

        set @Stage = @Stage + 1
    end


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
 

