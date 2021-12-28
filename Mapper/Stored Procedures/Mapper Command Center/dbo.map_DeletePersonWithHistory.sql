SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ExecBusinessRule    Script Date: 4/5/2002 10:25:40 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[map_DeletePersonWithHistory]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_DeletePersonWithHistory]
GO


CREATE procedure [dbo].[map_DeletePersonWithHistory]
						(	
						@intEmployersID int,
			  			@intPersonSSN 	varchar(11),
						@intRecordsDeleted int output,
						@intPersonsDeleted int output,
						@intDeleteTestLocations int = 0
				  		)

AS

DECLARE	@intError	int
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

DECLARE @PersonsID 	int

-- Initialize the counter
set @intRecordsDeleted = 0 


-- Get the PersonsID
SELECT 	@PersonsID = PersonsID
FROM	Persons P
WHERE	P.EmployersID = @intEmployersID
AND	P.SSN = @intPersonSSN


-- Return zero (0) if the Employer and SSN do not match.
IF IsNull(@PersonsID, 0) = 0
BEGIN
	SET @intRecordsDeleted = 0
	SET @intPersonsDeleted = 0
	RETURN 0
END

-- Return zero (0) if the Person is in a Test Location 
-- and proc was called with @intDeleteTestLocations=1
IF IsNull(@intDeleteTestLocations, 0) = 1
BEGIN
	If exists (
		select PersonsID
		FROM 	Persons AS P
		INNER JOIN Employers 		AS E 	
			ON E.EmployersID = P.EmployersID
		INNER JOIN EmployersLocation 	AS EL	
			ON EL.EmployersID = P.EmployersID
			AND EL.EmployersLocationID = P.EmployersLocationID
		WHERE	P.PersonsID = @PersonsID
		AND	EL.LocationFlag != 0
		)
	BEGIN
		SET @intRecordsDeleted = 0
		SET @intPersonsDeleted = 0
		RETURN 0
	END
END



-- Delete logon information
DELETE
FROM 	V60_Campus_Inc..logon  
WHERE 	Logonid in  
(
	SELECT 	LogonID 
	FROM 	Persons 
	WHERE	PersonsID = @PersonsID
)
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete NextYearSalaries
DELETE	NYS
FROM	NextYearSalaries NYS
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete NextYearSalariesHistory
DELETE	NYSH
FROM	NextYearSalariesHistory NYSH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete NextYearDependentCoverage
DELETE	NYDC
FROM	NextYearDependentCoverage 	AS NYDC
INNER JOIN Dependents 			AS D 
	ON D.DependentsID = NYDC.DependentsID
WHERE	D.PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete NextYearDependentCoverageHistory
DELETE	NYDCH
FROM	NextYearDependentCoverageHistory 	AS NYDCH
INNER JOIN Dependents 				AS D 
	ON D.DependentsID = NYDCH.DependentsID
WHERE	D.PersonsID = @PersonsID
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
WHERE	P.PersonsID = @PersonsID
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
WHERE	P.PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete AppDependentCoverage
DELETE	ADC
FROM	AppDependentCoverage ADC
INNER JOIN Dependents 	AS D 	
	ON D.DependentsID = ADC.DependentsID
WHERE	D.PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete AppDependentCoverageHistory
DELETE	ADCH
FROM	AppDependentCoverageHistory ADCH
INNER JOIN Dependents 	AS D
	ON D.DependentsID = ADCH.DependentsID
WHERE	D.PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete DependentCoverage
DELETE	DC
FROM	DependentCoverage DC
INNER JOIN Dependents 	AS D 	
	ON D.DependentsID = DC.DependentsID
WHERE	D.PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete DependentCoverageHistory
DELETE	DCH
FROM	DependentCoverageHistory DCH
INNER JOIN Dependents 	AS D 	
	ON D.DependentsID = DCH.DependentsID
WHERE	D.PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete NextYearBenCvgPer
DELETE	NYBCP
FROM	NextYearBenCvgPer NYBCP
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete NextYearBenCvgPerHistory
DELETE	NYBCPH
FROM	NextYearBenCvgPerHistory NYBCPH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete BeneficiaryCoveragePercents
DELETE	BCP
FROM	BeneficiaryCoveragePercents BCP
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete BeneficiaryCoveragePercentsHistory
DELETE	BCPH
FROM	BeneficiaryCoveragePercentsHistory BCPH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete DependentsAdditionalInfo
DELETE	DAI
FROM	Dependents D
INNER JOIN DependentsAdditionalInfo AS DAI 	
	ON DAI.DependentsID = D.DependentsID
WHERE	D.PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete Dependents
DELETE	D
FROM	Dependents D
WHERE	D.PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete DependentsHistory
DELETE	DH
FROM	DependentsHistory DH
WHERE	DH.PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete NextYearPersonCoverage 
DELETE 	NYPC
FROM 	NextYearPersonCoverage AS NYPC
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete NextYearPersonCoverageHistory
DELETE 	NYPCH
FROM 	NextYearPersonCoverageHistory AS NYPCH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete AppPersonCoverage 
DELETE 	APC
FROM 	AppPersonCoverage AS APC
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete AppPersonCoverageHistory
DELETE 	APCH
FROM 	AppPersonCoverageHistory AS APCH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete NextYearPendingPersCoverage
DELETE	NYPPC
FROM 	NextYearPendingPersCoverage AS NYPPC
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete NextYearPendingPersCoverageHistory
DELETE	NYPPCH
FROM 	NextYearPendingPersCoverageHistory AS NYPPCH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PendingPersCoverage
DELETE	PPC
FROM 	PendingPersCoverage AS PPC
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PendingPersCoverageHistory
DELETE	PPCH
FROM 	PendingPersCoverageHistory AS PPCH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonCoverage 
DELETE	PC
FROM 	PersonCoverage AS PC
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonCoverageHistory
DELETE	PCH
FROM 	PersonCoverageHistory AS PCH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete EventTracker
DELETE	ET
FROM	EventTracker AS ET
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonDependentCobraCoverage
DELETE	PDCC
FROM	PersonDependentCobraCoverage AS PDCC
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonProfileProcessing
DELETE	PPP
FROM	PersonProfileProcessing AS PPP
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete RejectedAppPersonCoverage
DELETE	RAPC
FROM	RejectedAppPersonCoverage AS RAPC
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete RejectedAppPersonCoverageHistory
DELETE	RAPCH
FROM	RejectedAppPersonCoverageHistory AS RAPCH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete RejectedNYPendingPersCoverage
DELETE	RNYPPC
FROM	RejectedNYPendingPersCoverage AS RNYPPC
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete RejectedNYPendingPersCoverageHistory
DELETE	RNYPPCH
FROM	RejectedNYPendingPersCoverageHistory AS RNYPPCH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete RejectedPendingPersCoverage
DELETE	RPPC
FROM	RejectedPendingPersCoverage AS RPPC
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete RejectedPendingPersCoverageHistory
DELETE	RPPCH
FROM	RejectedPendingPersCoverageHistory AS RPPCH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete RejectedPersonsLevelCoverage
DELETE	RPLC
FROM	RejectedPersonsLevelCoverage AS RPLC
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete RejectedPersonsLevelCoverageHistory
DELETE	RPLCH
FROM	RejectedPersonsLevelCoverageHistory AS RPLCH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete DependentCOBCoverage
DELETE	COB
FROM 	DependentCOBCoverage AS COB
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete DependentCOBCoverageHistory
DELETE	COBH
FROM 	DependentCOBCoverageHistory AS COBH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonCOBCoverage
DELETE	COB
FROM 	PersonCOBCoverage AS COB
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonCOBCoverageHistory
DELETE	COBH
FROM 	PersonCOBCoverageHistory AS COBH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete Cost Processing Table
DELETE	CP
FROM	CostProcessing CP
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonInfoValue
DELETE	IV
FROM 	PersonInfoValue AS IV
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonInfoValueHistory
DELETE	IVH
FROM 	PersonInfoValueHistory AS IVH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonOrgDateValue
DELETE	ODV
FROM 	PersonOrgDateValue AS ODV
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonOrgDateValueHistory
DELETE	ODVH
FROM 	PersonOrgDateValueHistory AS ODVH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonOrgValue
DELETE	OV
FROM 	PersonOrgValue AS OV
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonOrgValueHistory
DELETE	OVH
FROM 	PersonOrgValueHistory AS OVH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonSalaryIllustration
DELETE	SI
FROM 	PersonSalaryIllustration AS SI
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonSalaryIllustrationHistory
DELETE	SIH
FROM 	PersonSalaryIllustrationHistory AS SIH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonSalaryValue
DELETE	SV
FROM 	PersonSalaryValue AS SV
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonSalaryValueHistory
DELETE	SVH
FROM 	PersonSalaryValueHistory AS SVH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete EmailRequests
DELETE	ER
FROM 	EmailRequests AS ER
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete EmailRequestsHistory
DELETE	ERH
FROM 	EmailRequestsHistory AS ERH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonAdditionalInfo
DELETE	PAI
FROM 	PersonAdditionalInfo AS PAI
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete PersonAdditionalInfoHistory
DELETE	PAIH
FROM 	PersonAdditionalInfoHistory AS PAIH
WHERE	PersonsID = @PersonsID
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount


-- Delete Persons
DELETE	P
FROM 	Persons AS P
WHERE	PersonsID = @PersonsID
set @intPersonsDeleted = @@rowcount
set @intRecordsDeleted = @intRecordsDeleted + @intPersonsDeleted


-- Delete PersonsHistory
DELETE	PH
FROM 	PersonsHistory AS PH
WHERE	PersonsID = @PersonsID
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
