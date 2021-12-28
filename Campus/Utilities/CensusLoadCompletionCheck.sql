DECLARE @intEmployersID as int
SET @intEmployersID = 111

select count(*)
from persons50

select count(*)
from persons
where employersid = @intEmployersID

select count(*)
from AppPersonCoverage50

select count(*)
from AppPersonCoverage
where employersid = @intEmployersID

select count(*)
from personCoverage
where employersid = @intEmployersID


select count(*)
from AppDependentCoverage50

select count(*)
from AppDependentCoverage
where employersid = @intEmployersID

select count(*)
from DependentCoverage
where employersid = @intEmployersID

select count(*)
from Dependents50

select count(*)
from Dependents
where employersid = @intEmployersID

select count(*)
from BeneficiaryCoveragePercents50

select count(*)
from BeneficiaryCoveragePercents
where employersid = @intEmployersID