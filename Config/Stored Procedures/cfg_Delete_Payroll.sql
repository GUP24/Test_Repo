SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Delete_Payroll') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Delete_Payroll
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
12/11/2002 Yogesh P
 The Config Status of the client should be changed to Not Complete when 
 the Paycycle being deleted is the last PayCycle
************************************************************************************************/


CREATE PROCEDURE dbo.cfg_Delete_Payroll (
    @ServerID int,
    @EmployersID int,
    @PayCycleID int,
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
DECLARE @PayCycleTable nvarchar(100)
DECLARE @PayCalendarTable nvarchar(100)
DECLARE @ValidationTable nvarchar(100)

Declare @PayCycleCount int, @ConfigSTatusID int

SET NOCOUNT ON


SET @stpName = Object_Name(@@ProcID)
SET @ParamList = '@EmployersID=' + LTRIM(@EmployersID) + ' ,@PayCycleID=' + LTRIM(@PayCycleID) +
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
        SET @PayCycleTable = 'PayCycle'
        SET @PayCalendarTable = 'PayCalendar'
        SET @ValidationTable = 'Persons'
    end
ELSE
    begin
        SET @PayCycleTable = 'NextYearPayCycle'
        SET @PayCalendarTable = 'NextYearPayCalendar'
        SET @ValidationTable = 'NextYearSalaries'
    end


/* VALIDATE DEPENDENCIES BEFORE DELETING */
SET @cmd = 'SELECT @result = count(*) ' +
           'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@ValidationTable) + '] ' +
           'WHERE PayCycleID = ' + ltrim(@PayCycleID) 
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
        SET @CNFMsgID = 518  --"Some persons reference this paycycle. Clear these references first.[Persons/NYSalaries]"
        EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                         @AuditLogonID, @JobID OUTPUT
    end

/* BEGIN DELETES  */
IF (@JobStatus = 0)
/* passed validations */
BEGIN
    /* delete from [PayCalendar] */
    SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@PayCalendarTable) + '] ' +
               'WHERE PayCycleID = ' + ltrim(@PayCycleID)    
    EXEC sp_executesql @cmd        
    SET @error = @@ERROR
    IF (@error<>0)
        begin
            SET @CNFMsgID = 1000    --"SQL error"
            GOTO ERROR_HANDLER
        end     
	/* Gets the No of PayCycles for the Employer*/	
	Set @cmd = N''+' Select @PayCycleCount = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@PayCycleTable)+' Where
	EmployersID = '+ltrim(@EmployersID)
	Set @paramdef = N' @PayCycleCount int Output '
	Exec sp_executesql @cmd,@paramdef,@PayCycleCount Output
	
    /* delete from [PayCycle] */
    SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[' + ltrim(@PayCycleTable) + '] ' +
               'WHERE PayCycleID = ' + ltrim(@PayCycleID)    
    EXEC sp_executesql @cmd        
    SET @error = @@ERROR
    IF (@error<>0)
	 	begin
			SET @CNFMsgID = 1000    --"SQL error"
			GOTO ERROR_HANDLER
		end  
	/* If this was the Last Paycycle */	
    If @PayCycleCount = 1
    	BEGIN
    		/* Gets Config Status for the client */
			Set @cmd = N''+' Select @ConfigStatusID  = CNFConfigStatusID from CNF_ClientSetupInfo Where CNFClientID = (Select convert(int,ConfigID)
			from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)+')'
			Set @paramdef = N' @ConfigStatusID int Output'
			Exec sp_executesql @cmd,@paramdef,@ConfigStatusID Output

			/* Updates the Config Status for the client */
			Set @cmd = 'Update CNF_ClientSetupInfo Set CNFConfigStatusID = Case '+ltrim(@ConfigStatusID)+' When 2 Then 1
			When 3 Then 1 When 4 Then Case '+ltrim(@NYFlag)+' When 0 Then 3 When 1 Then 2 End End Where CNFClientID = 
			(Select  convert(int,ConfigID) from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)+')'
			Exec (@cmd)

			IF (@error<>0)
			begin
				SET @CNFMsgID = 1000    --"SQL error"
				GOTO ERROR_HANDLER
			end
		END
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
GRANT  EXECUTE  ON [dbo].[cfg_Delete_Payroll]  TO [configuser]
GO