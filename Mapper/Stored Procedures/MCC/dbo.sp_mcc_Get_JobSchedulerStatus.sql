   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_mcc_Get_JobSchedulerStatus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_mcc_Get_JobSchedulerStatus]
GO



CREATE PROCEDURE [dbo].[sp_mcc_Get_JobSchedulerStatus]
	(
			@intJobSchedulerStatus 	as	int    		OUTPUT  
       )  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will return the Job Scheduler Status from mapJobsSchedulerConfig
  
  
Inputs  :     
    
Returns :   @intJobSchedulerStatus  
 
  
Authors :  Richard W Collins	12/14/2007
  
History:   
  
Notes:    
  
Sample:  
  
DECLARE @intJobSchedulerStatus  int 

exec  sp_mcc_Get_JobSchedulerStatus @intJobSchedulerStatus  OUTPUT

PRINT @intJobSchedulerStatus
*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
DECLARE @intDeskTop  int      
  
/*  
DECLARE @intJobSchedulerStatus  int
*/
  
SET NOCOUNT ON

/*************************************************  
Return LoginID from mccLogin table in the Mapper Database  
*************************************************/  
SELECT 	@intJobSchedulerStatus = ConfigValue
FROM 	mapJobsSchedulerConfig  
WHERE 	ConfigName = 'Active'

		

SET NOCOUNT OFF





GO

