   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Report_Get_OverDue_Jobs]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Report_Get_OverDue_Jobs]
GO



CREATE PROCEDURE dbo.sp_Report_Get_OverDue_Jobs


AS


/******************************************************************
Purpose :   	This Proc will 

Inputs  :   	
		
Returns :   	None

Authors	:	Christopher Richards		4/21/2002

History:	

Notes:		
				
*******************************************************************/


SET NOCOUNT ON 

--Create a Temp Table for the info to be populated in

CREATE TABLE #tmpReportResults
 (RecordID int, mapJobsID int, Status int, RunID int, DBDateTime datetime, mapJobsLogID int)
 

CREATE TABLE #tmpCompletedResults
	(mapJobsID int, RunID int, Status int, DataChangedate datetime)
 
CREATE TABLE #tmpJobLogStatus
	(mapJobsID int, Status int, DataChangeDate datetime)
	
	
--Failed Jobs
INSERT INTO #tmpCompletedResults
SELECT	MJL.mapJobsID, MAX(MJL.RunID), NULL, NULL
FROM	mapJobsLog MJL
		INNER JOIN mapJobs MJ ON MJL.mapJobsID = MJ.mapJobsID
WHERE	MJ.ActiveJob = 1
GROUP BY MJL.mapJobsID


INSERT INTO #tmpJobLogStatus
SELECT	MJL.mapJobsID, MIN(MJL.Status), Max(MJL.DataChangeDate)
FROM	#tmpCompletedResults TCR
		INNER JOIN mapJobsLog MJL ON TCR.mapJobsID = MJL.mapJobsID
								AND TCR.RunID = MJL.RunID
GROUP BY MJL.mapJobsID,MJL.RunID


UPDATE	TCR
SET		Status = TJLS.Status,
		DataChangeDate = TJLS.DataChangeDate
FROM	#tmpCompletedResults TCR
		INNER JOIN #tmpJobLogStatus TJLS ON TCR.mapJobsID = TJLS.mapJobsID


 
--Over Due
INSERT INTO #tmpReportResults
SELECT	1,
		MJ.mapJobsID, 
		MJQ.Status, 
		NULL, 
		MAX(CAST((MJQ.ScheduledDate + ' ' + MJQ.ScheduledTime) as DateTime)) as DBDateTime, 
		NULL
FROM	mapJobs MJ
		INNER JOIN mapJobsQueue MJQ ON  MJ.mapEmployersID = MJQ.mapEmployersID
									AND	MJ.mapJobsID = MJQ.mapJobsID
WHERE	MJ.ActiveJob = 1
AND		CAST((MJQ.ScheduledDate + ' ' + MJQ.ScheduledTime) as DateTime) < GetDate()
AND		(MJQ.Status = 1 OR MJQ.Status = 99)
GROUP BY
		MJ.mapJobsID, 
		MJQ.Status
		
--Delete People who have been a success later
DELETE	TRR
FROM	#tmpReportResults TRR
		INNER JOIN #tmpCompletedResults TCR ON TRR.mapJobsID = TCR.mapJobsID
WHERE	TRR.DBDateTime <= TCR.DataChangeDate
AND		TCR.Status = 1



DELETE	TRR
FROM	#tmpReportResults TRR
		INNER JOIN mapJobsQueue MJQ ON TRR.mapJobsID = MJQ.mapJobsID
WHERE	TRR.Status = 99
AND		CAST((MJQ.ScheduledDate + ' ' + MJQ.ScheduledTime) as DateTime) > TRR.DBDateTime
AND		MJQ.Status = 0


SELECT	MJ.mapEmployersID,
		MJ.mapJobsID,
		ME.EmployerName,
		MJ.JobName,
		TCR.Status,
		TCR.DBDateTime
FROM	#tmpReportResults 			TCR
		INNER JOIN mapJobs			MJ	ON TCR.mapJobsID = MJ.mapJobsID
		INNER JOIN mapEmployers		ME	ON MJ.mapEmployersID = ME.mapEmployersID
ORDER BY TCR.DBDateTime, MJ.mapEmployersID, MJ.mapJobsID
	

DROP TABLE #tmpReportResults
DROP TABLE #tmpCompletedResults
DROP TABLE #tmpJobLogStatus


GO

