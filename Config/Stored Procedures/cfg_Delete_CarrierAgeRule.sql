SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Delete_CarrierAgeRule') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Delete_CarrierAgeRule
GO
/***********************************************************************************************
MODIFICATION HISTORY
                                 
7/12/2002	Yevgeniy Belov

                Deletes ONE or ALL CarrierAgeRules.
                If @AgeRecordID is null, delete all records for @AgeReduceRuleID
               	NYFlag = 0 - CurrentYear
                         1 - Next Year
                JobStatus = 0 - Success
                            1 - Failure 
                            2 - Canceled after references were found during validation
************************************************************************************************/


CREATE PROCEDURE dbo.cfg_Delete_CarrierAgeRule (
    @ServerID int,
    @EmployersID int,
    @ProductsID int,
    @AgeEmpProdID int = null, 
    @CarriersID int = null,  --mendatory if @AgeEmpProdID supplied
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
DECLARE @AgeEmpProductCarrierTable nvarchar(100)


SET NOCOUNT ON

SET @stpName = Object_Name(@@ProcID)
SET @ParamList = '@EmployersID=' + LTRIM(@EmployersID) + ' ,@ProductsID=' + LTRIM(@ProductsID) +
                 ' ,@AgeEmpProductID=' + ISNULL(LTRIM(@AgeEmpProdID),'NULL') + ' ,@CarriersID=' + 
                 ISNULL(LTRIM(@CarriersID),'NULL') + ' ,@NYFlag=' + LTRIM(@NYFlag) + 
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
IF ((@NYFlag NOT IN (0,1)) OR ((@AgeEmpProdID > 0) AND (@CarriersID IS NULL)))
    begin
        SET @CNFMsgID = 4    --"INVALID parameters"
        GOTO ERROR_HANDLER
    end


IF (@NYFlag = 0)
    begin
        SET @AgeEmpProductCarrierTable = 'AgeEmpProductCarrier'
    end
ELSE
    begin
        SET @AgeEmpProductCarrierTable = 'NextYearAgeEmpProductCarrier'
    end


/* VALIDATE DEPENDENCIES BEFORE DELETING*/
DECLARE @ParamComboID int
IF (@AgeEmpProdID > 0)
/* will delete only one record, so need finer validation:-- on OptID (derived from ProdID+CarrierID), not just ProdID */
    SET @ParamComboID = 6 --validation on [ProdID]+[CarrierID]
ELSE
    SET @ParamComboID = 1 --validation on [ProdID]
    
EXEC dbo.cfg_Delete_ValidateCoverages @ServerID=@ServerID, @EmployersID=@EmployersID, @ProductsID=@ProductsID,
                                      @CarriersID=@CarriersID, @ParamComboID=@ParamComboID,
                                      @CampDBName=@CampDBName, @NYFlag=@NYFlag, @AuditLogonID=@AuditLogonID,
                                      @JobID=@JobID OUTPUT, @JobStatus=@JobStatus OUTPUT
SET @error = @@ERROR
IF (@error<>0)
    begin
        SET @CNFMsgID = 1000    --"SQL error"
        GOTO ERROR_HANDLER
    end


/* BEGIN DELETES  */
IF (@JobStatus = 0)
/* passed validations */
BEGIN
    /* delete from AgeEmpProductCarrier */
    SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@AgeEmpProductCarrierTable) + '] '               
    IF (@AgeEmpProdID > 0)
        begin
            SET @cmd = @cmd + ' WHERE AgeEmpProdID = ' + ltrim(@AgeEmpProdID)
        end
    ELSE
        begin
            SET @cmd = @cmd + ' WHERE ProductsID = ' + ltrim(@ProductsID) 
        end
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
GRANT  EXECUTE  ON [dbo].[cfg_Delete_CarrierAgeRule]  TO [configuser]
GO