DECLARE @dtDate	datetime 

SET @dtDate = '5/6/2007'

SET NOCOUNT ON 


IF @dtDate IS NULL OR ISDATE(@dtDate) = 0
	SET @dtDate = GETDATE()
	

--	Create a Temp Table for the info to be populated in
CREATE TABLE #tmpReportResults
	(
		mapJobsID 	int, 
		Status 		int, 
		RunID 		int, 
		DBDateTime 	varchar(50)
	)
 
 
CREATE TABLE #tmpCompletedResults
	(
		mapJobsID 		int, 
		RunID 			int, 
		CountProcesses 	int, 
		Minutes 		decimal(18,2), 
		Status 			int
	)
 

INSERT INTO #tmpCompletedResults

SELECT	mapJobsID, 
		RunID, 
		COUNT(RunID) as CountProcesses, 
		CAST(((SUM(TickCount) / 1000) / 60) AS decimal(18,2)) as Minutes, 
		NULL
FROM	mapJobsLog
WHERE	DATEDIFF(d, DataChangeDate, @dtDate) = 0
GROUP BY 
		mapJobsID, 
		RunID


INSERT INTO #tmpReportResults
SELECT	TCR.mapJobsID, 
		MIN(MJL.Status), 
		TCR.RunID, 
		CONVERT(varchar,MAX(DataChangeDate),0) as DBDateTime
FROM	#tmpCompletedResults TCR 
		INNER JOIN mapJobsLog MJL 	ON 	TCR.mapJobsID 	= 	MJL.mapJobsID
									AND TCR.RunID 		= 	MJL.RunID	
GROUP BY 
		TCR.mapJobsID,
		TCR.RunID

/*
SELECT	TCR.DBDateTime,
		MJ.mapEmployersID,
		MJ.mapJobsID,
		ME.EmployerName,
		MJ.JobName,
		TCR.Status,
		CountProcesses, 
		Minutes 
FROM	#tmpReportResults 			TCR
		INNER JOIN #tmpCompletedResults CR 	ON 	TCR.mapJobsID = CR.mapJobsID
											AND TCR.RunID = CR.RunID
		INNER JOIN mapJobs			MJ		ON TCR.mapJobsID = MJ.mapJobsID
		INNER JOIN mapEmployers		ME		ON MJ.mapEmployersID = ME.mapEmployersID
ORDER BY 
		CAST(TCR.DBDateTime as datetime), 
		MJ.mapEmployersID, 
		MJ.mapJobsID, 
		TCR.RunID
*/
SELECT SUM(Minutes), mj.Direction
FROM	#tmpReportResults 			TCR
		INNER JOIN #tmpCompletedResults CR 	ON 	TCR.mapJobsID = CR.mapJobsID
											AND TCR.RunID = CR.RunID
		INNER JOIN mapJobs			MJ		ON TCR.mapJobsID = MJ.mapJobsID
		INNER JOIN mapEmployers		ME		ON MJ.mapEmployersID = ME.mapEmployersID
GROUP BY mj.Direction


DROP TABLE #tmpCompletedResults
DROP TABLE #tmpReportResults

GO
