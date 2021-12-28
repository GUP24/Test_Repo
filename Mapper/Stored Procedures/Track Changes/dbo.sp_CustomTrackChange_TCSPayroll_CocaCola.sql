create procedure stage.sp_CustomTrackChange_TCSPayroll_CocaCola      
      (          
       @intClientID    as int,           
       @intJobID      as int,        
       @intJobRunLogID  as int,        
       @intTestMode    as int,          
       @intAuditMode    as int,          
       @intTrackChanges as int          
      )          
        
        
AS        
        
/******************************************************************        
Purpose : This Proc will run job-specific Track Change Logic for TCS Coca Cola Payroll  
      
Returns :   None        
        
Authors : Gaye Finn 03/25/2011      
        
History:         
        
Notes:          
        
*******************************************************************/        
        
        
DECLARE @varStoredProc   varchar(200)        
DECLARE @varLogMsg    varchar(500)        
DECLARE @vcRegValue    varchar(255)        
DECLARE @varSPName  varchar(200)      
DECLARE @varMessage  varchar(200)      
  
DECLARE @intUpdateCount as INT  
  
  
/*        
 DECLARE @intClientID  int        
 DECLARE @intJobID   int        
 DECLARE @intJobRunLogID  int        
 DECLARE @intTestMode  int        
 DECLARE @intAuditMode  int        
 DECLARE @intTrackChanges int        
        
 SET  @intClientID  = 22029  
 SET  @intJobID    = 1475      
 SET  @intJobRunLogID  = -1        
 SET  @intTestMode   = 0     
 SET  @intAuditMode  = 0        
 SET  @intTrackChanges = 1        
*/        
        
BEGIN TRY   
  
        
SET @varStoredProc = 'sp_CustomTrackChange_TCSPayroll_CocaCola'        
         
IF (@intTrackChanges=1)    
BEGIN         
  
SET @varLogMsg = 'Send Claims as active when Claim Opens and Closes in the the same month i.e. New Termed'         
        
  
UPDATE DataIOGeneric  
SET   
Field9='Active',  
Field8=NULL,    
Field11 = 'A'  
WHERE    
Field11='T'    
AND  
mapActionCode='A'  
AND  
mapJobID = @intJobID    
    
SET @intUpdateCount=@@RowCount  
    
SET @varLogMsg=  @varLogMsg + 'Numbe of Rows Updated: ' + CAST(@intUpdateCount AS VARCHAR)  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg          
        
   
END    
        
      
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
