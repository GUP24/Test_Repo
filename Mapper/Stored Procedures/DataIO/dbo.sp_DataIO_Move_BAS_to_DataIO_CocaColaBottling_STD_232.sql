Create Procedure stage.sp_DataIO_Move_BAS_to_DataIO_CocaColaBottling_STD_232 (
		@intClientID int,
		@intJobID int,
		@intSystemID int,
		@intDirectionFlag int)

As

/******************************************************************
Purpose : This Proc will populate the DataIO table(s) 

Table(s): DataIOClaim
-- DataIOClaimantInfo
DataIOClaimPayment
DataIOClaimPaymentDetail
DataIOClaimPaymentStatus
-- DataIOClaimStatus
DataIOMember
DataIOlTDClaimCoverage



Inputs : mapClientID
mapJobID
mapSystemID
mapJobRunLogID
mapDirectionFlag

Returns : None

Authors : Larry Huse 7/30/18 - TASK0263473

History: 

Notes:

*******************************************************************/
Begin
	Declare @intError int
	Declare @varMessage varchar(2000)
	Declare @varSPName varchar(100)
	Declare @varLogMsg varchar(255)

	Declare @intJobRunLogID int
	Declare @vcRegValue varchar(255)
	Declare @intPayFrequency int
	Declare @dtPayStart datetime
	Declare @dtPayEnd datetime
	Declare @runDate datetime

	Begin Try

		/******************************************************************
		Get JobRunLogID
		*******************************************************************/

		Set @varSPName = object_name(@@procid)

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'CurrentJobRunLogID',
								@vcRegValue OUTPUT

		Set @intJobRunLogID = @vcRegValue
		Set @vcRegValue = NULL

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Create Temp Table with ClaimIDs And ClaimantCustomerIDs
		*************************************************************************/

		Set @varLogMsg = 'Create Temp Table with ClaimIDs And ClaimantCustomerIDs'

		Select Distinct
			IA.ClaimantCustomerID,
			IA.ClaimID
		Into #t
		From basIndividualAgreement_232 IA
		Inner Join basClaimStatus_232 CS
			On IA.ClaimID = CS.ClaimID
			And IA.mapJobID = CS.mapJobID
		Inner Join carOCIBASClaimStatusMapping M
			On M.BASEventCode = CS.ClaimStatusEventCode
			And M.BASTypeCode = CS.ClaimStatusTypeCode
			And M.BASReasonCode = CS.ClaimStatusReasonCode
		Inner Join mapJobBASPolicy P
			On IA.PolicyID = P.basPolicyID
			And IA.mapJobID = P.mapJobID
		Where IA.mapJobID = @intJobID
		--And M.OCIStatusReason <> 'Marked Up In Error'

		Create NonClustered Index IDX_t On #t (ClaimantCustomerID, ClaimID)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Move BAS data Into the DataIOClaim table
		*************************************************************************/
		Set @varLogMsg = 'Move BAS data Into the DataIOClaim_232 table'

		Insert Into DataIOClaim_232 (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			ClientGroupID,
			ClientKey,
			SubscriberID,
			MemberID,
			ClaimID,
			BeginRowDate,
			EndRowDate,
			RowCreateDate,
			UserCreateID,
			UserUpdateID,
			ClaimantCustomerID,
			UserID,
			AdminAreaCode,
			UserGroupID,
			ClaimReceiveDate,
			EmployeeFormReceiveCode,
			EmployerFormReceiveCode,
			MedicalInformationReceiveCode,
			ClaimSourceSystemCode,
			SourceSystemClaimID,
			UPCEmployeePolicyCode,
			ClaimLitigation,
			ClaimEditCode,
			LastPaymentEndDate,
			ClaimFileLocationCode,
			ClaimConversionDate,
			LeadDayQuantity,
			RecurrentClaimFICAComponentCode,
			ClaimPhaseCode,
			CashFlowPlusIndicatorCode,
			BuyoutIndicatorCode,
			TakeoverClaimIndicatorCode,
			ClaimInformationCompleteDate,
			ClaimTypeCode,
			ClaimPaymentFrequencyCode,
			LifeClaimedAmount,
			ADDClaimantAmount,
			GroupUniversalLifeIndicatorCode,
			ReinsuranceIndicatorCode,
			ExtractDate,
			NavilinkIndicatorCode,
			InsuringEntityCode,
			CCPPlatformIndicatorCode)
		Select Distinct
			@intJobID, -- mapJobID
			@intJobRunLogID, -- mapJobRunLogID
			@intDirectionFlag, -- mapDirectionFlag
			@intSystemID, -- mapSystemID
			@intClientID, -- mapClientID
			NULL, -- mapRecordType
			NULL, -- mapActionCode
			NULL, -- mapErrorCode
			NULL, -- ClientGroupID
			NULL, -- ClientKey
			Tmp.ClaimantCustomerID, -- SubscriberID
			Tmp.ClaimantCustomerID, -- MemberID
			C.ClaimID, -- ClaimID
			C.BeginRowDate, -- BeginRowDate
			C.EndRowDate, -- EndRowDate
			C.RowCreateDate, -- RowCreateDate
			C.UserCreateID, -- UserCreateID
			C.UserUpdateID, -- UserUpdateID
			C.ClaimantCustomerID, -- ClaimantCustomerID
			C.UserID, -- UserID
			C.AdminAreaCode, -- AdminAreaCode
			C.UserGroupID, -- UserGroupID
			C.ClaimReceiveDate, -- ClaimReceiveDate
			C.EmployeeFormReceiveCode, -- EmployeeFormReceiveCode
			C.EmployerFormReceiveCode, -- EmployerFormReceiveCode
			C.MedicalInformationReceiveCode, -- MedicalInformationReceiveCode
			C.ClaimSourceSystemCode, -- ClaimSourceSystemCode
			C.SourceSystemClaimID, -- SourceSystemClaimID
			C.UPCEmployeePolicyCode, -- UPCEmployeePolicyCode
			C.ClaimLitigation, -- ClaimLitigation
			C.ClaimEditCode, -- ClaimEditCode
			C.LastPaymentEndDate, -- LastPaymentEndDate
			C.ClaimFileLocationCode, -- ClaimFileLocationCode
			C.ClaimConversionDate, -- ClaimConversionDate
			C.LeadDayQuantity, -- LeadDayQuantity
			C.RecurrentClaimFICAComponentCode, -- RecurrentClaimFICAComponentCode
			C.ClaimPhaseCode, -- ClaimPhaseCode
			C.CashFlowPlusIndicatorCode, -- CashFlowPlusIndicatorCode
			C.BuyoutIndicatorCode, -- BuyoutIndicatorCode
			C.TakeoverClaimIndicatorCode, -- TakeoverClaimIndicatorCode
			C.ClaimInformationCompleteDate, -- ClaimInformationCompleteDate
			C.ClaimTypeCode, -- ClaimTypeCode
			C.ClaimPaymentFrequencyCode, -- ClaimPaymentFrequencyCode
			C.LifeClaimedAmount, -- LifeClaimedAmount
			C.ADDClaimantAmount, -- ADDClaimantAmount
			C.GroupUniversalLifeIndicatorCode, -- GroupUniversalLifeIndicatorCode
			C.ReinsuranceIndicatorCode, -- ReinsuranceIndicatorCode
			C.ExtractDate, -- ExtractDate
			C.NavilinkIndicatorCode, -- NavilinkIndicatorCode
			C.InsuringEntityCode, -- InsuringEntityCode
			C.CCPPlatformIndicatorCode -- CCPPlatformIndicatorCode
		From basClaim_232 C
		Inner Join #t Tmp
			On Tmp.ClaimID = C.ClaimID
		Where C.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Move BAS data Into the DataIOClaimPayment table
		*************************************************************************/
		Set @varLogMsg = 'Move BAS data Into the DataIOClaimPayment_232 table'

		Insert Into DataIOClaimPayment_232 (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			ClientGroupID,
			ClientKey,
			SubscriberID,
			MemberID,
			ClaimID,
			ClaimPaymentID,
			BeginRowDate,
			EndRowDate,
			ClaimPaymentRecordCreateTimestamp,
			ServiceTypeCode,
			PaymentTypeCode,
			PaymentScheduleUserID,
			ApproverUserID,
			CompanyFundCode,
			CompanyFundBankID,
			CompanyFundBankSequenceID,
			ClaimPaymentTransmissionMethodCode,
			DirectDepositCode,
			ClaimPaymentAmount,
			PayeeCustomerID,
			PayeeInternalSequenceID,
			RoutingMethodCode,
			ReissueCode,
			PaymentPeriodBeginDate,
			PaymentPeriodEndDate,
			ClaimPaymentDisplayID,
			PolicyFICAMatchIndicatorCode,
			AlternateFundingTypeCode,
			CheckDate,
			ExtractDate)
		Select
			@intJobID, -- mapJobID
			@intJobRunLogID, -- mapJobRunLogID
			@intDirectionFlag, -- mapDirectionFlag
			@intSystemID, -- mapSystemID
			@intClientID, -- mapClientID
			Null, -- mapRecordType
			Null, -- mapActionCode
			Null, -- mapErrorCode
			Null, -- ClientGroupID
			Null, -- ClientKey
			Tmp.ClaimantCustomerID, -- SubscriberID
			Tmp.ClaimantCustomerID, -- MemberID
			C.ClaimID, -- ClaimID
			C.ClaimPaymentID, -- ClaimPaymentID
			C.BeginRowDate, -- BeginRowDate
			C.EndRowDate, -- EndRowDate
			C.ClaimPaymentRecordCreateTimestamp, -- ClaimPaymentRecordCreateTimestamp
			C.ServiceTypeCode, -- ServiceTypeCode
			C.PaymentTypeCode, -- PaymentTypeCode
			C.PaymentScheduleUserID, -- PaymentScheduleUserID
			C.ApproverUserID, -- ApproverUserID
			C.CompanyFundCode, -- CompanyFundCode
			C.CompanyFundBankID, -- CompanyFundBankID
			C.CompanyFundBankSequenceID, -- CompanyFundBankSequenceID
			C.ClaimPaymentTransmissionMethodCode, -- ClaimPaymentTransmissionMethodCode
			C.DirectDepositCode, -- DirectDepositCode
			C.ClaimPaymentAmount, -- ClaimPaymentAmount
			C.PayeeCustomerID, -- PayeeCustomerID
			C.PayeeInternalSequenceID, -- PayeeInternalSequenceID
			C.RoutingMethodCode, -- RoutingMethodCode
			C.ReissueCode, -- ReissueCode
			C.PaymentPeriodBeginDate, -- PaymentPeriodBeginDate
			C.PaymentPeriodEndDate, -- PaymentPeriodEndDate
			C.ClaimPaymentDisplayID, -- ClaimPaymentDisplayID
			C.PolicyFICAMatchIndicatorCode, -- PolicyFICAMatchIndicatorCode
			C.AlternateFundingTypeCode, -- AlternateFundingTypeCode
			C.CheckDate, -- CheckDate
			C.ExtractDate -- ExtractDate
		From basClaimPayment_232 C
		Inner Join #t Tmp
			On Tmp.ClaimID = C.ClaimID
		Where C.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move BAS data Into the DataIOClaimPaymentDetail table
		*************************************************************************/
		Set @varLogMsg = 'Move BAS data Into the DataIOClaimPaymentDetail_232 table'

		Insert Into DataIOClaimPaymentDetail_232 (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			ClientGroupID,
			ClientKey,
			SubscriberID,
			MemberID, ClaimID,
			ClaimPaymentID,
			BeginRowDate,
			EndRowDate,
			ComponentCode,
			BeginDate,
			SecondaryJurisdictionCode,
			SecondaryJurisdictionTypeCode,
			EndDate,
			ComponentAmount,
			AdviSetoPayServiceBenefitPercent,
			EOBTextID,
			ExtractDate)
		Select Distinct
			@intJobID, -- mapJobID
			@intJobRunLogID, -- mapJobRunLogID
			@intDirectionFlag, -- mapDirectionFlag
			@intSystemID, -- mapSystemID
			@intClientID, -- mapClientID
			NULL, -- mapRecordType
			NULL, -- mapActionCode
			NULL, -- mapErrorCode
			NULL, -- ClientGroupID
			NULL, -- ClientKey
			Tmp.ClaimantCustomerID, -- SubscriberID
			Tmp.ClaimantCustomerID, -- MemberID
			C.ClaimID, -- ClaimID
			C.ClaimPaymentID, -- ClaimPaymentID
			C.BeginRowDate, -- BeginRowDate
			C.EndRowDate, -- EndRowDate
			C.ComponentCode, -- ComponentCode
			C.BeginDate, -- BeginDate
			C.SecondaryJurisdictionCode, -- SecondaryJurisdictionCode
			C.SecondaryJurisdictionTypeCode, -- SecondaryJurisdictionTypeCode
			C.EndDate, -- EndDate
			C.ComponentAmount, -- ComponentAmount
			C.AdviSetoPayServiceBenefitPercent, -- AdviSetoPayServiceBenefitPercent
			C.EOBTextID, -- EOBTextID
			C.ExtractDate -- ExtractDate
		From basClaimPaymentDetail_232 C
		Inner Join #t Tmp
			On C.ClaimID = Tmp.ClaimID
		Where C.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move BAS data Into the DataIOMember table
		*************************************************************************/
		Set @varLogMsg = 'Move BAS data Into the DataIOMember_232 table'

		Insert Into DataIOMember_232 (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			ClientGroupID,
			ClientKey,
			SubscriberID,
			MemberID,
			MemberGUID,
			TestFlag,
			RelationCode,
			SSN,
			DependentOrder,
			BeneficiaryCode,
			VerificationFlag,
			VerificationEffectiveDate,
			EmploymentStatusCode,
			EmploymentStatusEffectiveDate,
			MemberStatusCode,
			MemberStatusEffectiveDate,
			ClassCode,
			ClassEffectiveDate,
			LocationCode,
			LocationEffectiveDate,
			DepartmentCode,
			DepartmentEffectiveDate,
			JobTitleCode,
			JobTitleEffectiveDate,
			OccupationCode,
			HoursWorkedPerWeek,
			PayCycleCode,
			PayStatusCode,
			PayCheckFreq,
			BirthDate,
			BirthState,
			HireDate,
			RehireDate,
			AdjustedHireDate,
			TerminationDate,
			RetirementDate,
			LOABeginDate,
			LOAEndDate,
			LOAStatusCode,
			LOAPayStatusCode,
			LTDBeginDate,
			LTDEndDate,
			DeathDate,
			DisabledFlag,
			LoginUserName,
			LoginPassword,
			GenderCode,
			MaritalStatusCode,
			NamePrefix,
			NameFirst,
			NameMiddle,
			NameLast,
			NameSuffix,
			Address1,
			Address2,
			City,
			State,
			Zip,
			County,
			Country,
			AddressEffectiveDate,
			OverrideEligibilityFlag,
			OverrideZip,
			OverrideState,
			HomePhone,
			CellPhone,
			WorkPhone,
			WorkPhoneExt,
			Fax,
			Email)
		Select Distinct
			@intJobID, -- mapJobID
			@intJobRunLogID, -- mapJobRunLogID
			@intDirectionFlag, -- mapDirectionFlag
			@intSystemID, -- mapSystemID
			@intClientID, -- mapClientID
			'ME', -- mapRecordType
			NULL, -- mapActionCode
			NULL, -- mapErrorCode
			NULL, -- ClientGroupID
			NULL, -- ClientKey
			Tmp.ClaimantCustomerID, -- SubscriberID
			Tmp.ClaimantCustomerID, -- MemberID
			NULL, -- MemberGUID
			0, -- TestFlag
			'E', -- RelationCode
			TaxPayer.TaxPayerID, -- SSN
			NULL, -- DependentOrder
			NULL, -- BeneficiaryCode
			NULL, -- VerificationFlag
			NULL, -- VerificationEffectiveDate
			NULL, -- EmploymentStatusCode
			NULL, -- EmploymentStatusEffectiveDate
			NULL, -- MemberStatusCode
			NULL, -- MemberStatusEffectiveDate
			NULL, -- ClassCode
			NULL, -- ClassEffectiveDate
			NULL, -- LocationCode
			NULL, -- LocationEffectiveDate
			NULL, -- DepartmentCode
			NULL, -- DepartmentEffectiveDate
			NULL, -- JobTitleCode
			NULL, -- JobTitleEffectiveDate
			NULL, -- OccupationCode
			NULL, -- HoursWorkedPerWeek
			NULL, -- PayCycleCode
			NULL, -- PayStatusCode
			NULL, -- PayCheckFreq
			Individual.BirthDate, -- BirthDate
			NULL, -- BirthState
			NULL, -- HireDate
			NULL, -- RehireDate
			NULL, -- AdjustedHireDate
			NULL, -- TerminationDate
			NULL, -- RetirementDate
			NULL, -- LOABeginDate
			NULL, -- LOAEndDate
			NULL, -- LOAStatusCode
			NULL, -- LOAPayStatusCode
			NULL, -- LTDBeginDate
			NULL, -- LTDEndDate
			Individual.DeathDate, -- DeathDate
			NULL, -- DisabledFlag
			NULL, -- LoginUserName
			NULL, -- LoginPassword
			Individual.GenderCode, -- GenderCode
			NULL, -- MaritalStatusCode
			IName.PrefixCode, -- NamePrefix
			IName.FirstName, -- NameFirst
			IName.MiddleName, -- NameMiddle
			IName.LastName, -- NameLast
			IName.SuffixText, -- NameSuffix
			IAddress.FirstLineAddress -- [Address1]
			,IAddress.SecondLineAddress -- [Address2]
			,IAddress.CityName -- [City]
			,IAddress.SecondaryJurisdictionCode -- [State]
			,IAddress.PostalCode -- [Zip]
			,IAddress.CountyCode, -- [County]
			NULL, -- Country
			NULL, -- AddressEffectiveDate
			NULL, -- OverrideEligibilityFlag
			NULL, -- OverrideZip
			NULL, -- OverrideState
			NULL, -- HomePhone
			NULL, -- CellPhone
			NULL, -- WorkPhone
			NULL, -- WorkPhoneExt
			NULL, -- Fax
			NULL -- Email
		From #t Tmp
		Inner Join basIndividual_232 Individual
			On Tmp.ClaimantCustomerID = Individual.CustomerID
		Inner Join basTaxPayerID_232 TaxPayer
			On Tmp.ClaimantCustomerID = TaxPayer.CustomerID
		Inner Join basIndividualName_232 IName
			On Tmp.ClaimantCustomerID = IName.CustomerID
		Left Join basIndividualAddress_232 IAddress
			ON Tmp.ClaimantCustomerID = IAddress.CustomerID
		Where	IAddress.LocationStatusCode = 'PMN'
			And Individual.mapJobID = @intJobID
			And IAddress.mapJobID = @intJobID
			And IName.mapJobID = @intJobID
			And TaxPayer.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move BAS data Into the DataIOIndividualAgreement table
		*************************************************************************/
		Set @varLogMsg = 'Move BAS data Into the DataIOIndividualAgreement table'

		Insert Into DataIOIndividualAgreement_232 (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			ClientGroupID,
			ClientKey,
			SubscriberID,
			MemberID,
			ClaimID,
			BeginRowDate,
			EndRowDate,
			RowCreateDate,
			AdministrationAreaCode,
			UserCreateID,
			UserUpdateID,
			InvalidReasonCode,
			ClaimantCustomerID,
			IndividualCoverageSelectionDate,
			PolicyAutomatedSystemCode,
			CoverageAutomatedSystemCode,
			IndividualCoverageEffectiveDate,
			PolicyID,
			DivisionID,
			TemporaryInsuranceIndicatorCode,
			AntiSelectionIndicatorCode,
			IndividualCoverageTerminationDate,
			ReportLocationCustomerID,
			ReportLocationInternalSequenceID,
			ReportGroupID,
			PayGroupID,
			CCPBillControlIdentifier,
			CCPSectionNumberIdentifier,
			CCPIndividualAgreementIdentifier,
			CCPPortabilityIndicator,
			D_RNS,
			ExtractDate)
		Select Distinct
			@intJobID, -- mapJobID
			@intJobRunLogID, -- mapJobRunLogID
			@intDirectionFlag, -- mapDirectionFlag
			@intSystemID, -- mapSystemID
			@intClientID, -- mapClientID
			NULL, -- mapRecordType
			NULL, -- mapActionCode
			NULL, -- mapErrorCode
			NULL, -- ClientGroupID
			NULL, -- ClientKey
			I.ClaimantCustomerID, -- SubscriberID
			I.ClaimantCustomerID, -- MemberID
			I.ClaimID, -- ClaimID
			I.BeginRowDate, -- BeginRowDate
			I.EndRowDate, -- EndRowDate
			I.RowCreateDate, -- RowCreateDate
			I.AdministrationAreaCode, -- AdministrationAreaCode
			I.UserCreateID, -- UserCreateID
			I.UserUpdateID, -- UserUpdateID
			I.InvalidReasonCode, -- InvalidReasonCode
			I.ClaimantCustomerID, -- ClaimantCustomerID
			I.IndividualCoverageSelectionDate, -- IndividualCoverageSelectionDate
			I.PolicyAutomatedSystemCode, -- PolicyAutomatedSystemCode
			I.CoverageAutomatedSystemCode, -- CoverageAutomatedSystemCode
			I.IndividualCoverageEffectiveDate, -- IndividualCoverageEffectiveDate
			I.PolicyID, -- PolicyID
			I.DivisionID, -- DivisionID
			I.TemporaryInsuranceIndicatorCode, -- TemporaryInsuranceIndicatorCode
			I.AntiSelectionIndicatorCode, -- AntiSelectionIndicatorCode
			I.IndividualCoverageTerminationDate, -- IndividualCoverageTerminationDate
			I.ReportLocationCustomerID, -- ReportLocationCustomerID
			I.ReportLocationInternalSequenceID, -- ReportLocationInternalSequenceID
			I.ReportGroupID, -- ReportGroupID
			I.PayGroupID, -- PayGroupID
			I.CCPBillControlIdentifier, -- CCPBillControlIdentifier
			I.CCPSectionNumberIdentifier, -- CCPSectionNumberIdentifier
			I.CCPIndividualAgreementIdentifier, -- CCPIndividualAgreementIdentifier
			I.CCPPortabilityIndicator, -- CCPPortabilityIndicator
			I.D_RNS, -- D_RNS
			I.ExtractDate -- ExtractDate
		From basIndividualAgreement_232 I
		Inner Join #t Tmp
			On	I.ClaimID = Tmp.ClaimID
			And I.ClaimantCustomerID = Tmp.ClaimantCustomerID
		Where I.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move BAS data Into the DataIOClaimPaymentStatus table
		*************************************************************************/
		Set @varLogMsg = 'Move BAS data Into the DataIOClaimPaymentStatus_232 table'

		Insert Into DataIOClaimPaymentStatus_232 (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			ClientGroupID,
			ClientKey,
			SubscriberID,
			MemberID,
			ClaimID,
			ClaimPaymentID,
			PaymentStatusRecordCreateTimestamp,
			BeginRowDate,
			EndRowDate,
			UserCreateID,
			ClaimPaymentStatusCode,
			SourceModuleID,
			BatchCycleDate,
			ExtractDate)
		Select Distinct
			@intJobID, -- mapJobID
			@intJobRunLogID, -- mapJobRunLogID
			@intDirectionFlag, -- mapDirectionFlag
			@intSystemID, -- mapSystemID
			@intClientID, -- mapClientID
			Null, -- mapRecordType
			Null, -- mapActionCode
			Null, -- mapErrorCode
			Null, -- ClientGroupID
			Null, -- ClientKey
			Tmp.ClaimantCustomerID, -- SubscriberID
			Tmp.ClaimantCustomerID, -- MemberID
			C.ClaimID, -- ClaimID
			C.ClaimPaymentID, -- ClaimPaymentID
			C.PaymentStatusRecordCreateTimestamp, -- PaymentStatusRecordCreateTimestamp
			C.BeginRowDate, -- BeginRowDate
			C.EndRowDate, -- EndRowDate
			C.UserCreateID, -- UserCreateID
			C.ClaimPaymentStatusCode, -- ClaimPaymentStatusCode
			C.SourceModuleID, -- SourceModuleID
			C.BatchCycleDate, -- BatchCycleDate
			C.ExtractDate -- ExtractDate
		From basClaimPaymentStatus_232 C
		Inner Join #t Tmp
			On C.ClaimID = Tmp.ClaimID
		Where C.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move BAS data into the DataIOClaimantInfo table
		*************************************************************************/

		Set @varLogMsg = 'Move BAS data into the DataIOClaimantInfo_232 table'

		Insert Into DataIOClaimantInfo_232 (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			ClientGroupID,
			ClientKey,
			SubscriberID,
			MemberID,
			ClaimID,
			BeginRowDate,
			EndRowDate,
			UserCreateID,
			ClaimantCustomerID,
			ClaimantInsuredRelationshipTypeCode,
			DisabilityEventCode,
			OccupationRelatedCode,
			PrimaryDiagnosisCode,
			SecondaryDiagnosisCode,
			DisabilityBeginDate,
			ClaimResolutionExpectedDate,
			FirstTreatmentDate,
			FirstHospitalizationBeginDate,
			ActualMaternityDeliveryDate,
			DisabilityCertifyEndDate,
			BASOccupationCode,
			JobTitleText,
			WorkLevelCode,
			ParttimeRTWDate,
			LastWorkDate,
			FulltimeRTWDate,
			LossDate,
			EventCauseCode,
			CatastrophicEventCode,
			StudentIndicatorCode,
			HandicappedIndicatorCode,
			ExtractDate)
		Select Distinct
			@intJobID, --[mapJobID]
			@intJobRunLogID, --[mapJobRunLogID]
			@intDirectionFlag, --[mapDirectionFlag]
			@intSystemID, --[mapSystemID]
			@intClientID, --[mapClientID]
			NULL, --[mapRecordType]
			NULL, --[mapActionCode]
			NULL, --[mapErrorCode]
			NULL, --[ClientGroupID]
			NULL, --[ClientKey]
			C.ClaimantCustomerID, --[SubscriberID]
			C.ClaimantCustomerID, --[MemberID]
			C.ClaimID, --[ClaimID]
			C.BeginRowDate, --[BeginRowDate]
			C.EndRowDate, --[EndRowDate]
			C.UserCreateID, --[UserCreateID]
			C.ClaimantCustomerID, --[ClaimantCustomerID]
			C.ClaimantInsuredRelationshipTypeCode, --[ClaimantInsuredRelationshipTypeCode]
			C.DisabilityEventCode, --[DisabilityEventCode]
			C.OccupationRelatedCode, --[OccupationRelatedCode]
			C.PrimaryDiagnosisCode, --[PrimaryDiagnosisCode]
			C.SecondaryDiagnosisCode, --[SecondaryDiagnosisCode]
			C.DisabilityBeginDate, --[DisabilityBeginDate]
			C.ClaimResolutionExpectedDate, --[ClaimResolutionExpectedDate]
			C.FirstTreatmentDate, --[FirstTreatmentDate]
			C.FirstHospitalizationBeginDate, --[FirstHospitalizationBeginDate]
			C.ActualMaternityDeliveryDate, --[ActualMaternityDeliveryDate]
			C.DisabilityCertifyEndDate, --[DisabilityCertifyEndDate]
			C.BASOccupationCode, --[BASOccupationCode]
			C.JobTitleText, --[JobTitleText]
			C.WorkLevelCode, --[WorkLevelCode]
			C.ParttimeRTWDate, --[ParttimeRTWDate]
			C.LastWorkDate, --[LastWorkDate]
			C.FulltimeRTWDate, --[FulltimeRTWDate]
			C.LossDate, --[LossDate]
			C.EventCauseCode, --[EventCauseCode]
			C.CatastrophicEventCode, --[CatastrophicEventCode]
			C.StudentIndicatorCode, --[StudentIndicatorCode]
			C.HandicappedIndicatorCode, --[HandicappedIndicatorCode]
			C.ExtractDate --[ExtractDate]
		From basClaimantInfo_232 C
		Where C.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move BAS data into the DataIOClaimStatus table
		*************************************************************************/

		Set @varLogMsg = 'Move BAS data into the DataIOClaimStatus_232 table'

		Insert Into DataIOClaimStatus_232 (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			ClientGroupID,
			ClientKey,
			SubscriberID,
			MemberID,
			ClaimID,
			BeginRowDate,
			EndRowDate,
			RowCreateDate,
			UserCreateID,
			UserUpdateID,
			UserGroupID,
			ClaimStatusEventCode,
			ClaimStatusTypeCode,
			ClaimStatusReasonCode,
			ClaimStatusEffectiveDate,
			ExtractDate)
		Select Distinct
			@intJobID, --[mapJobID]
			@intJobRunLogID, --[mapJobRunLogID]
			@intDirectionFlag, --[mapDirectionFlag]
			@intSystemID, --[mapSystemID]
			@intClientID, --[mapClientID]
			NULL, --[mapRecordType]
			NULL, --[mapActionCode]
			NULL, --[mapErrorCode]
			NULL, --[ClientGroupID]
			NULL, --[ClientKey]
			CL.ClaimantCustomerID, --[SubscriberID]
			CL.ClaimantCustomerID, --[MemberID]
			C.ClaimID, --[ClaimID]
			C.BeginRowDate, --[BeginRowDate]
			C.EndRowDate, --[EndRowDate]
			C.RowCreateDate, --[RowCreateDate]
			C.UserCreateID, --[UserCreateID]
			C.UserUpdateID, --[UserUpdateID]
			C.UserGroupID, --[UserGroupID]
			C.ClaimStatusEventCode, --[ClaimStatusEventCode]
			C.ClaimStatusTypeCode, --[ClaimStatusTypeCode]
			C.ClaimStatusReasonCode, --[ClaimStatusReasonCode]
			C.ClaimStatusEffectiveDate, --[ClaimStatusEffectiveDate]
			C.ExtractDate --[ExtractDate]
		From basClaimStatus_232 C
		Inner Join basClaim_232 CL
			On	CL.mapJobId = C.mapJobId
			And C.ClaimId = Cl.ClaimId
		Where C.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move BAS data into the DataIOSTDClaimCoverage table
		*************************************************************************/

		Set @varLogMsg = 'Move BAS data into the DataIOSTDClaimCoverage_232 table'

		Insert Into DataIOSTDClaimCoverage_232 (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			SubscriberID,
			MemberID,
			ClaimID,
			BeginRowDate,
			EndRowDate,
			RowCreateDate,
			UserCreateID,
			UserUpdateID,
			InvalidReasonCode,
			ClaimantCustomerID,
			PlanEarningsAmount,
			EarningsFrequencyModeCode,
			EmployeeAlterTaxContributionPercent,
			EmployeeAlterTaxOverrideCode,
			PlanEliminationQuantity,
			PlanEliminationModeCode,
			PlanEliminationPeriodEndDate,
			DurationBasisCode,
			PlanMaximumDurationQuantity,
			PlanMaximumDurationModeCode,
			PlanMaximumDurationDate,
			PlanBasicBenefitAmount,
			PlanMinimumBenefitAmount,
			UserEliminationDayQuantity,
			UserEliminationPeriodEndDate,
			UserMaximumDurationQuantity,
			UserMaximumDurationModeCode,
			UserMaximumDurationDayQuantity,
			UserMaximumDurationDate,
			CGFSBenefitPercent,
			WorkWeekQuantity,
			MonthlyBasisCode,
			ClaimPayFrequencyCode,
			ExtractDate)
		Select Distinct 
			@intJobID,
			@intJobRunLogID,
			@intDirectionFlag,
			@intSystemID,
			@intClientID,
			Tmp.ClaimantCustomerID,
			Tmp.ClaimantCustomerID,
			C.ClaimID,
			C.BeginRowDate,
			C.EndRowDate,
			C.RowCreateDate,
			C.UserCreateID,
			C.UserUpdateID,
			C.InvalidReasonCode,
			C.ClaimantCustomerID,
			C.PlanEarningsAmount,
			C.EarningsFrequencyModeCode,
			C.EmployeeAlterTaxContributionPercent,
			C.EmployeeAlterTaxOverrideCode,
			C.PlanEliminationQuantity,
			C.PlanEliminationModeCode,
			C.PlanEliminationPeriodEndDate,
			C.DurationBasisCode,
			C.PlanMaximumDurationQuantity,
			C.PlanMaximumDurationModeCode,
			C.PlanMaximumDurationDate,
			C.PlanBasicBenefitAmount,
			C.PlanMinimumBenefitAmount,
			C.UserEliminationDayQuantity,
			C.UserEliminationPeriodEndDate,
			C.UserMaximumDurationQuantity,
			C.UserMaximumDurationModeCode,
			C.UserMaximumDurationDayQuantity,
			C.UserMaximumDurationDate,
			C.CGFSBenefitPercent,
			C.WorkWeekQuantity,
			C.MonthlyBasisCode,
			C.ClaimPayFrequencyCode,
			C.ExtractDate
		From basSTDClaimCoverage_232 C
		Inner Join #t Tmp
			On	C.ClaimID = Tmp.ClaimID
			And	C.ClaimantCustomerID = Tmp.ClaimantCustomerID
		Where C.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		
/*************************************************************************
 Move BAS data into the DataIOLTDClaimCoverage table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOLTDClaimCoverage_232 table'

INSERT INTO	DataIOLTDClaimCoverage_232
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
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
SELECT DISTINCT	@intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,NULL									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,NULL									-- [ClientGroupID]
		,NULL									-- [ClientKey]
		,C.ClaimantCustomerID					-- [SubscriberID]
		,C.ClaimantCustomerID					-- [MemberID]	
		
		,C.ClaimID                          	-- [ClaimID]
		,C.BeginRowDate                     	-- [BeginRowDate]
		,C.EndRowDate                       	-- [EndRowDate]
		,C.RowCreateDate                    	-- [RowCreateDate]
		,C.UserCreateID                     	-- [UserCreateID]
		,C.UserUpdateID                     	-- [UserUpdateID]
		,C.InvalidReasonCode                	-- [InvalidReasonCode]
		,C.ClaimantCustomerID               	-- [ClaimantCustomerID]
		,C.PlanEarningsAmount               	-- [PlanEarningsAmount]
		,C.EarningsFrequencyModeCode        	-- [EarningsFrequencyModeCode]
		,C.RetirementPriorYearContributionAmount-- [RetirementPriorYearContributionAmount]
		,C.EmployeeAlterTaxContributionPercent	-- [EmployeeAlterTaxContributionPercent]
		,C.EmployeeAlterTaxOverrideCode     	-- [EmployeeAlterTaxOverrideCode]
		,C.PlanEliminationQuantity          	-- [PlanEliminationQuantity]
		,C.PlanEliminationModeCode          	-- [PlanEliminationModeCode]
		,C.PlanEliminationPeriodEndDate     	-- [PlanEliminationPeriodEndDate]
		,C.PlanDefinitionDisabilityTransitionDate-- [PlanDefinitionDisabilityTransitionDate]
		,C.PlanMaximumDurationQuantity      	-- [PlanMaximumDurationQuantity]
		,C.PlanMaximumDurationModeCode      	-- [PlanMaximumDurationModeCode]
		,C.PlanMaximumDurationDate          	-- [PlanMaximumDurationDate]
		,C.DurationBasisCode                	-- [DurationBasisCode]
		,C.MonthEndAdjustmentCode           	-- [MonthEndAdjustmentCode]
		,C.InterimPlanDurationDate          	-- [InterimPlanDurationDate]
		,C.PlanBasicBenefitAmount           	-- [PlanBasicBenefitAmount]
		,C.PlanMinimumBenefitAmount         	-- [PlanMinimumBenefitAmount]
		,C.PlanPensionBenefitAmount         	-- [PlanPensionBenefitAmount]
		,C.RiderTypeCode                    	-- [RiderTypeCode]
		,C.UserMaximumDurationModeCode      	-- [UserMaximumDurationModeCode]
		,C.UserEliminationDayQuantity       	-- [UserEliminationDayQuantity]
		,C.UserEliminationPeriodEndDate     	-- [UserEliminationPeriodEndDate]
		,C.UserDefinitionDisabilityTransitionDate-- [UserDefinitionDisabilityTransitionDate]
		,C.UserMaximumDurationQuantity      	-- [UserMaximumDurationQuantity]
		,C.UserMaximumDurationDayQuantity   	-- [UserMaximumDurationDayQuantity]
		,C.UserMaximumDurationDate          	-- [UserMaximumDurationDate]
		,C.CGFSBenefitPercent               	-- [CGFSBenefitPercent]
		,C.WorkWeekQuantity                 	-- [WorkWeekQuantity]
		,C.MonthlyBasisCode                 	-- [MonthlyBasisCode]
		,C.ClaimPayFrequencyCode            	-- [ClaimPayFrequencyCode]
		,C.PlanDurationRemainderQuantity    	-- [PlanDurationRemainderQuantity]
		,C.PlanDurationRemainderModeCode    	-- [PlanDurationRemainderModeCode]
		,C.ExtractDate                      	-- [ExtractDate]
FROM basLTDClaimCoverage_232 C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
		AND C.ClaimantCustomerID = Tmp.ClaimantCustomerID
WHERE C.mapJobId = @intJobID		
--	AND '9999-12-31' BETWEEN C.BeginRowDate AND C.EndRowDate

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	



		Drop Table #t

		/*************************************************************************
		Populate Member Records for Customer Care Specialist
		*************************************************************************/

		Set @varLogMsg = 'Populate Member Records for Customer Care Specialist'

		Insert Into DataIOMember_232 (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			SubscriberID,
			MemberID,
			MemberGUID,
			TestFlag,
			LoginUserName,
			NameFirst,
			NameMiddle,
			NameLast)
		Select Distinct
			@intJobID,				--  mapJobID
			@intJobRunLogID,		--  mapJobRunLogID
			@intDirectionFlag,		--  mapDirectionFlag
			@intSystemID,			--  mapSystemID
			@intClientID,			--  mapClientID
			'ME',					--  mapRecordType
			U.CustomerID,			--  SubscriberID
			U.CustomerID,			--  MemberID
			NULL,					--  MemberGUID
			0,						--  TestFlag
			U.UserID,				--  LoginUserName
			IName.FirstName,		--  NameFirst
			NULL,					--  NameMiddle
			IName.LastName			--  NameLast
		From basUser_232 U
		Inner Join basIndividualName_232 IName
			On	U.CustomerID = IName.CustomerID
			And	U.mapJobID = IName.mapJobID
		Where	U.mapJobID = @intJobID
			And U.UserID In (Select Distinct UserID From DataIOClaim_232 C Where C.mapJobID = @intJobID)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


	/******************************************************************                                                                
	  Build Temp table #t to hold EmployeeID
	  based on the latest TaxpayerID 
	*******************************************************************/    
	Set @varLogMsg = 'Build Temp table #t to hold EmployeeID'   

	SELECT EmployeeID into #tEmployee
	FROM (	SELECT *, ROW_NUMBER() OVER (PARTITION BY TaxpayerID ORDER BY LoadRecordCreateTimestamp DESC) as RN 
		FROM tcsIndividualInfo_232 
		WHERE mapjobid = @intJobID 
		 ) I 
	WHERE I.RN = 1

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


	/*************************************************************************                        
		 Move TCS data into the DataIOTCSDemo table                                                              
	*************************************************************************/                                              
                                       
	Set @varLogMsg = 'Move TCS data into the DataIOTCSDemo_232 table'                 

	INSERT INTO DataIOTCSDemo_232 (
		mapJobID, 
		mapJobRunLogID, 
		mapDirectionFlag, 
		mapSystemID, 
		mapClientID, 
		mapRecordType, 
		mapActionCode, 
		mapErrorCode, 
		RecordType,
		CustomerNumber, 
		EmployeeID, 
		EmployeeIDType, 
		EmployeeLastName, 
		EmployeeFirstName, 
		EmployeeMiddleName, 
		StreetAddress1, 
		StreetAddress2, 
		StreetAddress3, 
		City, 
		ResidenceStateProvince, 
		PostalCode, 
		CountryCode, 
		WorkStateProvince, 
		DateofBirth, 
		Gender, 
		MaritalStatus, 
		Occupation, 
		HireDate, 
		OriginalHireDate, 
		EmploymentTerminationDate, 
		EmploymentStatus, 
		WeeklyScheduledWorkHours, 
		DateofLastSalaryChange, 
		AccommodatesRestrictions, 
		SickPayHours, 
		EmployeeTaxpayerID
	) SELECT DISTINCT 
		@intJobID,
		@intJobRunLogID,
		@intDirectionFlag,
		@intSystemID,
		@intClientID,
		NULL,
		NULL,
		NULL,
		'02',
		I.CustomerNumber, 
		I.EmployeeID, 
		I.EmployeeIdentifierTypeCode, 
		I.LastName, 
		I.FirstName, 
		I.MiddleName, 
		I.FirstLineAddress, 
		I.SecondLineAddress, 
		I.ThirdLineAddress, 
		I.CityName, 
		I.SecondaryJurisdictionCode, 
		I.PostalCode, 
		I.CountryCode, 
		I.WorkLocationJurisdictionCode, 
		I.BirthDate, 
		I.GenderCode, 
		I.MaritalStatusCode, 
		I.JobTitleText, 
		I.EmployHireDate, 
		I.OriginalHireDate, 
		I.EmployTerminationDate, 
		I.EmployStatusCode, 
		I.WorkWeekScheduledHourQuantity, 
		I.LastEarningChangeDate, 
		I.AccomodateRestrictionLimitCode, 
		I.AccomodateSickPayHourQuantity, 
		I.TaxpayerID
	FROM tcsIndividualInfo_232 I
	  INNER JOIN #tEmployee t
		ON t.EmployeeID = I.EmployeeID
	WHERE I.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


	End Try

	Begin Catch
		--Get the SP Name
		Select @varSPName = object_name(@@PROCID)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ERROR_MESSAGE()

		/*************************************************************************
		Log Error And Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0
		RaisError(@varMessage, 16, 1)
	End Catch
End
Go

Exec dba.stagetodbo
Go
