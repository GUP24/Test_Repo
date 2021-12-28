CREATE PROCEDURE  stage.sp_DATAOUT_Blue_Oval_C03_UHC  
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int
										)

/******************************************************************
Purpose :	This Proc will do the Blue Oval Tipton UHC Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		6/17/2002

History:	Thuy Bui					08/19/2003		Modified
										Version 1.17
										We are now include Dental Product "2"
										
			Thuy Bui					09/13/2003		Modified
										Version 1.18
										We are now include 2 more coverage information block
										One is for Prescription Drug and one is for Dental

			Thuy Bui					04/20/2004		Modified
										Version 2004.02
										Added "00" in front of SSN
										Added "0" in front of StructureField1, StructureField2,
										StructureField12, StructureField22, StructureField13, StructureField23

			Thuy Bui					05/17/2004		Modified
										FYI – Please see note from Linda confirming the PCP data should not be included.

										Thanks!

										Lisa
			
			Thuy Bui					06/15/2004		Modified
										Right now the file we produce for Sulphur Springs hardcodes the Plan Variation 
										Code and Reporting Code to 0001, however, it should be 0001 or 0002 depending 
										on which option the EE selected. For Product 1, Option 5 these codes should be 
										0001 and for Product 1, Option 4 these codes should be 0002. 
										
			Richard W Collins			03/18/2005		Modified
										Per TD #3496 replace OrgField2.EmployerKey with EmployersLocationsOptions.EmployerKey
										on the mapping for Plan variation and Reporting Codes
										
Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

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


SET @dteBaseDate = '1/1/2001'

/************************************************************
--Insert new PERSON Data for Subscriber
************************************************************/
INSERT 	INTO DataOutBlueOvalUHCC03Detail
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
		-- [PrimaryPhysicianMPINLocation],
		--[PrimaryPhysicianStartDate],
		--[PrimaryPhysicianStopDate],
		-- [PrimaryPhysicianIPA],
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
		--[CoverageType],
		--[CoverageStartDate],
		--[CoverageEndDate],
		--[CoveragePaidThruDate],
		--[StructureField1],
		--[StructureField2],
		--[StructureField3],
		--[StructureField4],
		--[StructureField5],
		--[StructureField6],
		--[StructureField7],
		--[StructureField8],
		--[StructureField9],
		--[StructureField10],
		--[MembersCovered],
		--[COBRAIndicatorCancelReason],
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
		--[DatePlanCode],
		--[DateMembersCoveredCode],
		--[DateCancelReason],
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
				'V1.20',						--[VersionIndicator],
				OPT.GroupNumber,				--[SubmissionGroupID],
				'18',							--[RelationshipCode],
				'00' + P.SSN,					--[EmployeeID],
				'00' + P.SSN,					--[MemberSocialSecurityNumber],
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
				-- PC.PCPName1,					--[PrimaryPhysicianMPINLocation],
				--								--[PrimaryPhysicianStartDate],
				--								--[PrimaryPhysicianStopDate],
				-- PC.PCPName1,					--[PrimaryPhysicianIPA],
				'72',							--[PrimaryPhysicianCurrentPatientIndicator],
				--								--[MedicareType],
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
				--'MM',							--[CoverageType],
				--PC.CoverageBeginDate,			--[CoverageStartDate],
				--PC.CoverageEndDate,				--[CoverageEndDate],
				--								--[CoveragePaidThruDate],
				--OPT.PolicyNumber,				--[StructureField1],
				--OPT.PolicyNumber,				--[StructureField2],
				--ISNULL(ORG2.EmployerKey,'0001'),							--[StructureField3],
				--ISNULL(ORG2.EmployerKey,'0001'),							--[StructureField4],
				--'VE',							--[StructureField5],
				--								--[StructureField6],
				--								--[StructureField7],
				--								--[StructureField8],
				--								--[StructureField9],
				--								--[StructureField10],
				--PC.eeCoverageLevelsID,			--[MembersCovered],
				--'TY',							--[COBRAIndicatorCancelReason],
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
				--PC.CoverageBeginDate,			--[DatePlanCode],
				--PC.CoverageChangeDate,			--[DateMembersCoveredCode],
				--PC.CoverageEndDate,				--[DateCancelReason],
				NULL,							--[ErrorFlag],
				NULL							--[ActionFlag] 
		FROM 	Persons40 P 
				INNER JOIN PersonCoverage40 PC		ON P.PersonsID = PC.PersonsID
				INNER JOIN camProducts PROD 		ON PC.ProductsID = PROD.ProductsID
				INNER JOIN camOptions OPT 			ON PC.OptionsID = OPT.OptionsID
													AND PC.ProductsID = OPT.ProductsID
				-- LEFT JOIN camOrgFieldsValues31 ORG2 ON P.OrgField2ID = ORG2.OrgFieldID
	--	WHERE 	PROD.EmployerKey = '1'
		WHERE 	PROD.[EmployerKey] IN ('1', '2')
		AND		OPT.CarriersID = 10
		AND		OPT.OptOutFlag = 0
		AND		OPT.PolicyNumber IS NOT NULL
		AND 	P.mapEmployersID = @intEmployersID
		AND 	P.mapJobsID = @intJobsID
		)
		

/************************************************************
		Update PERSON Coverage Data for Subscriber

		Right now the file we produce for Sulphur Springs hardcodes the Plan Variation 
		Code and Reporting Code to 0001, however, it should be 0001 or 0002 depending 
		on which option the EE selected. For Product 1, Option 5 these codes should be 
		0001 and for Product 1, Option 4 these codes should be 0002. 
************************************************************/
-- Medical
UPDATE	DO
SET		[CoverageType] 					= 'MM',
		[CoverageStartDate] 			= PC.[CoverageBeginDate],
		[CoverageChangeDate]			= PC.[CoverageChangeDate],
		[CoverageEndDate]				= PC.[CoverageEndDate],
		[StructureField1] 				= '0' + OPT.[PolicyNumber],				--[StructureField1],]
		[StructureField2]				= '0' + OPT.[PolicyNumber],				--[StructureField2],
--		[StructureField3]				= ISNULL(ORG2.[EmployerKey], '0001'),	--[StructureField3],
--		[StructureField4]				= ISNULL(ORG2.[EmployerKey], '0001'),	--[StructureField4],
		[StructureField3]				= 
			CASE
				WHEN DO.[mapEmployersID] = 56 THEN
					CASE OPT.[EmployerKey]
						WHEN '5' THEN '0001'
						WHEN '4' THEN '0002'
						ELSE ISNULL(ELO.[EmployerKey], '0001')
					END
				ELSE ISNULL(ELO.[EmployerKey], '0001')
			END,																--[StructureField3],
		[StructureField4]				= 
			CASE
				WHEN DO.[mapEmployersID] = 56 THEN
					CASE OPT.[EmployerKey]
						WHEN '5' THEN '0001'
						WHEN '4' THEN '0002'
						ELSE ISNULL(ELO.[EmployerKey], '0001')
					END
				ELSE ISNULL(ELO.[EmployerKey], '0001')
			END,																--[StructureField4],
		[StructureField5]				= 'VE',									--[StructureField5],
		[MembersCovered]				= PC.[eeCoverageLevelsID],				--[MembersCovered],
		-- [COBRAIndicatorCancelReason]	= 'TY',									--[COBRAIndicatorCancelReason],
		[CoverageType2] 				= 'PDG',
		[CoverageStartDate2] 			= PC.[CoverageBeginDate],
		[CoverageChangeDate2]			= PC.[CoverageChangeDate],
		[CoverageEndDate2]				= PC.[CoverageEndDate],
		[StructureField12] 				= '0' + OPT.[PolicyNumber],				--[StructureField1],]
		[StructureField22]				= '0' + OPT.[PolicyNumber],				--[StructureField2],
--		[StructureField32]				= ISNULL(ORG2.[EmployerKey], '0001'),	--[StructureField32],
--		[StructureField42]				= ISNULL(ORG2.[EmployerKey], '0001'),	--[StructureField42],
		[StructureField32]				= 
			CASE
				WHEN DO.[mapEmployersID] = 56 THEN
					CASE OPT.[EmployerKey]
						WHEN '5' THEN '0001'
						WHEN '4' THEN '0002'
						ELSE ISNULL(ELO.[EmployerKey], '0001')
					END
				ELSE ISNULL(ELO.[EmployerKey], '0001')
			END,																--[StructureField32],
		[StructureField42]				= 
			CASE
				WHEN DO.[mapEmployersID] = 56 THEN
					CASE OPT.[EmployerKey]
						WHEN '5' THEN '0001'
						WHEN '4' THEN '0002'
						ELSE ISNULL(ELO.[EmployerKey], '0001')
					END
				ELSE ISNULL(ELO.[EmployerKey], '0001')
			END,																--[StructureField42],
		--[StructureField52]				= 'VE',									--[StructureField5],
		[MembersCovered2]				= PC.[eeCoverageLevelsID]				--[MembersCovered],
		-- [COBRAIndicatorCancelReason2]	= 'TY'									--[COBRAIndicatorCancelReason],
		-- [PrimaryPhysicianMPINLocation]	= PC.[PCPName1],
		-- [PrimaryPhysicianIPA]			= PC.[PCPName1]
FROM 	DataOutBlueOvalUHCC03Detail AS DO
		INNER JOIN	Persons40 AS P			ON 	P.[MapperID] = DO.[MapperID]
		INNER JOIN 	PersonCoverage40 PC		ON 	PC.PersonsID = P.PersonsID
		INNER JOIN 	camProducts PROD 		ON 	PC.ProductsID = PROD.ProductsID
		INNER JOIN 	camOptions OPT 			ON 	PC.OptionsID = OPT.OptionsID
											AND PC.ProductsID = OPT.ProductsID
--
-- 	Per TD#3496, use EmployersLocationOptions.EmployerKey instead of OrgField2
--		LEFT JOIN camOrgFieldsValues31 ORG2 ON 	P.OrgField2ID = ORG2.OrgFieldID
--	
		LEFT JOIN camEmployersLocationOptions ELO ON 	PC.OptionsID = ELO.OptionsID
WHERE	DO.[mapEmployersID] = @intEmployersID
AND 	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NULL
AND 	PROD.[EmployerKey] = '1'
AND		OPT.[CarriersID] = 10
AND		OPT.[OptOutFlag] = 0
AND		OPT.[PolicyNumber] IS NOT NULL


-- Dental
UPDATE	DO
SET		[CoverageType3] 				= 'DEN',
		[CoverageStartDate3] 			= PC.[CoverageBeginDate],
		[CoverageChangeDate3]			= PC.[CoverageChangeDate],
		[CoverageEndDate3]				= PC.[CoverageEndDate],
		[StructureField13] 				= '0' + OPT.[PolicyNumber],				--[StructureField1],]
		[StructureField23]				= '0' + OPT.[PolicyNumber],				--[StructureField2],
		[StructureField33]				= '0003',								--[StructureField3],
		[StructureField43]				= '0003',								--[StructureField4],
		[MembersCovered3]				= PC.[eeCoverageLevelsID]				--[MembersCovered],
		-- [COBRAIndicatorCancelReason3]	= 'TY'									--[COBRAIndicatorCancelReason],
		-- [PrimaryPhysicianMPINLocation]	= ISNULL([PrimaryPhysicianMPINLocation], PC.[PCPName1]),
		-- [PrimaryPhysicianIPA]			= ISNULL([PrimaryPhysicianIPA], PC.[PCPName1])
FROM 	DataOutBlueOvalUHCC03Detail AS DO
		INNER JOIN	Persons40 AS P			ON P.[MapperID] = DO.[MapperID]
		INNER JOIN 	PersonCoverage40 PC		ON PC.PersonsID = P.PersonsID
		INNER JOIN 	camProducts PROD 		ON PC.ProductsID = PROD.ProductsID
		INNER JOIN 	camOptions OPT 			ON PC.OptionsID = OPT.OptionsID
											AND PC.ProductsID = OPT.ProductsID
		LEFT JOIN camOrgFieldsValues31 ORG2 ON P.OrgField2ID = ORG2.OrgFieldID
WHERE	DO.[mapEmployersID] = @intEmployersID
AND 	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NULL
AND 	PROD.[EmployerKey] = '2'
AND		OPT.[CarriersID] = 10
AND		OPT.[OptOutFlag] = 0
AND		OPT.[PolicyNumber] IS NOT NULL


/************************************************************
--Insert new DEPENDENT Data for DataOutPLICC01UHCDetail
************************************************************/
INSERT 	INTO DataOutBlueOvalUHCC03Detail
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
		-- [PrimaryPhysicianMPINLocation],
		--[PrimaryPhysicianStartDate],
		--[PrimaryPhysicianStopDate],
		-- [PrimaryPhysicianIPA],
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
		--[CoverageType],
		--[CoverageStartDate],
		--[CoverageEndDate],
		--[CoveragePaidThruDate],
		--[StructureField1],
		--[StructureField2],
		--[StructureField3],
		--[StructureField4],
		--[StructureField5],
		--[StructureField6],
		--[StructureField7],
		--[StructureField8],
		--[StructureField9],
		--[StructureField10],
		--[MembersCovered],
		--[COBRAIndicatorCancelReason],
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
		--[DatePlanCode],
		--[DateMembersCoveredCode],
		--[DateCancelReason],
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
				D.MapperID,						--[MapperID],
				'V1.20',						--[VersionIndicator],
				OPT.GroupNumber,				--[SubmissionGroupID],
				D.eeDependentRelationID,		--[RelationshipCode],
				'00' + P.SSN,					--[EmployeeID],
				'00' + D.SSN,					--[MemberSocialSecurityNumber],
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
				-- DC.PCPName1,					--[PrimaryPhysicianMPINLocation],
				--								--[PrimaryPhysicianStartDate],
				--								--[PrimaryPhysicianStopDate],
				-- DC.PCPName1,					--[PrimaryPhysicianIPA],
				'72',							--[PrimaryPhysicianCurrentPatientIndicator],
				--								--[MedicareType],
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
				-- 'MM',							--[CoverageType],
				--DC.CoverageBeginDate,			--[CoverageStartDate],
				--DC.CoverageEndDate,				--[CoverageEndDate],
				--								--[CoveragePaidThruDate],
				--OPT.PolicyNumber,				--[StructureField1],
				--OPT.PolicyNumber,				--[StructureField2],
				--ISNULL(ORG2.EmployerKey,'0001'),							--[StructureField3],
				--ISNULL(ORG2.EmployerKey,'0001'),							--[StructureField4],
				--'VE',							--[StructureField5],
				--								--[StructureField6],
				--								--[StructureField7],
				--								--[StructureField8],
				--								--[StructureField9],
				--								--[StructureField10],
				--PC.eeCoverageLevelsID,			--[MembersCovered],
				--'TY',							--[COBRAIndicatorCancelReason],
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
				--DC.CoverageBeginDate,			--[DatePlanCode],
				--DC.CoverageChangeDate,			--[DateMembersCoveredCode],
				--DC.CoverageEndDate,				--[DateCancelReason],
				NULL,							--[ErrorFlag],
				NULL							--[ActionFlag] 
		FROM 	Persons40 P 
				INNER JOIN PersonCoverage40 PC		ON 	P.PersonsID = PC.PersonsID
				INNER JOIN Dependents40	D			ON 	P.PersonsID = D.PersonsID
				INNER JOIN DependentCoverage40 DC 	ON 	D.DependentsID = DC.DependentsID
													AND PC.PersonsCoverageID = DC.PersonsCoverageID
				INNER JOIN camProducts PROD 		ON 	PC.ProductsID = PROD.ProductsID
				INNER JOIN camOptions OPT 			ON 	PC.OptionsID = OPT.OptionsID
													AND PC.ProductsID = OPT.ProductsID
				-- LEFT JOIN camOrgFieldsValues31 ORG2 ON P.OrgField2ID = ORG2.OrgFieldID
	--	WHERE 	PROD.EmployerKey = '1'
		WHERE 	PROD.[EmployerKey] IN ('1', '2')
		AND		OPT.CarriersID = 10
		AND		OPT.OptOutFlag = 0
		AND		OPT.PolicyNumber IS NOT NULL
		AND		D.IsBeneficiary != 1
		AND 	D.mapEmployersID = @intEmployersID
		AND		D.mapJobsID = @intJobsID
	)	


/************************************************************
		Update Coverage Data for Dependent

		Right now the file we produce for Sulphur Springs hardcodes the Plan Variation 
		Code and Reporting Code to 0001, however, it should be 0001 or 0002 depending 
		on which option the EE selected. For Product 1, Option 5 these codes should be 
		0001 and for Product 1, Option 4 these codes should be 0002. 
************************************************************/
-- Medical
UPDATE	DO
SET		[CoverageType] 					= 'MM',
		[CoverageStartDate] 			= DC.[CoverageBeginDate],
		[CoverageChangeDate]			= DC.[CoverageChangeDate],
		[CoverageEndDate]				= DC.[CoverageEndDate],
		[StructureField1] 				= '0' + OPT.[PolicyNumber],				--[StructureField1],]
		[StructureField2]				= '0' + OPT.[PolicyNumber],				--[StructureField2],
--		[StructureField3]				= ISNULL(ORG2.[EmployerKey], '0001'),	--[StructureField3],
--		[StructureField4]				= ISNULL(ORG2.[EmployerKey], '0001'),	--[StructureField4],
		[StructureField3]				= 
			CASE
				WHEN DO.[mapEmployersID] = 56 THEN
					CASE OPT.[EmployerKey]
						WHEN '5' THEN '0001'
						WHEN '4' THEN '0002'
						ELSE ISNULL(ELO.[EmployerKey], '0001')
					END
				ELSE ISNULL(ELO.[EmployerKey], '0001')
			END,																--[StructureField3],
		[StructureField4]				= 
			CASE
				WHEN DO.[mapEmployersID] = 56 THEN
					CASE OPT.[EmployerKey]
						WHEN '5' THEN '0001'
						WHEN '4' THEN '0002'
						ELSE ISNULL(ELO.[EmployerKey], '0001')
					END
				ELSE ISNULL(ELO.[EmployerKey], '0001')
			END,																--[StructureField4],
		[StructureField5]				= 'VE',									--[StructureField5],
		[MembersCovered]				= PC.[eeCoverageLevelsID],				--[MembersCovered],
		--[COBRAIndicatorCancelReason]	= 'TY',									--[COBRAIndicatorCancelReason],
		[CoverageType2] 				= 'PDG',
		[CoverageStartDate2] 			= DC.[CoverageBeginDate],
		[CoverageChangeDate2]			= DC.[CoverageChangeDate],
		[CoverageEndDate2]				= DC.[CoverageEndDate],
		[StructureField12] 				= '0' + OPT.[PolicyNumber],				--[StructureField1],]
		[StructureField22]				= '0' + OPT.[PolicyNumber],				--[StructureField2],
--		[StructureField32]				= ISNULL(ORG2.[EmployerKey], '0001'),	--[StructureField32],
--		[StructureField42]				= ISNULL(ORG2.[EmployerKey], '0001'),	--[StructureField42],
		[StructureField32]				= 
			CASE
				WHEN DO.[mapEmployersID] = 56 THEN
					CASE OPT.[EmployerKey]
						WHEN '5' THEN '0001'
						WHEN '4' THEN '0002'
						ELSE ISNULL(ELO.[EmployerKey], '0001')
					END
				ELSE ISNULL(ELO.[EmployerKey], '0001')
			END,																--[StructureField32],
		[StructureField42]				= 
			CASE
				WHEN DO.[mapEmployersID] = 56 THEN
					CASE OPT.[EmployerKey]
						WHEN '5' THEN '0001'
						WHEN '4' THEN '0002'
						ELSE ISNULL(ELO.[EmployerKey], '0001')
					END
				ELSE ISNULL(ELO.[EmployerKey], '0001')
			END,																--[StructureField42],
		--[StructureField52]				= 'VE',									--[StructureField5],
		[MembersCovered2]				= PC.[eeCoverageLevelsID]				--[MembersCovered],
		--[COBRAIndicatorCancelReason2]	= 'TY'									--[COBRAIndicatorCancelReason],
		-- [PrimaryPhysicianMPINLocation]	= DC.[PCPName1],
		-- [PrimaryPhysicianIPA]			= DC.[PCPName1]
FROM 	DataOutBlueOvalUHCC03Detail AS DO
		INNER JOIN	Persons40 AS P			ON 	P.[MapperID] = DO.[PersonsMapperID]
		INNER JOIN PersonCoverage40 PC		ON 	P.PersonsID = PC.PersonsID
		INNER JOIN Dependents40	D			ON 	D.[MapperID] = DO.[MapperID]
											AND	D.[PersonsID] = P.[PersonsID]
		INNER JOIN DependentCoverage40 DC 	ON 	D.DependentsID = DC.DependentsID
											AND PC.PersonsCoverageID = DC.PersonsCoverageID
		INNER JOIN camProducts PROD 		ON 	PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT 			ON 	PC.OptionsID = OPT.OptionsID
											AND PC.ProductsID = OPT.ProductsID
--
-- 	Per TD#3496, use EmployersLocationOptions.EmployerKey instead of OrgField2
--		LEFT JOIN camOrgFieldsValues31 ORG2 ON 	P.OrgField2ID = ORG2.OrgFieldID
--	
		LEFT JOIN camEmployersLocationOptions ELO ON 	PC.OptionsID = ELO.OptionsID
WHERE	DO.[mapEmployersID] = @intEmployersID
AND 	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NOT NULL
AND 	PROD.[EmployerKey] = '1'
AND		OPT.[CarriersID] = 10
AND		OPT.[OptOutFlag] = 0
AND		OPT.[PolicyNumber] IS NOT NULL
AND		D.[IsBeneficiary] != 1


-- Dental
UPDATE	DO
SET		[CoverageType3] 				= 'DEN',
		[CoverageStartDate3] 			= DC.[CoverageBeginDate],
		[CoverageChangeDate3]			= DC.[CoverageChangeDate],
		[CoverageEndDate3]				= DC.[CoverageEndDate],
		[StructureField13] 				= '0' + OPT.[PolicyNumber],				--[StructureField1],
		[StructureField23]				= '0' + OPT.[PolicyNumber],				--[StructureField2],
		[StructureField33]				= '0003',								--[StructureField3],
		[StructureField43]				= '0003',								--[StructureField4],
		[MembersCovered3]				= PC.[eeCoverageLevelsID]				--[MembersCovered],
		--[COBRAIndicatorCancelReason3]	= 'TY'							--[COBRAIndicatorCancelReason],
		-- [PrimaryPhysicianMPINLocation]	= ISNULL([PrimaryPhysicianMPINLocation], DC.[PCPName1]),
		-- [PrimaryPhysicianIPA]			= ISNULL([PrimaryPhysicianIPA], DC.[PCPName1])
FROM 	DataOutBlueOvalUHCC03Detail AS DO
		INNER JOIN	Persons40 AS P			ON 	P.[MapperID] = DO.[PersonsMapperID]
		INNER JOIN PersonCoverage40 PC		ON 	P.PersonsID = PC.PersonsID
		INNER JOIN Dependents40	D			ON 	D.[MapperID] = DO.[MapperID]
											AND	D.[PersonsID] = P.[PersonsID]
		INNER JOIN DependentCoverage40 DC 	ON 	D.DependentsID = DC.DependentsID
											AND PC.PersonsCoverageID = DC.PersonsCoverageID
		INNER JOIN camProducts PROD 		ON 	PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT 			ON 	PC.OptionsID = OPT.OptionsID
											AND PC.ProductsID = OPT.ProductsID
		LEFT JOIN camOrgFieldsValues31 ORG2 ON 	P.OrgField2ID = ORG2.OrgFieldID
WHERE	DO.[mapEmployersID] = @intEmployersID
AND 	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NOT NULL
AND 	PROD.[EmployerKey] = '2'
AND		OPT.[CarriersID] = 10
AND		OPT.[OptOutFlag] = 0
AND		OPT.[PolicyNumber] IS NOT NULL
AND		D.[IsBeneficiary] != 1


/***********************************************************************
Update the MedicareType
***********************************************************************/
UPDATE	DO
SET		MedicareType = 
			CASE 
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
-- HTB ADDED
/*
UPDATE	DO
SET		[DatePlanCode] = [dbo].[mapMax3Date]([CoverageStartDate], [CoverageStartDate2], [CoverageStartDate3])
FROM	DataOutBlueOvalUHCC03Detail DO
WHERE 	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[DateMembersCoveredCode] = [dbo].[mapMax3Date]([CoverageChangeDate], [CoverageChangeDate2], [CoverageChangeDate3])
FROM	DataOutBlueOvalUHCC03Detail DO
WHERE 	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[DateCancelReason] = [dbo].[mapMax3Date]([CoverageEndDate], [CoverageEndDate2], [CoverageEndDate3])
FROM	DataOutBlueOvalUHCC03Detail DO
WHERE 	[mapJobsID] = @intJobsID
*/

UPDATE 	DO
SET 	[CoverageStartDate] = [dbo].[mapMaxDate](
													[dbo].[mapMax3Date](
																		CAST(DatePolicyNumber 	AS datetime),
																		CAST(DatePlanVariation 	AS datetime),
																		CAST(DateReportingCode 	AS datetime)
																		),
													[dbo].[mapMax3Date](
																		CAST(CoverageStartDate 	AS datetime),
																		CAST(CoverageChangeDate AS datetime),
																		CAST(CoverageEndDate 	AS datetime)
																		)
													)
FROM	DataOutBlueOvalUHCC03Detail DO
WHERE 	mapJobsID = @intJobsID
AND		[CoverageType] IS NOT NULL


UPDATE 	DO
SET 	[CoverageStartDate2] = [dbo].[mapMaxDate](
													[dbo].[mapMax3Date](
																		CAST(DatePolicyNumber 		AS datetime),
																		CAST(DatePlanVariation 		AS datetime),
																		CAST(DateReportingCode 		AS datetime)
																		),
													[dbo].[mapMax3Date](
																		CAST(CoverageStartDate2 	AS datetime),
																		CAST(CoverageChangeDate2 	AS datetime),
																		CAST(CoverageEndDate2 		AS datetime)
																		)
													)
FROM	DataOutBlueOvalUHCC03Detail DO
WHERE 	mapJobsID = @intJobsID
AND		[CoverageType2] IS NOT NULL


UPDATE 	DO
SET 	[CoverageStartDate3] = [dbo].[mapMaxDate](
													[dbo].[mapMax3Date](
																		CAST(DatePolicyNumber 		AS datetime),
																		CAST(DatePlanVariation		AS datetime),
																		CAST(DateReportingCode 		AS datetime)
																		),
													[dbo].[mapMax3Date](
																		CAST(CoverageStartDate3 	AS datetime),
																		CAST(CoverageChangeDate3 	AS datetime),
																		CAST(CoverageEndDate3 		AS datetime)
																		)
													)
FROM	DataOutBlueOvalUHCC03Detail DO
WHERE 	mapJobsID = @intJobsID
AND		[CoverageType3] IS NOT NULL






go
dba.stagetodbo
go
