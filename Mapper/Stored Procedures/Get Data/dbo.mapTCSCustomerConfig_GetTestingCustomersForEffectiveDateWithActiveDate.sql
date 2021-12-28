create procedure stage.mapTCSCustomerConfig_GetTestingCustomersForEffectiveDateWithActiveDate @TCSEffectiveDate datetime, @TCSEffectiveEndDate datetime = null as

set nocount on

select @TCSEffectiveEndDate = GETDATE()
where @TCSEffectiveEndDate is null

Select CustomerNumber,
	CustomerName,
	TCSEffectiveDate
from dbo.mapTCSCustomerConfig
Where TCSEffectiveDate >= @TCSEffectiveDate
and TCSEffectiveDate <= @TCSEffectiveEndDate
AND TCSActiveDate is NOT NULL
and not exists (select 1
				from dbo.mapTCSCustomerInternalEmailAddressesWithNoTesting
				where mapTCSCustomerConfig.InternalEmailAddress like '%' 
					+ mapTCSCustomerInternalEmailAddressesWithNoTesting.InternalEmailAddress + '%'
				)

go
dba.stagetodbo
go
