-- LAST MODIFIED on Feb, 5th 2007 by Richard W Collins


-- Delete data from Campus for Client (EmployersID = @iEmpID)
-- Run this on Campus Database ONLY

-- !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
--	WARNING WARNING WARNING WARNING WARNING WARNING WARNING WARNING 

-- !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
--	WARNING WARNING WARNING WARNING WARNING WARNING WARNING WARNING 
-- !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!


-- RUN THIS FIRST TO ENSURE YOU ARE ON THE CORRECT CLIENT


SET NOCOUNT ON

DECLARE @vcEmpKey varchar(30)

SET @vcEmpKey = '41'	-- FBO Walker

select	*
from	employers
where	employerkey = @vcEmpKey




-- !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
--	WARNING WARNING WARNING WARNING WARNING WARNING WARNING WARNING 

-- !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
--	WARNING WARNING WARNING WARNING WARNING WARNING WARNING WARNING 
-- !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!

-- !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
--	RUN ONLY ON THE APPROPRIATE CAMPUS DATABASE
--  DOUBLE CHECK TO ENSURE YOU DO NOT RUN THIS IN THE WRONG ENVIROMENT
--  (RELEASE TEST, PRODUCTION)
-- !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!





-- Delete logon information
DELETE
FROM 	Campus_Inc..logon  
WHERE 	LogonID in  
(
SELECT 	LogonID 
FROM 	Persons AS P
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND	EL.EmployersLocationID	=	P.EmployersLocationID
WHERE 	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location
)
 

/*
DELETE
FROM 	Campus_Inc..logon 
WHERE 	LogonID NOT IN
(
SELECT	Logonid 
FROM 	Administration

UNION

SELECT 	Logonid 
FROM 	Persons
)
*/


-- Delete NextYearSalaries
DELETE	NYS
FROM	NextYearSalaries NYS
		INNER JOIN Persons 				AS P 	ON 	NYS.EmployersID 		= 	P.EmployersID
												AND	P.PersonsID 			= 	NYS.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE 	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete NextYearSalariesHistory
DELETE	NYSH
FROM	NextYearSalariesHistory NYSH
		INNER JOIN Persons 				AS P 	ON 	NYSH.EmployersID 		= 	P.EmployersID
												AND	P.PersonsID 			= 	NYSH.PersonsID
		INNER JOIN Employers 			AS E	ON 	E.EmployersID 			= 	P.EmployersID
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE 	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete NextYearDependentCoverage
DELETE	NYDC
FROM	NextYearPersonCoverage AS NYPC
		INNER JOIN Persons 						AS P 	ON 	NYPC.EmployersID 		= 	P.EmployersID
														AND P.PersonsID 			= 	NYPC.PersonsID
		INNER JOIN Employers 					AS E	ON 	E.EmployersID 			= 	P.EmployersID
		INNER JOIN EmployersLocation 			AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
														AND EL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN NextYearDependentCoverage 	AS NYDC ON 	NYDC.EmployersID 		= 	NYPC.EmployersID
														AND	NYDC.PersonsCoverageID 	= 	NYPC.PersonsCoverageID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete NextYearDependentCoverageHistory
DELETE	NYDCH
FROM	NextYearDependentCoverageHistory NYDCH
		INNER JOIN Dependents 			AS D 	ON 	NYDCH.EmployersID 		= 	D.EmployersID
												AND D.DependentsID 			= 	NYDCH.DependentsID
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	D.EmployersID
												AND	P.PersonsID 			= 	D.PersonsID
		INNER JOIN Employers 			AS E	ON 	E.EmployersID 			= 	P.EmployersID
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete RejectedAppDependentCoverage
DELETE	RADC
FROM	Persons AS P
		INNER JOIN Employers 					AS E 	ON 	E.EmployersID 			= 	P.EmployersID
		INNER JOIN EmployersLocation 			AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
														AND EL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN Dependents 					AS D 	ON 	D.EmployersID 			= 	P.EmployersID
														AND	D.PersonsID 			= 	P.PersonsID
		INNER JOIN RejectedAppDependentCoverage AS RADC ON 	RADC.EmployersID 		= 	D.EmployersID
														AND	RADC.DependentsID 		= 	D.DependentsID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete RejectedAppDependentCoverageHistory
DELETE	RADCH
FROM	Persons AS P
		INNER JOIN Employers 							AS E 		ON 	E.EmployersID 			= 	P.EmployersID
		INNER JOIN EmployersLocation 					AS EL		ON 	EL.EmployersID 			= 	P.EmployersID
																	AND EL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN Dependents 							AS D 		ON 	D.EmployersID 			= 	P.EmployersID
																	AND	D.PersonsID 			= 	P.PersonsID
		INNER JOIN RejectedAppDependentCoverageHistory 	AS RADCH 	ON 	RADCH.EmployersID 		= 	D.EmployersID
																	AND	RADCH.DependentsID 		= 	D.DependentsID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete AppDependentCoverage
DELETE	ADC
FROM	AppDependentCoverage ADC
		INNER JOIN Dependents 			AS D 	ON 	D.EmployersID			= 	ADC.EmployersID
												AND	D.DependentsID 			= 	ADC.DependentsID
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	D.EmployersID
												AND	D.PersonsID 			= 	P.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete AppDependentCoverageHistory
DELETE	ADCH
FROM	AppDependentCoverageHistory ADCH
		INNER JOIN Dependents 			AS D 	ON 	D.EmployersID 			= 	ADCH.EmployersID
												AND	D.DependentsID 			= 	ADCH.DependentsID
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	D.EmployersID
												AND	D.PersonsID 			= 	P.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete DependentCoverage
DELETE	DC
FROM	DependentCoverage DC
		INNER JOIN Dependents 			AS D 	ON 	D.EmployersID 			= 	DC.EmployersID
												AND	D.DependentsID 			= 	DC.DependentsID
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	D.EmployersID
												AND	D.PersonsID 			= 	P.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete DependentCoverageHistory
DELETE	DCH
FROM	DependentCoverageHistory DCH
		INNER JOIN Dependents 			AS D 	ON 	D.EmployersID 			= 	DCH.EmployersID
												AND	D.DependentsID 			= 	DCH.DependentsID
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	D.EmployersID
												AND	D.PersonsID 			= 	P.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete NextYearBenCvgPer
DELETE	NYBCP
FROM	NextYearBenCvgPer NYBCP
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	NYBCP.EmployersID
												AND	P.PersonsID 			= 	NYBCP.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete NextYearBenCvgPerHistory
DELETE	NYBCPH
FROM	NextYearBenCvgPerHistory NYBCPH
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	NYBCPH.EmployersID
												AND	P.PersonsID 			= 	NYBCPH.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete BeneficiaryCoveragePercents
DELETE	BCP
FROM	BeneficiaryCoveragePercents BCP
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	BCP.EmployersID
												AND	P.PersonsID 			= 	BCP.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete BeneficiaryCoveragePercentsHistory
DELETE	BCPH
FROM	BeneficiaryCoveragePercentsHistory BCPH
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	BCPH.EmployersID
												AND	P.PersonsID 			= 	BCPH.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete DependentsAdditionalInfo
DELETE	DAI
FROM	Dependents D
		INNER JOIN Persons 					AS P 	ON 	P.EmployersID 			= 	D.EmployersID
													AND	P.PersonsID 			= 	D.PersonsID
		INNER JOIN Employers 				AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 		AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
													AND EL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN DependentsAdditionalInfo AS DAI 	ON 	DAI.EmployersID 		= 	D.EmployersID
													AND	DAI.DependentsID 		= 	D.DependentsID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location

-- Delete Dependents
DELETE	D
FROM	Dependents D
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	D.EmployersID
												AND	P.PersonsID 			= 	D.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete DependentsHistory
DELETE	DH
FROM	DependentsHistory DH
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	DH.EmployersID
												AND	P.PersonsID 			= 	DH.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete NextYearPersonCoverage 
DELETE 	NYPC
FROM 	NextYearPersonCoverage AS NYPC
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	NYPC.EmployersID
												AND	P.PersonsID 			= 	NYPC.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete NextYearPersonCoverageHistory
DELETE 	NYPCH
FROM 	NextYearPersonCoverageHistory AS NYPCH
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	NYPCH.EmployersID
												AND	P.PersonsID 			= 	NYPCH.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- PendingPersLevelCoverage
DELETE 	APC
FROM 	PendingPersLevelCoverage AS APC
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	APC.EmployersID
												AND	P.PersonsID 			= 	APC.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- PendingPersLevelCoverageHistory
DELETE 	APC
FROM 	PendingPersLevelCoverageHistory AS APC
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	APC.EmployersID
												AND	P.PersonsID 			= 	APC.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- AppPersonsLevelCoverage
DELETE 	APC
FROM 	AppPersonsLevelCoverage AS APC
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	APC.EmployersID
												AND	P.PersonsID 			= 	APC.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- AppPersonsLevelCoverageHistory
DELETE 	APC
FROM 	AppPersonsLevelCoverageHistory AS APC
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	APC.EmployersID
												AND	P.PersonsID 			= 	APC.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- RejectedPersonsLevelCoverage
DELETE	RPLC
FROM	RejectedPersonsLevelCoverage RPLC
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	RPLC.EmployersID
												AND	P.PersonsID 			= 	RPLC.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location
	
	
-- RejectedPersonsLevelCoverageHistory
DELETE	RPLC
FROM	RejectedPersonsLevelCoverageHistory RPLC
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	RPLC.EmployersID
												AND	P.PersonsID 			= 	RPLC.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location
	


-- PersonsLevelCoverage
DELETE 	APC
FROM 	PersonsLevelCoverage AS APC
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	APC.EmployersID
												AND	P.PersonsID 			= 	APC.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- PersonsLevelCoverageHistory
DELETE 	APC
FROM 	PersonsLevelCoverageHistory AS APC
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	APC.EmployersID
												AND	P.PersonsID 			= 	APC.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete AppPersonCoverage 
DELETE 	APC
FROM 	AppPersonCoverage AS APC
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	APC.EmployersID
												AND	P.PersonsID 			= 	APC.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete AppPersonCoverageHistory
DELETE 	APCH
FROM 	AppPersonCoverageHistory AS APCH
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	APCH.EmployersID
												AND	P.PersonsID 			= 	APCH.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete NextYearPendingPersCoverage
DELETE	NYPPC
FROM 	NextYearPendingPersCoverage AS NYPPC
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	NYPPC.EmployersID
												AND	P.PersonsID 			= 	NYPPC.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete NextYearPendingPersCoverageHistory
DELETE	NYPPCH
FROM 	NextYearPendingPersCoverageHistory AS NYPPCH
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			=	NYPPCH.EmployersID
												AND	P.PersonsID 			= 	NYPPCH.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PendingPersCoverage
DELETE	PPC
FROM 	PendingPersCoverage AS PPC
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	PPC.EmployersID
												AND	P.PersonsID 			= 	PPC.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PendingPersCoverageHistory
DELETE	PPCH
FROM 	PendingPersCoverageHistory AS PPCH
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	PPCH.EmployersID
												AND	P.PersonsID 			= 	PPCH.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonCoverage 
DELETE	PC
FROM 	PersonCoverage AS PC
		INNER JOIN Persons 				AS P 	ON 	P.[EmployersID]			=	PC.[EmployersID]
												AND	P.PersonsID 			= 	PC.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonCoverageHistory
DELETE	PCH
FROM 	PersonCoverageHistory AS PCH
		INNER JOIN Persons 				AS P 	ON 	P.[EmployersID]			=	PCH.[EmployersID]
												AND	P.PersonsID 			= 	PCH.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete EventTracker
DELETE	ET
FROM	EventTracker AS ET
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	ET.EmployersID
												AND	P.PersonsID 			= 	ET.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonDependentCobraCoverage
DELETE	PDCC
FROM	PersonDependentCobraCoverage AS PDCC
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	PDCC.EmployersID
												AND	P.PersonsID 			= 	PDCC.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonProfileProcessing
DELETE	PPP
FROM	PersonProfileProcessing AS PPP
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	PPP.EmployersID
												AND	P.PersonsID 			= 	PPP.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete RejectedAppPersonCoverage
DELETE	RAPC
FROM	RejectedAppPersonCoverage AS RAPC
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	RAPC.EmployersID
												AND	P.PersonsID 			= 	RAPC.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete RejectedAppPersonCoverageHistory
DELETE	RAPCH
FROM	RejectedAppPersonCoverageHistory AS RAPCH
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	RAPCH.EmployersID
												AND	P.PersonsID 			= 	RAPCH.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete RejectedNYPendingPersCoverage
DELETE	RNYPPC
FROM	RejectedNYPendingPersCoverage AS RNYPPC
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	RNYPPC.EmployersID
												AND	P.PersonsID 			= 	RNYPPC.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete RejectedPendingPersCoverage
DELETE	RPPC
FROM	RejectedPendingPersCoverage AS RPPC
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	RPPC.EmployersID
												AND	P.PersonsID 			= 	RPPC.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete DependentCOBCoverage
DELETE	COB
FROM 	DependentCOBCoverage AS COB
		INNER JOIN Persons 				AS P 	ON 	P.PersonsID 			= 	COB.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete DependentCOBCoverageHistory
DELETE	COBH
FROM 	DependentCOBCoverageHistory AS COBH
		INNER JOIN Persons 				AS P 	ON 	P.PersonsID 			= 	COBH.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonCOBCoverage
DELETE	COB
FROM 	PersonCOBCoverage AS COB
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	COB.EmployersID
												AND	P.PersonsID 			= 	COB.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonCOBCoverageHistory
DELETE	COBH
FROM 	PersonCOBCoverageHistory AS COBH
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	COBH.EmployersID
												AND	P.PersonsID 			= 	COBH.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete Cost Processing Table
DELETE	CP
FROM	CostProcessing CP
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	CP.EmployersID
												AND	P.PersonsID 			= 	CP.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonInfoValue
DELETE	IV
FROM 	PersonInfoValue AS IV
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	IV.EmployersID
												AND	P.PersonsID 			= 	IV.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonInfoValueHistory
DELETE	IVH
FROM 	PersonInfoValueHistory AS IVH
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	IVH.EmployersID
												AND	P.PersonsID 			= 	IVH.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonOrgDateValue
DELETE	ODV
FROM 	PersonOrgDateValue AS ODV
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	ODV.EmployersID
												AND	P.PersonsID 			= 	ODV.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonOrgDateValueHistory
DELETE	ODVH
FROM 	PersonOrgDateValueHistory AS ODVH
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	ODVH.EmployersID
												AND	P.PersonsID 			= 	ODVH.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonOrgValue
DELETE	OV
FROM 	PersonOrgValue AS OV
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	OV.EmployersID
												AND	P.PersonsID 			= 	OV.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonOrgValueHistory
DELETE	OVH
FROM 	PersonOrgValueHistory AS OVH
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	OVH.EmployersID
												AND	P.PersonsID 			= 	OVH.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonSalaryIllustration
DELETE	SI
FROM 	PersonSalaryIllustration AS SI
		INNER JOIN Persons 				AS P 	ON	P.EmployersID 			= 	SI.EmployersID
												AND	P.PersonsID 			= 	SI.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonSalaryIllustrationHistory
DELETE	SIH
FROM 	PersonSalaryIllustrationHistory AS SIH
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	SIH.EmployersID
												AND	P.PersonsID 			= 	SIH.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonSalaryValue
DELETE	SV
FROM 	PersonSalaryValue AS SV
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	SV.EmployersID
												AND	P.EmployersID 			= 	SV.EmployersID
												AND	P.PersonsID 			= 	SV.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonSalaryValueHistory
DELETE	SVH
FROM 	PersonSalaryValueHistory AS SVH
		INNER JOIN Persons 				AS P 	ON 	P.EmployersID 			= 	SVH.EmployersID
												AND	P.PersonsID 			= 	SVH.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete EmailRequests
DELETE	ER
FROM 	Persons AS P
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN EmailRequests AS ER ON ER.PersonsID = P.PersonsID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete EmailRequestsHistory
DELETE	ERH
FROM 	Persons AS P
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID			
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN EmailRequestsHistory AS ERH ON ERH.PersonsID = P.PersonsID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonAdditionalInfo
DELETE	PAI
FROM 	PersonAdditionalInfo AS PAI
		INNER JOIN Persons				AS P	ON	P.EmployersID 			= 	PAI.EmployersID
												AND	P.PersonsID				=	PAI.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonAdditionalInfoHistory
DELETE	PAIH
FROM 	PersonAdditionalInfoHistory AS PAIH
		INNER JOIN Persons				AS P	ON	P.EmployersID 			= 	PAIH.EmployersID
												AND	P.PersonsID				=	PAIH.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonsComment
DELETE PC
FROM	PersonsComment AS PC
		INNER JOIN Persons	P			ON	P.PersonsID				=	PC.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
							AND EL.EmployersLocationID 	= 	P.EmployersLocationID
Where E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonsCommentHistory
DELETE PCH
FROM	PersonsCommentHistory AS PCH
		INNER JOIN Persons	P			ON	P.PersonsID				=	PCH.PersonsID
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	P.EmployersID
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
							AND EL.EmployersLocationID 	= 	P.EmployersLocationID
Where E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0	


-- Delete Persons
DELETE	P
FROM 	Persons AS P
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID			= 	P.EmployersID
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
												AND EL.EmployersLocationID 	= 	P.EmployersLocationID
WHERE	E.EmployerKey = @vcEmpKey
AND		EL.LocationFlag = 0					-- Non Test Location


-- Delete PersonsHistory
DELETE	PH
FROM 	PersonsHistory AS PH
		INNER JOIN Employers 			AS E 	ON 	E.EmployersID 			= 	PH.EmployersID
		INNER JOIN EmployersLocation 	AS EL	ON 	EL.EmployersID 			= 	PH.EmployersID
												AND EL.EmployersLocationID 	= 	PH.EmployersLocationID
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
