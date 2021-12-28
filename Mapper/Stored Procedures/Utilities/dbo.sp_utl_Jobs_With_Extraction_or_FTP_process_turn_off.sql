
-- Extraction process was not turn on
select	mj.*
from	mapjobs as mj
	inner join mapprocessorder as mpo
		on mpo.mapjobsid = mj.mapjobsid
where	mj.activejob = 1
and	mj.Direction = 'OUT'
and	mpo.ProcessOrder = 1
and	mpo.ActiveProcess != 1

-- FTP process was not turn on
select	mj.*
from	mapjobs as mj
	inner join mapprocessorder as mpo
		on mpo.mapjobsid = mj.mapjobsid
where	mj.activejob = 1
and	mj.Direction = 'OUT'
and	mpo.mapFunctionsID = 17
and	mpo.ActiveProcess != 1
