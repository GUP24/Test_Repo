delete
from carSDCCP01EmployerContribution
where mapJobsid = 912

select * into #tmpcar from carSDCCP01EmployerContribution where mapJobsID = 1078

update t
set mapJobsID = 912
from #tmpcar t

insert into carSDCCP01EmployerContribution
select * from #tmpcar

drop table #tmpcar
go


delete
from carSDCCP01Payroll
where mapJobsid = 912

select * into #tmpcar from carSDCCP01Payroll where mapJobsID = 1078

update t
set mapJobsID = 912
from #tmpcar t

insert into carSDCCP01Payroll
select * from #tmpcar

drop table #tmpcar
go


delete
from carSDCCP01SuppLifeRates
where mapJobsid = 912

select * into #tmpcar from carSDCCP01SuppLifeRates where mapJobsID = 1078

update t
set mapJobsID = 912
from #tmpcar t

insert into carSDCCP01SuppLifeRates
select * from #tmpcar

drop table #tmpcar
go


update mjr
set Value = 'sp_JobLogic_SDCC_P01_Payroll_2009'
from mapJobsRegistry mjr
where mapJobsID = 912
and KeyValue = 'sp_JobLogic'

update mjr
set Value = '9/30/2008'
from mapJobsRegistry mjr
where mapJobsID = 912
and KeyValue = 'OE_SuppLifeDate'


/*
select * into #tmpADOH from ArchiveDataOutSDCCP01PayrollHistory
where mapJobsID = 1078
and mapFileLoadLogID = 73672 -- to be replaced with new archive 

update t
set mapJobsID = 912
from #tmpADOH t

insert into ArchiveDataOutSDCCP01PayrollHistory
select * from #tmpADOH

delete from ArchiveDataOutSDCCP01Payroll
where mapJobsID = 912

insert into ArchiveDataOutSDCCP01Payroll
select * from #tmpADOH

drop table #tmpADOH

*/