SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Copy_AgeCarrier') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Copy_AgeCarrier
GO

/********************************************************************

Name: cfg_Copy_AgeCarrier

Author: Ron Phillips

Date created: 06/06/2002

Function Description: Copy Employer AgeEmpProductCarrier from  
                        company to another, optionally for a specific product
                           
Parameters: 

            SourceSvrID  int         Source Server ID in stp_S_CampusDatabaseName
            DestSvrID    int         Destination Server ID in stp_S_CampusDatabaseName
            SourceID     int         employer id to use as the source for reports to copy.
            DestID       int         destination employerid
            SourceProdID int         Limit copy to just these products
            DestProdID   int         Destination product id If SourceProdID is supplied this is mandatory. 
            Employerkey  varchar(30) used by outside processing programs. 
            AuditLogonID int     Value to fill the AuditLogonID field with. 

Modification History:
Date			Modified By		Description
2/27/2004		yogesh			added new fields as a part of 5.5 release.     AgeCalculationFlag					


********************************************************************/


create procedure dbo.cfg_Copy_AgeCarrier  (
    @SourceSvrID int, 
    @DestSvrID int,
    @SourceID int , 
    @DestID int , 
    @SourceProdID int,
    @DestProdID int,
    @EmployerKey varchar(30) = null,
    @AuditLogonID int,
    @CopyNextYear int = 0,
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
DECLARE @NewKeyValue int
declare @AgeEmpProductCarrierTable nvarchar(30)
declare @ProductsTable nvarchar(30)

/* create some vars to stow each cursor row to copy */
declare @WrAgeEmpProdID int
DECLARE @WrCarriersID int
DECLARE @WrAgeField1ID int
DECLARE @WrAgeField2ID int
DECLARE @WrAgeField3ID int
DECLARE @WrLAterofFlag tinyint
DECLARE @WrBeforeFlag tinyint
Declare 	 @AgeCalculationFlag tinyint
DECLARE @MessageNum int
DECLARE @Otherkey int
DECLARE @Myname varchar(50)

declare @PartOfEmployerCopy          tinyint
declare @Stage                       tinyint
declare @LastStage                   tinyint

declare @StartTrans int
    
    SET NOCOUNT ON

    set @StartTrans = @@TRANCOUNT

    SET @MyName = Object_Name(@@ProcID)

    SET @status=0

    /* resolve the serverids to database names */
    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@SourceSvrID, @CampDBName=@SourceDB OUTPUT

    EXEC dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@DestSvrID, @CampDBName=@DestDB OUTPUT

    exec @PartOfEmployerCopy = dbo.cfg_Copy_PartOfEmployerCopy @SourceID, @DestID, @JobNumber

    if @StartTrans = 0
        begin transaction @MyName

    IF (@SourceID IS NULL OR @SourceDB='' OR @DestDB='' OR @AuditLogonID IS NULL OR (@SourceProdID IS NOT NULL AND @DestProdID IS NULL)) 
    BEGIN
        SET @Status = 1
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
        SET @Status = 1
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
        SET @Status = 1
        SET @Messagenum = 3
        GOTO error_handler
    END

    if @CopyNextYear = 1
    begin
        set @AgeEmpProductCarrierTable = N'' + 'NextYearAgeEmpProductCarrier'
        set @ProductsTable             = N'' + 'NextYearProducts'
    end
    else
    begin
        set @AgeEmpProductCarrierTable = N'' + 'AgeEmpProductCarrier'
        set @ProductsTable             = N'' + 'Products'
    end

    if @PartOfEmployerCopy = 1
        Set @stmt=N''+' set @Result = (select distinct AllProducts.ProductsID from (select ProductsID, EmployersID from ['+ltrim(@SourceDB)+'].dbo.[Products] union select ProductsID, EmployersID from ['+ltrim(@SourceDB)+'].dbo.[NextYearProducts]) as AllProducts where AllProducts.ProductsID = ' + ltrim(@SourceProdID) + ' and AllProducts.EmployersID = ' + ltrim(@SourceID) + ' )'
    else
        Set @stmt=N''+' set @result = (SELECT TOP 1 PRODUCTSID FROM  ['+ltrim(@SourceDB)+'].dbo.[' + @ProductsTable + '] WHERE EmployersID=' + ltrim(@SourceID) + ' AND ProductsID=' + ltrim(@SourceProdID) + ')'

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

    if @PartOfEmployerCopy = 1
        Set @stmt=N''+' set @Result = (select distinct AllProducts.ProductsID from (select ProductsID, EmployersID from ['+ltrim(@DestDB)+'].dbo.[Products] union select ProductsID, EmployersID from ['+ltrim(@DestDB)+'].dbo.[NextYearProducts]) as AllProducts where AllProducts.ProductsID = ' + ltrim(@DestProdID) + ' and AllProducts.EmployersID = ' + ltrim(@DestID) + ' )'
    else
        Set @stmt=N''+' set @result = (SELECT TOP 1 PRODUCTSID FROM  ['+ltrim(@DestDB)+'].dbo.[' + @ProductsTable + '] WHERE EmployersID=' + ltrim(@DestID) + ' AND ProductsID=' + ltrim(@DestProdID) + ')'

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

    /* work ot how many times to loop */
    if @CopyNextYear = 0
    begin

        exec @PartOfEmployerCopy = dbo.cfg_Copy_PartOfEmployerCopy @SourceID, @DestID, @JobNumber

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
            set @AgeEmpProductCarrierTable = N'' + 'NextYearAgeEmpProductCarrier'
            set @ProductsTable             = N'' + 'NextYearProducts'
        end
        else
        begin
            set @AgeEmpProductCarrierTable = N'' + 'AgeEmpProductCarrier'
            set @ProductsTable             = N'' + 'Products'
        end

        /* build a select statement for what we want to copy from */    
        Set @Stmt = N'' + ' SELECT AgeEmpProdID, CarriersID, AgeField1ID, AgeField2ID, AgeField3ID, LaterOfFlag, BeforeFlag,AgeCalculationFlag FROM [' + @SourceDB + '].[dbo].[' + @AgeEmpProductCarrierTable + '] WHERE EmployersID=' + ltrim(@SourceID) + ' and ProductsID=' + ltrim(@SourceProdID) + ' '

        /* open a cursor on the source to copy */    

        Set @cmd=N''+ 'DECLARE sumCursor CURSOR FAST_FORWARD FOR ' + @Stmt + ''

        EXEC sp_executeSQL @cmd

        /* Check for an error */
        SELECT @Error = @@Error
        IF ( @Error<>0 )
        BEGIN
            SET @Status=10
            GOTO error_handler
        END

        OPEN sumCursor

        FETCH NEXT FROM sumCursor INTO 
            @WrAgeEmpProdID, @WrCarriersID, @WrAgeField1ID, @WrAgeField2ID, @WrAgeField3ID, @WrLaterOfFlag, @WrBeforeFlag,@AgeCalculationFlag                            
       

        /* walk the cursor*/
        WHILE @@FETCH_STATUS = 0
        BEGIN  

            /* Make sure the carriersid, productsid, and employersid is present in options */

            Set @stmt=N''+' SET @result = (SELECT TOP 1 AgeEmpProdID FROM  ['+ltrim(@DestDB)+'].dbo.[' + @AgeEmpProductCarrierTable + '] WHERE EmployersID=' + ltrim(@DestID) + ' AND ProductsID=' + ltrim(@DestProdID) + ' AND CarriersID=' + ltrim(@WrCarriersID) + ' )'
            Set @paramdef=N' @result int OUTPUT ' 
            EXEC sp_executesql @stmt, @paramdef, @Result OUTPUT

            /* Check for an error */
            SELECT @Error = @@Error
            IF ( @Error<>0 )
            BEGIN
                SET @Status=10
                GOTO error_handler
            END

            IF @result IS not NULL 
                GOTO SkipThisOne
             
            /* Get new id   */
    
            if @partOfEmployerCopy = 1 and @Stage = 1
            begin
                set @NewKeyValue = (select DestinationID from dbo.CNF_CopyAdditionalInfo where JobID = @JobNumber  and CNFTableKeysID = 19 and SourceID = @WrAgeEmpProdID)
            end

            if not (@partOfEmployerCopy = 1 and @Stage = 1) or (@NewKeyValue is null)
            begin

                Set @stmt=N''+' SET @result= (select max(MaxID) + 1 as MaxID from (select isnull(max(AgeEmpProdID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[AgeEmpProductCarrier] with(READUNCOMMITTED) union select isnull(max(AgeEmpProdID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[NextYearAgeEmpProductCarrier] with(READUNCOMMITTED) ) As MaxIDs)' + ''
                Set @paramdef=N' @result int OUTPUT ' 
                EXEC sp_executesql @stmt, @paramdef, @NewKeyValue OUTPUT

                /* Check for an error */
                SELECT @Error = @@Error
                IF ( @Error<>0 )
                BEGIN
                    SET @Status=10
                    GOTO error_handler
                END

                if not (@partOfEmployerCopy = 1 and @Stage = 1) 
                    insert into dbo.CNF_CopyAdditionalInfo (JobID, CNFTableKeysID, SourceID, DestinationID) values (@Jobnumber, 19, @WrAgeEmpProdID, @NewKeyValue)

            end

            SET @cmd = N'' + 'INSERT INTO [' + ltrim(@DestDB) + '].dbo.[' + @AgeEmpProductCarrierTable + '] ( AgeEmpProdID, EmployersID, ProductsID, CarriersID, AgeField1ID, AgeField2ID, AgeField3ID, LaterOfFlag, BeforeFlag ,AgeCalculationFlag, EmployerKey, AuditLogonID ) VALUES ( ' 
                           + ltrim(@NewKeyValue) + ', ' 
                           + ltrim(@DestID) +', ' 
                           + ltrim(@DestProdID) +', ' 
                           + ltrim(@WrCarriersID) + ', ' 
                           + ltrim(@WrAgeField1ID) + ', ' 
                           + ltrim(@WrAgeField2ID) + ', ' 
                           + ltrim(@WrAgeField3ID) + ', ' 
                           + ltrim(@WrLaterOfFlag) + ', ' 
                           + ltrim(@WrBeforeFlag) + ', '
                           + ltrim(@AgeCalculationFlag) + ', '


            if @EmployerKey is not null
                set @cmd = @cmd + ltrim(@EmployerKey) + ', ' 
            else
                set @cmd = @cmd + 'null, ' 

            set @cmd = @cmd + ltrim(@AuditLogonID) + ' )' + ' '             

            EXEC sp_executesql @cmd

            /* Check for an error */
            SELECT @Error = @@Error
            IF ( @Error<>0 )
            BEGIN
                SET @Status=10
                GOTO error_handler
            END
        
SkipThisOne:

            /* get the values */

            FETCH NEXT FROM sumCursor INTO 
                @WrAgeEmpProdID, @WrCarriersID, @WrAgeField1ID, @WrAgeField2ID, @WrAgeField3ID, @WrLaterOfFlag, @WrBeforeFlag,@AgeCalculationFlag                            
        end  

        DEALLOCATE sumCursor
    
        set @Stage = @Stage + 1
    END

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

