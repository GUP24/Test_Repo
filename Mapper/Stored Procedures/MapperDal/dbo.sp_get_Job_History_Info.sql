CREATE PROCEDURE stage.sp_get_Job_History_Info
(
	@intJobID int
)
AS

/******************************************************************
Purpose : This Proc will return historical information about a job

Inputs	:

Returns	:

Authors	: Jeremy Gannaway  06/13/2012

History	:

Notes	:

*******************************************************************/

--Detail Info
SELECT 
	jl.RunID,
	jl.ProcessOrder,
	RTRIM(jl.ProcessDescription) as ProcessDescription,
	RTRIM(jl.ErrorDescription) as ErrorDescription,
	CONVERT(DECIMAL(6,2), jl.TickCount / 60000) as MinElapsed,
	jl.DataChangeDate as StepCompletion
FROM mapJobsLog jl	
WHERE mapJobsID = @intJobID
ORDER BY RunID, ProcessOrder

--Single Run Info
SELECT DISTINCT
	jl.mapJobsQueueID,
	jl.RunID,	
	DATEADD(MS, -1*fstPO.TickCount, fstPO.DataChangeDate) as StartTime,
	mjq.Status,
	mfll.ArchiveFileLoadLogID as ArchiveLogID,
	jl.TestMode,
	jl.NextYearMode,
	jl.OutboundChangesOnly as ChangesOnly,
	jl.AuditMode,
	ssa.DisplayName as Source,
	dsa.DisplayName as Destination,
	CONVERT(DATETIME, mjq.ScheduledDate) + CONVERT(DATETIME, mjq.ScheduledTime) as ScheduleDate,
	mjq.ReSchedule,
	freq.Description as Frequency	
FROM mapJobsLog jl
	INNER JOIN (SELECT RunID, TickCount, DataChangeDate, RANK() OVER (PARTITION BY RunID ORDER BY mapJobsLogID) as R
				FROM mapJobsLog
				WHERE mapJobsID = @intJobID) fstPO
		ON jl.RunID = fstPO.RunID
	LEFT JOIN (SELECT DISTINCT RunID, mapFileLoadLogID
				FROM mapJobsLog
				WHERE mapJobsID = @intJobID
					AND mapFileLoadLogID IS NOT NULL) LogID
		ON jl.RunID = LogID.RunID		
	LEFT JOIN mapFileLoadLog mfll 
		ON jl.mapJobsID = mfll.mapJobsID
		AND LogID.mapFileLoadLogID = mfll.mapFileLoadLogID
	LEFT JOIN mapServerAddresses ssa
		ON jl.SourceServerAddressID = ssa.mapServerAddressesID
	LEFT JOIN mapServerAddresses dsa
		ON jl.SourceServerAddressID = dsa.mapServerAddressesID
	LEFT JOIN mapJobsQueue mjq
		ON jl.mapJobsID = mjq.mapJobsID
		AND jl.mapJobsQueueID = mjq.mapJobsQueueID
	LEFT JOIN mapJobsFrequencyType freq
		ON mjq.mapJobsFrequencyTypeID = freq.mapJobsFrequencyTypeID
WHERE jl.mapJobsID = @intJobID
	AND fstPO.R = 1
ORDER BY StartTime DESC

RETURN

GO

EXEC DBA.StageToDbo

GO
