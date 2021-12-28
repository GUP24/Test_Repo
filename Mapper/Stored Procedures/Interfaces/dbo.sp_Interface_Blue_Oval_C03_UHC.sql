CREATE PROCEDURE stage.sp_Interface_Blue_Oval_C03_UHC  
        (  
        @intEmployersID as int,   
        @intJobsID   as int,  
        @vcEmployerKeys as varchar(255)  
        )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will do the Blue Oval Tipton UHC Pull  
  
Inputs  :   EmployersID  
   JobID  
    
Returns :   None  
  
Authors : Christopher Richards  6/17/2002  
  
History: 	Richard W Collins  	08/03/2004    	Modified
	  	Added code to remove opt out terms added back from  
		Archives.  

		Richard W Collins	08/18/2004	Modified
		Relocated code on 8/3 to be executed before records count
		is saved to header.

Notes:    
  
Sample:  
  
exec  sp_Interface_Blue_Oval_C03_UHC 1000, 144  
*******************************************************************/  
  
DECLARE @intError    int  
DECLARE @varMessage    varchar(255)  
DECLARE @varSPName    varchar(50)  
  
DECLARE @intTestMode   int  
DECLARE @intNextYearMode  int  
DECLARE @intTrackChanges  int  
DECLARE @varLSPrefix   varchar(500)  
DECLARE @intLogLoadID   int  
DECLARE @intCampusEmployersID int  
  
DECLARE @varTableName   varchar(100)  
DECLARE @intCountRecords  int  
DECLARE @sSQL      varchar(1000)  
  
/*  
 DECLARE @intEmployersID  int  
 DECLARE @intJobsID   int  
 DECLARE @vcEmployerKeys  varchar(255)  
 SET  @intEmployersID  = 1000  
 SET  @intJobsID    = 144  
 SET  @vcEmployerKeys  = '(''21'', ''38'', ''56'')'  
*/  
  
SET NOCOUNT ON  
  
SET @varTableName = 'DataOutBlueOvalUHCC03Detail'  
  
  
/*************************************************************************  
TEST MODE - Next Year Mode  
See if we are supposed to be running in Test Mode -  
 TestMode = 1   - Do not update Campus in Test Mode  
 NextYearMode = 1  - Pull from Next Year Tables  
 TrackChanges = 1  - Perform Change Detection  
*************************************************************************/  
--Set the Defaults for these Vars  
exec sp_get_Job_Prefs @intEmployersID,   
      @intJobsID,  
      @intTestMode   OUTPUT,  
      @intNextYearMode OUTPUT,  
      @intTrackChanges OUTPUT  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 2  
  GOTO  ERRORHANDLER  
 END  
  
/*************************************************************************  
LOG LOAD ID  
Get the Next LogLoad ID  
*************************************************************************/  
--Get the Next LogLoad ID  
EXEC @intLogLoadID = sp_LogLoad_NoSelect @intEmployersID,   
           @intJobsID,   
           NULL,   
           NULL,   
           NULL,   
           NULL  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 3  
  GOTO  ERRORHANDLER  
 END  
  
/*************************************************************************  
CLEAR MAP ERROR'S TABLE  
Clear the mapErrors Table with the same JobsID  
*************************************************************************/  
DELETE  mapErrors  
WHERE  mapJobsID = @intJobsID  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 4  
  GOTO  ERRORHANDLER  
 END  
  
/*************************************************************************  
LINKED SERVER  
Get the Linked Server Info and Link the Server  
Get the Prefix to append to the TableName in the rest of this sp  
*************************************************************************/  
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,  
          @intJobsID,  
          @varLSPrefix OUTPUT  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 5  
  GOTO  ERRORHANDLER  
 END  
  
  
/*************************************************************************  
*************************************************************************  
Build the Cursor to get all the items for all the BO Companies  
*************************************************************************  
*************************************************************************/  
--Purge the data for the load  
DELETE  DataOutBlueOvalUHCC03Header  
WHERE  mapJobsID = @intJobsID  
  
  
DELETE  DataOutBlueOvalUHCC03Detail  
WHERE  mapJobsID = @intJobsID  
  
  
/*************************************************************************  
Populate CLIENT SPECIFIC TABLES  
*************************************************************************/  
SET @sSQL = '  
DECLARE Csr CURSOR   
FORWARD_ONLY STATIC READ_ONLY   
FOR  
SELECT DISTINCT E.[EmployerKey]  
FROM ' + @varLSPrefix + 'Employers AS E  
  INNER JOIN ' + @varLSPrefix + 'Products AS PROD ON E.[EmployersID] = PROD.[EmployersID]  
  INNER JOIN ' + @varLSPrefix + 'Options AS OPT  ON PROD.[ProductsID] = OPT.[ProductsID]  
WHERE [GroupEmployerID] = 5  
AND  ISNUMERIC(E.[EmployerKey]) = 1  
AND  E.[EmployerKey] IS NOT NULL  
AND  PROD.[EmployerKey] IN (''1'', ''2'')  
AND  OPT.[CarriersID] = 10  
AND  OPT.[OptOutFlag] = 0  
AND  OPT.[PolicyNumber] IS NOT NULL  
'  
  
EXEC (@sSQL)  
  
DECLARE @varTmpEmployersID   varchar(50)  
DECLARE @intCursorEmployersID int  
  
SET NOCOUNT ON  
  
OPEN Csr  
  
FETCH NEXT FROM Csr INTO @varTmpEmployersID  
  
WHILE (@@FETCH_STATUS <> -1)  
 BEGIN  
  IF (@@FETCH_STATUS <> -2)  
   BEGIN  
    IF CHARINDEX(@varTmpEmployersID, @vcEmployerKeys) > 0  
     BEGIN  
      SET @intCursorEmployersID = CAST(@varTmpEmployersID as int)  
  
      /*************************************************************************  
      GET CAMPUS TABLES  
      *************************************************************************/  
      exec sp_get_BAFF_CampusConfigTables @intCursorEmployersID,   
               @intJobsID,  
               @varLSPrefix,  
               @intCampusEmployersID OUTPUT  
  
      IF @@ERROR != 0   
       BEGIN  
        SET  @intError = 6  
        GOTO  ERRORHANDLER  
       END  
  
  
      /*************************************************************************  
      GET BAFF STANDARD TABLES  
      Extract the BAFF Standard Tables From Campus  
      *************************************************************************/  
      exec sp_get_BAFF_Standard_Tables @intCursorEmployersID,   
               @intJobsID,  
               @intLogLoadID,  
               @varLSPrefix,  
               @intNextYearMode,  
               @intCampusEmployersID  
  
      --Move the Data from Campus to ...40 Tables  
      exec sp_get_Mapper40_Tables   @intCursorEmployersID,  
               @intJobsID  
  
      IF @@ERROR != 0   
       BEGIN  
        SET  @intError = 7  
        GOTO  ERRORHANDLER  
       END  
  
  
      /*************************************************************************  
      CLIENT SPECIFIC TABLES  
      Move the information to the CLIENT SPECIFIC TABLES  
      *************************************************************************/  
      exec sp_DATAOUT_Blue_Oval_C03_UHC @intCursorEmployersID,   
               @intJobsID  
      IF @@ERROR != 0   
       BEGIN  
        SET  @intError = 8  
        GOTO  ERRORHANDLER  
       END  
  
  
      /***********************************************************  
      UPDATE THE FormerEEID Field  
      ***********************************************************/  
      exec sp_br_ReplaceField_For_Job   @intJobsID, @varTableName, 'EmployeeID', '-', NULL  
  
  
      UPDATE DO  
      SET  [FormerEEID] = ADO.[EmployeeID]  
      FROM DataOutBlueOvalUHCC03Detail AS DO  
        INNER JOIN ArchiveDataOutBlueOvalUHCC03Detail AS ADO  
         ON  ADO.[MapperID]   =  DO.[MapperID]  
         AND ADO.[EmployeeID] != DO.[EmployeeID]  
      WHERE DO.[mapJobsID] = @intJobsID  
     END  
   END  
  
  FETCH NEXT FROM Csr INTO @varTmpEmployersID  
 END  
  
CLOSE Csr  
  
DEALLOCATE Csr  
  
  
/*************************************************************************  
UPDATE THE TERMINATION RECORDS  
*************************************************************************/  
SET @sSQL = '  
DECLARE Csr CURSOR   
FORWARD_ONLY STATIC READ_ONLY   
FOR  
SELECT DISTINCT E.[EmployerKey]  
FROM ' + @varLSPrefix + 'Employers AS E  
  INNER JOIN ' + @varLSPrefix + 'Products AS PROD ON E.[EmployersID] = PROD.[EmployersID]  
  INNER JOIN ' + @varLSPrefix + 'Options AS OPT  ON PROD.[ProductsID] = OPT.[ProductsID]  
WHERE [GroupEmployerID] = 5  
AND  ISNUMERIC(E.[EmployerKey]) = 1  
AND  E.[EmployerKey] IS NOT NULL  
AND  PROD.[EmployerKey] IN (''1'', ''2'')  
AND  OPT.[CarriersID] = 10  
AND  OPT.[OptOutFlag] = 0  
AND  OPT.[PolicyNumber] IS NOT NULL  
'  
  
EXEC (@sSQL)  
  
SET NOCOUNT ON  
  
OPEN Csr  
  
FETCH NEXT FROM Csr INTO @varTmpEmployersID  
  
WHILE (@@FETCH_STATUS <> -1)  
 BEGIN  
  IF (@@FETCH_STATUS <> -2)  
   BEGIN  
    IF CHARINDEX(@varTmpEmployersID, @vcEmployerKeys) > 0  
     BEGIN  
      SET @intCursorEmployersID = CAST(@varTmpEmployersID as int)  
  
      /*************************************************************************  
      GET CAMPUS TABLES  
      *************************************************************************/  
      exec sp_get_BAFF_CampusConfigTables @intCursorEmployersID,   
               @intJobsID,  
               @varLSPrefix,  
               @intCampusEmployersID OUTPUT  
  
      IF @@ERROR != 0   
       BEGIN  
        SET  @intError = 6  
        GOTO  ERRORHANDLER  
       END  
  
  
      /*************************************************************************  
      GET BAFF STANDARD TABLES  
      Extract the BAFF Standard Tables From Campus  
      *************************************************************************/  
      exec sp_get_BAFF_Standard_Tables @intCursorEmployersID,   
               @intJobsID,  
               @intLogLoadID,  
               @varLSPrefix,  
               @intNextYearMode,  
               @intCampusEmployersID  
  
      --Move the Data from Campus to ...40 Tables  
      exec sp_get_Mapper40_Tables   @intCursorEmployersID,  
               @intJobsID  
  
      IF @@ERROR != 0   
       BEGIN  
        SET  @intError = 7  
        GOTO  ERRORHANDLER  
       END  
  
  
      /***********************************************************  
      UPDATE THE TERMINATION RECORDS  
      ***********************************************************/  
      IF @intTrackChanges = 1  
       BEGIN  
        EXEC sp_TrackChanges_BlueOval_C03_UHC @intCursorEmployersID,   
                  @intJobsID,   
                  @intTestMode,   
                  @intLogLoadID  
       END  
         
      IF @@ERROR != 0   
       BEGIN  
        SET  @intError = 10  
        GOTO  ERRORHANDLER  
       END  
     END  
   END  
  
  FETCH NEXT FROM Csr INTO @varTmpEmployersID  
 END  
  
CLOSE Csr  
  
DEALLOCATE Csr  
  
  
/*************************************************************************  
UPDATE THE HEADER RECORDS  
*************************************************************************/  
SET @sSQL = '  
DECLARE Csr CURSOR   
FORWARD_ONLY STATIC READ_ONLY   
FOR  
SELECT DISTINCT E.[EmployerKey]  
FROM ' + @varLSPrefix + 'Employers AS E  
  INNER JOIN ' + @varLSPrefix + 'Products AS PROD ON E.[EmployersID] = PROD.[EmployersID]  
  INNER JOIN ' + @varLSPrefix + 'Options AS OPT  ON PROD.[ProductsID] = OPT.[ProductsID]  
WHERE [GroupEmployerID] = 5  
AND  ISNUMERIC(E.[EmployerKey]) = 1  
AND  E.[EmployerKey] IS NOT NULL  
AND  PROD.[EmployerKey] IN (''1'', ''2'')  
AND  OPT.[CarriersID] = 10  
AND  OPT.[OptOutFlag] = 0  
AND  OPT.[PolicyNumber] IS NOT NULL  
'  
  
EXEC (@sSQL)  
  
SET NOCOUNT ON  
  
OPEN Csr  
  
FETCH NEXT FROM Csr INTO @varTmpEmployersID  
  
WHILE (@@FETCH_STATUS <> -1)  
 BEGIN  
  IF (@@FETCH_STATUS <> -2)  
   BEGIN  
    IF CHARINDEX(@varTmpEmployersID, @vcEmployerKeys) > 0  
     BEGIN  
      SET @intCursorEmployersID = CAST(@varTmpEmployersID as int)  
  
	/*   	Richard W Collins - 8/3/2004  - Moved code on 8/18/2004
     		Delete records from dataout for terminations that do not have  
	 	a coverage type.  This signals a person without a coverage record  
		who opts out in a previous file from being added back to the file  
		from track changes  
	*/  
  
	DELETE From DataOutBlueOvalUHCC03Detail  
	WHERE mapJobsID = @intJobsID  
	AND IsNull(ErrorFlag,'') = ''  
	AND  IsNull(ActionFlag,'') = 'T'  
	AND IsNull(CoverageType,'') = ''  

      /*************************************************************************  
      HEADER / TRAILER  
      *************************************************************************/  

      SELECT @intCountRecords = Count(*)  
      FROM DataOutBlueOvalUHCC03Detail  
      WHERE mapEmployersID = @intCursorEmployersID  
      AND  mapJobsID = @intJobsID  
      AND  ErrorFlag IS NULL  
  
  
      INSERT INTO DataOutBlueOvalUHCC03Header  
      (  
        [mapEmployersID],  
        [mapJobsID],  
        [mapFileLoadLogID],  
        [HeaderDetailRecordCount],  
        [HeaderFiller3]  
      ) VALUES  
      (  
        @intCursorEmployersID,  
        @intJobsID,  
        @intLogLoadID,  
        @intCountRecords,  
        '|'  
      )  
  
  
      IF @@ERROR != 0   
       BEGIN  
        SET  @intError = 11  
        GOTO  ERRORHANDLER  
       END  
     END  
   END  
  
  FETCH NEXT FROM Csr INTO @varTmpEmployersID  
 END  
  
CLOSE Csr  
  
DEALLOCATE Csr  
  
  
/*************************************************************************  
CONVERSION  
*************************************************************************/  
exec sp_Conversion_For_Job @intJobsID,   
       @varTableName  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 9  
  GOTO  ERRORHANDLER  
 END  
  
  
/*************************************************************************  
BUSINESS RULES  
*************************************************************************/  
-- exec sp_br_SSN_To_AllNumeric_For_Job @intJobsID, @varTableName, 'EmployeeID'  
-- exec sp_br_SSN_To_AllNumeric_For_Job @intJobsID, @varTableName, 'MemberSocialSecurityNumber'  
exec sp_br_ReplaceField_For_Job   @intJobsID, @varTableName, 'EmployeeID', '-', NULL  
exec sp_br_ReplaceField_For_Job   @intJobsID, @varTableName, 'MemberSocialSecurityNumber', '-', NULL  
  
exec sp_br_ReplaceField_For_Job   @intJobsID, @varTableName, 'PermanentZipcode', '-', NULL  
exec sp_br_ReplaceField_For_Job   @intJobsID, @varTableName, 'MailingZipcode', '-', NULL  
  
exec sp_br_ChangeDateFormat_For_Job  @intJobsID, @varTableName, 'EmploymentDate',  112  
exec sp_br_ChangeDateFormat_For_Job  @intJobsID, @varTableName, 'MemberBirthDate',  112  
exec sp_br_ChangeDateFormat_For_Job  @intJobsID, @varTableName, 'DeathDate',    112  
exec sp_br_ChangeDateFormat_For_Job  @intJobsID, @varTableName, 'MedicareAStartDate', 112  
exec sp_br_ChangeDateFormat_For_Job  @intJobsID, @varTableName, 'MedicareAStopDate',  112  
exec sp_br_ChangeDateFormat_For_Job  @intJobsID, @varTableName, 'MedicareBStartDate', 112  
exec sp_br_ChangeDateFormat_For_Job  @intJobsID, @varTableName, 'MedicareBStopDate',  112  
  
exec sp_br_ChangeDateFormat_For_Job  @intJobsID, @varTableName, 'CoverageStartDate',  112  
exec sp_br_ChangeDateFormat_For_Job  @intJobsID, @varTableName, 'CoverageChangeDate', 112  
exec sp_br_ChangeDateFormat_For_Job  @intJobsID, @varTableName, 'CoverageEndDate',  112  
exec sp_br_ChangeDateFormat_For_Job  @intJobsID, @varTableName, 'CoverageStartDate2', 112  
exec sp_br_ChangeDateFormat_For_Job  @intJobsID, @varTableName, 'CoverageChangeDate2', 112  
exec sp_br_ChangeDateFormat_For_Job  @intJobsID, @varTableName, 'CoverageEndDate2',  112 
exec sp_br_ChangeDateFormat_For_Job  @intJobsID, @varTableName, 'CoverageStartDate3', 112  
exec sp_br_ChangeDateFormat_For_Job  @intJobsID, @varTableName, 'CoverageChangeDate3', 112  
exec sp_br_ChangeDateFormat_For_Job  @intJobsID, @varTableName, 'CoverageEndDate3',  112  
  
exec sp_br_JobReplaceField_For_Job @intJobsID,'%',' '  
exec sp_br_JobReplaceField_For_Job @intJobsID,'''',' '  
exec sp_br_JobReplaceField_For_Job @intJobsID,',',' '  
exec sp_br_JobReplaceField_For_Job @intJobsID,'.',' '  
exec sp_br_JobReplaceField_For_Job @intJobsID,';',' '  
exec sp_br_JobReplaceField_For_Job @intJobsID,':',' '  
exec sp_br_JobReplaceField_For_Job @intJobsID,'-',' '  
exec sp_br_JobReplaceField_For_Job @intJobsID,'_',' '  
  
exec sp_br_ReplaceField_For_Job  @intJobsID, @varTableName, 'HomePhoneNumber', ' ', NULL  
  
exec sp_br_JobApplyFunctionToFields_For_Job @intJobsID,'UPPER'  
  
  
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)  
exec sp_br_ZeroPad_For_Job @intJobsID  
  
  
/*************************************************************************  
Business Rules - Updates  
*************************************************************************/  
UPDATE DO  
SET  VersionIndicator = 'V1.20'  
FROM DataOutBlueOvalUHCC03Detail DO  
WHERE mapJobsID = @intJobsID  
  
  
/*   	Richard W Collins - 8/3/2004  
     	Delete records from dataout for terminations that do not have  
 	a coverage type.  This signals a person without a coverage record  
	who opts out in a previous file from being added back to the file  
	from track changes  
*/  
  
DELETE From DataOutBlueOvalUHCC03Detail  
WHERE mapJobsID = @intJobsID  
AND IsNull(ErrorFlag,'') = ''  
AND  IsNull(ActionFlag,'') = 'T'  
AND IsNull(CoverageType,'') = ''  
  
  
/*************************************************************************  
Update ErrorTableName  
*************************************************************************/  
UPDATE  mapErrorReport  
SET  [FileName] = CONVERT(varchar, GetDate(), 112)  
WHERE  mapJobsID = @intJobsID  
  
  
/*************************************************************************  
UPDATE LOAD LOG ID  
*************************************************************************/  
UPDATE  mapFileLoadLog   
SET  CompletedDateTime = GetDate(), LoadSuccess = 1  
WHERE  mapFileLoadLogID = @intLogLoadID   
  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
  
RETURN  
  
  
ERRORHANDLER:  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'  
   WHEN 2 THEN 'Error getting mapJob Pref Information'  
   WHEN 3 THEN 'Error getting the Log Log ID'  
   WHEN 4 THEN 'Error Deleting the Error Table'  
   WHEN 5 THEN 'Error getting the Linked Server Information'  
   WHEN 6 THEN 'Error getting the Campus Config Table and Campus EmployersID'  
   WHEN 7 THEN 'Error getting the BAFF 4.0 Standard Campus Tables'  
   WHEN 8 THEN 'Error getting the DataOut BAFF 4.0 Standard data'  
   WHEN 9 THEN 'Error performing the BAFF 4.0 Standard Conversions'  
   WHEN 10 THEN 'Error performing the Track Changes'  
   WHEN 11 THEN 'Error updating the Trailer Record'  
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  

go
dba.stagetodbo
go
