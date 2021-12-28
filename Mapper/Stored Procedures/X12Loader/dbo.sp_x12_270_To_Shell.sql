
CREATE PROCEDURE [stage].[sp_x12_270_To_Shell] 	
	@intJobID int 	  
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

DECLARE @cSeparator varchar(5)

SELECT @cSeparator = LEFT(ISA16_Component_Elem_Sepera, 1)
FROM x12IOISA
WHERE mapJobID = @intJobID

--headers
SELECT
	'HIPAA/TS_271/ST-TransactionSetHeader/ST01-TransactionSetIdentifierCode',
	'HIPAA/TS_271/ST-TransactionSetHeader/ST02-TransactionSetControlNumber',
	'HIPAA/TS_271/ST-TransactionSetHeader/ST03-ImplementationConventionReference',
	'HIPAA/TS_271/BHT-BeginningOfHierarchicalTransaction/BHT01-HierarchicalStructureCode',
	'HIPAA/TS_271/BHT-BeginningOfHierarchicalTransaction/BHT02-TransactionSetPurposeCode',
	'HIPAA/TS_271/BHT-BeginningOfHierarchicalTransaction/BHT04-Date',
	'HIPAA/TS_271/BHT-BeginningOfHierarchicalTransaction/BHT05-Time',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/HL-2000A-HierarchicalLevell/HL01-HierarchicalIdNumber',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/HL-2000A-HierarchicalLevell/HL03-HierarchicalLevelCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/HL-2000A-HierarchicalLevell/HL04-HierarchicalChildCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/AAA-2000A-RequestValidation/AAA01-YesNoConditionOrResponseCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/AAA-2000A-RequestValidation/AAA03-RejectReasonCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/AAA-2000A-RequestValidation/AAA04-Follow-UpActionCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2100A/NM1-2100A-IndividualOrOrganizationalName/NM101-EntityIdentifierCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2100A/NM1-2100A-IndividualOrOrganizationalName/NM102-EntityTypeQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2100A/NM1-2100A-IndividualOrOrganizationalName/NM103-NameLastOrOrganizationName',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2100A/NM1-2100A-IndividualOrOrganizationalName/NM108-IdentificationCodeQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2100A/NM1-2100A-IndividualOrOrganizationalName/NM109-IdentificationCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2100A/PER-2100A-AdministrativeCommunicationsContact/PER01-ContactFunctionCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2100A/PER-2100A-AdministrativeCommunicationsContact/PER02-Name',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2100A/PER-2100A-AdministrativeCommunicationsContact/PER03-CommunicationNumberQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2100A/PER-2100A-AdministrativeCommunicationsContact/PER04-CommunicationNumber',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2100A/AAA-2100A-RequestValidation/AAA01-YesNoConditionOrResponseCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2100A/AAA-2100A-RequestValidation/AAA03-RejectReasonCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2100A/AAA-2100A-RequestValidation/AAA04-Follow-UpActionCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource-InformationSource/GROUP_2000B-InformationReceiver-InformationReceiver/HL-2000B-HierarchicalLevel/HL01-HierarchicalIdNumber',
	'HIPAA/TS_271/GROUP_2000A-InformationSource-InformationSource/GROUP_2000B-InformationReceiver-InformationReceiver/HL-2000B-HierarchicalLevel/HL02-HierarchicalParentIdNumber',
	'HIPAA/TS_271/GROUP_2000A-InformationSource-InformationSource/GROUP_2000B-InformationReceiver-InformationReceiver/HL-2000B-HierarchicalLevel/HL03-HierarchicalLevelCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource-InformationSource/GROUP_2000B-InformationReceiver-InformationReceiver/HL-2000B-HierarchicalLevel/HL04-HierarchicalChildCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2100B/NM1-2100B-IndividualOrOrganizationalName/NM101-EntityIdentifierCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2100B/NM1-2100B-IndividualOrOrganizationalName/NM102-EntityTypeQualifier',
	'HIPAA/TS_271GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2100B/NM1-2100B-IndividualOrOrganizationalName/NM103-NameLastOrOrganizationName',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2100B/NM1-2100B-IndividualOrOrganizationalName/NM104-NameFirst',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2100B/NM1-2100B-IndividualOrOrganizationalName/NM105-NameMiddle',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2100B/NM1-2100B-IndividualOrOrganizationalName/NM107-NameSuffix',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2100B/NM1-2100B-IndividualOrOrganizationalName/NM108-IdentificationCodeQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2100B/NM1-2100B-IndividualOrOrganizationalName/NM109-IdentificationCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2100B/REF-2100B-ReferenceInformation/REF01-ReferenceIdentificationQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2100B/REF-2100B-ReferenceInformation/REF02-ReferenceIdentification',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2100B/REF-2100B-ReferenceInformation/REF03-Description',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2100B/AAA-2100B-RequestValidation/AAA01-YesNoConditionOrResponseCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2100B/AAA-2100B-RequestValidation/AAA03-RejectReasonCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2100B/AAA-2100B-RequestValidation/AAA04-Follow-UpActionCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2100B/PRV-2100B-ProviderInformation/PRV01-ProviderCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2100B/PRV-2100B-ProviderInformation/PRV02-ReferenceIdentificationQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2100B/PRV-2100B-ProviderInformation/PRV03-ReferenceIdentification',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/HL-2000C-HierarchicalLevel/HL01-HierarchicalIdNumber',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/HL-2000C-HierarchicalLevel/HL02-HierarchicalParentIdNumber',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/HL-2000C-HierarchicalLevel/HL03-HierarchicalLevelCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/HL-2000C-HierarchicalLevel/HL04-HierarchicalChildCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/TRN-2000C-Trace/TRN01-TraceTypeCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/TRN-2000C-Trace/TRN02-ReferenceIdentification',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/TRN-2000C-Trace/TRN03-OriginatingCompanyIdentifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/TRN-2000C-Trace/TRN04-ReferenceIdentification',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/NM1-2100C-IndividualOrOrganizationalName/NM101-EntityIdentifierCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/NM1-2100C-IndividualOrOrganizationalName/NM102-EntityTypeQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/NM1-2100C-IndividualOrOrganizationalName/NM103-NameLastOrOrganizationName',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/NM1-2100C-IndividualOrOrganizationalName/NM104-NameFirst',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/NM1-2100C-IndividualOrOrganizationalName/NM105-NameMiddle',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/NM1-2100C-IndividualOrOrganizationalName/NM107-NameSuffix',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/NM1-2100C-IndividualOrOrganizationalName/NM108-IdentificationCodeQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/NM1-2100C-IndividualOrOrganizationalName/NM109-IdentificationCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/REF-2100C-ReferenceInformation/REF01-ReferenceIdentificationQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/REF-2100C-ReferenceInformation/REF02-ReferenceIdentification',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/REF-2100C-ReferenceInformation/REF03-Description',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/N3-2100C-PartyLocation/N301-AddressInformation',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/N3-2100C-PartyLocation/N302-AddressInformation',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/N4-2100C-GeographicLocation/N401-CityName',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/N4-2100C-GeographicLocation/N402-StateOrProvinceCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/N4-2100C-GeographicLocation/N403-PostalCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/AAA-2100C-RequestValidation/AAA01-YesNoConditionOrResponseCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/AAA-2100C-RequestValidation/AAA03-RejectReasonCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/AAA-2100C-RequestValidation/AAA04-Follow-UpActionCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/PRV-2100C-ProviderInformation/PRV01-ProviderCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/PRV-2100C-ProviderInformation/PRV02-ReferenceIdentificationQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/PRV-2100C-ProviderInformation/PRV03-ReferenceIdentification',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/DMG-2100C-DemographicInformation/DMG01-DateTimePeriodFormatQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/DMG-2100C-DemographicInformation/DMG02-DateTimePeriod',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/DMG-2100C-DemographicInformation/DMG03-GenderCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/INS-2100C-InsuredBenefit/INS01-YesNoConditionOrResponseCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/INS-2100C-InsuredBenefit/INS02-IndividualRelationshipCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/INS-2100C-InsuredBenefit/INS03-MaintenanceTypeCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/INS-2100C-InsuredBenefit/INS04-MaintenanceReasonCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/INS-2100C-InsuredBenefit/INS17-Number',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/HI-2100C-HealthCareInformationCodes/HI01-HealthCareCodeInformation',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/HI-2100C-HealthCareInformationCodes/HI01-HealthCareCodeInformation/HI0101-CodeListQualifierCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/HI-2100C-HealthCareInformationCodes/HI01-HealthCareCodeInformation/HI0102-IndustryCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/DTP-2100C-DateOrTimeOrPeriod/DTP01-DateTimeQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/DTP-2100C-DateOrTimeOrPeriod/DTP02-DateTimePeriodFormatQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/DTP-2100C-DateOrTimeOrPeriod/DTP03-DateTimePeriod',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB01-EligibilityOrBenefitInformationCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB02-CoverageLevelCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB03-ServiceTypeCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB04-InsuranceTypeCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB05-PlanCoverageDescription',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB06-TimePeriodQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB07-MonetaryAmount',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB08-PercentageAsDecimal',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB09-QuantityQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB10-Quantity',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB11-YesNoConditionOrResponseCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB12-YesNoConditionOrResponseCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB13-CompositeMedicalProcedureIdentifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB13-CompositeMedicalProcedureIdentifier/EB1301-ProductServiceIdQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB13-CompositeMedicalProcedureIdentifier/EB1302-ProductServiceId',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB13-CompositeMedicalProcedureIdentifier/EB1303-ProcedureModifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB13-CompositeMedicalProcedureIdentifier/EB1304-ProcedureModifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB1305-ProcedureModifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB1306-ProcedureModifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB1308-ProductServiceId',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB14-CompositeDiagnosisCodePointer',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/EB-2110C-EligibilityOrBenefitInformation/EB14-CompositeDiagnosisCodePointer/EB1401-DiagnosisCodePointer',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/HSD-2110C-HealthCareServicesDelivery/HSD01-QuantityQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/HSD-2110C-HealthCareServicesDelivery/HSD02-Quantity',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/HSD-2110C-HealthCareServicesDelivery/HSD03-UnitOrBasisForMeasurementCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/HSD-2110C-HealthCareServicesDelivery/HSD04-SampleSelectionModulus',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/HSD-2110C-HealthCareServicesDelivery/HSD05-TimePeriodQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/HSD-2110C-HealthCareServicesDelivery/HSD06-NumberOfPeriods',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/HSD-2110C-HealthCareServicesDelivery/HSD07-ShipDeliveryOrCalendarPatternCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/HSD-2110C-HealthCareServicesDelivery/HSD08-ShipDeliveryPatternTimeCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/DTP-2110C-DateOrTimeOrPeriod/DTP01-DateTimeQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/DTP-2110C-DateOrTimeOrPeriod/DTP02-DateTimePeriodFormatQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/DTP-2110C-DateOrTimeOrPeriod/DTP03-DateTimePeriod',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/AAA-2110C-RequestValidation/AAA01-YesNoConditionOrResponseCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/AAA-2110C-RequestValidation/AAA03-RejectReasonCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/AAA-2110C-RequestValidation/AAA04-Follow-UpActionCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/LS-2110C-LoopHeader/LS01-LoopIdentifierCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/GROUP_2120C/NM1-2120C-IndividualOrOrganizationalName/NM101-EntityIdentifierCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/GROUP_2120C/NM1-2120C-IndividualOrOrganizationalName/NM102-EntityTypeQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/GROUP_2120C/NM1-2120C-IndividualOrOrganizationalName/NM103-NameLastOrOrganizationName',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/GROUP_2120C/NM1-2120C-IndividualOrOrganizationalName/NM104-NameFirst',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/GROUP_2120C/NM1-2120C-IndividualOrOrganizationalName/NM105-NameMiddle',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/GROUP_2120C/NM1-2120C-IndividualOrOrganizationalName/NM107-NameSuffix',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/GROUP_2120C/NM1-2120C-IndividualOrOrganizationalName/NM108-IdentificationCodeQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/GROUP_2120C/NM1-2120C-IndividualOrOrganizationalName/NM109-IdentificationCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/GROUP_2120C/NM1-2120C-IndividualOrOrganizationalName/NM110-EntityRelationshipCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/GROUP_2120C/N3-2120C-PartyLocation/N301-AddressInformation',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/GROUP_2120C/N3-2120C-PartyLocation/N302-AddressInformation',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/GROUP_2120C/N4-2120C-GeographicLocation/N401-CityName',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/GROUP_2120C/N4-2120C-GeographicLocation/N402-StateOrProvinceCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/GROUP_2120C/N4-2120C-GeographicLocation/N403-PostalCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/GROUP_2120C/N4-2120C-GeographicLocation/N404-CountryCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2100C/GROUP_2110C/LE-2110C-LoopTrailer/LE01-LoopIdentifierCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/HL-2000D-HierarchicalLevel/HL01-HierarchicalIdNumbe',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/HL-2000D-HierarchicalLevel/HL02-HierarchicalParentIdNumber',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/HL-2000D-HierarchicalLevel/HL03-HierarchicalLevelCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/HL-2000D-HierarchicalLevel/HL04-HierarchicalChildCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/TRN-2000D-Trace/TRN01-TraceTypeCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/TRN-2000D-Trace/TRN02-ReferenceIdentification',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/TRN-2000D-Trace/TRN03-OriginatingCompanyIdentifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/TRN-2000D-Trace/TRN04-ReferenceIdentification',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/NM1-2100D-IndividualOrOrganizationalName/NM101-EntityIdentifierCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/NM1-2100D-IndividualOrOrganizationalName/NM102-EntityTypeQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/NM1-2100D-IndividualOrOrganizationalName/NM103-NameLastOrOrganizationName',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/NM1-2100D-IndividualOrOrganizationalName/NM104-NameFirst',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/NM1-2100D-IndividualOrOrganizationalName/NM105-NameMiddle',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/NM1-2100D-IndividualOrOrganizationalName/NM107-NameSuffix',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/REF-2100D-ReferenceInformation/REF01-ReferenceIdentificationQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/REF-2100D-ReferenceInformation/REF02-ReferenceIdentification',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/REF-2100D-ReferenceInformation/REF03-Description',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/N3-2100D-PartyLocation/N301-AddressInformation',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/N3-2100D-PartyLocation/N302-AddressInformation',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/N4-2100D-GeographicLocation/N401-CityName',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/N4-2100D-GeographicLocation/N402-StateOrProvinceCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/N4-2100D-GeographicLocation/N403-PostalCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/AAA-2100D-RequestValidation/AAA01-YesNoConditionOrResponseCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/AAA-2100D-RequestValidation/AAA03-RejectReasonCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/AAA-2100D-RequestValidation/AAA04-Follow-UpActionCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/PRV-2100D-ProviderInformation/PRV01-ProviderCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/PRV-2100D-ProviderInformation/PRV02-ReferenceIdentificationQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/PRV-2100D-ProviderInformation/PRV03-ReferenceIdentification',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/DMG-2100D-DemographicInformation/DMG01-DateTimePeriodFormatQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/DMG-2100D-DemographicInformation/DMG02-DateTimePeriod',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/DMG-2100D-DemographicInformation/DMG03-GenderCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/INS-2100D-InsuredBenefit/INS01-YesNoConditionOrResponseCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/INS-2100D-InsuredBenefit/INS02-IndividualRelationshipCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/INS-2100D-InsuredBenefit/INS03-MaintenanceTypeCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/INS-2100D-InsuredBenefit/INS04-MaintenanceReasonCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/INS-2100D-InsuredBenefit/INS17-Number',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/HI-2100D-HealthCareInformationCodes/HI01-HealthCareCodeInformation',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/HI-2100D-HealthCareInformationCodes/HI01-HealthCareCodeInformation/HI0101-CodeListQualifierCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/HI-2100D-HealthCareInformationCodes/HI01-HealthCareCodeInformation/HI0102-IndustryCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/DTP-2100D-DateOrTimeOrPeriod/DTP01-DateTimeQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/DTP-2100D-DateOrTimeOrPeriod/DTP02-DateTimePeriodFormatQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/DTP-2100D-DateOrTimeOrPeriod/DTP03-DateTimePeriod',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB01-EligibilityorBenefitinformationCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB02-CoverageLevelCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB03-ServiceTypeCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB04-InsuranceTypeCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB05-PlanCoverageDescription',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB06-TimePeriodQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB07-MonetaryAmount',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB08-PercentageAsDecimal',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB09-QuantityQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB10-Quantity',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB11-YesNoConditionOrResponseCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB12-YesNoConditionOrResponseCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB13-CompositeMedicalProcedure',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB13-1-Product/ServiceIDQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB13-2-Product/ServiceID',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB13-3-ProcedureModifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB13-4-ProcedureModifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB13-5-ProcedureModifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB13-6-ProcedureModifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB13-8-Product/ServiceID',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB14-CompositeDiagnosisCodePointer',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB14-1-DiagnosisCodePointer',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB14-2-DiagnosisCodePointer',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB14-3-DiagnosisCodePointer',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/EB-2110D-EligibilityOrBenefitInformation/EB14-4-DiagnosisCodePointer',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/HSD-2110D-HealthCareServicesDelivery/HSD01-QuantityQualifier',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/HSD-2110D-HealthCareServicesDelivery/HSD02-Quantity',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/HSD-2110D-HealthCareServicesDelivery/HSD03-UnitOrBasisForMeasurementCode',
	'2110D/DTP-Dependent EligibilityBenefitDate-DTP01-DateTimeQualifier',
	'2110D/DTP-Dependent EligibilityBenefitDate-DTP02-DateTimePeriodFormatQualifier',
	'2110D/DTP-Dependent EligibilityBenefitDate-DTP03-DateTimePeriod',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/AAA-2110D-RequestValidation/AAA01-YesNoConditionOrResponseCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/AAA-2110D-RequestValidation/AAA03-RejectReasonCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/AAA-2110D-RequestValidation/AAA04-Follow-UpActionCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/GROUP_2115D/III-2115D-Information/III01-CodeListQualifierCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/GROUP_2115D/III-2115D-Information/III02-IndustryCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/GROUP_2115D/III-2115D-Information/III03-CodeCategory',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/LS-2110D-LoopHeader/LS01-LoopIdentifierCode',
	'2120D/NM1/DependentBenefitRelatedEntityName-NM101-EntityidentifierCode',
	'2120D/NM1/DependentBenefitRelatedEntityName-NM102-EntityTypeQualifer',
	'2120D/NM1/DependentBenefitRelatedEntityName-NM103-NameLastOrOrganizationName',
	'2120D/NM1/DependentBenefitRelatedEntityName-NM104-NameFirst',
	'2120D/NM1/DependentBenefitRelatedEntityName-NM105-NameMIddle',
	'2120D/NM1/DependentBenefitRelatedEntityName-NM107-NameSuffix',
	'2120D/NM1/DependentBenefitRelatedEntityName-NM108-IdentificationCodeQualifier',
	'2120D/NM1/DependentBenefitRelatedEntityName-NM109-IdentificationCode',
	'2120D/NM1/DependentBenefitRelatedEntityName-NM110-EntityRelationshipCode',
	'2120D/N3/DependentBenefitRelatedEntityAddress-N301-AddressInformation',
	'2120D/N3/DependentBenefitRelatedEntityAddress-N302-AddressInformation',
	'2120D/N4/DependentBenefitRelatedEntityCityStateZipCode-N401-CityName ',
	'2120D/N4/DependentBenefitRelatedEntityCityStateZipCode-N402-StateOrProvinceCode ',
	'2120D/N4/DependentBenefitRelatedEntityCityStateZipCode-N403-PostalCode ',
	'2120D/N4/DependentBenefitRelatedEntityCityStateZipCode-N404-CountryCode',
	'2120D/N4/DependentBenefitRelatedEntityCityStateZipCode-N405-LocationQualifier',
	'2120D/N4/DependentBenefitRelatedEntityCityStateZipCode-N406-LocationIdentifier',
	'2120D/N4/DependentBenefitRelatedEntityCityStateZipCode-N407-CountrySubdivisionCode',
	'HIPAA/TS_271/GROUP_2000A-InformationSource/GROUP_2000B-InformationReceiver/GROUP_2000C-Subscriber/GROUP_2000D-Dependent/GROUP_2100D/GROUP_2110D/LE-2110C-LoopTrailer/LE01-LoopIdentifierCode',
	'HIPAA/TS_271/SE-TransactionSetTrailer/SE01-NumberOfIncludedSegments',
	'HIPAA/TS_271/SE-TransactionSetTrailer/SE02-TransactionSetControlNumber'
	
UNION ALL
--data
SELECT
	'271' AS ST01_TransactionSetIdentifierCode
	,ST.ST02_TransactionSetControlNumber
	,ST.ST03_ImplementationConventionReference
	,'0022' AS BHT01_HierarchicalStructureCode
	,NULL --CASE 
	--	WHEN BHT.BHT02_TransactionSetPurposeCode = '13' THEN '11' 
	--	WHEN BHT.BHT02_TransactionSetPurposeCode = '01' THEN '06' 
	-- END AS BHT02_TransactionSetPurposeCode
	,CONVERT(varchar, GetDate(), 112) AS BHT04_TransactionSetCreationDate
	,REPLACE(LEFT(CONVERT(varchar, GetDate(), 114), 11), ':', '') AS BHT05_TransactionSetCreationTime
	,HL_2000A.HL01_HierarchicalIDNumber
	,HL_2000A.HL03_HierarchicalLevelCode
	,HL_2000A.HL04_HierarchicalChildCode
	,NULL AS [AAA01_YesNoConditionOrResponseCode]
	,NULL AS AAA03_RejectReasonCode
	,NULL AS AAA04_Follow_UpActionCode
	,NM1_2100A.NM101_EntityIdentifierCode
	,NM1_2100A.NM102_EntityTypeQualifier
	,NM1_2100A.NM103_NameLastOrOrganization
	,NM1_2100A.NM108_IdentificationCodeQualifier
	,NM1_2100A.NM109_IdentificationCode
	,NULL AS PER01_ContactFunctionCode
	,NULL AS PER02_Name
	,NULL AS PER03_CommunicationNumberQualifier
	,NULL AS PER04_CommunicationNumber
	,NULL AS [AAA01_YesNoConditionOrResponseCode]
	,NULL AS [AAA03_RejectReasonCode]
	,NULL AS [AAA04_Follow_UpActionCode]
	,HL_2000B.HL01_HierarchicalIDNumber
	,HL_2000B.HL02_HierarchicalParentIDNumber
	,HL_2000B.HL03_HierarchicalLevelCode
	,HL_2000B.HL04_HierarchicalChildCode
	,NM1_2100B.NM101_EntityIdentifierCode
	,NM1_2100B.NM102_EntityTypeQualifier
	,NM1_2100B.NM103_NameLastOrOrganization
	,NM1_2100B.NM104_NameFirst
	,NM1_2100B.NM105_NameMiddle
	,NM1_2100B.NM107_NameSuffix
	,NM1_2100B.NM108_IdentificationCodeQualifier
	,NM1_2100B.NM109_IdentificationCode
	,REF_2100B.REF01_ReferenceIdentificationQualifier
	,REF_2100B.REF02_DependentSupplementalIdentifier
	,REF_2100B.REF03_Description
	,NULL AS AAA01_YesNoConditionOrResponseCode
	,NULL AS AAA03_RejectReasonCode
	,NULL AS AAA04_Follow_UpActionCode
	,PRV_2100B.PRV01_ProviderCode
	,PRV_2100B.PRV02_ReferenceIdentificationQualifier
	,PRV_2100B.PRV03_ProviderIdentifier
	,HL_2000C.HL01_HierarchicalIDNumber
	,HL_2000C.HL02_HierarchicalParentIDNumber
	,HL_2000C.HL03_HierarchicalLevelCode
	,HL_2000C.HL04_HierarchicalChildCode
	,TRN_2000C.TRN01_TraceTypeCode
	,TRN_2000C.TRN02_TraceNumber
	,TRN_2000C.TRN03_TraceAssigningEntityIdentifier
	,TRN_2000C.TRN04_TraceAssigningEntityAdditionalIdentifier
	,NM1_2100C.NM101_EntityIdentifierCode
	,NM1_2100C.NM102_EntityTypeQualifier
	,NM1_2100C.NM103_NameLastOrOrganization
	,NM1_2100C.NM104_NameFirst
	,NM1_2100C.NM105_NameMiddle
	,NM1_2100C.NM107_NameSuffix
	,NM1_2100C.NM108_IdentificationCodeQualifier
	,NM1_2100C.NM109_IdentificationCode
	,REF_2100C.REF01_ReferenceIdentificationQualifier
	,REF_2100C.REF02_DependentSupplementalIdentifier
	,REF_2100C.REF03_Description
	,N3_2100C.N301_AddressLine
	,N3_2100C.N302_AddressLine
	,N4_2100C.N401_CityName
	,N4_2100C.N402_StateCode
	,N4_2100C.N403_PostalZoneorZIPCode
	,NULL AS AAA01_YesNoConditionOrResponseCode
	,NULL AS AAA03_RejectReasonCode
	,NULL AS AAA04_Follow_UpActionCode
	,PRV_2100C.PRV01_ProviderCode
	,PRV_2100C.PRV02_ReferenceIdentificationQualifier
	,PRV_2100C.PRV03_ProviderIdentifier
	,DMG_2100C.DMG01_DateTimePeriodFormatQualifier
	,DMG_2100C.DMG02_BirthDate
	,DMG_2100C.DMG03_GenderCode
	,INS_2100C.INS01_InsuredIndicator
	,INS_2100C.INS02_IndividualRelationshipCode
	,INS_2100C.INS03_MaintenanceTypeCode
	,INS_2100C.INS04_MaintenanceReasonCode
	,INS_2100C.INS17_BirthSequenceNumber
	,HI_2100C.HI01_HealthCareCodeInformation
	,LEFT(HI_2100C.HI01_HealthCareCodeInformation, CHARINDEX(@cSeparator, HI_2100C.HI01_HealthCareCodeInformation) - 1)  AS HI0101_HealthCareCodeInformation
	,SUBSTRING(HI_2100C.HI01_HealthCareCodeInformation, CHARINDEX(@cSeparator, HI_2100C.HI01_HealthCareCodeInformation) + 1, LEN(HI_2100C.HI01_HealthCareCodeInformation)) AS HI0102_HealthCareCodeInformation
	,DTP_2100C.DTP01_DateTimeQualifier
	,DTP_2100C.DTP02_DateTimePeriodFormatQualifier
	,DTP_2100C.DTP03_DateTimePeriod
	,NULL AS EB01_EligibilityOrBenefitInformationCode
	,NULL AS EB02_CoverageLevelCode
	,NULL AS EB03_ServiceTypeCode
	,NULL AS EB04_InsuranceTypeCode
	,NULL AS EB05_PlanCoverageDescription
	,NULL AS EB06_TimePeriodQualifier
	,NULL AS EB07_MonetaryAmount
	,NULL AS EB08_PercentageAsDecimal
	,NULL AS EB09_QuantityQualifier
	,NULL AS EB10_Quantity
	,NULL AS EB11_YesNoConditionOrResponseCode
	,NULL AS EB12_YesNoConditionOrResponseCode
	,NULL AS EB13_CompositeMedicalProcedureIdentifier
	,NULL AS EB1301_ProductServiceIdQualifier
	,NULL AS EB1302_ProductServiceId
	,NULL AS EB1303_ProcedureModifier
	,NULL AS EB1304_ProcedureModifier
	,NULL AS EB1305_ProcedureModifier
	,NULL AS EB1306_ProcedureModifier
	,NULL AS EB1308_ProductServiceId
	,NULL AS EB14_CompositeDiagnosisCodePointer
	,NULL AS EB1401_DiagnosisCodePointer
	,NULL AS HSD01_QuantityQualifier
	,NULL AS HSD02_Quantity
	,NULL AS HSD03_UnitOrBasisForMeasurementCode
	,NULL AS HSD04_SampleSelectionModulus
	,NULL AS HSD05_TimePeriodQualifier
	,NULL AS HSD06_NumberOfPeriods
	,NULL AS HSD07_ShipDeliveryOrCalendarPatternCode
	,NULL AS HSD08_ShipDeliveryPatternTimeCode
	,NULL AS DTP01_DateTimeQualifier
	,NULL AS DTP02_DateTimePeriodFormatQualifier
	,NULL AS DTP03_DateTimePeriod
	,NULL AS AAA01_YesNoConditionOrResponseCode
	,NULL AS AAA03_RejectReasonCode
	,NULL AS AAA04_Follow_UpActionCode
	,NULL AS LS01_LoopIdentifierCode
	,NULL AS NM101_EntityIdentifierCode
	,NULL AS NM102_EntityTypeQualifier
	,NULL AS NM103_NameLastOrOrganizationName
	,NULL AS NM104_NameFirst
	,NULL AS NM105_NameMiddle
	,NULL AS NM107_NameSuffix
	,NULL AS NM108_IdentificationCodeQualifier
	,NULL AS NM109_IdentificationCode
	,NULL AS NM110_EntityRelationshipCode
	,NULL AS N301_AddressInformation
	,NULL AS N302_AddressInformation
	,NULL AS N401_CityName
	,NULL AS N402_StateOrProvinceCode
	,NULL AS N403_PostalCode
	,NULL AS N404_CountryCode
	,NULL AS LE01_LoopIdentifierCode
	,HL_2000D.HL01_HierarchicalIDNumber
	,HL_2000D.HL02_HierarchicalParentIDNumber
	,HL_2000D.HL03_HierarchicalLevelCode
	,HL_2000D.HL04_HierarchicalChildCode
	,TRN_2000D.TRN01_TraceTypeCode
	,TRN_2000D.TRN02_TraceNumber
	,TRN_2000D.TRN03_TraceAssigningEntityIdentifier
	,TRN_2000D.TRN04_TraceAssigningEntityAdditionalIdentifier
	,NM1_2100D.NM101_EntityIdentifierCode
	,NM1_2100D.NM102_EntityTypeQualifier
	,NM1_2100D.NM103_NameLastOrOrganization
	,NM1_2100D.NM104_NameFirst
	,NM1_2100D.NM105_NameMiddle
	,NM1_2100D.NM107_NameSuffix	
	,REF_2100D.REF01_ReferenceIdentificationQualifier
	,REF_2100D.REF02_DependentSupplementalIdentifier
	,REF_2100D.REF03_Description
	,N3_2100D.N301_AddressLine
	,N3_2100D.N302_AddressLine
	,N4_2100D.N401_CityName
	,N4_2100D.N402_StateCode
	,N4_2100D.N403_PostalZoneorZIPCode
	,NULL AS AAA01_YesNoConditionOrResponseCode
	,NULL AS AAA03_RejectReasonCode
	,NULL AS AAA04_Follow_UpActionCode
	,PRV_2100D.PRV01_ProviderCode
	,PRV_2100D.PRV02_ReferenceIdentificationQualifier
	,PRV_2100D.PRV03_ProviderIdentifier
	,DMG_2100D.DMG01_DateTimePeriodFormatQualifier
	,DMG_2100D.DMG02_BirthDate
	,DMG_2100D.DMG03_GenderCode
	,INS_2100D.INS01_InsuredIndicator
	,INS_2100D.INS02_IndividualRelationshipCode
	,INS_2100D.INS03_MaintenanceTypeCode
	,INS_2100D.INS04_MaintenanceReasonCode
	,INS_2100D.INS17_BirthSequenceNumber
	,HI_2100D.HI01_HealthCareCodeInformation
	,LEFT(HI_2100D.HI01_HealthCareCodeInformation, CHARINDEX(@cSeparator, HI_2100D.HI01_HealthCareCodeInformation) - 1)  AS HI0101_HealthCareCodeInformation
	,SUBSTRING(HI_2100D.HI01_HealthCareCodeInformation, CHARINDEX(@cSeparator, HI_2100D.HI01_HealthCareCodeInformation) + 1, LEN(HI_2100D.HI01_HealthCareCodeInformation)) AS HI0102_HealthCareCodeInformation
	,DTP_2100D.DTP01_DateTimeQualifier
	,DTP_2100D.DTP02_DateTimePeriodFormatQualifier
	,DTP_2100D.DTP03_DateTimePeriod
	,NULL AS EB01_EligibilityOrBenefitInformationCode
	,NULL AS EB02_CoverageLevelCode
	,NULL AS EB03_ServiceTypeCode
	,NULL AS EB04_InsuranceTypeCode
	,NULL AS EB05_PlanCoverageDescription
	,NULL AS EB06_TimePeriodQualifier
	,NULL AS EB07_MonetaryAmount
	,NULL AS EB08_PercentageAsDecimal
	,NULL AS EB09_QuantityQualifier
	,NULL AS EB10_Quantity
	,NULL AS EB11_YesNoConditionOrResponseCode
	,NULL AS EB12_YesNoConditionOrResponseCode
	,NULL AS EB13_CompositeMedicalProcedureIdentifier
	,NULL AS EB1301_ProductServiceIdQualifier
	,NULL AS EB1302_ProductServiceId
	,NULL AS EB1303_ProcedureModifier
	,NULL AS EB1304_ProcedureModifier
	,NULL AS EB1305_ProcedureModifier
	,NULL AS EB1306_ProcedureModifier
	,NULL AS EB1308_ProductServiceId
	,NULL AS EB14_CompositeDiagnosisCodePointer
	,NULL AS EB1401_DiagnosisCodePointer
	,NULL AS EB1402_DiagnosisCodePointer
	,NULL AS EB1403_DiagnosisCodePointer
	,NULL AS EB1404_DiagnosisCodePointer
	,NULL AS HSD01_QuantityQualifier
	,NULL AS HSD02_Quantity
	,NULL AS HSD03_UnitOrBasisForMeasurementCode
	,NULL AS DTP01_DateTimeQualifier
	,NULL AS DTP02_DateTimePeriodFormatQualifier
	,NULL AS DTP03_DateTimePeriod
	,NULL AS AAA01_YesNoConditionOrResponseCode
	,NULL AS AAA03_RejectReasonCode
	,NULL AS AAA04_Follow_UpActionCode
	,III_2110D.III01_CodeListQualifierCode
	,III_2110D.III02_IndustryCode
	,III_2110D.III03_CodeCategory
	,NULL AS LS01_LoopIdentifierCode
	,NULL AS NM101_EntityIdentifierCode
	,NULL AS NM102_EntityTypeQualifier
	,NULL AS NM103_NameLastOrOrganizationName
	,NULL AS NM104_NameFirst
	,NULL AS NM105_NameMiddle
	,NULL AS NM107_NameSuffix
	,NULL AS NM108_IdentificationCodeQualifier
	,NULL AS NM109_IdentificationCode
	,NULL AS NM110_EntityRelationshipCode
	,NULL AS N301_AddressInformation
	,NULL AS N302_AddressInformation
	,NULL AS N401_CityName
	,NULL AS N402_StateOrProvinceCode
	,NULL AS N403_PostalCode
	,NULL AS N404_CountryCode
	,NULL AS N405_LocationQualifier
	,NULL AS N406_LocationIdentifier
	,NULL AS N407_CountrySubdivisionCode
	,NULL AS LE01_LoopIdentifierCode
	,NULL AS SE01_TransactionSegmentCount
	,SE.SE02_TransactionSetControlNumber
FROM x12IOST ST
	INNER JOIN x12IOSE SE
		ON ST.mapJobID = SE.mapJobID
		AND ST.RecordID = SE.ParentRecordID
	INNER JOIN x12IOBHT BHT
		ON ST.mapJobID = BHT.mapJobID
		AND ST.RecordID = BHT.ParentRecordID
	--2000A
	INNER JOIN x12IOHL HL_2000A
		ON ST.mapJobID = HL_2000A.mapJobID
		AND ST.RecordID = HL_2000A.ParentRecordID
		AND HL_2000A.LoopID = 4
			--2100A
			INNER JOIN x12IONM1 NM1_2100A
				ON HL_2000A.mapJobID = NM1_2100A.mapJobID
				AND HL_2000A.RecordID = NM1_2100A.ParentRecordID
				AND NM1_2100A.LoopID = 5
	--2000B
	INNER JOIN x12IOHL HL_2000B
		ON HL_2000A.mapJobID = HL_2000B.mapJobID
		AND HL_2000A.RecordID = HL_2000B.ParentRecordID
		AND HL_2000B.LoopID = 6
			--2100B
			INNER JOIN x12IONM1 NM1_2100B
				ON HL_2000B.mapJobID = NM1_2100B.mapJobID
				AND HL_2000B.RecordID = NM1_2100B.ParentRecordID
				AND NM1_2100B.LoopID = 7
			LEFT JOIN x12IOREF REF_2100B
				ON NM1_2100B.mapJobID = REF_2100B.mapJobID
				AND NM1_2100B.RecordID = REF_2100B.ParentRecordID
				AND NM1_2100B.LoopID = REF_2100B.LoopID
			LEFT JOIN x12IOPRV PRV_2100B
				ON NM1_2100B.mapJobID = PRV_2100B.mapJobID
				AND NM1_2100B.RecordID = PRV_2100B.ParentRecordID
				AND NM1_2100B.LoopID = PRV_2100B.LoopID
	--2000C
	INNER JOIN x12IOHL HL_2000C
		ON HL_2000B.mapJobID = HL_2000C.mapJobID
		AND HL_2000B.RecordID = HL_2000C.ParentRecordID
		AND HL_2000C.LoopID = 8
	LEFT JOIN x12IOTRN TRN_2000C
		ON HL_2000C.mapJobID = TRN_2000C.mapJobID
		AND HL_2000C.RecordID = TRN_2000C.ParentRecordID
		AND HL_2000C.LoopID = TRN_2000C.LoopID
			--2100C
			INNER JOIN x12IONM1 NM1_2100C
				ON HL_2000C.mapJobID = NM1_2100C.mapJobID
				AND HL_2000C.RecordID = NM1_2100C.ParentRecordID
				AND NM1_2100C.LoopID = 9
			LEFT JOIN x12IOREF REF_2100C
				ON NM1_2100C.mapJobID = REF_2100C.mapJobID
				AND NM1_2100C.RecordID = REF_2100C.ParentRecordID
				AND NM1_2100C.LoopID = REF_2100C.LoopID
			LEFT JOIN x12ION3 N3_2100C
				ON NM1_2100C.mapJobID = N3_2100C.mapJobID
				AND NM1_2100C.RecordID = N3_2100C.ParentRecordID
				AND NM1_2100C.LoopID = N3_2100C.LoopID
			LEFT JOIN x12ION4 N4_2100C
				ON NM1_2100C.mapJobID = N4_2100C.mapJobID
				AND NM1_2100C.RecordID = N4_2100C.ParentRecordID
				AND NM1_2100C.LoopID = N4_2100C.LoopID
			LEFT JOIN x12IOPRV PRV_2100C
				ON NM1_2100C.mapJobID = PRV_2100C.mapJobID
				AND NM1_2100C.RecordID = PRV_2100C.ParentRecordID
				AND NM1_2100C.LoopID = PRV_2100C.LoopID
			LEFT JOIN x12IODMG DMG_2100C
				ON NM1_2100C.mapJobID = DMG_2100C.mapJobID
				AND NM1_2100C.RecordID = DMG_2100C.ParentRecordID
				AND NM1_2100C.LoopID = DMG_2100C.LoopID
			LEFT JOIN x12IOINS INS_2100C
				ON NM1_2100C.mapJobID = INS_2100C.mapJobID
				AND NM1_2100C.RecordID = INS_2100C.ParentRecordID
				AND NM1_2100C.LoopID = INS_2100C.LoopID
			LEFT JOIN x12IOHI HI_2100C
				ON NM1_2100C.mapJobID = HI_2100C.mapJobID
				AND NM1_2100C.RecordID = HI_2100C.ParentRecordID
				AND NM1_2100C.LoopID = HI_2100C.LoopID
			LEFT JOIN x12IODTP DTP_2100C
				ON NM1_2100C.mapJobID = DTP_2100C.mapJobID
				AND NM1_2100C.RecordID = DTP_2100C.ParentRecordID
				AND NM1_2100C.LoopID = DTP_2100C.LoopID			
	--2000D
	LEFT JOIN x12IOHL HL_2000D
		ON HL_2000C.mapJobID = HL_2000D.mapJobID
		AND HL_2000C.RecordID = HL_2000D.ParentRecordID
		AND HL_2000D.LoopID = 11
	LEFT JOIN x12IOTRN TRN_2000D
		ON HL_2000D.mapJobID = TRN_2000D.mapJobID
		AND HL_2000D.RecordID = TRN_2000D.ParentRecordID
		AND HL_2000D.LoopID = TRN_2000D.LoopID
			--2100D
			LEFT JOIN x12IONM1 NM1_2100D
				ON HL_2000D.mapJobID = NM1_2100D.mapJobID
				AND HL_2000D.RecordID = NM1_2100D.ParentRecordID
				AND NM1_2100D.LoopID = 12
			LEFT JOIN x12IOREF REF_2100D
				ON NM1_2100D.mapJobID = REF_2100D.mapJobID
				AND NM1_2100D.RecordID = REF_2100D.ParentRecordID
				AND NM1_2100D.LoopID = REF_2100D.LoopID
			LEFT JOIN x12ION3 N3_2100D
				ON NM1_2100D.mapJobID = N3_2100D.mapJobID
				AND NM1_2100D.RecordID = N3_2100D.ParentRecordID
				AND NM1_2100D.LoopID = N3_2100D.LoopID
			LEFT JOIN x12ION4 N4_2100D
				ON NM1_2100D.mapJobID = N4_2100D.mapJobID
				AND NM1_2100D.RecordID = N4_2100D.ParentRecordID
				AND NM1_2100D.LoopID = N4_2100D.LoopID
			LEFT JOIN x12IOPRV PRV_2100D
				ON NM1_2100D.mapJobID = PRV_2100D.mapJobID
				AND NM1_2100D.RecordID = PRV_2100D.ParentRecordID
				AND NM1_2100D.LoopID = PRV_2100D.LoopID
			LEFT JOIN x12IODMG DMG_2100D
				ON NM1_2100D.mapJobID = DMG_2100D.mapJobID
				AND NM1_2100D.RecordID = DMG_2100D.ParentRecordID
				AND NM1_2100D.LoopID = DMG_2100D.LoopID
			LEFT JOIN x12IOINS INS_2100D
				ON NM1_2100D.mapJobID = INS_2100D.mapJobID
				AND NM1_2100D.RecordID = INS_2100D.ParentRecordID
				AND NM1_2100D.LoopID = INS_2100D.LoopID
			LEFT JOIN x12IOHI HI_2100D
				ON NM1_2100D.mapJobID = HI_2100D.mapJobID
				AND NM1_2100D.RecordID = HI_2100D.ParentRecordID
				AND NM1_2100D.LoopID = HI_2100D.LoopID
			LEFT JOIN x12IODTP DTP_2100D
				ON NM1_2100D.mapJobID = DTP_2100D.mapJobID
				AND NM1_2100D.RecordID = DTP_2100D.ParentRecordID
				AND NM1_2100D.LoopID = DTP_2100D.LoopID
					--2110D
					LEFT JOIN x12IOEQ EQ_2110D
						ON NM1_2100D.mapJobID = EQ_2110D.mapJobID
						AND NM1_2100D.RecordID = EQ_2110D.ParentRecordID
						AND EQ_2110D.LoopID = 13
					LEFT JOIN x12IOIII III_2110D
						ON EQ_2110D.mapJobID = III_2110D.mapJobID
						AND EQ_2110D.RecordID = III_2110D.ParentRecordID
						AND EQ_2110D.LoopID = III_2110D.LoopID				
WHERE ST.mapJobID = @intJobID
    
END

GO

EXEC DBA.StageToDBO   

GO