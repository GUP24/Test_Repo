CREATE PROCEDURE [dbo].[sp_TCS_JobLogic_Time_Warner_T01]                  
(                    
 @intEmployersID   as int,                     
 @intJobsID      as int,                    
 @intLogLoadID    as int,                    
 @intTestMode    as int,        
 @intAuditMode  as int,                  
 @intTrackChanges as int                  
)                    
                  
AS                  
                  
/******************************************************************                  
Purpose : This Proc will run job-specific logic for Time Warner Inc                  
                  
Inputs  : EmployersID                  
   JobID                  
   LoadLogID                  
   TestMode                  
                   
Returns :   None                  
                  
Authors : Jay Buckley QC#186539  11/21/2013      
                  
History:       
      
Notes:                    
                  
Sample:                  
                  
DECLARE @intEmployersID  int                  
DECLARE @intJobsID   int                  
DECLARE @intLogLoadID  int                  
DECLARE @intTestMode  int                  
                  
SET  @intEmployersID  = 20002                  
SET  @intJobsID    = 1401                  
SET  @intLogLoadID   = -1                  
SET  @intTestMode   = 1                  
                  
EXEC  [dbo].[sp_TCS_JobLogic_Time_Warner_T01]   @intEmployersID,                   
               @intJobsID,                  
               @intLogLoadID,                  
               @intTestMode               
*******************************************************************/                  
                  
DECLARE @intError    int                  
DECLARE @varMessage    varchar(255)                  
DECLARE @varSPName    varchar(50)                  
DECLARE @varStoredProc   varchar(200)                  
DECLARE @varLogMsg    varchar(200)                  
        
DECLARE @customerNumber varchar(25)                  
DECLARE @customerName varchar(100)        
        
DECLARE @intTotalIndividualBasicDataRecords int        
DECLARE @intTotalCoverageRecords int        
DECLARE @intTotalPaymentDeductionRecords int        
DECLARE @intTotalFMLA1DataRecords int        
DECLARE @intTotalFMLA2DataRecords int        
        
SET NOCOUNT ON                  
                  
SET @varStoredProc = 'sp_TCS_JobLogic_Time_Warner_T01'            
SET @customerNumber = '330348902'        
SET @customerName = 'TIME WARNER INC.'        
      
/*****************************************************************************                  
 Delete Demo records here the EmployeeID matches an 06 record that has a       
 reportingreporting group in the list and there are no Coverage records for    
 the Employee     
******************************************************************************/                   
SET @varLogMsg = 'Delete Demo Records'           
      
Delete from DataOutTCSDemo      
      
 Where (EmployeeID IN     
 (Select EmployeeID from DataOutTCSFMLA2      
  Where ReportingGroup IN ('000050', '000051', '000052', '000054', '000055', '000062', '000064',    
   '000069', '000070', '000072', '000073', '000074', '000075', '000076', '000077', '000078',    
   '000079', '000081', '000083', '000084', '000085', '000086', '000087', '000089', '000090',    
   '000091', '000092', '000093', '000094', '000095', '000096', '000097', '000150', '000161',    
   '000162', '000165', '000174', '000178', '000181', '000190', '000275', '000277', '000321',    
   '000322', '000323', '000324', '000325', '000326', '000450', '000497', '000630', '000631',    
   '000634', '000639', '000643', '000645', '000666', '000660')))    
 and     
  (EmployeeID not IN (Select EmployeeID from DataOutTCSCoverage as Cov    
     where Cov.EmployeeID = EmployeeID))      
        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR        
    
/*****************************************************************************                  
 Delete FMLA reocrds 05 where the EmployeeID matches an 06 record that has a       
 reportingreporting group in the list      
******************************************************************************/                   
SET @varLogMsg = 'Delete FMLA1 Records'           
      
Delete from DataOutTCSFMLA1      
      
 Where      
  EmployeeID IN (Select EmployeeID from DataOutTCSFMLA2      
  Where ReportingGroup IN ('000050', '000051', '000052', '000054', '000055', '000062', '000064', '000069',      
  '000070', '000072', '000073', '000074', '000075', '000076', '000077', '000078', '000079', '000081',      
  '000083', '000084', '000085', '000086', '000087', '000089', '000090', '000091', '000092', '000093',      
  '000094', '000095', '000096', '000097', '000150', '000161', '000162', '000165', '000174', '000178',      
  '000181', '000190', '000275', '000277', '000321', '000322', '000323', '000324', '000325', '000326',      
  '000450', '000497', '000630', '000631', '000634', '000639', '000643', '000645', '000666', '000660'))      
        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR          
       
/*****************************************************************************                  
 Delete FMLA reocrds 06 where the reporting group matches list      
******************************************************************************/                   
SET @varLogMsg = 'Delete FMLA2 Records'           
      
Delete from DataOutTCSFMLA2      
      
 Where ReportingGroup IN ('000050', '000051', '000052', '000054', '000055', '000062', '000064', '000069',      
  '000070', '000072', '000073', '000074', '000075', '000076', '000077', '000078', '000079', '000081',      
  '000083', '000084', '000085', '000086', '000087', '000089', '000090', '000091', '000092', '000093',      
  '000094', '000095', '000096', '000097', '000150', '000161', '000162', '000165', '000174', '000178',      
  '000181', '000190', '000275', '000277', '000321', '000322', '000323', '000324', '000325', '000326',      
  '000450', '000497', '000630', '000631', '000634', '000639', '000643', '000645', '000666', '000660')      
        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR          
        
/*****************************************************************************                  
 Update Trailer Record Counts        
******************************************************************************/              
             
SET @varLogMsg = 'Update Trailer Record Counts'           
EXEC sp_TCS_Update_TrailerCounts @intEmployersID, @intJobsID, @intLogLoadID         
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
