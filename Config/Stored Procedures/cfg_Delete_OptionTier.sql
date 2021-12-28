SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Delete_OptionTier') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Delete_OptionTier
GO
/***********************************************************************************************
MODIFICATION HISTORY
                                 
7/12/2002	Yevgeniy Belov

                Deletes ONE or ALL coverage levels for an option. 
                NYFlag = 0 - CurrentYear
                         1 - Next Year      	
                JobStatus = 0 - Success
                            1 - Failure 
                            2 - Canceled after references were found during validation
 1/8/2003 Yogesh
 	The NewHireDefaultCoverage Update is no longer in use as the NewHireDefaultCoverageID field is not available in Products table
 	
 	2/28/2003 yogesh The OEDefaultOptionID validation has been commented as this field is no longer available in 5.0
************************************************************************************************/


CREATE PROCEDURE dbo.cfg_Delete_OptionTier (
    @ServerID int,
    @EmployersID int,
    @ProductsID int,
    @OptionsID int,
    @eeCoverLevelID int = null,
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
DECLARE @FormulaValuesTable nvarchar(100)
DECLARE @OptCoverLevelTable nvarchar(100)
DECLARE @ProductsTable nvarchar(100)


SET NOCOUNT ON


SET @stpName = Object_Name(@@ProcID)
SET @ParamList = '@EmployersID=' + LTRIM(@EmployersID) + ' ,@ProductsID=' + LTRIM(@ProductsID) +
                    ' ,@OptionsID=' + LTRIM(@OptionsID) + ' ,@eeCoverLevelID=' + ISNULL(LTRIM(@eeCoverLevelID),'NULL') + 
                    ' ,@NYFlag=' + LTRIM(@NYFlag) + ' ,@JobID=' + ISNULL(LTRIM(@JobID),'NULL')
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
        SET @FormulaValuesTable = 'FormulaValues'
        SET @OptCoverLevelTable = 'OptionsCoverageLevels'
        SET @ProductsTable = 'Products'
    end
ELSE
    begin
        SET @FormulaValuesTable = 'NextYearFormulaValues'
        SET @OptCoverLevelTable = 'NextYearOptionsCvgLevels'
        SET @ProductsTable = 'NextYearProducts'
    end


/* VALIDATE DEPENDENCIES BEFORE DELETING */
/* validate dependency on COVERAGES */
DECLARE @ParamComboID int
IF (@eeCoverLevelID > 0)
/* will delete only one record, so need finer validation: on OptID (derived from ProdID+CarrierID), not just ProdID */
    SET @ParamComboID = 4 --validation on [OptID]+[eeCoverLevelID]
ELSE
    SET @ParamComboID = 2 --validation on [OptID]

EXEC dbo.cfg_Delete_ValidateCoverages @ServerID=@ServerID, @EmployersID=@EmployersID, @OptionsID=@OptionsID, 
                                      @eeCoverLevelID=@eeCoverLevelID, @ParamComboID=@ParamComboID, 
                                      @CampDBName=@CampDBName, @NYFlag=@NYFlag, @AuditLogonID=@AuditLogonID,
                                      @JobID=@JobID OUTPUT, @JobStatus=@JobStatus OUTPUT
SET @error = @@ERROR
IF (@error<>0)
    begin
        SET @CNFMsgID = 1000    --"SQL error"
        GOTO ERROR_HANDLER
    end


DECLARE @cmdWhere nvarchar(200)
IF (@eeCoverLevelID > 0)
        SET @cmdWhere = ' = ' + ltrim(@eeCoverLevelID) 
ELSE
    begin
        SET @cmdWhere = ' IN (SELECT eeCoverageLevelsID  ' +                
                             'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@OptCoverLevelTable) + '] ' +
                             'WHERE OptionsID = ' + ltrim(@OptionsID) + ') '
    end

IF (@JobStatus <> 1)
/* continue validations even if they failed above -- give user ALL validation violations */
    BEGIN
        /* validate dependency on [FormulaValues] */
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@FormulaValuesTable) + '] ' +
                   'WHERE (ProductsID = ' + ltrim(@ProductsID) + ' AND eeTableKeysID = 2 AND ' +
                   '       KeyValue = ' + ltrim(@OptionsID) + ' AND FormulaValuesID IN ' +
                   '    (SELECT FormulaValuesID ' + 
                   '     FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@FormulaValuesTable) + '] ' +
                   '     WHERE (ProductsID = ' + ltrim(@ProductsID) + ' AND eeTableKeysID = 4 AND KeyValue ' + @cmdWhere + '))) ' 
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
                SET @CNFMsgID = 519  --"Some formulas reference this coverage level. Clear these references first.[FormulaValues]"
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
            end
    
    /** 2/28/2003 START**/
        /**-IF (@NYFlag = 1)
        begin**/
            /* validate dependency on [OEDefaults] */
            /**SET @cmd = 'SELECT @result = count(*) ' +
                       'FROM [' + LTRIM(@CampDBName) + '].[dbo].[OEDefaults] ' +
                       'WHERE OEDefaultOptionID = ' + ltrim(@OptionsID) 
            IF (@eeCoverLevelID > 0)
                SET @cmd = @cmd + ' AND OEDefaultCoverageID = ' + ltrim(@eeCoverLevelID)  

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
                    SET @CNFMsgID = 526  --"Some OEDefaults reference this value. Clear these references first.[OEDefaults]"
                    EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                         @AuditLogonID, @JobID OUTPUT
                end
        end**/
    END
	/** 2/28/2003 END**/

/* BEGIN DELETES  */
IF (@JobStatus = 0)
/* passed validations */
BEGIN
    /* update [Products] */
    /** No longer in use
    SET @cmd = 'UPDATE [' + ltrim(@CampDBName) + '].[dbo].[' + @ProductsTable + '] ' +
                  'SET NewHireDefaultCoverageID = NULL ' +
                  'WHERE (NewHireDefaultCoverageID ' + @cmdWhere + ')'
    EXEC sp_executesql @cmd        
    SET @error = @@ERROR
   IF (@error<>0)
        begin
            SET @CNFMsgID = 1000    --"SQL error"
            GOTO ERROR_HANDLER
        end**/
    
    /* delete from [OptionsCoverageLevels] */
    SET @cmd = 'DELETE FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@OptCoverLevelTable) + '] ' +
               'WHERE OptionsID = ' + ltrim(@OptionsID)  
    IF (@eeCoverLevelID > 0)
        SET @cmd = @cmd + ' AND eeCoverageLevelsID = ' + ltrim(@eeCoverLevelID)
   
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
GRANT  EXECUTE  ON [dbo].[cfg_Delete_OptionTier]  TO [configuser]
GO