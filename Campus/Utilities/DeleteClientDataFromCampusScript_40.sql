-- Delete data from Campus for Client (EmployersID = @iEmpID)
-- Run this on Campus UAT
-- !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
--	WARNING WARNING WARNING WARNING WARNING WARNING WARNING WARNING 
-- !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
-- Per Joelle, we might need to alter this script to delete all locations except certain 
-- designated ones.
-- !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
--	WARNING WARNING WARNING WARNING WARNING WARNING WARNING WARNING 
-- !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!

-- !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
--	WARNING WARNING WARNING WARNING WARNING WARNING WARNING WARNING 
--	Need to modified for other than PLI
-- !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!


/*************************************************************************
We Should Add Deleting the History Data as well
*************************************************************************/

DECLARE @vcEmpKey varchar(30)

SET @vcEmpKey = '17'	-- CUTX

-- Delete logon information
DELETE
FROM 	V40_Campus_Inc..logon  
WHERE 	Logonid in  
(
SELECT 	LogonID 
FROM 	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
WHERE 	E.EmployerKey = @vcEmpKey
)
 

DELETE
FROM 	V40_Campus_Inc..logon 
WHERE 	LogonID NOT IN
(
SELECT	Logonid 
FROM 	Administration

UNION

SELECT 	Logonid 
FROM 	Persons
)


-- Delete NextYearSalaries
DELETE	NYS
FROM	NextYearSalaries NYS
			INNER JOIN Persons AS P ON P.PersonsID = NYS.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
WHERE 	E.EmployerKey = @vcEmpKey


-- Delete NextYearSalariesHistory
DELETE	NYSH
FROM	NextYearSalariesHistory NYSH
			INNER JOIN Persons AS P ON P.PersonsID = NYSH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
WHERE 	E.EmployerKey = @vcEmpKey


-- Delete NextYearDependentCoverage
DELETE	NYDC
FROM	NextYearDependentCoverage NYDC
			INNER JOIN Dependents AS D ON D.DependentsID = NYDC.DependentsID
			INNER JOIN Persons AS P ON D.PersonsID = P.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey


-- Delete NextYearDependentCoverageHistory
DELETE	NYDCH
FROM	NextYearDependentCoverageHistory NYDCH
			INNER JOIN Dependents AS D ON D.DependentsID = NYDCH.DependentsID
			INNER JOIN Persons AS P ON D.PersonsID = P.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey


-- Delete RejectedAppDependentCoverage
DELETE	RADC
FROM	RejectedAppDependentCoverage RADC
			INNER JOIN Dependents AS D ON D.DependentsID = RADC.DependentsID
			INNER JOIN Persons AS P ON P.PersonsID = D.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey


-- Delete RejectedAppDependentCoverageHistory
DELETE	RADCH
FROM	RejectedAppDependentCoverageHistory RADCH
			INNER JOIN Dependents AS D ON D.DependentsID = RADCH.DependentsID
			INNER JOIN Persons AS P ON P.PersonsID = D.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey


-- Delete AppDependentCoverage
DELETE	ADC
FROM	AppDependentCoverage ADC
			INNER JOIN Dependents AS D ON D.DependentsID = ADC.DependentsID
			INNER JOIN Persons AS P ON D.PersonsID = P.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey


-- Delete AppDependentCoverageHistory
DELETE	ADCH
FROM	AppDependentCoverageHistory ADCH
			INNER JOIN Dependents AS D ON D.DependentsID = ADCH.DependentsID
			INNER JOIN Persons AS P ON D.PersonsID = P.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey


-- Delete DependentCoverage
DELETE	DC
FROM	DependentCoverage DC
			INNER JOIN Dependents AS D ON D.DependentsID = DC.DependentsID
			INNER JOIN Persons AS P ON D.PersonsID = P.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey


-- Delete DependentCoverageHistory
DELETE	DCH
FROM	DependentCoverageHistory DCH
			INNER JOIN Dependents AS D ON D.DependentsID = DCH.DependentsID
			INNER JOIN Persons AS P ON D.PersonsID = P.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey


-- Delete NextYearBenCvgPer
DELETE	NYBCP
FROM	NextYearBenCvgPer NYBCP
			INNER JOIN Dependents AS D ON D.DependentsID = NYBCP.DependentsID
			INNER JOIN Persons AS P ON P.PersonsID = D.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey


-- Delete NextYearBenCvgPerHistory
DELETE	NYBCPH
FROM	NextYearBenCvgPerHistory NYBCPH
			INNER JOIN Dependents AS D ON D.DependentsID = NYBCPH.DependentsID
			INNER JOIN Persons AS P ON P.PersonsID = D.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey


-- Delete BeneficiaryCoveragePercents
DELETE	BCP
FROM	BeneficiaryCoveragePercents BCP
			INNER JOIN Dependents AS D ON D.DependentsID = BCP.DependentsID
			INNER JOIN Persons AS P ON P.PersonsID = D.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey


-- Delete BeneficiaryCoveragePercentsHistory
DELETE	BCPH
FROM	BeneficiaryCoveragePercentsHistory BCPH
			INNER JOIN Dependents AS D ON D.DependentsID = BCPH.DependentsID
			INNER JOIN Persons AS P ON P.PersonsID = D.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey


-- Delete Dependents
DELETE	D
FROM	Dependents D
			INNER JOIN Persons AS P ON P.PersonsID = D.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey


-- Delete DependentsHistory
DELETE	DH
FROM	DependentsHistory DH
			INNER JOIN Persons AS P ON P.PersonsID = DH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey


-- Delete NextYearPersonCoverage 
DELETE 	NYPC
FROM 	NextYearPersonCoverage AS NYPC
			INNER JOIN Employers AS E ON E.EmployersID = NYPC.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete NextYearPersonCoverageHistory
DELETE 	NYPCH
FROM 	NextYearPersonCoverageHistory AS NYPCH
			INNER JOIN Employers AS E ON E.EmployersID = NYPCH.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete AppPersonCoverage 
DELETE 	APC
FROM 	AppPersonCoverage AS APC
			INNER JOIN Employers AS E ON E.EmployersID = APC.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete AppPersonCoverageHistory
DELETE 	APCH
FROM 	AppPersonCoverageHistory AS APCH
			INNER JOIN Employers AS E ON E.EmployersID = APCH.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete NextYearPendingPersCoverage
DELETE	NYPPC
FROM 	NextYearPendingPersCoverage AS NYPPC
			INNER JOIN Employers AS E ON E.EmployersID = NYPPC.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete NextYearPendingPersCoverageHistory
DELETE	NYPPCH
FROM 	NextYearPendingPersCoverageHistory AS NYPPCH
			INNER JOIN Employers AS E ON E.EmployersID = NYPPCH.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete PendingPersCoverage
DELETE	PPC
FROM 	PendingPersCoverage AS PPC
			INNER JOIN Employers AS E ON E.EmployersID = PPC.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete PendingPersCoverageHistory
DELETE	PPCH
FROM 	PendingPersCoverageHistory AS PPCH
			INNER JOIN Employers AS E ON E.EmployersID = PPCH.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete PersonCoverage 
DELETE	PC
FROM 	PersonCoverage AS PC
			INNER JOIN Employers AS E ON E.EmployersID = PC.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete PersonCoverageHistory
DELETE	PCH
FROM 	PersonCoverageHistory AS PCH
			INNER JOIN Employers AS E ON E.EmployersID = PCH.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete EventTracker
DELETE	ET
FROM	EventTracker AS ET
			INNER JOIN Employers AS E ON E.EmployersID = ET.EmployersID
			INNER JOIN Persons AS P ON P.PersonsID = ET.PersonsID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete PersonDependentCobraCoverage
DELETE	PDCC
FROM	PersonDependentCobraCoverage AS PDCC
			INNER JOIN Employers AS E ON E.EmployersID = PDCC.EmployersID
			INNER JOIN Persons AS P ON P.PersonsID = PDCC.PersonsID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete PersonProfileProcessing
DELETE	PPP
FROM	PersonProfileProcessing AS PPP
			INNER JOIN Employers AS E ON E.EmployersID = PPP.EmployersID
			INNER JOIN Persons AS P ON P.PersonsID = PPP.PersonsID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete RejectedAppPersonCoverage
DELETE	RAPC
FROM	RejectedAppPersonCoverage AS RAPC
			INNER JOIN Employers AS E ON E.EmployersID = RAPC.EmployersID
			INNER JOIN Persons AS P ON P.PersonsID = RAPC.PersonsID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete RejectedAppPersonCoverageHistory
DELETE	RAPCH
FROM	RejectedAppPersonCoverageHistory AS RAPCH
			INNER JOIN Employers AS E ON E.EmployersID = RAPCH.EmployersID
			INNER JOIN Persons AS P ON P.PersonsID = RAPCH.PersonsID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete RejectedNYPendingPersCoverage
DELETE	RNYPPC
FROM	RejectedNYPendingPersCoverage AS RNYPPC
			INNER JOIN Employers AS E ON E.EmployersID = RNYPPC.EmployersID
			INNER JOIN Persons AS P ON P.PersonsID = RNYPPC.PersonsID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete RejectedPendingPersCoverage
DELETE	RPPC
FROM	RejectedPendingPersCoverage AS RPPC
			INNER JOIN Employers AS E ON E.EmployersID = RPPC.EmployersID
			INNER JOIN Persons AS P ON P.PersonsID = RPPC.PersonsID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete EmailRequests
DELETE	ER
FROM 	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
			INNER JOIN EmailRequests AS ER ON ER.PersonsID = P.PersonsID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete EmailRequestsHistory
DELETE	ERH
FROM 	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
			INNER JOIN EmailRequestsHistory AS ERH ON ERH.PersonsID = P.PersonsID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete Persons
DELETE	P
FROM 	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete PersonsHistory
DELETE	PH
FROM 	PersonsHistory AS PH
			INNER JOIN Employers AS E ON E.EmployersID = PH.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Check for orphan records
SELECT	COUNT(P.PersonsID) AS 'Total Persons'
FROM 	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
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
