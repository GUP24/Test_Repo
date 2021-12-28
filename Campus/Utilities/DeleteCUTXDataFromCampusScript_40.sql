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

PRINT 'Delete logon information'
DELETE
-- SELECT	*
FROM 	V40_Campus_Inc..logon  
WHERE 	Logonid in  
(
SELECT 	LogonID 
FROM 	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
WHERE 	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99
)
 

PRINT 'Delete logon information 2'
DELETE
-- SELECT	*
FROM 	V40_Campus_Inc..logon 
WHERE 	LogonID NOT IN
(
SELECT	Logonid 
FROM 	Administration

UNION

SELECT 	Logonid 
FROM 	Persons
)


PRINT 'Delete NextYearSalaries information'
-- Delete NextYearSalaries
DELETE NYS
-- SELECT	NYS.*
FROM	NextYearSalaries NYS
			INNER JOIN Persons AS P ON P.PersonsID = NYS.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
WHERE 	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99


PRINT 'Delete NextYearSalariesHistory information'
-- Delete NextYearSalariesHistory
DELETE NYSH
-- SELECT	NYSH.*
FROM	NextYearSalariesHistory NYSH
			INNER JOIN Persons AS P ON P.PersonsID = NYSH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
WHERE 	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99


PRINT 'Delete NextYearDependentCoverage information'
-- Delete NextYearDependentCoverage
DELETE NYDC
-- SELECT	NYDC.*
FROM	NextYearDependentCoverage NYDC
			INNER JOIN Dependents AS D ON D.DependentsID = NYDC.DependentsID
			INNER JOIN Persons AS P ON D.PersonsID = P.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99


PRINT 'Delete NextYearDependentCoverageHistory information'
-- Delete NextYearDependentCoverageHistory
DELETE NYDCH
-- SELECT	NYDCH.*
FROM	NextYearDependentCoverageHistory NYDCH
			INNER JOIN Dependents AS D ON D.DependentsID = NYDCH.DependentsID
			INNER JOIN Persons AS P ON D.PersonsID = P.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99


PRINT 'Delete AppDependentCoverage information'
-- Delete AppDependentCoverage
DELETE ADC
-- SELECT	ADC.*
FROM	AppDependentCoverage ADC
			INNER JOIN Dependents AS D ON D.DependentsID = ADC.DependentsID
			INNER JOIN Persons AS P ON D.PersonsID = P.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99


PRINT 'Delete AppDependentCoverageHistory information'
-- Delete AppDependentCoverageHistory
DELETE ADCH
-- SELECT	ADCH.*
FROM	AppDependentCoverageHistory ADCH
			INNER JOIN Dependents AS D ON D.DependentsID = ADCH.DependentsID
			INNER JOIN Persons AS P ON D.PersonsID = P.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey
AND		ADCH.AuditLogonID = -99


PRINT 'Delete DependentCoverage information'
-- Delete DependentCoverage
DELETE DC
-- SELECT	DC.*
FROM	DependentCoverage DC
			INNER JOIN Dependents AS D ON D.DependentsID = DC.DependentsID
			INNER JOIN Persons AS P ON D.PersonsID = P.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99


PRINT 'Delete DependentCoverageHistory information'
-- Delete DependentCoverageHistory
DELETE DCH
-- SELECT	DCH.*
FROM	DependentCoverageHistory DCH
			INNER JOIN Dependents AS D ON D.DependentsID = DCH.DependentsID
			INNER JOIN Persons AS P ON D.PersonsID = P.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey
AND		DCH.AuditLogonID = -99


PRINT 'Delete NextYearBenCvgPer information'
-- Delete NextYearBenCvgPer
DELETE NYBCP
-- SELECT	NYBCP.*
FROM	NextYearBenCvgPer NYBCP
			INNER JOIN Dependents AS D ON D.DependentsID = NYBCP.DependentsID
			INNER JOIN Persons AS P ON P.PersonsID = D.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99


PRINT 'Delete NextYearBenCvgPerHistory information'
-- Delete NextYearBenCvgPerHistory
DELETE NYBCPH
-- SELECT	NYBCPH.*
FROM	NextYearBenCvgPerHistory NYBCPH
			INNER JOIN Dependents AS D ON D.DependentsID = NYBCPH.DependentsID
			INNER JOIN Persons AS P ON P.PersonsID = D.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99


PRINT 'Delete BeneficiaryCoveragePercents information'
-- Delete BeneficiaryCoveragePercents
DELETE BCP
-- SELECT	BCP.*
FROM	BeneficiaryCoveragePercents BCP
			INNER JOIN Dependents AS D ON D.DependentsID = BCP.DependentsID
			INNER JOIN Persons AS P ON P.PersonsID = D.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99


PRINT 'Delete BeneficiaryCoveragePercentsHistory information'
-- Delete BeneficiaryCoveragePercentsHistory
DELETE BCPH
-- SELECT	BCPH.*
FROM	BeneficiaryCoveragePercentsHistory BCPH
			INNER JOIN Dependents AS D ON D.DependentsID = BCPH.DependentsID
			INNER JOIN Persons AS P ON P.PersonsID = D.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99


PRINT 'Delete Dependents information'
-- Delete Dependents
DELETE D
-- SELECT	D.*
FROM	Dependents D
			INNER JOIN Persons AS P ON P.PersonsID = D.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99


PRINT 'Delete DependentsHistory information'
-- Delete DependentsHistory
DELETE DH
-- SELECT	DH.*
FROM	DependentsHistory DH
			INNER JOIN Persons AS P ON P.PersonsID = DH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99


PRINT 'Delete NextYearPersonCoverage information'
-- Delete NextYearPersonCoverage 
DELETE NYPC
-- SELECT	NYPC.*
FROM 	NextYearPersonCoverage AS NYPC
			INNER JOIN Employers AS E ON E.EmployersID = NYPC.EmployersID
WHERE	E.EmployerKey = @vcEmpKey
AND		NYPC.AuditLogonID = -99


PRINT 'Delete NextYearPersonCoverageHistory information'
-- Delete NextYearPersonCoverageHistory
DELETE NYPCH
-- SELECT	NYPCH.*
FROM 	NextYearPersonCoverageHistory AS NYPCH
			INNER JOIN Employers AS E ON E.EmployersID = NYPCH.EmployersID
WHERE	E.EmployerKey = @vcEmpKey
AND		NYPCH.AuditLogonID = -99

PRINT 'Delete AppPersonCoverage information'
-- Delete AppPersonCoverage 
DELETE APC
-- SELECT	APC.*
FROM 	AppPersonCoverage AS APC
			INNER JOIN Employers AS E ON E.EmployersID = APC.EmployersID
WHERE	E.EmployerKey = @vcEmpKey
AND		APC.AuditLogonID = -99


PRINT 'Delete AppPersonCoverageHistory information'
-- Delete AppPersonCoverageHistory
DELETE APCH
-- SELECT	APCH.*
FROM 	AppPersonCoverageHistory AS APCH
			INNER JOIN Employers AS E ON E.EmployersID = APCH.EmployersID
WHERE	E.EmployerKey = @vcEmpKey
AND		APCH.AuditLogonID = -99


PRINT 'Delete NextYearPendingPersCoverage information'
-- Delete NextYearPendingPersCoverage
DELETE NYPPC
-- SELECT	NYPPC.*
FROM 	NextYearPendingPersCoverage AS NYPPC
			INNER JOIN Employers AS E ON E.EmployersID = NYPPC.EmployersID
WHERE	E.EmployerKey = @vcEmpKey
AND		NYPPC.AuditLogonID = -99


PRINT 'Delete NextYearPendingPersCoverageHistory information'
-- Delete NextYearPendingPersCoverageHistory
DELETE NYPPCH
-- SELECT	NYPPCH.*
FROM 	NextYearPendingPersCoverageHistory AS NYPPCH
			INNER JOIN Employers AS E ON E.EmployersID = NYPPCH.EmployersID
WHERE	E.EmployerKey = @vcEmpKey
AND		NYPPCH.AuditLogonID = -99


PRINT 'Delete PendingPersCoverage information'
-- Delete PendingPersCoverage
DELETE PPC
-- SELECT	PPC.*
FROM 	PendingPersCoverage AS PPC
			INNER JOIN Employers AS E ON E.EmployersID = PPC.EmployersID
WHERE	E.EmployerKey = @vcEmpKey
AND		PPC.AuditLogonID = -99


PRINT 'Delete PendingPersCoverageHistory information'
-- Delete PendingPersCoverageHistory
DELETE PPCH
-- SELECT	PPCH.*
FROM 	PendingPersCoverageHistory AS PPCH
			INNER JOIN Employers AS E ON E.EmployersID = PPCH.EmployersID
WHERE	E.EmployerKey = @vcEmpKey
AND		PPCH.AuditLogonID = -99


PRINT 'Delete PersonCoverage information'
-- Delete PersonCoverage 
DELETE PC
-- SELECT	PC.*
FROM 	PersonCoverage AS PC
		INNER JOIN Employers AS E ON E.EmployersID = PC.EmployersID
		INNER JOIN Persons AS P ON P.EmployersID = PC.EmployersID
			AND P.PersonsID = PC.PersonsID
WHERE	E.EmployerKey = @vcEmpKey
AND	P.AuditLogonID = -99


PRINT 'Delete PersonCoverageHistory information'
-- Delete PersonCoverageHistory
DELETE PCH
-- SELECT	PCH.*
FROM 	PersonCoverageHistory AS PCH
			INNER JOIN Employers AS E ON E.EmployersID = PCH.EmployersID
WHERE	E.EmployerKey = @vcEmpKey
AND		PCH.AuditLogonID = -99


PRINT 'Delete EventTracker information'
-- Delete EventTracker
DELETE ET
-- SELECT	ET.*
FROM	EventTracker AS ET
			INNER JOIN Employers AS E ON E.EmployersID = ET.EmployersID
			INNER JOIN Persons AS P ON P.PersonsID = ET.PersonsID
WHERE	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99


PRINT 'Delete PersonDependentCobraCoverage information'
-- Delete PersonDependentCobraCoverage
DELETE PDCC
-- SELECT	PDCC.*
FROM	PersonDependentCobraCoverage AS PDCC
			INNER JOIN Employers AS E ON E.EmployersID = PDCC.EmployersID
			INNER JOIN Persons AS P ON P.PersonsID = PDCC.PersonsID
WHERE	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99


PRINT 'Delete PersonProfileProcessing information'
-- Delete PersonProfileProcessing
DELETE PPP
-- SELECT	PPP.*
FROM	PersonProfileProcessing AS PPP
			INNER JOIN Employers AS E ON E.EmployersID = PPP.EmployersID
			INNER JOIN Persons AS P ON P.PersonsID = PPP.PersonsID
WHERE	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99


PRINT 'Delete RejectedAppPersonCoverage information'
-- Delete RejectedAppPersonCoverage
DELETE RAPC
-- SELECT	RAPC.*
FROM	RejectedAppPersonCoverage AS RAPC
			INNER JOIN Employers AS E ON E.EmployersID = RAPC.EmployersID
			INNER JOIN Persons AS P ON P.PersonsID = RAPC.PersonsID
WHERE	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99


PRINT 'Delete RejectedNYPendingPersCoverage information'
-- Delete RejectedNYPendingPersCoverage
DELETE RNYPPC
-- SELECT	RNYPPC.*
FROM	RejectedNYPendingPersCoverage AS RNYPPC
			INNER JOIN Employers AS E ON E.EmployersID = RNYPPC.EmployersID
			INNER JOIN Persons AS P ON P.PersonsID = RNYPPC.PersonsID
WHERE	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99


PRINT 'Delete RejectedPendingPersCoverage information'
-- Delete RejectedPendingPersCoverage
DELETE RPPC
-- SELECT	RPPC.*
FROM	RejectedPendingPersCoverage AS RPPC
			INNER JOIN Employers AS E ON E.EmployersID = RPPC.EmployersID
			INNER JOIN Persons AS P ON P.PersonsID = RPPC.PersonsID
WHERE	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99


PRINT 'Delete EmailRequests information'
-- Delete EmailRequests
DELETE	ER
FROM 	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
			INNER JOIN EmailRequests AS ER ON ER.PersonsID = P.PersonsID
WHERE	E.EmployerKey = @vcEmpKey


PRINT 'Delete EmailRequestsHistory information'
-- Delete EmailRequestsHistory
DELETE	ERH
FROM 	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
			INNER JOIN EmailRequestsHistory AS ERH ON ERH.PersonsID = P.PersonsID
WHERE	E.EmployerKey = @vcEmpKey


PRINT 'Delete Persons information'
-- Delete Persons
DELETE P
-- SELECT	P.*
FROM 	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
WHERE	E.EmployerKey = @vcEmpKey
AND		P.AuditLogonID = -99


PRINT 'Delete PersonsHistory information'
-- Delete PersonsHistory
DELETE PH
-- SELECT	PH.*
FROM 	PersonsHistory AS PH
			INNER JOIN Employers AS E ON E.EmployersID = PH.EmployersID
WHERE	E.EmployerKey = @vcEmpKey
AND		PH.AuditLogonID = -99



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
