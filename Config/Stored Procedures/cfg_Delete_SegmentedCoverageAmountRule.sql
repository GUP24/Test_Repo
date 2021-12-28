SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Delete_SegmentedCoverageAmountRule') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Delete_SegmentedCoverageAmountRule
GO
/***********************************************************************************************
MODIFICATION HISTORY
                                 
7/12/2002	Yevgeniy Belov

                Deletes SegCoverAmntRule or SegCoverAmntRecord.
                If @SegmentedCoverageRecordID is null, delete all records for SegCoverAmntRULE
               	NYFlag = 0 - CurrentYear
                         1 - Next Year
                JobStatus = 0 - Success
                            1 - Failure 
                            2 - Canceled after references were found during validation
************************************************************************************************/


CREATE PROCEDURE dbo.cfg_Delete_SegmentedCoverageAmountRule (
    @ServerID int,
    @EmployersID int,
    @SegmentedCoverageAmountID int,
    @SegmentedCoverageRecordID int = null,   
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
DECLARE @OptionsTable nvarchar(100)
DECLARE @SegmentedCoverageAmountTable nvarchar(100)


SET NOCOUNT ON


SET @stpName = Object_Name(@@ProcID)
SET @ParamList = '@EmployersID=' + LTRIM(@EmployersID) + ' ,@SegmentedCoverageAmountID=' + 
                    LTRIM(@SegmentedCoverageAmountID) + ' ,@SegmentedCoverageRecordID=' + 
                    ISNULL(LTRIM(@SegmentedCoverageRecordID),'NULL') + ' ,@NYFlag=' + LTRIM(@NYFlag) + ' ,@JobID=' + 
                    ISNULL(LTRIM(@JobID),'NULL') 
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
        SET @OptionsTable = 'Options'
        SET @SegmentedCoverageAmountTable = 'SegmentedCoverageAmount'
    end
ELSE
    begin
        SET @OptionsTable = 'NextYearOptions'
        SET @SegmentedCoverageAmountTable = 'NextYearSegmentedCoverageAmount'
    end
    

DECLARE @count int
IF (@SegmentedCoverageRecordID > 0)
/* check if SegCoverAmntRule has more than ONE record; if ONLY ONE--validate before deleting*/
    begin
        SET @cmd = 'SELECT @count = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@SegmentedCoverageAmountTable) + '] ' +
                   'WHERE SegmentedCoverageAmountID = ' + ltrim(@SegmentedCoverageAmountID)
        SET @paramdef = ' @count int OUTPUT ' 
        EXEC sp_executesql @cmd, @paramdef, @count OUTPUT
        SET @error = @@ERROR
        IF (@error<>0)
            begin
                SET @CNFMsgID = 1000    --"SQL error"
                GOTO ERROR_HANDLER
            end
    end


/* VALIDATE DEPENDENCIES BEFORE DELETING*/
IF ((@SegmentedCoverageRecordID IS NULL) OR (@count = 1))
    begin
        /* validate dependencies on [OPTIONS] table */
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@OptionsTable) + '] ' +
                   'WHERE SegmentedCoverageAmountRuleID = ' + ltrim(@SegmentedCoverageAmountID)             
        SET @paramdef = ' @result int OUTPUT ' 
        EXEC sp_executesql @cmd, @paramdef, @result OUTPUT
        SET @error = @@ERROR
        IF (@error<>0)
            begin
                SET @CNFMsgID = 1000    --"SQL error"
                GOTO ERROR_HANDLER
            end
        IF (@result > 0)
        /* some options use this rule */
            begin
                SET @JobStatus = 2   --"VALIDATION WARNING"
                SET @CNFMsgID = 505  --"Some options reference this SegCoverAmntRule. Clear these references first.[OPTIONS]"
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
            end
    end


/* BEGIN DELETES  */
IF (@JobStatus = 0)
/* passed validations */
BEGIN
        /* delete from SegmentedCoverageAmount */
        SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@SegmentedCoverageAmountTable) + '] ' +
                      'WHERE SegmentedCoverageAmountID = ' + ltrim(@SegmentedCoverageAmountID)
        IF (@SegmentedCoverageRecordID > 0)
        begin
            SET @cmd = @cmd + ' AND SegmentedCoverageRecordID = ' + ltrim(@SegmentedCoverageRecordID)
        end
        EXEC sp_executesql @cmd        
        SET @error = @@ERROR
        IF (@error<>0)
        begin
            SET @CNFMsgID = 1000    --"SQL error"
            GOTO ERROR_HANDLER
        end


        --IF ((@SegmentedCoverageRecordID IS NULL) OR (@count = 1))  
        /* deleted rule, so update references in Options--set SegCoverRuleID=0 AND SegCoverAmntFlag=0 */
        /*
        begin
            SET @cmdOpt = 'UPDATE [' + ltrim(@CampDBName) + '].[dbo].[' + @OptionsTable + '] ' +
                          'SET SegmentedCoverageAmountRuleID = 0, SegmentedCoverageAmountFlag = 0 ' +
                          'WHERE SegmentedCoverageAmountRuleID = ' + LTRIM(@SegmentedCoverageAmountID) 
            EXEC sp_executesql @cmdOpt        
            SET @error = @@ERROR
            IF (@error<>0)
            begin
                SET @CNFMsgID = 1000    --"SQL error"
                GOTO ERROR_HANDLER
            end
        end
        */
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
GRANT  EXECUTE  ON [dbo].[cfg_Delete_SegmentedCoverageAmountRule]  TO [configuser]
GO
