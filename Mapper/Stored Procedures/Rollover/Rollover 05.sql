/*
select * from employers where employerkey = '951'
select distinct ProductPlanStartDate from nextyearproducts where employersid = 51
select count(*) from nextyearpersoncoverage where employersid = 51
*/

declare @emp int, @ppsd varchar(50)
set @emp = 51
set @ppsd = '1/1/2006'

begin transaction

update	dc
set		dc.CoverageEndDate = prd.productplanenddate,
		dc.TerminationAssignmentDate = getdate(),
		dc.CarrierTerminationDate = prd.productplanenddate,
		dc.ProdOptCovTerminationDate = prd.productplanenddate,
		reasontext = 'Rollover - Dependent not covered in next plan year',
		auditlogonid = -5
from	dependentcoverage dc
		inner join personcoverage pc on dc.personscoverageid = pc.personscoverageid
		inner join products prd on pc.productsid = prd.productsid
		inner join nextyearproducts nyprd on prd.productsid = nyprd.productsid
		inner join nextyearpersoncoverage nypc on pc.personsid = nypc.personsid and pc.productsid = nypc.productsid
		left join nextyeardependentcoverage nydc on nypc.personscoverageid = nydc.personscoverageid and dc.dependentsid = nydc.dependentsid
where	dc.employersid = @emp
and 	nydc.dependentsid is null
and 	(dc.coverageenddate is null or dc.coverageenddate > getdate())
and 	(pc.coverageenddate is null or pc.coverageenddate > getdate())
and 	pc.coverageenddate is null
and 	nyprd.productplanstartdate = @ppsd

--rollback
--commit

--exec Rollover_Main @emp, @ppsd
--exec RollOver_CleanNextYearTables @emp, @ppsd

/*
Select top 1 MaxID
from
(	Select PersonsCoverageID as MaxID from PersonCoverage UNION
	Select PersonsCoverageID as MaxID from AppPersonCoverage UNION
	Select PersonsCoverageID as MaxID from PendingPersCoverage 
) as MaxIDs Where MaxID > 0
order by
	MaxID desc

select	*
from	campusidvalue
where	fieldid = 2
*/

