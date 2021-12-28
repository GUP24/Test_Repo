create procedure stage.mapTCSAuditLog_AuditSelect_ByDateRange @CustomerNumber varchar(20), @StartDate datetime, @EndDate datetime as

set nocount on

select mapAuditLogID,
	TCSCustomerNumber,
	TCSCustomerName,
	ExtractDate,
	TotalRecordCount,
	TotalNumberEmployees,
	NumberEmployeesByPassed,
	convert(decimal(12,4),convert(decimal(12,2),NumberEmployeesByPassed) / 
		convert(decimal(12,2),
		case
			when TotalNumberEmployees = 0
				then 1
			else
				TotalNumberEmployees
		end)) as PercentOfEmployeesBypassed,
	PreEditReport
into #Details
from mapTCSAuditLog
where LoadStartTime >= @StartDate
	and LoadStartTime <= @EndDate
	and TCSCustomerNumber = @CustomerNumber

select convert(decimal(12,4),convert(decimal(12,2),sum(NumberEmployeesByPassed)) 
		/ convert(decimal(15,2),sum(TotalNumberEmployees))) as OverallPercentOfEmployeesBypassed,
		count(*) as TestFileCount,
		min(ExtractDate) as FirstExtractDate
into #Overall
from #Details

select mapAuditLogID,
	TCSCustomerNumber,
	TCSCustomerName,
	ExtractDate,
	TotalRecordCount,
	TotalNumberEmployees,
	NumberEmployeesByPassed,
	PercentOfEmployeesBypassed,
	OverallPercentOfEmployeesBypassed,
	TestFileCount,
	FirstExtractDate,
	PreEditReport

from #Details
	inner join #Overall
		on 1=1
order by mapAuditLogID

drop table #Details
drop table #Overall


go
dba.stagetodbo
go