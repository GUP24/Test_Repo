
CREATE procedure Stage.task_CaseysVTLEffectiveDates
as
/*
Procedure: To Update Caseys LTC benefit eff.dates to offset the waiting period requirement QC#10275
Created By:	Subhash Darisipudi
Date:		11/10/2009

Modification:	Changed the process for Grace Period Enhancement #10187
Modified By:	Subhash Darisipudi
Date:			2/15/2010
*/

update pc
set pc.coveragebegindate = dateadd(month, 1, coveragebegindate),
pc.coveragechangedate = dateadd(month, 1, coveragebegindate),
pc.coveragecostchangedate = dateadd(month, 1, coveragebegindate),
pc.productstartdate = dateadd(month, 1, coveragebegindate),
pc.carrierstartdate = dateadd(month, 1, coveragebegindate),
pc.auditlogonid = -76
from personcoverage pc
	inner join persons p on p.personsid = pc.personsid and p.employersid = 133
	inner join employersevents eevt on p.employersid = eevt.employersid and eevt.eeEventsID = 1
where pc.productsid in (2547, 2550, 2551)
	and ((datediff(day, p.hiredate, getdate()) > 90 and datediff(day, p.hiredate, getdate()) < 150 and datediff(day, pc.AssignmentDate, getdate()) = 1 and eeEventID in (1,34) and eeElectionTypeID = 1) -- hire date is between 90 - 150 days and enrollment assigned on the day prior day (evaluate to see if the election is within the additional GP)
			--or (datediff(day, p.hiredate, getdate()) <= 151 and datediff(day, pc.datachangedate, getdate()) = 0 and eeEventID = 1 and eeElectionTypeID = 12) -- NH defaults assigned at the end of grace period will receive the desired effective date. can ignore this record
			 -- or (datediff(day, pc.datachangedate, getdate()) = 1 and eeEventID = 34 and eeElectionTypeID = 1) -- NH by Admin changes after enrollment period.  NOT Accounted
		)
	and pc.auditlogonid != -76 -- do not update the record if this is already updated by this process earlier
	and datediff(day, pc.CoverageChangeDate, pc.AssignmentDate) between 1 and eevt.GracePeriod -- select coverages those are assigned in the last 30 days (GP) after the eligiblity period

Go