Create Procedure stage.sp_Util_BAS_UpdateLastRunDate
       (                                                    
        @intClientID          int,                                                    
        @intJobID             int,                         
        @dtePayrollEndDate    datetime   --PayrollEndDate
       )                                                    
                                              
As Begin                                                    
                                              
/******************************************************************                                                    
Purpose : This Proc will update the job registry key LastRunDate to one day past the 
          Payroll End Date
         
                                              
Table(s):                                              
                                             
Inputs  :                                             
                                              
Returns : None                                              
                                              
Authors : Richard W Collins  14-Nov-2014                                          
          QC #198005
          
History: 
                                                    
Notes:                                              
                                                    
*******************************************************************/                                                    
                                                    
Declare @intError   int                                                    
Declare @varMessage   varchar(2000)                                                    
Declare @varSPName   varchar(100)                                                    
Declare @varLogMsg   varchar(255)                                                  
Declare @intTestMode int
Declare @intJobRunLogID  int                                                    
Declare @vcRegValue   varchar(255)                                   
                                
DECLARE @runDate DATETIME                                     
                                          
                                              
Set  @varSPName = 'sp_Util_BAS_PayPeriodDates'                                 
                                            
                                            
BEGIN Try                                                 
                                   
SELECT @intTestMode = TestMode
FROM mapJobsPrefs
WHERE mapJobsID = @intJobID

IF (@intTestMode = 0)  
BEGIN                                  
  SET @varLogMsg = 'Set Run Date for next run'   
  
  UPDATE mrj
  SET   [Value] = CONVERT(VARCHAR,DateAdd(Day,1,@dtePayrollEndDate),101)  
  FROM  mapJobsRegistry mrj
  WHERE mapJobsId = @intJobID  
  AND   KeyValue = 'LastRunDate'  
  
  EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
END
 


End Try                                                  
                                                  
Begin Catch                                              
                                              
 --Get the SP Name                                                    
 SELECT @varSPName = OBJECT_NAME(@@PROCID)                                                    
                                                    
 -- Store the Error Message in the var                                                    
 Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                             
                                                       
 --This will Raise the Error with the SP Name :: Error Message Set Above                                                    
 Set @varMessage = @varSPName + ' :: ' + ISNull(@varMessage,'')                                                    
                                                       
 /*************************************************************************                                                    
 Log Error and Conclude Job Logging to mapDataProcessorMonitor                                                    
 *************************************************************************/                                                    
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                                    
                                              
 RaisError(@varMessage, 16, 1)                                                
   End Catch;                                              
End   

go
dba.stagetodbo
go
