CREATE PROCEDURE stage.sp_mcc_pbCurrentJobRunning
	(
			@intJobsID as int OUTPUT,
			@varJobStr as varchar(255) OUTPUT
	)  

AS  
  
/******************************************************************  
Purpose : 	This Proc will return the JobID and Desc for the next job 
			OR current job running for PlaneBiz
	
  
  
Inputs	:	
    
Returns :   Employer
			Job
 
  
Authors :	Richard W Collins	02/18/2009
  
History	:	Jeremy Gannaway		01/16/2012
			-Added code to only get jobs that aren't waiting on 
			 events (when there are no jobs running)

Notes	:

Sample	:

DECLARE @intJobsID as int
DECLARE @varJobStr as varchar(255)

EXEC sp_mcc_pbCurrentJobRunning @intJobsID OUTPUT, @varJobStr OUTPUT

PRINT @intJobsID
PRINT @varJobStr

*******************************************************************/  
    
/*  
DECLARE @intJobsID as int
DECLARE @varJobStr as varchar(255)
*/  
  
SET NOCOUNT ON

DECLARE @intJobsCount as int
DECLARE @varTime as varchar(50)

SELECT	@intJobsCount = COUNT(*)
FROM	mapJobsQueue mjq
		INNER JOIN mapJobs mj
			ON mj.mapJobsID = mjq.mapJobsID
WHERE	mjq.Status = 50

IF(@intJobsCount > 0)
BEGIN

	SELECT	@intJobsID = mj.mapJobsID,
			@varJobStr = 'Running'
	FROM	mapJobsQueue mjq
			INNER JOIN mapJobs mj
				ON mj.mapJobsID = mjq.mapJobsID
	WHERE	mjq.Status = 50

END
ELSE
BEGIN

	SET @varTime = RIGHT(Convert(varchar,getdate()),7)

	SELECT	TOP 1
			@intJobsID = mj.mapJobsID,
			@varJobStr = 'Starting in ' + CAST(DATEDIFF(n,@varTime,ScheduledTime) as varchar) + ' min'
	FROM	mapJobsQueue mjq
			INNER JOIN mapJobs mj
				ON mj.mapJobsID = mjq.mapJobsID
	WHERE	mjq.Status = 10	
	AND DATEDIFF(d,Getdate(),ScheduledDate) = 0
	AND DATEDIFF(hh,@varTime,ScheduledTime) <= 1
	AND	DATEDIFF(n,@varTime,ScheduledTime) < 60
	AND ISNULL(mjq.WaitingOnEvent, 0) = 0
	ORDER BY
		DATEDIFF(n,@varTime,ScheduledTime),
		mj.mapEmployersID

END

SET NOCOUNT OFF


go
dba.stagetodbo
go
