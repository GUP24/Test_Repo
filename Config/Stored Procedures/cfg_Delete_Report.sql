SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Delete_Report') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Delete_Report
GO
/***********************************************************************************************
MODIFICATION HISTORY
                                 
8/12/2002	Yevgeniy Belov

                Deletes a report
                JobStatus = 0 - Success
                            1 - Failure 
                            2 - Canceled after references were found during validation
12/19/2002 Yogesh
	This procedure has been updated for deletion related to the general reports. It will delete
	a general report only if it s not configured for any other employer
************************************************************************************************/


CREATE PROCEDURE dbo.cfg_Delete_Report (
    @ServerID int,
    @EmployersID int = NULL,
    @ReportsID int,   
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
Declare @GenReportCount int

SET NOCOUNT ON


SET @stpName = Object_Name(@@ProcID)
SET @ParamList = '@EmployersID=' + LTRIM(@EmployersID) + ' ,@ReportsID=' + LTRIM(@ReportsID) +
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


/* get GroupEmployerID */
DECLARE @GrpEmpID int
SET @cmd = 'SELECT @GrpEmpID = GroupEmployerID ' +
           'FROM [' + LTRIM(@CampDBName) + '].[dbo].[Employers] ' +
           'WHERE EmployersID = ' + ltrim(@EmployersID) 
SET @paramdef = ' @GrpEmpID int OUTPUT ' 
EXEC sp_executesql @cmd, @paramdef, @GrpEmpID OUTPUT
SET @error = @@ERROR
IF (@error<>0)
    begin    
        SET @CNFMsgID = 1000    --"SQL error"
        GOTO ERROR_HANDLER
    end


/* determine report type */
DECLARE @ReportTypeFlag int
SET @cmd = 'SELECT @ReportTypeFlag = ' +
               ' CASE' +
                   ' WHEN GroupEmployerFlag > 0 THEN 1 ' +            --GROUP report
                   ' WHEN ReportGenericSpecificFlag > 0 THEN 2 ' +    --EMPLOYER report  
                   ' ELSE 0 ' +                                       --GENERIC report
               ' END ' +      
           'FROM [' + LTRIM(@CampDBName) + '].[dbo].[Reports] ' +
           'WHERE ReportsID = ' + ltrim(@ReportsID) 
SET @paramdef = ' @ReportTypeFlag int OUTPUT ' 
EXEC sp_executesql @cmd, @paramdef, @ReportTypeFlag OUTPUT
SET @error = @@ERROR
IF (@error<>0)
    begin    
        SET @CNFMsgID = 1000    --"SQL error"
        GOTO ERROR_HANDLER
    end
IF (@ReportTypeFlag IS NULL)
    begin    
        SET @CNFMsgID = 537    --"Report does not exist [Reports]"
        GOTO ERROR_HANDLER
    end


If (@ReportTypeFlag > 0) OR (@ReportTypeFlag = 0 and @EmployersID > 0)
	BEGIN
		/* BEGIN DELETES  */
		/* delete from [ReportsDescriptions] */
		SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[ReportsDescriptions] ' +
					  'WHERE (GroupEmployerID = ' + ltrim(@GrpEmpID) + ' AND ReportsID = ' + ltrim(@ReportsID) + ' AND EmployersID = ' 
		IF ((@ReportTypeFlag = 0 and @EmployersID > 0) or (@ReportTypeFlag = 2))
		--GENERIC or EMPLOYER report
			 SET @cmd = @cmd + ltrim(@EmployersID) + ') '
		ELSE IF (@ReportTypeFlag = 1)
		--GROUP report 
			 SET @cmd = @cmd + '0) ' 

		EXEC sp_executesql @cmd        
		SET @error = @@ERROR
		IF (@error<>0)
			 begin
				  SET @CNFMsgID = 1000    --"SQL error"
				  GOTO ERROR_HANDLER
			 end


		/* delete from [ReportsDescAdministrator] */
		SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[ReportsDescAdministrator] ' +
					  'WHERE (GroupEmployerID = ' + ltrim(@GrpEmpID) + ' AND ReportsID = ' + ltrim(@ReportsID) + ') ' 
		EXEC sp_executesql @cmd        
		SET @error = @@ERROR
		IF (@error<>0)
			 begin
				  SET @CNFMsgID = 1000    --"SQL error"
				  GOTO ERROR_HANDLER
			 end
	END

		Set @cmd = N''+' Select @GenReportCount = count(*) from '+ltrim(@CampDBName)+'.dbo.ReportsDescriptions Where ReportsID = '+ltrim(@ReportsID)
		Set @paramdef = N' @GenReportCount int Output '
		Exec sp_executesql @cmd,@paramdef,@GenReportCount Output
		
		-- General Report can be deleted if it is not configured for any employer
		IF (@ReportTypeFlag > 0) OR (@ReportTypeFlag = 0 and @GenReportCount =  0)
		/* CUSTOM report--delete info from additional tables */
			 begin
				  /* delete from [SubReports] */
				  SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[SubReports] ' +
								 'WHERE ReportsID = ' + ltrim(@ReportsID) 
				  EXEC sp_executesql @cmd        
				  SET @error = @@ERROR
				  IF (@error<>0)
						begin
							 SET @CNFMsgID = 1000    --"SQL error"
							 GOTO ERROR_HANDLER
						end

				  /* delete from [ReportsParameters] */
				  SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[ReportsParameters] ' +
								 'WHERE ReportsID = ' + ltrim(@ReportsID) 
				  EXEC sp_executesql @cmd        
				  SET @error = @@ERROR
				  IF (@error<>0)
						begin
							 SET @CNFMsgID = 1000    --"SQL error"
							 GOTO ERROR_HANDLER
						end

					/* delete from [Reports] */
				  SET @cmd = 'DELETE FROM [' + ltrim(@CampDBName) + '].[dbo].[Reports] ' +
								 'WHERE ReportsID = ' + ltrim(@ReportsID) 
				  EXEC sp_executesql @cmd        
				  SET @error = @@ERROR
				  IF (@error<>0)
						begin
							 SET @CNFMsgID = 1000    --"SQL error"
							 GOTO ERROR_HANDLER
						end
    			end

        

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
GRANT  EXECUTE  ON [dbo].[cfg_Delete_Report]  TO [configuser]
GO


