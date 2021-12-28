
CREATE PROCEDURE stage.sp_dsDataIO_Copy_From_DataIO_BAS
			(
				@intClientID			int,
				@intJobID 			int,
				@intJobRunLogID			int,
				@intDataSetID			int
			)


AS


/******************************************************************
Purpose :	This Procedure will handle copying test data sets from the dsDataIO tables into the 
		DataIO tables for the BAS data

Inputs  :   	intClientID  		mapEmployersID
		intJobID		mapJobsID
		intJobRunLogID	 	mapJobLoadLogID
		intDataSetID		mapDataSetID which is used to identify the test data set to be copied
	    	mapClientID
		
Returns :   	None

Authors	:	Richard W Collins	3/18/2014
		

History:	New SP documented in QC #189419
		
		Richard W Collins	05/02/2014
		Modified to include new columns for DataIOMember Table DependentStatusCode, DependentStatusDescription
Notes:		

DECLARE	@intClientID		int
DECLARE	@intJobID		int
DECLARE	@intJobRunLogID		int
DECLARE	@intDataSetID		int

SET 	@intClientID		= 22043
SET	@intJobID 		= 3336
SET	@intJobRunLogID		= -1
SET	@intDataSetID 		= 1

EXEC sp_dsDataIO_Copy_From_DataIO_BAS @intClientID, @intJobID, @intJobRunLogID, @intDataSetID

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

DECLARE	@vcRegValue			varchar(255)

/*
	DECLARE	@intClientID		int
	DECLARE	@intJobID		int
	DECLARE	@intJobRunLogID		int
	DECLARE	@intDataSetID		int

	SET 	@intClientID		= 22043
	SET	@intJobID 		= 3336
	SET	@intJobRunLogID		= -1
	SET	@intDataSetID 		= 1
*/



SET	@varSPName = 'sp_dsDataIO_Copy_From_DataIO_BAS'




/***************************************************************

dsDataIOMember Copy to DataIOMember

***************************************************************/
SET 	@varLogMsg = 'dsDataIOMember Copy'


INSERT INTO DataIOMember
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[MemberGUID] 
	,[TestFlag] 
	,[RelationCode] 
	,[SSN] 
	,[DependentOrder] 
	,[BeneficiaryCode] 
	,[VerificationFlag] 
	,[VerificationEffectiveDate] 
	,[EmploymentStatusCode] 
	,[EmploymentStatusEffectiveDate] 
	,[MemberStatusCode] 
	,[MemberStatusEffectiveDate] 
	,[ClassCode] 
	,[ClassEffectiveDate] 
	,[LocationCode] 
	,[LocationEffectiveDate] 
	,[DepartmentCode] 
	,[DepartmentEffectiveDate] 
	,[JobTitleCode] 
	,[JobTitleEffectiveDate] 
	,[OccupationCode] 
	,[HoursWorkedPerWeek] 
	,[PayCycleCode] 
	,[PayStatusCode] 
	,[PayCheckFreq] 
	,[BirthDate] 
	,[BirthState] 
	,[HireDate] 
	,[RehireDate] 
	,[AdjustedHireDate] 
	,[TerminationDate] 
	,[RetirementDate] 
	,[LOABeginDate] 
	,[LOAEndDate] 
	,[LOAStatusCode] 
	,[LOAPayStatusCode] 
	,[LTDBeginDate] 
	,[LTDEndDate] 
	,[DeathDate] 
	,[DisabledFlag] 
	,[LoginUserName] 
	,[LoginPassword] 
	,[GenderCode] 
	,[MaritalStatusCode] 
	,[NamePrefix] 
	,[NameFirst] 
	,[NameMiddle] 
	,[NameLast] 
	,[NameSuffix] 
	,[Address1] 
	,[Address2] 
	,[City] 
	,[State] 
	,[Zip] 
	,[County] 
	,[Country] 
	,[AddressEffectiveDate] 
	,[OverrideEligibilityFlag] 
	,[OverrideZip] 
	,[OverrideState] 
	,[HomePhone] 
	,[CellPhone] 
	,[WorkPhone] 
	,[WorkPhoneExt] 
	,[Fax] 
	,[Email] 
	,[LocationCode2] 
	,[DivisionCode] 
	,[DivisionEffectiveDate]
	,[Address3]
	-- QC #191642
	,[DependentStatusCode]
	,[DependentStatusDescription]
	-- End QC #191642
	)
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[MemberGUID] 
	,[TestFlag] 
	,[RelationCode] 
	,[SSN] 
	,[DependentOrder] 
	,[BeneficiaryCode] 
	,[VerificationFlag] 
	,[VerificationEffectiveDate] 
	,[EmploymentStatusCode] 
	,[EmploymentStatusEffectiveDate] 
	,[MemberStatusCode] 
	,[MemberStatusEffectiveDate] 
	,[ClassCode] 
	,[ClassEffectiveDate] 
	,[LocationCode] 
	,[LocationEffectiveDate] 
	,[DepartmentCode] 
	,[DepartmentEffectiveDate] 
	,[JobTitleCode] 
	,[JobTitleEffectiveDate] 
	,[OccupationCode] 
	,[HoursWorkedPerWeek] 
	,[PayCycleCode] 
	,[PayStatusCode] 
	,[PayCheckFreq] 
	,[BirthDate] 
	,[BirthState] 
	,[HireDate] 
	,[RehireDate] 
	,[AdjustedHireDate] 
	,[TerminationDate] 
	,[RetirementDate] 
	,[LOABeginDate] 
	,[LOAEndDate] 
	,[LOAStatusCode] 
	,[LOAPayStatusCode] 
	,[LTDBeginDate] 
	,[LTDEndDate] 
	,[DeathDate] 
	,[DisabledFlag] 
	,[LoginUserName] 
	,[LoginPassword] 
	,[GenderCode] 
	,[MaritalStatusCode] 
	,[NamePrefix] 
	,[NameFirst] 
	,[NameMiddle] 
	,[NameLast] 
	,[NameSuffix] 
	,[Address1] 
	,[Address2] 
	,[City] 
	,[State] 
	,[Zip] 
	,[County] 
	,[Country] 
	,[AddressEffectiveDate] 
	,[OverrideEligibilityFlag] 
	,[OverrideZip] 
	,[OverrideState] 
	,[HomePhone] 
	,[CellPhone] 
	,[WorkPhone] 
	,[WorkPhoneExt] 
	,[Fax] 
	,[Email] 
	,[LocationCode2] 
	,[DivisionCode] 
	,[DivisionEffectiveDate] 
	,[Address3]
	-- QC #191642
	,[DependentStatusCode]
	,[DependentStatusDescription]
	-- End QC #191642
FROM dsDataIOMember 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  






/***************************************************************

dsDataIOClaim Copy to DataIOClaim

***************************************************************/
SET 	@varLogMsg = 'dsDataIOClaim Copy'


INSERT INTO DataIOClaim
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[RowCreateDate] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[ClaimantCustomerID] 
	,[UserID] 
	,[AdminAreaCode] 
	,[UserGroupID] 
	,[ClaimReceiveDate] 
	,[EmployeeFormReceiveCode] 
	,[EmployerFormReceiveCode] 
	,[MedicalInformationReceiveCode] 
	,[ClaimSourceSystemCode] 
	,[SourceSystemClaimID] 
	,[UPCEmployeePolicyCode] 
	,[ClaimLitigation] 
	,[ClaimEditCode] 
	,[LastPaymentEndDate] 
	,[ClaimFileLocationCode] 
	,[ClaimConversionDate] 
	,[LeadDayQuantity] 
	,[RecurrentClaimFICAComponentCode] 
	,[ClaimPhaseCode] 
	,[CashFlowPlusIndicatorCode] 
	,[BuyoutIndicatorCode] 
	,[TakeoverClaimIndicatorCode] 
	,[ClaimInformationCompleteDate] 
	,[ClaimTypeCode] 
	,[ClaimPaymentFrequencyCode] 
	,[LifeClaimedAmount] 
	,[ADDClaimantAmount] 
	,[GroupUniversalLifeIndicatorCode] 
	,[ReinsuranceIndicatorCode] 
	,[ExtractDate] 
	,[NavilinkIndicatorCode] 
	,[InsuringEntityCode]
	,[CCPPlatformIndicatorCode]
	)
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[RowCreateDate] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[ClaimantCustomerID] 
	,[UserID] 
	,[AdminAreaCode] 
	,[UserGroupID] 
	,[ClaimReceiveDate] 
	,[EmployeeFormReceiveCode] 
	,[EmployerFormReceiveCode] 
	,[MedicalInformationReceiveCode] 
	,[ClaimSourceSystemCode] 
	,[SourceSystemClaimID] 
	,[UPCEmployeePolicyCode] 
	,[ClaimLitigation] 
	,[ClaimEditCode] 
	,[LastPaymentEndDate] 
	,[ClaimFileLocationCode] 
	,[ClaimConversionDate] 
	,[LeadDayQuantity] 
	,[RecurrentClaimFICAComponentCode] 
	,[ClaimPhaseCode] 
	,[CashFlowPlusIndicatorCode] 
	,[BuyoutIndicatorCode] 
	,[TakeoverClaimIndicatorCode] 
	,[ClaimInformationCompleteDate] 
	,[ClaimTypeCode] 
	,[ClaimPaymentFrequencyCode] 
	,[LifeClaimedAmount] 
	,[ADDClaimantAmount] 
	,[GroupUniversalLifeIndicatorCode] 
	,[ReinsuranceIndicatorCode] 
	,[ExtractDate] 
	,[NavilinkIndicatorCode] 
	,[InsuringEntityCode] 
	,[CCPPlatformIndicatorCode]
FROM dsDataIOClaim 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOClaimantInfo Copy to DataIOClaimantInfo

***************************************************************/
SET 	@varLogMsg = 'dsDataIOClaimantInfo Copy'


INSERT INTO DataIOClaimantInfo
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[UserCreateID] 
	,[ClaimantCustomerID] 
	,[ClaimantInsuredRelationshipTypeCode] 
	,[DisabilityEventCode] 
	,[OccupationRelatedCode] 
	,[PrimaryDiagnosisCode] 
	,[SecondaryDiagnosisCode] 
	,[DisabilityBeginDate] 
	,[ClaimResolutionExpectedDate] 
	,[FirstTreatmentDate] 
	,[FirstHospitalizationBeginDate] 
	,[ActualMaternityDeliveryDate] 
	,[DisabilityCertifyEndDate] 
	,[BASOccupationCode] 
	,[JobTitleText] 
	,[WorkLevelCode] 
	,[ParttimeRTWDate] 
	,[LastWorkDate] 
	,[FulltimeRTWDate] 
	,[LossDate] 
	,[EventCauseCode] 
	,[CatastrophicEventCode] 
	,[StudentIndicatorCode] 
	,[HandicappedIndicatorCode]
	,[ExtractDate]
	)
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[UserCreateID] 
	,[ClaimantCustomerID] 
	,[ClaimantInsuredRelationshipTypeCode] 
	,[DisabilityEventCode] 
	,[OccupationRelatedCode] 
	,[PrimaryDiagnosisCode] 
	,[SecondaryDiagnosisCode] 
	,[DisabilityBeginDate] 
	,[ClaimResolutionExpectedDate] 
	,[FirstTreatmentDate] 
	,[FirstHospitalizationBeginDate] 
	,[ActualMaternityDeliveryDate] 
	,[DisabilityCertifyEndDate] 
	,[BASOccupationCode] 
	,[JobTitleText] 
	,[WorkLevelCode] 
	,[ParttimeRTWDate] 
	,[LastWorkDate] 
	,[FulltimeRTWDate] 
	,[LossDate] 
	,[EventCauseCode] 
	,[CatastrophicEventCode] 
	,[StudentIndicatorCode] 
	,[HandicappedIndicatorCode] 
	,[ExtractDate]
FROM dsDataIOClaimantInfo 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOClaimPayment Copy to DataIOClaimPayment

***************************************************************/
SET 	@varLogMsg = 'dsDataIOClaimPayment Copy'


INSERT INTO DataIOClaimPayment
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[ClaimPaymentID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[ClaimPaymentRecordCreateTimestamp] 
	,[ServiceTypeCode] 
	,[PaymentTypeCode] 
	,[PaymentScheduleUserID] 
	,[ApproverUserID] 
	,[CompanyFundCode] 
	,[CompanyFundBankID] 
	,[CompanyFundBankSequenceID] 
	,[ClaimPaymentTransmissionMethodCode] 
	,[DirectDepositCode] 
	,[ClaimPaymentAmount] 
	,[PayeeCustomerID] 
	,[PayeeInternalSequenceID] 
	,[RoutingMethodCode] 
	,[ReissueCode] 
	,[PaymentPeriodBeginDate] 
	,[PaymentPeriodEndDate] 
	,[ClaimPaymentDisplayID] 
	,[PolicyFICAMatchIndicatorCode] 
	,[AlternateFundingTypeCode] 
	,[CheckDate]
	,[ExtractDate])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[ClaimPaymentID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[ClaimPaymentRecordCreateTimestamp] 
	,[ServiceTypeCode] 
	,[PaymentTypeCode] 
	,[PaymentScheduleUserID] 
	,[ApproverUserID] 
	,[CompanyFundCode] 
	,[CompanyFundBankID] 
	,[CompanyFundBankSequenceID] 
	,[ClaimPaymentTransmissionMethodCode] 
	,[DirectDepositCode] 
	,[ClaimPaymentAmount] 
	,[PayeeCustomerID] 
	,[PayeeInternalSequenceID] 
	,[RoutingMethodCode] 
	,[ReissueCode] 
	,[PaymentPeriodBeginDate] 
	,[PaymentPeriodEndDate] 
	,[ClaimPaymentDisplayID] 
	,[PolicyFICAMatchIndicatorCode] 
	,[AlternateFundingTypeCode] 
	,[CheckDate] 
	,[ExtractDate]
FROM dsDataIOClaimPayment 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOClaimPaymentDetail Copy to DataIOClaimPaymentDetail

***************************************************************/
SET 	@varLogMsg = 'dsDataIOClaimPaymentDetail Copy'


INSERT INTO DataIOClaimPaymentDetail
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[ClaimPaymentID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[ComponentCode] 
	,[BeginDate] 
	,[SecondaryJurisdictionCode] 
	,[SecondaryJurisdictionTypeCode] 
	,[EndDate] 
	,[ComponentAmount] 
	,[AdvisetoPayServiceBenefitPercent] 
	,[EOBTextID]
	,[ExtractDate])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[ClaimPaymentID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[ComponentCode] 
	,[BeginDate] 
	,[SecondaryJurisdictionCode] 
	,[SecondaryJurisdictionTypeCode] 
	,[EndDate] 
	,[ComponentAmount] 
	,[AdvisetoPayServiceBenefitPercent] 
	,[EOBTextID] 
	,[ExtractDate]
FROM dsDataIOClaimPaymentDetail 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 5
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOClaimPaymentStatus Copy to DataIOClaimPaymentStatus

***************************************************************/
SET 	@varLogMsg = 'dsDataIOClaimPaymentStatus Copy'


INSERT INTO DataIOClaimPaymentStatus
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[ClaimPaymentID] 
	,[PaymentStatusRecordCreateTimestamp] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[UserCreateID] 
	,[ClaimPaymentStatusCode] 
	,[SourceModuleID] 
	,[BatchCycleDate]
	,[ExtractDate])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[ClaimPaymentID] 
	,[PaymentStatusRecordCreateTimestamp] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[UserCreateID] 
	,[ClaimPaymentStatusCode] 
	,[SourceModuleID] 
	,[BatchCycleDate] 
	,[ExtractDate]
FROM dsDataIOClaimPaymentStatus 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOClaimStatus Copy to DataIOClaimStatus

***************************************************************/
SET 	@varLogMsg = 'dsDataIOClaimStatus Copy'


INSERT INTO DataIOClaimStatus
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[RowCreateDate] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[UserGroupID] 
	,[ClaimStatusEventCode] 
	,[ClaimStatusTypeCode] 
	,[ClaimStatusReasonCode] 
	,[ClaimStatusEffectiveDate]
	,[ExtractDate])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[RowCreateDate] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[UserGroupID] 
	,[ClaimStatusEventCode] 
	,[ClaimStatusTypeCode] 
	,[ClaimStatusReasonCode] 
	,[ClaimStatusEffectiveDate] 
	,[ExtractDate]
FROM dsDataIOClaimStatus 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 7
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOComponentPayee Copy to DataIOComponentPayee

***************************************************************/
SET 	@varLogMsg = 'dsDataIOComponentPayee Copy'


INSERT INTO DataIOComponentPayee
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[PaymentTypeCode] 
	,[ComponentCode] 
	,[BeginDate] 
	,[SecondaryJurisdictionCode] 
	,[PayeeCustomerID] 
	,[PayeeInternalSequenceID] 
	,[PayeeRecordCreateTimestamp] 
	,[AssignorCustomerID] 
	,[AssignorInternalSequenceID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[SecondaryJurisdictionTypeCode] 
	,[EndDate] 
	,[RowCreateDate] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[ComponentAmount] 
	,[ServiceTypeCode] 
	,[AdvicetoPayServiceBenefitPercent] 
	,[BatchProcessCode] 
	,[PayeeCurrentStatusCode] 
	,[DeleteDate]
	,[ExtractDate])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[PaymentTypeCode] 
	,[ComponentCode] 
	,[BeginDate] 
	,[SecondaryJurisdictionCode] 
	,[PayeeCustomerID] 
	,[PayeeInternalSequenceID] 
	,[PayeeRecordCreateTimestamp] 
	,[AssignorCustomerID] 
	,[AssignorInternalSequenceID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[SecondaryJurisdictionTypeCode] 
	,[EndDate] 
	,[RowCreateDate] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[ComponentAmount] 
	,[ServiceTypeCode] 
	,[AdvicetoPayServiceBenefitPercent] 
	,[BatchProcessCode] 
	,[PayeeCurrentStatusCode] 
	,[DeleteDate] 
	,[ExtractDate]
FROM dsDataIOComponentPayee 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 8
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOComponentPayeeHst Copy to DataIOComponentPayeeHst

***************************************************************/
SET 	@varLogMsg = 'dsDataIOComponentPayeeHst Copy'


INSERT INTO DataIOComponentPayeeHst
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClaimID] 
	,[PaymentTypeCode] 
	,[ComponentCode] 
	,[BeginDate] 
	,[SecondaryJurisdictionCode] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[HistoryRowCreateDate] 
	,[SecondaryJurisdictionTypeCode] 
	,[EndDate] 
	,[RowCreateDate] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[ComponentAmount] 
	,[ServiceTypeCode] 
	,[AdvicetoPayServiceBenefitPercent] 
	,[PayeeCustomerID] 
	,[PayeeInternalSequenceID] 
	,[PayeeRecordCreateTimestamp] 
	,[BatchProcessCode] 
	,[AssignorCustomerID] 
	,[AssignorInternalSequenceID] 
	,[ExtractDate])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClaimID] 
	,[PaymentTypeCode] 
	,[ComponentCode] 
	,[BeginDate] 
	,[SecondaryJurisdictionCode] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[HistoryRowCreateDate] 
	,[SecondaryJurisdictionTypeCode] 
	,[EndDate] 
	,[RowCreateDate] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[ComponentAmount] 
	,[ServiceTypeCode] 
	,[AdvicetoPayServiceBenefitPercent] 
	,[PayeeCustomerID] 
	,[PayeeInternalSequenceID] 
	,[PayeeRecordCreateTimestamp] 
	,[BatchProcessCode] 
	,[AssignorCustomerID] 
	,[AssignorInternalSequenceID] 
	,[ExtractDate]
FROM dsDataIOComponentPayeeHst 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 9
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOCustomer Copy to DataIOCustomer

***************************************************************/
SET 	@varLogMsg = 'dsDataIOCustomer Copy'


INSERT INTO DataIOCustomer
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[CustomerID] 
	,[RowCreateDate] 
	,[UserCreateID] 
	,[CustomerTypeCode]
	,[ExtractDate])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[CustomerID] 
	,[RowCreateDate] 
	,[UserCreateID] 
	,[CustomerTypeCode] 
	,[ExtractDate]
FROM dsDataIOCustomer 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOIndividualAgreement Copy to DataIOIndividualAgreement

***************************************************************/
SET 	@varLogMsg = 'dsDataIOIndividualAgreement Copy'


INSERT INTO DataIOIndividualAgreement
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[RowCreateDate] 
	,[AdministrationAreaCode] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[InvalidReasonCode] 
	,[ClaimantCustomerID] 
	,[IndividualCoverageSelectionDate] 
	,[PolicyAutomatedSystemCode] 
	,[CoverageAutomatedSystemCode] 
	,[IndividualCoverageEffectiveDate] 
	,[PolicyID] 
	,[DivisionID] 
	,[TemporaryInsuranceIndicatorCode] 
	,[AntiSelectionIndicatorCode] 
	,[IndividualCoverageTerminationDate] 
	,[ReportLocationCustomerID] 
	,[ReportLocationInternalSequenceID] 
	,[ReportGroupID] 
	,[PayGroupID] 
	,[CCPBillControlIdentifier] 
	,[CCPSectionNumberIdentifier] 
	,[CCPIndividualAgreementIdentifier] 
	,[CCPPortabilityIndicator] 
	,[D_RNS]
	,[ExtractDate])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[RowCreateDate] 
	,[AdministrationAreaCode] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[InvalidReasonCode] 
	,[ClaimantCustomerID] 
	,[IndividualCoverageSelectionDate] 
	,[PolicyAutomatedSystemCode] 
	,[CoverageAutomatedSystemCode] 
	,[IndividualCoverageEffectiveDate] 
	,[PolicyID] 
	,[DivisionID] 
	,[TemporaryInsuranceIndicatorCode] 
	,[AntiSelectionIndicatorCode] 
	,[IndividualCoverageTerminationDate] 
	,[ReportLocationCustomerID] 
	,[ReportLocationInternalSequenceID] 
	,[ReportGroupID] 
	,[PayGroupID] 
	,[CCPBillControlIdentifier] 
	,[CCPSectionNumberIdentifier] 
	,[CCPIndividualAgreementIdentifier] 
	,[CCPPortabilityIndicator] 
	,[D_RNS] 
	,[ExtractDate]
FROM dsDataIOIndividualAgreement 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOIndividualPlan Copy to DataIOIndividualPlan

***************************************************************/
SET 	@varLogMsg = 'dsDataIOIndividualPlan Copy'


INSERT INTO DataIOIndividualPlan
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[PlanID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[RowCreateDate] 
	,[AgreementID] 
	,[PackageID] 
	,[ProductID] 
	,[ProductEligibilityGroupID] 
	,[EligibilityGroupLabelCode] 
	,[ChoiceID] 
	,[PlanLevelCode] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[InvalidReasonCode]
	,[ExtractDate])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[PlanID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[RowCreateDate] 
	,[AgreementID] 
	,[PackageID] 
	,[ProductID] 
	,[ProductEligibilityGroupID] 
	,[EligibilityGroupLabelCode] 
	,[ChoiceID] 
	,[PlanLevelCode] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[InvalidReasonCode] 
	,[ExtractDate]
FROM dsDataIOIndividualPlan 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOInsuredClaimInfo Copy to DataIOInsuredClaimInfo

***************************************************************/
SET 	@varLogMsg = 'dsDataIOInsuredClaimInfo Copy'


INSERT INTO DataIOInsuredClaimInfo
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[EmployeeCustomerID] 
	,[EmployeeHireDate] 
	,[RetireeIndicatorCode] 
	,[EmployeeID] 
	,[RowCreateDate] 
	,[UserCreateID] 
	,[UserUpdateID]
	,[ExtractDate])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[EmployeeCustomerID] 
	,[EmployeeHireDate] 
	,[RetireeIndicatorCode] 
	,[EmployeeID] 
	,[RowCreateDate] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[ExtractDate]
FROM dsDataIOInsuredClaimInfo 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 13
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOLTDClaimCoverage Copy to DataIOLTDClaimCoverage

***************************************************************/
SET 	@varLogMsg = 'dsDataIOLTDClaimCoverage Copy'


INSERT INTO DataIOLTDClaimCoverage
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[RowCreateDate] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[InvalidReasonCode] 
	,[ClaimantCustomerID] 
	,[PlanEarningsAmount] 
	,[EarningsFrequencyModeCode] 
	,[RetirementPriorYearContributionAmount] 
	,[EmployeeAlterTaxContributionPercent] 
	,[EmployeeAlterTaxOverrideCode] 
	,[PlanEliminationQuantity] 
	,[PlanEliminationModeCode] 
	,[PlanEliminationPeriodEndDate] 
	,[PlanDefinitionDisabilityTransitionDate] 
	,[PlanMaximumDurationQuantity] 
	,[PlanMaximumDurationModeCode] 
	,[PlanMaximumDurationDate] 
	,[DurationBasisCode] 
	,[MonthEndAdjustmentCode] 
	,[InterimPlanDurationDate] 
	,[PlanBasicBenefitAmount] 
	,[PlanMinimumBenefitAmount] 
	,[PlanPensionBenefitAmount] 
	,[RiderTypeCode] 
	,[UserMaximumDurationModeCode] 
	,[UserEliminationDayQuantity] 
	,[UserEliminationPeriodEndDate] 
	,[UserDefinitionDisabilityTransitionDate] 
	,[UserMaximumDurationQuantity] 
	,[UserMaximumDurationDayQuantity] 
	,[UserMaximumDurationDate] 
	,[CGFSBenefitPercent] 
	,[WorkWeekQuantity] 
	,[MonthlyBasisCode] 
	,[ClaimPayFrequencyCode] 
	,[PlanDurationRemainderQuantity] 
	,[PlanDurationRemainderModeCode] 
	,[ExtractDate])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[RowCreateDate] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[InvalidReasonCode] 
	,[ClaimantCustomerID] 
	,[PlanEarningsAmount] 
	,[EarningsFrequencyModeCode] 
	,[RetirementPriorYearContributionAmount] 
	,[EmployeeAlterTaxContributionPercent] 
	,[EmployeeAlterTaxOverrideCode] 
	,[PlanEliminationQuantity] 
	,[PlanEliminationModeCode] 
	,[PlanEliminationPeriodEndDate] 
	,[PlanDefinitionDisabilityTransitionDate] 
	,[PlanMaximumDurationQuantity] 
	,[PlanMaximumDurationModeCode] 
	,[PlanMaximumDurationDate] 
	,[DurationBasisCode] 
	,[MonthEndAdjustmentCode] 
	,[InterimPlanDurationDate] 
	,[PlanBasicBenefitAmount] 
	,[PlanMinimumBenefitAmount] 
	,[PlanPensionBenefitAmount] 
	,[RiderTypeCode] 
	,[UserMaximumDurationModeCode] 
	,[UserEliminationDayQuantity] 
	,[UserEliminationPeriodEndDate] 
	,[UserDefinitionDisabilityTransitionDate] 
	,[UserMaximumDurationQuantity] 
	,[UserMaximumDurationDayQuantity] 
	,[UserMaximumDurationDate] 
	,[CGFSBenefitPercent] 
	,[WorkWeekQuantity] 
	,[MonthlyBasisCode] 
	,[ClaimPayFrequencyCode] 
	,[PlanDurationRemainderQuantity] 
	,[PlanDurationRemainderModeCode] 
	,[ExtractDate]
FROM dsDataIOLTDClaimCoverage 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 14
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOOrgName Copy to DataIOOrgName

***************************************************************/
SET 	@varLogMsg = 'dsDataIOOrgName Copy'


INSERT INTO DataIOOrgName
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[CustomerID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[OrgFirstName] 
	,[OrgSecondName] 
	,[UserCreateID] 
	,[OrgShortName]
	,[ExtractDate])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[CustomerID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[OrgFirstName] 
	,[OrgSecondName] 
	,[UserCreateID] 
	,[OrgShortName] 
	,[ExtractDate]
FROM dsDataIOOrgName 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 15
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOOverpayment Copy to DataIOOverpayment

***************************************************************/
SET 	@varLogMsg = 'dsDataIOOverpayment Copy'


INSERT INTO DataIOOverpayment
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClaimID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[OverpaymentRecordCreateTimestamp] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[OverpaymentTotalAmount] 
	,[OverpaymentCurrentBalanceAmount] 
	,[OverpaymentReasonCode] 
	,[OverpaymentReceiptMethodCode] 
	,[OverpaymentReceiptExpectedAmount] 
	,[NonPaymentPeriodBeginDate] 
	,[NonPaymentPeriodEndDate] 
	,[CustomerID] 
	,[InternalSequenceID] 
	,[OverpaymentCustomerTypeCode] 
	,[NonPaymentPeriodCreateCode]
	,[ExtractDate])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClaimID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[OverpaymentRecordCreateTimestamp] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[OverpaymentTotalAmount] 
	,[OverpaymentCurrentBalanceAmount] 
	,[OverpaymentReasonCode] 
	,[OverpaymentReceiptMethodCode] 
	,[OverpaymentReceiptExpectedAmount] 
	,[NonPaymentPeriodBeginDate] 
	,[NonPaymentPeriodEndDate] 
	,[CustomerID] 
	,[InternalSequenceID] 
	,[OverpaymentCustomerTypeCode] 
	,[NonPaymentPeriodCreateCode] 
	,[ExtractDate]
FROM dsDataIOOverpayment 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 16
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOOverpaymentReceipt Copy to DataIOOverpaymentReceipt

***************************************************************/
SET 	@varLogMsg = 'dsDataIOOverpaymentReceipt Copy'


INSERT INTO DataIOOverpaymentReceipt
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClaimID] 
	,[OverpaymentRecordCreateTimestamp] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[ReceiptRecordCreateTimestamp] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[InvalidReasonCode] 
	,[SourceModuleID] 
	,[OverpaymentReceiptTypeCode] 
	,[ClaimPaymentID] 
	,[OverpaymentReceiptDate] 
	,[OverpaymentReceiptAmount] 
	,[BatchCycleDate] 
	,[RefundCheckID]
	,[ExtractDate])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClaimID] 
	,[OverpaymentRecordCreateTimestamp] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[ReceiptRecordCreateTimestamp] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[InvalidReasonCode] 
	,[SourceModuleID] 
	,[OverpaymentReceiptTypeCode] 
	,[ClaimPaymentID] 
	,[OverpaymentReceiptDate] 
	,[OverpaymentReceiptAmount] 
	,[BatchCycleDate] 
	,[RefundCheckID] 
	,[ExtractDate]
FROM dsDataIOOverpaymentReceipt 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 17
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOPolicyDivision Copy to DataIOPolicyDivision

***************************************************************/
SET 	@varLogMsg = 'dsDataIOPolicyDivision Copy'


INSERT INTO DataIOPolicyDivision
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[PolicyDivisionKey] 
	,[PolicyID] 
	,[DivisionID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[DivisionEffectiveDate] 
	,[DivisionTerminationDate] 
	,[DivisionTerminationReportedDate] 
	,[DivisionTerminationReasonCode] 
	,[CompanyBlockCode] 
	,[ServiceOfficeCode] 
	,[SICCode] 
	,[StatisticalLocationJurisdictionCode] 
	,[UnumCompanyCode] 
	,[FirstDivisionName] 
	,[SecondDivisionName] 
	,[DivisionName] 
	,[DivisionBillingCityName] 
	,[DivisionBillingJurisdictionCode] 
	,[DivisionBillingCountryName] 
	,[DivisionBillingPostalCode] 
	,[DivisionTypeCode] 
	,[DivisionBillingAdministrationCode] 
	,[InternetBillingIdentifier] 
	,[CollectionsCode] 
	,[SentToCollectionsDate] 
	,[BillsPerYear] 
	,[PayrollBasisCode] 
	,[DividendOptionCode] 
	,[UnumBuyoutCode] 
	,[IndividualDisabilityLTDPackageCode] 
	,[IndividualDisabilityLTDSalesCode] 
	,[ServiceUnitCode] 
	,[CustomerServiceRequestorCode] 
	,[ClaimOfficeCode] 
	,[FirstInsuranceSubtypeCode] 
	,[SecondInsuranceSubtypeCode] 
	,[CountrySegmentCode] 
	,[BlueCollarPercent] 
	,[GracePeriodQuantity] 
	,[DivisionRowSourceName]
	,[AuditKey])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[PolicyDivisionKey] 
	,[PolicyID] 
	,[DivisionID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[DivisionEffectiveDate] 
	,[DivisionTerminationDate] 
	,[DivisionTerminationReportedDate] 
	,[DivisionTerminationReasonCode] 
	,[CompanyBlockCode] 
	,[ServiceOfficeCode] 
	,[SICCode] 
	,[StatisticalLocationJurisdictionCode] 
	,[UnumCompanyCode] 
	,[FirstDivisionName] 
	,[SecondDivisionName] 
	,[DivisionName] 
	,[DivisionBillingCityName] 
	,[DivisionBillingJurisdictionCode] 
	,[DivisionBillingCountryName] 
	,[DivisionBillingPostalCode] 
	,[DivisionTypeCode] 
	,[DivisionBillingAdministrationCode] 
	,[InternetBillingIdentifier] 
	,[CollectionsCode] 
	,[SentToCollectionsDate] 
	,[BillsPerYear] 
	,[PayrollBasisCode] 
	,[DividendOptionCode] 
	,[UnumBuyoutCode] 
	,[IndividualDisabilityLTDPackageCode] 
	,[IndividualDisabilityLTDSalesCode] 
	,[ServiceUnitCode] 
	,[CustomerServiceRequestorCode] 
	,[ClaimOfficeCode] 
	,[FirstInsuranceSubtypeCode] 
	,[SecondInsuranceSubtypeCode] 
	,[CountrySegmentCode] 
	,[BlueCollarPercent] 
	,[GracePeriodQuantity] 
	,[DivisionRowSourceName] 
	,[AuditKey]
FROM dsDataIOPolicyDivision 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 18
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOSTDClaimCoverage Copy to DataIOSTDClaimCoverage

***************************************************************/
SET 	@varLogMsg = 'dsDataIOSTDClaimCoverage Copy'


INSERT INTO DataIOSTDClaimCoverage
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[RowCreateDate] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[InvalidReasonCode] 
	,[ClaimantCustomerID] 
	,[PlanEarningsAmount] 
	,[EarningsFrequencyModeCode] 
	,[EmployeeAlterTaxContributionPercent] 
	,[EmployeeAlterTaxOverrideCode] 
	,[PlanEliminationQuantity] 
	,[PlanEliminationModeCode] 
	,[PlanEliminationPeriodEndDate] 
	,[DurationBasisCode] 
	,[PlanMaximumDurationQuantity] 
	,[PlanMaximumDurationModeCode] 
	,[PlanMaximumDurationDate] 
	,[PlanBasicBenefitAmount] 
	,[PlanMinimumBenefitAmount] 
	,[UserEliminationDayQuantity] 
	,[UserEliminationPeriodEndDate] 
	,[UserMaximumDurationQuantity] 
	,[UserMaximumDurationModeCode] 
	,[UserMaximumDurationDayQuantity] 
	,[UserMaximumDurationDate] 
	,[CGFSBenefitPercent] 
	,[WorkWeekQuantity] 
	,[MonthlyBasisCode] 
	,[ClaimPayFrequencyCode]
	,[ExtractDate])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[ClaimID] 
	,[BeginRowDate] 
	,[EndRowDate] 
	,[RowCreateDate] 
	,[UserCreateID] 
	,[UserUpdateID] 
	,[InvalidReasonCode] 
	,[ClaimantCustomerID] 
	,[PlanEarningsAmount] 
	,[EarningsFrequencyModeCode] 
	,[EmployeeAlterTaxContributionPercent] 
	,[EmployeeAlterTaxOverrideCode] 
	,[PlanEliminationQuantity] 
	,[PlanEliminationModeCode] 
	,[PlanEliminationPeriodEndDate] 
	,[DurationBasisCode] 
	,[PlanMaximumDurationQuantity] 
	,[PlanMaximumDurationModeCode] 
	,[PlanMaximumDurationDate] 
	,[PlanBasicBenefitAmount] 
	,[PlanMinimumBenefitAmount] 
	,[UserEliminationDayQuantity] 
	,[UserEliminationPeriodEndDate] 
	,[UserMaximumDurationQuantity] 
	,[UserMaximumDurationModeCode] 
	,[UserMaximumDurationDayQuantity] 
	,[UserMaximumDurationDate] 
	,[CGFSBenefitPercent] 
	,[WorkWeekQuantity] 
	,[MonthlyBasisCode] 
	,[ClaimPayFrequencyCode] 
	,[ExtractDate]
FROM dsDataIOSTDClaimCoverage 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 19
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  


RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error copying dsDataIOMember to DataIOMember'
			WHEN 2 THEN 'Error copying dsDataIOClaim to DataIOClaim'
			WHEN 3 THEN 'Error copying dsDataIOClaimantInfo to DataIOClaimantInfo'
			WHEN 4 THEN 'Error copying dsDataIOClaimPayment to DataIOClaimPayment'
			WHEN 5 THEN 'Error copying dsDataIOClaimPaymentDetail to DataIOClaimPaymentDetail'
			WHEN 6 THEN 'Error copying dsDataIOClaimPaymentStatus to DataIOClaimPaymentStatus'
			WHEN 7 THEN 'Error copying dsDataIOClaimStatus to DataIOClaimStatus'
			WHEN 8 THEN 'Error copying dsDataIOComponentPayee to DataIOComponentPayee'
			WHEN 9 THEN 'Error copying dsDataIOComponentPayeeHst to DataIOComponentPayeeHst'
			WHEN 10 THEN 'Error copying dsDataIOCustomer to DataIOCustomer'
			WHEN 11 THEN 'Error copying dsDataIOIndividualAgreement to DataIOIndividualAgreement'
			WHEN 12 THEN 'Error copying dsDataIOIndividualPlan to DataIOIndividualPlan'
			WHEN 13 THEN 'Error copying dsDataIOInsuredClaimInfo to DataIOInsuredClaimInfo'
			WHEN 14 THEN 'Error copying dsDataIOLTDClaimCoverage to DataIOLTDClaimCoverage'
			WHEN 15 THEN 'Error copying dsDataIOOrgName to DataIOOrgName'
			WHEN 16 THEN 'Error copying dsDataIOOverpayment to DataIOOverpayment'
			WHEN 17 THEN 'Error copying dsDataIOOverpaymentReceipt to DataIOOverpaymentReceipt'
			WHEN 18 THEN 'Error copying dsDataIOPolicyDivision to DataIOPolicyDivision'
			WHEN 19 THEN 'Error copying dsDataIOSTDClaimCoverage to DataIOSTDClaimCoverage'
		
		END
		
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO


EXEC	dba.StageToDBO

GO