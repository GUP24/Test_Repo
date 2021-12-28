CREATE PROCEDURE stage.sp_br_JSL_KPI_Extract 
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)
	
AS

/******************************************************************
Purpose :   This rule will evaluate the date and return the JSL 
			jobs to DE09 for reporting

Inputs  :   intEmployersID 
			intJobsID
		
Returns :   Data

Authors :	Gopala				Created		10/27/2008		Created TD #3138

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 105
SET	@intJobsID 			= 1258

EXEC	sp_br_JSL_KPI_Extract 	
			@intEmployersID, 
			@intJobsID
			@varRunDate
*******************************************************************/

SET NOCOUNT ON

/*
DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int
DECLARE	@intLogLoadID	int

SET @intEmployersID		= 105
SET	@intJobsID 			= 1258
SET	@intLogLoadID		= -1
*/


DECLARE	@vcMsg			varchar(255)
DECLARE	@intError		int

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@vcSQL			varchar(8000)
DECLARE	@varJobKeyValue	varchar(255)

DECLARE	@varBeginDate	datetime
DECLARE @intNumberofDays int

/*******************************************************************
	Clear the table
*******************************************************************/

DELETE FROM DataOutJSLDE09KPI WHERE mapJobsID = @intJobsID 

/*******************************************************************
	Get Registry key to determine the Begin date
*******************************************************************/

EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'KPIBeginDate', @varJobKeyValue OUTPUT
--set @varJobKeyValue = '10/01/2008'
IF ISNULL(@varJobKeyValue,'') != '' 
 		SET @varBeginDate = cast(@varJobKeyValue as datetime) 
ELSE
 		SET @varBeginDate = cast(GETDATE() as datetime) --current date by default
										
/*******************************************************************
	Get Registry key to determine the number of days to process
*******************************************************************/

EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'KPINumberofDays', @varJobKeyValue OUTPUT

IF ISNULL(@varJobKeyValue,'') != '' 
			SET @intNumberofDays = CAST(@varJobKeyValue as int)
ELSE
			SET @intNumberofDays = 15 -- 15 days by default 
									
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
WHERE	DATEDIFF(d, DataChangeDate, @varBeginDate) <= @intNumberofDays
AND		DataChangeDate > @varBeginDate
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


INSERT INTO DataOutJSLDE09KPI 
(	[mapEmployersID],
	[mapJobsID]	,
	[mapFileLoadLogID],
	[JobName], 
	[StartDateTime], 
	[EndDateTime], 
	[TotalRunTime] 
)
SELECT	
		@intEmployersID,
		@intJobsID,
		-1,
		--TCR.DBDateTime,
		--MJ.mapEmployersID,
		MJ.JobName,
		--ME.EmployerName,
		--MJ.JobName,
		--TCR.Status,
		--CountProcesses, 
		dateadd(mi,-Minutes,cast(TCR.DBDateTime as datetime)) as 'Start Date/Time',
		cast(TCR.DBDateTime as datetime) as 'End Date/Time',
		Minutes
FROM	#tmpReportResults 			TCR
		INNER JOIN #tmpCompletedResults CR 	ON 	TCR.mapJobsID = CR.mapJobsID
											AND TCR.RunID = CR.RunID
		INNER JOIN mapJobs			MJ		ON TCR.mapJobsID = MJ.mapJobsID
		INNER JOIN mapEmployers		ME		ON MJ.mapEmployersID = ME.mapEmployersID
WHERE MJ.mapJobsID IN (1087, 1089, 1170, 1171)
ORDER BY 
		MJ.mapEmployersID, 
		MJ.mapJobsID, 
		CAST(TCR.DBDateTime as datetime), 
		TCR.RunID

DROP TABLE #tmpCompletedResults
DROP TABLE #tmpReportResults

go
dba.stagetodbo
go
