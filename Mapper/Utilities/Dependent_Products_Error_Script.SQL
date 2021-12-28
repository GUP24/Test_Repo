
-- Dependent Products is/are not what selected by employee
select	d.EmployeeSSN, p.FirstName + ' ' + p.LastName AS 'Employee Name', 
		d.FirstName + ' ' + d.LastName AS 'Dependent Name', 
		(SELECT ProductName
		FROM	camProducts
		WHERE	ProductsID = dc.ProductsID
		AND	EmployersID = e.EmployersID) AS 'Dependent Product',
		(SELECT ProductName
		FROM	camProducts
		WHERE	ProductsID = ec.ProductsID
		AND	EmployersID = e.EmployersID) AS 'Employee Product'

from	baffindependentcoverage as dc 
		inner join camemployers as e on e.employerkey = cast(dc.mapemployersid as varchar)
		inner join baffindependents as d on dc.mapemployersid = d.mapemployersid
			and dc.mapjobsid = d.mapjobsid
			and d.dependentsid = dc.dependentsid
		inner join baffinemployeecoverage as ec on ec.mapemployersid = d.mapemployersid
			and ec.mapjobsid = d.mapjobsid
			and d.employeessn = ec.ssn
		INNER JOIN BAFFInEmployees AS p ON ec.mapEmployersID = p.mapEmployersID
			AND ec.mapJobsID = p.mapJobsID
			AND p.SSN = ec.SSN

where	dc.mapemployersid = 49
and	dc.mapjobsid = 12
and	dc.recordid in
(
select	recordid
from	maperrors
where	maperrorcodesid = 1033	-- Dependent Products ID Not Matched Error code
)
order by
	d.employeessn
