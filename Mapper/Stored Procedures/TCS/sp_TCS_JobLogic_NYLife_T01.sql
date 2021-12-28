CREATE PROCEDURE stage.sp_TCS_JobLogic_NYLife_T01            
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
Purpose : Perform custom job logic for the New York Life T01            
              
Inputs  :               
            
Returns :   None              
              
Authors : Jay Buckley 05/20/2013   QC# 143394          
              
History:  Gopala 04/08/2019	#TASK0333063	Added Coverage delete logic for Cust <> NYL
             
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
            
 SET  @intClientID  = 22034          
 SET  @intJobID    = 2992          
 SET  @intSystemID  = 1            
 SET  @intJobRunLogID  = -1            
 SET  @intTestMode   = 1            
 SET  @intAuditMode  = 0            
 SET  @intTrackChanges = 0            
             
 EXEC sp_TCS_JobLogic_NYLife_T01 @intClientID,            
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
            
SET  @varSPName = 'sp_TCS_JobLogic_NYLife_T01'             
            
/******************************************************************              
  Error Out One of the Header Records            
*******************************************************************/               
SET @varLogMsg = 'Error Out One of the Header Records'               
              
UPDATE H      
SET mapErrorCode = '99'      
FROM DataIOTCSHeader H      
WHERE mapClientID = @intClientID      
 AND mapJobID = @intJobID      
 AND mapDirectionFlag = 0      
 AND H.CustomerNumber <> 330948994      
             
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg               
              
IF @@ERROR != 0                 
 BEGIN                
  SET @intError = 1                
  GOTO ERRORHANDLER                
 END           
       
/******************************************************************        
  Update Timestamp in Header        
*******************************************************************/         
SET @varLogMsg = 'Update Timestamp in Header'         
        
UPDATE H         
SET ProcessDateTime = CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000',      
   CustomerName = 'New York Life'      
FROM DataIOTCSHeader H        
WHERE mapClientID = @intClientID        
 AND mapJobID = @intJobID        
 AND mapDirectionFlag = 0        
        
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg        
      
IF @@ERROR != 0         
 BEGIN        
  SET  @intError = 1        
  GOTO  ERRORHANDLER        
 END        
          
/******************************************************************              
  Delete duplicate Demo records          
*******************************************************************/               
SET @varLogMsg = 'Delete duplicate Demo records'               
          
Delete        
from DataIOTCSDemo      
WHERE mapJobID = 2992       
 and CustomerNumber = 330949329      
 and mapDirectionFlag = 0      
 and EmployeeTaxpayerID      
   IN      (Select EmployeeTaxpayerID       
  FROM DataIOTCSDemo demo      
  WHERE demo.mapClientID = @intClientID        
   AND demo.mapJobID = @intJobID      
   AND demo.CustomerNumber <> 330949329        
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
Set demo.CustomerNumber = 330948994        
FROM DataIOTCSDemo demo          
WHERE mapClientID = @intClientID        
 AND mapJobID = @intJobID      
 AND demo.CustomerNumber <> 330948994        
 AND demo.mapDirectionFlag = 0         
        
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
          
Update Cov          
Set Cov.EmployeeID = Demo.EmployeeID,        
 cov.CustomerNumber = demo.CustomerNumber        
FROM DataIOTCSCoverage Cov          
 inner join DATAIOTCSDemo demo          
  on	demo.mapJobId = cov.mapJobId
   And demo.EmployeeTaxpayerID = cov.EmployeeID        
   AND demo.mapDirectionFlag = 0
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
  Delete Coverage records that are not 330948994
*******************************************************************/               
SET @varLogMsg = 'Delete Coverage records that are not 330948994'               
          
Delete        
from DataIOTCSCoverage    
WHERE mapJobID = @intJobID       
 and mapClientID = @intClientID
 and CustomerNumber <> 330948994      
 and mapDirectionFlag = 0      
       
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
 inner join DATAIOTCSDemo demo          
  on FML1.mapJobID = demo.mapJobID
   And FML1.EmployeeID = demo.EmployeeTaxpayerID        
   AND demo.mapDirectionFlag = 0     
WHERE FML1.mapClientID = @intClientID        
 AND FML1.mapJobID = @intJobID      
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
 inner join DATAIOTCSDemo demo          
  on FML2.mapJobID = demo.mapJobID
   And FML2.EmployeeID = demo.EmployeeTaxpayerID        
   AND demo.mapDirectionFlag = 0
WHERE FML2.mapClientID = @intClientID        
 AND FML2.mapJobID = @intJobID      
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
 AND T.CustomerNumber <> 330948994        
             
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
