SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO

/***********************************************************************************************
MODIFICATION HISTORY
                                 
7/12/2002	Yevgeniy Belov

                Deletes a location.
                JobStatus = 0 - Success
                            1 - Failure 
                            2 - Canceled after references were found during validation
12/11/2002 Yogesh P
	In case the last location is being deleted then the ConfigStatus should change as 
	it voilates Basic Client Configuration rules
8/13/2009	Subhash		Deleting the EmpLocAdminRoleGroupAccess Recrods QC# 7755. Rel# 9.10
************************************************************************************************/


CREATE PROCEDURE stage.cfg_Delete_Location (
    @ServerID int,
    @EmployersID int,
    @LocationID int,  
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
Declare @RecordCount int
Declare @ConfigStatusID int
SET NOCOUNT ON


SET @stpName = Object_Name(@@ProcID)
SET @ParamList = '@EmployersID=' + LTRIM(@EmployersID) + ' ,@LocationID=' + LTRIM(@LocationID) +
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



/* VALIDATE DEPENDENCIES BEFORE DELETING */
/* validate dependency on [Persons] */
SET @cmd = 'SELECT @result = count(*) ' +
           'FROM [' + LTRIM(@CampDBName) + '].[dbo].[Persons] ' +
           'WHERE EmployersLocationID = ' + ltrim(@LocationID)    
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
        SET @CNFMsgID = 529  --"Some persons reference this location. Clear these references first.[Persons]"
        EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                         @AuditLogonID, @JobID OUTPUT
    end


/* validate dependency on [EmpLocationAdmin] */
SET @cmd = 'SELECT @result = count(*) ' +
           'FROM [' + LTRIM(@CampDBName) + '].[dbo].[EmpLocationAdmin] ' +
           'WHERE EmployersLocationID = ' + ltrim(@LocationID)   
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
        SET @CNFMsgID = 530  --"Some admins reference this location. Clear these references first.[EmpLocationAdmin]"
        EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                         @AuditLogonID, @JobID OUTPUT
    end


/* validate dependencies on [FormulaValues] table */
SET @cmd = 'SELECT @result = SUM(IDs) FROM ' +
           '(SELECT count(*) AS IDs ' +
           'FROM [' + LTRIM(@CampDBName) + '].[dbo].[FormulaValues] ' +
           'WHERE (eeTableKeysID = 9 AND KeyValue = ' + ltrim(@LocationID) + ') ' +         
           'UNION ' +
           'SELECT count(*) AS IDs ' +
           'FROM [' + LTRIM(@CampDBName) + '].[dbo].[NextYearFormulaValues] ' +              
           'WHERE (eeTableKeysID = 9 AND KeyValue = ' + ltrim(@LocationID) + ')) ' +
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
/* some options use this rule */
    begin
        SET @JobStatus = 2   --"VALIDATION WARNING"
        SET @CNFMsgID = 519  --"Some formulas reference this location. Clear these references first.[FormulaValues]"
        EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                            @AuditLogonID, @JobID OUTPUT
    end


/* validate dependencies on [EmployersLocationOptions] table */
SET @cmd = 'SELECT @result = SUM(IDs) FROM ' +
           '(SELECT count(*) AS IDs ' +
           'FROM [' + LTRIM(@CampDBName) + '].[dbo].[EmployersLocationOptions] ' +
           'WHERE (EmployersLocationID = ' + ltrim(@LocationID) + ') ' +         
           'UNION ' +
           'SELECT count(*) AS IDs ' +
           'FROM [' + LTRIM(@CampDBName) + '].[dbo].[NextYearEmpLocationOptions] ' +              
           'WHERE (EmployersLocationID = ' + ltrim(@LocationID) + ')) ' +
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
/* some options use this rule */
    begin
        SET @JobStatus = 2   --"VALIDATION WARNING"
        SET @CNFMsgID = 531  --"Some options reference this location. Clear these references first.[EmployersLocationOptions]"
        EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                            @AuditLogonID, @JobID OUTPUT
    end


/* validate dependency on [OESchedules] */
SET @cmd = 'SELECT @result = count(*) ' +
           'FROM [' + LTRIM(@CampDBName) + '].[dbo].[OESchedules] ' +
           'WHERE EmployersLocationID = ' + ltrim(@LocationID)    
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
        SET @CNFMsgID = 532  --"Some OESchedules reference this location. Clear these references first.[OESchedules]"
        EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                         @AuditLogonID, @JobID OUTPUT
    end        



/* BEGIN DELETES  */
IF (@JobStatus = 0)
/* passed validations */
BEGIN
	/* Get RecordCount from EmployersLocation Table  **/
	Set @cmd = N''+' Select @RecordCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersLocation Where EmployersID = '+ltrim(@EmployersID)
	Set @paramdef = N' @RecordCount int Output '
	Exec sp_executesql @cmd,@paramdef,@RecordCount Output
	
	/* Get ConfigStatus for the Client */
	Set @cmd = N''+' Select @ConfigStatusID = CNFConfigStatusID  from CNF_ClientSetupInfo Where CNFClientID = (Select convert(int,ConfigID) 
	from '+ltrim(@CampDBName)+'.dbo.Employers	 Where EmployersID = '+ltrim(@EmployersID)+')'
	Set @paramdef = N' @ConfigStatusID int Output '
	Exec sp_executesql @cmd,@paramdef,@ConfigStatusID Output
	
	/* delete from [EmpLocAdminRoleGroupAccess] */
    SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[EmpLocAdminRoleGroupAccess] ' +
               'WHERE EmployersLocationID = ' + ltrim(@LocationID)  
    EXEC sp_executesql @cmd        
    SET @error = @@ERROR
    IF (@error<>0)
        begin
            SET @CNFMsgID = 1000    --"SQL error"
            GOTO ERROR_HANDLER
        end     

    /* delete from [EmployersLocation] */
    SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[EmployersLocation] ' +
               'WHERE EmployersLocationID = ' + ltrim(@LocationID)  
    EXEC sp_executesql @cmd        
    SET @error = @@ERROR
    IF (@error<>0)
        begin
            SET @CNFMsgID = 1000    --"SQL error"
            GOTO ERROR_HANDLER
        end     
    /* Updates the ConfigStatus to basic client not complete */
    If @RecordCount = 1
    	BEGIN
			Set @cmd = ' Update CNF_ClientSetupInfo Set CNFConfigStatusID = Case '+ltrim(@ConfigStatusID)+' When 2 Then 1 
			When 3 Then 3 When 4 Then 3 Else 1 End Where CNFClientID = (Select convert(int,ConfigID) 
			from '+ltrim(@CampDBName)+'.dbo.Employers	 Where EmployersID = '+ltrim(@EmployersID)+')'
			EXEC sp_executesql @cmd        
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

