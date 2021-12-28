/*
select * from employers where employerkey = '15'
select distinct ProductPlanStartDate from nextyearproducts where employersid = 15
select count(*) from nextyearpersoncoverage where employersid = 15
*/

declare @emp int, @ppsd varchar(50)
set @emp = 15
set @ppsd = '1/1/2007'
/*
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
*/

exec Rollover_Main @emp, @ppsd
--exec RollOver_CleanNextYearTables @emp, @ppsd



/*
begin transaction

update dc
set	productsid = pc.productsid,
	optionsid = pc.optionsid,
	prodoptcovterminationdate = pc.prodoptcovterminationdate,
	eeCoveragelevelsid = pc.eeCoveragelevelsid,
	Auditlogonid = -12,
	ReasonText = 'Rollover - Set OptionsID for DC = OptionsID PC'
from personcoverage pc
		inner join dependentcoverage dc
		on pc.personscoverageid = dc.personscoverageid
where
	(
		isnull(pc.productsid,0) != isnull(dc.productsid,0)
			or
		isnull(pc.optionsid,0) != isnull(dc.optionsid,0)
			or
		isnull(pc.prodoptcovterminationdate,'') != isnull(dc.prodoptcovterminationdate,'')
			or
		isnull(pc.eeCoveragelevelsid,0) != isnull(dc.eeCoveragelevelsID,0)
	)
and pc.EmployersID = @emp

commit
rollback
	

*/

select *
from options o
	inner join nextyearoptions n
		on o.optionsid = n.optionsid
where isnull(o.HIPAAPlanName,'') != isnull(n.HIPAAPlanName,'')
and o.HIPAAPlanname is null
and n.datachangedate >= '1/1/2006'

/*

update o
set	HIPAAPlanName = n.HIPAAPlanName,
	auditlogonid = -12
from options o
	inner join nextyearoptions n
		on o.optionsid = n.optionsid
where isnull(o.HIPAAPlanName,'') != isnull(n.HIPAAPlanName,'')
and o.HIPAAPlanname is null
and n.datachangedate >= '1/1/2006'

*/

select p.AuditLogonID,*
from products p
	inner join nextyearproducts n
		on p.productsid = n.productsid
where isnull(p.FrozenCostFlag,0) != isnull(n.FrozenCostFlag,0)
and p.AuditLogonID != -5


select *
from products p
	inner join nextyearproducts n
		on p.productsid = n.productsid
where 
	(
		isnull(p.FrozenCostFlag,0) != isnull(n.FrozenCostFlag,0)
			or
		isnull(p.PremiumProcessingOrder,0) != isnull(n.PremiumProcessingOrder,0)
			or
		isnull(p.ETSProductname,0) != isnull(n.ETSProductname,0)
			or
		isnull(p.FastAppProductType,0) != isnull(n.FastAppProductType,0)
			or
		isnull(p.FastAppUsedFlag,0) != isnull(n.FastAppUsedFlag,0)
			or
		isnull(p.AmountEntryType,0) != isnull(n.AmountEntryType,0)
	)
/*
update	p
set	FrozenCostFlag = n.FrozenCostFlag,
	PremiumProcessingOrder = n.PremiumProcessingOrder,
	ETSProductname = n.ETSProductname,
	FastAppProductType = n.FastAppProductType,
	FastAppUsedFlag = n.FastAppUsedFlag,
	AmountEntryType	= n.AmountEntryType,
	auditlogonid = -12
from products p
	inner join nextyearproducts n
		on p.productsid = n.productsid
where 
	(
		isnull(p.FrozenCostFlag,0) != isnull(n.FrozenCostFlag,0)
			or
		isnull(p.PremiumProcessingOrder,0) != isnull(n.PremiumProcessingOrder,0)
			or
		isnull(p.ETSProductname,0) != isnull(n.ETSProductname,0)
			or
		isnull(p.FastAppProductType,0) != isnull(n.FastAppProductType,0)
			or
		isnull(p.FastAppUsedFlag,0) != isnull(n.FastAppUsedFlag,0)
			or
		isnull(p.AmountEntryType,0) != isnull(n.AmountEntryType,0)
	)
	
*/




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


/*

--PPP management

select *
from personprofileprocessing
where processflag = 0
and employersid = 1

select *
from costprocessing
where statusflag = 0
and employersid = 1

begin transaction

update	ppp
set	ProcessFlag = 5
from 	personprofileprocessing ppp
where 	processflag = 0
and 	employersid = 1	

update 	cp
set 	statusflag = 5
from 	costprocessing cp
where 	statusflag = 0
and 	employersid = 1

--commit
--rollback



select *
from campustask
where taskid = 26

-- PPP on
exec stp_M_CampusTaskPPP  1, -12

-- PPP off
exec stp_M_CampusTaskPPP  0, -12

*/