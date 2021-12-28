CREATE PROCEDURE [stage].[sp_JobLogic_ETS_Monitor]                                                                                                                                
      (                                                                                                                                                                                                                                                      
       @intJobsID      as int                                                                                                                                                                                                                                         
      )                                                                                                                                  
                                                                                                                                 
                                                                                                                                
AS                                                                                                                                
                                                                                                                                
/******************************************************************                                                                                                                                
Purpose : This is a monitoring job which will alert the team via email if an ETS job is set to custom parameters                                                                                                                        
                                                                                                                                                                                                                                                           
Returns : None                                                                                                                                

History:  P Killalea 02/Jul/2014                                                
          Added 2 lines to omitt Zimmer Holdings ETS from this monitor until their first PROD file goes out   
		  
Notes:                                                                                           
                                                                  
Example: EXECUTE sp_JobLogic_ETS_Monitor 3300                                                                  
*******************************************************************/                                           
                                                                       
DECLARE @intError    int                                                        
DECLARE @varMessage    varchar(255)                                                                                                      
DECLARE @varSPName    varchar(50)                                                                                       
              
DECLARE @varStoredProc varchar(200)                                       
DECLARE @varLogMsg    varchar(500)                                                                                                                          
                                                                                                                       
DECLARE @vcRegValue VARCHAR(255)                                                                                                                                   
         
DECLARE @result varchar(1000)                                                                                                                    
                                                                                                  
/*                                                                             
                                                                         
 DECLARE @intJobsID   int                                                                                                                                
                                                                                                                         
 SET  @intJobsID    = 3300                                                                                                                        
                                                                                                                           
*/                                                                                                                                
                                                                                                                                                                                                                                            
                                                                                                                                
                               
                                                                                                                                                                   
BEGIN TRY                                  
        
SET @varSPName = 'sp_JobLogic_ETS_Monitor'                                       
SET @varStoredProc = 'sp_JobLogic_ETS_Monitor'           
SET @result = ''        
        
/******************************************************************                                                   
  This is a monitoring job which will alert the team via email if an ETS job is set to cutom parameters                                       
*******************************************************************/                                        
                                                                
--Set Email off as standard        
UPDATE mapJobsEmailTo        
SET Active = 0        
WHERE mapJobsID = @intJobsID         
        
        
        
--Pull in list of jobs that have custom dates set        
SELECT @result = @result +         
    CAST(ETS.mapJobID AS VARCHAR(10)) + ' - ' + MJ.JobName + ' Policy: ' + ETS.PolicyNumber + '<CRLF>'         
    FROM mapJobETSPolicy ETS        
    INNER JOIN mapJobs MJ ON MJ.mapJobsID = ETS.mapJobID        
    WHERE (ETS.reportingperiodstart is not null or ETS.ReportingPeriodEnd is not null) 
        
        
        
--Create emails body        
UPDATE mapJobsEmailBody        
SET Content = '<CRLF><CRLF>Hello All,<CRLF><CRLF>There may be a problem with the following Final Action job(s):<CRLF><CRLF>' +        
    @result +         
    '<CRLF>Please review the "ETS - Policy Config" settings within Mapper.' +        
    '<CRLF><CRLF>ReportPeriodStart and ReportPeriodEnd dates should be set to (null) as standard.' +        
    '<CRLF><CRLF>Thank You, <CRLF><CRLF>UNUM EDI Centre Of Excellence'        
WHERE Active = 1 AND emailBodyID = 38        
        
        
        
--Activate emails        
UPDATE mapJobsEmailTo        
SET Active =        
(SELECT CASE WHEN COUNT(*) > 0 THEN '1' ELSE '0' END        
FROM mapJobETSPolicy       
WHERE (ReportingPeriodStart IS NOT NULL OR ReportingPeriodEnd IS NOT NULL)        
AND Active = 1  
)         
WHERE mapJobsID = @intJobsID               
                                                                  
                                 
END TRY                                                                  
                                                                  
 BEGIN CATCH                                                                  
                                                                  
                                                                  
                                                                 
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)                
                                                                  
   -- Store the Error Message in the var                                                                  
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                                                  
                                                                  
   --This will Raise the Error with the SP Name :: Error Message Set Above                                                                  
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                                                  
                                                                  
   /*************************************************************************                                                                  
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                         
    *************************************************************************/                         
   EXEC sp_dp_LogDataProcessorState @intJobsID, 1, 0, 'Error', @varMessage, 0 ,0                                                                  
                                                                  
                                                                  
   RAISERROR(@varMessage, 16, 1)                                                 
                                                                  
 END CATCH; 