
DECLARE @vcEmpKey varchar(30)
DECLARE	@intEmployersID	int

SET @vcEmpKey = '51'	-- PNM

select	*
from	employers
where	employerkey = @vcEmpKey

SELECT	@intEmployersID = EmployersID
FROM	Employers
WHERE	EmployerKey = @vcEmpKey


-- Check for orphan records
SELECT	COUNT(P.PersonsID) AS 'Total Persons'
FROM 	Persons AS P
WHERE	EmployersID = @intEmployersID


SELECT	COUNT(COB.PersonsID) AS 'Total PersonCOBCoverage'
FROM 	PersonCOBCoverage AS COB
WHERE	EmployersID = @intEmployersID


SELECT	COUNT(IV.PersonsID) AS 'Total PersonInfoValue'
FROM 	PersonInfoValue AS IV
WHERE	EmployersID = @intEmployersID


SELECT	COUNT(ODV.PersonsID) AS 'Total PersonOrgDateValue'
FROM 	PersonOrgDateValue AS ODV
WHERE	EmployersID = @intEmployersID


SELECT	COUNT(OV.PersonsID) AS 'Total PersonOrgValue'
FROM 	PersonOrgValue AS OV
WHERE	EmployersID = @intEmployersID


SELECT	COUNT(SI.PersonsID) AS 'Total PersonSalaryIllustration'
FROM 	PersonSalaryIllustration AS SI
WHERE	EmployersID = @intEmployersID


SELECT	COUNT(SV.PersonsID) AS 'Total PersonSalaryValue'
FROM 	PersonSalaryValue AS SV
WHERE	EmployersID = @intEmployersID


SELECT	COUNT(PC.PersonsID) AS 'Total PersonCoverage'
FROM 	PersonCoverage AS PC
WHERE	EmployersID = @intEmployersID


SELECT	COUNT(APC.PersonsID) AS 'Total AppPersonCoverage'
FROM 	AppPersonCoverage AS APC
WHERE	EmployersID = @intEmployersID


SELECT	COUNT(PPC.PersonsID) AS 'Total PendingPersonCoverage'
FROM 	PendingPersCoverage AS PPC
WHERE	EmployersID = @intEmployersID


SELECT	COUNT(D.DependentsID) AS 'Total Dependents'
FROM	Persons as p 
			INNER JOIN Dependents AS D ON D.Personsid = P.PersonsID
WHERE	P.EmployersID = @intEmployersID


SELECT	COUNT(DAI.DependentsID) AS 'Total DependentsAdditionalInfo'
FROM	Persons as p 
			INNER JOIN Dependents AS D ON D.Personsid = P.PersonsID
			INNER JOIN DependentsAdditionalInfo AS DAI ON DAI.DependentsID = D.DependentsID
WHERE	P.EmployersID = @intEmployersID


SELECT	COUNT(ADC.DependentsID) AS 'Total AppDependentCoverage'
FROM	Persons AS P
			INNER JOIN Dependents AS D ON D.PersonsID = P.PersonsID
			INNER JOIN AppDependentCoverage AS ADC ON ADC.DependentsID = D.DependentsID
WHERE	P.EmployersID = @intEmployersID


SELECT	COUNT(DC.DependentsID) AS 'Total DependentCoverage'
FROM	Persons AS P
			INNER JOIN Dependents AS D ON D.PersonsID = P.PersonsID
			INNER JOIN DependentCoverage AS DC ON DC.DependentsID = D.DependentsID
WHERE	P.EmployersID = @intEmployersID


SELECT	COUNT(BCP.DependentsID) AS 'Total BeneficiaryCoveragePercents'
FROM 	Persons AS P
			INNER JOIN Dependents AS D ON D.PersonsID = P.PersonsID
			INNER JOIN BeneficiaryCoveragePercents AS BCP ON BCP.DependentsID = D.DependentsID
WHERE	P.EmployersID = @intEmployersID
