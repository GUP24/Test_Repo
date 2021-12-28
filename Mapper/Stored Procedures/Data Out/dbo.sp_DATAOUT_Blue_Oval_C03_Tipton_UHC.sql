SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_PLIC_C01_UHC    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_Blue_Oval_C03_Tipton_UHC]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_Blue_Oval_C03_Tipton_UHC]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_Blue_Oval_C03_Tipton_UHC] 
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int
										)

AS

DECLARE @dteRefDate			datetime
DECLARE @dteBaseDate		datetime
DECLARE @dteLastFriday		datetime
DECLARE @intDayOfWeek		int
DECLARE @varReturn			varchar(255)

/*
	DECLARE @intEmployersID	int
	DECLARE	@intJobsID 		int
	
	SET @intEmployersID 	= 58
	SET @intJobsID 			= 23
*/

--Purge the data for the load
DELETE 	DataOutBlueOvalUHCC03Header
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutBlueOvalUHCC03Detail
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

SET @dteBaseDate = '1/1/2001'

/************************************************************
--Insert new PERSON Data for Subscriber
************************************************************/
INSERT INTO DataOutBlueOvalUHCC03Detail
(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[PersonsMapperID],
	--[DependentsMapperID],
	[MapperID],
	[VersionIndicator],
	[SubmissionGroupID],
	[RelationshipCode],
	[EmployeeID],
	[MemberSocialSecurityNumber],
	--[FormerEEID],
	--[PersonnelID],
	[EmploymentDate],
	[MemberLastName],
	[MemberFirstName],
	[MemberMiddleName],
	[MemberBirthDate],
	[MemberGender],
	[MemberMaritalStatus],
	[COBFlag],
	--[COBDate],
	--[Language],
	[PermanentStreetAddress],
	[PermanentStreetAddress2],
	[PermanentCity],
	[PermanentState],
	[PermanentZipcode],
	[PermanentCountryCode],
	[MailingStreetAddress1],
	[MailingStreetAddress2],
	[MailingCity],
	[MailingState],
	[MailingZipcode],
	[MailingCountryCode],
	[HomePhoneNumber],
	[DeathDate],
	--[XREFPayeeIndicator],
	--[XREFPayeeLastName],
	--[XREFPayeeFirstName],
	--[XREFPayeeSSN],
	--[DepartmentNbr],
	--[SubDepartmentNbr],
	[MemberIndicator],
	[PrimaryPhysicianMPINLocation],
	--[PrimaryPhysicianStartDate],
	--[PrimaryPhysicianStopDate],
	[PrimaryPhysicianIPA],
	[PrimaryPhysicianCurrentPatientIndicator],
	--[MedicareType],
	[MedicareAStartDate],
	[MedicareAStopDate],
	[MedicareBStartDate],
	[MedicareBStopDate],
	--[SalaryYear],
	--[Salary],
	--[SalaryInAreaOOP],
	--[SalaryOutAreaOOP],
	--[SalaryInAreaDed],
	--[SalaryOutAreaDed],
	--[ComUtil1],
	--[ComUtil2],
	--[MemberUtility1],
	--[SpecialUtility1],
	[CoverageType],
	[CoverageStartDate],
	[CoverageEndDate],
	--[CoveragePaidThruDate],
	[StructureField1],
	[StructureField2],
	[StructureField3],
	[StructureField4],
	[StructureField5],
	--[StructureField6],
	--[StructureField7],
	--[StructureField8],
	--[StructureField9],
	--[StructureField10],
	[MembersCovered],
	[COBRAIndicatorCancelReason],
	--[EligUtil1],
	--[EligUtil2],
	--[EligUtil3],
	--[EligLongUtil1],
	--[LifeFlatAmount],
	--[LifeBenefitFactor],
	--[RiderDepFlag],
	--[RiderCriticalIllness],
	[EndOfRecordDelimiter],
	[DatePolicyNumber],
	[DatePlanVariation],
	[DateReportingCode],
	[DatePlanCode],
	[DateMembersCoveredCode],
	[DateCancelReason],
	[ErrorFlag],
	[ActionFlag] 
)
(
	SELECT	DISTINCT 
			P.mapEmployersID,				--[mapEmployersID],
			P.mapJobsID,					--[mapJobsID],
			P.mapFileLoadLogID,				--[mapFileLoadLogID],
			--								--[RecordID],
			P.PersonsID,					--[PersonsID],
			P.MapperID,						--[PersonsMapperID],
			--								--[DependentsMapperID],
			P.MapperID,						--[MapperID],
			'V1.02',						--[VersionIndicator],
			'BlueOval',						--[SubmissionGroupID],
			'18',							--[RelationshipCode],
			P.SSN,							--[EmployeeID],
			P.SSN,							--[MemberSocialSecurityNumber],
			--								--[FormerEEID],
			--								--[PersonnelID],
			P.HireDate,						--[EmploymentDate],
			P.LastName,						--[MemberLastName],
			P.FirstName,					--[MemberFirstName],
			P.MiddleName,					--[MemberMiddleName],
			P.DateOfBirth,					--[MemberBirthDate],
			P.eeGenderID,					--[MemberGender],
			P.eeMaritalStatusID,			--[MemberMaritalStatus],
			'N',							--[COBFlag],
			--								--[COBDate],
			--								--[Language],
			P.Address,						--[PermanentStreetAddress],
			P.Address2,						--[PermanentStreetAddress2],
			P.City,							--[PermanentCity],
			P.State,						--[PermanentState],
			P.Zip,							--[PermanentZipcode],
			P.Country,						--[PermanentCountryCode],
			P.Address,						--[MailingStreetAddress1],
			P.Address2,						--[MailingStreetAddress2],
			P.City,							--[MailingCity],
			P.State,						--[MailingState],
			P.Zip,							--[MailingZipcode],
			P.Country,						--[MailingCountryCode],
			P.HomePhone,					--[HomePhoneNumber],
			P.DeathDate,					--[DeathDate],
			--								--[XREFPayeeIndicator],
			--								--[XREFPayeeLastName],
			--								--[XREFPayeeFirstName],
			--								--[XREFPayeeSSN],
			--								--[DepartmentNbr],
			--								--[SubDepartmentNbr],
			'E',							--[MemberIndicator],
			PC.PCPName1,					--[PrimaryPhysicianMPINLocation],
			--								--[PrimaryPhysicianStartDate],
			--								--[PrimaryPhysicianStopDate],
			PC.PCPName1,					--[PrimaryPhysicianIPA],
			'72',							--[PrimaryPhysicianCurrentPatientIndicator],
			--							--[MedicareType],
			P.MedicareABeginDate,			--[MedicareAStartDate],
			P.MedicareAEndDate,				--[MedicareAStopDate],
			P.MedicareBBeginDate,			--[MedicareBStartDate],
			P.MedicareBEndDate,				--[MedicareBStopDate],
			--								--[SalaryYear],
			--								--[Salary],
			--								--[SalaryInAreaOOP],
			--								--[SalaryOutAreaOOP],
			--								--[SalaryInAreaDed],
			--								--[SalaryOutAreaDed],
			--								--[ComUtil1],
			--								--[ComUtil2],
			--								--[MemberUtility1],
			--								--[SpecialUtility1],
			'MM',							--[CoverageType],
			PC.CoverageBeginDate,			--[CoverageStartDate],
			PC.CoverageEndDate,				--[CoverageEndDate],
			--								--[CoveragePaidThruDate],
			'0702235',						--[StructureField1],
			'702235',						--[StructureField2],
			'0001',							--[StructureField3],
			'0001',							--[StructureField4],
			'VE',							--[StructureField5],
			--								--[StructureField6],
			--								--[StructureField7],
			--								--[StructureField8],
			--								--[StructureField9],
			--								--[StructureField10],
			PC.eeCoverageLevelsID,			--[MembersCovered],
			'TY',							--[COBRAIndicatorCancelReason],
			--								--[EligUtil1],
			--								--[EligUtil2],
			--								--[EligUtil3],
			--								--[EligLongUtil1],
			--								--[LifeFlatAmount],
			--								--[LifeBenefitFactor],
			--								--[RiderDepFlag],
			--								--[RiderCriticalIllness],
			'|',							--[EndOfRecordDelimiter],
			@dteBaseDate,					--[DatePolicyNumber],
			@dteBaseDate,					--[DatePlanVariation],
			@dteBaseDate,					--[DateReportingCode],
			PC.CoverageBeginDate,			--[DatePlanCode],
			PC.CoverageChangeDate,			--[DateMembersCoveredCode],
			PC.CoverageEndDate,				--[DateCancelReason],
			NULL,							--[ErrorFlag],
			NULL							--[ActionFlag] 
	FROM 	Persons40 P 
			INNER JOIN PersonCoverage40 PC	ON P.PersonsID = PC.PersonsID
			INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
			INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
									AND PC.ProductsID = OPT.ProductsID
	WHERE 	PROD.EmployerKey = '1'
	AND		OPT.EmployerKey = '4'
	AND 	P.mapEmployersID = @intEmployersID
	AND 	P.mapJobsID = @intJobsID
)
		

/************************************************************
--Insert new DEPENDENT Data for DataOutPLICC01UHCDetail
************************************************************/
INSERT INTO DataOutBlueOvalUHCC03Detail
(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[VersionIndicator],
	[SubmissionGroupID],
	[RelationshipCode],
	[EmployeeID],
	[MemberSocialSecurityNumber],
	--[FormerEEID],
	--[PersonnelID],
	--[EmploymentDate],
	[MemberLastName],
	[MemberFirstName],
	[MemberMiddleName],
	[MemberBirthDate],
	[MemberGender],
	[MemberMaritalStatus],
	[COBFlag],
	--[COBDate],
	--[Language],
	[PermanentStreetAddress],
	[PermanentStreetAddress2],
	[PermanentCity],
	[PermanentState],
	[PermanentZipcode],
	[PermanentCountryCode],
	[MailingStreetAddress1],
	[MailingStreetAddress2],
	[MailingCity],
	[MailingState],
	[MailingZipcode],
	[MailingCountryCode],
	[HomePhoneNumber],
	--[DeathDate],
	--[XREFPayeeIndicator],
	--[XREFPayeeLastName],
	--[XREFPayeeFirstName],
	--[XREFPayeeSSN],
	--[DepartmentNbr],
	--[SubDepartmentNbr],
	[MemberIndicator],
	[PrimaryPhysicianMPINLocation],
	--[PrimaryPhysicianStartDate],
	--[PrimaryPhysicianStopDate],
	[PrimaryPhysicianIPA],
	[PrimaryPhysicianCurrentPatientIndicator],
	--[MedicareType],
	[MedicareAStartDate],
	[MedicareAStopDate],
	[MedicareBStartDate],
	[MedicareBStopDate],
	--[SalaryYear],
	--[Salary],
	--[SalaryInAreaOOP],
	--[SalaryOutAreaOOP],
	--[SalaryInAreaDed],
	--[SalaryOutAreaDed],
	--[ComUtil1],
	--[ComUtil2],
	--[MemberUtility1],
	--[SpecialUtility1],
	[CoverageType],
	[CoverageStartDate],
	[CoverageEndDate],
	--[CoveragePaidThruDate],
	[StructureField1],
	[StructureField2],
	[StructureField3],
	[StructureField4],
	[StructureField5],
	--[StructureField6],
	--[StructureField7],
	--[StructureField8],
	--[StructureField9],
	--[StructureField10],
	[MembersCovered],
	[COBRAIndicatorCancelReason],
	--[EligUtil1],
	--[EligUtil2],
	--[EligUtil3],
	--[EligLongUtil1],
	--[LifeFlatAmount],
	--[LifeBenefitFactor],
	--[RiderDepFlag],
	--[RiderCriticalIllness],
	[EndOfRecordDelimiter],
	[DatePolicyNumber],
	[DatePlanVariation],
	[DateReportingCode],
	[DatePlanCode],
	[DateMembersCoveredCode],
	[DateCancelReason],
	[ErrorFlag],
	[ActionFlag] 
)
(
	SELECT	DISTINCT 
			P.mapEmployersID,				--[mapEmployersID],
			P.mapJobsID,					--[mapJobsID],
			P.mapFileLoadLogID,				--[mapFileLoadLogID],
			--								--[RecordID],
			P.PersonsID,					--[PersonsID],
			P.MapperID,						--[PersonsMapperID],
			D.MapperID,						--[DependentsMapperID],
			P.MapperID,						--[MapperID],
			'V1.02',						--[VersionIndicator],
			'BlueOval',						--[SubmissionGroupID],
			D.eeDependentRelationID,		--[RelationshipCode],
			P.SSN,							--[EmployeeID],
			D.SSN,							--[MemberSocialSecurityNumber],
			--								--[FormerEEID],
			--								--[PersonnelID],
			--								--[EmploymentDate],
			D.LastName,						--[MemberLastName],
			D.FirstName,					--[MemberFirstName],
			D.MiddleName,					--[MemberMiddleName],
			D.DateOfBirth,					--[MemberBirthDate],
			D.eeGenderID,					--[MemberGender],
			D.eeMaritalStatusID,			--[MemberMaritalStatus],
			'N',							--[COBFlag],
			--								--[COBDate],
			--								--[Language],
			Address = CASE D.SameAddressAsPerson		--[PermanentStreetAddress],
				WHEN 1 THEN P.Address
				WHEN 0 THEN D.Address
				END,
			Address2 = CASE D.SameAddressAsPerson		--[PermanentStreetAddress2],
				WHEN 1 THEN P.Address2
				WHEN 0 THEN D.Address2
				END,
			City = CASE D.SameAddressAsPerson			--[PermanentCity],
				WHEN 1 THEN P.City
				WHEN 0 THEN D.City
				END,
			State = CASE D.SameAddressAsPerson			--[PermanentState],
				WHEN 1 THEN P.State
				WHEN 0 THEN D.State
				END,
			Zip = CASE D.SameAddressAsPerson			--[PermanentZipcode],
				WHEN 1 THEN P.Zip
				WHEN 0 THEN D.Zip
				END,
			Country = CASE D.SameAddressAsPerson		--[PermanentCountryCode],
				WHEN 1 THEN P.Country
				WHEN 0 THEN D.Country
				END,
			Address = CASE D.SameAddressAsPerson		--[MailingStreetAddress1],
				WHEN 1 THEN P.Address
				WHEN 0 THEN D.Address
				END,
			Address2 = CASE D.SameAddressAsPerson		--[MailingStreetAddress2],
				WHEN 1 THEN P.Address2
				WHEN 0 THEN D.Address2
				END,
			City = CASE D.SameAddressAsPerson			--[MailingCity],
				WHEN 1 THEN P.City
				WHEN 0 THEN D.City
				END,
			State = CASE D.SameAddressAsPerson			--[MailingState],
				WHEN 1 THEN P.State
				WHEN 0 THEN D.State
				END,
			Zip = CASE D.SameAddressAsPerson			--[MailingZipcode],
				WHEN 1 THEN P.Zip
				WHEN 0 THEN D.Zip
				END,
			Country = CASE D.SameAddressAsPerson		--[MailingCountryCode],
				WHEN 1 THEN P.Country
				WHEN 0 THEN D.Country
				END,
			HomePhone = CASE D.SameAddressAsPerson		--[HomePhoneNumber],
				WHEN 1 THEN P.HomePhone
				WHEN 0 THEN D.HomePhone
				END,
			--								--[DeathDate],
			--								--[XREFPayeeIndicator],
			--								--[XREFPayeeLastName],
			--								--[XREFPayeeFirstName],
			--								--[XREFPayeeSSN],
			--								--[DepartmentNbr],
			--								--[SubDepartmentNbr],
			'D',							--[MemberIndicator],
			DC.PCPName1,					--[PrimaryPhysicianMPINLocation],
			--								--[PrimaryPhysicianStartDate],
			--								--[PrimaryPhysicianStopDate],
			DC.PCPName1,					--[PrimaryPhysicianIPA],
			'72',							--[PrimaryPhysicianCurrentPatientIndicator],
			--							--[MedicareType],
			D.MedicareABeginDate,			--[MedicareAStartDate],
			D.MedicareAEndDate,				--[MedicareAStopDate],
			D.MedicareBBeginDate,			--[MedicareBStartDate],
			D.MedicareBEndDate,				--[MedicareBStopDate],
			--								--[SalaryYear],
			--								--[Salary],
			--								--[SalaryInAreaOOP],
			--								--[SalaryOutAreaOOP],
			--								--[SalaryInAreaDed],
			--								--[SalaryOutAreaDed],
			--								--[ComUtil1],
			--								--[ComUtil2],
			--								--[MemberUtility1],
			--								--[SpecialUtility1],
			'MM',							--[CoverageType],
			DC.CoverageBeginDate,			--[CoverageStartDate],
			DC.CoverageEndDate,				--[CoverageEndDate],
			--								--[CoveragePaidThruDate],
			'0702235',						--[StructureField1],
			'702235',						--[StructureField2],
			'0001',							--[StructureField3],
			'0001',							--[StructureField4],
			'VE',							--[StructureField5],
			--								--[StructureField6],
			--								--[StructureField7],
			--								--[StructureField8],
			--								--[StructureField9],
			--								--[StructureField10],
			PC.eeCoverageLevelsID,			--[MembersCovered],
			'TY',							--[COBRAIndicatorCancelReason],
			--								--[EligUtil1],
			--								--[EligUtil2],
			--								--[EligUtil3],
			--								--[EligLongUtil1],
			--								--[LifeFlatAmount],
			--								--[LifeBenefitFactor],
			--								--[RiderDepFlag],
			--								--[RiderCriticalIllness],
			'|',							--[EndOfRecordDelimiter],
			@dteBaseDate,					--[DatePolicyNumber],
			@dteBaseDate,					--[DatePlanVariation],
			@dteBaseDate,					--[DateReportingCode],
			DC.CoverageBeginDate,			--[DatePlanCode],
			DC.CoverageChangeDate,			--[DateMembersCoveredCode],
			DC.CoverageEndDate,				--[DateCancelReason],
			NULL,							--[ErrorFlag],
			NULL							--[ActionFlag] 
	FROM 	Persons40 P 
			INNER JOIN PersonCoverage40 PC	ON P.PersonsID = PC.PersonsID
			INNER JOIN Dependents40	D	ON P.PersonsID = D.PersonsID
			INNER JOIN DependentCoverage40 DC ON D.DependentsID = DC.DependentsID
											AND PC.PersonsCoverageID = DC.PersonsCoverageID
			INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
			INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
									AND PC.ProductsID = OPT.ProductsID
	WHERE 	PROD.EmployerKey = '1'
	AND		OPT.EmployerKey = '4'
	AND		D.IsBeneficiary <> 1
	AND 	D.mapEmployersID = @intEmployersID
	AND		D.mapJobsID = @intJobsID
)	


/***********************************************************************
Update the MedicareType
***********************************************************************/
UPDATE	DO
SET		MedicareType = CASE 
							WHEN MedicareAStartDate IS NOT NULL AND MedicareBStartDate IS NULL THEN 'A'
							WHEN MedicareAStartDate IS NULL AND MEdicareBStartDate IS NOT NULL THEN 'B'
							WHEN MedicareAStartDate IS NOT NULL AND MedicareBStartDate IS NOT NULL THEN 'C'
							END
FROM	DataOutBlueOvalUHCC03Detail DO
WHERE	mapJobsID = @intJobsID
AND		(
			MedicareAStartDate IS NOT NULL OR
			MedicareBStartDate IS NOT NULL
		)

/***********************************************************************
Update the Dates to Last Friday
***********************************************************************/	
UPDATE 	DO
SET 	CoverageStartDate = 
			CASE WHEN   CAST(DatePolicyNumber as datetime) > CAST(DatePlanVariation as datetime)
					AND CAST(DatePolicyNumber as datetime) > CAST(DateReportingCode as datetime)
					AND CAST(DatePolicyNumber as datetime) > CAST(DatePlanCode as datetime)
					AND CAST(DatePolicyNumber as datetime) > CAST(DateMembersCoveredCode as datetime)
					AND CAST(DatePolicyNumber as datetime) > CAST(DateCancelReason as datetime)
						THEN DatePolicyNumber
						
				WHEN    CAST(DatePlanVariation as datetime) > CAST(DateReportingCode as datetime)
					AND CAST(DatePlanVariation as datetime) > CAST(DatePlanCode as datetime)
					AND CAST(DatePlanVariation as datetime) > CAST(DateMembersCoveredCode as datetime)
					AND CAST(DatePlanVariation as datetime) > CAST(DateCancelReason as datetime)
						THEN DatePlanVariation
						
				WHEN 	CAST(DateReportingCode as datetime) > CAST(DatePlanCode as datetime)
					AND CAST(DateReportingCode as datetime) > CAST(DateMembersCoveredCode as datetime)
					AND CAST(DateReportingCode as datetime) > CAST(DateCancelReason as datetime)
						THEN DateReportingCode
						
				WHEN 	CAST(DatePlanCode as datetime) > CAST(DateMembersCoveredCode as datetime)
					AND CAST(DatePlanCode as datetime) > CAST(DateCancelReason as datetime)
						THEN DatePlanCode
						
				WHEN 	CAST(DateMembersCoveredCode as datetime) > CAST(DateCancelReason as datetime)
						THEN DateMembersCoveredCode

				ELSE ISNULL(DateCancelReason,CoverageStartDate)
				
				END
FROM	DataOutBlueOvalUHCC03Detail DO
WHERE 	mapJobsID = @intJobsID

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

