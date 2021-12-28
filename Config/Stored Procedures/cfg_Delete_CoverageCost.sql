SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Delete_CoverageCost') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Delete_CoverageCost
GO
/***********************************************************************************************
MODIFICATION HISTORY
                                 
7/12/2002	Yevgeniy Belov

                Deletes ONE or ALL CoverageCosts for a product. 
                NYFlag = 0 - CurrentYear
                         1 - Next Year      	
                JobStatus = 0 - Success
                            1 - Failure 
                            2 - Canceled after references were found during validation
************************************************************************************************/


CREATE PROCEDURE dbo.cfg_Delete_CoverageCost (
    @ServerID int,
    @EmployersID int,
    @ProductsID int,
    @FormulaValuesID int = null, 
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
DECLARE @FormulaTable nvarchar(100)
DECLARE @FormulaValuesTable nvarchar(100)
DECLARE @FormulaValuesCostsTable nvarchar(100)



SET NOCOUNT ON


SET @stpName = Object_Name(@@ProcID)
SET @ParamList = '@EmployersID=' + LTRIM(@EmployersID) + ' ,@ProductsID=' + LTRIM(@ProductsID) +
                    ' ,@FormulaValuesID=' + ISNULL(LTRIM(@FormulaValuesID),'NULL') + ' ,@NYFlag=' + LTRIM(@NYFlag) +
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
        SET @FormulaTable = 'Formula'
        SET @FormulaValuesTable = 'FormulaValues'
        SET @FormulaValuesCostsTable = 'FormulaValuesCosts'
    end
ELSE
    begin
        SET @FormulaTable = 'NextYearFormula'
        SET @FormulaValuesTable = 'NextYearFormulaValues'
        SET @FormulaValuesCostsTable = 'NextYearFormulaValCosts'
    end


DECLARE @count int
IF (@FormulaValuesID > 0)
/* check if Formula(in FormulaValues) has more than one cost rule; if ONLY ONE--validate COVERAGES in case costs were
   calculated for this product before deleting (if it's the last entry, it's similar to removing ALL entries) */
    begin
        SET @cmd = 'SELECT @count = count(distinct FormulaValuesID) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@FormulaValuesTable) + '] ' +
                   'WHERE ProductsID = ' + ltrim(@ProductsID)
        SET @paramdef = ' @count int OUTPUT ' 
        EXEC sp_executesql @cmd, @paramdef, @count OUTPUT
        SET @error = @@ERROR
        IF (@error<>0)
            begin
                SET @CNFMsgID = 1000    --"SQL error"
                GOTO ERROR_HANDLER
            end
    end

/* VALIDATE DEPENDENCIES BEFORE DELETING */
IF ((@FormulaValuesID IS NULL) OR (@count = 1))
    begin
        /* validate dependency on COVERAGES */
        --@ParamComboID=1 --> validation on [ProdID]
        EXEC dbo.cfg_Delete_ValidateCoverages @ServerID=@ServerID, @EmployersID=@EmployersID, @ProductsID=@ProductsID,
                                              @ParamComboID=1, @CampDBName=@CampDBName, @NYFlag=@NYFlag,
                                              @AuditLogonID=@AuditLogonID,
                                              @JobID=@JobID OUTPUT, @JobStatus=@JobStatus OUTPUT
        SET @error = @@ERROR
        IF (@error<>0)
            begin
                SET @CNFMsgID = 1000    --"SQL error"
                GOTO ERROR_HANDLER
            end
    end


/* BEGIN DELETES  */
IF (@JobStatus = 0)
/* passed validations */
BEGIN
    IF ((@FormulaValuesID IS NULL) OR (@FormulaValuesID = 0))
    /* We'll delete ALL formula costs(FV,FVC) and formula/product combo(Formula) for a certain formula(KeyCombination). */
        begin
            /* delete from [FormulaValues] */
            SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@FormulaValuesTable) + '] ' +
                       'WHERE ProductsID = ' + ltrim(@ProductsID)    
            EXEC sp_executesql @cmd        
            SET @error = @@ERROR
            IF (@error<>0)
                begin
                    SET @CNFMsgID = 1000    --"SQL error"
                    GOTO ERROR_HANDLER
                end     


            /* delete from [FormulaValuesCosts] */
            /* When delete ALL formula costs, need to delete records from FormulaValues(FV) before removing info from
               FormulaValuesCosts(FVC). However, to delete all applicable values from FVC, need info from FV (FV_FK_on_FVC).
               Solution: delete records from FV (see above), then remove values from FVC that are NOT in FV. */
            SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@FormulaValuesCostsTable) + '] ' +
                       'WHERE FormulaValuesID NOT IN (SELECT distinct FormulaValuesID ' +
                       '                              FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@FormulaValuesTable) + ']) '
            EXEC sp_executesql @cmd        
            SET @error = @@ERROR
            IF (@error<>0)
                begin
                    SET @CNFMsgID = 1000    --"SQL error"
                    GOTO ERROR_HANDLER
                end


            /* delete from [Formula] */
            SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@FormulaTable) + '] ' +
                       'WHERE ProductsID = ' + ltrim(@ProductsID)    
            EXEC sp_executesql @cmd        
            SET @error = @@ERROR
            IF (@error<>0)
                begin
                    SET @CNFMsgID = 1000    --"SQL error"
                    GOTO ERROR_HANDLER
                end
        end
    ELSE
    /* delete ONE cost */
        begin
            /* delete from [FormulaValues] */
            SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@FormulaValuesTable) + '] ' +
                       'WHERE ProductsID = ' + ltrim(@ProductsID) + ' AND FormulaValuesID = ' + ltrim(@FormulaValuesID)    
            EXEC sp_executesql @cmd        
            SET @error = @@ERROR
            IF (@error<>0)
            begin
                SET @CNFMsgID = 1000    --"SQL error"
                GOTO ERROR_HANDLER
            end     

            /* delete from [FormulaValuesCosts] */
            SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@FormulaValuesCostsTable) + '] ' +
                       'WHERE FormulaValuesID = ' + ltrim(@FormulaValuesID)  
            EXEC sp_executesql @cmd        
            SET @error = @@ERROR
            IF (@error<>0)
            begin
                SET @CNFMsgID = 1000    --"SQL error"
                GOTO ERROR_HANDLER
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

/* give permissions to "Config" application */
GRANT  EXECUTE  ON [dbo].[cfg_Delete_CoverageCost]  TO [configuser]
GO