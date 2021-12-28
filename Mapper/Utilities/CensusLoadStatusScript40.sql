
PRINT 'Mapper 40 *****'
PRINT ''

select	*
from	camemployers

select	count(*) AS 'Total Emp'
from	BAFFInEmployees

select	count(*) AS 'Total Per'
from	Persons40

select	count(*) AS 'Total EC'
from	BAFFInEmployeeCoverage

select	count(*) AS 'Total PerCovg'
from	AppPersonCoverage40

select	count(*) AS 'Total D'
from	BAFFInDependents

select	count(*) AS 'Total Dep'
from	Dependents40

select	count(*) AS 'Total DC'
from	BAFFInDependentCoverage

select	count(*) AS 'Total DepCovg'
from	AppDependentCoverage40
