CREATE procedure [stage].[task_GBOPHBNHOptionalLifeEffectiveDates]
as
/*
Procedure: To Update Caseys Optional Life benefit eff.dates to offset the enrollment date waiting rule requirement QC#92376
Created By:	Subhash Darisipudi
Date:		7/23/2010

*/

Declare @today smalldatetime, @effdate smalldatetime
set @today = getdate()

If day(@today) = 1
	set @today = dateadd(day,-1, @today)

Exec stp_calculatebeginandchangedate 8, @today, @effdate output

/*
select p.personsid, p.hiredate, pc.productsid, pc.coveragebegindate, pc.assignmentdate, pc.datachangedate, pc.*
from personcoverage pc
inner join persons p on pc.personsid = p.personsid
where pc.productsid in (2436,2437, 2438, 2453)
and p.employersid = 119
and datediff(day,p.hiredate, getdate()) <= 60 -- hired within last 60 days (new hire GP)
and datediff(day, pc.assignmentdate, getdate()) <= 1 -- coverage assigned on (nightly default assignment) or the day before (online enrollment) this script run date
and pc.eeEventID = 1 -- new hire enrollment
and datediff(day,pc.coveragebegindate, @effdate) != 0 -- current coverage effective is not the desired effective date


select p.personsid, p.hiredate, pc.productsid, pc.coveragebegindate, pc.assignmentdate, pc.datachangedate, pc.*
from pendingperscoverage pc
inner join persons p on pc.personsid = p.personsid
where pc.productsid in (2436,2437, 2438, 2453)
and p.employersid = 119
and datediff(day,p.hiredate, getdate()) <= 60 -- hired within last 60 days (new hire GP)
and datediff(day, pc.assignmentdate, getdate()) <= 1 -- coverage assigned on (nightly default assignment) or the day before (online enrollment) this script run date
and pc.eeEventID = 1 -- new hire enrollment
and datediff(day,pc.coveragebegindate, @effdate) != 0 -- current coverage effective is not the desired effective date
*/


-- Person Coverage Record
update pc
set pc.coveragebegindate = @effdate,
pc.coveragechangedate = @effdate,
pc.productstartdate = @effdate,
pc.carrierstartdate = @effdate,
pc.coveragecostchangedate = @effdate,
pc.auditlogonid = -77
from personcoverage pc
inner join persons p on pc.personsid = p.personsid
where pc.productsid in (2436,2437, 2438, 2453)
and p.employersid = 119
and datediff(day,p.hiredate, getdate()) <= 60 -- hired within last 60 days (new hire GP)
and datediff(day, pc.assignmentdate, getdate()) <= 1 -- coverage assigned on (nightly default assignment) or the day before (online enrollment) this script run date
and pc.eeEventID = 1 -- new hire enrollment
and datediff(day,pc.coveragebegindate, @effdate) != 0 -- current coverage effective is not the desired effective date

-- Pending Coverage Record
update pc
set pc.coveragebegindate = @effdate,
pc.coveragechangedate = @effdate,
pc.productstartdate = @effdate,
pc.carrierstartdate = @effdate,
pc.coveragecostchangedate = @effdate,
pc.auditlogonid = -77
from pendingperscoverage pc
inner join persons p on pc.personsid = p.personsid
where pc.productsid in (2436,2437, 2438, 2453)
and p.employersid = 119
and datediff(day,p.hiredate, getdate()) <= 60 -- hired within last 60 days (new hire GP)
and datediff(day, pc.assignmentdate, getdate()) <= 1 -- coverage assigned on (nightly default assignment) or the day before (online enrollment) this script run date
and pc.eeEventID = 1 -- new hire enrollment
and datediff(day,pc.coveragebegindate, @effdate) != 0 -- current coverage effective is not the desired effective date

GO