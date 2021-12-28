CREATE PROCEDURE stage.sp_TCS_JobLogic_NortonHealth_T01    
      (                                                                      
       @intClientID    as int,                                                                       
       @intJobID      as int,                                                                    
       @intSystemID  as int,                                                                    
       @intJobRunLogID  as int,                                                                    
       @intTestMode    as int,                                                                      
       @intAuditMode    as int,                                                                      
       @intTrackChanges as int                                                                      
      )                                                                      
                                                                    
AS                                                                    
                                                                    
/******************************************************************                                                                    
Purpose : This Proc will run job-specific logic for the TCS feed for NortonHealth                                                                    
                                                                    
Inputs  :   ClientID                                                                    
   JobID                                                                    
   TestMode                                                                    
   AuditMode                                                                    
   TrackChanges                                                                    
                                                                      
Returns :   None                                                                    
                                                                    
Authors : Jay Buckley   02/05/2014          
          
                                                                    
History:  Jay Buckley   03/26/14 changing to bSwift file layout    
    Expanded EEID on record 8 and addition of Supervisor name    
        
   Richard Collins  02/26/2015  QC#201205    
   Replaced carNortonHealthCareTCSMapping with JobDataConfig table    
                                                                    
Notes:                                                                      
                                                                    
*******************************************************************/                                                                    
                                                                    
DECLARE @intError    int                                                                    
DECLARE @varMessage    varchar(255)                                                                    
DECLARE @varSPName    varchar(50)                                                                    
                                                                    
DECLARE @varStoredProc   varchar(200)                                                                    
DECLARE @varLogMsg    varchar(500)                                                                    
DECLARE @vcRegValue    varchar(255)                                                                    
DECLARE @runDate    datetime                                           
                                                                
/*                                                                    
 DECLARE @intClientID  int            
 DECLARE @intJobID   int          
 DECLARE @intJobRunLogID  int         
 DECLARE @intTestMode  int                                                                    
 DECLARE @intAuditMode  int                                                             
 DECLARE @intTrackChanges int                      
                                                                    
 SET  @intClientID  = 20036                                                                    
 SET  @intJobID    = 1708                                                                    
 SET  @intJobRunLogID  = -1                                                                
 SET  @intTestMode   = 1                                  
 SET  @intAuditMode  = 0                                                                    
 SET  @intTrackChanges = 0                                                                    
*/                                                                    
                                                             
                                                                    
SET @varStoredProc = 'sp_TCS_JobLogic_NortonHealth_T01'                                                                    
                                                                                  
/*****************************************************************************                                
 TCS Mapping - Update Reporting Group using carNortonHealthCareTCSMapping                        
******************************************************************************/                                
SET @varLogMsg = 'TCS Mapping - Update Reporting Group'                                        
      
UPDATE FMLA2           
 Set ReportingGroup = '099999'      
From DataIOTCSFMLA2 FMLA2      
Where FMLA2.mapJobID = @intJobID          
 and FMLA2.mapDirectionFlag = '0'          
                            
UPDATE FMLA2           
 --Set ReportingGroup = carNHC.ReportGroup    
 Set ReportingGroup = carNHC.Field2    
    
From DataIOTCSFMLA2 FMLA2      
 INNER JOIN  DataIOTCSRecord8 REC8          
  ON FMLA2.mapJobID = REC8.mapJobID           
  and FMLA2.EmployeeID = REC8.EmployeeID          
  -- QC #201205 changes    
 INNER JOIN mapJobDataConfig carNHC    
    on REC8.Field4 = carNHC.Field1    
                   
    and carNHC.ActiveConfiguration = 1    
    AND carNHC.mapJobID = FMLA2.mapJobID    
        
    --mapJobDataConfigDetailID = 6    
 --INNER JOIN carNortonHealthCareTCSMapping carNHC          
--  on REC8.Field4 = carNHC.SupervisorCode          
           
Where FMLA2.mapJobID = @intJobID          
 and FMLA2.mapDirectionFlag = '0'          
    
UPDATE FMLA2           
 Set ManagerFirstName = RTRIM(CASE     
      WHEN CHARINDEX(' ', CASE WHEN RTRIM(Rec8.Field5) = '' THEN ''    
          ELSE LTRIM(RIGHT(Rec8.Field5, LEN(Rec8.Field5) - CHARINDEX(',',Rec8.Field5)))    
           END) > 0    
       THEN LEFT(LTRIM(RIGHT(Rec8.Field5, LEN(Rec8.Field5) - CHARINDEX(',',Rec8.Field5))), CHARINDEX(' ',     
        LTRIM(RIGHT(Rec8.Field5, LEN(Rec8.Field5) - CHARINDEX(',',Rec8.Field5)))))    
        ELSE LTRIM(RIGHT(Rec8.Field5, LEN(Rec8.Field5) - CHARINDEX(',',Rec8.Field5)))    
 END),    
    
 ManagerLastName = CASE    
  WHEN RTRIM(Rec8.Field5) = '' THEN ''    
   ELSE RTRIM(REPLACE(Rec8.Field5, RTRIM(', ' + LTRIM(RIGHT(Rec8.Field5, LEN(Rec8.Field5)     
    - CHARINDEX(',',Rec8.Field5)))), ''))    
  END    
    
From DataIOTCSFMLA2 FMLA2      
 INNER JOIN  DataIOTCSRecord8 REC8          
  ON FMLA2.mapJobID = REC8.mapJobID           
  and FMLA2.EmployeeID = REC8.EmployeeID          
           
Where FMLA2.mapJobID = @intJobID          
 and FMLA2.mapDirectionFlag = '0'    
                                          
IF @@ERROR != 0                                   
 BEGIN                                  
  SET  @intError = 1                                  
  GOTO  ERRORHANDLER                                  
 END                                  
                            
EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                             
                                                              
Return          
          
                                                                    
ERRORHANDLER:                                                   
 --Get the SP Name                                                                    
SELECT @varSPName = OBJECT_NAME(@@PROCID)


                                                                    
 -- Store the Error Message in the var                                                                    
 SELECT @varMessage =                                                                     
  CASE @intError                                
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'                                                               
   ELSE 'General Error at ' + Cast(@intError as varchar)                                                                    
  END                                                                    
                       --This will Raise the Error with the SP Name :: Error Message Set Above                                                                    
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                                                    
                                                                     
 /*************************************************************************                                                                    
  Log Error and Conclude Job Logging to mapDataProcessorMonitor                                                                    
 *************************************************************************/                                           
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0                                                     
                                       
 RAISERROR(@varMessage, 16, 1)                                                                    
                                                         
 RETURN 

go
dba.stagetodbo
go
