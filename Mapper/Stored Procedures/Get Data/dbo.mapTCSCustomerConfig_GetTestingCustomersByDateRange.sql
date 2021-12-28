create procedure stage.mapTCSCustomerConfig_GetTestingCustomersByDateRange @StartDate datetime, @EndDate datetime = null as

set nocount on


select distinct TCSCustomerNumber,
	TCSCustomerName,
	TCSEffectiveDate
from mapTCSAuditLog
	inner join dbo.mapTCSCustomerConfig
		on mapTCSAuditLog.TCSCustomerNumber = mapTCSCustomerConfig.CustomerNumber
where LoadStartTime >= @StartDate
	and LoadStartTime <= @EndDate
	and not exists (select 1
				from dbo.mapTCSCustomerInternalEmailAddressesWithNoTesting
				where mapTCSCustomerConfig.InternalEmailAddress like '%' 
					+ mapTCSCustomerInternalEmailAddressesWithNoTesting.InternalEmailAddress + '%'
				)

go
dba.stagetodbo
go
