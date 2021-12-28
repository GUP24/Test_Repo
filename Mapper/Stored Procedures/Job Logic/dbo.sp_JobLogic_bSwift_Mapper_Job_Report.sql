CREATE PROCEDURE stage.sp_JobLogic_bSwift_Mapper_Job_Report      
      (        
       @intClientID    as int,         
       @intJobID      as int,      
       @intSystemID  as int,      
       @intJobRunLogID  as int,      
       @intTestMode    as int,        
       @intAuditMode    as int,        
       @intTrackChanges as int        
      )        
--EXEC DBA.STAGETODBO      
      
AS      
      
/******************************************************************      
Purpose : This Proc will do the data insert for the bSwift Mapper job report    
      
Inputs  :        
        
Returns :   None      
      
Authors : Patrick Killalea   04/04/2013      
      
History :     
      
Notes :        
      
*******************************************************************/      
      
DECLARE @intError    int      
DECLARE @varMessage    varchar(255)      
DECLARE @varSPName    varchar(50)      
      
DECLARE @varStoredProc   varchar(200)      
DECLARE @varLogMsg    varchar(500)      
      
/*      
 DECLARE @intClientID  int      
 DECLARE @intJobID   int      
 DECLARE @intJobRunLogID  int      
 DECLARE @intTestMode  int      
 DECLARE @intAuditMode  int      
 DECLARE @intTrackChanges int      
      
 SET  @intClientID  = 99999      
 SET  @intJobID    = 2841      
 SET  @intJobRunLogID  = -1      
 SET  @intTestMode   = 1      
 SET  @intAuditMode  = 0      
 SET  @intTrackChanges = 0      
*/      
      
      
SET @varStoredProc = 'sp_JobLogic_bSwift_Mapper_Job_Report'      
       
      
/************************************************      
 Data insert for the bSwift Mapper job report      
************************************************/      
SET @varLogMsg = 'Data insert for the bSwift Mapper job report'      
           
INSERT INTO mapMapperReport    
  ([mapJobsID],     
 [mapEmployersID],     
 [Field1],     
 [Field2],     
 [Field3],     
 [Field4],     
 [Field5],     
 [Field6],  
 [Field7]    
)  
(SELECT      
 [MJ].[mapJobsID],     
 [MJ].[mapEmployersID],     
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
INNER JOIN mapInterfaceTypes IT ON MJ.mapInterfaceTypeID = IT.mapInterfaceTypeID AND IT.mapBusinessAreaID = 3
INNER JOIN mapBusinessAreas BA ON BA.mapBusinessAreaID = 3
INNER JOIN mapEmployers ME ON ME.mapEmployersID = MJ.mapEmployersID
LEFT JOIN carbSwiftEDIAnalyst AN ON AN.EmployerID = MJ.mapEmployersID  
WHERE MJ.JobName NOT LIKE '%test%' AND MJ.JobName NOT LIKE '%X01%' AND MJQ.ScheduledDate >= '01/01/2013')     
    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg       
      
      
RETURN      
      
      
      
ERRORHANDLER:      
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)

    
      
 -- Store the Error Message in the var      
 SELECT @varMessage =       
  CASE @intError      
   WHEN 10 THEN 'Error: There was a problem with ' + @varLogMsg + '.'      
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