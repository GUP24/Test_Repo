SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Copy_OEEmployerPlanInfo') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Copy_OEEmployerPlanInfo
GO

/********************************************************************

Name: cfg_Copy_Products

Author: Yevgeniy Belov

Date created: 08/15/2002

Function Description: Copy OEDefaults from one Employer to another               
                           
Parameters: 

            SourceSvrID  int         Source Server ID in stp_S_CampusDatabaseName
            DestSvrID    int         Destination Server ID in stp_S_CampusDatabaseName
            SourceID     int         employer id to use as the source for reports to copy.
            DestID       int         destination employerid
            SourceProdID int         optional Limit copy to just these products
            Employerkey  varchar(30) used by outside processing programs. 
            AuditLogonID int     Value to fill the AuditLogonID field with. 

Modification History:
Date			Modified By		Description
1/8/2003	Yogesh 				Added EmployersID to the OEScheduleProducts Copy as a part of Version 5.0.
													Removed EndCorrectDate from OESchedules as this field has been removed from the DB

********************************************************************/


create procedure dbo.cfg_Copy_OEEmployerPlanInfo  (
    @SourceSvrID int, 
    @DestSvrID int,
    @SourceID int , 
    @DestID int , 
    --@SourceProdID int = null, --will use it later when handle it in ProductWrapper
    @EmployerKey varchar(30) = null,
    @AuditLogonID int,
    @JobNumber           int output,
    @Message             nvarchar(255) output, 
    @RetVal              tinyint OUTPUT
)
WITH ENCRYPTION 

AS

DECLARE @Error int

DECLARE @status int    --job status (0=success, 1=failure)
DECLARE @result int
DECLARE @SourceDB varchar(160)
DECLARE @DestDB varchar(160)
DECLARE @cmd nvarchar(4000)
DECLARE @paramdef nvarchar(127)

declare @WrOeEmployerPlanInfoID int
declare @NewOeEmployerPlanInfoID  int
declare @WrOESchedulesID int
declare @NewOESchedulesID int
declare @WrOEScheduleProductsID int
declare @NewOEScheduleProductsID int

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
        SELECT @Message = 'Invalid parameter(s)'
        GOTO error_handler
    END

   /* Make sure the employers exist  */

    Set @cmd = N''+' set @result = (SELECT TOP 1 EMPLOYERSID FROM ['+ltrim(@SourceDB)+'].[dbo].[Employers] WHERE EmployersID=' + ltrim(@SourceID) + ')'
    Set @paramdef = N' @result int OUTPUT' 
    EXEC sp_executesql @cmd, @paramdef, @result output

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
        SELECT @Messagenum = 2
        GOTO error_handler
    END

    Set @cmd = N''+' SET @result= (SELECT TOP 1 EMPLOYERSID FROM ['+ltrim(@DestDB)+'].[dbo].[Employers] WHERE EmployersID=' + ltrim(@DestID) + ')' 	            
    Set @paramdef = N' @result int OUTPUT ' 
    EXEC sp_executesql @cmd, @paramdef, @result OUTPUT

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
        SELECT @Messagenum = 3
        GOTO error_handler
     END


    set @Cmd=N''+ 'declare sumCursor cursor fast_forward for select OeEmployerPlanInfoID from [' + @SourceDB + '].[dbo].[OEEmployerPlanInfo] where EmployersID=' + ltrim(@SourceID )

    exec sp_executesql @Cmd

    /* Check For an Error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

    open sumCursor

    /* get the values */
    fetch next from sumCursor into @WrOeEmployerPlanInfoID

    while @@FETCH_STATUS = 0
    begin  

        /* get the next primary key */
        set @cmd=N''+' set @result= (select isnull((max(OeEmployerPlanInfoID) + 1), 1) as MaxID from [' + @DestDB + '].[dbo].[OEEmployerPlanInfo] with(READUNCOMMITTED) )'
        set @Paramdef=N' @result int output ' 
        exec sp_executesql @cmd, @Paramdef, @NewOeEmployerPlanInfoID output

        /* Check For an Error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        /* write the employers record*/
        set @Cmd= N'' + 'insert into [' + @DestDB  + '].[dbo].[OEEmployerPlanInfo] ( OeEmployerPlanInfoID, EmployersID, PlanLogicalName, PlanStartDate, PlanEndDate, EnrollmentStartDate, EnrollmentEndDate, OEFlag, AuditLogonID ) select ' 
                      + ltrim(@NewOeEmployerPlanInfoID) + ' as OeEmployerPlanInfoID, ' 
                      + ltrim(@DestID) + ' as EmployersID, ' 
                      + 'PlanLogicalName, PlanStartDate, PlanEndDate, EnrollmentStartDate, EnrollmentEndDate, OEFlag, ' 
                      + ltrim(@AuditLogonID) + ' as AuditLogonID '
                      + 'from [' + @SourceDB + '].[dbo].[OEEmployerPlanInfo] where EmployersID=' + ltrim(@SourceID ) + ' '
                      + 'and OeEmployerPlanInfoID = ' + ltrim(@WrOeEmployerPlanInfoID)

        exec sp_executesql @Cmd

        /* Check For an Error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

                
        set @Cmd=N''+ 'declare sumCursor2 cursor fast_forward for select OESchedulesID from [' + @SourceDB + '].[dbo].[OESchedules] where OEEmployerPlanInfoID = ' + ltrim(@WrOeEmployerPlanInfoID) + ' and EmployersID = ' + ltrim(@SourceID) + ' '
                    + 'and eeClassID in (select eeClassID from [' + @DestDB + '].[dbo].[Classes] where EmployersID = ' + ltrim(@DestID) + ') ' 

        exec sp_executesql @Cmd

        /* Check For an Error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        open sumCursor2

        /* get the values */
        fetch next from sumCursor2 into @WrOESchedulesID

        while @@FETCH_STATUS = 0
        begin  

            /* get the next primary key */
            set @cmd=N''+' set @result= (select isnull((max(OESchedulesID) + 1), 1) as MaxID from [' + @DestDB + '].[dbo].[OESchedules] with(READUNCOMMITTED) )'
            set @Paramdef=N' @result int output ' 
            exec sp_executesql @cmd, @Paramdef, @NewOESchedulesID output

            /* Check For an Error */
            select @Error = @@ERROR
            if ( @Error<>0 )
            begin
                select @Status=10
                goto error_handler
            end

            /* write the OESchedules record*/
            set @Cmd= N'' + 'insert into [' + @DestDB  + '].[dbo].[OESchedules] ( OESchedulesID, EmployersID, OEEmployerPlanInfoID, EmployersLocationID, eeClassID, BeginDate, EndDate,  AuditLogonID ) select ' 
                          + ltrim(@NewOESchedulesID) + ' as OeEmployerPlanInfoID, ' 
                          + ltrim(@DestID) + ' as EmployersID, ' 
                          + ltrim(@NewOeEmployerPlanInfoID) + ' as OEEmployerPlanInfoID, ' 
                          + 'Location.DestinationID as EmployersLocation, '
                          + 'eeClassID, BeginDate, EndDate, ' 
                          + ltrim(@AuditLogonID) + ' as AuditLogonID '
                          + 'from [' + @SourceDB + '].[dbo].[OESchedules] as OESchedules '
                          + 'inner join dbo.CNF_CopyAdditionalInfo as Location on OESchedules.EmployersLocationID = Location.SourceID and Location.JobID   = ' + ltrim(isnull(@JobNumber, -1)) + ' and Location.CNFTableKeysID = 9 '
                          + 'where EmployersID=' + ltrim(@SourceID ) + ' '
                          + 'and OESchedulesID =' + ltrim(@WrOESchedulesID) + ' '
                          + 'and OeEmployerPlanInfoID = ' + ltrim(@WrOeEmployerPlanInfoID) + ' '

            exec sp_executesql @Cmd

            /* Check For an Error */
            select @Error = @@ERROR
            if ( @Error<>0 )
            begin
                select @Status=10
                goto error_handler
            end

            /* write the OESchedules record*/
            set @Cmd= N'' + 'insert into [' + @DestDB  + '].[dbo].[OEScheduleProducts] ( OESchedulesID, ProductsID,EmployersID, AuditLogonID ) select ' 
                          + ltrim(@NewOESchedulesID) + ' as OESchedulesID, ' 
                          + 'Products.DestinationID as ProductsID, '
                          +ltrim(@DestID)+' as EmployersID,'
                          + ltrim(@AuditLogonID) + ' as AuditLogonID '
                          + 'from [' + @SourceDB + '].[dbo].[OEScheduleProducts] as OEScheduleProducts '
                          + 'inner join dbo.CNF_CopyAdditionalInfo as Products on OEScheduleProducts.ProductsID = Products.SourceID and Products.JobID   = ' + ltrim(isnull(@JobNumber, -1)) + ' and Products.CNFTableKeysID = 1 '
                          + 'where OESchedulesID =' + ltrim(@WrOESchedulesID) + ' '

            exec sp_executesql @Cmd

             /* Check For an Error */
            select @Error = @@ERROR
            if ( @Error<>0 )
            begin
                select @Status=10
                goto error_handler
            end
    
            /* get the values */
            fetch next from sumCursor2 into @WrOESchedulesID
        
        end

        deallocate sumCursor2

        /* get the values */
        fetch next from sumCursor into @WrOeEmployerPlanInfoID

    end

    deallocate sumCursor


    /* completed ok */ 
    exec cfg_Copy_LogHeader 0, @MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName, 0, 0, @AuditLogonID, @Jobnumber output

    if @StartTrans = 0
        commit transaction @MyName

    if @Message is not null
        set @Message = @Message + ' ' + char(13)
    else 
        set @Message = ''

    set @Message= '' + @Message + (select CNFMessage from CNF_CopyMessages_Sys where CNFMessageType=0 AND CNFMessageNumber = 0)

    set @RetVal=0

    if @StartTrans = 0
        exec dbo.cfg_Copy_GetLoggedInfo @Jobnumber=@Jobnumber
return 

error_handler:

    if CURSOR_STATUS('global', 'sumCursor') <> -3 
       deallocate sumCursor

    if CURSOR_STATUS('global', 'sumCursor2') <> -3 
       deallocate sumCursor2

    if CURSOR_STATUS('global', 'sumCursor3') <> -3 
       deallocate sumCursor3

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

Grant Execute on cfg_Copy_OEEmployerPlanInfo to configuser
GO
 
