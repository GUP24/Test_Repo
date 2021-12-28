CREATE PROCEDURE stage.sp_TCS_Update_TrailerCounts          
(            
	@intEmployersID   as int,             
	@intJobsID      as int,            
	@intLogLoadID    as int
)            
          
AS          
          
/******************************************************************          
Purpose :	This Proc will count the number of records in the TCS
			tables and update the TCS Trailer record to reflect 
			those values       
          
Inputs  :	EmployersID          
			JobID          
			LoadLogID          
           
Returns :   None          
          
Authors :	Jeremy Gannaway		08/13/2010          
          
History:    Felipe De Jesus		07/16/2012      
			-Updated to not count records with ErrorFlags raised.  
			
			Jeremy Gannaway		08/16/2012
			-Changed ErrorCode to ErrorFlag in Update statements.
          
Notes:                    
          
Sample:          
          
DECLARE @intEmployersID  int          
DECLARE @intJobsID   int          
DECLARE @intLogLoadID  int          
          
SET  @intEmployersID  = 20004          
SET  @intJobsID    = 1406          
SET  @intLogLoadID   = -1          
          
EXEC  [dbo].[sp_TCS_Update_TrailerCounts]   @intEmployersID,           
											@intJobsID,          
											@intLogLoadID    
*******************************************************************/          
          
DECLARE @intError    int          
DECLARE @varMessage    varchar(255)          
DECLARE @varSPName    varchar(50)          
DECLARE @varStoredProc   varchar(200)          
DECLARE @varLogMsg    varchar(200)          

DECLARE @intTotalIndividualBasicDataRecords int
DECLARE @intTotalCoverageRecords int
DECLARE @intTotalPaymentDeductionRecords int
DECLARE @intTotalFMLA1DataRecords int
DECLARE @intTotalFMLA2DataRecords int

SET NOCOUNT ON          
          
SET @varStoredProc = 'sp_TCS_Update_TrailerCounts'

/*****************************************************************************          
 Get Record Counts
******************************************************************************/      
     
SET @varLogMsg = 'Get Record Counts'   
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

SET @varLogMsg = 'Get Demo Record Counts'  

SELECT @intTotalIndividualBasicDataRecords = COUNT(*)
FROM DataOutTCSDemo
WHERE mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID
	AND ErrorFlag IS NULL

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

SET @varLogMsg = 'Get Coverage Record Counts'  

SELECT @intTotalCoverageRecords = COUNT(*)
FROM DataOutTCSCoverage
WHERE mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID
	AND ErrorFlag IS NULL

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

SET @varLogMsg = 'Get Deduction Record Counts'  

SELECT @intTotalPaymentDeductionRecords = COUNT(*)
FROM DataOutTCSDeduction
WHERE mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID
	AND ErrorFlag IS NULL

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

SET @varLogMsg = 'Get FMLA1 Record Counts'  

SELECT @intTotalFMLA1DataRecords = COUNT(*)
FROM DataOutTCSFMLA1
WHERE mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID
	AND ErrorFlag IS NULL

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

SET @varLogMsg = 'Get FMLA2 Record Counts'  

SELECT @intTotalFMLA2DataRecords = COUNT(*)
FROM DataOutTCSFMLA2
WHERE mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID
	AND ErrorFlag IS NULL

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

/*****************************************************************************          
 Insert Trailer Record Counts
******************************************************************************/           

SET @varLogMsg = 'Insert Trailer Record Counts'   

UPDATE DOTR
SET TotalIndividualBasicDataRecords = REPLACE(STR(@intTotalIndividualBasicDataRecords, 9), ' ', '0'),
	TotalCoverageRecords = REPLACE(STR(@intTotalCoverageRecords, 10), ' ', '0'),
	TotalPaymentDeductionRecords = REPLACE(STR(@intTotalPaymentDeductionRecords, 9), ' ', '0'),
	TotalFMLA1DataRecords = REPLACE(STR(@intTotalFMLA1DataRecords, 9), ' ', '0'),
	TotalFMLA2DataRecords = REPLACE(STR(@intTotalFMLA2DataRecords, 9), ' ', '0')	
FROM DataOutTCSTrailer DOTR
WHERE DOTR.mapEmployersID = @intEmployersID
	AND DOTR.mapJobsID = @intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

RETURN          
          
          
ERRORHANDLER:          
 --Get the SP Name          
SELECT @varSPName = OBJECT_NAME(@@PROCID)


          
 -- Store the Error Message in the var          
 SELECT @varMessage =           
  CASE @intError          
   WHEN 10 THEN 'Error at ' + @varLogMsg          
   ELSE 'General Error at #' + Cast(@intError as varchar)          
  END          
          
 --This will Raise the Error with the SP Name :: Error Message Set Above          
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')          
           
 /*************************************************************************          
  Log Error and Conclude Job Logging to mapDataProcessorMonitor          
 *************************************************************************/          
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0          
           
           
 RAISERROR(@varMessage, 16, 1)          
          
 RETURN 

go
dba.stagetodbo
go
