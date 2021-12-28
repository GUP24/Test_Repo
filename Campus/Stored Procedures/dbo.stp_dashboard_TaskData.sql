CREATE PROCEDURE stage.stp_dashboard_TaskData
	@StartDateTime as datetime, @EndDateTime as datetime, @TaskID as int, @ValueToReturn as varchar(40)
AS

/********************************************************************************
FOR: Returning simple information to the dashboard monitoring system.
	 This is used by other dashboard procedures to simplify the call for this data.
CAMPUS VERSION: [8.9]
DATE CREATED:	[9/23/2008]
AUTHOR: 	[Leland Von Hollen]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________

********************************************************************************/

SET NOCOUNT ON

if @ValueToReturn = 'ProcessTime'
begin
	select isnull(sum(cast(TaskEnd - TaskBegin as decimal (14,8)) * 86400 ),0) as ProcessTime
	from campustaskloghistory 
	where TaskEnd  Between @StartDateTime and @EndDateTime
	and taskid = @TaskID
	and TaskEnd is not null
end
else if @ValueToReturn = 'RecordsPerSecond'
begin
	select isnull(cast (sum(RecordsProcessed) / sum(cast(TaskEnd - TaskBegin as decimal (14,8)) * 86400 + 0.0001) as decimal (8,2)),0) as RecordsPerSecond
	from campustaskloghistory 
	where TaskEnd  Between @StartDateTime and @EndDateTime
	and taskid = @TaskID
	and TaskEnd is not null
end
else if @ValueToReturn = 'TotalRecords'
begin
	select isnull(sum(RecordsProcessed),0) as TotalRecords
	from campustaskloghistory 
	where TaskEnd  Between @StartDateTime and @EndDateTime
	and taskid = @TaskID
	and TaskEnd is not null
end
else
	select -1
