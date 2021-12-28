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

DECLARE @intPersonsID int

SET @intPersonsID = 100239	-- Sapient


-- Delete logon information
DELETE
FROM 	V45_Campus_Inc..logon  
WHERE 	Logonid in  
(
SELECT 	LogonID 
FROM 	Persons AS P
WHERE 	P.PersonsID = @intPersonsID
)
 

-- Delete NextYearSalaries
DELETE	NYS
FROM	NextYearSalaries NYS
WHERE 	PersonsID = @intPersonsID


-- Delete NextYearSalariesHistory
DELETE	NYSH
FROM	NextYearSalariesHistory NYSH
WHERE 	PersonsID = @intPersonsID


-- Delete NextYearDependentCoverage
DELETE	NYDC
FROM	NextYearDependentCoverage NYDC
			INNER JOIN Dependents AS D ON D.DependentsID = NYDC.DependentsID
WHERE 	D.PersonsID = @intPersonsID


-- Delete NextYearDependentCoverageHistory
DELETE	NYDCH
FROM	NextYearDependentCoverageHistory NYDCH
			INNER JOIN Dependents AS D ON D.DependentsID = NYDCH.DependentsID
WHERE 	D.PersonsID = @intPersonsID


-- Delete RejectedAppDependentCoverage
DELETE	RADC
FROM	Dependents AS D
			INNER JOIN RejectedAppDependentCoverage AS RADC ON RADC.DependentsID = D.DependentsID
WHERE 	D.PersonsID = @intPersonsID


-- Delete RejectedAppDependentCoverageHistory
DELETE	RADCH
FROM	Dependents AS D 
			INNER JOIN RejectedAppDependentCoverageHistory AS RADCH ON RADCH.DependentsID = D.DependentsID
WHERE 	D.PersonsID = @intPersonsID


-- Delete AppDependentCoverage
DELETE	ADC
FROM	AppDependentCoverage ADC
			INNER JOIN Dependents AS D ON D.DependentsID = ADC.DependentsID
WHERE 	PersonsID = @intPersonsID


-- Delete AppDependentCoverageHistory
DELETE	ADCH
FROM	AppDependentCoverageHistory ADCH
			INNER JOIN Dependents AS D ON D.DependentsID = ADCH.DependentsID
WHERE 	PersonsID = @intPersonsID


-- Delete DependentCoverage
DELETE	DC
FROM	DependentCoverage DC
			INNER JOIN Dependents AS D ON D.DependentsID = DC.DependentsID
WHERE 	PersonsID = @intPersonsID


-- Delete DependentCoverageHistory
DELETE	DCH
FROM	DependentCoverageHistory DCH
			INNER JOIN Dependents AS D ON D.DependentsID = DCH.DependentsID
WHERE 	PersonsID = @intPersonsID


-- Delete NextYearBenCvgPer
DELETE	NYBCP
FROM	NextYearBenCvgPer NYBCP
WHERE 	PersonsID = @intPersonsID


-- Delete NextYearBenCvgPerHistory
DELETE	NYBCPH
FROM	NextYearBenCvgPerHistory NYBCPH
WHERE 	PersonsID = @intPersonsID


-- Delete BeneficiaryCoveragePercents
DELETE	BCP
FROM	BeneficiaryCoveragePercents BCP
WHERE 	PersonsID = @intPersonsID


-- Delete BeneficiaryCoveragePercentsHistory
DELETE	BCPH
FROM	BeneficiaryCoveragePercentsHistory BCPH
WHERE 	PersonsID = @intPersonsID


-- Delete DependentsAdditionalInfo
DELETE	DAI
FROM	Dependents D
			INNER JOIN DependentsAdditionalInfo AS DAI ON DAI.DependentsID = D.DependentsID
WHERE 	PersonsID = @intPersonsID

-- Delete Dependents
DELETE	D
FROM	Dependents D
WHERE 	PersonsID = @intPersonsID


-- Delete DependentsHistory
DELETE	DH
FROM	DependentsHistory DH
WHERE 	PersonsID = @intPersonsID


-- Delete NextYearPersonCoverage 
DELETE 	NYPC
FROM 	NextYearPersonCoverage AS NYPC
WHERE 	PersonsID = @intPersonsID


-- Delete NextYearPersonCoverageHistory
DELETE 	NYPCH
FROM 	NextYearPersonCoverageHistory AS NYPCH
WHERE 	PersonsID = @intPersonsID


-- Delete AppPersonCoverage 
DELETE 	APC
FROM 	AppPersonCoverage AS APC
WHERE 	PersonsID = @intPersonsID


-- Delete AppPersonCoverageHistory
DELETE 	APCH
FROM 	AppPersonCoverageHistory AS APCH
WHERE 	PersonsID = @intPersonsID


-- Delete NextYearPendingPersCoverage
DELETE	NYPPC
FROM 	NextYearPendingPersCoverage AS NYPPC
WHERE 	PersonsID = @intPersonsID


-- Delete NextYearPendingPersCoverageHistory
DELETE	NYPPCH
FROM 	NextYearPendingPersCoverageHistory AS NYPPCH
WHERE 	PersonsID = @intPersonsID


-- Delete PendingPersCoverage
DELETE	PPC
FROM 	PendingPersCoverage AS PPC
WHERE 	PersonsID = @intPersonsID


-- Delete PendingPersCoverageHistory
DELETE	PPCH
FROM 	PendingPersCoverageHistory AS PPCH
WHERE 	PersonsID = @intPersonsID


-- Delete PersonCoverage 
DELETE	PC
FROM 	PersonCoverage AS PC
WHERE 	PersonsID = @intPersonsID


-- Delete PersonCoverageHistory
DELETE	PCH
FROM 	PersonCoverageHistory AS PCH
WHERE 	PersonsID = @intPersonsID


-- Delete EventTracker
DELETE	ET
FROM	EventTracker AS ET
WHERE 	PersonsID = @intPersonsID


-- Delete PersonDependentCobraCoverage
DELETE	PDCC
FROM	PersonDependentCobraCoverage AS PDCC
WHERE 	PersonsID = @intPersonsID


-- Delete PersonProfileProcessing
DELETE	PPP
FROM	PersonProfileProcessing AS PPP
WHERE 	PersonsID = @intPersonsID


-- Delete RejectedAppPersonCoverage
DELETE	RAPC
FROM	RejectedAppPersonCoverage AS RAPC
WHERE 	PersonsID = @intPersonsID


-- Delete RejectedAppPersonCoverageHistory
DELETE	RAPCH
FROM	RejectedAppPersonCoverageHistory AS RAPCH
WHERE 	PersonsID = @intPersonsID


-- Delete RejectedNYPendingPersCoverage
DELETE	RNYPPC
FROM	RejectedNYPendingPersCoverage AS RNYPPC
WHERE 	PersonsID = @intPersonsID


-- Delete RejectedPendingPersCoverage
DELETE	RPPC
FROM	RejectedPendingPersCoverage AS RPPC
WHERE 	PersonsID = @intPersonsID


-- Delete PersonCOBCoverage
DELETE	COB
FROM 	PersonCOBCoverage AS COB
WHERE 	PersonsID = @intPersonsID


-- Delete PersonCOBCoverageHistory
DELETE	COBH
FROM 	PersonCOBCoverageHistory AS COBH
WHERE 	PersonsID = @intPersonsID


-- Delete Cost Processing Table
DELETE	CP
FROM	CostProcessing CP
WHERE 	PersonsID = @intPersonsID

-- Delete PersonInfoValue
DELETE	IV
FROM 	PersonInfoValue AS IV
WHERE 	PersonsID = @intPersonsID


-- Delete PersonInfoValueHistory
DELETE	IVH
FROM 	PersonInfoValueHistory AS IVH
WHERE 	PersonsID = @intPersonsID


-- Delete PersonOrgDateValue
DELETE	ODV
FROM 	PersonOrgDateValue AS ODV
WHERE 	PersonsID = @intPersonsID


-- Delete PersonOrgDateValueHistory
DELETE	ODVH
FROM 	PersonOrgDateValueHistory AS ODVH
WHERE 	PersonsID = @intPersonsID


-- Delete PersonOrgValue
DELETE	OV
FROM 	PersonOrgValue AS OV
WHERE 	PersonsID = @intPersonsID


-- Delete PersonOrgValueHistory
DELETE	OVH
FROM 	PersonOrgValueHistory AS OVH
WHERE 	PersonsID = @intPersonsID


-- Delete PersonSalaryIllustration
DELETE	SI
FROM 	PersonSalaryIllustration AS SI
WHERE 	PersonsID = @intPersonsID


-- Delete PersonSalaryIllustrationHistory
DELETE	SIH
FROM 	PersonSalaryIllustrationHistory AS SIH
WHERE 	PersonsID = @intPersonsID


-- Delete PersonSalaryValue
DELETE	SV
FROM 	PersonSalaryValue AS SV
WHERE 	PersonsID = @intPersonsID


-- Delete PersonSalaryValueHistory
DELETE	SVH
FROM 	PersonSalaryValueHistory AS SVH
WHERE 	PersonsID = @intPersonsID


-- Delete EmailRequests
DELETE	ER
FROM 	EmailRequests AS ER 
WHERE 	PersonsID = @intPersonsID


-- Delete EmailRequestsHistory
DELETE	ERH
FROM 	EmailRequestsHistory AS ERH 
WHERE 	PersonsID = @intPersonsID


-- Delete Persons
DELETE	P
FROM 	Persons AS P
WHERE 	PersonsID = @intPersonsID


-- Delete PersonsHistory
DELETE	PH
FROM 	PersonsHistory AS PH
WHERE 	PersonsID = @intPersonsID


-- Check for orphan records
SELECT	COUNT(P.PersonsID) AS 'Total Persons'
FROM 	Persons AS P
WHERE 	PersonsID = @intPersonsID


SELECT	COUNT(COB.PersonsID) AS 'Total PersonCOBCoverage'
FROM 	PersonCOBCoverage AS COB
WHERE 	PersonsID = @intPersonsID


SELECT	COUNT(IV.PersonsID) AS 'Total PersonInfoValue'
FROM 	PersonInfoValue AS IV
WHERE 	PersonsID = @intPersonsID


SELECT	COUNT(ODV.PersonsID) AS 'Total PersonOrgDateValue'
FROM 	PersonOrgDateValue AS ODV
WHERE 	PersonsID = @intPersonsID


SELECT	COUNT(OV.PersonsID) AS 'Total PersonOrgValue'
FROM 	PersonOrgValue AS OV
WHERE 	PersonsID = @intPersonsID


SELECT	COUNT(SI.PersonsID) AS 'Total PersonSalaryIllustration'
FROM 	PersonSalaryIllustration AS SI
WHERE 	PersonsID = @intPersonsID


SELECT	COUNT(SV.PersonsID) AS 'Total PersonSalaryValue'
FROM 	PersonSalaryValue AS SV
WHERE 	PersonsID = @intPersonsID


SELECT	COUNT(PC.PersonsID) AS 'Total PersonCoverage'
FROM 	PersonCoverage AS PC
WHERE 	PersonsID = @intPersonsID


SELECT	COUNT(APC.PersonsID) AS 'Total AppPersonCoverage'
FROM 	AppPersonCoverage AS APC
WHERE 	PersonsID = @intPersonsID


SELECT	COUNT(PPC.PersonsID) AS 'Total PendingPersonCoverage'
FROM 	PendingPersCoverage AS PPC
WHERE 	PersonsID = @intPersonsID


SELECT	COUNT(D.DependentsID) AS 'Total Dependents'
FROM	Dependents AS D 
WHERE 	PersonsID = @intPersonsID


SELECT	COUNT(DAI.DependentsID) AS 'Total DependentsAdditionalInfo'
FROM	Dependents AS D 
			INNER JOIN DependentsAdditionalInfo AS DAI ON DAI.DependentsID = D.DependentsID
WHERE 	PersonsID = @intPersonsID


SELECT	COUNT(ADC.DependentsID) AS 'Total AppDependentCoverage'
FROM	Dependents AS D 
			INNER JOIN AppDependentCoverage AS ADC ON ADC.DependentsID = D.DependentsID
WHERE 	PersonsID = @intPersonsID


SELECT	COUNT(DC.DependentsID) AS 'Total DependentCoverage'
FROM	Dependents AS D
			INNER JOIN DependentCoverage AS DC ON DC.DependentsID = D.DependentsID
WHERE 	PersonsID = @intPersonsID


SELECT	COUNT(BCP.DependentsID) AS 'Total BeneficiaryCoveragePercents'
FROM 	BeneficiaryCoveragePercents AS BCP
WHERE 	PersonsID = @intPersonsID
