CREATE PROCEDURE stage.sp_JobLogic_bSwift_PERA_C03          
(          
 @intClientID    as int,          
    @intJobID      as int,          
    @intSystemID  as int,          
    @intJobRunLogID  as int,          
    @intTestMode    as int,          
    @intAuditMode    as int,          
    @intTrackChanges as int          
          
) AS          
          
/******************************************************************          
Purpose : This SP will insert Job Specific data to the DataIOGenericBSWIFT table    
    
Returns :    
    
Authors : P Killalea  23/Jan/2014    
    
History : Jeremy Gannaway 26/Feb/2014  QC#188429    
  -Added logic to include people without OptionsID 5058,5059,5060,5061,5062    
    
  Séamus Cunningham 18/Feb/2015  
  - QC: 200924 (Age value changing from 44 to 39)    
      
  - First file is for ee's whose age will be 39 and under as of 04.01.yyyy    
	AND who have NO current active coverage in PC.Optionsids 5058, 5059, 5060, or 5061.    
  - Second file is for ee's whose age will be 39 and under as of 04.01.yyyy    
	AND who DO HAVE current active coverage in PC.Optionsids 5058, 5059, or 5060.    
     
  - Added logic to Update Job Filename  
  - Added logic to include @AgeValue    
  - Added logic to include @runDate    
      
Notes:    
-- EXEC DBA.StageToDBO    
Example: EXECUTE [sp_JobLogic_bSwift_PERA_C03] 7029 ,2699 ,3 ,-1 ,0 ,0 ,1          
*******************************************************************/          
          
DECLARE @intError    int          
DECLARE @varMessage    varchar(255)          
DECLARE @varSPName    varchar(200)          
      
DECLARE @varLogMsg    varchar(500)          
          
DECLARE @vcRegValue VARCHAR(255)          
          
DECLARE @PlanYearStartText VARCHAR(20)          
DECLARE @PlanYearStartDate DATE        
Declare @RunDate DateTime      
      
/*          
 DECLARE @intClientID  int          
 DECLARE @intJobID   int          
 DECLARE @intJobRunLogID  int          
 DECLARE @intTestMode  int          
 DECLARE @intAuditMode  int          
 DECLARE @intTrackChanges int          
          
 SET  @intClientID  = 7029          
 SET  @intJobID    = 2699          
 SET  @intJobRunLogID  = -1          
 SET  @intTestMode   = 1          
 SET  @intAuditMode  = 0          
 SET  @intTrackChanges = 0          
*/          
          
BEGIN TRY          
          
SET @varSPName = 'sp_JobLogic_bSwift_PERA_C03'          
          
--Calculate Plan Year Start Date          
SET @PlanYearStartText = '04/01/'+CAST(YEAR(GETDATE()) as VARCHAR)          
SET @PlanYearStartDate = @PlanYearStartText         
      
------------------------------------      
-- QC: 200924      
DECLARE @AgeValue int = 39      
------------------------------------      
  
/*************************************************************************                  
 UPDATE JOB FILENAME                  
*************************************************************************/                  
SET @varLogMsg = 'Update the Job File Name'                  
                  
EXEC sp_br_UpdateJobFileName  @intClientID, @intJobID                
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
     
/******************************************************************      
  Set Run Date      
*******************************************************************/       
Set @varLogMsg = 'Set Run Date'       
      
Exec sp_mapGetDBRegValue @intClientID,       
      @intJobID,       
      'JobRunDate',      
      @vcRegValue OUTPUT      
             
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)      
 Begin      
 Set @runDate = GetDate()      
 End      
Else      
 Begin      
 Set @runDate = Convert (DateTime, @vcRegValue)      
 End    
       
Set @vcRegValue = NULL      
      
Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(8),@RunDate,112)    
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
      
/******************************************************************          
First file: ee's whose age will be 39 and under as of 04.01.yyyy     
AND who have NO current active coverage in PC.Optionsids 5058, 5059, 5060, or 5061.       
Filename: mmddyyyyy_copera_AEMailer-no units.xlsx       
Note:     
  - Exclude members whose P.BirthDate is < 18 years old as of 04/01/YYYY        
  - Only Active members (eePersonstatusID = 14) should be on this file       
*******************************************************************/       
          
SET @varLogMsg = 'Insert first file data to Generic table'          
          
INSERT INTO DataIOGenericBSWIFT          
(          
 [mapDataChangeDate],          
 [mapJobID],          
 [mapJobRunLogID],          
 [mapDirectionFlag],          
 [mapSystemID],          
 [mapClientID],          
 [mapRecordType],          
 [KeyField1],          
 [KeyField2],          
 [KeyField3],          
 [Field1],          
 [Field2],          
 [Field3],          
 [Field4],          
 [Field5],          
 [Field6],          
 [Field7],          
 [Field8],          
 [Field9],          
 [Field10]          
)          
SELECT          
 GETDATE(),          
 @intJobID,          
 @intJobRunLogID,          
 '0',          
 @intSystemID,          
 @intClientID,          
 'File01',          
 P.PersonsID,          
 P.PersonsID,          
 'File01',          
 UPPER(REPLACE(P.FirstName,',',' ')),          
 UPPER(LEFT(P.MiddleName,1)),          
 UPPER(REPLACE(P.LastName,',',' ')),          
 UPPER(REPLACE(P.Address,',',' ')),          
 UPPER(REPLACE(P.Address2,',',' ')),          
 UPPER(REPLACE(P.City,',',' ')),          
 UPPER(REPLACE(P.State,',',' ')),          
 REPLACE(P.Zip,',',' '),          
 CASE WHEN P.State = 'FC' THEN UPPER(REPLACE(P.Country,',',' '))          
   WHEN P.State IN ('AB', 'BC', 'MB', 'NB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA'          
   ELSE 'USA'          
 END,          
 CONVERT(VARCHAR(20),P.DateOfBirth,101)          
          
FROM    
 PersonsCampus P     
WHERE     
 P.mapJobsID = @intJobID          
 AND P.eePersonStatusID = 14           
 AND dbo.CalcCorrectAge(P.DateOfBirth,@PlanYearStartDate) <= @AgeValue          
 AND dbo.CalcCorrectAge(P.DateOfBirth,@PlanYearStartDate) >= 18          
 AND P.PersonsID NOT IN (SELECT PersonsID          
  FROM PersonCoverageCampus          
  WHERE mapJobsID = @intJobID          
   AND OptionsID in (5058,5059,5060,5061)    
   And ( CoverageEndDate is null    
   OR CoverageEndDate >= @RunDate)    
   )          
     
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg          
     
/******************************************************************          
Second file: ee's whose age will be 39 and under as of 04.01.yyyy     
AND who DO HAVE current active coverage in PC.Optionsids 5058, 5059, or 5060.       
Filename: mmddyyyyy_copera_AEMailer-1 to 3 units.xlsx       
Note:     
  - Exclude members whose P.BirthDate is < 18 years old as of 04/01/YYYY        
  - Only Active members (eePersonstatusID = 14) should be on this file      
*******************************************************************/          
          
SET @varLogMsg = 'Insert second file data to Generic table'           
          
INSERT INTO DataIOGenericBSWIFT          
(          
 [mapDataChangeDate],          
 [mapJobID],          
 [mapJobRunLogID],          
 [mapDirectionFlag],          
 [mapSystemID],          
 [mapClientID],          
 [mapRecordType],          
 [KeyField1],          
 [KeyField2],          
 [KeyField3],          
 [Field1],          
 [Field2],          
 [Field3],          
 [Field4],          
 [Field5],          
 [Field6],          
 [Field7],          
 [Field8],          
 [Field9],          
 [Field10]          
)          
SELECT          
 GETDATE(),          
 @intJobID,          
 @intJobRunLogID,          
 '0',          
 @intSystemID,          
 @intClientID,          
 'File02',          
 P.PersonsID,          
 P.PersonsID,          
 'File02',          
 UPPER(REPLACE(P.FirstName,',',' ')),          
 UPPER(LEFT(P.MiddleName,1)),          
 UPPER(REPLACE(P.LastName,',',' ')),          
 UPPER(REPLACE(P.Address,',',' ')),          
 UPPER(REPLACE(P.Address2,',',' ')),          
 UPPER(REPLACE(P.City,',',' ')),          
 UPPER(REPLACE(P.State,',',' ')),          
 REPLACE(P.Zip,',',' '),          
 CASE WHEN P.State = 'FC' THEN UPPER(REPLACE(P.Country,',',' '))          
   WHEN P.State IN ('AB', 'BC', 'MB', 'NB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA'          
   ELSE 'USA'          
 END,          
 CONVERT(VARCHAR(20),P.DateOfBirth,101)          
          
FROM PersonsCampus P          
 INNER JOIN PersonCoverageCampus PC          
  ON P.mapJobsID = PC.mapJobsID           
  AND P.PersonsID = PC.PersonsID          
WHERE P.mapJobsID = @intJobID          
 AND P.eePersonStatusID = 14          
 AND dbo.CalcCorrectAge(P.DateOfBirth,@PlanYearStartDate) <= @AgeValue          
 AND dbo.CalcCorrectAge(P.DateOfBirth,@PlanYearStartDate) >= 18          
 AND PC.OptionsID IN (5058,5059,5060)     
 And ( PC.CoverageEndDate is null    
 OR PC.CoverageEndDate >= @RunDate)       
         
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg          
                
END TRY          
          
BEGIN CATCH          
 --Get the SP Name          
   SELECT @varSPName = OBJECT_NAME(@@PROCID)          
          
   -- Store the Error Message in the var          
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)          
          
   --This will Raise the Error with the SP Name :: Error Message Set Above          
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')          
          
   /*************************************************************************          
    Log Error and Conclude Job Logging to mapDataProcessorMonitor          
   *************************************************************************/          
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0          
          
   RAISERROR(@varMessage, 16, 1)          
          
END CATCH; 

go
dba.stagetodbo
go
