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

SET @vcEmpKey = '60'	-- Related Partners

select	*
from	employers
where	employerkey = @vcEmpKey

-- Delete logon information
DELETE
FROM 	V55_Campus_Inc..logon  
WHERE 	Logonid in  
(
SELECT 	LogonID 
FROM 	Persons AS P
			INNER JOIN Employers 			AS E 	ON E.EmployersID = P.EmployersID
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location
)
 

DELETE
FROM 	V55_Campus_Inc..logon 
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
			INNER JOIN Persons 				AS P 	ON P.PersonsID = NYS.PersonsID
			INNER JOIN Employers 			AS E 	ON E.EmployersID = P.EmployersID
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete NextYearSalariesHistory
DELETE	NYSH
FROM	NextYearSalariesHistory NYSH
			INNER JOIN Persons 				AS P 	ON P.PersonsID = NYSH.PersonsID
			INNER JOIN Employers 			AS E	ON E.EmployersID = P.EmployersID
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete NextYearDependentCoverage
DELETE	NYDC
FROM	NextYearPersonCoverage AS NYPC
			INNER JOIN Persons 				AS P 	ON P.PersonsID = NYPC.PersonsID
			INNER JOIN Employers 			AS E	ON E.EmployersID = P.EmployersID
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN NextYearDependentCoverage AS NYDC 
				ON NYDC.PersonsCoverageID = NYPC.PersonsCoverageID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete NextYearDependentCoverageHistory
DELETE	NYDCH
FROM	NextYearDependentCoverageHistory NYDCH
			INNER JOIN Dependents AS D ON D.DependentsID = NYDCH.DependentsID
			INNER JOIN Persons 				AS P 	ON P.PersonsID = D.PersonsID
			INNER JOIN Employers 			AS E	ON E.EmployersID = P.EmployersID
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete RejectedAppDependentCoverage
DELETE	RADC
FROM	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN Dependents AS D ON D.PersonsID = P.PersonsID
			INNER JOIN RejectedAppDependentCoverage AS RADC ON RADC.DependentsID = D.DependentsID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete RejectedAppDependentCoverageHistory
DELETE	RADCH
FROM	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN Dependents AS D ON D.PersonsID = P.PersonsID
			INNER JOIN RejectedAppDependentCoverageHistory AS RADCH ON RADCH.DependentsID = D.DependentsID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete AppDependentCoverage
DELETE	ADC
FROM	AppDependentCoverage ADC
			INNER JOIN Dependents AS D ON D.DependentsID = ADC.DependentsID
			INNER JOIN Persons AS P ON D.PersonsID = P.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete AppDependentCoverageHistory
DELETE	ADCH
FROM	AppDependentCoverageHistory ADCH
			INNER JOIN Dependents AS D ON D.DependentsID = ADCH.DependentsID
			INNER JOIN Persons AS P ON D.PersonsID = P.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete DependentCoverage
DELETE	DC
FROM	DependentCoverage DC
			INNER JOIN Dependents AS D ON D.DependentsID = DC.DependentsID
			INNER JOIN Persons AS P ON D.PersonsID = P.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete DependentCoverageHistory
DELETE	DCH
FROM	DependentCoverageHistory DCH
			INNER JOIN Dependents AS D ON D.DependentsID = DCH.DependentsID
			INNER JOIN Persons AS P ON D.PersonsID = P.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete NextYearBenCvgPer
DELETE	NYBCP
FROM	NextYearBenCvgPer NYBCP
			INNER JOIN Persons AS P ON P.PersonsID = NYBCP.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete NextYearBenCvgPerHistory
DELETE	NYBCPH
FROM	NextYearBenCvgPerHistory NYBCPH
			INNER JOIN Persons AS P ON P.PersonsID = NYBCPH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete BeneficiaryCoveragePercents
DELETE	BCP
FROM	BeneficiaryCoveragePercents BCP
			INNER JOIN Persons AS P ON P.PersonsID = BCP.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete BeneficiaryCoveragePercentsHistory
DELETE	BCPH
FROM	BeneficiaryCoveragePercentsHistory BCPH
			INNER JOIN Persons AS P ON P.PersonsID = BCPH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete DependentsAdditionalInfo
DELETE	DAI
FROM	Dependents D
			INNER JOIN Persons AS P ON P.PersonsID = D.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN DependentsAdditionalInfo AS DAI ON DAI.DependentsID = D.DependentsID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location

-- Delete Dependents
DELETE	D
FROM	Dependents D
			INNER JOIN Persons AS P ON P.PersonsID = D.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete DependentsHistory
DELETE	DH
FROM	DependentsHistory DH
			INNER JOIN Persons AS P ON P.PersonsID = DH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete NextYearPersonCoverage 
DELETE 	NYPC
FROM 	NextYearPersonCoverage AS NYPC
			INNER JOIN Persons AS P ON P.PersonsID = NYPC.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete NextYearPersonCoverageHistory
DELETE 	NYPCH
FROM 	NextYearPersonCoverageHistory AS NYPCH
			INNER JOIN Persons AS P ON P.PersonsID = NYPCH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete AppPersonCoverage 
DELETE 	APC
FROM 	AppPersonCoverage AS APC
			INNER JOIN Persons AS P ON P.PersonsID = APC.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete AppPersonCoverageHistory
DELETE 	APCH
FROM 	AppPersonCoverageHistory AS APCH
			INNER JOIN Persons AS P ON P.PersonsID = APCH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete NextYearPendingPersCoverage
DELETE	NYPPC
FROM 	NextYearPendingPersCoverage AS NYPPC
			INNER JOIN Persons AS P ON P.PersonsID = NYPPC.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete NextYearPendingPersCoverageHistory
DELETE	NYPPCH
FROM 	NextYearPendingPersCoverageHistory AS NYPPCH
			INNER JOIN Persons AS P ON P.PersonsID = NYPPCH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PendingPersCoverage
DELETE	PPC
FROM 	PendingPersCoverage AS PPC
			INNER JOIN Persons AS P ON P.PersonsID = PPC.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PendingPersCoverageHistory
DELETE	PPCH
FROM 	PendingPersCoverageHistory AS PPCH
			INNER JOIN Persons AS P ON P.PersonsID = PPCH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonCoverage 
DELETE	PC
FROM 	PersonCoverage AS PC
			INNER JOIN Persons AS P ON P.PersonsID = PC.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonCoverageHistory
DELETE	PCH
FROM 	PersonCoverageHistory AS PCH
			INNER JOIN Persons AS P ON P.PersonsID = PCH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete EventTracker
DELETE	ET
FROM	EventTracker AS ET
			INNER JOIN Persons AS P ON P.PersonsID = ET.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonDependentCobraCoverage
DELETE	PDCC
FROM	PersonDependentCobraCoverage AS PDCC
			INNER JOIN Persons AS P ON P.PersonsID = PDCC.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonProfileProcessing
DELETE	PPP
FROM	PersonProfileProcessing AS PPP
			INNER JOIN Persons AS P ON P.PersonsID = PPP.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete RejectedAppPersonCoverage
DELETE	RAPC
FROM	RejectedAppPersonCoverage AS RAPC
			INNER JOIN Persons AS P ON P.PersonsID = RAPC.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete RejectedAppPersonCoverageHistory
DELETE	RAPCH
FROM	RejectedAppPersonCoverageHistory AS RAPCH
			INNER JOIN Persons AS P ON P.PersonsID = RAPCH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete RejectedNYPendingPersCoverage
DELETE	RNYPPC
FROM	RejectedNYPendingPersCoverage AS RNYPPC
			INNER JOIN Persons AS P ON P.PersonsID = RNYPPC.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete RejectedPendingPersCoverage
DELETE	RPPC
FROM	RejectedPendingPersCoverage AS RPPC
			INNER JOIN Persons AS P ON P.PersonsID = RPPC.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete DependentCOBCoverage
DELETE	COB
FROM 	DependentCOBCoverage AS COB
			INNER JOIN Persons AS P ON P.PersonsID = COB.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete DependentCOBCoverageHistory
DELETE	COBH
FROM 	DependentCOBCoverageHistory AS COBH
			INNER JOIN Persons AS P ON P.PersonsID = COBH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonCOBCoverage
DELETE	COB
FROM 	PersonCOBCoverage AS COB
			INNER JOIN Persons AS P ON P.PersonsID = COB.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonCOBCoverageHistory
DELETE	COBH
FROM 	PersonCOBCoverageHistory AS COBH
			INNER JOIN Persons AS P ON P.PersonsID = COBH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete Cost Processing Table
DELETE	CP
FROM	CostProcessing CP
			INNER JOIN Persons AS P ON P.PersonsID = CP.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location

-- Delete PersonInfoValue
DELETE	IV
FROM 	PersonInfoValue AS IV
			INNER JOIN Persons AS P ON P.PersonsID = IV.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonInfoValueHistory
DELETE	IVH
FROM 	PersonInfoValueHistory AS IVH
			INNER JOIN Persons AS P ON P.PersonsID = IVH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonOrgDateValue
DELETE	ODV
FROM 	PersonOrgDateValue AS ODV
			INNER JOIN Persons AS P ON P.PersonsID = ODV.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonOrgDateValueHistory
DELETE	ODVH
FROM 	PersonOrgDateValueHistory AS ODVH
			INNER JOIN Persons AS P ON P.PersonsID = ODVH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonOrgValue
DELETE	OV
FROM 	PersonOrgValue AS OV
			INNER JOIN Persons AS P ON P.PersonsID = OV.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonOrgValueHistory
DELETE	OVH
FROM 	PersonOrgValueHistory AS OVH
			INNER JOIN Persons AS P ON P.PersonsID = OVH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonSalaryIllustration
DELETE	SI
FROM 	PersonSalaryIllustration AS SI
			INNER JOIN Persons AS P ON P.PersonsID = SI.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonSalaryIllustrationHistory
DELETE	SIH
FROM 	PersonSalaryIllustrationHistory AS SIH
			INNER JOIN Persons AS P ON P.PersonsID = SIH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonSalaryValue
DELETE	SV
FROM 	PersonSalaryValue AS SV
			INNER JOIN Persons AS P ON P.PersonsID = SV.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonSalaryValueHistory
DELETE	SVH
FROM 	PersonSalaryValueHistory AS SVH
			INNER JOIN Persons AS P ON P.PersonsID = SVH.PersonsID
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete EmailRequests
DELETE	ER
FROM 	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN EmailRequests AS ER ON ER.PersonsID = P.PersonsID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete EmailRequestsHistory
DELETE	ERH
FROM 	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID			
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN EmailRequestsHistory AS ERH ON ERH.PersonsID = P.PersonsID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonAdditionalInfo
DELETE	P
FROM 	PersonAdditionalInfo AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonAdditionalInfoHistory
DELETE	P
FROM 	PersonAdditionalInfoHistory AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete Persons
DELETE	P
FROM 	Persons AS P
			INNER JOIN Employers AS E ON E.EmployersID = P.EmployersID
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = P.EmployersID
													AND EL.EmployersLocationID = P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonsHistory
DELETE	PH
FROM 	PersonsHistory AS PH
			INNER JOIN Employers AS E ON E.EmployersID = PH.EmployersID
			INNER JOIN EmployersLocation 	AS EL	ON EL.EmployersID = PH.EmployersID
													AND EL.EmployersLocationID = PH.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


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
