create procedure stage.sp_Util_AutoJobSubmit_Output  
        (  
        @intmapClientID   as int,  
        @intmapJobsID   as int,  
        @AutomateFileName AS VARCHAR(500)  = NULL,
        @newId as int OUTPUT
        )  
    
AS  
    
/******************************************************************  
Purpose : This Proc will auto submit Mapper Jobs based on file availability    
Inputs  : EmployersID JobID      
Returns : Identity value
  
Authors : Anthony Bowman   08/23/2010  
  
History: Jeremy Gannaway   01/16/2012  
   -Specified columns in the insert statement. This is   
    to support the new columns in the mapJobsQueue table.  
     
     Gaye Finn 07/25/2012
     Added new optional parameter (QC#163957)
     
     Yana Roze 11/03/2013
     Added identity return value
     Y.Roze 13/03/2013
     Removed redundant value @intmapStatus, used -11 for Status field instead  
Notes: 
	Y.Roze 11/03/2013 
	RETURN @@IDENTITY used instead of RETURN SCOPE_IDENTITY() as I can't make SCOPE_IDENTITY() work properly.

  
Sample:  
  
 DECLARE @intmapClientID  int  
 DECLARE @mapJobsID  int  
   
 SET  @intmapClientID  = xxx  
 SET  @intJobsID    = xxx  
   
 EXEC sp_Util_AutoJobSubmit @intmapClientID, @intJobsID  
*******************************************************************/  
BEGIN
SET NOCOUNT ON
Insert into mapJobsQueue (mapEmployersID, mapJobsID, ScheduledDate, ScheduledTime, mapJobsFrequencyTypeID, Status, ReSchedule, TablesID, DataChangeDate, AuditLogonID,AutomateFileName)  
Values(@intmapClientID, @intmapJobsID, Convert(varchar,getdate(),101), CONVERT(VARCHAR(8),GETDATE(),108), 10, -11, 'False', 0, Convert(varchar,getdate(),101), 'MapperAutomation',@AutomateFileName)
-- This one is wrong and used as workaround as SCOPE_IDENTITY() is not working for me as expected.
SELECT @newId = @@IDENTITY
RETURN @@IDENTITY 
END


go
dba.stagetodbo
go
