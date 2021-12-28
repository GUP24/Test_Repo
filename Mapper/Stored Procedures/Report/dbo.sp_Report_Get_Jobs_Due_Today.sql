   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Report_Get_Jobs_Due_Today]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Report_Get_Jobs_Due_Today]
GO



CREATE PROCEDURE dbo.sp_Report_Get_Jobs_Due_Today (@dteRefDate as datetime = NULL)

WITH ENCRYPTION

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

--Set the Default
IF	@dteRefDate IS NULL
	SET	@dteRefDate = GetDate()

--Create a Temp Table for the info to be populated in

CREATE TABLE #tmpReportResults
 (RecordID int, mapJobsID int, Status int, RunID int, DBDateTime datetime, mapJobsLogID int)
 
--Due Today
INSERT INTO #tmpReportResults
SELECT	DISTINCT 2,
		MJ.mapJobsID, 
		MJQ.Status, 
		NULL, 
		CAST((MJQ.ScheduledDate + ' ' + MJQ.ScheduledTime) as DateTime) as DBDateTime, 
		NULL
FROM	mapJobs MJ
		INNER JOIN mapJobsQueue MJQ ON  MJ.mapEmployersID = MJQ.mapEmployersID
									AND	MJ.mapJobsID = MJQ.mapJobsID
WHERE	MJ.ActiveJob = 1
AND		DATEDIFF(d,MJQ.ScheduledDate,@dteRefDate) = 0
AND		(MJQ.Status = 1 OR MJQ.Status = 99 OR MJQ.Status = 0)


DELETE	TRR
FROM	#tmpReportResults TRR
		INNER JOIN #tmpReportResults TRR2 ON TRR.mapJobsID = TRR2.mapJobsID
WHERE	TRR.Status in (1,99)
AND		TRR2.Status = 0


SELECT	MJ.mapEmployersID,
		MJ.mapJobsID,
		ME.EmployerName,
		MJ.JobName,
		TCR.Status,
		TCR.DBDateTime
FROM	#tmpReportResults 			TCR
		INNER JOIN mapJobs			MJ	ON TCR.mapJobsID = MJ.mapJobsID
		INNER JOIN mapEmployers		ME	ON MJ.mapEmployersID = ME.mapEmployersID
ORDER BY TCR.Status DESC, TCR.DBDateTime, MJ.mapEmployersID, MJ.mapJobsID
	

DROP TABLE #tmpReportResults


GO

