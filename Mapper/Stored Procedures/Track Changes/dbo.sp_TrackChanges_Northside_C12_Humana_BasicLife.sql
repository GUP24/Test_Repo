CREATE PROCEDURE stage.sp_TrackChanges_Northside_C12_Humana_BasicLife
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the P01 Payroll files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				11/13/2003

History:	Thuy Bui				11/13/2003	Created

Notes:		

Sample:

exec 	sp_TrackChanges_Northside_C12_Humana_BasicLife	24, 449, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

DECLARE	@varValue	varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 24
	SET @intJobsID 				= 439
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
		Flag the New Records with a N
*********************************************/
/*
-- TNB CODECHANGE 20031113
-- Cannot use this sp because the table is too large, the string is longer than 8000
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause	= '',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 0
*/									
INSERT	INTO DataOutNorthsideC12HumanaBasicLife

SELECT	DISTINCT
		ADO.[mapEmployersID],
		ADO.[mapJobsID],
		ADO.[mapFileLoadLogID],
		--[RecordID],
		ADO.[PersonsID],
		ADO.[SubscriberMapperID],
		ADO.[IsSubscriber],
		ADO.[PersonsMapperID],
		ADO.[DependentsMapperID],
		ADO.[MapperID],
		ADO.[AdminstratorNumber],
		ADO.[CompanyNumber],
		ADO.[FileCreationDate],
		ADO.[FileCreationTime],
		ADO.[TransactionType],
		ADO.[TransactionCreationDate],
		ADO.[TransactionCreationTime],
		ADO.[SubscriberID],
		ADO.[SubscriberSocSecNum],
		ADO.[SubscriberOldSocSecNum],
		ADO.[MemberID],
		ADO.[UniversalPersonID],
		ADO.[MemberNamePrefix],
		ADO.[MemberFirstName],
		ADO.[MemberMiddleName],
		ADO.[MemberLastName],
		ADO.[MemberNameSuffix],
		ADO.[MemberSocSecNum],
		ADO.[MemberDateOfBirth],
		ADO.[MemberAddressLine1],
		ADO.[MemberAddressLine2],
		ADO.[MemberAddressLine3],
		ADO.[MemberAddressLine4],
		ADO.[MemberCity],
		ADO.[MemberState],
		ADO.[MemberZipCode],
		ADO.[MemberZipCodePlus],
		ADO.[MemberCountyCode],
		ADO.[MemberCounty],
		ADO.[MemberCountryCode],
		ADO.[MemberHomeAddressEffectiveDate],
		ADO.[MemberOtherAddressTypeCode],
		ADO.[MemberOtherAddressLine1],
		ADO.[MemberOtherAddressLine2],
		ADO.[MemberOtherAddressLine3],
		ADO.[MemberOtherAddressLine4],
		ADO.[MemberOtherAddressCity],
		ADO.[MemberOtherAddressState],
		ADO.[MemberOtherAddressZipCode],
		ADO.[MemberOtherAddressZipCodePlus],
		ADO.[MemberOtherAddressCountyCode],
		ADO.[MemberOtherAddressCounty],
		ADO.[MemberOtherAddressCountryCode],
		ADO.[MemberOtherAddressEffectiveDate],
		ADO.[MemberHomePhone],
		ADO.[MemberWorkPhone],
		ADO.[MemberEmailTypeCode],
		ADO.[MemberEmailAddress],
		ADO.[RelationshipToSubscriber],
		ADO.[RelationshipEffectiveDate],
		ADO.[RelationshipTermDate],
		ADO.[MemberMaritalStatus],
		ADO.[MemberDateOfMarriage],
		ADO.[MemberDomesticPartnerDependentRelationshipIndicator],
		ADO.[MemberGenderCode],
		ADO.[MemberSmokeIndicator],
		ADO.[FullTimeStudentIndicator],
		ADO.[WrittenLanguagePreference],
		ADO.[VerbalLanguagePreference],
		ADO.[DisabilityIndicator],
		ADO.[MemberDeceasedDate],
		ADO.[MemberContactFirstName],
		ADO.[MemberContactLastName],
		ADO.[MemberContactMiddleInitial],
		ADO.[MemberContactPhone1],
		ADO.[MemberContactPhone2],
		ADO.[DateOfHire],
		ADO.[EmploymentStatusCode],
		ADO.[EmployeeClass],
		ADO.[DateOfEligibility],
		ADO.[DateOfTermination],
		ADO.[AffiliationType],
		ADO.[Occupation],
		ADO.[WorkHours],
		ADO.[SalaryAmount],
		ADO.[GroupID],
		ADO.[BenefitID],
		ADO.[CategoryID],
		ADO.[CustomerBenefitDescription],
		ADO.[CategoryEffectiveDate],
		ADO.[BenefitEffectiveDate],
		ADO.[OriginalSignatureDate],
		ADO.[MemberEnrollmentEventCode],
		ADO.[MemberEnrollmentEventDate],
		ADO.[BenefitTerminationDate],
		ADO.[BenefitTerminationReason],
		ADO.[CoverageTypeCode],
		ADO.[CoverageTypeEffectiveDate],
		ADO.[CoverageTypeTerminationDate],
		ADO.[CoverageContinuationCode],
		ADO.[CoverageContinuationQualifyingEvent],
		ADO.[CoverageContinuationQualifyingDate],
		ADO.[ExplanationOfBenefitsIndicator],
		ADO.[EnrollmentTypeCode],
		ADO.[ServiceAreaCode],
		ADO.[PCPNumber],
		ADO.[PCPTaxID],
		ADO.[PCPName],
		ADO.[PCPAddressLine1],
		ADO.[PCPAddressLine2],
		ADO.[PCPCity],
		ADO.[PCPState],
		ADO.[PCPZip],
		ADO.[PCPZipPlus],
		ADO.[PCPNewPatientIndicator],
		ADO.[PCPTypeCode],
		ADO.[PCPDesignationEffectiveDate],
		ADO.[PCPDesignationTerminationDate],
		ADO.[OtherCoverageGroupCoverageIndicator],
		ADO.[OtherCoverageSubscriberFirstName],
		ADO.[OtherCoverageSubscriberMiddleName],
		ADO.[OtherCoverageSubscriberLastName],
		ADO.[OtherCoverageSubscriberStreetAddress],
		ADO.[OtherCoverageSubscriberCityName],
		ADO.[OtherCoverageSubscriberStateCode],
		ADO.[OtherCoverageSubscriberZipCode],
		ADO.[OtherCoverageSubscriberZipCodePlus],
		ADO.[OtherCoverageSubscriberPhoneNumber],
		ADO.[OtherCoverageSubscriberEmployeeStatus],
		ADO.[OtherCoverageSubscriberRelationshipCode],
		ADO.[OtherCoverageSubscriberMaritalStatus],
		ADO.[OtherCoverageSubscriberDependentCustody],
		ADO.[OtherCoverageSubscriberDivorceDecree],
		ADO.[OtherCoverageProductType],
		ADO.[OtherCoverageInsuranceCarrier],
		ADO.[OtherCoveragePolicyID],
		ADO.[OtherCoverageInsuredID],
		ADO.[OtherCoverageEffectiveDate],
		ADO.[OtherCoverageInsuredInsCovType],
		ADO.[OtherCoverageCarrierStreet],
		ADO.[OtherCoverageCarrierCity],
		ADO.[OtherCoverageCarrierStateCode],
		ADO.[OtherCoverageCarrierZipCode],
		ADO.[OtherCoverageCarrierZipCodePlus],
		ADO.[OtherCoverageCarrierPhone],
		ADO.[OtherCoverageTerminationReasonCode],
		ADO.[OtherCoverageContinuationOfBenefitsLiabilityIndicator],
		ADO.[CustomerCommentTypeCode],
		ADO.[CustomerComment],
		ADO.[NotUsed1],
		ADO.[MedicareEligibility],
		ADO.[MedicareCarveOutIndicator],
		ADO.[MedicareID],
		ADO.[WorkingAgedIndicatore],
		ADO.[WorkingAgedDate],
		ADO.[MedicarePartAIndicator],
		ADO.[MedicarePartAEligibilityDate],
		ADO.[MedicarePartBIndicator],
		ADO.[MedicarePartBEligibilityDate],
		ADO.[MedicareGoldTypeIndicator],
		ADO.[MedicarePrimaryIndicator],
		ADO.[MedicareSuppIndicator],
		ADO.[MedicareOtherIndicator],
		ADO.[MedicareReplIndicator],
		ADO.[MedicareGrtrBenIndicator],
		ADO.[MedicareGuaranteeIssueAmountIndicator],
		ADO.[MedicareOldGroupNumber],
		ADO.[MedicareElectionTypeCode],
		ADO.[MedicalConditionCode1],
		ADO.[MedicalConditionCode1EffectiveDate],
		ADO.[MedicalConditionCode1EndDate],
		ADO.[MedicalConditionCode2],
		ADO.[MedicalConditionCode2EffectiveDate],
		ADO.[MedicalConditionCode2EndDate],
		ADO.[HealthcareEncounter1],
		ADO.[HealthcareEncounter1EffectiveDate],
		ADO.[HealthcareEncounter1EndDate],
		ADO.[HealthcareEncounter2],
		ADO.[HealthcareEncounter2EffectiveDate],
		ADO.[HealthcareEncounter2EndDate],
		ADO.[PowerOfAttorneyFirstName],
		ADO.[PowerOfAttorneyLastName],
		ADO.[PowerOfAttorneyPhoneNumber],
		ADO.[MedicalProductIndicator],
		ADO.[DentalProductIndicator],
		ADO.[BasicLifeProductIndicator],
		ADO.[VoluntaryLifeProductIndicator],
		ADO.[BasicDependentLifeProductIndicator],
		ADO.[VoluntaryDependentLifeProductIndicator],
		ADO.[FlexSpendMedicalProductIndicator],
		ADO.[FlexSpendDependentCareProductIndicator],
		ADO.[ShortTermDisabilityProductIndicator],
		ADO.[VisionProductIndicator],
		ADO.[RXProductIndicator],
		ADO.[Reserve2ProductIndicator],
		ADO.[Reserve3ProductIndicator],
		ADO.[Reserve4ProductIndicator],
		ADO.[Reserve5ProductIndicator],
		ADO.[FlexSpendMedicalAmount],
		ADO.[FlexSpendDependentCareAmount],
		ADO.[VoluntaryLifeRequestAmount],
		ADO.[VoluntaryLifeAllowedAmount],
		ADO.[VoluntaryLifeClass],
		ADO.[PrimaryBeneficiarySocialSecurityNumber],
		ADO.[PrimaryBeneficiaryFirstName],
		ADO.[PrimaryBeneficiaryMiddleName],
		ADO.[PrimaryBeneficiaryLastName],
		ADO.[PrimaryBeneficiaryStreet],
		ADO.[PrimaryBeneficiaryCityName],
		ADO.[PrimaryBeneficiaryState],
		ADO.[PrimaryBeneficiaryZipCode],
		ADO.[PrimaryBeneficiaryZipCodePlus],
		ADO.[PrimaryBeneficiaryRelationshipCode],
		ADO.[SecondaryBeneficiarySocialSecurityNumber],
		ADO.[SecondaryBeneficiaryFirstName],
		ADO.[SecondaryBeneficiaryMiddleName],
		ADO.[SecondaryBeneficiaryLastName],
		ADO.[SecondaryBeneficiaryStreet],
		ADO.[SecondaryBeneficiaryCityName],
		ADO.[SecondaryBeneficiaryState],
		ADO.[SecondaryBeneficiaryZipCode],
		ADO.[SecondaryBeneficiaryZipCodePlus],
		ADO.[SecondaryBeneficiaryRelationshipCode],
		ADO.[PriorInsuranceFirstOccurrenceIndicator],
		ADO.[PriorInsuranceFirstOccurrenceCarrierName],
		ADO.[PriorInsuranceFirstOccurrenceGroup],
		ADO.[PriorInsuranceFirstOccurrenceID],
		ADO.[PriorInsuranceFirstOccurrenceEffectiveDate],
		ADO.[PriorInsuranceFirstOccurrenceEndDate],
		ADO.[PriorInsuranceFirstOccurrenceOrthoIndicator],
		ADO.[PriorInsuranceFirstOccurrenceCarrierStreet],
		ADO.[PriorInsuranceFirstOccurrenceCarrierCity],
		ADO.[PriorInsuranceFirstOccurrenceCarrierStateCode],
		ADO.[PriorInsuranceFirstOccurrenceCarrierZipCode],
		ADO.[PriorInsuranceFirstOccurrenceCarrierZipCodePlus],
		ADO.[PriorInsuranceFirstOccurrenceCarrierPhone],
		ADO.[PriorInsuranceSecondOccurrenceIndicator],
		ADO.[PriorInsuranceSecondOccurrenceCarrierName],
		ADO.[PriorInsuranceSecondOccurrenceGroup],
		ADO.[PriorInsuranceSecondOccurrenceID],
		ADO.[PriorInsuranceSecondOccurrenceEffectiveDate],
		ADO.[PriorInsuranceSecondOccurrenceEndDate],
		ADO.[PriorInsuranceSecondOccurrenceOrthoIndicator],
		ADO.[PriorInsuranceSecondOccurrenceCarrierStreet],
		ADO.[PriorInsuranceSecondOccurrenceCarrierCity],
		ADO.[PriorInsuranceSecondOccurrenceCarrierStateCode],
		ADO.[PriorInsuranceSecondOccurrenceCarrierZipCode],
		ADO.[PriorInsuranceSecondOccurrenceCarrierZipCodePlus],
		ADO.[PriorInsuranceSecondOccurrenceCarrierPhone],
		ADO.[PaymentOptionIndicator],
		ADO.[PaymentBankName],
		ADO.[PaymentAccountNumber],
		ADO.[PaymentAccountTypeCode],
		ADO.[PaymentRoutingNumber],
		ADO.[PaymentMonthlyPremium],
		ADO.[PaymentCheckNumber],
		ADO.[PaymentMoneyOrderNumber],
		ADO.[NotUsed2],
		ADO.[NotUsed3],
		ADO.[ProductBAFFCode],
		ADO.[OptionBAFFCode],
		ADO.[CoverageLevelBAFFCode],
		ADO.[AdditionalInformation],
		ADO.[eePersonStatusID],
		ADO.[eeEventID],
		ADO.[CampusProductsID],
		ADO.[CampusOptionsID],
		ADO.[CampuseeCoverageLevelsID],
		ADO.[ProcessOrder],
		ADO.[IncludeInFile],
		ADO.[ArchiveData],
		Null,
		'T'
FROM 	DataOutNorthsideC12HumanaBasicLife AS DO
		RIGHT JOIN ArchiveDataOutNorthsideC12HumanaBasicLife AS ADO
			ON 	ADO.[mapJobsID] = DO.[mapJobsID]
			AND ADO.[MapperID] 	= DO.[MapperID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperID] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
		Set Coverage End Date for termed records
**********************************************************************************************/
SET		@varValue = CAST(GETDATE() as varchar)

exec 	sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutNorthsideC12HumanaBasicLife',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'BenefitTerminationDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '50',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '1',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 102


exec 	sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutNorthsideC12HumanaBasicLife',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'CoverageTypeTerminationDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '50',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '1',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 102


EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutNorthsideC12HumanaBasicLife', 'BenefitTerminationDate', 		'.', '-'
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutNorthsideC12HumanaBasicLife', 'CoverageTypeTerminationDate', 	'.', '-'


/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive 	= 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Encountered Unknown Problem.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
