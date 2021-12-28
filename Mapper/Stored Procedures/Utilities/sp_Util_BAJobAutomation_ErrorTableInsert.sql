        
--exec dba.stagetodbo         
        
CREATE PROCEDURE [dbo].[sp_Util_BAJobAutomation_ErrorTableInsert]        
        (         
        @intmapJobsID   as int,          
        @FileName AS VARCHAR(500)  = NULL,      
        @ErrorDescription AS VARCHAR(500)  = NULL      
        )        
        
        
AS        
        
        
/******************************************************************        
Purpose : This Proc will insert new errors into the mapBAJobAutomationErrorLog table    
       
        
Inputs  :   JobID, FileName, ErrorDescription        
          
Returns :   None        
        
Authors : Sean Dwyer   11/17/2012        
        
History:     
    
Notes:          
        
Sample:        
         
         
EXEC sp_Util_BAJobAutomation_ErrorTableInsert     
*******************************************************************/        
        
        
Insert Into mapBAJobAutomationErrorLog(mapJobsID, FileName, ErrorDescription, EmailNotificationSent)        
Values(@intmapJobsID, @FileName, @ErrorDescription, 0) 

go
dba.stagetodbo
go
