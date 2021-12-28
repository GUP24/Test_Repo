--EXEC DBA.StageToDBO


CREATE PROCEDURE [dbo].[sp_set_pbJobSchedulerStatus]
								(
									@bitActive		as bit
								)

AS


/******************************************************************
Purpose :	This Proc will set the Job Scheduler Status for use in determining
			whether or not to proceed in running a Plane.Biz Mapper Job.
			
			Send in 0 to pause scheduler, 1 to Activate scheduler

Inputs  :   
		
Returns :   None

Authors	:	Richard W Collins		Created		02/18/2009

History:	

Notes:		

Sample:

DECLARE		@bitActive						bit

EXEC sp_set_JobSchedulerStatus 	@bitActive OUTPUT


PRINT	(@bitActive)


*******************************************************************/



/********************************************
DECLARE		@bitActive			bit
*********************************************/


UPDATE 	mjsc
SET		[ConfigValue] = Cast(@bitActive as varchar)
FROM	mapJobsSchedulerConfig mjsc
WHERE	[ConfigName] = 'PlaneBizActive'



RETURN


go
dba.stagetodbo
go
