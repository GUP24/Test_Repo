      
CREATE PROCEDURE [dbo].[sp_JobLogic_bSwift_Mapper_Job_Report_SSRS]      
      
    
      
AS      
      --EXEC DBA.STAGETODBO
/******************************************************************      
Purpose : This Proc will do the data insert for the bSwift Mapper job report    
      
Inputs  :        
        
Returns :   None      
      
Authors : Patrick Killalea   04/04/2013      
      
History :     
      
Notes :        
      
*******************************************************************/      
BEGIN
       
SELECT         
 REPLACE([ME].[EmployerName],'bswift - ',''),     
 REPLACE([MJ].[JobName],'bswift ',''),     
 [AN].[Analyst],     
 [MJQ].[ScheduledDate],     
 [MJQ].[ScheduledDate],     
 CASE WHEN [MJ].[JobName] LIKE '%834%' THEN '834' ELSE 'Non-834' END,  
 CASE WHEN [MJQ].[Status] LIKE '%9%' THEN 'Failure' WHEN [MJQ].[Status] LIKE '%2%' THEN 'Failure'   
   WHEN [MJQ].[Status] LIKE '%10%' THEN 'Scheduled' WHEN [MJQ].[Status] = '0' THEN 'Success'   
 END  
FROM mapJobs MJ     
INNER JOIN mapJobsQueue MJQ ON MJ.mapJobsID = MJQ.mapJobsID AND MJQ.ScheduledDate > ISNULL(CAST('1/1/2013' AS DATETIME),CAST('1/1/9999' AS DATETIME))    
INNER JOIN mapEmployers ME ON ME.EmployerName LIKE '%bswift%' AND ME.mapEmployersID = MJ.mapEmployersID    
LEFT JOIN carbSwiftEDIAnalyst AN ON AN.EmployerID = ME.mapEmployersID    
WHERE MJ.JobName NOT LIKE '%test%' AND MJ.JobName NOT LIKE '%X01%' AND MJQ.ScheduledDate >= '01/01/2013'
      
      
END     

go
dba.stagetodbo
go
