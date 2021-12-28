SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Copy_DynamicCols') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Copy_DynamicCols
GO

/********************************************************************

Name: cfg_Copy_DynamicCols

Author: Ron Phillips

Date created: 06/10/2002

Function Description: Copy Dynamic Columns from one 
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


create procedure dbo.cfg_Copy_DynamicCols  (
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
DECLARE @cmd nvarchar(1000)

DECLARE @paramdef nvarchar(127)

/* create some vars to stow each cursor row to copy */
DECLARE @WreeDynamicColumnsID int
DECLARE @WrCaption varchar(50)
DECLARE @WreeTableID int
DECLARE @WrColumnOrder tinyint
DECLARE @WrForViewableFlag tinyint
DECLARE @WrForUpdateableFlag tinyint
DECLARE @WrForInsertableFlag tinyint
DECLARE @WrUserTypeFlag tinyint
DECLARE @WrValidatedByASP tinyint
DECLARE @MessageNum int
DECLARE @Othernum int
DECLARE @Myname varchar(50)

declare @paramdefLabelConfig nvarchar(512)
declare @cmdLableConfig nvarchar(512)
declare @WrCNFLabelTypeFlag tinyint
declare @WrCNFCurrentYearFlag tinyint
declare @WrCNFLableTableName nvarchar(30)
declare @WrColumnName varchar(50)
declare @Columns nvarchar(256)
declare @Values nvarchar(512)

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

    SET @cmd = N'' + 'INSERT INTO [' + ltrim(@DestDB) + '].dbo.[DynamicColumns] ( EmployersID, eeDynamicColumnsID, Caption, eeTableID, ColumnOrder, ForViewableFlag, ForUpdateableFlag, ForInsertableFlag, UserTypeFlag, ValidatedbyASP, EmployerKey, AuditLogonID ) select ' 
                   + ltrim(@DestID) + ' as EmployersID, ' 
                   + 'eeDynamicColumnsID, '
                   + 'Caption , ' 
                   + 'eeTableID, '
                   + 'ColumnOrder, '
                   + 'ForViewableFlag, '
                   + 'ForUpdateableFlag, ' 
                   + 'ForInsertableFlag, '
                   + 'UserTypeFlag, '
                   + 'ValidatedbyASP, ' 

    if @EmployerKey is not null
        set @cmd = @cmd + char(34) + @EmployerKey + char(34) + ' as EmployerKey, ' 
    else
        set @cmd = @cmd + 'null as EmployerKey, ' 

    set @cmd = @cmd + ltrim(@AuditLogonID) + ' as AuditLogonID ' 
                    + 'from [' + @SourceDB + '].[dbo].[DynamicColumns] WHERE EmployersID=' + ltrim(@SourceID) + ' '

    EXEC sp_executeSQL @cmd

    /* Check for an error */
    SELECT @Error = @@Error
    IF ( @Error<>0 )
    BEGIN
        SELECT @Status=10
        GOTO error_handler
    END


    SET @cmd = N'' + 'INSERT INTO dbo.[CNF_DynamicColumns] ( CNFeeDynamicColumnsID, CNFEmployersID, CNFCaption, CNFeeTableID, CNFColumnOrder, CNFValidatedByASP, CNFEmployerKey, AuditLogonID) select distinct ' 
                   + 'eeDynamicColumnsID, '
                   + ltrim(@DestID) + ' as CNFEmployersID, ' 
                   + 'Caption  as CNFCaption, ' 
                   + 'eeTableID as CNFeeTableID, '
                   + 'ColumnOrder as CNFColumnOrder, '
                   + 'ValidatedbyASP as CNFValidatedByASP, ' 

    if @EmployerKey is not null
        set @cmd = @cmd + char(34) + @EmployerKey + char(34) + ' as CNFEmployerKey, ' 
    else
        set @cmd = @cmd + 'null as CNFEmployerKey, ' 

    set @cmd = @cmd + ltrim(@AuditLogonID) + ' as AuditLogonID ' 
                    + 'from [' + @SourceDB + '].[dbo].[DynamicColumns] WHERE EmployersID=' + ltrim(@SourceID) + ' '

    EXEC sp_executeSQL @cmd

    /* Check for an error */
    SELECT @Error = @@Error
    IF ( @Error<>0 )
    BEGIN
        SELECT @Status=10
        GOTO error_handler
    END


-- Build Dynamic Columns for each Employer

    create table #LabelConfig (
        CNFLabelTypeFlag   tinyint,
        CNFCurrentYearFlag tinyint,
        CNFLableTableName  nvarchar(30)           
    )

    insert into #LabelConfig values (1, 0, N'' + 'EmployerSalaryLabel' )
    insert into #LabelConfig values (1, 1, N'' + 'NextYearSalLabels'   )
    insert into #LabelConfig values (2, 0, N'' + 'EmployerOrgLabel'    )
    insert into #LabelConfig values (3, 0, N'' + 'EmployerOrgDateLabel')
    insert into #LabelConfig values (4, 0, N'' + 'EmployerInfoLabel'   )

    declare LabelConfigCursor cursor FAST_FORWARD for select CNFLabelTypeFlag, CNFCurrentYearFlag, CNFLableTableName from #LabelConfig

    open LabelConfigCursor

    fetch next from LabelConfigCursor into @WrCNFLabelTypeFlag, @WrCNFCurrentYearFlag,  @WrCNFLableTableName

    while @@FETCH_STATUS = 0
    begin
 
        set @stmt=N''+' SET @result= (SELECT TOP 1 EmployersID FROM [' + ltrim(@DestDB) + '].dbo.[' + @WrCNFLableTableName + '] WHERE EmployersID=' + ltrim(@DestID) + ')' 	            
        set @paramdef=N' @result int OUTPUT ' 
        exec sp_executeSQL @stmt, @paramdef, @Result output

        if @Result is null
        begin

            set @cmdLableConfig = N'' + 'declare sumCursor CURSOR FAST_FORWARD FOR select distinct Caption, CNFEL.CNFDynamicColumnsLabel from ' 
                                      + '[' + ltrim(@SourceDB) + '].[dbo].[DynamicColumns] as DC '
                                      + ' inner join [' + ltrim(@SourceDB) + '].[dbo].[eeDynamicColumns] as EEDC on EEDC.eeDynamicColumnsID = DC.eeDynamicColumnsID '
                                      + ' inner join [dbo].[CNF_EmployerLabels] as CNFEL on CNFEL.CNFeeDynamicColumnsID = EEDC.eeDynamicColumnsID '
                                      + ' where '
                                      + ' EmployersID = ' + ltrim( @SourceID ) + ' and '
                                      + ' CNFLabelTypeFlag = ' + ltrim( @WrCNFLabelTypeFlag ) + ' and '
                                      + ' CNFCurrentYearFlag = ' + ltrim( @WrCNFCurrentYearFlag ) + ' '

            exec sp_executeSQL @cmdLableConfig
            
            /* Check for an error */
            select @Error = @@Error
            if ( @Error<>0 )
            begin
                select @Status=10
                goto error_handler
            end

            open sumCursor

            fetch next from sumCursor into @WrCaption, @WrColumnName

            set @Columns = null
            set @Values = null

            while @@FETCH_STATUS = 0
            begin
                if @Columns is not null
                    set @Columns = @Columns + N', '
                else
                    set @Columns = ''

                set @Columns = N'' + @Columns + N'' + @WrColumnName

                if @Values is not null
                    set @Values = @Values + N', '
                else
                    set @Values = ''

                set @Values = @Values + char(39) + replace(@WrCaption, '''', '''''') + char(39)

                fetch next from sumCursor into @WrCaption, @WrColumnName
            end


            deallocate sumCursor

            set @stmt = N''+ 'insert into [' + ltrim(@DestDB) + '].dbo.[' + @WrCNFLableTableName + '] ( EmployersID, ' + @Columns + ', AuditLogonID ) VALUES ( ' + ltrim(@DestID) + ' ,' + @Values + ' ,' + ltrim(@AuditLogonID) + ' )'
            exec sp_executeSQL @stmt
              
            /* Check for an error */
            select @Error = @@Error
            if ( @Error<>0 )
            begin
                select @Status=10
                goto error_handler
            end
        end        

        fetch next from LabelConfigCursor into @WrCNFLabelTypeFlag, @WrCNFCurrentYearFlag,  @WrCNFLableTableName

    end
       
    close LabelConfigCursor
    deallocate LabelConfigCursor 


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

    if CURSOR_STATUS('global', 'LabelConfigCursor') <> -3
       deallocate LabelConfigCursor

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

