Create Procedure stage.sp_Util_BAS_PayPeriodDates            
       (                                                    
        @intClientID          int,                                                    
        @intJobID             int,                         
        @intPeriod            int,              --Days in pay period
        @bitSetLastRunDateRegKey bit = 0,       --1 = Set the LastRunDate registry key at the end
        @dteJobRunDate        datetime OUTPUT,  --JobRunDate
        @dtePayrollBeginDate  datetime OUTPUT,  --PayrollBeginDate
        @dtePayrollEndDate    datetime OUTPUT   --PayrollEndDate
       )                                                    
                                              
As Begin                                                    
                                              
/******************************************************************                                                    
Purpose : This Proc will return BAS payroll begin and end dates and also allow the 
          calling procedure to set the LastRunDate if needed.
                                              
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
                                               
Declare @intJobRunLogID  int                                                    
Declare @vcRegValue   varchar(255)                                   
                                
DECLARE @runDate DATETIME                                     
                                          
                                              
Set  @varSPName = 'sp_Util_BAS_PayPeriodDates'                                 
                                            
                                            
BEGIN Try                                                 
                                            
/******************************************************************                                                   
   Get JobRunLogID                                                    
 *******************************************************************/                                                    
Set  @varLogMsg = 'Get JobRunLogID'                                                  
                                             
 Exec sp_mapGetDBRegValue @intClientID,                                                     
     @intJobID,                                                     
     'CurrentJobRunLogID',                                                    
     @vcRegValue OUTPUT                                                    
                                                            
 Set  @intJobRunLogID = @vcRegValue                                                    
                                                     
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                    
  
  
/******************************************************************  
  Get Run Date  
*******************************************************************/  
SET @varLogMsg = 'Get JobRunDate' 
  
EXEC sp_mapGetDBRegValue      @intClientID,  
                              @intJobID,  
                             'JobRunDate',  
                              @vcRegValue OUTPUT  
  
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)  
BEGIN  
 SET @runDate = GETDATE()  
END  
ELSE  
BEGIN  
 SET @runDate = CONVERT(datetime, @vcRegValue)  
END  
  
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @runDate, 120)  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
/******************************************************************  
  Get Data Date  
*******************************************************************/  
SET @varLogMsg = 'Get Prior Weekly Pay Period Dates'  
  
SET @dtePayrollEndDate = CONVERT(DATETIME, CONVERT(DATE, @runDate)) + '23:59:59.997'  
SET @dtePayrollEndDate = DATEADD(DAY, -1, @dtePayrollEndDate)  
  
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'LastRunDate', @vcRegValue Output  
  
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)  
BEGIN  
 SET @dtePayrollBeginDate = DATEADD(DAY,-@intPeriod, CONVERT(DATE, @runDate))  
END  
ELSE  
BEGIN  
 SET @dtePayrollBeginDate = CONVERT(DATE, @vcRegValue)
END  
  
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @dtePayrollBeginDate, 120) + ' - ' + CONVERT(VARCHAR, @dtePayrollEndDate, 120)  

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  


/******************************************************************   
  Return JobRunDate variable
*******************************************************************/       
SET @dteJobRunDate = @runDate

      
      
/******************************************************************   
  Set Run Date and Data Date for next run if indicated
*******************************************************************/         
IF(@bitSetLastRunDateRegKey = 1)
BEGIN

  Set @varLogMsg = 'Set Run Date for next run'   
  
  EXEC sp_Util_BAS_UpdateLastRunDate @intClientID, @intJobID, @dtePayrollEndDate
  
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
