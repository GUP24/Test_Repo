CREATE PROCEDURE [stage].[stp_dashboard_GetTaskData]
	 @StartDateTime as datetime
	,@EndDateTime as datetime
	,@TaskID as int
	,@ProcessTime as decimal (9,2) output
	,@RecordsPerSecond as decimal(9,2) output
	,@TotalRecords as int output
AS

/********************************************************************************
FOR: Returns Process Time (in seconds), Records Per Second, and Total Records processed
		for the given CampusTaskID in the time range specified.
CAMPUS VERSION: [9.4]
DATE CREATED:	[4/3/2009]
AUTHOR: 	[Leland Von Hollen]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________

********************************************************************************/

SET NOCOUNT ON

select	 @ProcessTime = isnull(round(sum(cast(TaskEnd - TaskBegin as decimal (14,8)) * 86400 ),2),0)
		,@RecordsPerSecond = isnull(round(sum(RecordsProcessed) / sum(cast(TaskEnd - TaskBegin as decimal (14,8)) * 86400 + 0.0001),2),0)
		,@TotalRecords = isnull(sum(RecordsProcessed),0)
	from campustaskloghistory (nolock)
	where TaskEnd  Between @StartDateTime and @EndDateTime
	and taskid = @TaskID
	and TaskEnd is not null

