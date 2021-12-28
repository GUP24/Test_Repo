CREATE procedure [STAGE].[sp_get_pb_mapJobsQueue]		

AS

/******************************************************************
Purpose :	This Proc will return the topmost Plane.Biz job for processing 
Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		Created		10/23/2008

History:	Jeremy Gannaway			Modified	01/12/2012
			 -Modified to not return jobs where WaitingOnEvent is true.
			 
			Jeremy Gannaway			Modified	07/20/2013
			 -Modified to not return jobs where Hold is true

Notes:		

Sample:

exec 	sp_get_pb_CurrentJobsProcessing	
*******************************************************************/


SELECT		TOP 1 
			mjq.*, mj.jobname, mj.Direction
FROM		mapJobsQueue AS mjq
			INNER JOIN mapJobs AS mj ON mj.mapJobsID = mjq.mapJobsID
WHERE		mjq.[Status] 	= 10
AND			mj.[ActiveJob] 	= 1
AND			ISNULL(mjq.[WaitingOnEvent], 0) = 0	
AND			mjq.[Hold] = 0
ORDER BY
			CAST(mjq.[ScheduledDate] AS datetime),
			CAST(mjq.[ScheduledTime] AS datetime),
			mjq.[mapEmployersID]
					


GO

Exec DBA.StageToDBO

GO