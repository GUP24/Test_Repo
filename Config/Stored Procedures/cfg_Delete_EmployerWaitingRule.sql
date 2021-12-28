SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO

/***********************************************************************************************
MODIFICATION HISTORY
                                 
7/12/2002	Yevgeniy Belov

                Deletes ONE EmpWaitRule for a Product/Event combo if @EmpWaitRuleID is supplied 
                (and @ProductsID+@eeEventsID are NULL).
                Deletes ALL EmpWaitRules for a Product/Event combo if @ProductsID+@eeEventsID are
                supplied (and @EmpWaitRuleID is NULL).
                NYFlag = 0 - CurrentYear
                         1 - Next Year           	
                JobStatus = 0 - Success
                            1 - Failure 
                            2 - Canceled after references were found during validation
Modification 
Date:	7/14/2009
By:		Subhash
Purpose:Option Waiting rules added for Release 9.08; validation checks performed before the delete
************************************************************************************************/


CREATE PROCEDURE stage.cfg_Delete_EmployerWaitingRule (
    @ServerID int,
    @EmployersID int,
    @ProductsID int = null,
    @eeEventsID int = null, 
    @EmpWaitRuleID int = null,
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
DECLARE @EmpWaitRuleTable nvarchar(100)
DECLARE @OptionWaitRuleTable nvarchar(100)
DECLARE @CNT int

SET NOCOUNT ON


SET @stpName = Object_Name(@@ProcID)
SET @ParamList = '@EmployersID=' + LTRIM(@EmployersID) + ' ,@ProductsID=' + ISNULL(LTRIM(@ProductsID),'NULL') +
                 ' ,@eeEventsID=' + ISNULL(LTRIM(@eeEventsID),'NULL') + ' ,@EmpWaitRuleID=' + ISNULL(LTRIM(@EmpWaitRuleID),'NULL') +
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

IF (((@ProductsID IS NULL) AND (@eeEventsID IS NULL) AND (@EmpWaitRuleID IS NULL)) OR ((@ProductsID IS NULL) AND (@eeEventsID >=0)) OR ((@ProductsID>=0) AND (@eeEventsID IS NULL)))
    begin
        SET @CNFMsgID = 4    --"INVALID parameters"
        GOTO ERROR_HANDLER
    end


IF (@NYFlag = 0)
    begin
        SET @EmpWaitRuleTable = 'EmployersWaitingRule'
		SET @OptionWaitRuleTable = 'EmployersOptionWaitingRule'
    end
ELSE
    begin
        SET @EmpWaitRuleTable = 'NextYearEmployersWaitingRule'
		SET @OptionWaitRuleTable = 'NextYearEmployersOptionWaitingRule'
    end


DECLARE @cmdWhere nvarchar(200)
IF (@EmpWaitRuleID > 0)
    SET @cmdWhere = ' WHERE EmployerWaitingRuleID = ' + ltrim(@EmpWaitRuleID)
ELSE
    SET @cmdWhere = ' WHERE (ProductID = ' + ltrim(@ProductsID) + ' AND eeEventID = ' + ltrim(@eeEventsID) + ') ' 


DECLARE @eeClassIDFrom int
DECLARE @eeClassIDTo int
SET @cmd = 'SELECT @eeClassIDFrom = MIN(RangeClassIDFrom),  @eeClassIDTo = MAX(RangeClassIDTo)' +
           'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@EmpWaitRuleTable) + '] ' +
            @cmdWhere 
SET @paramdef = ' @eeClassIDFrom int OUTPUT, @eeClassIDTo int OUTPUT ' 
EXEC sp_executesql @cmd, @paramdef, @eeClassIDFrom OUTPUT, @eeClassIDTo OUTPUT
SET @error = @@ERROR
IF (@error<>0)
    begin
        SET @CNFMsgID = 1000    --"SQL error"
        GOTO ERROR_HANDLER
    end


/* VALIDATE DEPENDENCIES BEFORE DELETING */
/* validate Option Waiting Rules*/
IF (@EmpWaitRuleID > 0) --removing class range effective rule
BEGIN
	SET @cmd =''
	SET @cmd = 'SELECT @CNT = COUNT(*) FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@OptionWaitRuleTable) + ']' +
				' WHERE EmployerWaitingRuleID IN (' + 
				'		SELECT DISTINCT EWR2.EmployerWaitingRuleID FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@EmpWaitRuleTable) + '] EWR1 ' +
				'		INNER JOIN [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@EmpWaitRuleTable) + '] EWR2 ON EWR1.ProductID = EWR2.ProductID AND EWR1.eeEventID = EWR2.eeEVENTID ' +
				'		WHERE EWR1.EmployerWaitingRuleID = ' + ltrim(@EmpWaitRuleID) + ')'
	SET @paramdef = ' @CNT int OUTPUT '
	EXEC sp_executesql @cmd, @paramdef, @CNT OUTPUT
	SET @error = @@ERROR
	IF (@error<>0)
		begin
			SET @CNFMsgID = 1000    --"SQL error"
			GOTO ERROR_HANDLER
		end

	if (@CNT > 0)
			begin
				 SET @JobStatus = 2   --"VALIDATION WARNING"
				 SET @CNFMsgID = 10101    --"Option Waiting Rule(s) Exists"
				 GOTO ERROR_HANDLER
			end
END
ELSE -- removing the entire waiting rule
BEGIN
	SET @cmd =''
	SET @cmd ='SELECT @CNT = COUNT(*) FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@EmpWaitRuleTable) + '] EWR ' +
				' INNER JOIN [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@OptionWaitRuleTable) + '] EOR ON EOR.EMPLOYERWAITINGRULEID = EWR.EMPLOYERWAITINGRULEID ' +
				@cmdWhere
	SET @paramdef = ' @CNT int OUTPUT '
	EXEC sp_executesql @cmd, @paramdef, @CNT OUTPUT
	SET @error = @@ERROR
	IF (@error<>0)
		begin
			SET @CNFMsgID = 1000    --"SQL error"
			GOTO ERROR_HANDLER
		end

	if (@CNT > 0)
		begin
			 SET @JobStatus = 2   --"VALIDATION WARNING"
			 SET @CNFMsgID = 10101    --"Option Waiting Rule(s) Exists"
			 GOTO ERROR_HANDLER
		end
END
/* validate dependency on COVERAGES */
--@ParamComboID=7 --> validation on [ProductsID]+[eeEventsID]+[eeClassIDFrom]+[eeClassIDTo]
EXEC dbo.cfg_Delete_ValidateCoverages @ServerID=@ServerID, @EmployersID=@EmployersID, @eeClassIDFrom=@eeClassIDFrom,
                                      @ProductsID=@ProductsID, @eeEventsID=@eeEventsID, @eeClassIDTo=@eeClassIDTo, 
                                      @ParamComboID=7, @CampDBName=@CampDBName, @NYFlag=@NYFlag, @AuditLogonID=@AuditLogonID,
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
    /* delete from [EmployersWaitingRule] */
    SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@EmpWaitRuleTable) + '] ' +
               @cmdWhere  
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
	if @JobStatus = 0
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

