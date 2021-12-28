SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Delete_EventProdConfig') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Delete_EventProdConfig
GO
/***********************************************************************************************
MODIFICATION HISTORY
                                 
7/12/2002	Yevgeniy Belov

                Deletes ALL Event/Product combo for a  product or ONE Event/Product combo for a 
                certain event.
                NYFlag = 0 - CurrentYear
                         1 - Next Year           	
                JobStatus = 0 - Success
                            1 - Failure 
                            2 - Canceled after references were found during validation
************************************************************************************************/


CREATE PROCEDURE dbo.cfg_Delete_EventProdConfig (
    @ServerID int,
    @EmployersID int,
    @ProductsID int,
    @eeEventsID int = null, 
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
DECLARE @EventsProductsConfigTable nvarchar(100)
DECLARE @EmployersWaitingRule nvarchar(100)



SET NOCOUNT ON


SET @stpName = Object_Name(@@ProcID)
SET @ParamList = '@EmployersID=' + LTRIM(@EmployersID) + ' ,@ProductsID=' + LTRIM(@ProductsID) +
                    ' ,@eeEventsID=' + ISNULL(LTRIM(@eeEventsID),'NULL') + ' ,@NYFlag=' + LTRIM(@NYFlag) +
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
        SET @EmployersWaitingRule = 'EmployersWaitingRule'
        SET @EventsProductsConfigTable = 'EventsProductsConfig'
    end
ELSE
    begin
        SET @EmployersWaitingRule = 'NextYearEmployersWaitingRule'
        SET @EventsProductsConfigTable = 'NextYearEventsProductsConfig'
    end


/* VALIDATE DEPENDENCIES BEFORE DELETING*/
DECLARE @ParamComboID int
IF (@eeEventsID > 0)
    SET @ParamComboID = 5 --validation on [ProdID]+[eeEventsID]
ELSE
    SET @ParamComboID = 1 --validation on [ProdID]
    
/* validate dependency on COVERAGES */
EXEC dbo.cfg_Delete_ValidateCoverages @ServerID=@ServerID, @EmployersID=@EmployersID, @ProductsID=@ProductsID,
                                      @eeEventsID=@eeEventsID, @ParamComboID=@ParamComboID, @CampDBName=@CampDBName, 
                                      @NYFlag=@NYFlag, @AuditLogonID=@AuditLogonID,
                                      @JobID=@JobID OUTPUT, @JobStatus=@JobStatus OUTPUT
SET @error = @@ERROR
IF (@error<>0)
    begin
        SET @CNFMsgID = 1000    --"SQL error"
        GOTO ERROR_HANDLER
    end


IF (@JobStatus <> 1)
/* continue validations even if they failed above -- give user ALL validation violations */
    begin
        /* validate dependency on [EmployersWaitingRule] */
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@EmployersWaitingRule) + '] ' +
                   'WHERE EmployersID = ' + ltrim(@EmployersID) + ' AND ProductID = ' + ltrim(@ProductsID) 
        IF (@eeEventsID > 0)
            SET @cmd = @cmd + ' AND eeEventID = ' + ltrim(@eeEventsID)   
   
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
                SET @CNFMsgID = 515  --"Some EmpWaitingRules reference this event/product combination. Clear these references first.[EmployersWaitingRule]"
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
            end
    end



/* BEGIN DELETES  */
IF (@JobStatus = 0)
/* passed validations */
BEGIN
    /* delete from EmployersEvents */
    SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@EventsProductsConfigTable) + '] ' +
               'WHERE EmployersID = ' + ltrim(@EmployersID) + ' AND ProductsID = ' + ltrim(@ProductsID) 
    IF (@eeEventsID > 0)
            SET @cmd = @cmd + ' AND eeEventsID = ' + ltrim(@eeEventsID)  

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
GRANT  EXECUTE  ON [dbo].[cfg_Delete_EventProdConfig]  TO [configuser]
GO