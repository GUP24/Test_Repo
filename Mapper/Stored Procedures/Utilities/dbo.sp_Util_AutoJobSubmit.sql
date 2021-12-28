      
      
      
CREATE PROCEDURE [stage].[sp_Util_AutoJobSubmit]      
        (      
        @intmapClientID   as int,      
        @intmapJobsID   as int,      
        @intmapStatus   as int ,     
        @AutomateFileName AS VARCHAR(500)  = NULL    
        )      
      
      
AS      
      
      
/******************************************************************      
Purpose : This Proc will auto submit Mapper Jobs based on file availability      
      
Inputs  :   EmployersID      
   JobID      
        
Returns :   None      
      
Authors : Anthony Bowman   08/23/2010      
      
History: Jeremy Gannaway   01/16/2012      
   -Specified columns in the insert statement. This is       
    to support the new columns in the mapJobsQueue table.      
         
     Gaye Finn 07/25/2012    
     Added new optional parameter (QC#163957)    
Notes:        
      
Sample:      
      
 DECLARE @intmapClientID  int      
 DECLARE @mapJobsID  int      
 DECLARE @intmapStatus  int      
       
 SET  @intmapClientID  = xxx      
 SET  @intJobsID    = xxx      
 SET @intmapStatus  = xxx      
       
 EXEC sp_Util_AutoJobSubmit @intmapClientID, @intJobsID, @intmapStatus      
*******************************************************************/      
      
      
Insert Into mapJobsQueue (mapEmployersID, mapJobsID, ScheduledDate, ScheduledTime, mapJobsFrequencyTypeID, Status, ReSchedule, TablesID, DataChangeDate, AuditLogonID,AutomateFileName)      
Values(@intmapClientID, @intmapJobsID, Convert(varchar,getdate(),101), CONVERT(VARCHAR(8),GETDATE(),108), 10, @intmapStatus, 'False', 0, Convert(varchar,getdate(),101), 'MapperAutomation',@AutomateFileName) 