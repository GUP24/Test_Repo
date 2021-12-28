

-------------------------------------------------------------------------------
-- Purpose
-- Test of the automated  stored procedure handler
-- 02/19/04 $admj
-------------------------------------------------------------------------------
CREATE PROCEDURE DBA_JobStatus

AS

--  This will actually produce a report of current SQL Agent job status
--  02/19/04 $admj


select distinct j.Name as "Job Name", h.run_date as LastStatusDate, k.next_run_date as "Next Run Date", k.next_run_time as "Next Run Time",
case h.run_status 
when 0 then 'Failed' 
when 1 then 'Successful' 
when 3 then 'Cancelled' 
when 4 then 'In Progress' 
end as JobStatus
from msdb.dbo.sysJobHistory h, msdb.dbo.sysJobs j, msdb.dbo.sysjobschedules k
where j.job_id = h.job_id and 
j.job_id = k.job_id and 
h.run_date = 
(select max(hi.run_date) from msdb.dbo.sysJobHistory hi where h.job_id = hi.job_id)
order by LastStatusDate




go
dba.stagetodbo
go
