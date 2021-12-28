CREATE PROCEDURE stage.sp_TCS_JobLogic_Tenet_T01 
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
Purpose : Perform custom job logic for the Tenet T01              
                
Inputs  :                 
              
Returns :   None                
                
Authors : Jay Buckley 05/07/2014   QC# 191965
                
History:  Jay Buckley 07/25/2014   QC# 191965 (continued)
		Added the 3rd file that will be merged into this feed.
		Whiledoing so removed all hard coded values from this SP.
               
Notes:                
               
*******************************************************************/                
              
/*              
 DECLARE @intClientID  int              
 DECLARE @intJobID   int              
 DECLARE @intSystemID  int              
 DECLARE @intJobRunLogID  int              
 DECLARE @intTestMode  int              
 DECLARE @intAuditMode  int              
 DECLARE @intTrackChanges int              
              
 SET  @intClientID  = 22027            
 SET  @intJobID    = 3433
 SET  @intSystemID  = 1              
 SET  @intJobRunLogID  = -1              
 SET  @intTestMode   = 1              
 SET  @intAuditMode  = 0              
 SET  @intTrackChanges = 0              
               
 EXEC sp_TCS_JobLogic_Tenet_T01 @intClientID,              
         @intJobID,              
         @intSystemID,              
         @intJobRunLogID,              
         @intTestMode,              
         @intAuditMode,              
         @intTrackChanges              
*/              
              
                
DECLARE @intError   int                
DECLARE @varMessage   varchar(2000)                
DECLARE @varSPName   varchar(100)                
DECLARE @varLogMsg   varchar(255)              
              
DECLARE @vcRegValue   varchar(255)              
              
SET  @varSPName = 'sp_TCS_JobLogic_Tenet_T01'

/******************************************************************
	Get CustomerNumber from mapEmployers
******************************************************************/
Set @varLogMsg = 'Get TCSCustomerNumber fron mapEmployers'

DECLARE @varCustomerNo   varchar(25)

Select @varCustomerNo = Emp.SourceExternalID
From mapEmployers Emp
	INNER JOIN mapJobs MJ
		on mj.mapEmployersID = Emp.mapEmployersID
	WHERE MJ.mapJobsID = @intJobID
              
/******************************************************************                
  Error Out Non Tenet Headers              
*******************************************************************/                 
SET @varLogMsg = 'Error Out Non Tenet Header Records'                 
                
UPDATE H        
SET H.mapErrorCode = '99'        
FROM DataIOTCSHeader H        
WHERE H.mapClientID = @intClientID        
 AND H.mapJobID = @intJobID        
 AND H.mapDirectionFlag = 0        
 AND H.CustomerNumber <> @varCustomerNo       
               
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                 
                
IF @@ERROR != 0                   
 BEGIN                  
  SET @intError = 1                  
  GOTO ERRORHANDLER                  
 END             
         
/******************************************************************          
  Update Timestamp on valid Header          
*******************************************************************/           
SET @varLogMsg = 'Update Timestamp in Header'           
          
UPDATE H           
SET ProcessDateTime = CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000',        
   CustomerName = 'Tenet Healthcare Corporation'        
FROM DataIOTCSHeader H          
WHERE H.mapClientID = @intClientID          
 AND H.mapJobID = @intJobID          
 AND H.mapDirectionFlag = 0
 AND H.CustomerNumber = @varCustomerNo
 AND H.mapErrorCode is NULL
          
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
        
IF @@ERROR != 0           
 BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END          
            
/******************************************************************                
  Error Out duplicate demo records
*******************************************************************/                 
SET @varLogMsg = 'Delete duplicate Demo records'                 
            
/*Delete */
Update d1
Set d1.mapErrorCode = '99'
from DataIOTCSDemo d1
WHERE d1.mapJobID = @intJobID         
 and d1.CustomerNumber <>  @varCustomerNo
 and d1.mapDirectionFlag = 0        
 and d1.EmployeeTaxpayerID        
   IN      (Select EmployeeTaxpayerID         
  FROM DataIOTCSDemo demo        
  WHERE demo.mapClientID = @intClientID          
   AND demo.mapJobID = @intJobID        
   AND demo.CustomerNumber = @varCustomerNo          
   AND demo.mapDirectionFlag = 0)           
         
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
        
IF @@ERROR != 0           
 BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END          
            
/******************************************************************                
  Upodate Customer Number on Demo            
*******************************************************************/                 
SET @varLogMsg = 'Update Customer Number on Demo'                 
            
Update demo            
Set demo.CustomerNumber = @varCustomerNo
FROM DataIOTCSDemo demo            
WHERE demo.mapClientID = @intClientID          
 AND demo.mapJobID = @intJobID        
 AND demo.CustomerNumber <> @varCustomerNo
 AND demo.mapDirectionFlag = 0
 AND demo.mapErrorCode is NULL
          
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
        
IF @@ERROR != 0           
 BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END           
         
/******************************************************************                
  Upodate EEID and Customer Number on Coverage        
*******************************************************************/        
SET @varLogMsg = 'Update EEID and Customer Number on Coverage'                 
            
Update cov            
Set cov.EmployeeID = Demo.EmployeeID,          
    cov.CustomerNumber = demo.CustomerNumber
FROM DataIOTCSCoverage cov    
	INNER JOIN DATAIOTCSDemo demo            
	on (demo.mapClientID = @intClientID    
	AND demo.mapJobID = @intJobID   
	AND demo.EmployeeTaxpayerID = cov.EmployeeID
	AND demo.mapDirectionFlag = 0
	AND demo.mapErrorCode is NULL)
WHERE cov.mapClientID = @intClientID    
	AND cov.mapJobID = @intJobID        
	AND cov.mapDirectionFlag = 0          
           
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
        
IF @@ERROR != 0           
 BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END  
 
/******************************************************************                
  Upodate Customer Number on Coverage that are not Tenet
*******************************************************************/        
SET @varLogMsg = 'Update Customer Number on Coverage'                 
                  
Update cov            
Set cov.CustomerNumber = @varCustomerNo          
FROM DataIOTCSCoverage cov            
WHERE cov.mapClientID = @intClientID    
      AND cov.mapJobID = @intJobID
      AND cov.CustomerNumber <> @varCustomerNo
      AND cov.mapDirectionFlag = 0          
                 
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
              
IF @@ERROR != 0           
 BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END
       
/******************************************************************                
  Upodate EEID and Customer Number on FMLA1        
*******************************************************************/        
SET @varLogMsg = 'Update EEID on FMLA1'                 
            
Update FML1          
Set FML1.EmployeeID = Demo.EmployeeID,          
    FML1.CustomerNumber = Demo.CustomerNumber           
FROM DataIOTCSFMLA1 FML1            
	INNER JOIN DATAIOTCSDemo demo            
	ON (demo.mapClientID = @intClientID          
	AND demo.mapJobID = @intJobID
	AND demo.EmployeeTaxpayerID = FML1.EmployeeID          
	AND demo.mapDirectionFlag = 0
	AND demo.mapErrorCode is NULL)
WHERE FML1.mapClientID = @intClientID          
 	AND FML1.mapJobID = @intJobID
 	AND FML1.CustomerNumber <> @varCustomerNo
 	AND FML1.mapDirectionFlag = 0           
        
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
        
IF @@ERROR != 0           
 BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END 
 
/******************************************************************                
  Upodate Customer Number on FMLA1 that are not Tenet
*******************************************************************/        
SET @varLogMsg = 'Update Customer Number on FMLA1'                 
                  
Update FML1            
Set FML1.CustomerNumber = @varCustomerNo          
FROM DataIOTCSFMLA1 FML1
WHERE FML1.mapClientID = @intClientID    
      AND FML1.mapJobID = @intJobID
      AND FML1.CustomerNumber <> @varCustomerNo
      AND FML1.mapDirectionFlag = 0          
                 
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
              
IF @@ERROR != 0           
 BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END
            
/******************************************************************                
  Upodate EEID and Customer Number on FMLA2        
*******************************************************************/        
SET @varLogMsg = 'Update EEID on FMLA2'                 
            
Update FML2          
Set FML2.EmployeeID = Demo.EmployeeID,          
    FML2.CustomerNumber = Demo.CustomerNumber           
FROM DataIOTCSFMLA2 FML2            
	INNER JOIN DATAIOTCSDemo demo            
	on (demo.mapClientID = @intClientID          
	AND demo.mapJobID = @intJobID
	AND demo.EmployeeTaxpayerID = FML2.EmployeeID          
	AND demo.mapDirectionFlag = 0
	AND demo.mapErrorCode is NULL)
WHERE FML2.mapClientID = @intClientID          
	AND FML2.mapJobID = @intJobID
	AND FML2.CustomerNumber <> @varCustomerNo
	AND FML2.mapDirectionFlag = 0           
        
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
        
IF @@ERROR != 0           
 BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END  
 
/******************************************************************                
  Upodate Customer Number on FMLA2 that are not Tenet
*******************************************************************/        
SET @varLogMsg = 'Update Customer Number on FMLA1'                 
                  
Update FML2            
Set FML2.CustomerNumber = @varCustomerNo          
FROM DataIOTCSFMLA2 FML2
WHERE FML2.mapClientID = @intClientID    
      AND FML2.mapJobID = @intJobID
      AND FML2.CustomerNumber <> @varCustomerNo
      AND FML2.mapDirectionFlag = 0          
                 
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
              
IF @@ERROR != 0           
 BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END
     
/******************************************************************                
  Error Out Trailer Records that are not custno 330948994              
*******************************************************************/                 
SET @varLogMsg = 'Error Out One of the Trailer Records'                 
                
UPDATE T              
SET mapErrorCode = '99'              
FROM DataIOTCSTrailer T              
WHERE mapClientID = @intClientID          
 AND mapJobID = @intJobID        
 AND T.mapDirectionFlag = 0              
 AND T.CustomerNumber <> @varCustomerNo
               
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                 
                
IF @@ERROR != 0                   
 BEGIN                  
  SET @intError = 1                  
  GOTO ERRORHANDLER                  
 END             
             
/******************************************************************                                                                  
  Update Trailer Counts                                                                  
*******************************************************************/                                                                   
SET @varLogMsg = 'Update Trailer Counts'                                                                   
                                                                  
EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                          
                                           
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg        
        
IF @@ERROR != 0                   
 BEGIN                  
  SET @intError = 1                  
  GOTO ERRORHANDLER                  
 END                                                   
RETURN                                                                  
        
/******************************************************************                                                                  
  Error Handler                                                                  
*******************************************************************/                           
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
