declare @EmployersID int
set @EmployersID = 31
select	p.lastname [Last Name], p.firstname [First Name], p.ssn [SSN],
	cyp.ProductName [CY Product], cyo.OptionName [CY Option], cyocl.CoverageName [CY Coverage Level],
	nyp.ProductName [NY Product], nyo.OptionName [NY Option], nyocl.CoverageName [NY Coverage Level]
from	persons p
	inner join personcoverage cypc on p.personsid = cypc.personsid
	inner join nextyearpersoncoverage nypc on cypc.personsid = nypc.personsid and cypc.productsid = nypc.productsid
	inner join products cyp on cypc.productsid = cyp.productsid
	inner join options cyo on cypc.optionsid = cyo.optionsid
	inner join optionscoveragelevels cyocl on cypc.eeCoverageLevelsID = cyocl.eeCoverageLevelsID and cypc.optionsid = cyocl.optionsid
	inner join nextyearproducts nyp on nypc.productsid = nyp.productsid
	inner join nextyearoptions nyo on nypc.optionsid = nyo.optionsid
	inner join NextYearOptionsCvgLevels nyocl on nypc.eeCoverageLevelsID = nyocl.eeCoverageLevelsID and nypc.optionsid = nyocl.optionsid
where	p.employersid = @EmployersID
	and (cypc.productsid <> nypc.productsid or cypc.optionsid <> nypc.optionsid or cypc.eeCoverageLevelsID <> nypc.eeCoverageLevelsID)
order by p.lastname, p.firstname, cyp.productname