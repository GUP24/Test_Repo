CREATE PROCEDURE stage.sp_util_ErrorReport_GetSettings  
  (  
    @intEmployersID  as int,     
    @intJobsID    as int  
  )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will get settings from mapErrorReport to be 
		  used in creating error report for the employer/job passed in  
  
Inputs  :   EmployersID  
   JobID  
    
Returns :   None  
  
Authors : Eric Vaughn   05/29/2008  
  
History: Eric Vaughn   05/29/2008  Created  
     
Notes:    
  
Sample:  
  
DECLARE @intEmployersID  int  
DECLARE @intJobsID   int  
  
SET  @intEmployersID  = 117  
SET  @intJobsID    = 1198  
  
EXEC  [dbo].[sp_util_Execute_Statements_Get_SQL]   @intEmployersID,   
              @intJobsID  
              
              
*******************************************************************/  


SELECT mer.[mapErrorReportID],mer.[mapEmployersID],mer.[mapJobsID],mer.[ClientName],mer.[InterfaceName],mer.[FileDirectory],
ISNULL(mer.[FilenamePrefix],'') + ISNULL(mer.[Filename],'') + ISNULL(mer.[FilenameSuffix],'') AS FileName,
mer.[EncryptFile], mer.[mapjobsftpid] 
FROM mapErrorReport mer 
WHERE mer.[mapEmployersID] = @intEmployersID 
AND mer.[mapJobsID] = @intJobsID

go
dba.stagetodbo
go
