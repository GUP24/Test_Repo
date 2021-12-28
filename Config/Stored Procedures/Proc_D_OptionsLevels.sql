SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.stp_D_OptionsLevels') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.stp_D_OptionsLevels
GO
/***********************************************************************************************
Created on 2/27/2003 by Yogesh
MODIFICATION HISTORY
                                 
                Deletes a report
                JobStatus = 0 - Success
                            1 - Failure 
                            2 - Canceled after references were found during validation
************************************************************************************************/


CREATE PROCEDURE dbo.stp_D_OptionsLevels (
	@ServerID int,
	@EmployersID int = NULL,
	@ProductsID int,
	@OptionsID int,
	@LevelNumber tinyint,
	@NYFlag tinyint,
	@AuditLogonID int,
	@JobID int OUTPUT,
	@JobStatus int OUTPUT
)
WITH ENCRYPTION

AS
/**Test Code
Declare	@ServerID int
Declare	@EmployersID int 
declare	@ProductsID int
declare	@OptionsID int
declare	@LevelNumber tinyint
declare	@NYFlag tinyint
declare	@AuditLogonID int
declare	@JobID int 
declare	@JobStatus int 

Set @ServerID = 1
Set @EmployersID = 17
Set @ProductsID = 692
Set @OptionsID = 1783
Set @LevelNumber = 1
Set @NYFlag = 0
Set @AuditLogonID = 3
**/

DECLARE @OutsideTrans int
DECLARE @CampDBName nvarchar(50)
DECLARE @cmd nvarchar(2000)
DECLARE @paramdef nvarchar(200)
DECLARE @stpName varchar(100)
DECLARE @ParamList varchar(500)
DECLARE @CNFMsgID int
DECLARE @error int
DECLARE @result int

Declare @OptionsLevelsTableName varchar(50)
Declare @OptionsLevelsTextTableName varchar(50)
Declare @FormulaValuesTableName varchar(50)
Declare @CoverageTableName varchar(50)
Declare @AppCoverageTableName varchar(50)


SET NOCOUNT ON


SET @stpName = Object_Name(@@ProcID)
SET @ParamList = '@EmployersID=' + LTRIM(@EmployersID) + ' ,@ProductsID = '+ltrim(@ProductsID)+', OptionsID = '+ltrim(@OptionsID)+',
	LevelNumber = '+ltrim(@LevelNumber)+', @JobID=' + ISNULL(LTRIM(@JobID),'NULL') 
SET @JobStatus = 0    --"SUCCESS"
SET @error = 0        --"NO SYSTEM ERRORS"


/*  GET DB NAME  */
EXEC stp_S_CampusDatabaseName @ServerID, @CampDBName Output
IF ((@CampDBName = '') OR (@CampDBName IS NULL))
    begin
        SET @CNFMsgID = 503    --"Database name is NULL. Check passed ServerID."
        GOTO ERROR_HANDLER
    end

IF @NYFlag  = 0
	BEGIN
		Set @OptionsLevelsTableName = 'OptionsLevels'
		Set @OptionsLevelsTextTableName = 'OptionsLevelsText'
		Set @FormulaValuesTableName = 'FormulaValues'
		Set @AppCoverageTableName = 'AppPersonsLevelCoverage'
		Set @CoverageTableName = 'PersonsLevelCoverage'
	END
Else If @NYFlag = 1
	BEGIN
		Set @OptionsLevelsTableName = 'NextYearOptionsLevels'
		Set @OptionsLevelsTextTableName = 'NextYearOptionsLevelsText'
		Set @FormulaValuesTableName = 'NextYearFormulaValues'
		Set @CoverageTableName = 'NextYearPersonsLevelCoverage'
	END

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


/** Performing Validation Checks to see whether there is any dependent data in the associated tables.
 In case any data is found then the Stored Procedure exits with a Message related to the  Delete **/
 
 Set @cmd = ' Select @result = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@CoverageTableName)+' Where
  EmployersID ='+ltrim(@EmployersID)+' and OptionsLevelsID in (
  Select OptionsLevelsID from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsLevelsTableName)+' Where ProductsID  = '+ltrim(@ProductsID)+'
  and OptionsID = '+ltrim(@OptionsID)+' and LevelFlag = '+ltrim(@LevelNumber)+' and EmployersID = '+ltrim(@EmployersID)+')'

 Set @paramdef = ' @result int Output '
 Exec sp_executesql @cmd,@paramdef,@result Output
 
 Set @Error = @@Error
 
	If @Error != 0
 		BEGIN
 			Set @CNFMsgID = 1000
	 		GOTO error_handler
 		END

 If @result > 0 -- indicates that there are some coverage records for the Level
 	BEGIN
 		Set @CNFMsgID = 539 
 		Set @JobStatus =  2
 		
        EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
                                                                                     @AuditLogonID, @JobID OUTPUT
 
 	END
 
	Set @cmd = 'Select @result = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@FormulaValuesTableName)+' Where
	ProductsID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)+' and KeyValue in 
  	(Select OptionsLevelsID from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsLevelsTableName)+' Where ProductsID  = '+ltrim(@ProductsID)+'
  	and OptionsID = '+ltrim(@OptionsID)+' and LevelFlag = '+ltrim(@LevelNumber)+' and EmployersID = '+ltrim(@EmployersID)+')
	and eeTableKeysID = Case '+ltrim(@LevelNumber)+' When 1 Then 15 When 2 Then 16 When 3 Then 17 When 4 Then 18 When 5 Then 19
	When 6 Then 20 When 7 Then 21 When 8 Then 22 When 9 Then 23 End
	and FormulaValuesID in (Select FormulaValuesID from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@FormulaValuesTableName)+' Where 
	ProductsID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)+' and eeTableKeysID = 2 and KeyValue = '+ltrim(convert(varchar(50),@OptionsID))+')'
	Set @paramdef = ' @result int Output'
	Exec sp_executesql @cmd,@paramdef,@result Output

	Set @Error = @@Error
 
	 If @Error != 0
		BEGIN
			Set @CNFMsgID = 1000
			GOTO error_handler
		END

	 If @result > 0 -- indicates that there are some Cost records for the Level
		BEGIN
			Set @CNFMsgID = 540
			Set @JobStatus =  2

			EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
																						 @AuditLogonID, @JobID OUTPUT
		END
 
 
 	IF @NYFlag = 0 -- For Current Year Also checks the App table
		BEGIN
			 Set @cmd = ' Select @result = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@AppCoverageTableName)+' Where
			  EmployersID ='+ltrim(@EmployersID)+' and OptionsLevelsID in (
			  Select OptionsLevelsID from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsLevelsTableName)+' Where ProductsID  = '+ltrim(@ProductsID)+'
			  and OptionsID = '+ltrim(@OptionsID)+' and LevelFlag = '+ltrim(@LevelNumber)+' and EmployersID = '+ltrim(@EmployersID)+')'
			 Set @paramdef = ' @result int Output '
			 Exec sp_executesql @cmd,@paramdef,@result Output

			 Set @Error = @@Error

			 If @Error != 0
				BEGIN
					Set @CNFMsgID = 1000
					GOTO error_handler
				END

			 If @result > 0 -- indicates that there are some coverage records for the Level
				BEGIN
					Set @CNFMsgID = 539 
					Set @JobStatus =  2

					EXEC cfg_Delete_InsertLogInfo @JobStatus, @stpName, @ServerID, @ParamList, @CNFMsgID, @error,    
																								 @AuditLogonID, @JobID OUTPUT
				END
		END
 
 
 	if @JobStatus = 0
 		BEGIN
 			Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsLevelsTableName)+' Where ProductsID = '+ltrim(@ProductsID)+' and OptionsID = '+ltrim(@OptionsID)+'
 			and EmployersID = '+ltrim(@EmployersID)+' and LevelFlag = '+ltrim(@LevelNumber)
 			Exec sp_executesql @cmd
 			
 			Set @Error  = @@Error

			 If @Error != 0
				BEGIN
					Set @CNFMsgID = 1000
					GOTO error_handler
				END
			
			Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsLevelsTextTableName)+' Where ProductsID = '+ltrim(@ProductsID)+' and 
			OptionsID = '+ltrim(@OptionsID)+' and EmployersID = '+ltrim(@EmployersID)+' and LevelFlag = '+ltrim(@LevelNumber)

 			Exec sp_executesql @cmd
 			
 			Set @Error  = @@Error

			 If @Error != 0
				BEGIN
					Set @CNFMsgID = 1000
					GOTO error_handler
				END
		END
		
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
GRANT  EXECUTE  ON [dbo].[stp_D_OptionsLevels]  TO [configuser]
GO



