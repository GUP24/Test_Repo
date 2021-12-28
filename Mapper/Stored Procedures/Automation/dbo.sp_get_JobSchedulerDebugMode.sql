   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_JobSchedulerDebugMode]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_JobSchedulerDebugMode]
GO



CREATE PROCEDURE [dbo].[sp_get_JobSchedulerDebugMode]
								(
									@intDebugMode	as int OUTPUT
								)

AS


/******************************************************************
Purpose :	This Proc will return the debug mode configured in the mapJobSchedulerConfig

Inputs  :   
		
Returns :   None

Authors	:	Richard W Collins		Created		04/24/2007

History:	

Notes:		

Sample:

DECLARE		@intDebugMode	int

EXEC sp_get_JobSchedulerDebugMode 	@intDebugMode OUTPUT


PRINT	(@intDebugMode)


*******************************************************************/

DECLARE @varDebugMode as varchar(255)



SELECT 	@varDebugMode = [ConfigValue]
FROM	mapJobsSchedulerConfig
WHERE	[ConfigName] = 'DebugMode'

IF(ISNUMERIC(@varDebugMode) = 1)
	SET @intDebugMode = CAST(@varDebugMode as int)
ELSE
	SET @intDebugMode = 0


RETURN

GO

