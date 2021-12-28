
PRINT 'Mapper 50 *****'
PRINT ''

select	*
from	camemployers

select	count(*) AS 'Total Emp'
from	BAFFInEmployees

select	count(*) AS 'Total Per'
from	Persons50

select	count(*) AS 'Total EC'
from	BAFFInEmployeeCoverage

select	count(*) AS 'Total PerCovg'
from	AppPersonCoverage50

select	count(*) AS 'Total D'
from	BAFFInDependents

select	count(*) AS 'Total Dep'
from	Dependents50

select	count(*) AS 'Total DC'
from	BAFFInDependentCoverage

select	count(*) AS 'Total DepCovg'
from	AppDependentCoverage50
