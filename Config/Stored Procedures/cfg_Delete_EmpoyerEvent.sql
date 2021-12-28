SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Delete_EmployerEvent') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Delete_EmployerEvent
GO
/***********************************************************************************************
MODIFICATION HISTORY
                                 
7/12/2002	Yevgeniy Belov

                Deletes Event (one at a time).           	
                JobStatus = 0 - Success
                            1 - Failure 
                            2 - Canceled after references were found during validation
12/11/2002 Yogesh P
	In case EventID = 1,36,57,40 is being deleted then the ConfigStatus should be
	updated to basic client configuration not complete.
************************************************************************************************/


CREATE PROCEDURE dbo.cfg_Delete_EmployerEvent (
    @ServerID int,
    @EmployersID int,
    @eeEventsID int, 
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

Declare @ConfigStatusID int

SET NOCOUNT ON


SET @stpName = Object_Name(@@ProcID)
SET @ParamList = '@EmployersID=' + LTRIM(@EmployersID) + ' ,@eeEventsID=' + ISNULL(LTRIM(@eeEventsID),'NULL') +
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


/* VALIDATE DEPENDENCIES BEFORE DELETING*/
/* validate dependency on COVERAGES */
--@ParamComboID = 3 --> validation on [EmpID]+[eeEvnetsID]
EXEC dbo.cfg_Delete_ValidateCoverages @ServerID=@ServerID, @EmployersID=@EmployersID, @eeEventsID=@eeEventsID,
                                      @ParamComboID=3, @CampDBName=@CampDBName, @AuditLogonID=@AuditLogonID,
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
        /* validate dependency on [EventsProductsConfig] */
        SET @cmd = 'SELECT @result = SUM(IDs) FROM ' +
                   '(SELECT count(*) AS IDs ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[EventsProductsConfig] ' +
                   'WHERE (EmployersID = ' + ltrim(@EmployersID) + ' AND eeEventsID = ' + ltrim(@eeEventsID) + ') ' +         
                   'UNION ' +
                   'SELECT count(*) AS IDs ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[NextYearEventsProductsConfig] ' +              
                   'WHERE (EmployersID = ' + ltrim(@EmployersID) + ' AND eeEventsID = ' + ltrim(@eeEventsID) + ')) ' +
                   'AS ComboTable' 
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
                SET @CNFMsgID = 514  --"Some products reference this event. Clear these references first.[EventsProductsConfig]"
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
            end

        /* validate dependency on [EmployersWaitingRule] */
        --SET @result = -1
        SET @cmd = 'SELECT @result = SUM(IDs) FROM ' +
                   '(SELECT count(*) AS IDs ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[EmployersWaitingRule] ' +
                   'WHERE (EmployersID = ' + ltrim(@EmployersID) + ' AND eeEventID = ' + ltrim(@eeEventsID) + ') ' +     
                   'UNION ' +
                   'SELECT count(*) AS IDs ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[NextYearEmployersWaitingRule] ' +              
                   'WHERE (EmployersID = ' + ltrim(@EmployersID) + ' AND eeEventID = ' + ltrim(@eeEventsID) + ')) ' +
                   'AS ComboTable' 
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
                SET @CNFMsgID = 515  --"Some EmpWaitingRules reference this event. Clear these references first.[EmployersWaitingRule]"
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
            end
    end



/* BEGIN DELETES  */
IF (@JobStatus = 0)
/* passed validations */
BEGIN
   /* If Event being deleted is an Auto Recalc event then the corresponding CostFields should be removed for that Employer as
    no access will be allowed on the page; Code Commented for Verification -- 12/12/2002  **/
    /**If @eeEventsID = 56
    	BEGIN
    		Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.EmployersCostFieldConfig Where EmployersID = '+ltrim(@EmployersID)
    		Exec (@cmd)
			 IF (@error<>0)
				  begin
						SET @CNFMsgID = 1000    --"SQL error"
						GOTO ERROR_HANDLER
				  end
		END**/
		/* delete from EmployersEvents */	
    SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[EmployersEvents] ' +
               'WHERE EmployersID = ' + ltrim(@EmployersID) + ' AND eeEventsID = ' + ltrim(@eeEventsID)  
    EXEC sp_executesql @cmd        
    SET @error = @@ERROR
    IF (@error<>0)
        begin
            SET @CNFMsgID = 1000    --"SQL error"
            GOTO ERROR_HANDLER
        end
    /* Config Status Update for the Client */
	If @eeEventsID in (1,57,36,40)
		BEGIN
			Set @cmd = N''+' Select @ConfigStatusID  = CNFConfigStatusID from CNF_ClientSetupInfo Where CNFClientID  = 
			(Select Convert(int,ConfigID) from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)+')'
			Set @paramdef = N' @ConfigStatusID int Output '
			Exec sp_executesql @cmd,@paramdef,@ConfigStatusID Output
			
			Set @cmd = ' Update CNF_ClientSetupInfo Set CNFConfigStatusID = Case '+ltrim(@ConfigStatusID)+' When 2 Then 1 When 3 Then 3
			When 4 Then 3 Else 1 End Where CNFClientID = (Select convert(int,ConfigID) from '+ltrim(@CampDBName)+'.dbo.Employers Where
			EmployersID = '+ltrim(@EmployersID)+')'
			Exec sp_executesql @cmd
		 	SET @error = @@ERROR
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
GRANT  EXECUTE  ON [dbo].[cfg_Delete_EmployerEvent]  TO [configuser]
GO