   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_JobSchedulerSleepTime]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_JobSchedulerSleepTime]
GO



CREATE PROCEDURE [dbo].[sp_get_JobSchedulerSleepTime]
								(
									@intSleepTimeSec	as int OUTPUT
								)

AS


/******************************************************************
Purpose :	This Proc will return the # of seconds to pause between the
			Job scheduler checks on starting a new job

Inputs  :   
		
Returns :   None

Authors	:	Richard W Collins		Created		03/02/2007

History:	

Notes:		

Sample:

DECLARE		@intSleepTimeSec	int

EXEC sp_get_JobSchedulerSleepTime 	@intSleepTimeSec OUTPUT


PRINT	(@intSleepTimeSec)


*******************************************************************/

DECLARE @varSleepTime as varchar(255)

/********************************************
DECLARE		@bitActive			bit
*********************************************/


SELECT 	@varSleepTime = [ConfigValue]
FROM	mapJobsSchedulerConfig
WHERE	[ConfigName] = 'TimeBetweenJobs'

IF(ISNUMERIC(@varSleepTime) = 1)
	SET @intSleepTimeSec = CAST(@varSleepTime as int)
ELSE
	SET @intSleepTimeSec = 5


	RETURN

GO

