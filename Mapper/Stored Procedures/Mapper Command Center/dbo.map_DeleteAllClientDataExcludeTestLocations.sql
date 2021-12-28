SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ExecBusinessRule    Script Date: 4/5/2002 10:25:40 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[map_DeleteAllClientDataExcludeTestLocations]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_DeleteAllClientDataExcludeTestLocations]
GO


CREATE procedure [dbo].[map_DeleteAllClientDataExcludeTestLocations]
						(	
						@intEmployersID int,
						@intRecordsDeleted int=0 output,
						@intPersonsDeleted int=0 output
				  		)

AS

DECLARE	@intError	int
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)


-- Initialize the counter
set @intRecordsDeleted = 0 



-- Delete logon information
-- Delete logon information
DELETE
FROM 	V60_Campus_Inc..logon  
WHERE 	Logonid in  
(
	SELECT 	LogonID 
	FROM 	Persons AS P
	INNER JOIN EmployersLocation AS EL	
		ON EL.EmployersID = P.EmployersID
		AND EL.EmployersLocationID = P.EmployersLocationID
	WHERE 	P.EmployersID = @intEmployersID
	AND	EL.LocationFlag = 0
)
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount

DELETE
FROM 	V60_Campus_Inc..logon 
WHERE 	LogonID NOT IN
(
	SELECT	Logonid 
	FROM 	Administration
	UNION
	SELECT 	Logonid 
	FROM 	Persons
)
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount



-- Delete NextYearSalaries
DELETE	NYS
FROM	NextYearSalaries NYS
INNER JOIN Persons P
	ON NYS.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete NextYearSalariesHistory
DELETE	NYSH
FROM	NextYearSalariesHistory NYSH
INNER JOIN Persons P
	ON NYSH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete NextYearDependentCoverage
DELETE	NYDC
FROM	NextYearDependentCoverage 	AS NYDC
INNER JOIN Dependents 			AS D 
	ON D.DependentsID = NYDC.DependentsID
	AND D.EmployersID = NYDC.EmployersID
INNER JOIN Persons P
	ON D.PersonsID = P.PersonsID
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete NextYearDependentCoverageHistory
DELETE	NYDCH
FROM	NextYearDependentCoverageHistory 	AS NYDCH
INNER JOIN Dependents 				AS D 
	ON D.DependentsID = NYDCH.DependentsID
	AND D.EmployersID = NYDCH.EmployersID
INNER JOIN Persons P
	ON D.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete RejectedAppDependentCoverage
DELETE	RADC
FROM	Persons AS P
INNER JOIN Dependents 				AS D 	
	ON D.EmployersID = P.EmployersID
	AND D.PersonsID = P.PersonsID
INNER JOIN RejectedAppDependentCoverage 	AS RADC 
	ON RADC.EmployersID = D.EmployersID
	AND RADC.DependentsID = D.DependentsID
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete RejectedAppDependentCoverageHistory
DELETE	RADCH
FROM	Persons AS P
INNER JOIN Dependents 				AS D 	
	ON D.EmployersID = P.EmployersID
	AND D.PersonsID = P.PersonsID
INNER JOIN RejectedAppDependentCoverageHistory 	AS RADCH 
	ON RADCH.EmployersID = D.EmployersID
	AND RADCH.DependentsID = D.DependentsID
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete AppDependentCoverage
DELETE	ADC
FROM	AppDependentCoverage ADC
INNER JOIN Dependents 	AS D 	
	ON D.DependentsID = ADC.DependentsID
	AND D.EmployersID = ADC.EmployersID
INNER JOIN Persons P
	ON P.PersonsID = D.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete AppDependentCoverageHistory
DELETE	ADCH
FROM	AppDependentCoverageHistory ADCH
INNER JOIN Dependents 	AS D
	ON D.DependentsID = ADCH.DependentsID
	AND D.EmployersID = ADCH.EmployersID
INNER JOIN Persons P
	ON P.PersonsID = D.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete DependentCoverage
DELETE	DC
FROM	DependentCoverage DC
INNER JOIN Dependents 	AS D 	
	ON D.DependentsID = DC.DependentsID
	AND D.EmployersID = DC.EmployersID
INNER JOIN Persons P
	ON D.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete DependentCoverageHistory
DELETE	DCH
FROM	DependentCoverageHistory DCH
INNER JOIN Dependents 	AS D 	
	ON D.DependentsID = DCH.DependentsID
	AND D.EmployersID = DCH.EmployersID
INNER JOIN Persons P
	ON D.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete NextYearBenCvgPer
DELETE	NYBCP
FROM	NextYearBenCvgPer NYBCP
INNER JOIN Persons P
	ON NYBCP.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete NextYearBenCvgPerHistory
DELETE	NYBCPH
FROM	NextYearBenCvgPerHistory NYBCPH
INNER JOIN Persons P
	ON NYBCPH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete BeneficiaryCoveragePercents
DELETE	BCP
FROM	BeneficiaryCoveragePercents BCP
INNER JOIN Persons P
	ON BCP.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete BeneficiaryCoveragePercentsHistory
DELETE	BCPH
FROM	BeneficiaryCoveragePercentsHistory BCPH
INNER JOIN Persons P
	ON BCPH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete DependentsAdditionalInfo
DELETE	DAI
FROM	Dependents D
INNER JOIN DependentsAdditionalInfo AS DAI 	
	ON DAI.DependentsID = D.DependentsID
	AND DAI.EmployersID = D.EmployersID
INNER JOIN Persons P
	ON D.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount

-- Delete Dependents
DELETE	D
FROM	Dependents D
INNER JOIN Persons P
	ON D.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete DependentsHistory
DELETE	DH
FROM	DependentsHistory DH
INNER JOIN Persons P
	ON DH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete NextYearPersonCoverage 
DELETE 	NYPC
FROM 	NextYearPersonCoverage AS NYPC
INNER JOIN Persons P
	ON NYPC.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete NextYearPersonCoverageHistory
DELETE 	NYPCH
FROM 	NextYearPersonCoverageHistory AS NYPCH
INNER JOIN Persons P
	ON NYPCH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete AppPersonCoverage 
DELETE 	APC
FROM 	AppPersonCoverage AS APC
INNER JOIN Persons P
	ON APC.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete AppPersonCoverageHistory
DELETE 	APCH
FROM 	AppPersonCoverageHistory AS APCH
INNER JOIN Persons P
	ON APCH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete NextYearPendingPersCoverage
DELETE	NYPPC
FROM 	NextYearPendingPersCoverage AS NYPPC
INNER JOIN Persons P
	ON NYPPC.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete NextYearPendingPersCoverageHistory
DELETE	NYPPCH
FROM 	NextYearPendingPersCoverageHistory AS NYPPCH
INNER JOIN Persons P
	ON NYPPCH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PendingPersCoverage
DELETE	PPC
FROM 	PendingPersCoverage AS PPC
INNER JOIN Persons P
	ON PPC.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PendingPersCoverageHistory
DELETE	PPCH
FROM 	PendingPersCoverageHistory AS PPCH
INNER JOIN Persons P
	ON PPCH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonCoverage 
DELETE	PC
FROM 	PersonCoverage AS PC
INNER JOIN Persons P
	ON PC.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonCoverageHistory
DELETE	PCH
FROM 	PersonCoverageHistory AS PCH
INNER JOIN Persons P
	ON PCH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete EventTracker
DELETE	ET
FROM	EventTracker AS ET
INNER JOIN Persons P
	ON ET.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonDependentCobraCoverage
DELETE	PDCC
FROM	PersonDependentCobraCoverage AS PDCC
INNER JOIN Persons P
	ON PDCC.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonProfileProcessing
DELETE	PPP
FROM	PersonProfileProcessing AS PPP
INNER JOIN Persons P
	ON PPP.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete RejectedAppPersonCoverage
DELETE	RAPC
FROM	RejectedAppPersonCoverage AS RAPC
INNER JOIN Persons P
	ON RAPC.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete RejectedAppPersonCoverageHistory
DELETE	RAPCH
FROM	RejectedAppPersonCoverageHistory AS RAPCH
INNER JOIN Persons P
	ON RAPCH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete RejectedNYPendingPersCoverage
DELETE	RNYPPC
FROM	RejectedNYPendingPersCoverage AS RNYPPC
INNER JOIN Persons P
	ON RNYPPC.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete RejectedNYPendingPersCoverageHistory
DELETE	RNYPPCH
FROM	RejectedNYPendingPersCoverageHistory AS RNYPPCH
INNER JOIN Persons P
	ON RNYPPCH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete RejectedPendingPersCoverage
DELETE	RPPC
FROM	RejectedPendingPersCoverage AS RPPC
INNER JOIN Persons P
	ON RPPC.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete RejectedPendingPersCoverageHistory
DELETE	RPPCH
FROM	RejectedPendingPersCoverageHistory AS RPPCH
INNER JOIN Persons P
	ON RPPCH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete RejectedPersonsLevelCoverage
DELETE	RPLC
FROM	RejectedPersonsLevelCoverage AS RPLC
INNER JOIN Persons P
	ON RPLC.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete RejectedPersonsLevelCoverageHistory
DELETE	RPLCH
FROM	RejectedPersonsLevelCoverageHistory AS RPLCH
INNER JOIN Persons P
	ON RPLCH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete DependentCOBCoverage
DELETE	COB
FROM 	DependentCOBCoverage AS COB
INNER JOIN Persons P
	ON COB.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete DependentCOBCoverageHistory
DELETE	COBH
FROM 	DependentCOBCoverageHistory AS COBH
INNER JOIN Persons P
	ON COBH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonCOBCoverage
DELETE	COB
FROM 	PersonCOBCoverage AS COB
INNER JOIN Persons P
	ON COB.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonCOBCoverageHistory
DELETE	COBH
FROM 	PersonCOBCoverageHistory AS COBH
INNER JOIN Persons P
	ON COBH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete Cost Processing Table
DELETE	CP
FROM	CostProcessing CP
INNER JOIN Persons P
	ON CP.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonInfoValue
DELETE	IV
FROM 	PersonInfoValue AS IV
INNER JOIN Persons P
	ON IV.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonInfoValueHistory
DELETE	IVH
FROM 	PersonInfoValueHistory AS IVH
INNER JOIN Persons P
	ON IVH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonOrgDateValue
DELETE	ODV
FROM 	PersonOrgDateValue AS ODV
INNER JOIN Persons P
	ON ODV.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonOrgDateValueHistory
DELETE	ODVH
FROM 	PersonOrgDateValueHistory AS ODVH
INNER JOIN Persons P
	ON ODVH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonOrgValue
DELETE	OV
FROM 	PersonOrgValue AS OV
INNER JOIN Persons P
	ON OV.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonOrgValueHistory
DELETE	OVH
FROM 	PersonOrgValueHistory AS OVH
INNER JOIN Persons P
	ON OVH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonSalaryIllustration
DELETE	SI
FROM 	PersonSalaryIllustration AS SI
INNER JOIN Persons P
	ON SI.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonSalaryIllustrationHistory
DELETE	SIH
FROM 	PersonSalaryIllustrationHistory AS SIH
INNER JOIN Persons P
	ON SIH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonSalaryValue
DELETE	SV
FROM 	PersonSalaryValue AS SV
INNER JOIN Persons P
	ON SV.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonSalaryValueHistory
DELETE	SVH
FROM 	PersonSalaryValueHistory AS SVH
INNER JOIN Persons P
	ON SVH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete EmailRequests
DELETE	ER
FROM 	EmailRequests AS ER
INNER JOIN Persons P
	ON ER.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete EmailRequestsHistory
DELETE	ERH
FROM 	EmailRequestsHistory AS ERH
INNER JOIN Persons P
	ON ERH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonAdditionalInfo
DELETE	PAI
FROM 	PersonAdditionalInfo AS PAI
INNER JOIN Persons P
	ON PAI.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonAdditionalInfoHistory
DELETE	PAIH
FROM 	PersonAdditionalInfoHistory AS PAIH
INNER JOIN Persons P
	ON PAIH.PersonsID = P.PersonsID 
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete Persons
DELETE	P
FROM 	Persons AS P
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = P.EmployersID
	AND EL.EmployersLocationID = P.EmployersLocationID
WHERE 	P.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intPersonsDeleted = @@rowcount
set @intRecordsDeleted = @intRecordsDeleted + @intPersonsDeleted


-- Delete PersonsHistory
DELETE	PH
FROM 	PersonsHistory AS PH
INNER JOIN EmployersLocation EL	
	ON EL.EmployersID = PH.EmployersID
	AND EL.EmployersLocationID = PH.EmployersLocationID
WHERE 	PH.EmployersID = @intEmployersID
AND	EL.LocationFlag = 0
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount





IF @@ERROR != 0
	BEGIN
	SET 	@intError = 1
	GOTO	ERRORHANDLER
	END


RETURN	1


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error - '
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN -1


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
