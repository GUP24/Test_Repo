SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Delete_Product') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Delete_Product
GO
/***********************************************************************************************
MODIFICATION HISTORY
                                 
7/12/2002	Yevgeniy Belov

                Deletes a product. 
                NYFlag = 0 - CurrentYear
                         1 - Next Year      	
                JobStatus = 0 - Success
                            1 - Failure 
                            2 - Canceled after references were found during validation
************************************************************************************************/


CREATE PROCEDURE dbo.cfg_Delete_Product (
    @ServerID int,
    @EmployersID int,
    @ProductsID int,
    @NYFlag int = 0,
    @AuditLogonID int,
    @JobID int OUTPUT,
    @JobStatus int OUTPUT
)

AS

DECLARE @OutsideTrans int
DECLARE @CampDBName nvarchar(50)
DECLARE @cmd nvarchar(1000)
DECLARE @paramdef nvarchar(200)
DECLARE @stpName varchar(100)
DECLARE @ParamList varchar(500)
DECLARE @CNFMsgID int
DECLARE @error int
DECLARE @result int
DECLARE @SegmCoverAmntTable nvarchar(100)
DECLARE @OptionsTable nvarchar(100)
DECLARE @FormulaTable nvarchar(100)
DECLARE @EventProdConfigTable nvarchar(100)
DECLARE @DependProductTable nvarchar(100)
DECLARE @AgeEmpCarrierTable nvarchar(100)
DECLARE @ProductsTable nvarchar(100)
DECLARE @OptionsLevelsTable nvarchar(100)
DECLARE @OptionsLevelsTextTable nvarchar(100)
DECLARE @EmployersQuestionTable nvarchar(100)


SET NOCOUNT ON


SET @stpName = Object_Name(@@ProcID)
SET @ParamList = '@EmployersID=' + LTRIM(@EmployersID) + ' ,@ProductsID=' + LTRIM(@ProductsID) +
                    ' ,@NYFlag=' + LTRIM(@NYFlag) + ' ,@JobID=' + ISNULL(LTRIM(@JobID),'NULL')
SET @JobStatus = 0    --"SUCCESS"
SET @error = 0        --"NO SYSTEM ERRORS"


/* GET DB NAME  */
EXEC stp_S_CampusDatabaseName @ServerID, @CampDBName Output
IF ((@CampDBName = '') OR (@CampDBName IS NULL))
    begin
        SET @CNFMsgID = 503    --"Database name is NULL. Check passed ServerID."
        GOTO ERROR_HANDLER
    end


/* BEGIN/CONTINUE TRANSACTION */
IF (@@TRANCOUNT = 0)
    begin
        BEGIN TRANSACTION @stpName
        SET @OutsideTrans = 0    --TOP level TRANSACTION
    end
ELSE    
    begin
        SET @OutsideTrans = 1    --participates in OUTSIDE TRANSACTION
    end


/* VALIDATE PASSED PARAMETERS */
IF (@NYFlag NOT IN (0,1)) 
    begin
        SET @CNFMsgID = 4    --"INVALID parameters"
        GOTO ERROR_HANDLER
    end


IF (@NYFlag = 0)
    begin
        SET @SegmCoverAmntTable = 'SegmentedCoverageAmount'
        SET @OptionsTable = 'Options'
        SET @FormulaTable = 'Formula'
        SET @EventProdConfigTable = 'EventsProductsConfig'
        SET @DependProductTable = 'DependencyProducts'
        SET @AgeEmpCarrierTable = 'AgeEmpProductCarrier'
        SET @ProductsTable = 'Products'
        SET @OptionsLevelsTable = 'OptionsLevels'
        SET @OptionsLevelsTextTable = 'OptionsLevelsText'
		SET @EmployersQuestionTable = 'EmployersQuestion'
    end
ELSE
    begin
        SET @SegmCoverAmntTable = 'NextYearSegmentedCoverageAmount'
        SET @OptionsTable = 'NextYearOptions'
        SET @FormulaTable = 'NextYearFormula'
        SET @EventProdConfigTable = 'NextYearEventsProductsConfig'
        SET @DependProductTable = 'NextYearDependencyProducts'
        SET @AgeEmpCarrierTable = 'NextYearAgeEmpProductCarrier'
        SET @ProductsTable = 'NextYearProducts'
        SET @OptionsLevelsTable = 'NextYearOptionsLevels'
        SET @OptionsLevelsTextTable = 'NextYearOptionsLevelsText'
		SET @EmployersQuestionTable = 'NextYearEmployersQuestion'
    end


/* VALIDATE DEPENDENCIES BEFORE DELETING */
/* validate dependency on COVERAGES */
--@ParamComboID=1 --validation on [ProdID]
EXEC dbo.cfg_Delete_ValidateCoverages @ServerID=@ServerID, @EmployersID=@EmployersID, @ProductsID=@ProductsID,
                                      @ParamComboID=1, @CampDBName=@CampDBName, @NYFlag=@NYFlag, @AuditLogonID=@AuditLogonID,
                                      @JobID=@JobID OUTPUT, @JobStatus=@JobStatus OUTPUT
SET @error = @@ERROR
IF (@error<>0)
    begin
        SET @CNFMsgID = 1000    --"SQL error"
        GOTO ERROR_HANDLER
    end


IF (@JobStatus <> 1)
/* continue validations even if they failed above -- give user ALL validation violations */
    BEGIN
        /* validate dependency on [SegmentedCoverageAmount] */
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@SegmCoverAmntTable) + '] ' +
                   'WHERE ProductsID = ' + ltrim(@ProductsID)     
        SET @paramdef = ' @result int OUTPUT ' 
        EXEC sp_executesql @cmd, @paramdef, @result OUTPUT
        SET @error = @@ERROR
        IF (@error<>0)
            begin
                SET @CNFMsgID = 1000    --"SQL error"
                GOTO ERROR_HANDLER
            end
        IF (@result > 0)
        /* some records use this value */
            begin
                SET @JobStatus = 2   --"VALIDATION WARNING"
                SET @CNFMsgID = 504  --"Some SegmCoverRules reference this product. Clear these references first.[SegmentedCoverageAmount]"
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
            end


        /* validate dependency on [AgeReduceRule] */
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[AgeReduceRules] ' +
                   'WHERE ProductsID = ' + ltrim(@ProductsID)
        SET @paramdef = ' @result int OUTPUT ' 
        EXEC sp_executesql @cmd, @paramdef, @result OUTPUT
        SET @error = @@ERROR
        IF (@error<>0)
            begin
                SET @CNFMsgID = 1000    --"SQL error"
                GOTO ERROR_HANDLER
            end
        IF (@result > 0)
        /* some records use this value */
            begin
                SET @JobStatus = 2   --"VALIDATION WARNING"
                SET @CNFMsgID = 506  --"Some AgeReduceRules reference this value. Clear these references first.[AgeReduceRules]"
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
            end


        /* validate dependency on [Options] */
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@OptionsTable) + '] ' +
                   'WHERE ProductsID = ' + ltrim(@ProductsID)
        SET @paramdef = ' @result int OUTPUT ' 
        EXEC sp_executesql @cmd, @paramdef, @result OUTPUT
        SET @error = @@ERROR
        IF (@error<>0)
            begin
                SET @CNFMsgID = 1000    --"SQL error"
                GOTO ERROR_HANDLER
            end
        IF (@result > 0)
        /* some records use this value */
            begin
                SET @JobStatus = 2   --"VALIDATION WARNING"
                SET @CNFMsgID = 505  --"Some options reference this value. Clear these references first.[Options]"
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
            end


        /* validate dependency on [Formula] */
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@FormulaTable) + '] ' +
                   'WHERE ProductsID = ' + ltrim(@ProductsID)   
        SET @paramdef = ' @result int OUTPUT ' 
        EXEC sp_executesql @cmd, @paramdef, @result OUTPUT
        SET @error = @@ERROR
        IF (@error<>0)
            begin
                SET @CNFMsgID = 1000    --"SQL error"
                GOTO ERROR_HANDLER
            end
        IF (@result > 0)
        /* some records use this value */
            begin
                SET @JobStatus = 2   --"VALIDATION WARNING"
                SET @CNFMsgID = 522  --"Some formulas(KeyCombination) reference this product. Clear these references first.[Formula]"
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
            end


        /* validate dependency on [EventsProductsConfig] */
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@EventProdConfigTable) + '] ' +
                   'WHERE ProductsID = ' + ltrim(@ProductsID)   
        SET @paramdef = ' @result int OUTPUT ' 
        EXEC sp_executesql @cmd, @paramdef, @result OUTPUT
        SET @error = @@ERROR
        IF (@error<>0)
            begin
                SET @CNFMsgID = 1000    --"SQL error"
                GOTO ERROR_HANDLER
            end
        IF (@result > 0)
        /* some records use this value */
            begin
                SET @JobStatus = 2   --"VALIDATION WARNING"
                SET @CNFMsgID = 516  --"Some event/product combinations reference this value. Clear these references first.[EventsProductsConfig]"
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
            end


        /* validate dependency on [DependencyProducts] */
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@DependProductTable) + '] ' +
                   'WHERE DependencyProductID = ' + ltrim(@ProductsID)   
        SET @paramdef = ' @result int OUTPUT ' 
        EXEC sp_executesql @cmd, @paramdef, @result OUTPUT
        SET @error = @@ERROR
        IF (@error<>0)
            begin
                SET @CNFMsgID = 1000    --"SQL error"
                GOTO ERROR_HANDLER
            end
        IF (@result > 0)
        /* some records use this value */
            begin
                SET @JobStatus = 2   --"VALIDATION WARNING"
                SET @CNFMsgID = 521  --"Some values depend on this value as a replacement. Clear these references first.[DependencyProducts]"
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
            end


        /* validate dependency on [AgeEmpProductCarrier] */
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@AgeEmpCarrierTable) + '] ' +
                   'WHERE ProductsID = ' + ltrim(@ProductsID)   
        SET @paramdef = ' @result int OUTPUT ' 
        EXEC sp_executesql @cmd, @paramdef, @result OUTPUT
        SET @error = @@ERROR
        IF (@error<>0)
            begin
                SET @CNFMsgID = 1000    --"SQL error"
                GOTO ERROR_HANDLER
            end
        IF (@result > 0)
        /* some records use this value */
            begin
                SET @JobStatus = 2   --"VALIDATION WARNING"
                SET @CNFMsgID = 523  --"Some AgeEmpProdCarrierRules reference this value. Clear these references first.[AgeEmpProductCarrier]"
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
            end

        
        IF (@NYFlag = 1)
        begin
            /* validate dependency on [OEScheduleProducts] */
            SET @cmd = 'SELECT @result = count(*) ' +
                       'FROM [' + LTRIM(@CampDBName) + '].[dbo].[OEScheduleProducts] ' +
                       'WHERE ProductsID = ' + ltrim(@ProductsID)   
            SET @paramdef = ' @result int OUTPUT ' 
            EXEC sp_executesql @cmd, @paramdef, @result OUTPUT
            SET @error = @@ERROR
            IF (@error<>0)
                begin
                    SET @CNFMsgID = 1000    --"SQL error"
                    GOTO ERROR_HANDLER
                end
            IF (@result > 0)
            /* some records use this value */
                begin
                    SET @JobStatus = 2   --"VALIDATION WARNING"
                    SET @CNFMsgID = 527  --"Some OESchedules reference this product. Clear these references first.[OEScheduleProducts]"
                    EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                         @AuditLogonID, @JobID OUTPUT
                end


            /* validate dependency on [OEDefaults] */
            SET @cmd = 'SELECT @result = count(*) ' +
                       'FROM [' + LTRIM(@CampDBName) + '].[dbo].[OEDefaults] ' +
                       'WHERE ProductsID = ' + ltrim(@ProductsID)  
            SET @paramdef = ' @result int OUTPUT ' 
            EXEC sp_executesql @cmd, @paramdef, @result OUTPUT
            SET @error = @@ERROR
            IF (@error<>0)
                begin
                    SET @CNFMsgID = 1000    --"SQL error"
                    GOTO ERROR_HANDLER
                end
            IF (@result > 0)
            /* some records use this value */
                begin
                    SET @JobStatus = 2   --"VALIDATION WARNING"
                    SET @CNFMsgID = 526  --"Some OEDefaults reference this value. Clear these references first.[OEDefaults]"
                    EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                         @AuditLogonID, @JobID OUTPUT
                end
        
        
            /* validate dependency on [OEDefaultReplaceOptions] */
            SET @cmd = 'SELECT @result = count(*) ' +
                       'FROM [' + LTRIM(@CampDBName) + '].[dbo].[OEDefaultReplaceOptions] ' +
                       'WHERE ProductsID = ' + ltrim(@ProductsID)  
            SET @paramdef = ' @result int OUTPUT ' 
            IF (@error<>0)
                begin
                    SET @CNFMsgID = 1000    --"SQL error"
                    GOTO ERROR_HANDLER
                end
            IF (@result > 0)
            /* some records use this value */
                begin
                    SET @JobStatus = 2   --"VALIDATION WARNING"
                    SET @CNFMsgID = 528  --"Some OEDefaultReplaceOptions reference this value. Clear these references first.[OEDefaultReplaceOptions]"
                    EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                         @AuditLogonID, @JobID OUTPUT
                end
        end


        /** 2/27/2003 Start **/
        SET @cmd = ' Select @result = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsLevelsTable)+' WHere ProductsID = '+ltrim(@ProductsID)
        SET @paramdef = ' @result int Output '
        Exec sp_executesql @cmd,@paramdef,@result Output
		SET @error = @@ERROR
		IF (@error<>0)
			begin
				SET @CNFMsgID = 1000    --"SQL error"
				GOTO ERROR_HANDLER
			end
		IF (@result > 0)
		/* some records use this value */
			begin
				SET @JobStatus = 2   --"VALIDATION WARNING"
				SET @CNFMsgID = 542  --"Product depend on the Options Levels "
				EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
																					 @AuditLogonID, @JobID OUTPUT
			end
        

        SET @cmd = ' Select @result = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsLevelsTextTable)+' WHere ProductsID = '+ltrim(@ProductsID)
        SET @paramdef = ' @result int Output '
        Exec sp_executesql @cmd,@paramdef,@result Output
		SET @error = @@ERROR
		IF (@error<>0)
			begin
				SET @CNFMsgID = 1000    --"SQL error"
				GOTO ERROR_HANDLER
			end
		IF (@result > 0)
		/* some records use this value */
			begin
				SET @JobStatus = 2   --"VALIDATION WARNING"
				SET @CNFMsgID = 521  --"Product depend on the Options Levels "
				EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
																					 @AuditLogonID, @JobID OUTPUT
			end
        
        /** 2/27/2003 End**/
       
    END



/* BEGIN DELETES  */
IF (@JobStatus = 0)
/* passed validations */
BEGIN
    /* delete from [EmployersCustomizeMessage] */
    SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[EmployersCustomizeMessage] ' +
               'WHERE ProductsID = ' + ltrim(@ProductsID)  
    IF (@NYFlag = 0)
        SET @cmd = @cmd + ' AND CurrentAEFlag  = 0 '
    ELSE 
        SET @cmd = @cmd + ' AND CurrentAEFlag  = 1 '
   
    EXEC sp_executesql @cmd        
    SET @error = @@ERROR
    IF (@error<>0)
        begin
            SET @CNFMsgID = 1000    --"SQL error"
            GOTO ERROR_HANDLER
        end     


    /* update [Products] */
    SET @cmd = 'UPDATE [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@ProductsTable) + '] ' +
               'SET MaxProdVolumeCombinedID = 0 ' +
               'WHERE MaxProdVolumeCombinedID = ' + ltrim(@ProductsID) 
    EXEC sp_executesql @cmd        
    SET @error = @@ERROR
    IF (@error<>0)
        begin
            SET @CNFMsgID = 1000    --"SQL error"
            GOTO ERROR_HANDLER
        end 


	/* delete from [EmployersQuestion] */
    SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@EmployersQuestionTable) + '] ' +
               'WHERE ProductsID = ' + ltrim(@ProductsID)  
   
    EXEC sp_executesql @cmd        
    SET @error = @@ERROR
    IF (@error<>0)
        begin
            SET @CNFMsgID = 1000    --"SQL error"
            GOTO ERROR_HANDLER
        end     


    /* delete from [Products] */
    SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@ProductsTable) + '] ' +
               'WHERE ProductsID = ' + ltrim(@ProductsID)       
    EXEC sp_executesql @cmd        
    SET @error = @@ERROR
    IF (@error<>0)
        begin
            SET @CNFMsgID = 1000    --"SQL error"
            GOTO ERROR_HANDLER
        end 
    

    /* if COLONIAL DB -- perform additional remove */
    SET @cmd = 'SELECT @result = CampusConfigFlag FROM [' + ltrim(@CampDBName) + '].[dbo].[eeCampusConfig] '       
    SET @paramdef = ' @result int OUTPUT ' 
    EXEC sp_executesql @cmd, @paramdef, @result OUTPUT      
    SET @error = @@ERROR
    IF (@error<>0)
        begin
            SET @CNFMsgID = 1000    --"SQL error"
            GOTO ERROR_HANDLER
        end 

    IF (@result = 1)
    /* COLONIAL */
    begin
        /* Remove entry from ExternalPluginColumnMap if ProductsID does NOT exist anymore in both Products and NextYearProducts */
        /* see if ProductsID still exists in [Products/NYProducts] table */
        SET @cmd = 'SELECT @result = SUM(IDs) FROM ' +
                   '(SELECT count(*) AS IDs ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[Products] ' +
                   'WHERE (ProductsID = ' + ltrim(@ProductsID) + ') ' +         
                   'UNION ' +
                   'SELECT count(*) AS IDs ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[NextYearProducts] ' +              
                   'WHERE (ProductsID = ' + ltrim(@ProductsID) + ')) ' +
                   'AS ComboTable' 
        SET @paramdef = ' @result int OUTPUT ' 
        EXEC sp_executesql @cmd, @paramdef, @result OUTPUT
        SET @error = @@ERROR
        IF (@error<>0)
            begin
                SET @CNFMsgID = 1000    --"SQL error"
                GOTO ERROR_HANDLER
            end
    
        IF (@result = 0)
        /* ProductsID is not in Products/NYProducts anymore -- remove from ExternalPluginColumnMap */
            begin
                /* delete from [ExternalPluginColumnMap] */
                SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[ExternalPluginColumnMap] ' +
                           'WHERE Value = ' + ltrim(@ProductsID) + ' AND Name = ''ProductIDToBenefitName'''        
                EXEC sp_executesql @cmd        
                SET @error = @@ERROR
                IF (@error<>0)
                    begin
                        SET @CNFMsgID = 1000    --"SQL error"
                        GOTO ERROR_HANDLER
                    end 
            end
    end
END
ELSE
    GOTO EXIT_WITH_FAILURE
        


/****************************************************************************************************************/
/********************  'SUCCESS EXIT CODE' **********************************************************************/
/****************************************************************************************************************/
           
EXIT_WITH_SUCCESS:

    IF (@OutsideTrans = 0)
    /* commit ONLY OUTERMOST transaction */
        begin
            COMMIT TRANSACTION @stpName
            SET @CNFMsgID = 0    --"SUCCESS"
            SET @JobStatus = 0   --"SUCCESS" 
            /* LOG INFO */
            EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,
                                                                                @AuditLogonID, @JobID OUTPUT
           
            /* get result RS from the TOP LEVEL stored procedure (to avoid multiple RSs)  */
            EXEC dbo.cfg_Delete_GetLoggedInfo @JobID=@JobID, @JobStatus=@JobStatus
        end

    RETURN


/****************************************************************************************************************/
/********************  'ERROR EXIT CODE' ************************************************************************/
/****************************************************************************************************************/

/*  ERROR  */
ERROR_HANDLER:
    SET @JobStatus = 1    --"FAILED"
    /* LOG INFO */
    EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,
                                                                         @AuditLogonID, @JobID OUTPUT


/*  EXIT  */
EXIT_WITH_FAILURE:

    IF (@OutsideTrans = 0)
    /* REINSERT log info */
    /* rollback ONLY OUTERMOST transaction */
        begin
            /* OPEN STATIC CURSOR */
            DECLARE @SPName varchar(100)
            DECLARE LogCursor CURSOR STATIC TYPE_WARNING FOR
                SELECT CNFSPName, CNFParamList, CNFMsgID, CNFSysErrNum
                FROM [dbo].[CNF_DeleteLogMessages] WITH (READUNCOMMITTED) 
                WHERE CNFDeleteJobLogID = @JobID 
                ORDER BY CNFMsgSequence ASC
            OPEN LogCursor
            FETCH FIRST FROM LogCursor 
            INTO @SPName, @ParamList, @CNFMsgID, @error

        ROLLBACK TRANSACTION @stpName
            
            /* READ FROM CURSOR */
            WHILE @@FETCH_STATUS = 0
            begin
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @SPName, @ServerID, @ParamList, @CNFMsgID, @error,
                                                                                    @AuditLogonID, @JobID OUTPUT
                FETCH NEXT FROM LogCursor 
                INTO @SPName, @ParamList, @CNFMsgID, @error
            end
            CLOSE LogCursor
            DEALLOCATE LogCursor

            /* get result RS from the TOP LEVEL stored procedure (to avoid multiple RSs)  */
            EXEC dbo.cfg_Delete_GetLoggedInfo @JobID=@JobID, @JobStatus=@JobStatus
        end

    RETURN
GO

