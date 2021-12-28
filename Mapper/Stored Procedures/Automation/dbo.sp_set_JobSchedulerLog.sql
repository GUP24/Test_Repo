   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_set_JobSchedulerLog]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_set_JobSchedulerLog]
GO



CREATE PROCEDURE [dbo].[sp_set_JobSchedulerLog]
								(
									@varMSG	as varchar(1000)
								)

AS


/******************************************************************
Purpose :	This Proc will log messages in the mapJobsSchedulerLog

Inputs  :   
		
Returns :   None

Authors	:	Richard W Collins		Created		04/24/2007

History:	

Notes:		

Sample:

DECLARE		@varMSG	varchar(1000)

EXEC sp_set_JobSchedulerLog 	@intDebugMode OUTPUT


PRINT	(@intDebugMode)


*******************************************************************/




INSERT INTO mapJobsSchedulerLog (LogDate, LogMessage)
SELECT 	getdate(), @varMSG


RETURN

GO

