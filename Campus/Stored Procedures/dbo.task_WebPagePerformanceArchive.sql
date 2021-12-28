CREATE PROCEDURE dbo.task_WebPagePerformanceArchive
	@RetVal int = 0 Output
AS

/********************************************************************************
FOR:		Moves records from WebPagePerformance to WebPagePerformanceArchive.
		Builds summary data in WebPagePerformanceSummary.
CAMPUS VERSION: [8.4]
DATE CREATED:	[3/24/2008]
AUTHOR: 	[Leland Von Hollen]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________

********************************************************************************/

SET NOCOUNT ON

declare @ProcessDate as DateTime
declare @RecordCount as Int

--Get the date prior to the NextRunTime
select @ProcessDate = cast(NextRunTime as int)- 1 from CampusTask where TaskID = 41

--Move everything over
insert into WebPagePerformanceArchive 
select * from WebPagePerformance 
where DataInsertDate >= @ProcessDate 
	and DataInsertDate < (@ProcessDate + 1) 
	and RecordID not in (	select RecordID 
				from WebPagePerformanceArchive 
				where DataInsertDate >= @ProcessDate and DataInsertDate < (@ProcessDate + 1))

--Delete what we just moved
delete from WebPagePerformance where DataInsertDate >= @ProcessDate and DataInsertDate < (@ProcessDate + 1)

--This clears out data to avoid PK violations if the task failed mid way through and needs to be re-run.
delete from WebPagePerformanceSummary where SummaryDate = @ProcessDate

select @RecordCount = count(*)
from WebPagePerformanceArchive wppa
where wppa.DataInsertDate >= @ProcessDate and wppa.DataInsertDate < (@ProcessDate + 1) 

if (@RecordCount > 0)
begin
	--Build GroupByWebPage
	insert into  WebPagePerformanceSummary
	select 0, wppa.eeWebPageID, '', @ProcessDate, count(*), avg(wppa.LoadTime) 
	from WebPagePerformanceArchive wppa
	where wppa.DataInsertDate >= @ProcessDate and wppa.DataInsertDate < (@ProcessDate + 1) 
	group by wppa.eeWebPageID


	--Build GroupByEmployer
	insert into  WebPagePerformanceSummary
	select 1, p.EmployersID, '', @ProcessDate, count(*), avg(wppa.LoadTime) 
	from WebPagePerformanceArchive wppa
	inner join persons p on wppa.logonid = p.logonid
	where wppa.DataInsertDate >= @ProcessDate and wppa.DataInsertDate < (@ProcessDate + 1) 
	group by p.Employersid

	--Build GroupByGroupEmployer
	insert into  WebPagePerformanceSummary
	select 2, a.GroupEmployerID, '', @ProcessDate, count(*), avg(wppa.LoadTime) 
	from WebPagePerformanceArchive wppa
	inner join administration a on wppa.logonid = a.logonid
	where wppa.DataInsertDate >= @ProcessDate and wppa.DataInsertDate < (@ProcessDate + 1) 
	group by a.GroupEmployerID

	--Build GroupByDate
	insert into  WebPagePerformanceSummary
	select 3, -100, '', @ProcessDate, count(*), avg(wppa.LoadTime) 
	from WebPagePerformanceArchive wppa
	where wppa.DataInsertDate >= @ProcessDate and wppa.DataInsertDate < (@ProcessDate + 1) 

	--Build GroupByServer
	insert into  WebPagePerformanceSummary
	select 4, -100, wppa.WebServer, @ProcessDate, count(*), avg(wppa.LoadTime) 
	from WebPagePerformanceArchive wppa
	where wppa.DataInsertDate >= @ProcessDate and wppa.DataInsertDate < (@ProcessDate + 1) 
	group by wppa.WebServer
end