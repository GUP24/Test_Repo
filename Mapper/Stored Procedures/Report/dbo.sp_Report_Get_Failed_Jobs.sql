   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Report_Get_Failed_Jobs]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Report_Get_Failed_Jobs]
GO



CREATE PROCEDURE dbo.sp_Report_Get_Failed_Jobs

WITH ENCRYPTION

AS


/******************************************************************
Purpose :   	This Proc will 

Inputs  :   	EmployersID
		JobID
		
Returns :   	None

Authors	:	Christopher Richards		$Date

History:	

Notes:		
				
*******************************************************************/

SET NOCOUNT ON 

--Create a Temp Table for the info to be populated in

CREATE TABLE #tmpReportResults
 (RecordID int, mapJobsID int, Status int, RunID int, DBDateTime datetime, mapJobsLogID int)
 
CREATE TABLE #tmpCompletedResults
	(mapJobsID int, RunID int, Status int)

CREATE TABLE #tmpJobLogStatus
	(mapJobsID int, Status int)
	
	
--Failed Jobs
INSERT INTO #tmpCompletedResults
SELECT	MJL.mapJobsID, MAX(MJL.RunID), NULL
FROM	mapJobsLog MJL
		INNER JOIN mapJobs MJ ON MJL.mapJobsID = MJ.mapJobsID
WHERE	MJ.ActiveJob = 1
GROUP BY MJL.mapJobsID


INSERT INTO #tmpJobLogStatus
SELECT	MJL.mapJobsID, MIN(MJL.Status)
FROM	#tmpCompletedResults TCR
		INNER JOIN mapJobsLog MJL ON TCR.mapJobsID = MJL.mapJobsID
								AND TCR.RunID = MJL.RunID
GROUP BY MJL.mapJobsID,MJL.RunID


UPDATE	TCR
SET		Status = TJLS.Status
FROM	#tmpCompletedResults TCR
		INNER JOIN #tmpJobLogStatus TJLS ON TCR.mapJobsID = TJLS.mapJobsID



DELETE	
FROM	#tmpCompletedResults
WHERE	Status = 1


INSERT INTO #tmpReportResults
SELECT	0,TCR.mapJobsID, MJL.Status, TCR.RunID, DataChangeDate as DBDateTime, mapJobsLogID
FROM	#tmpCompletedResults TCR 
		INNER JOIN mapJobsLog MJL ON TCR.mapJobsID = MJL.mapJobsID
								AND TCR.RunID = MJL.RunID	



SELECT	MJ.mapEmployersID,
		TCR.mapJobsID,
		ME.EmployerName,
		MJ.JobName,
		TCR.mapJobsLogID,
		MPO.ProcessOrder,
		MJL.mapFunctionsID,
		MF.FunctionName,
		MB.RuleName, 
		MJL.ProcessDescription,
		MJL.ErrorCode,
		MJL.ErrorDescription,
		MJL.Status,
		MJL.TickCount,
		MJL.DataChangeDate
FROM	#tmpReportResults 			TCR
		INNER JOIN mapJobsLog		MJL ON TCR.mapJobsLogID = MJL.mapJobsLogID
		INNER JOIN mapJobs			MJ	ON TCR.mapJobsID = MJ.mapJobsID
		INNER JOIN mapEmployers		ME	ON MJ.mapEmployersID = ME.mapEmployersID
		INNER JOIN mapFunctions		MF	ON MF.mapFunctionsID = MJL.mapFunctionsID
		INNER JOIN mapProcessOrder	MPO	ON MPO.mapJobsID = MJL.mapJobsID
										AND MPO.mapFunctionsID = MJL.mapFunctionsID
										--AND MPO.ProcessOrder = MJL.ProcessOrder
		LEFT JOIN mapBusinessRules	MB	ON MB.mapBusinessRulesID = MPO.Value
ORDER BY MJ.mapEmployersID, MJ.mapJobsID, MJL.mapJobsLogID
	
		

DROP TABLE #tmpJobLogStatus
DROP TABLE #tmpCompletedResults
DROP TABLE #tmpReportResults


GO

