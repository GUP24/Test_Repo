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

SET @vcEmpKey = '26'	-- Belcan

select	*
from	employers
where	employerkey = @vcEmpKey

-- Delete logon information
DELETE
FROM 	V45_Campus_Inc..logon  
WHERE 	Logonid in  
(
SELECT 	LogonID 
FROM 	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
WHERE 	E.EmployerKey = @vcEmpKey
)
 

DELETE
FROM 	V45_Campus_Inc..logon 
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
FROM	NextYearPersonCoverage AS NYPC
	INNER JOIN Employers AS E 
		ON E.EmployersID = NYPC.EmployersID
	INNER JOIN NextYearDependentCoverage AS NYDC 
		ON NYPC.PersonsCoverageID = NYDC.PersonsCoverageID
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
FROM	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
			INNER JOIN Dependents AS D ON D.PersonsID = P.PersonsID
			INNER JOIN RejectedAppDependentCoverage AS RADC ON RADC.DependentsID = D.DependentsID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete RejectedAppDependentCoverageHistory
DELETE	RADCH
FROM	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
			INNER JOIN Dependents AS D ON D.PersonsID = P.PersonsID
			INNER JOIN RejectedAppDependentCoverageHistory AS RADCH ON RADCH.DependentsID = D.DependentsID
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
	INNER JOIN Persons AS P ON P.PersonsID = NYBCP.PersonsID
	INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey


-- Delete NextYearBenCvgPerHistory
DELETE	NYBCPH
FROM	NextYearBenCvgPerHistory NYBCPH
	INNER JOIN Persons AS P ON P.PersonsID = NYBCPH.PersonsID
	INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey


-- Delete BeneficiaryCoveragePercents
DELETE	BCP
FROM	BeneficiaryCoveragePercents BCP
			INNER JOIN Persons AS P ON P.PersonsID = BCP.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey


-- Delete BeneficiaryCoveragePercentsHistory
DELETE	BCPH
FROM	BeneficiaryCoveragePercentsHistory BCPH
			INNER JOIN Persons AS P ON P.PersonsID = BCPH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
WHERE	E.EmployerKey = @vcEmpKey


-- Delete DependentsAdditionalInfo
DELETE	DAI
FROM	Dependents D
			INNER JOIN Persons AS P ON P.PersonsID = D.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN DependentsAdditionalInfo AS DAI ON DAI.DependentsID = D.DependentsID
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


-- Delete PersonCOBCoverage
DELETE	COB
FROM 	PersonCOBCoverage AS COB
			INNER JOIN Employers AS E ON E.EmployersID = COB.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete PersonCOBCoverageHistory
DELETE	COBH
FROM 	PersonCOBCoverageHistory AS COBH
			INNER JOIN Employers AS E ON E.EmployersID = COBH.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete Cost Processing Table
DELETE	CP
FROM	CostProcessing CP
		INNER JOIN Employers E ON E.EmployersID = CP.EmployersID
WHERE	E.EmployerKey = @vcEmpKey

-- Delete PersonInfoValue
DELETE	IV
FROM 	PersonInfoValue AS IV
			INNER JOIN Employers AS E ON E.EmployersID = IV.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete PersonInfoValueHistory
DELETE	IVH
FROM 	PersonInfoValueHistory AS IVH
			INNER JOIN Employers AS E ON E.EmployersID = IVH.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete PersonOrgDateValue
DELETE	ODV
FROM 	PersonOrgDateValue AS ODV
			INNER JOIN Employers AS E ON E.EmployersID = ODV.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete PersonOrgDateValueHistory
DELETE	ODVH
FROM 	PersonOrgDateValueHistory AS ODVH
			INNER JOIN Employers AS E ON E.EmployersID = ODVH.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete PersonOrgValue
DELETE	OV
FROM 	PersonOrgValue AS OV
			INNER JOIN Employers AS E ON E.EmployersID = OV.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete PersonOrgValueHistory
DELETE	OVH
FROM 	PersonOrgValueHistory AS OVH
			INNER JOIN Employers AS E ON E.EmployersID = OVH.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete PersonSalaryIllustration
DELETE	SI
FROM 	PersonSalaryIllustration AS SI
			INNER JOIN Employers AS E ON E.EmployersID = SI.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete PersonSalaryIllustrationHistory
DELETE	SIH
FROM 	PersonSalaryIllustrationHistory AS SIH
			INNER JOIN Employers AS E ON E.EmployersID = SIH.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete PersonSalaryValue
DELETE	SV
FROM 	PersonSalaryValue AS SV
			INNER JOIN Employers AS E ON E.EmployersID = SV.EmployersID
WHERE	E.EmployerKey = @vcEmpKey


-- Delete PersonSalaryValueHistory
DELETE	SVH
FROM 	PersonSalaryValueHistory AS SVH
			INNER JOIN Employers AS E ON E.EmployersID = SVH.EmployersID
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


SELECT	COUNT(COB.PersonsID) AS 'Total PersonCOBCoverage'
FROM 	PersonCOBCoverage AS COB
			INNER JOIN Employers AS E ON E.EmployersID = COB.EmployersID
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
