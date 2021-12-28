create procedure stage.sp_Report_Get_Completed_Jobs_Today

 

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
	(mapJobsID int, RunID int, Status int)
 

DELETE	
FROM	#tmpCompletedResults

INSERT INTO #tmpCompletedResults
SELECT	mapJobsID, MAX(RunID), NULL
FROM	mapJobsLog
WHERE	DATEDIFF(d,DataChangeDate,GetDate()) = 0
GROUP BY mapJobsID


INSERT INTO #tmpReportResults
SELECT	3,TCR.mapJobsID, MIN(MJL.Status), NULL, MAX(DataChangeDate) as DBDateTime, NULL
FROM	#tmpCompletedResults TCR 
		INNER JOIN mapJobsLog MJL ON TCR.mapJobsID = MJL.mapJobsID
								AND TCR.RunID = MJL.RunID	
GROUP BY TCR.mapJobsID



SELECT	MJ.mapEmployersID,
		MJ.mapJobsID,
		ME.EmployerName,
		MJ.JobName,
		TCR.Status,
		TCR.DBDateTime
FROM	#tmpReportResults 			TCR
		INNER JOIN mapJobs			MJ	ON TCR.mapJobsID = MJ.mapJobsID
		INNER JOIN mapEmployers		ME	ON MJ.mapEmployersID = ME.mapEmployersID
ORDER BY TCR.Status, TCR.DBDateTime, MJ.mapEmployersID, MJ.mapJobsID
	

DROP TABLE #tmpCompletedResults
DROP TABLE #tmpReportResults



go
dba.stagetodbo
go
