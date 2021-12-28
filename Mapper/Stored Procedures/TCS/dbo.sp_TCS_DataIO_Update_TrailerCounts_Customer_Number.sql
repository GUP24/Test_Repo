CREATE PROCEDURE stage.sp_TCS_DataIO_Update_TrailerCounts_Customer_Number          
(            
	@intClientID   as int,             
	@intJobID      as int,            
	@intJobRunLogID    as int,
	@intCustomerNumber as int
)            
          
AS          
          
/******************************************************************          
Purpose :	This Proc will count the number of records in the 
			DataIOTCS tables and update the TCS Trailer record to  
			reflect those values       BY TCS CUSTOMER NUMBER 
          
Inputs  :	EmployersID          
			JobID          
			LoadLogID          
           
Returns :   None          
          
Authors :	Gopala   05/06/2021          
          
History:           
          
Notes:            
          
Sample:          
          
DECLARE @intClientID  int          
DECLARE @intJobID   int          
DECLARE @intJobRunLogID  int          
DECLARE @intCustomerNumber  int          
          
SET  @intClientID  = 20004          
SET  @intJobID    = 1406          
SET  @intJobRunLogID   = -1          
SET  @intCustomerNumber   = 0          
          
EXEC  [dbo].[sp_TCS_DataIO_Update_TrailerCounts_Customer_Number]    @intClientID,           
													@intJobID,          
													@intJobRunLogID,
													@intCustomerNumber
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
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

SET @varLogMsg = 'Get Demo Record Counts'  

SELECT @intTotalIndividualBasicDataRecords = COUNT(*)
FROM DataIOTCSDemo
WHERE mapJobID = @intJobID
	AND mapDirectionFlag = 0
	AND mapErrorCode IS NULL
	AND CustomerNumber = @intCustomerNumber

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

SET @varLogMsg = 'Get Coverage Record Counts'  

SELECT @intTotalCoverageRecords = COUNT(*)
FROM DataIOTCSCoverage
WHERE mapJobID = @intJobID
	AND mapDirectionFlag = 0
	AND mapErrorCode IS NULL
	AND CustomerNumber = @intCustomerNumber

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

SET @varLogMsg = 'Get Deduction Record Counts'  

SELECT @intTotalPaymentDeductionRecords = COUNT(*)
FROM DataIOTCSDeduction
WHERE mapJobID = @intJobID
	AND mapDirectionFlag = 0
	AND mapErrorCode IS NULL
	AND CustomerNumber = @intCustomerNumber

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

SET @varLogMsg = 'Get FMLA1 Record Counts'  

SELECT @intTotalFMLA1DataRecords = COUNT(*)
FROM DataIOTCSFMLA1
WHERE mapJobID = @intJobID
	AND mapDirectionFlag = 0
	AND mapErrorCode IS NULL
	AND CustomerNumber = @intCustomerNumber

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

SET @varLogMsg = 'Get FMLA2 Record Counts'  

SELECT @intTotalFMLA2DataRecords = COUNT(*)
FROM DataIOTCSFMLA2
WHERE mapJobID = @intJobID
	AND mapDirectionFlag = 0
	AND mapErrorCode IS NULL
	AND CustomerNumber = @intCustomerNumber

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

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
FROM DataIOTCSTrailer DOTR
WHERE DOTR.mapJobID = @intJobID
	AND mapDirectionFlag = 0
	AND CustomerNumber = @intCustomerNumber

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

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
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0          
           
           
 RAISERROR(@varMessage, 16, 1)          
          
 RETURN 

go
dba.stagetodbo
go
