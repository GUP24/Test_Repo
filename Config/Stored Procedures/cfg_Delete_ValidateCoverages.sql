SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Delete_ValidateCoverages') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Delete_ValidateCoverages
GO
/***********************************************************************************************
MODIFICATION HISTORY
                                 
7/12/2002	Yevgeniy Belov

                Validates information in COVERAGE tables
                NYFlag = 0 - CurrentYear
                         1 - Next Year  
                         2 - BOTH (CY+NY)   

2/27/2003 yOGESH
	New Coverage tables have been defined in the Campus Database.Any deletion of an Option
	or Product should verify that these tables are not using the data
                
************************************************************************************************/


CREATE PROCEDURE dbo.cfg_Delete_ValidateCoverages (
    @ServerID int,
    @EmployersID int,
    @ProductsID int = null,
    @OptionsID int = null,
    @eeEventsID int = null,
    @eeCoverLevelID int = null,
    @CarriersID int = null, 
    @eeClassIDFrom int = null,
    @eeClassIDTo int = null,
    @CampDBName varchar(50),
    @ParamComboID int,    --used to determin how to build "WHERE" caluse 
    @NYFlag int = 0, 
    @AuditLogonID int,
    @JobID int OUTPUT,
    @JobStatus int OUTPUT
)
WITH ENCRYPTION

AS

DECLARE @cmd nvarchar(2000)
DECLARE @cmdWhere nvarchar(200)
DECLARE @paramdef nvarchar(200)
DECLARE @stpName varchar(100)
DECLARE @ParamList varchar(500)
DECLARE @CNFMsgID int
DECLARE @error int
DECLARE @result int
DECLARE @PersonCoverageTable nvarchar(100)
DECLARE @PendingPersCoverageTable nvarchar(100)
DECLARE @RejPendPersCoverTable nvarchar(100)
DECLARE @OptionsTable nvarchar(100)
Declare @PersonLevelCoverageTable nvarchar(100)
Declare @AppPersonLevelCoverageTable nvarchar(100),@OptionsLevelsTable nvarchar(100)


SET NOCOUNT ON


SET @stpName = Object_Name(@@ProcID)
SET @ParamList = '@EmployersID=' + LTRIM(@EmployersID) + ' ,@ProductsID=' + ISNULL(LTRIM(@ProductsID),'NULL') +
                 ' ,@OptionsID=' + ISNULL(LTRIM(@OptionsID),'NULL') + ' ,@eeEventsID=' + ISNULL(LTRIM(@eeEventsID),'NULL') +
                 ' ,@eeCoverLevelID=' + ISNULL(LTRIM(@eeCoverLevelID),'NULL') + ' ,@CarriersID=' + ISNULL(LTRIM(@CarriersID),'NULL') +
                 ' ,@eeClassIDFrom=' + ISNULL(LTRIM(@eeClassIDFrom),'NULL') + ' ,@eeClassIDTo=' + ISNULL(LTRIM(@eeClassIDTo),'NULL') +
                 ' ,@JobID=' + ISNULL(LTRIM(@JobID),'NULL')
SET @JobStatus = 0    --"SUCCESS"
SET @error = 0        --"NO SYSTEM ERRORS"


/* VALIDATE PASSED PARAMETERS */
IF ((@NYFlag NOT BETWEEN 0 AND 2) OR (@ParamComboID NOT BETWEEN 1 AND 7))
    begin
        GOTO INVALID_PARAMS
    end


IF (@NYFlag = 0)
    begin
        SET @PersonCoverageTable = 'PersonCoverage'
        SET @PendingPersCoverageTable = 'PendingPersCoverage'
        SET @RejPendPersCoverTable = 'RejectedPendingPersCoverage'
        SET @OptionsTable = 'Options'
        Set @PersonLevelCoverageTable = 'PersonsLevelCoverage'
        Set @AppPersonLevelCoverageTable = 'AppPersonsLevelCoverage'  
        Set @OptionsLevelsTable = 'OptionsLevels'
    end
ELSE IF (@NYFlag = 1)
    begin
        SET @PersonCoverageTable = 'NextYearPersonCoverage'
        SET @PendingPersCoverageTable = 'NextYearPendingPersCoverage'
        SET @RejPendPersCoverTable = 'RejectedNYPendingPersCoverage'
        SET @OptionsTable = 'NextYearOptions'
        SET @PersonLevelCoverageTable = 'NextYearPersonsLevelCoverage'
        Set @OptionsLevelsTable = 'NextYearOptionsLevels'        
    end



IF (@ParamComboID = 1)
    IF (@ProductsID > 0)
        SET @cmdWhere = ' WHERE ProductsID = ' + ltrim(@ProductsID)
    ELSE 
        GOTO INVALID_PARAMS

ELSE IF (@ParamComboID = 2)
    IF (@OptionsID > 0)
        SET @cmdWhere = ' WHERE OptionsID = ' + ltrim(@OptionsID)
    ELSE 
        GOTO INVALID_PARAMS

ELSE IF (@ParamComboID = 3)
    IF ((@EmployersID > 0) AND (@eeEventsID > 0))
        SET @cmdWhere = ' WHERE EmployersID = ' + ltrim(@EmployersID) + ' AND eeEventID = ' + ltrim(@eeEventsID)
    ELSE
        GOTO INVALID_PARAMS

ELSE IF (@ParamComboID = 4)
    IF ((@OptionsID > 0) AND (@eeCoverLevelID > 0))
        SET @cmdWhere = ' WHERE OptionsID = ' + ltrim(@OptionsID) + ' AND eeCoverageLevelsID = ' + ltrim(@eeCoverLevelID)
    ELSE
        GOTO INVALID_PARAMS

ELSE IF (@ParamComboID = 5)
    IF ((@ProductsID > 0) AND (@eeEventsID > 0))
        SET @cmdWhere = ' WHERE ProductsID = ' + ltrim(@ProductsID) + ' AND eeEventID = ' + ltrim(@eeEventsID)
    ELSE
        GOTO INVALID_PARAMS

ELSE IF (@ParamComboID = 6)
    IF ((@ProductsID > 0) AND (@CarriersID > 0))
        SET @cmdWhere = ' INNER JOIN [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@OptionsTable) + '] AS O ON O.OptionsID = T.OptionsID ' +
                        ' WHERE O.ProductsID = ' + ltrim(@ProductsID) + ' AND O.CarriersID = ' + ltrim(@CarriersID)
    ELSE
        GOTO INVALID_PARAMS

ELSE IF (@ParamComboID = 7)
    IF ((@ProductsID > 0) AND (@eeEventsID > 0) AND (@eeClassIDFrom > 0) AND (@eeClassIDTo > 0))
        SET @cmdWhere = ' INNER JOIN [' + LTRIM(@CampDBName) + '].[dbo].[Persons] AS P ON P.PersonsID = T.PersonsID ' +
                        ' WHERE T.ProductsID = ' + ltrim(@ProductsID) + ' AND T.eeEventID = ' + ltrim(@eeEventsID) + ' AND ' +
                        ' P.EmployersID = ' + ltrim(@EmployersID) + ' AND ' +
                        ' (P.eeClassID BETWEEN ' + ltrim(@eeClassIDFrom) + ' AND ' + ltrim(@eeClassIDTo) + ') '
    ELSE
        GOTO INVALID_PARAMS


/* validate dependencies on [PersonCoverage] tables */
IF (@NYFlag in (0,1))
    begin
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@PersonCoverageTable) + '] AS T ' + 
                   @cmdWhere 
    end
ELSE IF (@NYFlag = 2)
    begin
        SET @cmd = 'SELECT @result = SUM(IDs) FROM ' +
                   '(SELECT count(*) AS IDs ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[PersonCoverage] AS T ' + 
                   @cmdWhere + ' ' +
                   'UNION ' +
                   'SELECT count(*) AS IDs ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[NextYearPersonCoverage] AS T ' + 
                   @cmdWhere + ') ' +
                   'AS ComboTable ' 
    end

SET @paramdef = ' @result int OUTPUT ' 
EXEC sp_executesql @cmd, @paramdef, @result OUTPUT
SET @error = @@ERROR
IF (@error<>0)
    begin
        SET @CNFMsgID = 1000    --"SQL error"
        GOTO ERROR_HANDLER
    end
IF (@result > 0)
/* some references exist */
    begin
        SET @JobStatus = 2   --"VALIDATION WARNING"
        SET @CNFMsgID = 507  --"There are references in PersonCoverage tables."
        EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
    end


/* validate dependencies on [PendingPersCoverage] tables */
IF (@NYFlag in (0,1))
    begin
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@PendingPersCoverageTable) + '] AS T ' + 
                   @cmdWhere 
    end
ELSE IF (@NYFlag = 2)
    begin
        SET @cmd = 'SELECT @result = SUM(IDs) FROM ' +
                   '(SELECT count(*) AS IDs ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[PendingPersCoverage] AS T ' + 
                   @cmdWhere + ' ' +
                   'UNION ' +
                   'SELECT count(*) AS IDs ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[NextYearPendingPersCoverage] AS T ' + 
                   @cmdWhere + ') ' +
                   'AS ComboTable ' 
    end

SET @paramdef = ' @result int OUTPUT ' 
EXEC sp_executesql @cmd, @paramdef, @result OUTPUT
SET @error = @@ERROR
IF (@error<>0)
    begin
        SET @CNFMsgID = 1000    --"SQL error"
        GOTO ERROR_HANDLER
    end
IF (@result > 0)
/* some references exist */
    begin
        SET @JobStatus = 2   --"VALIDATION WARNING"
        SET @CNFMsgID = 508  --"There are references in PendingPersCoverage tables."
        EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
    end


/* validate dependencies on [RejectedPendingPersCoverage] tables */
IF (@NYFlag in (0,1))
    begin
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[' + ltrim(@RejPendPersCoverTable) + '] AS T ' + 
                   @cmdWhere 
    end
ELSE IF (@NYFlag = 2)
    begin
        SET @cmd = 'SELECT @result = SUM(IDs) FROM ' +
                   '(SELECT count(*) AS IDs ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[RejectedPendingPersCoverage] AS T ' + 
                   @cmdWhere + ' ' +
                   'UNION ' +
                   'SELECT count(*) AS IDs ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[RejectedNYPendingPersCoverage] AS T ' + 
                   @cmdWhere + ') ' +
                   'AS ComboTable ' 
    end

SET @paramdef = ' @result int OUTPUT ' 
EXEC sp_executesql @cmd, @paramdef, @result OUTPUT
SET @error = @@ERROR
IF (@error<>0)
    begin
        SET @CNFMsgID = 1000    --"SQL error"
        GOTO ERROR_HANDLER
    end
IF (@result > 0)
/* some references exist */
    begin
        SET @JobStatus = 2   --"VALIDATION WARNING"
        SET @CNFMsgID = 509  --"There are references in RejectedPendingPersCoverage tables."
        EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
    end


IF (@NYFlag = 0)    -- following are "Current Year"-ONLY tables
    BEGIN

        /* validate dependencies on [PersonDependentCobraCoverage] tables */
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[PersonDependentCobraCoverage] AS T '  
        IF (@ParamComboID = 3)
            --NOTICE COLUMN NAME!!! It's eeEvent-S-ID not eeEventID as set above
            SET @cmd = @cmd + ' WHERE EmployersID = ' + ltrim(@EmployersID) + ' AND eeEventsID = ' + ltrim(@eeEventsID)
        ELSE IF (@ParamComboID = 5)
            --NOTICE COLUMN NAME!!! It's eeEvent-S-ID not eeEventID as set above
            SET @cmd = @cmd + ' WHERE ProductsID = ' + ltrim(@ProductsID) + ' AND eeEventsID = ' + ltrim(@eeEventsID)
        ELSE IF (@ParamComboID = 7)
            --NOTICE COLUMN NAME!!! It's eeEvent-S-ID not eeEventID as set above
            begin
            SET @cmd = @cmd + ' INNER JOIN [' + LTRIM(@CampDBName) + '].[dbo].[Persons] AS P ON P.PersonsID = T.PersonsID ' +
                    ' WHERE T.ProductsID = ' + ltrim(@ProductsID) + ' AND T.eeEventsID = ' + ltrim(@eeEventsID) + ' AND ' +
                    ' P.EmployersID = ' + ltrim(@EmployersID) + ' AND ' +
                    ' (P.eeClassID BETWEEN ' + ltrim(@eeClassIDFrom) + ' AND ' + ltrim(@eeClassIDTo) + ') '
            end
        ELSE
            SET @cmd = @cmd + @cmdWhere + ' '

        SET @paramdef = ' @result int OUTPUT ' 
        EXEC sp_executesql @cmd, @paramdef, @result OUTPUT
        SET @error = @@ERROR
        IF (@error<>0)
            begin
                SET @CNFMsgID = 1000    --"SQL error"
                GOTO ERROR_HANDLER
            end
        IF (@result > 0)
        /* some references exist */
            begin
                SET @JobStatus = 2   --"VALIDATION WARNING"
                SET @CNFMsgID = 510  --"There are references in PersonDependentCobraCoverage tables."
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                             @AuditLogonID, @JobID OUTPUT
            end
    

        /* validate dependencies on [AppPersonCoverage] tables */
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[AppPersonCoverage] AS T ' + 
                   @cmdWhere + ' '
        SET @paramdef = ' @result int OUTPUT ' 
        EXEC sp_executesql @cmd, @paramdef, @result OUTPUT
        SET @error = @@ERROR
        IF (@error<>0)
            begin
                SET @CNFMsgID = 1000    --"SQL error"
                GOTO ERROR_HANDLER
            end
        IF (@result > 0)
        /* some references exist */
            begin
                SET @JobStatus = 2   --"VALIDATION WARNING"
                SET @CNFMsgID = 511  --"There are references in AppPersonCoverage tables."
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                             @AuditLogonID, @JobID OUTPUT
            end


        /* validate dependencies on [RejectedAppPersonCoverage] tables */
        SET @cmd = 'SELECT @result = count(*) ' +
                   'FROM [' + LTRIM(@CampDBName) + '].[dbo].[RejectedAppPersonCoverage] AS T ' + 
                   @cmdWhere + ' '
        SET @paramdef = ' @result int OUTPUT ' 
        EXEC sp_executesql @cmd, @paramdef, @result OUTPUT
        SET @error = @@ERROR
        IF (@error<>0)
            begin
                SET @CNFMsgID = 1000    --"SQL error"
                GOTO ERROR_HANDLER
            end
        IF (@result > 0)
        /* some references exist */
            begin
                SET @JobStatus = 2   --"VALIDATION WARNING"
                SET @CNFMsgID = 512  --"There are references in RejectedAppPersonCoverage tables."
                EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                             @AuditLogonID, @JobID OUTPUT
            end
    END
    
	/** 2/27/2003 Start **/
	/* Validate Dependencies on Level Coverage for Product and Option deletion only*/
	If @ParamComboID  in (1,2)
		BEGIN
			Set @cmd = 'Select @result = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@PersonLevelCoverageTable)+' Where
			EmployersID = '+ltrim(@EmployersID)+' and OptionsLevelsID in (Select OptionsLevelsID from 
			'+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsLevelsTable)+'  Where OptionsID = '+ltrim(@OptionsID)+')'
			Set @paramdef = ' @result int Output '
			Exec sp_executesql @cmd,@paramdef,@result Output
			SET @error = @@ERROR
			IF (@error<>0)
				begin
					SET @CNFMsgID = 1000    --"SQL error"
					GOTO ERROR_HANDLER
				end
			IF (@result > 0)
			/* some references exist */
				begin
					SET @JobStatus = 2   --"VALIDATION WARNING"
					SET @CNFMsgID = 539  --"There are references in PersonLevelCoverage tables."
					EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
																								 @AuditLogonID, @JobID OUTPUT
				end
					
			If @NYFlag = 0
				BEGIN

					Set @cmd = 'Select @result = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@AppPersonLevelCoverageTable)+'  Where 
					EmployersID = '+ltrim(@EmployersID)+' and OptionsLevelsID in (Select OptionsLevelsID from 
					'+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsLevelsTable)+'  Where OptionsID = '+ltrim(@OptionsID)+')'

					Set @paramdef = ' @result int Output '
					Exec sp_executesql @cmd,@paramdef,@result Output
					SET @error = @@ERROR
					IF (@error<>0)
						begin
							SET @CNFMsgID = 1000    --"SQL error"
							GOTO ERROR_HANDLER
						end
					IF (@result > 0)
					/* some references exist */
						begin
							SET @JobStatus = 2   --"VALIDATION WARNING"
							SET @CNFMsgID = 539  --"There are references in AppPersonLevelCoverage tables."
							EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
																										 @AuditLogonID, @JobID OUTPUT
						end
				END
		END
	/** 2/27/2003 End **/
					 
	
        

/****************************************************************************************************************/
/********************  'SUCCESS EXIT CODE' **********************************************************************/
/****************************************************************************************************************/

EXIT_WITH_SUCCESS:
    /* return to the calling stored prcedure */
    RETURN


/****************************************************************************************************************/
/********************  'ERROR EXIT CODE' ************************************************************************/
/****************************************************************************************************************/
INVALID_PARAMS:
    SET @CNFMsgID = 4    --"INVALID parameters"

/*  ERROR  */
ERROR_HANDLER:
    SET @JobStatus = 1    --"FAILED"
    /* LOG INFO */
    EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,
                                                                         @AuditLogonID, @JobID OUTPUT
    /* EXIT  */
    RETURN
GO

/* give permissions to "Config" application */
GRANT  EXECUTE  ON [dbo].[cfg_Delete_ValidateCoverages]  TO [configuser]
GO