
PRINT 'Mapper 45 *****'
PRINT ''

select	*
from	camemployers

select	count(*) AS 'Total Emp'
from	BAFFInEmployees

select	count(*) AS 'Total Per'
from	Persons45

select	count(*) AS 'Total EC'
from	BAFFInEmployeeCoverage

select	count(*) AS 'Total PerCovg'
from	AppPersonCoverage45

select	count(*) AS 'Total D'
from	BAFFInDependents

select	count(*) AS 'Total Dep'
from	Dependents45

select	count(*) AS 'Total DC'
from	BAFFInDependentCoverage

select	count(*) AS 'Total DepCovg'
from	AppDependentCoverage45
