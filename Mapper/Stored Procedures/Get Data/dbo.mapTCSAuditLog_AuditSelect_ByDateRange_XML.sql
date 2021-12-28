create procedure stage.mapTCSAuditLog_AuditSelect_ByDateRange_XML @XMLParms xml, @StartDate datetime, @EndDate datetime as

set nocount on

select t1.rows.value('CustomerNumber[1]','varchar(255)') CustomerNumber,
	t1.rows.value('CustomerName[1]','varchar(255)') CustomerName
into #XmlResults
from @XmlParms.nodes('/ArrayOfTCSCustomerNumberAndName/TCSCustomerNumberAndName') t1 (rows )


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
	inner join #XmlResults
		on mapTCSAuditLog.TCSCustomerNumber = #XmlResults.CustomerNumber
where LoadStartTime >= @StartDate
	and LoadStartTime <= @EndDate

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
drop table #XmlResults

go
dba.stagetodbo
go