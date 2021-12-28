create procedure stage.sp_DATAOUT_Northside_C12_Humana_BasicLife 
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID		int
	DECLARE	@intJobsID 			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 24
	SET @intJobsID 				= 439
	SET @intFileLoadLogID		= -1
*/


SET NOCOUNT ON

--Purge the data for the load
DELETE
FROM	DataOutNorthsideC12HumanaBasicLife
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutNorthsideC12HumanaBasicLife --
************************************************************/
INSERT	INTO DataOutNorthsideC12HumanaBasicLife(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[AdminstratorNumber],
		[CompanyNumber],
		[FileCreationDate],
		[FileCreationTime],
		[TransactionType],
		[TransactionCreationDate],
		[TransactionCreationTime],
		[SubscriberID],
		[SubscriberSocSecNum],
		[SubscriberOldSocSecNum],
		[MemberID],
		[UniversalPersonID],
		[MemberNamePrefix],
		[MemberFirstName],
		[MemberMiddleName],
		[MemberLastName],
		[MemberNameSuffix],
		[MemberSocSecNum],
		[MemberDateOfBirth],
		[MemberAddressLine1],
		[MemberAddressLine2],
		[MemberAddressLine3],
		[MemberAddressLine4],
		[MemberCity],
		[MemberState],
		[MemberZipCode],
		[MemberZipCodePlus],
		[MemberCountyCode],
		[MemberCounty],
		[MemberCountryCode],
		[MemberHomeAddressEffectiveDate],
		[MemberOtherAddressTypeCode],
		[MemberOtherAddressLine1],
		[MemberOtherAddressLine2],
		[MemberOtherAddressLine3],
		[MemberOtherAddressLine4],
		[MemberOtherAddressCity],
		[MemberOtherAddressState],
		[MemberOtherAddressZipCode],
		[MemberOtherAddressZipCodePlus],
		[MemberOtherAddressCountyCode],
		[MemberOtherAddressCounty],
		[MemberOtherAddressCountryCode],
		[MemberOtherAddressEffectiveDate],
		[MemberHomePhone],
		[MemberWorkPhone],
		[MemberEmailTypeCode],
		[MemberEmailAddress],
		[RelationshipToSubscriber],
		[RelationshipEffectiveDate],
		[RelationshipTermDate],
		[MemberMaritalStatus],
		[MemberDateOfMarriage],
		[MemberDomesticPartnerDependentRelationshipIndicator],
		[MemberGenderCode],
		[MemberSmokeIndicator],
		[FullTimeStudentIndicator],
		[WrittenLanguagePreference],
		[VerbalLanguagePreference],
		[DisabilityIndicator],
		[MemberDeceasedDate],
		[MemberContactFirstName],
		[MemberContactLastName],
		[MemberContactMiddleInitial],
		[MemberContactPhone1],
		[MemberContactPhone2],
		[DateOfHire],
		[EmploymentStatusCode],
		[EmployeeClass],
		[DateOfEligibility],
		[DateOfTermination],
		[AffiliationType],
		[Occupation],
		[WorkHours],
		[SalaryAmount],
		[GroupID],
		[BenefitID],
		[CategoryID],
		[CustomerBenefitDescription],
		[CategoryEffectiveDate],
		[BenefitEffectiveDate],
		[OriginalSignatureDate],
		[MemberEnrollmentEventCode],
		[MemberEnrollmentEventDate],
		[BenefitTerminationDate],
		[BenefitTerminationReason],
		[CoverageTypeCode],
		[CoverageTypeEffectiveDate],
		[CoverageTypeTerminationDate],
		[CoverageContinuationCode],
		[CoverageContinuationQualifyingEvent],
		[CoverageContinuationQualifyingDate],
		[ExplanationOfBenefitsIndicator],
		[EnrollmentTypeCode],
		[ServiceAreaCode],
		[PCPNumber],
		[PCPTaxID],
		[PCPName],
		[PCPAddressLine1],
		[PCPAddressLine2],
		[PCPCity],
		[PCPState],
		[PCPZip],
		[PCPZipPlus],
		[PCPNewPatientIndicator],
		[PCPTypeCode],
		[PCPDesignationEffectiveDate],
		[PCPDesignationTerminationDate],
		[OtherCoverageGroupCoverageIndicator],
		[OtherCoverageSubscriberFirstName],
		[OtherCoverageSubscriberMiddleName],
		[OtherCoverageSubscriberLastName],
		[OtherCoverageSubscriberStreetAddress],
		[OtherCoverageSubscriberCityName],
		[OtherCoverageSubscriberStateCode],
		[OtherCoverageSubscriberZipCode],
		[OtherCoverageSubscriberZipCodePlus],
		[OtherCoverageSubscriberPhoneNumber],
		[OtherCoverageSubscriberEmployeeStatus],
		[OtherCoverageSubscriberRelationshipCode],
		[OtherCoverageSubscriberMaritalStatus],
		[OtherCoverageSubscriberDependentCustody],
		[OtherCoverageSubscriberDivorceDecree],
		[OtherCoverageProductType],
		[OtherCoverageInsuranceCarrier],
		[OtherCoveragePolicyID],
		[OtherCoverageInsuredID],
		[OtherCoverageEffectiveDate],
		[OtherCoverageInsuredInsCovType],
		[OtherCoverageCarrierStreet],
		[OtherCoverageCarrierCity],
		[OtherCoverageCarrierStateCode],
		[OtherCoverageCarrierZipCode],
		[OtherCoverageCarrierZipCodePlus],
		[OtherCoverageCarrierPhone],
		[OtherCoverageTerminationReasonCode],
		[OtherCoverageContinuationOfBenefitsLiabilityIndicator],
		[CustomerCommentTypeCode],
		[CustomerComment],
		[NotUsed1],
		[MedicareEligibility],
		[MedicareCarveOutIndicator],
		[MedicareID],
		[WorkingAgedIndicatore],
		[WorkingAgedDate],
		[MedicarePartAIndicator],
		[MedicarePartAEligibilityDate],
		[MedicarePartBIndicator],
		[MedicarePartBEligibilityDate],
		[MedicareGoldTypeIndicator],
		[MedicarePrimaryIndicator],
		[MedicareSuppIndicator],
		[MedicareOtherIndicator],
		[MedicareReplIndicator],
		[MedicareGrtrBenIndicator],
		[MedicareGuaranteeIssueAmountIndicator],
		[MedicareOldGroupNumber],
		[MedicareElectionTypeCode],
		[MedicalConditionCode1],
		[MedicalConditionCode1EffectiveDate],
		[MedicalConditionCode1EndDate],
		[MedicalConditionCode2],
		[MedicalConditionCode2EffectiveDate],
		[MedicalConditionCode2EndDate],
		[HealthcareEncounter1],
		[HealthcareEncounter1EffectiveDate],
		[HealthcareEncounter1EndDate],
		[HealthcareEncounter2],
		[HealthcareEncounter2EffectiveDate],
		[HealthcareEncounter2EndDate],
		[PowerOfAttorneyFirstName],
		[PowerOfAttorneyLastName],
		[PowerOfAttorneyPhoneNumber],
		[MedicalProductIndicator],
		[DentalProductIndicator],
		[BasicLifeProductIndicator],
		[VoluntaryLifeProductIndicator],
		[BasicDependentLifeProductIndicator],
		[VoluntaryDependentLifeProductIndicator],
		[FlexSpendMedicalProductIndicator],
		[FlexSpendDependentCareProductIndicator],
		[ShortTermDisabilityProductIndicator],
		[VisionProductIndicator],
		[RXProductIndicator],
		[Reserve2ProductIndicator],
		[Reserve3ProductIndicator],
		[Reserve4ProductIndicator],
		[Reserve5ProductIndicator],
		[FlexSpendMedicalAmount],
		[FlexSpendDependentCareAmount],
		[VoluntaryLifeRequestAmount],
		[VoluntaryLifeAllowedAmount],
		[VoluntaryLifeClass],
		[PrimaryBeneficiarySocialSecurityNumber],
		[PrimaryBeneficiaryFirstName],
		[PrimaryBeneficiaryMiddleName],
		[PrimaryBeneficiaryLastName],
		[PrimaryBeneficiaryStreet],
		[PrimaryBeneficiaryCityName],
		[PrimaryBeneficiaryState],
		[PrimaryBeneficiaryZipCode],
		[PrimaryBeneficiaryZipCodePlus],
		[PrimaryBeneficiaryRelationshipCode],
		[SecondaryBeneficiarySocialSecurityNumber],
		[SecondaryBeneficiaryFirstName],
		[SecondaryBeneficiaryMiddleName],
		[SecondaryBeneficiaryLastName],
		[SecondaryBeneficiaryStreet],
		[SecondaryBeneficiaryCityName],
		[SecondaryBeneficiaryState],
		[SecondaryBeneficiaryZipCode],
		[SecondaryBeneficiaryZipCodePlus],
		[SecondaryBeneficiaryRelationshipCode],
		[PriorInsuranceFirstOccurrenceIndicator],
		[PriorInsuranceFirstOccurrenceCarrierName],
		[PriorInsuranceFirstOccurrenceGroup],
		[PriorInsuranceFirstOccurrenceID],
		[PriorInsuranceFirstOccurrenceEffectiveDate],
		[PriorInsuranceFirstOccurrenceEndDate],
		[PriorInsuranceFirstOccurrenceOrthoIndicator],
		[PriorInsuranceFirstOccurrenceCarrierStreet],
		[PriorInsuranceFirstOccurrenceCarrierCity],
		[PriorInsuranceFirstOccurrenceCarrierStateCode],
		[PriorInsuranceFirstOccurrenceCarrierZipCode],
		[PriorInsuranceFirstOccurrenceCarrierZipCodePlus],
		[PriorInsuranceFirstOccurrenceCarrierPhone],
		[PriorInsuranceSecondOccurrenceIndicator],
		[PriorInsuranceSecondOccurrenceCarrierName],
		[PriorInsuranceSecondOccurrenceGroup],
		[PriorInsuranceSecondOccurrenceID],
		[PriorInsuranceSecondOccurrenceEffectiveDate],
		[PriorInsuranceSecondOccurrenceEndDate],
		[PriorInsuranceSecondOccurrenceOrthoIndicator],
		[PriorInsuranceSecondOccurrenceCarrierStreet],
		[PriorInsuranceSecondOccurrenceCarrierCity],
		[PriorInsuranceSecondOccurrenceCarrierStateCode],
		[PriorInsuranceSecondOccurrenceCarrierZipCode],
		[PriorInsuranceSecondOccurrenceCarrierZipCodePlus],
		[PriorInsuranceSecondOccurrenceCarrierPhone],
		[PaymentOptionIndicator],
		[PaymentBankName],
		[PaymentAccountNumber],
		[PaymentAccountTypeCode],
		[PaymentRoutingNumber],
		[PaymentMonthlyPremium],
		[PaymentCheckNumber],
		[PaymentMoneyOrderNumber],
		[NotUsed2],
		[NotUsed3],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(SELECT DISTINCT 
				@intEmployersID,									-- [mapEmployersID]
				@intJobsID, 										-- [mapJobsID]
				@intFileLoadLogID,									-- [mapFileLoadLogID]
				-- [RecordID],										-- [RecordID]
				[P].[PersonsID], 									-- [PersonsID]
				[P].[MapperID], 									-- [SubscriberMapperID]
				1, 													-- [IsSubscriber]
				[P].[MapperID], 									-- [PersonsMapperID]
				[D].[MapperID], 									-- [DependentsMapperID]
				[D].[MapperID], 									-- [MapperID]
				'702958124', 										-- [AdminstratorNumber]
				NULL, 												-- [CompanyNumber]
				GETDATE(), 											-- [FileCreationDate]
				GETDATE(), 											-- [FileCreationTime]
				NULL, 												-- [TransactionType]
				GETDATE(), 											-- [TransactionCreationDate]
				GETDATE(), 											-- [TransactionCreationTime]
				[P].[SSN], 											-- [SubscriberID]
				[P].[SSN], 											-- [SubscriberSocSecNum]
				NULL, 												-- [SubscriberOldSocSecNum]
				[P].[SSN], 											-- [MemberID]
				NULL, 												-- [UniversalPersonID]
				NULL, 												-- [MemberNamePrefix]
				[P].[FirstName], 									-- [MemberFirstName]
				[P].[MiddleName], 									-- [MemberMiddleName]
				[P].[LastName], 									-- [MemberLastName]
				[P].[NameSuffix], 									-- [MemberNameSuffix]
				[P].[SSN], 											-- [MemberSocSecNum]
				[P].[DateOfBirth], 									-- [MemberDateOfBirth]
				[P].[Address], 										-- [MemberAddressLine1]
				[P].[Address2], 									-- [MemberAddressLine2]
				NULL, 												-- [MemberAddressLine3]
				NULL, 												-- [MemberAddressLine4]
				[P].[City], 										-- [MemberCity]
				[P].[State], 										-- [MemberState]
				[P].[Zip], 											-- [MemberZipCode]
				[P].[Zip], 											-- [MemberZipCodePlus]
				NULL, 												-- [MemberCountyCode]
				[P].[County], 										-- [MemberCounty]
				'USA', 												-- [MemberCountryCode]
				[P].[AddressChangeDate], 							-- [MemberHomeAddressEffectiveDate]
				NULL, 												-- [MemberOtherAddressTypeCode]
				NULL, 												-- [MemberOtherAddressLine1]
				NULL, 												-- [MemberOtherAddressLine2]
				NULL, 												-- [MemberOtherAddressLine3]
				NULL, 												-- [MemberOtherAddressLine4]
				NULL, 												-- [MemberOtherAddressCity]
				NULL, 												-- [MemberOtherAddressState]
				NULL, 												-- [MemberOtherAddressZipCode]
				NULL, 												-- [MemberOtherAddressZipCodePlus]
				NULL, 												-- [MemberOtherAddressCountyCode]
				NULL, 												-- [MemberOtherAddressCounty]
				NULL, 												-- [MemberOtherAddressCountryCode]
				NULL, 												-- [MemberOtherAddressEffectiveDate]
				[P].[HomePhone], 									-- [MemberHomePhone]
				[P].[WorkPhone], 									-- [MemberWorkPhone]
				NULL, 												-- [MemberEmailTypeCode]
				NULL, 												-- [MemberEmailAddress]
				'00', 												-- [RelationshipToSubscriber]
				NULL, 												-- [RelationshipEffectiveDate]
				NULL, 												-- [RelationshipTermDate]
				[P].[eeMaritalStatusID], 							-- [MemberMaritalStatus]
				NULL, 												-- [MemberDateOfMarriage]
				NULL, 												-- [MemberDomesticPartnerDependentRelationshipIndicator]
				[P].[eeGenderID], 									-- [MemberGenderCode]
				NULL, 												-- [MemberSmokeIndicator]
				NULL, 												-- [FullTimeStudentIndicator]
				NULL, 												-- [WrittenLanguagePreference]
				NULL, 												-- [VerbalLanguagePreference]
				NULL, 												-- [DisabilityIndicator]
				NULL, 												-- [MemberDeceasedDate]
				NULL, 												-- [MemberContactFirstName]
				NULL, 												-- [MemberContactLastName]
				NULL, 												-- [MemberContactMiddleInitial]
				NULL, 												-- [MemberContactPhone1]
				NULL, 												-- [MemberContactPhone2]
				[P].[HireDate], 									-- [DateOfHire]
				'FT', 												-- [EmploymentStatusCode]
				NULL, 												-- [EmployeeClass]
				[PC].[CoverageChangeDate], 							-- [DateOfEligibility]
				[P].[TerminationDate], 								-- [DateOfTermination]
				'EE', 												-- [AffiliationType]
				NULL, 												-- [Occupation]
				NULL, 												-- [WorkHours]
				NULL, 												-- [SalaryAmount]
				'7022450', 											-- [GroupID]
				'050007601', 										-- [BenefitID]
				NULL, 												-- [CategoryID]
				NULL, 												-- [CustomerBenefitDescription]
				[PC].[CoverageChangeDate], 							-- [CategoryEffectiveDate]
				[PC].[CoverageChangeDate], 							-- [BenefitEffectiveDate]
				NULL, 												-- [OriginalSignatureDate]
				NULL, 												-- [MemberEnrollmentEventCode]
				[PC].[EventDate], 									-- [MemberEnrollmentEventDate]
				[PC].[CoverageEndDate], 							-- [BenefitTerminationDate]
				NULL, 												-- [BenefitTerminationReason]
				'01', 												-- [CoverageTypeCode]
				[PC].[CoverageChangeDate], 							-- [CoverageTypeEffectiveDate]
				[PC].[CoverageEndDate], 							-- [CoverageTypeTerminationDate]
				NULL, 												-- [CoverageContinuationCode]
				NULL, 												-- [CoverageContinuationQualifyingEvent]
				NULL, 												-- [CoverageContinuationQualifyingDate]
				NULL, 												-- [ExplanationOfBenefitsIndicator]
				NULL, 												-- [EnrollmentTypeCode]
				NULL, 												-- [ServiceAreaCode]
				NULL, 												-- [PCPNumber]
				NULL, 												-- [PCPTaxID]
				[PC].[PCPName1], 									-- [PCPName]
				NULL, 												-- [PCPAddressLine1]
				NULL, 												-- [PCPAddressLine2]
				NULL, 												-- [PCPCity]
				NULL, 												-- [PCPState]
				NULL, 												-- [PCPZip]
				NULL, 												-- [PCPZipPlus]
				NULL, 												-- [PCPNewPatientIndicator]
				NULL, 												-- [PCPTypeCode]
				NULL, 												-- [PCPDesignationEffectiveDate]
				NULL, 												-- [PCPDesignationTerminationDate]
				'N', 												-- [OtherCoverageGroupCoverageIndicator]
				NULL, 												-- [OtherCoverageSubscriberFirstName]
				NULL, 												-- [OtherCoverageSubscriberMiddleName]
				NULL, 												-- [OtherCoverageSubscriberLastName]
				NULL, 												-- [OtherCoverageSubscriberStreetAddress]
				NULL, 												-- [OtherCoverageSubscriberCityName]
				NULL, 												-- [OtherCoverageSubscriberStateCode]
				NULL, 												-- [OtherCoverageSubscriberZipCode]
				NULL, 												-- [OtherCoverageSubscriberZipCodePlus]
				NULL, 												-- [OtherCoverageSubscriberPhoneNumber]
				NULL, 												-- [OtherCoverageSubscriberEmployeeStatus]
				NULL, 												-- [OtherCoverageSubscriberRelationshipCode]
				NULL, 												-- [OtherCoverageSubscriberMaritalStatus]
				NULL, 												-- [OtherCoverageSubscriberDependentCustody]
				'N', 												-- [OtherCoverageSubscriberDivorceDecree]
				NULL, 												-- [OtherCoverageProductType]
				NULL, 												-- [OtherCoverageInsuranceCarrier]
				NULL, 												-- [OtherCoveragePolicyID]
				NULL, 												-- [OtherCoverageInsuredID]
				NULL, 												-- [OtherCoverageEffectiveDate]
				NULL, 												-- [OtherCoverageInsuredInsCovType]
				NULL, 												-- [OtherCoverageCarrierStreet]
				NULL, 												-- [OtherCoverageCarrierCity]
				NULL, 												-- [OtherCoverageCarrierStateCode]
				NULL, 												-- [OtherCoverageCarrierZipCode]
				NULL, 												-- [OtherCoverageCarrierZipCodePlus]
				NULL, 												-- [OtherCoverageCarrierPhone]
				NULL, 												-- [OtherCoverageTerminationReasonCode]
				'N', 												-- [OtherCoverageContinuationOfBenefitsLiabilityIndicator]
				NULL, 												-- [CustomerCommentTypeCode]
				NULL, 												-- [CustomerComment]
				NULL, 												-- [NotUsed1]
				'N', 												-- [MedicareEligibility]
				'N', 												-- [MedicareCarveOutIndicator]
				NULL, 												-- [MedicareID]
				'N', 												-- [WorkingAgedIndicatore]
				NULL, 												-- [WorkingAgedDate]
				'N', 												-- [MedicarePartAIndicator]
				NULL, 												-- [MedicarePartAEligibilityDate]
				'N', 												-- [MedicarePartBIndicator]
				NULL, 												-- [MedicarePartBEligibilityDate]
				NULL, 												-- [MedicareGoldTypeIndicator]
				NULL, 												-- [MedicarePrimaryIndicator]
				NULL, 												-- [MedicareSuppIndicator]
				NULL, 												-- [MedicareOtherIndicator]
				NULL, 												-- [MedicareReplIndicator]
				NULL, 												-- [MedicareGrtrBenIndicator]
				NULL, 												-- [MedicareGuaranteeIssueAmountIndicator]
				NULL, 												-- [MedicareOldGroupNumber]
				NULL, 												-- [MedicareElectionTypeCode]
				NULL, 												-- [MedicalConditionCode1]
				NULL, 												-- [MedicalConditionCode1EffectiveDate]
				NULL, 												-- [MedicalConditionCode1EndDate]
				NULL, 												-- [MedicalConditionCode2]
				NULL, 												-- [MedicalConditionCode2EffectiveDate]
				NULL, 												-- [MedicalConditionCode2EndDate]
				NULL, 												-- [HealthcareEncounter1]
				NULL, 												-- [HealthcareEncounter1EffectiveDate]
				NULL, 												-- [HealthcareEncounter1EndDate]
				NULL, 												-- [HealthcareEncounter2]
				NULL, 												-- [HealthcareEncounter2EffectiveDate]
				NULL, 												-- [HealthcareEncounter2EndDate]
				NULL, 												-- [PowerOfAttorneyFirstName]
				NULL, 												-- [PowerOfAttorneyLastName]
				NULL, 												-- [PowerOfAttorneyPhoneNumber]
				'N', 												-- [MedicalProductIndicator]
				'N', 												-- [DentalProductIndicator]
				'N', 												-- [BasicLifeProductIndicator]
				'N', 												-- [VoluntaryLifeProductIndicator]
				'N', 												-- [BasicDependentLifeProductIndicator]
				'N', 												-- [VoluntaryDependentLifeProductIndicator]
				'N', 												-- [FlexSpendMedicalProductIndicator]
				'N', 												-- [FlexSpendDependentCareProductIndicator]
				'N', 												-- [ShortTermDisabilityProductIndicator]
				'N', 												-- [VisionProductIndicator]
				'N', 												-- [RXProductIndicator]
				NULL, 												-- [Reserve2ProductIndicator]
				NULL, 												-- [Reserve3ProductIndicator]
				NULL, 												-- [Reserve4ProductIndicator]
				NULL, 												-- [Reserve5ProductIndicator]
				NULL, 												-- [FlexSpendMedicalAmount]
				NULL, 												-- [FlexSpendDependentCareAmount]
				'50000.00', 										-- [VoluntaryLifeRequestAmount]
				'50000.00', 										-- [VoluntaryLifeAllowedAmount]
				NULL, 												-- [VoluntaryLifeClass]
				NULL, 												-- [PrimaryBeneficiarySocialSecurityNumber]
				NULL, 												-- [PrimaryBeneficiaryFirstName]
				NULL, 												-- [PrimaryBeneficiaryMiddleName]
				NULL, 												-- [PrimaryBeneficiaryLastName]
				NULL, 												-- [PrimaryBeneficiaryStreet]
				NULL, 												-- [PrimaryBeneficiaryCityName]
				NULL, 												-- [PrimaryBeneficiaryState]
				NULL, 												-- [PrimaryBeneficiaryZipCode]
				NULL, 												-- [PrimaryBeneficiaryZipCodePlus]
				NULL, 												-- [PrimaryBeneficiaryRelationshipCode]
				NULL, 												-- [SecondaryBeneficiarySocialSecurityNumber]
				NULL, 												-- [SecondaryBeneficiaryFirstName]
				NULL, 												-- [SecondaryBeneficiaryMiddleName]
				NULL, 												-- [SecondaryBeneficiaryLastName]
				NULL, 												-- [SecondaryBeneficiaryStreet]
				NULL, 												-- [SecondaryBeneficiaryCityName]
				NULL, 												-- [SecondaryBeneficiaryState]
				NULL, 												-- [SecondaryBeneficiaryZipCode]
				NULL, 												-- [SecondaryBeneficiaryZipCodePlus]
				NULL, 												-- [SecondaryBeneficiaryRelationshipCode]
				'N', 												-- [PriorInsuranceFirstOccurrenceIndicator]
				NULL, 												-- [PriorInsuranceFirstOccurrenceCarrierName]
				NULL, 												-- [PriorInsuranceFirstOccurrenceGroup]
				NULL, 												-- [PriorInsuranceFirstOccurrenceID]
				NULL, 												-- [PriorInsuranceFirstOccurrenceEffectiveDate]
				NULL, 												-- [PriorInsuranceFirstOccurrenceEndDate]
				'N', 												-- [PriorInsuranceFirstOccurrenceOrthoIndicator]
				NULL, 												-- [PriorInsuranceFirstOccurrenceCarrierStreet]
				NULL, 												-- [PriorInsuranceFirstOccurrenceCarrierCity]
				NULL, 												-- [PriorInsuranceFirstOccurrenceCarrierStateCode]
				NULL, 												-- [PriorInsuranceFirstOccurrenceCarrierZipCode]
				NULL, 												-- [PriorInsuranceFirstOccurrenceCarrierZipCodePlus]
				NULL, 												-- [PriorInsuranceFirstOccurrenceCarrierPhone]
				'N', 												-- [PriorInsuranceSecondOccurrenceIndicator]
				NULL, 												-- [PriorInsuranceSecondOccurrenceCarrierName]
				NULL, 												-- [PriorInsuranceSecondOccurrenceGroup]
				NULL, 												-- [PriorInsuranceSecondOccurrenceID]
				NULL, 												-- [PriorInsuranceSecondOccurrenceEffectiveDate]
				NULL, 												-- [PriorInsuranceSecondOccurrenceEndDate]
				'N', 												-- [PriorInsuranceSecondOccurrenceOrthoIndicator]
				NULL, 												-- [PriorInsuranceSecondOccurrenceCarrierStreet]
				NULL, 												-- [PriorInsuranceSecondOccurrenceCarrierCity]
				NULL, 												-- [PriorInsuranceSecondOccurrenceCarrierStateCode]
				NULL, 												-- [PriorInsuranceSecondOccurrenceCarrierZipCode]
				NULL, 												-- [PriorInsuranceSecondOccurrenceCarrierZipCodePlus]
				NULL, 												-- [PriorInsuranceSecondOccurrenceCarrierPhone]
				NULL, 												-- [PaymentOptionIndicator]
				NULL, 												-- [PaymentBankName]
				NULL, 												-- [PaymentAccountNumber]
				NULL, 												-- [PaymentAccountTypeCode]
				NULL, 												-- [PaymentRoutingNumber]
				NULL, 												-- [PaymentMonthlyPremium]
				NULL, 												-- [PaymentCheckNumber]
				NULL, 												-- [PaymentMoneyOrderNumber]
				NULL, 												-- [NotUsed2]
				NULL, 												-- [NotUsed3]
				[PROD].[EmployerKey], 								-- [ProductBAFFCode]
				[OPT].[EmployerKey], 								-- [OptionBAFFCode]
				[PC].[eeCoverageLevelsID], 							-- [CoverageLevelBAFFCode]
				NULL, 												-- [AdditionalInformation]
				[PC].[ProductsID], 									-- [CampusProductsID]
				[PC].[OptionsID], 									-- [CampusOptionsID]
				[PC].[eeCoverageLevelsID], 							-- [CampuseeCoverageLevelsID]
				NULL, 												-- [ProcessOrder]
				1, 													-- [IncludeInFile]
				1, 													-- [ArchiveData]
				NULL, 												-- [ErrorFlag]
				NULL												-- [ActionFlag]
		FROM	Persons50 AS P
				INNER JOIN camEmployersLocation AS EL
					ON EL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage50 AS PC
					ON PC.[PersonsID] = P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON PROD.[ProductsID] = PC.[ProductsID]
				INNER JOIN camOptions AS OPT
					ON OPT.[ProductsID] = PC.[ProductsID]
					AND OPT.[OptionsID] = PC.[OptionsID]
				INNER JOIN cameeCoverageLevels AS CL
					ON CL.[eeCoverageLevelsID] = PC.[eeCoverageLevelsID]
				INNER JOIN Dependents50 AS D
					ON D.[PersonsID] = P.[PersonsID]
					AND	D.[IsBeneficiary] IN (1, 3)
				INNER JOIN camClasses AS CC
					ON CC.[eeClassID] = P.[eeClassID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND 	EL.[LocationFlag] = 0
		AND		PROD.[EmployerKey] = '1'
		AND		OPT.[EmployerKey] = '4'
		AND		CC.[EmployerKey] = '1'								-- Active Class only
		AND		(
					PC.[CoverageEndDate] IS NULL OR
					CAST(PC.[CoverageEndDate] AS datetime) >= CAST(PROD.[ProductPlanStartDate] AS datetime)
				)
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOut BAFF 5.0 Extract'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
