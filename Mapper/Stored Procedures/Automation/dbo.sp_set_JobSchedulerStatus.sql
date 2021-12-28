   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_set_JobSchedulerStatus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_set_JobSchedulerStatus]
GO



CREATE PROCEDURE [dbo].[sp_set_JobSchedulerStatus]
								(
									@bitActive		as bit
								)

AS


/******************************************************************
Purpose :	This Proc will set the Job Scheduler Status for use in determining
			whether or not to proceed in running a Mapper Job.
			
			Send in 0 to pause scheduler, 1 to Activate scheduler

Inputs  :   
		
Returns :   None

Authors	:	Richard W Collins		Created		03/05/2007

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
WHERE	[ConfigName] = 'Active'



RETURN

GO

