SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_PLIC_C01_UHC    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_PLIC_C01_UHC]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_PLIC_C01_UHC]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_PLIC_C01_UHC] (	@intEmployersID int,
						@intJobsID as int)
AS

DECLARE @dteRefDate		datetime
DECLARE @dteBaseDate		datetime
DECLARE @dteLastFriday		datetime
DECLARE @intDayOfWeek		int
DECLARE @varReturn		varchar(255)

/*
	DECLARE @intEmployersID int
	DECLARE	@intJobsID as int
	
	SET @intEmployersID = 49
	SET @intJobsID = 105
						
*/						

--Purge the data for the load
DELETE 	DataOutPLICC01UHCDetail
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

SET @dteBaseDate = '1/1/2001'

/************************************************************
--Insert new PERSON Data for $TableNameSubscriber
************************************************************/
INSERT 	INTO DataOutPLICC01UHCDetail(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		[PersonsMapperID],
		--[DependentsMapperID],
		[MapperID],
		[RecordType],
		--[CustomerNumber],
		[EmployeeID],
		[RelationshipCode],
		[MemberSSN],
		[MemberLastName],
		[MemberFirstName],
		[MemberMiddleInitial],
		[MemberBirthDate],
		--[FillerA10],
		[MemberSex],
		[MemberMaritalStatus],
		--[FormerEEID],
		--[PersonnelID],
		[EmployementDate],
		[RetirementDate],
		[DeathDate],
		--[BankAccount],
		--[RouteNumberSwiftID],
		--[AccountType],
		--[CountryCode],
		--[BankName],
		--[BankStreetAddress1],
		--[BankStreetAddress2],
		--[BankCity],
		--[SupplierCode],
		--[ChangeCode],
		--[LastName],
		--[PaySwitch],
		--[EFTType],
		--[FillerB31],
		--[MedicareType],
		--[FillerC33],
		--[FillerD34],
		--[FillerE35],
		--[MedicareAStartDate],
		--[MedicareAStopDate],
		--[MedicareBStartDate],
		--[MedicareBStopDate],
		--**[XREFPayeeInd],
		--**[XREFPayeeLastName],
		--**[XREFPayeeFirstName],
		--**[XREFPayeeSSN],
		--[FillerF44],
		--[ForiegnAddressInd],
		[StreetAddress1],
		[StreetAddress2],
		--[FillerG48],
		[City],
		[State],
		--[FillerH51],
		[ZipCode],
		[ZipCodeExtension],
		[HomePhone],
		[AlternatePhone],
		--[AlternatePhoneIndicator],
		--[CoverageType1],
		--[CoverageStartDate1],
		[CoverageStopDate1],
		--[CoveragePaidThruDate1],
		--[PolicyNumber1],
		--[PlanVariation1],
		--[ReportingCode1],
		--[FillerI64],
		--[PlanCode1],
		[StatusCode1],
		[MembersCoveredCode1],
		--[FillerJ68],
		--[COBRAIndicatorCancelReason1],
		--[FillerK70],
		--[FillerL71],
		--[CoverageType2],
		--[CoverageStartDate2],
		--[CoverageStopDate2],
		--[CoveragePaidThruDate2],
		--[PolicyNumber2],
		--[PlanVariation2],
		--[ReportingCode2],
		--[FillerM79],
		--[PlanCode2],
		--[StatusCode2],
		--[MembersCovered2],
		--[FillerN83],
		--[COBRAIndicatorCancelReason2],
		--[FillerO85],
		--[CoverageType3],
		--[CoverageStartDate3],
		--[CoverageStopDate3],
		--[CoveragePaidThruDate3],
		--[PolicyNumber3],
		--[PlanVariation3],
		--[ReportingCode3],
		--[FillerP93],
		--[PlanCode3],
		--[StatusCode3],
		--[MembersCoveredCode3],
		--[FillerQ97],
		--[COBRAIndicatorCancelReason3],
		--[FillerR99],
		[PrimaryPhysicianMPIN],
		[PrimaryPhysicianStartDate],
		[PrimaryPhysicianStopDate],
		--[PrimaryPhysicianIPA],
		--[PrimaryPhysicianCurrentPatientInd],
		[EmployersLocationID],
		[ProductsID],
		[OptionsID],
		[CoverageStartDate],
		[OrgField3],
		[eeCoverageLevelsID],
		--[Age],
		--[eeDependentStatusID]
		--[eeDependentRelationID],
		[eePersonStatusID],
		[OrgField4],
		[OrgField5],
		[OrgDate2],
		[OrgDate3],
		[DatePolicyNumber],
		[DatePlanVariation],
		[DateReportingCode],
		[DateStatusCode],
		[DateMembersCoveredCode],
		[DateZipcode],
		[ResolvedOptionsID],
		[ResolvedCoverageStartDate],
		[ResolvedCoverageEndDate],
		[PayCycleID],
		[MemberDOB],
		[DependentOrder],
		[OrgField1]
		)
		(
		SELECT 	DISTINCT P.mapEmployersID,
				P.mapJobsID,
				P.mapFileLoadLogID,
				P.PersonsID,
				P.MapperID,
				--
				P.MapperID,
				'E',
				--
				P.SSN,
				EmployeeRelationship = CASE WHEN P.RetirementDate IS NOT NULL THEN 'RR'
										ELSE 'EE'
										END,
				P.SSN,
				P.LastName,
				P.FirstName,
				P.MiddleName,
				P.DateOfBirth,
				--
				P.eeGenderID,
				P.eeMaritalStatusID,
				--
				--
				P.HireDate,
				P.RetirementDate,
				P.DeathDate,
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--**
				--**
				--**
				--**
				--
				--
				P.Address,
				P.Address2,
				--
				P.City,
				P.State,
				--
				P.Zip,
				P.Zip,
				P.HomePhone,
				P.WorkPhone,
				--'W',
				--'M',
				--PC.CoverageBeginDate,
				PC.CoverageEndDate,
				--
				--'0228123',
				--**
				--**
				--
				--
				StatusCode1 = CASE WHEN P.DeathDate IS NOT NULL THEN 'S'
							WHEN P.RetirementDate IS NOT NULL THEN 'R'
							ELSE 'A'
							END,
				PC.eeCoverageLevelsID,
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				PC.PCPName1,
				PC.CoverageBeginDate,
				PC.CoverageEndDate,
				--
				--
				EL.EmployerKey,
				PROD.EmployerKey,
				OPT.EmployerKey,
				PC.CoverageBeginDate,
				ORG3.EmployerKey,
				PC.eeCoverageLevelsID,
				--
				--
				--
				P.eePersonStatusID,
				ORG4.EmployerKey,
				ORG5.EmployerKey,
				P.OrgDate2,
				P.OrgDate3,
				@dteBaseDate,   				--[DatePolicyNumber],
				@dteBaseDate,					--[DatePlanVariation],
				@dteBaseDate,					--[DateReportingCode],
				ISNULL(P.ClassDate, @dteBaseDate),		--[DateStatusCode],
				ISNULL(PC.CoverageChangedate, @dteBaseDate),	--[DateMembersCoveredCode],
				ISNULL(P.AddressChangeDate, @dteBaseDate),	--[DateZipcode],
				OPT.EmployerKey,				--[ResolvedOptionsID],
				PC.CoverageBeginDate,				--[ResolvedCoverageStartDate],
				PC.CoverageEndDate,				--[ResolvedCoverageEndDate],
				P.PayCycleID,					--[PayCycleID]
				P.DateOfBirth,					--[MemberDOB]
				-1,						--[DependentOrder]
				ORG1.EmployerKey				--[OrgField1]
		FROM 	Persons40 P 
				INNER JOIN PersonCoverage40 PC	ON P.PersonsID = PC.PersonsID
				INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
				INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
							AND PC.ProductsID = OPT.ProductsID
				INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN camOrgFieldsValues31 ORG3 ON P.OrgField3ID = ORG3.OrgFieldID
				INNER JOIN camOrgFieldsValues31 ORG4 ON P.OrgField4ID = ORG4.OrgFieldID
				INNER JOIN camOrgFieldsValues31 ORG5 ON P.OrgField5ID = ORG5.OrgFieldID
				INNER JOIN camOrgFieldsValues31 ORG1 ON P.OrgField1ID = ORG1.OrgFieldID
		WHERE 	PROD.EmployerKey = '1'
		/*
		AND		ORG1.OrgFieldLabel = 'Payroll System Code'
		AND		ORG3.OrgFieldLabel = 'Accounting Code'
		AND		ORG4.OrgFieldLabel = 'Retiree Alternative Option'
		AND		ORG5.OrgFieldLabel = 'Alternative Option Flag'
		*/
		AND		(OPT.EmployerKey IN ('1','2','3','4','5','10','11','14','15','16','17','18')
				OR ORG4.EmployerKey IN ('1','2','3','4','5','10','11','14','15','16','17','18'))
		--AND 	(P.TerminationDate IS NULL
		--		OR P.eePersonStatusID NOT IN (1,6,13,15,16,7,8))
		AND		ORG3.EmployerKey <> '7'
		--AND	PC.CoverageEndDate IS NULL
		AND 	CHARINDEX('-',EL.EmployerKey,1) = 0
		AND 	P.mapJobsID = @intJobsID
		AND		PC.mapJobsID = @intJobsID
		)
		

/************************************************************
--Insert new DEPENDENT Data for DataOutPLICC01UHCDetail
************************************************************/
INSERT 	INTO DataOutPLICC01UHCDetail(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		--[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		--[CustomerNumber],
		[EmployeeID],
		[RelationshipCode],
		[MemberSSN],
		[MemberLastName],
		[MemberFirstName],
		[MemberMiddleInitial],
		[MemberBirthDate],
		--[FillerA10],
		[MemberSex],
		[MemberMaritalStatus],
		--[FormerEEID],
		--[PersonnelID],
		--[EmployementDate],
		--[RetirementDate],
		--[DeathDate],
		--[BankAccount],
		--[RouteNumberSwiftID],
		--[AccountType],
		--[CountryCode],
		--[BankName],
		--[BankStreetAddress1],
		--[BankStreetAddress2],
		--[BankCity],
		--[SupplierCode],
		--[ChangeCode],
		--[LastName],
		--[PaySwitch],
		--[EFTType],
		--[FillerB31],
		--[MedicareType],
		--[FillerC33],
		--[FillerD34],
		--[FillerE35],
		--[MedicareAStartDate],
		--[MedicareAStopDate],
		--[MedicareBStartDate],
		--[MedicareBStopDate],
		--[XREFPayeeInd],
		--[XREFPayeeLastName],
		--[XREFPayeeFirstName],
		--[XREFPayeeSSN],
		--[FillerF44],
		--[ForiegnAddressInd],
		[StreetAddress1],
		[StreetAddress2],
		--[FillerG48],
		[City],
		[State],
		--[FillerH51],
		[ZipCode],
		[ZipCodeExtension],
		[HomePhone],
		[AlternatePhone],
		--[AlternatePhoneIndicator],
		--[CoverageType1],
		--[CoverageStartDate1],
		[CoverageStopDate1],
		--[CoveragePaidThruDate1],
		--[PolicyNumber1],
		--[PlanVariation1],
		--[ReportingCode1],
		--[FillerI64],
		--[PlanCode1],
		[StatusCode1],
		[MembersCoveredCode1],
		--[FillerJ68],
		--[COBRAIndicatorCancelReason1],
		--[FillerK70],
		--[FillerL71],
		--[CoverageType2],
		--[CoverageStartDate2],
		--[CoverageStopDate2],
		--[CoveragePaidThruDate2],
		--[PolicyNumber2],
		--[PlanVariation2],
		--[ReportingCode2],
		--[FillerM79],
		--[PlanCode2],
		--[StatusCode2],
		--[MembersCovered2],
		--[FillerN83],
		--[COBRAIndicatorCancelReason2],
		--[FillerO85],
		--[CoverageType3],
		--[CoverageStartDate3],
		--[CoverageStopDate3],
		--[CoveragePaidThruDate3],
		--[PolicyNumber3],
		--[PlanVariation3],
		--[ReportingCode3],
		--[FillerP93],
		--[PlanCode3],
		--[StatusCode3],
		--[MembersCoveredCode3],
		--[FillerQ97],
		--[COBRAIndicatorCancelReason3],
		--[FillerR99],
		[PrimaryPhysicianMPIN],
		[PrimaryPhysicianStartDate],
		[PrimaryPhysicianStopDate],
		--[PrimaryPhysicianIPA],
		--[PrimaryPhysicianCurrentPatientInd],
		[EmployersLocationID],
		[ProductsID],
		[OptionsID],
		[CoverageStartDate],
		[OrgField3],
		[eeCoverageLevelsID],
		--[Age]
		[eeDependentStatusID],
		[eeDependentRelationID],
		[eePersonStatusID],
		[OrgField4],
		[OrgField5],
		[OrgDate2],
		[OrgDate3],
		[DatePolicyNumber],
		[DatePlanVariation],
		[DateReportingCode],
		[DateStatusCode],
		[DateMembersCoveredCode],
		[DateZipcode],
		[ResolvedOptionsID],
		[ResolvedCoverageStartDate],
		[ResolvedCoverageEndDate],
		[PayCycleID],
		[MemberDOB],
		[DependentOrder],
		[OrgField1]
		)
		(
		SELECT 	DISTINCT P.mapEmployersID,
				P.mapJobsID,
				P.mapFileLoadLogID,
				P.PersonsID,
				--
				D.MapperID,
				D.MapperID,
				'D',
				--
				P.SSN,
				/*RelationCode = CASE WHEN P.DeathDate IS NOT NULL
							THEN CASE WHEN D.eeDependentRelationID IN (2,8) THEN 'SS'
									ELSE D.eeDependentRelationID
								END
							ELSE D.eeDependentRelationID
							END,*/
				D.eeDependentRelationID,
				D.SSN,
				D.LastName,
				D.FirstName,
				D.MiddleName,
				D.DateOfBirth,
				--
				D.eeGenderID,
				D.eeMaritalStatusID,
				--
				--
				--P.HireDate,
				--P.RetirementDate,
				--P.DeathDate,
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				/*PayInd = CASE WHEN P.DeathDate IS NOT NULL
							THEN CASE WHEN D.eeDependentRelationID IN (2,8) THEN 'S'
									ELSE 'D'
								END
							ELSE NULL
							END,
				PayLastName = CASE WHEN P.DeathDate IS NOT NULL THEN D.LastName
							ELSE NULL
							END,
				PayFirstName = CASE WHEN P.DeathDate IS NOT NULL THEN D.FirstName
							ELSE NULL
							END,
				PaySSN = CASE WHEN P.DeathDate IS NOT NULL
							THEN CASE WHEN D.SSN IS NOT NULL THEN D.SSN
								ELSE P.SSN
								END
							ELSE NULL
							END,*/
				--
				--
				P.Address,
				P.Address2,
				--
				P.City,
				P.State,
				--
				P.Zip,
				P.Zip,
				HomePhone = CASE D.SameAddressAsPerson
						WHEN 1 THEN P.HomePhone
						WHEN 0 THEN D.HomePhone
					END,
				D.WorkPhone,
				--'W',
				--'M',
				--DC.CoverageBeginDate,
				DC.CoverageEndDate,
				--
				--'0228123',
				--**
				--**
				--
				--
				StatusCode1 = CASE WHEN P.RetirementDate IS NOT NULL THEN 'R'
							ELSE 'A'
							END,
				PC.eeCoverageLevelsID,
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				--
				DC.PCPName1,
				DC.CoverageBeginDate,
				DC.CoverageEndDate,
				--
				--
				EL.EmployerKey,
				PROD.EmployerKey,
				OPT.EmployerKey,
				DC.CoverageBeginDate,
				ORG3.EmployerKey,
				PC.eeCoverageLevelsID,
				--
				D.eeDependentStatusID,
				D.eeDependentRelationID,			--[eeDependentRelationID],
				P.eePersonStatusID,				--[eePersonStatusID],
				ORG4.EmployerKey,				--[OrgField4] - Retiree Alt Option
				ORG5.EmployerKey,				--[OrgField5] - Alt Option Flag
				P.OrgDate2,					--[OrgDate2],
				P.OrgDate3,					--[OrgDate3],
				@dteBaseDate,   				--[DatePolicyNumber],
				@dteBaseDate,					--[DatePlanVariation],
				@dteBaseDate,					--[DateReportingCode],
				ISNULL(P.ClassDate, @dteBaseDate),		--[DateStatusCode],
				ISNULL(PC.CoverageChangedate, @dteBaseDate),	--[DateMembersCoveredCode],
				ISNULL(P.AddressChangeDate, @dteBaseDate),	--[DateZipcode],
				OPT.EmployerKey,				--[ResolvedOptionsID],
				DC.CoverageBeginDate,				--[ResolvedCoverageStartDate],
				DC.CoverageEndDate,				--[ResolvedCoverageEndDate],
				P.PayCycleID,					--[PayCycleID]
				D.DateOfBirth,					--[MemberDOB]
				D.DependentOrder,				--[DependentOrder]
				ORG1.EmployerKey				--[OrgField1]
		FROM 	Persons40 P 
				INNER JOIN PersonCoverage40 PC	ON P.PersonsID = PC.PersonsID
				INNER JOIN Dependents40	D	ON P.PersonsID = D.PersonsID
				-- LEFT JOIN DependentCoverage40 DC ON D.DependentsID = DC.DependentsID
				INNER JOIN DependentCoverage40 DC ON D.DependentsID = DC.DependentsID
												AND PC.PersonsCoverageID = DC.PersonsCoverageID
				INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
				INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
										AND PC.ProductsID = OPT.ProductsID
				INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN camOrgFieldsValues31 ORG3 ON P.OrgField3ID = ORG3.OrgFieldID
				INNER JOIN camOrgFieldsValues31 ORG4 ON P.OrgField4ID = ORG4.OrgFieldID
				INNER JOIN camOrgFieldsValues31 ORG5 ON P.OrgField5ID = ORG5.OrgFieldID
				INNER JOIN camOrgFieldsValues31 ORG1 ON P.OrgField1ID = ORG1.OrgFieldID
		WHERE 	PROD.EmployerKey = '1'
		/*
		AND		ORG1.OrgFieldLabel = 'Payroll System Code'
		AND		ORG3.OrgFieldLabel = 'Accounting Code'
		AND		ORG4.OrgFieldLabel = 'Retiree Alternative Option'
		AND		ORG5.OrgFieldLabel = 'Alternative Option Flag'
		*/
		AND		(OPT.EmployerKey IN ('1','2','3','4','5','10','11','14','15','16','17','18')
				OR ORG4.EmployerKey IN ('1','2','3','4','5','10','11','14','15','16','17','18'))
		AND		D.IsBeneficiary <> 1
		--AND 	(P.TerminationDate IS NULL
		--		OR P.eePersonStatusID NOT IN (1,6,13,15,16,7,8))
		--AND		ORG3.OrgFieldLabel = 'Accounting Code'
		AND		ORG3.EmployerKey <> '7'
		--AND 	DC.CoverageEndDate IS NULL
		AND 	CHARINDEX('-',EL.EmployerKey,1) = 0
		AND		D.mapJobsID = @intJobsID
		AND 	P.mapJobsID = @intJobsID
		AND		PC.mapJobsID = @intJobsID
		AND 	(DC.mapJobsID = @intJobsID OR DC.mapJobsID IS NULL)
		)


/***********************************************************************
Calc the Age
***********************************************************************/
/*
SELECT	@varReturn = CONVERT(varchar,CurrentYearPlanStartDate,101)
FROM	camEmployers
WHERE	EmployerKey = CAST(@intEmployersID as varchar)

IF ISDATE(@varReturn) = 1
	SET @dteRefDate = CAST(@varReturn as datetime)
ELSE
	SET @dteRefDate = GetDate()
*/	
--Set the Date	
SET	@dteRefDate = GetDate()

UPDATE 	DataOutPLICC01UHCDetail
SET 	Age = CASE WHEN ISDATE(STR(DATEPART(yyyy,@dteRefDate)) + '/' + STR(DATEPART(mm,MemberBirthDate)) + '/' + STR(DATEPART(dd,MemberBirthDate))) = 1
			THEN CASE WHEN @dteRefDate < CONVERT(datetime,STR(DATEPART(yyyy,@dteRefDate)) + '/' + 
					STR(DATEPART(mm,MemberBirthDate)) + '/' +
					STR(DATEPART(dd,MemberBirthDate)), 101)
						THEN DATEDIFF(yyyy,MemberBirthDate, @dteRefDate) - 1
			
					ELSE	DATEDIFF(yyyy,MemberBirthDate, @dteRefDate)
				END
		ELSE CASE WHEN @dteRefDate < CONVERT(datetime,STR(DATEPART(yyyy,@dteRefDate)) + '/' + 
					STR(DATEPART(mm,MemberBirthDate)) + '/' +
					STR(28), 101)
						then DATEDIFF(yyyy,MemberBirthDate, @dteRefDate) - 1
			
					ELSE	DATEDIFF(yyyy,MemberBirthDate, @dteRefDate)
				END
		END
WHERE 	mapJobsID = @intJobsID


/*--Set the Age according to the Version 1.5 of the Specs
-	The Person is Elig for 65 Plan if they:
		Birthdate 2/20  - Eligible for Medicare 2/01
		Birthdate 2/01  - Eligible for Medicare 1/01
*/
UPDATE 	DataOutPLICC01UHCDetail
SET		Age = 65
WHERE	mapJobsID = @intJobsID
AND		Age = 64
AND		CAST(STR(DATEPART(yyyy,@dteRefDate)) + '/' + STR(DATEPART(mm,MemberBirthDate)) + '/' + STR(DATEPART(dd,MemberBirthDate)) as datetime) > @dteRefDate
AND		DATEPART(mm,CAST(MemberBirthDate as datetime)) = DATEPART(mm,GetDate())

UPDATE 	DataOutPLICC01UHCDetail
SET		Age = 65
WHERE	mapJobsID = @intJobsID
AND		Age = 64
AND		CAST(STR(DATEPART(yyyy,@dteRefDate)) + '/' + STR(DATEPART(mm,MemberBirthDate)) + '/' + STR(DATEPART(dd,MemberBirthDate)) as datetime) > @dteRefDate
AND		DATEPART(mm,CAST(MemberBirthDate as datetime)) = (DATEPART(mm,GetDate()) + 1)
AND		DATEPART(dd,CAST(MemberBirthDate as datetime)) = 1

		
/***********************************************************************
Convert the Codes
***********************************************************************/
--Update the Resolved Codes for the Dependents that have a Alternate Coverage
UPDATE 	DataOutPLICC01UHCDetail 
SET 	ResolvedOptionsID = OrgField4,
		ResolvedCoverageStartDate = OrgDate2,
		ResolvedCoverageEndDate = OrgDate3
WHERE 	mapJobsID = @intJobsID
AND 	OrgField4 <> '0'
AND 	RecordType = 'D'
AND 	OrgDate3 IS NULL
AND 	OrgDate2 IS NOT NULL
	
------------------------------------------
--Update the Items that are NOT using Org1
------------------------------------------
UPDATE 	UHC
SET 	PlanVariation1 = PlanVariation,
		ReportingCode1 = ReportingCode
FROM 	DataOutPLICC01UHCDetail UHC
		INNER JOIN carC01UHCPlanReportingCode carUHC ON UHC.mapEmployersID = carUHC.mapEmployersID
						AND UHC.mapJobsID = carUHC.mapJobsID
						AND UHC.EmployersLocationID = carUHC.Location
						AND UHC.ResolvedOptionsID = carUHC.BAOptionsID
						AND UHC.OrgField3 = carUHC.Org3
WHERE 	UHC.mapJobsID = @intJobsID
AND 	UHC.Age >= carUHC.MinAge
AND 	UHC.Age <= carUHC.MaxAge
AND 	carUHC.UseOrg1 = 0
	
UPDATE 	UHC
SET 	PlanVariation1 = PlanVariation,
		ReportingCode1 = ReportingCode
FROM 	DataOutPLICC01UHCDetail UHC
		INNER JOIN carC01UHCPlanReportingCode carUHC ON UHC.mapEmployersID = carUHC.mapEmployersID
						AND UHC.mapJobsID = carUHC.mapJobsID
						AND UHC.EmployersLocationID = carUHC.Location
						AND UHC.ResolvedOptionsID = carUHC.BAOptionsID
						AND UHC.OrgField3 = carUHC.Org3
WHERE 	UHC.mapJobsID = @intJobsID
AND		eeDependentStatusID IN (2,4)
AND		PlanVariation1 IS NULL
AND		ReportingCode1 IS NULL
AND 	carUHC.UseOrg1 = 0


--------------------------------------	
--Update the Items that ARE using Org1
--------------------------------------
UPDATE 	UHC
SET 	PlanVariation1 = PlanVariation,
		ReportingCode1 = ReportingCode
FROM 	DataOutPLICC01UHCDetail UHC
		INNER JOIN carC01UHCPlanReportingCode carUHC ON UHC.mapEmployersID = carUHC.mapEmployersID
						AND UHC.mapJobsID = carUHC.mapJobsID
						AND UHC.EmployersLocationID = carUHC.Location
						AND UHC.ResolvedOptionsID = carUHC.BAOptionsID
						AND UHC.OrgField3 = carUHC.Org3
						AND UHC.OrgField1 = carUHC.Org1
WHERE 	UHC.mapJobsID = @intJobsID
AND 	UHC.Age >= carUHC.MinAge
AND 	UHC.Age <= carUHC.MaxAge
AND 	carUHC.UseOrg1 = 1
	

UPDATE 	UHC
SET 	PlanVariation1 = PlanVariation,
		ReportingCode1 = ReportingCode
FROM 	DataOutPLICC01UHCDetail UHC
		INNER JOIN carC01UHCPlanReportingCode carUHC ON UHC.mapEmployersID = carUHC.mapEmployersID
						AND UHC.mapJobsID = carUHC.mapJobsID
						AND UHC.EmployersLocationID = carUHC.Location
						AND UHC.ResolvedOptionsID = carUHC.BAOptionsID
						AND UHC.OrgField3 = carUHC.Org3
						AND UHC.OrgField1 = carUHC.Org1
WHERE 	UHC.mapJobsID = @intJobsID
AND		eeDependentStatusID IN (2,4)
AND		PlanVariation1 IS NULL
AND		ReportingCode1 IS NULL
AND 	carUHC.UseOrg1 = 1


------------------------------------------
--Update the Items that have OrgField3 = 6
------------------------------------------
UPDATE 	UHC
SET 	PlanVariation1 = PlanVariation,
		ReportingCode1 = ReportingCode
FROM 	DataOutPLICC01UHCDetail UHC
		INNER JOIN carC01UHCPlanReportingCode carUHC ON UHC.mapEmployersID = carUHC.mapEmployersID
						AND UHC.mapJobsID = carUHC.mapJobsID
						AND UHC.EmployersLocationID = carUHC.Location
						AND UHC.ResolvedOptionsID = carUHC.BAOptionsID
WHERE 	UHC.mapJobsID = @intJobsID
AND 	UHC.Age >= carUHC.MinAge
AND 	UHC.Age <= carUHC.MaxAge
AND 	carUHC.UseOrg1 = 0
AND 	carUHC.Org3 = 1
AND 	UHC.OrgField3 = 6
	

UPDATE 	UHC
SET 	PlanVariation1 = PlanVariation,
		ReportingCode1 = ReportingCode
FROM 	DataOutPLICC01UHCDetail UHC
		INNER JOIN carC01UHCPlanReportingCode carUHC ON UHC.mapEmployersID = carUHC.mapEmployersID
						AND UHC.mapJobsID = carUHC.mapJobsID
						AND UHC.EmployersLocationID = carUHC.Location
						AND UHC.ResolvedOptionsID = carUHC.BAOptionsID
WHERE 	UHC.mapJobsID = @intJobsID
AND		eeDependentStatusID IN (2,4)
AND		PlanVariation1 IS NULL
AND		ReportingCode1 IS NULL
AND 	carUHC.UseOrg1 = 0
AND 	carUHC.Org3 = 1
AND 	UHC.OrgField3 = 6


--Update the Items where the Employee is not in one of the Plans, but the Dependents are.	
UPDATE 	DataOutPLICC01UHCDetail 
SET 	PlanVariation1 = '8888',
		ReportingCode1 = '8888'
WHERE 	OptionsID NOT IN (1,2,3,4,5,10,11,14,15,16,17,18)
AND 	RecordType = 'E'
AND 	mapJobsID = @intJobsID
	

--Update the Dependents with NULL Reporting Code and Plan Variation with the Employee's
UPDATE	UHC1
SET 	PlanVariation1 = UHC2.PlanVariation1,
		ReportingCode1 = UHC2.ReportingCode1
FROM	DataOutPLICC01UHCDetail UHC1
		INNER JOIN DataOutPLICC01UHCDetail UHC2 ON UHC1.PersonsID = UHC2.PersonsID
WHERE	UHC1.mapJobsID = @intJobsID
AND		UHC2.mapJobsID = @intJobsID
AND		UHC1.RecordType = 'D'
AND		UHC2.RecordType = 'E'
AND		UHC1.PlanVariation1 IS NULL
AND		UHC1.ReportingCode1 IS NULL


--------------------------------------------------------
--Update the Records with the Medicare BeginDate
--------------------------------------------------------
--Use Org
UPDATE 	UHC
SET 	PlanVariation1 = PlanVariation,
		ReportingCode1 = ReportingCode
FROM 	DataOutPLICC01UHCDetail UHC
		INNER JOIN carC01UHCPlanReportingCode carUHC ON UHC.mapEmployersID = carUHC.mapEmployersID
						AND UHC.mapJobsID = carUHC.mapJobsID
						AND UHC.EmployersLocationID = carUHC.Location
						AND UHC.ResolvedOptionsID = carUHC.BAOptionsID
						AND UHC.OrgField3 = carUHC.Org3
		INNER JOIN Persons40 P ON UHC.PersonsID = P.PersonsID
WHERE 	UHC.mapJobsID = @intJobsID
--AND		P.OrgDate4 IS NOT NULL
AND		(
			(	
				P.MedicareABeginDate IS NOT NULL
			AND	P.MedicareAEndDate IS NULL
			)
		OR
			(
				P.MedicareBBegindate IS NOT NULL
			AND	P.MedicareBEndDate IS NULL
			)
		)
AND		UHC.PlanVariation1 IS NULL
AND		UHC.ReportingCode1 IS NULL
AND 	carUHC.UseOrg1 = 0


--Not Use Org
UPDATE 	UHC
SET 	PlanVariation1 = PlanVariation,
		ReportingCode1 = ReportingCode
FROM 	DataOutPLICC01UHCDetail UHC
		INNER JOIN carC01UHCPlanReportingCode carUHC ON UHC.mapEmployersID = carUHC.mapEmployersID
						AND UHC.mapJobsID = carUHC.mapJobsID
						AND UHC.EmployersLocationID = carUHC.Location
						AND UHC.ResolvedOptionsID = carUHC.BAOptionsID
						AND UHC.OrgField3 = carUHC.Org3
						AND UHC.OrgField1 = carUHC.Org1
		INNER JOIN Persons40 P ON UHC.PersonsID = P.PersonsID
WHERE 	UHC.mapJobsID = @intJobsID
--AND		P.OrgDate4 IS NOT NULL
AND		(
			(	
				P.MedicareABeginDate IS NOT NULL
			AND	P.MedicareAEndDate IS NULL
			)
		OR
			(
				P.MedicareBBegindate IS NOT NULL
			AND	P.MedicareBEndDate IS NULL
			)
		)
AND		UHC.PlanVariation1 IS NULL
AND		UHC.ReportingCode1 IS NULL
AND 	carUHC.UseOrg1 = 1


--Org3 = 6
UPDATE 	UHC
SET 	PlanVariation1 = PlanVariation,
		ReportingCode1 = ReportingCode
FROM 	DataOutPLICC01UHCDetail UHC
		INNER JOIN carC01UHCPlanReportingCode carUHC ON UHC.mapEmployersID = carUHC.mapEmployersID
						AND UHC.mapJobsID = carUHC.mapJobsID
						AND UHC.EmployersLocationID = carUHC.Location
						AND UHC.ResolvedOptionsID = carUHC.BAOptionsID
		INNER JOIN Persons40 P ON UHC.PersonsID = P.PersonsID
WHERE 	UHC.mapJobsID = @intJobsID
AND 	carUHC.UseOrg1 = 0
AND 	carUHC.Org3 = 1
AND		UHC.PlanVariation1 IS NULL
AND		UHC.ReportingCode1 IS NULL
--AND		P.OrgDate4 IS NOT NULL
AND		(
			(	
				P.MedicareABeginDate IS NOT NULL
			AND	P.MedicareAEndDate IS NULL
			)
		OR
			(
				P.MedicareBBegindate IS NOT NULL
			AND	P.MedicareBEndDate IS NULL
			)
		)
AND 	UHC.OrgField3 = 6


--------------------------------------------------------
--Update the Records Using the Class
--------------------------------------------------------
UPDATE 	UHC
SET 	PlanVariation1 = PlanVariation,
		ReportingCode1 = ReportingCode
FROM 	DataOutPLICC01UHCDetail UHC
		INNER JOIN carC01UHCPlanReportingCode carUHC ON UHC.mapEmployersID = carUHC.mapEmployersID
						AND UHC.mapJobsID = carUHC.mapJobsID
						AND UHC.EmployersLocationID = carUHC.Location
						AND UHC.ResolvedOptionsID = carUHC.BAOptionsID
		INNER JOIN Persons40 P ON UHC.PersonsID = P.PersonsID
		INNER JOIN camClasses CLAS on P.eeClassID = CLAS.eeClassID
				AND carUHC.ClassID = CLAS.EmployerKey
WHERE 	UHC.mapJobsID = @intJobsID
AND		UHC.PlanVariation1 IS NULL
AND		UHC.ReportingCode1 IS NULL
AND 	carUHC.UseClass = 1


--Delete the Records who do not have the correct Resolved OptionsID
DELETE 	DataOutPLICC01UHCDetail 
WHERE 	mapJobsID = @intJobsID
AND 	ResolvedOptionsID NOT IN ('1','2','3','4','5','10','11','14','15','16','17','18')


--Delete the Depenednt Records who Should not be there
DELETE 	DataOutPLICC01UHCDetail 
WHERE 	mapJobsID = @intJobsID
AND 	PrimaryPhysicianStartDate IS NULL
AND 	OrgField4 = '0'


/***********************************************************************
Get the Old StartDate
***********************************************************************/
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'MemberDOB', 101


UPDATE 	UHC
SET 	CoverageStartDate1 = AUHC.CoverageStartDate1
FROM 	DataOutPLICC01UHCDetail UHC
		INNER JOIN ArchiveDataOutPLICC01UHCDetail AUHC 
				ON UHC.mapJobsID = AUHC.mapJobsID
				AND UHC.MapperID = AUHC.MapperID
				--AND UHC.MemberBirthDate = AUHC.MemberBirthDate
				--AND UHC.RecordType = AUHC.RecordType
				--AND UHC.DependentOrder = AUHC.DependentOrder
WHERE	UHC.mapJobsID = @intJobsID
AND		AUHC.mapJobsID = @intJobsID


/***********************************************************************
Update the Dates to Last Friday
***********************************************************************/	
--Calc the Date Of Last Friday	
SET @dteLastFriday = DATEADD(ww,-1,GetDate())
SET @intDayOfWeek = DATEPART(dw,@dteLastFriday)
SET @dteLastFriday = DATEADD(d,6 - @intDayOfWeek, @dteLastFriday)

UPDATE 	UHC 
SET 	DatePlanVariation = CASE WHEN UHC.PlanVariation1 <> AUHC.PlanVariation1 THEN @dteLastFriday
				ELSE @dteBaseDate
				END,
		DateReportingCode = CASE WHEN UHC.DateReportingCode <> AUHC.DateReportingCode THEN @dteLastFriday
				ELSE @dteBaseDate
				END
FROM 	DataOutPLICC01UHCDetail UHC
		INNER JOIN ArchiveDataOutPLICC01UHCDetail AUHC 
			ON UHC.mapJobsID = AUHC.mapJobsID
			AND UHC.EmployeeID = AUHC.EmployeeID
			AND UHC.MemberBirthDate = AUHC.MemberBirthDate
			AND UHC.RecordType = AUHC.RecordType
			AND UHC.DependentOrder = AUHC.DependentOrder
WHERE	UHC.mapJobsID = @intJobsID
AND		AUHC.mapJobsID = @intJobsID
						
						
/***********************************************************************
Update the Dates to Last Friday
***********************************************************************/	
UPDATE 	DataOutPLICC01UHCDetail 
SET 	CoverageStartDate1 = 
			CASE WHEN   CAST(DatePlanVariation as datetime) > CAST(DateReportingCode as datetime)
					AND CAST(DatePlanVariation as datetime) > CAST(DateStatusCode as datetime)
					AND CAST(DatePlanVariation as datetime) > CAST(DateMembersCoveredCode as datetime)
					AND CAST(DatePlanVariation as datetime) > CAST(DateZipcode as datetime)
					AND	CAST(DatePlanVariation as datetime) <= CAST(ISNULL(CoverageStopDate1,DatePlanVariation) as datetime)
						THEN DatePlanVariation
				WHEN    CAST(DateReportingCode as datetime) > CAST(DateStatusCode as datetime)
					AND CAST(DateReportingCode as datetime) > CAST(DateMembersCoveredCode as datetime)
					AND CAST(DateReportingCode as datetime) > CAST(DateZipcode as datetime)
					AND	CAST(DateReportingCode as datetime) <= CAST(ISNULL(CoverageStopDate1,DateReportingCode) as datetime)
						THEN DateReportingCode
				WHEN 	CAST(DateStatusCode as datetime) > CAST(DateMembersCoveredCode as datetime)
					AND CAST(DateStatusCode as datetime) > CAST(DateZipcode as datetime)
					AND	CAST(DateStatusCode as datetime) <= CAST(ISNULL(CoverageStopDate1,DateStatusCode) as datetime)
						THEN DateStatusCode
				WHEN 	CAST(DateMembersCoveredCode as datetime) > CAST(DateZipcode as datetime)
					AND	CAST(DateMembersCoveredCode as datetime) <= CAST(ISNULL(CoverageStopDate1,DateMembersCoveredCode) as datetime)
						THEN DateMembersCoveredCode
				WHEN 	CAST(DateZipcode as datetime) <= CAST(ISNULL(CoverageStopDate1,DateZipcode) as datetime)
						THEN DateZipcode
				ELSE PrimaryPhysicianStartDate	--This is the CoverageBeginDate
				END
WHERE 	mapJobsID = @intJobsID


/*
UPDATE	DataOutPLICC01UHCDetail
SET		CoverageStartDate1 = NULL
WHERE	mapJobsID = @intJobsID
AND		ISDATE(CoverageStopDate1) = 1
AND		ISDATE(CoverageStartDate1) = 1
AND		CAST(CoverageStopDate1 as datetime) < CAST(CoverageStartDate1 as datetime)
*/


UPDATE 	DataOutPLICC01UHCDetail 
SET 	CoverageStartDate1 = OrgDate2
WHERE 	mapJobsID = @intJobsID
AND 	OrgField4 <> '0'
AND 	OrgDate3 IS NULL
AND 	OrgDate2 IS NOT NULL
AND 	CAST(OrgDate2 as datetime) > CAST(CoverageStartDate1 as datetime)


/***********************************************************************
Change the Relationship code for the Dependents
***********************************************************************/	
UPDATE 	UHC
SET 	RelationshipCode = AUHC.RelationshipCode
FROM 	DataOutPLICC01UHCDetail UHC
		INNER JOIN ArchiveDataOutPLICC01UHCDetail AUHC ON UHC.mapEmployersID = AUHC.mapEmployersID 
						AND UHC.mapJobsID = AUHC.mapJobsID
						AND UHC.EmployeeID = AUHC.EmployeeID
						AND UHC.MemberBirthDate = AUHC.MemberBirthDate
						AND UHC.RecordType = AUHC.RecordType
						AND UHC.DependentOrder = AUHC.DependentOrder
WHERE	UHC.mapJobsID = @intJobsID
AND		AUHC.mapJobsID = @intJobsID


/***********************************************************************
Set the Retirement Option Information
***********************************************************************/	
UPDATE	UHC
SET		StatusCode1 = 'R'
FROM	DataOutPLICC01UHCDetail UHC
		INNER JOIN Persons40 P ON UHC.PersonsMapperID = P.MapperID
WHERE	UHC.mapJobsID = @intJobsID
AND		P.eePersonStatusID IN (3,9,11,12)

UPDATE	UHC
SET		RelationshipCode = 'RR'
FROM	DataOutPLICC01UHCDetail UHC
		INNER JOIN Persons40 P ON UHC.PersonsMapperID = P.MapperID
WHERE	UHC.mapJobsID = @intJobsID
AND		P.eePersonStatusID IN (3,9,11,12)
AND		UHC.RecordType = 'E'

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

