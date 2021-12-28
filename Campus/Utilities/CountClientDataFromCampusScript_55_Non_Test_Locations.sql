/*************************************************************************
		Count Client Data
*************************************************************************/

DECLARE @vcEmpKey varchar(30)

SET @vcEmpKey = '41'	-- FBO Walker

select	*
from	employers
where	employerkey = @vcEmpKey

-- Check for orphan records
SELECT	COUNT(P.PersonsID) AS 'Total Persons'
FROM 	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


SELECT	COUNT(P.PersonsID) AS 'Total PersonAdditionalInfo'
FROM 	PersonAdditionalInfo AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


SELECT	COUNT(COB.PersonsID) AS 'Total PersonCOBCoverage'
FROM 	PersonCOBCoverage AS COB
			INNER JOIN Employers AS E ON E.EmployersID = COB.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


SELECT	COUNT(COB.PersonsID) AS 'Total DependentCOBCoverage'
FROM 	DependentCOBCoverage AS COB
			INNER JOIN Persons AS P ON P.PersonsID = COB.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


SELECT	COUNT(IV.PersonsID) AS 'Total PersonInfoValue'
FROM 	PersonInfoValue AS IV
			INNER JOIN Employers AS E ON E.EmployersID = IV.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


SELECT	COUNT(ODV.PersonsID) AS 'Total PersonOrgDateValue'
FROM 	PersonOrgDateValue AS ODV
			INNER JOIN Employers AS E ON E.EmployersID = ODV.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


SELECT	COUNT(OV.PersonsID) AS 'Total PersonOrgValue'
FROM 	PersonOrgValue AS OV
			INNER JOIN Employers AS E ON E.EmployersID = OV.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


SELECT	COUNT(SI.PersonsID) AS 'Total PersonSalaryIllustration'
FROM 	PersonSalaryIllustration AS SI
			INNER JOIN Employers AS E ON E.EmployersID = SI.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


SELECT	COUNT(SV.PersonsID) AS 'Total PersonSalaryValue'
FROM 	PersonSalaryValue AS SV
			INNER JOIN Employers AS E ON E.EmployersID = SV.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


SELECT	COUNT(PC.PersonsID) AS 'Total PersonCoverage'
FROM 	PersonCoverage AS PC
			INNER JOIN Employers AS E ON E.EmployersID = PC.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


SELECT	COUNT(APC.PersonsID) AS 'Total AppPersonCoverage'
FROM 	AppPersonCoverage AS APC
			INNER JOIN Employers AS E ON E.EmployersID = APC.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


SELECT	COUNT(PPC.PersonsID) AS 'Total PendingPersonCoverage'
FROM 	PendingPersCoverage AS PPC
			INNER JOIN Employers AS E ON E.EmployersID = PPC.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


SELECT	COUNT(D.DependentsID) AS 'Total Dependents'
FROM	Persons as p 
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
			INNER JOIN Dependents AS D ON D.Personsid = P.PersonsID
WHERE	E.EmployerKey = @vcEmpKey


SELECT	COUNT(DAI.DependentsID) AS 'Total DependentsAdditionalInfo'
FROM	Persons as p 
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
			INNER JOIN Dependents AS D ON D.Personsid = P.PersonsID
			INNER JOIN DependentsAdditionalInfo AS DAI ON DAI.DependentsID = D.DependentsID
WHERE	E.EmployerKey = @vcEmpKey


SELECT	COUNT(ADC.DependentsID) AS 'Total AppDependentCoverage'
FROM	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
			INNER JOIN Dependents AS D ON D.PersonsID = P.PersonsID
			INNER JOIN AppDependentCoverage AS ADC ON ADC.DependentsID = D.DependentsID
WHERE	E.EmployerKey = @vcEmpKey


SELECT	COUNT(DC.DependentsID) AS 'Total DependentCoverage'
FROM	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
			INNER JOIN Dependents AS D ON D.PersonsID = P.PersonsID
			INNER JOIN DependentCoverage AS DC ON DC.DependentsID = D.DependentsID
WHERE	E.EmployerKey = @vcEmpKey


SELECT	COUNT(BCP.DependentsID) AS 'Total BeneficiaryCoveragePercents'
FROM 	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
			INNER JOIN Dependents AS D ON D.PersonsID = P.PersonsID
			INNER JOIN BeneficiaryCoveragePercents AS BCP ON BCP.DependentsID = D.DependentsID
WHERE	E.EmployerKey = @vcEmpKey
