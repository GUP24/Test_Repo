SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[cfg_Copy_Costs]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[cfg_Copy_Costs]
GO
Create Procedure dbo.cfg_Copy_Costs
	@SourceSvrID int, 
	@DestSvrID int,
	@SourceID int, 
	@DestID int,
	@SourceProdID int,
	@DestProdID int,
	@EmployerKey varchar(30) = null,
	@AuditLogonID int,
	@CopyNextYear int = 0,
	@PartofParentCopy tinyint = 0,
 	@JobNumber      int output ,
	@Message        nvarchar(255) output, 
	@RetVal         tinyint       output

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 7/18/2002
	Created By			: Yogesh P
	Description			: This Procedure copies the Formula,FormulaValues and FormulaValuesCosts for the Products. In case it is only a Product Copy and the keys for the Source
				Products has EmployersLocation then the Copy will not be processed.

	Modification Date	: 2/27/2003
	Modified By		: Yogesh
	Description		: ADDED clause for the OptionsLevelsID eeTableKey
	
	Modification Date	: 2/27/2004
	Modified By		: Yogesh
	Description		: added a new field "Credits" to the FormulaValuesCosts insert for 5.5 release
	
**/
/** The PartofParentCopy flag will indicate whether the Copy is from Employer orProduct
	PartofParentCopy = 1 -- Employer
	PartofParentCopy = 2 -- Product**/
/** Test Variable Definition
End Test Variable Definition **/

Declare @SourceDB varchar(50)
Declare @DestDB varchar(50)
Declare @cmd nvarchar(1000)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @Str1 nvarchar(10)

Declare @LocationKeys int
Declare @NewFormulaValuesID int
Declare @SFormulaValuesID int
Declare @SourceCostCount int, @DestCostCount int
Declare @FVProductsID int, @FVeeTableKeysID int, @NewKeyValue varchar(50),@FVKeyCombinationID int, @FVKeyValue varchar(50)

declare @FormulaValuesTable nvarchar(50)
declare @ProductsTable nvarchar(50)
declare @FormulaTable nvarchar(50)
declare @FormulaValuesCostsTable nvarchar(50)

Declare @MyName varchar(50)
Declare @StartTrans int
Declare @MessageNum int
Declare @Result int
Declare @Status int
Declare @Error int

declare @PartOfEmployerCopy          tinyint
declare @Stage                       tinyint
declare @LastStage                   tinyint

Set @StartTrans = @@TranCount
SET @MyName = Object_Name(@@ProcID)
set @MessageNum = 0

SET NOCOUNT ON

    -- basic information checking and gathering	

    If @StartTrans = 0  -- Begins a Transaction onlyif the copy paycycle is not a part of the parent employer copy.
	BEGIN TRANSACTION  @MyName
	
    If (@SourceSvrID is NULL OR @SourceSvrID = 0) OR (@DestSvrID is NULL OR @DestSvrID  = 0)
    BEGIN
        SET @Status = 1
	SET @MessageNum = 4
	GOTO error_handler
    END		

    If (@SourceID is NULL OR @SourceID = 0) OR (@DESTID IS NULL OR @DestID = 0)
    BEGIN
	SET @Status = 1
	SET @MessageNum = 4
	GOTO error_handler
    END
	
    If (@SourceProdID is NULL OR @SourceProdID = 0) OR (@DestProdID is NULL OR @DestProdID = 0)
    BEGIN
        SET @Status = 1
	SET @MessageNum = 4
	GOTO error_handler
    END
		
    Exec stp_S_CampusDatabaseName @SourceSvrID, @SourceDB Output
    Exec stp_S_CampusDatabaseName @DestSvrID, @DestDB Output

    exec @PartOfEmployerCopy = dbo.cfg_Copy_PartOfEmployerCopy @SourceID, @DestID, @JobNumber

    if @CopyNextYear = 1
    begin
        Set @ProductsTable          = N'' + 'NextYearProducts'
        Set @FormulaValuesTable     = N'' + 'NextYearFormulaValues'
        Set @FormulaTable           = N'' + 'NextYearFormula'
        set @FormulaValuesCostsTable= N'' + 'NextYearFormulaValCosts'
    end
    else
    begin
        Set @ProductsTable          = N'' + 'Products'
        Set @FormulaValuesTable     = N'' + 'FormulaValues'
        Set @FormulaTable           = N'' + 'Formula'
        set @FormulaValuesCostsTable= N'' + 'FormulaValuesCosts'
    end
	
    set @cmd1 = N'' + 'Select @Result = count(*) from ['+ltrim(@SourceDB)+'].[dbo].[Employers] Where EmployersID = '+ltrim(@SourceID)+''
    Set @paramdef = N' @Result int Output '
    Exec sp_executesql @cmd1,@paramdef,@Result Output

    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

    If @Result is NULL OR @Result = 0
    BEGIN
        SET @Status = 1
	SET @MessageNum = 2
        GOTO error_handler
    END

    Set @cmd1 = N''+' Select @Result = count(*) from '+ltrim(@DestDB)+'.dbo.Employers Where EmployersID = '+ltrim(@DestID)+''
    Set @paramdef = N' @Result int Output '
    Exec sp_executesql @cmd1,@paramdef,@Result Output

    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

    If @Result is NULL OR @Result = 0
    BEGIN
	SET @Status = 1
	SET @MessageNum = 14
        GOTO error_handler
    END
	
    if @PartOfEmployerCopy = 1
        Set @cmd=N''+' set @Result = (select distinct AllProducts.ProductsID from (select ProductsID, EmployersID from ['+ltrim(@SourceDB)+'].dbo.[Products] union select ProductsID, EmployersID from ['+ltrim(@SourceDB)+'].dbo.[NextYearProducts]) as AllProducts where AllProducts.ProductsID = ' + ltrim(@SourceProdID) + ' and AllProducts.EmployersID = ' + ltrim(@SourceID) + ' )'
    else
        Set @cmd=N''+' set @result = (SELECT TOP 1 PRODUCTSID FROM  ['+ltrim(@SourceDB)+'].dbo.[' + @ProductsTable + '] WHERE EmployersID=' + ltrim(@SourceID) + ' AND ProductsID=' + ltrim(@SourceProdID) + ')'

    Set @paramdef=N' @result int OUTPUT' 
    EXEC sp_executesql @cmd, @paramdef, @Result OUTPUT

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
        Set @cmd=N''+' set @Result = (select distinct AllProducts.ProductsID from (select ProductsID, EmployersID from ['+ltrim(@DestDB)+'].dbo.[Products] union select ProductsID, EmployersID from ['+ltrim(@DestDB)+'].dbo.[NextYearProducts]) as AllProducts where AllProducts.ProductsID = ' + ltrim(@DestProdID) + ' and AllProducts.EmployersID = ' + ltrim(@DestID) + ' )'
    else
        Set @cmd=N''+' set @result = (SELECT TOP 1 PRODUCTSID FROM  ['+ltrim(@DestDB)+'].dbo.[' + @ProductsTable + '] WHERE EmployersID=' + ltrim(@DestID) + ' AND ProductsID=' + ltrim(@DestProdID) + ')'

    Set @paramdef=N' @result int OUTPUT ' 
    EXEC sp_executesql @cmd, @paramdef, @Result OUTPUT


    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

    If @Result is NULL OR @Result = 0
    BEGIN
        SET @Status = 1
	SET @MessageNum = 15
        GOTO error_handler
    END

    /* work out how many times to loop */
    if @CopyNextYear = 0
    begin

        /* Check for an error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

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
            Set @ProductsTable          = N'' + 'NextYearProducts'
            Set @FormulaValuesTable     = N'' + 'NextYearFormulaValues'
            Set @FormulaTable           = N'' + 'NextYearFormula'
            set @FormulaValuesCostsTable= N'' + 'NextYearFormulaValCosts'
        end
        else
        begin
            Set @ProductsTable          = N'' + 'Products'
            Set @FormulaValuesTable     = N'' + 'FormulaValues'
            Set @FormulaTable           = N'' + 'Formula'
            set @FormulaValuesCostsTable= N'' + 'FormulaValuesCosts'
        end

        /** Checking whether there is any destination data **/	
        Set @cmd1 = N''+' Select @DestCostCount  = count(*) from '+ltrim(@DestDB)+'.dbo.' + @FormulaValuesTable + ' Where ProductsID = '+ltrim(@DestProdID)+' and EmployersID = '+ltrim(@DestID)+''
        Set @paramdef = N' @DestCostCount int Output'
        Exec sp_executesql @cmd1,@paramdef,@DestCostCount Output

        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        If @DestCostCount > 0 
        BEGIN
	    SET @Status = 1
    	    SET @MessageNum = 17
            GOTO error_handler
        END
	
        /** Checking whether there is source data **/
        Set @cmd1 = N''+' Select @SourceCostCount  = count(*) from '+ltrim(@SourceDB)+'.dbo.' + @FormulaValuesTable + ' Where ProductsID = '+ltrim(@SourceProdID)+' and EmployersID = '+ltrim(@SourceID)+''
        Set @paramdef = N' @SourceCostCount int Output'
        Exec sp_executesql @cmd1,@paramdef,@SourceCostCount Output

        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        If @SourceCostCount <= 0 
        begin
            SET @MessageNum = 16
        end
        else
        begin
    
            SET @MessageNum = 0

            Set @cmd1 = N''+'Select @LocationKeys = count(*) from ['+ltrim(@SourceDB)+'].[dbo].[' + @FormulaValuesTable + '] Where ProductsID = '+ltrim(@SourceProdID)+' and EmployersID = '+ltrim(@SourceID)+' and eeTableKeysID = 9'+''
            Set @paramdef = N' @LocationKeys int Output '
    	    Exec sp_executesql @cmd1,@paramdef,@LocationKeys Output
	
            select @Error = @@ERROR
            if ( @Error<>0 )
            begin
                select @Status=10
                goto error_handler
            end

            If @LocationKeys > 0 and @PartofParentCopy = 0
            BEGIN
	        Set @Status = 1
                Set @MessageNum = 21
	        GOTO error_handler
            END

            Set @cmd = N'' + 'Insert into '+ltrim(@DestDB)+'.dbo.' + @FormulaTable + ' (ProductsID, KeyCombinationID, EmployersID, AuditLogonID) Select '+ltrim(@DestProdID)+',KeyCombinationID,'+ltrim(@DestID)+', ' +ltrim(@AuditLogonID)+' from '
		           + ltrim(@SourceDB)+'.dbo.' + @FormulaTable + ' Where ProductsID = '+ltrim(@SourceProdID)

            Exec sp_executeSQL @cmd

            select @Error = @@ERROR
            if ( @Error<>0 )
            begin
                select @Status=10
                goto error_handler
            end

            Set @cmd = N'' + 'Declare Csr_ForFormulaValuesCostsCopy Cursor Fast_Forward For Select distinct FV.FormulaValuesID from ['+ltrim(@SourceDB)+'].[dbo].[' + @FormulaValuesCostsTable + '] as FVC '
                           + 'inner join ['+ltrim(@SourceDB)+'].[dbo].[' + @FormulaValuesTable + '] as FV on FVC.FormulaValuesID = FV.FormulaValuesID '
		           + 'where FVC.EmployersID = ' + ltrim(@SourceID) + ' and ProductsID = ' + ltrim(@SourceProdID) + ' '

            Exec sp_executeSQL @cmd

            select @Error = @@ERROR
            if ( @Error<>0 )
            begin
                select @Status=10
                goto error_handler
            end

            Open Csr_ForFormulaValuesCostsCopy
	
	    Fetch Next from Csr_ForFormulaValuesCostsCopy into @SFormulaValuesID
			
            While @@Fetch_Status = 0
            BEGIN
                /** New ID Generation **/
                if @partOfEmployerCopy = 1 and @Stage = 1
                begin
                    set @NewFormulaValuesID = (select DestinationID from dbo.CNF_CopyAdditionalInfo where JobID = @JobNumber  and CNFTableKeysID = 15 and SourceID = @SFormulaValuesID)
                end
								
                if not (@partOfEmployerCopy = 1 and @Stage = 1) or (@NewFormulaValuesID is null)
                begin
                    Set @cmd=N''+' SET @result= (select max(MaxID) + 1 as MaxID from (select isnull(max(FormulaValuesID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[FormulaValuesCosts] with(READUNCOMMITTED) union select isnull(max(FormulaValuesID),0) as MaxID from ['+ltrim(@DestDB)+'].[dbo].[NextYearFormulaValCosts] with(READUNCOMMITTED) ) As MaxIDs)' + ''

                    Set @paramdef=N' @result int OUTPUT ' 
                    EXEC sp_executesql @cmd, @paramdef, @NewFormulaValuesID OUTPUT

                    Select @Error = @@ERROR
                    IF ( @Error<>0 )
                    BEGIN
                        SELECT @Status=10
                        GOTO error_handler
                    END
										
                     --insert mapping info		
                    if @JobNumber is not null and @SFormulaValuesID is not null
                        insert into dbo.CNF_CopyAdditionalInfo (JobID, CNFTableKeysID, SourceID, DestinationID) values (@Jobnumber, 15, @SFormulaValuesID, @NewFormulaValuesID)
                end

                Set @cmd = N'' + 'Insert into '+ltrim(@DestDB)+'.dbo.' + @FormulaValuesCostsTable + ' (FormulaValuesID, Premium, EmployeeCost, COBRA, AnnualFactor, RatePer, EmployersID, AuditLogonID,Credits) '
                               + 'Select '
                               + ltrim(@NewFormulaValuesID) + ' as FormulaValuesID, '
                               + 'Premium, EmployeeCost, COBRA, AnnualFactor, RatePer, '
                               + ltrim(@DestID) + ' as EmployersID, ' 
                               + ltrim(@AuditLogonID) + ' as AuditLogonID,Credits '
                               + 'from '+ltrim(@SourceDB)+'.dbo.' + @FormulaValuesCostsTable + ' Where FormulaValuesID = '+ltrim(@SFormulaValuesID) + ' '

                Exec sp_executeSQL @cmd

                select @Error = @@ERROR
                if ( @Error<>0 )
                begin
                    select @Status=10
                    goto error_handler
                end

        	Set @cmd = N'' + 'insert into ['+ @DestDB + '].[dbo].[' + @FormulaValuesTable + '] ( FormulaValuesID, ProductsID, KeyCombinationID, eeTableKeysID, KeyValue, EmployersID, AuditLogonID) '
	    	               + 'select '
                               + ltrim(@NewFormulaValuesID) + ' as FormulaValuesID, ' 
                               + ltrim(@DestProdID)+' as ProductsID, '
                               + 'KeyCombinationID, fv.eeTableKeysID, '
                               + 'case fv.eeTableKeysID '
                               + ' when 1 then DestinationID ' 
                               + ' when 2 then DestinationID ' 
                               + ' when 7 then ' + char(39) + ltrim(@DestID) + char(39) + ' '
                               + ' when 9 then DestinationID ' 
/** 2/27/2003 start **/                               + ' when 12 then DestinationID ' 	 /** 2/27/2003 END**/
                               + ' else KeyValue'
                               + ' end as KeyValue, '
                               + ltrim(@DestID) + ' as EmployersID, '
                               + ltrim(@AuditLogonID) + ' as AuditLogonID '
                               + 'from [' + @SourceDB + '].[dbo].[' + @FormulaValuesTable + '] fv '
                               + 'inner join [' + @SourceDB +'].[dbo].[eeTableKeys] eetk on eetk.eeTableKeysID = fv.eeTableKeysID '
                               + 'left outer join (select CNFTableKeysID, convert(varchar(50), SourceID) as StrSourceID, convert(varchar(50), DestinationID) as DestinationID from dbo.CNF_CopyAdditionalInfo where JobID = ' + ltrim(isnull(@JobNumber, -1)) + ' ) as KV on KV.StrSourceID = ltrim(rtrim(fv.KeyValue)) and KV.CNFTableKeysID = fv.eeTableKeysID '
                               + 'where FormulaValuesID = '+ltrim(@SFormulaValuesID)+' Order By eetk.KeyProcessOrder '
--								print @cmd
								
                Exec sp_executeSQL @cmd

                select @Error = @@ERROR

                if ( @Error<>0 )
                begin
                    select @Status=10
                    goto error_handler
                end

    	        Fetch Next from Csr_ForFormulaValuesCostsCopy into @SFormulaValuesID
            END

            Close Csr_ForFormulaValuesCostsCopy    
            Deallocate Csr_ForFormulaValuesCostsCopy

        end

        set @Stage = @Stage + 1
    end

    If @StartTrans =  0 
        COMMIT TRANSACTION  @MyName

    exec cfg_Copy_LogHeader 0, @MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName, @MessageNum, 0, @AuditLogonID, @JobNumber output

    if @Message is not null
        set @Message = @Message + ' ' + char(13)
    else 
        set @Message = ''

    set @Message= '' + @Message + (select CNFMessage from CNF_CopyMessages_Sys where CNFMessageType=1 AND CNFMessageNumber = @MessageNum)

    set @RetVal=0

    if @StartTrans = 0
        exec dbo.cfg_Copy_GetLoggedInfo @Jobnumber=@Jobnumber

return 

error_handler:

    if CURSOR_STATUS('global', 'Csr_ForFormulaValuesCostsCopy') <> -3 
       deallocate Csr_ForFormulaValuesCostsCopy

    if @StartTrans = 0
        ROLLBACK TRANSACTION  @MyName

 if @Status <> 0 
       begin     
            /* A status of 10 means SQL server reported an error.  Fetch the error description from the sysmessages table. */
            if @Status=10
               begin

                  /* SQL Server internal (system) errOR : */
                  exec dbo.cfg_Copy_LogHeader 1,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName , 1000, @Error, @AuditLogonID, @JobNumber Output
                  if @Message is not null
                     set @Message = @Message + ' ' + char(13)
                  else 
                     set @Message = ''

                  select @Message = @Message + (select CNFMessage from CNF_CopyMessages_Sys where CNFMessageType=1 AND CNFMessageNumber = 1000)

               end
            else 
               begin    
               /* business rule or logic violation : */ 

                  exec cfg_Copy_LogHeader 1,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName , @MessageNum, 0, @AuditLogonID, @JobNumber output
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
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO