CREATE PROCEDURE [Stage].[sp_get_pb_JobSchedulerStatus]
								(
									@bitActive		as bit OUTPUT
								)

AS


/******************************************************************
Purpose :	This Proc will return the Job Scheduler Status for use in determining
			whether or not to proceed in running a Plane.Biz Mapper Job

Inputs  :   
		
Returns :   None

Authors	:	Richard W Collins		Created		10/23/2008

History:	

Notes:		

Sample:

DECLARE		@bitActive						bit

EXEC sp_get_pb_JobSchedulerStatus 	@bitActive OUTPUT


PRINT	(@bitActive)


*******************************************************************/

DECLARE @varActive as varchar(255)

/********************************************
DECLARE		@bitActive			bit
*********************************************/


SELECT 	@varActive = [ConfigValue]
FROM	mapJobsSchedulerConfig
WHERE	[ConfigName] = 'PlaneBizActive'

IF(@varActive = '1')
	SET @bitActive = 1
ELSE
	SET @bitActive = 0


	RETURN
GO
EXEC dba.StageToDBO
GO