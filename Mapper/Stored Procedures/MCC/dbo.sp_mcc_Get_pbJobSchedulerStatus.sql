--EXEC DBA.StageToDBO


CREATE PROCEDURE [STAGE].[sp_mcc_Get_pbJobSchedulerStatus]
	(
			@intJobSchedulerStatus 	as	int    		OUTPUT  
       )  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will return the Job Scheduler Status from mapJobsSchedulerConfig
  
  
Inputs  :     
    
Returns :   @intJobSchedulerStatus  
 
  
Authors :  Richard W Collins	02/18/2008
  
History:   
  
Notes:    
  
Sample:  
  
DECLARE @intJobSchedulerStatus  int 

exec  sp_mcc_Get_pbJobSchedulerStatus @intJobSchedulerStatus  OUTPUT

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
WHERE 	ConfigName = 'PlaneBizActive'

		

SET NOCOUNT OFF





GO

