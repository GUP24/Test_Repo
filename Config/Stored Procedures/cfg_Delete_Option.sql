SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Delete_Option') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Delete_Option
GO
/***********************************************************************************************
MODIFICATION HISTORY
                                 
7/12/2002	Yevgeniy Belov

                Deletes ONE Option for a product. 
                NYFlag = 0 - CurrentYear
                         1 - Next Year      	
                JobStatus = 0 - Success
                            1 - Failure 
                            2 - Canceled after references were found during validation
1/8/2003 Yogesh
		The NewHireDefaultOption logic is no longer required as the field is not available in the 
		Products page
2/27/2003 Yogesh
	While deleting the Option , need to also check whether there is data in the Level tables
2/28/2003 yogesh
	The OEDefaultOptionID validation has been removed as it is no longer available in 5.0
************************************************************************************************/


CREATE PROCEDURE dbo.cfg_Delete_Option (
    @ServerID int,
    @EmployersID int,
    @ProductsID int,
    @OptionsID int,
    @NYFlag int = 0,
    @AuditLogonID int,
    @JobID int OUTPUT,
    @JobStatus int OUTPUT
)
WITH ENCRYPTION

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
DECLARE @ClassesOptionsTable nvarchar(100)
DECLARE @EmpWaitRuleTable nvarchar(100)
DECLARE @FormulaValuesTable nvarchar(100)
DECLARE @OptionCoverLevelTable nvarchar(100)
DECLARE @DependProductTable nvarchar(100)
DECLARE @EmpNegOptionsTable nvarchar(100)
DECLARE @columnName nvarchar(50)
DECLARE @EmpLocationOptionsTable nvarchar(100)
DECLARE @EmpStateOptionsTable nvarchar(100)
DECLARE @EmpZipCodeOptionsTable nvarchar(100)
DECLARE @ProductsTable nvarchar(100)
DECLARE @OptionsTable nvarchar(100)
DECLARE @OptionsLevelsTable nvarchar(100)
DECLARE @OptionsLevelsTextTable nvarchar(100)



SET NOCOUNT ON


SET @stpName = Object_Name(@@ProcID)
SET @ParamList = '@EmployersID=' + LTRIM(@EmployersID) + ' ,@ProductsID=' + LTRIM(@ProductsID) +
                    ' ,@OptionsID=' + LTRIM(@OptionsID) + ' ,@NYFlag=' + LTRIM(@NYFlag) + 
                    ' ,@JobID=' + ISNULL(LTRIM(@JobID),'NULL')
SET @JobStatus = 0    --"SUCCESS"
SET @error = 0        --"NO SYSTEM ERRORS"


/*  GET DB NAME  */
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
        SET @ClassesOptionsTable = 'ClassesOptions'
        SET @EmpWaitRuleTable = 'EmployersWaitingRule'
        SET @FormulaValuesTable = 'FormulaValues'
        SET @OptionCoverLevelTable = 'OptionsCoverageLevels'
        SET @DependProductTable = 'DependencyProducts'
        SET @EmpNegOptionsTable = 'EmployersNegativesOptions'
        SET @columnName = 'OptionsID'
        SET @EmpLocationOptionsTable = 'EmployersLocationOptions'
        SET @EmpStateOptionsTable = 'EmployersStateOptions'
        SET @EmpZipCodeOptionsTable = 'EmployersZipCodesOptions'
        SET @ProductsTable = 'Products'
        SET @OptionsTable = 'Options'
        SET @OptionsLevelsTable = 'OptionsLevels'
        SET @OptionsLevelsTextTable = 'OptionsLevelsText'
    end
ELSE
    begin
        SET @ClassesOptionsTable = 'NextYearClassesOptions'
        SET @EmpWaitRuleTable = 'NextYearEmployersWaitingRule'
        SET @FormulaValuesTable = 'NextYearFormulaValues'
        SET @OptionCoverLevelTable = 'NextYearOptionsCvgLevels'
        SET @DependProductTable = 'NextYearDependencyProducts'
        SET @EmpNegOptionsTable = 'NextYearEmpNegOptions'
        SET @columnName = 'ReplaceOptionsID'
        SET @EmpLocationOptionsTable = 'NextYearEmpLocationOptions'
        SET @EmpStateOptionsTable = 'NextYearEmpStateOpts'
        SET @EmpZipCodeOptionsTable = 'NextYearEmpZipCodesOpts'
        SET @ProductsTable = 'NextYearProducts'
        SET @OptionsTable = 'NextYearOptions'
        SET @OptionsLevelsTable = 'NextYearOptionsLevels'
        SET @OptionsLevelsTextTable = 'NextYearOptionsLevelsText'
    end


/* VALIDATE DEPENDENCIES BEFORE DELETING */
/* validate dependency on COVERAGES */
-- @ParamComboID=2 --> validation on [OptID]
EXEC dbo.cfg_Delete_ValidateCoverages @ServerID=@ServerID, @EmployersID=@EmployersID, @OptionsID=@OptionsID,
                                      @ParamComboID=2, @CampDBName=@CampDBName, @NYFlag=@NYFlag, @AuditLogonID=@AuditLogonID,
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
        /* get a count of OptID from [ClassesOptions] */
        SET @cmd = 'SELECT @result = count(distinct OptionsID) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@ClassesOptionsTable) + '] ' +
                   'WHERE (ProductsID = ' + ltrim(@ProductsID) + ' AND OptionsID <> ' + ltrim(@OptionsID) + ') '     
        SET @paramdef = ' @result int OUTPUT ' 
        EXEC sp_executesql @cmd, @paramdef, @result OUTPUT
        SET @error = @@ERROR
        IF (@error<>0)
            begin
                SET @CNFMsgID = 1000    --"SQL error"
                GOTO ERROR_HANDLER
            end
        IF (@result = 0)
            begin
            /* only ONE option for a product--validate dependency on [EmployersWaitingRule] because classes for
               an EmpWaitRule would come from this option */
                SET @cmd = 'SELECT @result = count(*) ' +
                           'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@EmpWaitRuleTable) + '] ' +
                           'WHERE ProductID = ' + ltrim(@ProductsID)    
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
                        SET @CNFMsgID = 515  --"Some EmpWaitingRules reference this product. Clear these references first.[EmployersWaitingRule]"
                        EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                         @AuditLogonID, @JobID OUTPUT
                    end
            end

        
        /* validate dependency on [FormulaValues] */
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@FormulaValuesTable) + '] ' +
                   'WHERE (ProductsID = ' + ltrim(@ProductsID) + ' AND eeTableKeysID = 2 AND KeyValue = ' + ltrim(@OptionsID) + ') '    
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
                SET @CNFMsgID = 519  --"Some formulas reference this option. Clear these references first.[FormulaValues]"
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
            end


        /* validate dependency on [OptionsCoverageLevels] */
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@OptionCoverLevelTable) + '] ' +
                   'WHERE OptionsID = ' + ltrim(@OptionsID)   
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
                SET @CNFMsgID = 520  --"Some coverage levels reference this option. Clear these references first.[OptionsCoverageLevels]"
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
            end


        /* validate dependency on [DependencyProducts] */
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@DependProductTable) + '] ' +
                   'WHERE DependencyOptionsID = ' + ltrim(@OptionsID)   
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
                SET @CNFMsgID = 521  --"Some options depend on this option as a replacement. Clear these references first.[DependencyProducts]"
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
            end


        /* validate dependency on [EmployersNegativeOptions] */
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@EmpNegOptionsTable) + '] ' +
                   'WHERE NegativeOptionsID = ' + ltrim(@OptionsID)   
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
                SET @CNFMsgID = 524  --"Some options depend on this option as a replacement. Clear these references first.[NegativeOptions]"
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
            end


        /* validate dependency on [OEDefaultReplaceOptions] */
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[OEDefaultReplaceOptions] ' +
                   'WHERE ' + ltrim(@columnName) + ' = ' + ltrim(@OptionsID)   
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
                SET @CNFMsgID = 525  --"Some options depend on this option as a replacement. Clear these references first.[OEDefaultReplaceOptions]"
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
            end


        /** 2/28/2003 START
        IF (@NYFlag = 1)
        begin
             validate dependency on [OEDefaults] 
            SET @cmd = 'SELECT @result = count(*) ' +
                       'FROM [' + LTRIM(@CampDBName) + '].[dbo].[OEDefaults] ' +
                       'WHERE OEDefaultOptionID = ' + ltrim(@OptionsID)   
            SET @paramdef = ' @result int OUTPUT ' 
            EXEC sp_executesql @cmd, @paramdef, @result OUTPUT
            SET @error = @@ERROR
            IF (@error<>0)
                begin
                    SET @CNFMsgID = 1000    --"SQL error"
                    GOTO ERROR_HANDLER
                end
            IF (@result > 0)
             some records use this value
                begin
                    SET @JobStatus = 2   --"VALIDATION WARNING"
                    SET @CNFMsgID = 526  --"Some options depend on this option as a replacement. Clear these references first.[OEDefaults]"
                    EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                         @AuditLogonID, @JobID OUTPUT
                end
        end**/
        /** 2/28/2003 END**/
        /** 2/27/2003 Start **/
        SET @cmd = ' Select @result = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsLevelsTable)+' WHere OptionsID = '+ltrim(@OptionsID)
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
				SET @CNFMsgID = 541  --"Some options depend on the Options Levels "
				EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
																					 @AuditLogonID, @JobID OUTPUT
			end
        

        SET @cmd = ' Select @result = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsLevelsTextTable)+' WHere OptionsID = '+ltrim(@OptionsID)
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
				SET @CNFMsgID = 541  --"Some options depend on the Options Levels "
				EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
																					 @AuditLogonID, @JobID OUTPUT
			end
        
        /** 2/27/2003 End**/
    END



/* BEGIN DELETES  */
IF (@JobStatus = 0)
/* passed validations */
BEGIN
    /* delete from [DependencyProducts] */
    SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@DependProductTable) + '] ' +
               'WHERE PrimaryOptionsID = ' + ltrim(@OptionsID)     
    EXEC sp_executesql @cmd        
    SET @error = @@ERROR
    IF (@error<>0)
        begin
            SET @CNFMsgID = 1000    --"SQL error"
            GOTO ERROR_HANDLER
        end     


    /* delete from [EmployersNegativeOptions] */
    SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@EmpNegOptionsTable) + '] ' +
               'WHERE OptionsID = ' + ltrim(@OptionsID)       
    EXEC sp_executesql @cmd        
    SET @error = @@ERROR
    IF (@error<>0)
        begin
            SET @CNFMsgID = 1000    --"SQL error"
            GOTO ERROR_HANDLER
        end 


    /* delete from [EmployersLocationOptions] */
    SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@EmpLocationOptionsTable) + '] ' +
               'WHERE OptionsID = ' + ltrim(@OptionsID)       
    EXEC sp_executesql @cmd        
    SET @error = @@ERROR
    IF (@error<>0)
        begin
            SET @CNFMsgID = 1000    --"SQL error"
            GOTO ERROR_HANDLER
        end 
        
    
    /* delete from [EmployersStateOptions] */
    SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@EmpStateOptionsTable) + '] ' +
               'WHERE OptionsID = ' + ltrim(@OptionsID)       
    EXEC sp_executesql @cmd        
    SET @error = @@ERROR
    IF (@error<>0)
        begin
            SET @CNFMsgID = 1000    --"SQL error"
            GOTO ERROR_HANDLER
        end 


    /* delete from [EmployersZipCodesOptions] */
    SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@EmpZipCodeOptionsTable) + '] ' +
               'WHERE OptionsID = ' + ltrim(@OptionsID)       
    EXEC sp_executesql @cmd        
    SET @error = @@ERROR
    IF (@error<>0)
        begin
            SET @CNFMsgID = 1000    --"SQL error"
            GOTO ERROR_HANDLER
        end 


    /* delete from [ClassesOptions] */
    SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@ClassesOptionsTable) + '] ' +
               'WHERE OptionsID = ' + ltrim(@OptionsID)       
    EXEC sp_executesql @cmd        
    SET @error = @@ERROR
    IF (@error<>0)
        begin
            SET @CNFMsgID = 1000    --"SQL error"
            GOTO ERROR_HANDLER
        end 


    /* update [Products] */
    /** This logic is no longer in use **/
    /**
    SET @cmd = 'UPDATE [' + ltrim(@CampDBName) + '].[dbo].[' + @ProductsTable + '] ' +
                  'SET NewHireDefaultOptionID = NULL, NewHireDefaultCoverageID = NULL ' +
                  'WHERE NewHireDefaultOptionID = ' + LTRIM(@OptionsID) 
    EXEC sp_executesql @cmd        
    SET @error = @@ERROR
   IF (@error<>0)
        begin
            SET @CNFMsgID = 1000    --"SQL error"
            GOTO ERROR_HANDLER
        end
	**/
    
    /* delete from [Options] */
    SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@OptionsTable) + '] ' +
               'WHERE OptionsID = ' + ltrim(@OptionsID)       
    EXEC sp_executesql @cmd        
    SET @error = @@ERROR
    IF (@error<>0)
        begin
            SET @CNFMsgID = 1000    --"SQL error"
            GOTO ERROR_HANDLER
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

/* give permissions to "Config" application */
GRANT  EXECUTE  ON [dbo].[cfg_Delete_Option]  TO [configuser]
GO