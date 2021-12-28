Create Procedure stage.sp_DataIO_Move_BAS_to_DataIO_Exide_Claims_Payments_232 ( 
	@intClientID int, 
	@intJobID int, 
	@intSystemID int, 
	@intDirectionFlag int) 

As Begin

/****************************************************************** 
Purpose :	This Proc will populate the DataIO table(s) for Exide
			Claims & Payments feeds
 
Table(s):	DataIOMember
			DataIOClaim
			DataIOClaimPayment
			DataIOClaimantInfo
			DataIOClaimPaymentDetail
			DataIOIndividualAgreement
			DataIOInsuredClaimInfo
			DataIOSTDClaimCoverage
			DataIOClaimStatus
			DataIOPolicyDivision		
 			 
Inputs : mapClientID 
			mapJobID 
			mapSystemID 
			mapJobRunLogID 
			mapDirectionFlag 
 
Returns : None 
 
Authors :	Sean Macklin	26-Jun-2017
 
History: 
 
Notes: 
 
*******************************************************************/ 

	Declare @intError			int 
	Declare @varMessage			varchar(2000) 
	Declare @varSPName			varchar(100) 
	Declare @varLogMsg			varchar(255)
	Declare	@intJobRunLogID		int
	Declare	@vcRegValue			varchar(255)
	Declare @intPayFrequency	int
	Declare @dtPayStart			datetime 
	Declare @dtPayEnd			datetime 
	Declare @runDate			datetime 
	Declare @LastRunDate		VarChar(8)
	Declare @intRestoreArchiveFromLoadLogID Int		

	Set @varSPName = object_name(@@PROCID)

	Begin Try

		/******************************************************************
		 Get JobRunLogID
		*******************************************************************/

		Set @varLogMsg = 'Get JobRunLogId'

		Exec sp_mapGetDBRegValue	@intClientID, 
									@intJobID, 
									'CurrentJobRunLogID',
									@vcRegValue OUTPUT
									
		Set	@intJobRunLogID	= @vcRegValue
		Set	@vcRegValue = Null

		Set @varLogMsg = @varLogMsg + ' - ' + cast (@intJobRunLogID As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		/****************************************************************** 
		 Set Run Date 
		*******************************************************************/ 
		Set @varLogMsg = 'Set Run Date' 
		 
		Exec sp_mapGetDBRegValue	@intClientID, 
									@intJobID, 
									'JobRunDate', 
									@vcRegValue OUTPUT 
		 
		If (@vcRegValue IS Null OR ISDATE(@vcRegValue) = 0) 
			Begin 
				Set @runDate = Cast (Convert (VarChar(8),GetDate() , 112) + ' 12:00' As DateTime)
			End 
		Else 
			Begin 
				Set @runDate = CONVERT(datetime, @vcRegValue+ ' 12:00') 
			End 

		Set @vcRegValue = Null 
	 
		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RunDate,106)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
		 
		/****************************************************************** 
		 Set Last Run Date 
		*******************************************************************/ 
		Set @varLogMsg = 'Set Last Run Date' 
		 
		Exec sp_mapGetDBRegValue	@intClientID, 
									@intJobID, 
									'RestoreArchiveFromLoadLogID',
									@vcRegValue OUTPUT
									
		Select @intRestoreArchiveFromLoadLogID = @vcRegValue

		Select @LastRunDate = IsNull (Left (KeyField1,8), Convert (VarChar,GetDate() - 1,112))
		From ArchiveDataIOGenericHistory D
		Where D.mapJobId = @intJobID
			And D.mapRecordType = 'CLMTR'
			And D.mapJobRunLogID = @intRestoreArchiveFromLoadLogID

		Set @vcRegValue = Null 

		Set @varLogMsg = @varLogMsg + ' - ' + IsNull (Convert (VarChar,@LastRunDate,106),'')
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
		 
		/****************************************************************** 
		 Get CPPaymentsFrequency Registry Value 
		*******************************************************************/ 
		 
		Set @varLogMsg = 'Get CPPaymentsFrequency Registry Value' 
		 
		Exec sp_mapGetDBRegValue	@intClientID, 
									@intJobID, 
									'CPPaymentsFrequency', 
									@vcRegValue OUTPUT 
		 
		If (IsNumeric(@vcRegValue) = 1) 
		Begin 
			Set @intPayFrequency = CONVERT(int, @vcRegValue) 

			If (@intPayFrequency = 5)		--Monthly 
			Begin 
				Set @dtPayStart = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate) - 1,0) 
				Set @dtPayEnd = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate),0) 
				Set @dtPayEnd = DATEADD(ms, -2, @dtPayEnd) 
			End 
			Else If (@intPayFrequency = 7)	--Quarterly 
			Begin 
				Set @dtPayStart = DATEADD(QUARTER, DATEDIFF(QUARTER, 0, @runDate) - 1,0) 
				Set @dtPayEnd = DATEADD(QUARTER, DATEDIFF(QUARTER, 0, @runDate),0) 
				Set @dtPayEnd = DATEADD(ms, -2, @dtPayEnd) 
			End 
			Else If (@intPayFrequency = 10) --Semi Annual
			Begin 
				Set @dtPayStart = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate) - 6,0) 
				Set @dtPayEnd = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate),0) 
				Set @dtPayEnd = DATEADD(ms, -2, @dtPayEnd) 
			End 
			Else 
			Begin 
				Set @varLogMsg = 'Error - Expecting 5,7, or 10 as the value for the CPPaymentsFrequency Job Registry Key' 
				Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
				RAISERROR(@varLogMsg, 16, 1) 
				RETURN 
			End 
		End 
		Else 
		Begin 
			Set @varLogMsg = 'Error - Expecting numeric value for the CPPaymentsFrequency Job Registry Key' 
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
			RAISERROR(@varLogMsg, 16, 1) 
			RETURN 
		End 
		 
		Set @vcRegValue = Null 
		 
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@intPayFrequency As VaRchar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
		 
		/*************************************************************************
		 Create Temp Table with ClaimIDs and ClaimantCustomerIDs
		*************************************************************************/ 

		Set	@varLogMsg = 'Create Temp Table with ClaimIDs and ClaimantCustomerIDs'

		Select Distinct
			IA.ClaimantCustomerID,
			IA.ClaimID,
			CP.ClaimPaymentID
		Into #t
		From basIndividualAgreement_232 IA
		Inner Join basClaim_232 C
			On	IA.ClaimID = C.ClaimID
			And IA.mapJobID = C.mapJobID
		Inner Join basClaimStatus_232 CS
			On	IA.ClaimID = CS.ClaimID
			And IA.mapJobID = CS.mapJobID
		Inner Join carOCIBASClaimStatusMapping M
			On	M.BASEventCode = CS.ClaimStatusEventCode
			And M.BASTypeCode = CS.ClaimStatusTypeCode
			And M.BASReasonCode = CS.ClaimStatusReasonCode	
		Inner Join mapJobBASPolicy P
			On	IA.PolicyID = P.basPolicyID
			And IA.mapJobID = P.mapJobID
		Left Join basClaimPayment_232 CP
			On	IA.ClaimID = CP.ClaimID
			And IA.mapJobID = CP.mapJobID		
			And CP.ClaimPaymentRecordCreateTimestamp >= IsNull(P.cpHistoricalDate, '1900-01-01')
		Where	IA.mapJobID = @intJobID
			And C.RowCreateDate >= IsNull(P.cpHistoricalDate, '1900-01-01')
			And C.AdminAreaCode NOT IN ('LIF')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
			
		Create NonClustered Index IDX_t On #t (ClaimantCustomerID, ClaimID, ClaimPaymentID)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

		/*************************************************************************
		 Move BAS data Into the DataIOMember table
		*************************************************************************/ 
		 
		Set @varLogMsg = 'Move BAS data Into the DataIOMember_232 table' 
		 
		Insert Into	DataIOMember_232 (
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
			@intJobID,								-- mapJobID
			@intJobRunLogID,						-- mapJobRunLogID
			@intDirectionFlag,						-- mapDirectionFlag
			@intSystemID,							-- mapSystemID
			@intClientID,							-- mapClientID
			'ME',									-- mapRecordType
			Null,									-- mapActionCode
			Null,									-- mapErrorCode
			Null,									-- ClientGroupID
			Null,									-- ClientKey
			Tmp.ClaimantCustomerID,					-- SubscriberID
			Tmp.ClaimantCustomerID,					-- MemberID
			Null,									-- MemberGUID
			0,										-- TestFlag
			'E',									-- RelationCode
			TaxPayer.TaxPayerID,					-- SSN
			Null,									-- DependentOrder
			Null,									-- BeneficiaryCode
			Null,									-- VerificationFlag
			Null,									-- VerificationEffectiveDate
			Null,									-- EmploymentStatusCode
			Null,									-- EmploymentStatusEffectiveDate
			Null,									-- MemberStatusCode
			Null,									-- MemberStatusEffectiveDate
			Null,									-- ClassCode
			Null,									-- ClassEffectiveDate
			Null,									-- LocationCode
			Null,									-- LocationEffectiveDate
			Null,									-- DepartmentCode
			Null,									-- DepartmentEffectiveDate
			Null,									-- JobTitleCode
			Null,									-- JobTitleEffectiveDate
			Null,									-- OccupationCode
			Null,									-- HoursWorkedPerWeek
			Null,									-- PayCycleCode
			Null,									-- PayStatusCode
			Null,									-- PayCheckFreq
			Individual.BirthDate,					-- BirthDate
			Null,									-- BirthState
			Null,									-- HireDate
			Null,									-- RehireDate
			Null,									-- AdjustedHireDate
			Null,									-- TerminationDate			
			Null,									-- RetirementDate			
			Null,									-- LOABeginDate
			Null,									-- LOAEndDate
			Null,									-- LOAStatusCode
			Null,									-- LOAPayStatusCode
			Null,									-- LTDBeginDate
			Null,									-- LTDEndDate
			Individual.DeathDate,					-- DeathDate			
			Null,									-- DisabledFlag
			Null,									-- LoginUserName
			Null,									-- LoginPassword
			Individual.GenderCode,					-- GenderCode
			Null,									-- MaritalStatusCode
			IName.PrefixCode,						-- NamePrefix
			IName.FirstName,						-- NameFirst
			IName.MiddleName,						-- NameMiddle
			IName.LastName,							-- NameLast
			IName.SuffixText,						-- NameSuffix
			IAddress.FirstLineAddress,				-- Address1
			IAddress.SecondLineAddress,				-- Address2
			IAddress.CityName,						-- City
			IAddress.SecondaryJurisdictionCode,		-- State
			IAddress.PostalCode,					-- Zip
			IAddress.CountyCode,					-- County
			Null,									-- Country
			Null,									-- AddressEffectiveDate
			Null,									-- OverrideEligibilityFlag
			Null,									-- OverrideZip
			Null,									-- OverrideState
			Null,									-- HomePhone
			Null,									-- CellPhone
			Null,									-- WorkPhone
			Null,									-- WorkPhoneExt
			Null,									-- Fax
			Null									-- Email
		From #t Tmp
		Inner Join basIndividual_232 Individual
			On Tmp.ClaimantCustomerID = Individual.CustomerID
		Inner Join basTaxPayerID_232 TaxPayer
			On Tmp.ClaimantCustomerID = TaxPayer.CustomerID		
		Inner Join basIndividualName_232 IName
			On Tmp.ClaimantCustomerID = IName.CustomerID
		Left Join basIndividualAddress_232 IAddress
			On Tmp.ClaimantCustomerID = IAddress.CustomerID		
		Where	IAddress.LocationStatusCode = 'PMN'
			And Individual.mapJobID = @intJobID
			And IName.mapJobID = @intJobID
			And IAddress.mapJobID = @intJobID
			And TaxPayer.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		-- Use Temporary Address When
		-- 1. BeginDate is not blank and EndDate is blank
		-- OR
		-- 2. BeginDate is not blank and EndDate is within the reporting period
		Update M
			Set	Address1 = IAddress.FirstLineAddress,
				Address2 = IAddress.SecondLineAddress,
				City = IAddress.CityName,
				State = IAddress.SecondaryJurisdictionCode,
				Zip = IAddress.PostalCode,
				County = IAddress.CountyCode
		From DataIOMember_232 M
		Inner Join basIndividualAddress_232 IAddress
			On	M.mapJobID = IAddress.mapJobID
			And M.MemberID = IAddress.CustomerID
		Where	M.mapJobID = @intJobID
			And IAddress.LocationStatusCode = 'TMP'
			And IAddress.BeginDate Is Not Null 
			And (   (IAddress.EndDate Is Null)
				 or (IsNull(IAddress.EndDate, '1900-01-01') Between @dtPayStart And @dtPayEnd))	
				 
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

		/*************************************************************************
		 Move BAS data Into the DataIOClaim table
		*************************************************************************/ 

		Set @varLogMsg = 'Move BAS data Into the DataIOClaim_232 table' 

		Insert Into	DataIOClaim_232 (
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
			@intJobID,								-- mapJobID
			@intJobRunLogID,						-- mapJobRunLogID
			@intDirectionFlag,						-- mapDirectionFlag
			@intSystemID,							-- mapSystemID
			@intClientID,							-- mapClientID
			Null,									-- mapRecordType
			Null,									-- mapActionCode
			Null,									-- mapErrorCode
			Null,									-- ClientGroupID
			Null,									-- ClientKey
			Tmp.ClaimantCustomerID,					-- SubscriberID
			Tmp.ClaimantCustomerID,					-- MemberID
			C.ClaimID,							 	-- ClaimID
			C.BeginRowDate,						 	-- BeginRowDate
			C.EndRowDate,						 	-- EndRowDate
			C.RowCreateDate,					 	-- RowCreateDate
			C.UserCreateID,						 	-- UserCreateID
			C.UserUpdateID,						 	-- UserUpdateID
			C.ClaimantCustomerID,				 	-- ClaimantCustomerID
			C.UserID,							 	-- UserID
			C.AdminAreaCode,					 	-- AdminAreaCode
			C.UserGroupID,						 	-- UserGroupID
			C.ClaimReceiveDate,					 	-- ClaimReceiveDate
			C.EmployeeFormReceiveCode,			 	-- EmployeeFormReceiveCode
			C.EmployerFormReceiveCode,			 	-- EmployerFormReceiveCode
			C.MedicalInformationReceiveCode,	 	-- MedicalInformationReceiveCode
			C.ClaimSourceSystemCode,			 	-- ClaimSourceSystemCode
			C.SourceSystemClaimID,				 	-- SourceSystemClaimID
			C.UPCEmployeePolicyCode,			 	-- UPCEmployeePolicyCode
			C.ClaimLitigatiOn,					 	-- ClaimLitigation
			C.ClaimEditCode,					 	-- ClaimEditCode
			C.LastPaymentEndDate,				 	-- LastPaymentEndDate
			C.ClaimFileLocationCode,			 	-- ClaimFileLocationCode
			C.ClaimConversionDate,				 	-- ClaimConversionDate
			C.LeadDayQuantity,					 	-- LeadDayQuantity
			C.RecurrentClaimFICAComponentCode,	 	-- RecurrentClaimFICAComponentCode
			C.ClaimPhaseCode,					 	-- ClaimPhaseCode
			C.CashFlowPlusIndicatorCode,		 	-- CashFlowPlusIndicatorCode
			C.BuyoutIndicatorCode,				 	-- BuyoutIndicatorCode
			C.TakeoverClaimIndicatorCode,		 	-- TakeoverClaimIndicatorCode
			C.ClaimInformationCompleteDate,		 	-- ClaimInformationCompleteDate
			C.ClaimTypeCode,					 	-- ClaimTypeCode
			C.ClaimPaymentFrequencyCode,		 	-- ClaimPaymentFrequencyCode
			C.LifeClaimedAmount,				 	-- LifeClaimedAmount
			C.ADDClaimantAmount,				 	-- ADDClaimantAmount
			C.GroupUniversalLifeIndicatorCode,	 	-- GroupUniversalLifeIndicatorCode
			C.ReinsuranceIndicatorCode,			 	-- ReinsuranceIndicatorCode
			C.ExtractDate,						 	-- ExtractDate
			C.NavilinkIndicatorCode,			 	-- NavilinkIndicatorCode
			C.InsuringEntityCode,				 	-- InsuringEntityCode
			C.CCPPlatformIndicatorCode				-- CCPPlatformIndicatorCode
		From basClaim_232 C
		Inner Join #t Tmp
			On Tmp.ClaimID = C.ClaimID
		Where	C.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		/*************************************************************************
		 Move BAS data Into the DataIOClaimPayment table
		*************************************************************************/ 

		Set @varLogMsg = 'Move BAS data Into the DataIOClaimPayment_232 table' 

		Insert Into	DataIOClaimPayment_232 (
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
		Select Distinct
			@intJobID,								-- mapJobID
			@intJobRunLogID,						-- mapJobRunLogID
			@intDirectionFlag,						-- mapDirectionFlag
			@intSystemID,							-- mapSystemID
			@intClientID,							-- mapClientID
			Null,									-- mapRecordType
			Null,									-- mapActionCode
			Null,									-- mapErrorCode
			Null,									-- ClientGroupID
			Null,									-- ClientKey
			Tmp.ClaimantCustomerID,					-- SubscriberID
			Tmp.ClaimantCustomerID,					-- MemberID	
			C.ClaimID,								-- ClaimID
			C.ClaimPaymentID,					 	-- ClaimPaymentID
			C.BeginRowDate, 						-- BeginRowDate
			C.EndRowDate,						 	-- EndRowDate
			C.ClaimPaymentRecordCreateTimestamp,	-- ClaimPaymentRecordCreateTimestamp
			C.ServiceTypeCode, 						-- ServiceTypeCode
			C.PaymentTypeCode,						-- PaymentTypeCode
			C.PaymentScheduleUserID,			 	-- PaymentScheduleUserID
			C.ApproverUserID,					 	-- ApproverUserID
			C.CompanyFundCode,					 	-- CompanyFundCode
			C.CompanyFundBankID,				 	-- CompanyFundBankID
			C.CompanyFundBankSequenceID,		 	-- CompanyFundBankSequenceID
			C.ClaimPaymentTransmissionMethodCode,	-- ClaimPaymentTransmissionMethodCode
			C.DirectDepositCode,				 	-- DirectDepositCode
			C.ClaimPaymentAmount,				 	-- ClaimPaymentAmount
			C.PayeeCustomerID,					 	-- PayeeCustomerID
			C.PayeeInternalSequenceID,			 	-- PayeeInternalSequenceID
			C.RoutingMethodCode,				 	-- RoutingMethodCode
			C.ReissueCode,						 	-- ReissueCode
			C.PaymentPeriodBeginDate,			 	-- PaymentPeriodBeginDate
			C.PaymentPeriodEndDate,				 	-- PaymentPeriodEndDate
			C.ClaimPaymentDisplayID,			 	-- ClaimPaymentDisplayID
			C.PolicyFICAMatchIndicatorCode,		 	-- PolicyFICAMatchIndicatorCode
			C.AlternateFundingTypeCode,			 	-- AlternateFundingTypeCode
			C.CheckDate, 							-- CheckDate
			C.ExtractDate 							-- ExtractDate
		From basClaimPayment_232 C
		Inner Join #t Tmp
			On	C.ClaimID = Tmp.ClaimID
			And C.ClaimPaymentID = Tmp.ClaimPaymentID
		Where C.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		/*************************************************************************
		 Move BAS data Into the DataIOClaimantInfo table
		*************************************************************************/ 

		Set @varLogMsg = 'Move BAS data Into the DataIOClaimantInfo_232 table' 

		Insert Into	DataIOClaimantInfo_232 (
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
			@intJobID,								-- mapJobID
			@intJobRunLogID,						-- mapJobRunLogID
			@intDirectionFlag,						-- mapDirectionFlag
			@intSystemID,							-- mapSystemID
			@intClientID,							-- mapClientID
			Null,									-- mapRecordType
			Null,									-- mapActionCode
			Null,									-- mapErrorCode
			Null,									-- ClientGroupID
			Null,									-- ClientKey
			Tmp.ClaimantCustomerID,					-- SubscriberID
			Tmp.ClaimantCustomerID,					-- MemberID
			C.ClaimID,							 	-- ClaimID
			C.BeginRowDate, 						-- BeginRowDate
			C.EndRowDate,							-- EndRowDate
			C.UserCreateID, 						-- UserCreateID
			C.ClaimantCustomerID,				 	-- ClaimantCustomerID
			C.ClaimantInsuredRelationshipTypeCode,	-- ClaimantInsuredRelationshipTypeCode
			C.DisabilityEventCode,				 	-- DisabilityEventCode
			C.OccupationRelatedCode,			 	-- OccupationRelatedCode
			C.PrimaryDiagnosisCode,				 	-- PrimaryDiagnosisCode
			C.SecondaryDiagnosisCode,			 	-- SecondaryDiagnosisCode
			C.DisabilityBeginDate,				 	-- DisabilityBeginDate
			C.ClaimResolutionExpectedDate,		 	-- ClaimResolutionExpectedDate
			C.FirstTreatmentDate,				 	-- FirstTreatmentDate
			C.FirstHospitalizationBeginDate,	 	-- FirstHospitalizationBeginDate
			C.ActualMaternityDeliveryDate,		 	-- ActualMaternityDeliveryDate
			C.DisabilityCertifyEndDate,			 	-- DisabilityCertifyEndDate
			C.BASOccupationCode,				 	-- BASOccupationCode
			C.JobTitleText,						 	-- JobTitleText
			C.WorkLevelCode,					 	-- WorkLevelCode
			C.ParttimeRTWDate,					 	-- ParttimeRTWDate
			C.LastWorkDate,						 	-- LastWorkDate
			C.FulltimeRTWDate,					 	-- FulltimeRTWDate
			C.LossDate,							 	-- LossDate
			C.EventCauseCode,					 	-- EventCauseCode
			C.CatastrophicEventCode,			 	-- CatastrophicEventCode
			C.StudentIndicatorCode,				 	-- StudentIndicatorCode
			C.HandicappedIndicatorCode,			 	-- HandicappedIndicatorCode
			C.ExtractDate 							-- ExtractDate
		From basClaimantInfo_232 C
			Inner Join #t Tmp
				On C.ClaimID = Tmp.ClaimID
		Where C.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

		/*************************************************************************
		 Move BAS data Into the DataIOClaimPaymentDetail table
		*************************************************************************/ 

		Set @varLogMsg = 'Move BAS data Into the DataIOClaimPaymentDetail_232 table' 

		Insert Into	DataIOClaimPaymentDetail_232 (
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
			@intJobID,								-- mapJobID
			@intJobRunLogID,						-- mapJobRunLogID
			@intDirectionFlag,						-- mapDirectionFlag
			@intSystemID,							-- mapSystemID
			@intClientID,							-- mapClientID
			Null,									-- mapRecordType
			Null,									-- mapActionCode
			Null,									-- mapErrorCode
			Null,									-- ClientGroupID
			Null,									-- ClientKey
			Tmp.ClaimantCustomerID,					-- SubscriberID
			Tmp.ClaimantCustomerID,					-- MemberID	
			C.ClaimID,							 	-- ClaimID
			C.ClaimPaymentID,					 	-- ClaimPaymentID
			C.BeginRowDate,						 	-- BeginRowDate
			C.EndRowDate,						 	-- EndRowDate
			C.ComponentCode,					 	-- ComponentCode
			C.BeginDate,						 	-- BeginDate
			C.SecondaryJurisdictionCode,		 	-- SecondaryJurisdictionCode
			C.SecondaryJurisdictionTypeCode,	 	-- SecondaryJurisdictionTypeCode
			C.EndDate,							 	-- EndDate
			C.ComponentAmount,					 	-- ComponentAmount
			C.AdviSetoPayServiceBenefitPercent, 	-- AdviSetoPayServiceBenefitPercent
			C.EOBTextID,						 	-- EOBTextID
			C.ExtractDate						 	-- ExtractDate
		From basClaimPaymentDetail_232 C
		Inner Join #t Tmp
			On	C.ClaimID = Tmp.ClaimID
			And C.ClaimPaymentID = Tmp.ClaimPaymentID
		Where C.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

		/*************************************************************************
		 Move BAS data Into the DataIOClaimPaymentStatus table
		*************************************************************************/ 

		Set @varLogMsg = 'Move BAS data Into the DataIOClaimPaymentStatus_232 table'

		Insert Into	DataIOClaimPaymentStatus_232 (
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
			@intJobID,								-- mapJobID
			@intJobRunLogID,						-- mapJobRunLogID
			@intDirectionFlag,						-- mapDirectionFlag
			@intSystemID,							-- mapSystemID
			@intClientID,							-- mapClientID
			Null,									-- mapRecordType
			Null,									-- mapActionCode
			Null,									-- mapErrorCode
			Null,									-- ClientGroupID
			Null,									-- ClientKey
			Tmp.ClaimantCustomerID,					-- SubscriberID
			Tmp.ClaimantCustomerID,					-- MemberID	
			C.ClaimID,							 	-- ClaimID
			C.ClaimPaymentID,					 	-- ClaimPaymentID
			C.PaymentStatusRecordCreateTimestamp,	-- PaymentStatusRecordCreateTimestamp
			C.BeginRowDate,						 	-- BeginRowDate
			C.EndRowDate,						 	-- EndRowDate
			C.UserCreateID,						 	-- UserCreateID
			C.ClaimPaymentStatusCode,			 	-- ClaimPaymentStatusCode
			C.SourceModuleID,					 	-- SourceModuleID
			C.BatchCycleDate,					 	-- BatchCycleDate
			C.ExtractDate						 	-- ExtractDate
		From basClaimPaymentStatus_232 C
		Inner Join #t Tmp
			On	C.ClaimID = Tmp.ClaimID
			And C.ClaimPaymentID = Tmp.ClaimPaymentID
		Where C.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
			
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	
			
		/*************************************************************************
		 Move BAS data Into the DataIOIndividualAgreement table
		*************************************************************************/ 

		Set @varLogMsg = 'Move BAS data Into the DataIOIndividualAgreement_232 table' 

		Insert Into	DataIOIndividualAgreement_232 (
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
			@intJobID,								-- mapJobID
			@intJobRunLogID,						-- mapJobRunLogID
			@intDirectionFlag,						-- mapDirectionFlag
			@intSystemID,							-- mapSystemID
			@intClientID,							-- mapClientID
			Null,									-- mapRecordType
			Null,									-- mapActionCode
			Null,									-- mapErrorCode
			Null,									-- ClientGroupID
			Null,									-- ClientKey
			I.ClaimantCustomerID,					-- SubscriberID
			I.ClaimantCustomerID,					-- MemberID	
			I.ClaimID, 								-- ClaimID
			I.BeginRowDate, 						-- BeginRowDate
			I.EndRowDate, 							-- EndRowDate
			I.RowCreateDate, 						-- RowCreateDate
			I.AdministrationAreaCode,			 	-- AdministrationAreaCode
			I.UserCreateID, 						-- UserCreateID
			I.UserUpdateID,							-- UserUpdateID
			I.InvalidReasonCode, 					-- InvalidReasonCode
			I.ClaimantCustomerID, 					-- ClaimantCustomerID
			I.IndividualCoverageSelectionDate,	 	-- IndividualCoverageSelectionDate
			I.PolicyAutomatedSystemCode, 			-- PolicyAutomatedSystemCode
			I.CoverageAutomatedSystemCode, 			-- CoverageAutomatedSystemCode
			I.IndividualCoverageEffectiveDate, 		-- IndividualCoverageEffectiveDate
			I.PolicyID,								-- PolicyID
			I.DivisionID, 							-- DivisionID
			I.TemporaryInsuranceIndicatorCode, 		-- TemporaryInsuranceIndicatorCode
			I.AntiSelectionIndicatorCode, 			-- AntiSelectionIndicatorCode
			I.IndividualCoverageTerminationDate,	-- IndividualCoverageTerminationDate
			I.ReportLocationCustomerID, 			-- ReportLocationCustomerID
			I.ReportLocationInternalSequenceID, 	-- ReportLocationInternalSequenceID
			I.ReportGroupID, 						-- ReportGroupID
			I.PayGroupID, 							-- PayGroupID
			I.CCPBillControlIdentifier, 			-- CCPBillControlIdentifier
			I.CCPSectionNumberIdentifier, 			-- CCPSectionNumberIdentifier
			I.CCPIndividualAgreementIdentifier, 	-- CCPIndividualAgreementIdentifier
			I.CCPPortabilityIndicator, 				-- CCPPortabilityIndicator
			I.D_RNS, 								-- D_RNS
			I.ExtractDate 							-- ExtractDate
		From basIndividualAgreement_232 I
		Inner Join #t Tmp
			On	I.ClaimID = Tmp.ClaimID
			And I.ClaimantCustomerID = Tmp.ClaimantCustomerID
		Where I.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
			
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

		/*************************************************************************
		 Move BAS data Into the DataIOInsuredClaimInfo table
		*************************************************************************/ 

		Set @varLogMsg = 'Move BAS data Into the DataIOInsuredClaimInfo_232 table'

		Insert Into	DataIOInsuredClaimInfo_232 (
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
			EmployeeCustomerID,
			EmployeeHireDate,
			RetireeIndicatorCode,
			EmployeeID,
			RowCreateDate,
			UserCreateID,
			UserUpdateID,
			ExtractDate)
		Select Distinct
			@intJobID,								-- mapJobID
			@intJobRunLogID,						-- mapJobRunLogID
			@intDirectionFlag,						-- mapDirectionFlag
			@intSystemID,							-- mapSystemID
			@intClientID,							-- mapClientID
			Null,									-- mapRecordType
			Null,									-- mapActionCode
			Null,									-- mapErrorCode
			Null,									-- ClientGroupID
			Null,									-- ClientKey
			Tmp.ClaimantCustomerID,					-- SubscriberID
			Tmp.ClaimantCustomerID,					-- MemberID	
			I.ClaimID, 								-- ClaimID
			I.BeginRowDate, 						-- BeginRowDate
			I.EndRowDate, 							-- EndRowDate
			I.EmployeeCustomerID, 					-- EmployeeCustomerID
			I.EmployeeHireDate, 					-- EmployeeHireDate
			I.RetireeIndicatorCode, 				-- RetireeIndicatorCode
			I.EmployeeID, 							-- EmployeeID
			I.RowCreateDate, 						-- RowCreateDate
			I.UserCreateID,							-- UserCreateID
			I.UserUpdateID, 						-- UserUpdateID
			I.ExtractDate						 	-- ExtractDate
		From basInsuredClaimInfo_232 I
		Inner Join #t Tmp
			On I.ClaimID = Tmp.ClaimID		
		Where I.mapJobId = @intJobID	

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

		/*************************************************************************
		 Move BAS data Into the DataIOSTDClaimCoverage table
		*************************************************************************/ 

		Set @varLogMsg = 'Move BAS data Into the DataIOSTDClaimCoverage_232 table'

		Insert Into	DataIOSTDClaimCoverage_232 (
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
			MemberID ,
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
			@intJobID,								-- mapJobID
			@intJobRunLogID,						-- mapJobRunLogID
			@intDirectionFlag,						-- mapDirectionFlag
			@intSystemID,							-- mapSystemID
			@intClientID,							-- mapClientID
			Null,									-- mapRecordType
			Null,									-- mapActionCode
			Null,									-- mapErrorCode
			Null,									-- ClientGroupID
			Null,									-- ClientKey
			Tmp.ClaimantCustomerID,					-- SubscriberID
			Tmp.ClaimantCustomerID,					-- MemberID	
			C.ClaimID, 	-- ClaimID
			C.BeginRowDate, 	-- BeginRowDate
			C.EndRowDate, 	-- EndRowDate
			C.RowCreateDate, 	-- RowCreateDate
			C.UserCreateID, 	-- UserCreateID
			C.UserUpdateID,		-- UserUpdateID
			C.InvalidReasonCode, 	-- InvalidReasonCode
			C.ClaimantCustomerID, 	-- ClaimantCustomerID
			C.PlanEarningsAmount, 	-- PlanEarningsAmount
			C.EarningsFrequencyModeCode, 	-- EarningsFrequencyModeCode
			C.EmployeeAlterTaxContributionPercent,	-- EmployeeAlterTaxContributionPercent
			C.EmployeeAlterTaxOverrideCode, 	-- EmployeeAlterTaxOverrideCode
			C.PlanEliminationQuantity, 	-- PlanEliminationQuantity
			C.PlanEliminationModeCode, 	-- PlanEliminationModeCode
			C.PlanEliminationPeriodEndDate, 	-- PlanEliminationPeriodEndDate
			C.DurationBasisCode, 	-- DurationBasisCode
			C.PlanMaximumDurationQuantity, 	-- PlanMaximumDurationQuantity
			C.PlanMaximumDurationModeCode, 	-- PlanMaximumDurationModeCode
			C.PlanMaximumDurationDate, 	-- PlanMaximumDurationDate
			C.PlanBasicBenefitAmount, 	-- PlanBasicBenefitAmount
			C.PlanMinimumBenefitAmount, 	-- PlanMinimumBenefitAmount
			C.UserEliminationDayQuantity,	-- UserEliminationDayQuantity
			C.UserEliminationPeriodEndDate, 	-- UserEliminationPeriodEndDate
			C.UserMaximumDurationQuantity, 	-- UserMaximumDurationQuantity
			C.UserMaximumDurationModeCode, 	-- UserMaximumDurationModeCode
			C.UserMaximumDurationDayQuantity, 	-- UserMaximumDurationDayQuantity
			C.UserMaximumDurationDate,	-- UserMaximumDurationDate
			C.CGFSBenefitPercent, 	-- CGFSBenefitPercent
			C.WorkWeekQuantity, 	-- WorkWeekQuantity
			C.MonthlyBasisCode, 	-- MonthlyBasisCode
			C.ClaimPayFrequencyCode, 	-- ClaimPayFrequencyCode
			C.ExtractDate 	-- ExtractDate
		From basSTDClaimCoverage_232 C
		Inner Join #t Tmp
			On	C.ClaimID = Tmp.ClaimID
			And C.ClaimantCustomerID = Tmp.ClaimantCustomerID
		Where C.mapJobId = @intJobID		

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

		/*************************************************************************
		 Move BAS data Into the DataIOLTDClaimCoverage table
		*************************************************************************/ 

		Set @varLogMsg = 'Move BAS data Into the DataIOLTDClaimCoverage_232 table'

		Insert Into	DataIOLTDClaimCoverage_232 (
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
			InvalidReasonCode,
			ClaimantCustomerID,
			PlanEarningsAmount,
			EarningsFrequencyModeCode,
			RetirementPriorYearContributionAmount,
			EmployeeAlterTaxContributionPercent,
			EmployeeAlterTaxOverrideCode,
			PlanEliminationQuantity,
			PlanEliminationModeCode,
			PlanEliminationPeriodEndDate,
			PlanDefinitionDisabilityTransitionDate,
			PlanMaximumDurationQuantity,
			PlanMaximumDurationModeCode,
			PlanMaximumDurationDate,
			DurationBasisCode,
			MonthEndAdjustmentCode,
			InterimPlanDurationDate,
			PlanBasicBenefitAmount,
			PlanMinimumBenefitAmount,
			PlanPensionBenefitAmount,
			RiderTypeCode,
			UserMaximumDurationModeCode,
			UserEliminationDayQuantity,
			UserEliminationPeriodEndDate,
			UserDefinitionDisabilityTransitionDate,
			UserMaximumDurationQuantity,
			UserMaximumDurationDayQuantity,
			UserMaximumDurationDate,
			CGFSBenefitPercent,
			WorkWeekQuantity,
			MonthlyBasisCode,
			ClaimPayFrequencyCode,
			PlanDurationRemainderQuantity,
			PlanDurationRemainderModeCode,
			ExtractDate)
		Select Distinct
			@intJobID,								-- mapJobID
			@intJobRunLogID,						-- mapJobRunLogID
			@intDirectionFlag,						-- mapDirectionFlag
			@intSystemID,							-- mapSystemID
			@intClientID,							-- mapClientID
			Null,									-- mapRecordType
			Null,									-- mapActionCode
			Null,									-- mapErrorCode
			Null,									-- ClientGroupID
			Null,									-- ClientKey
			C.ClaimantCustomerID,					-- SubscriberID
			C.ClaimantCustomerID,					-- MemberID	
			C.ClaimID, 	-- ClaimID
			C.BeginRowDate, 	-- BeginRowDate
			C.EndRowDate, 	-- EndRowDate
			C.RowCreateDate, 	-- RowCreateDate
			C.UserCreateID, 	-- UserCreateID
			C.UserUpdateID, 	-- UserUpdateID
			C.InvalidReasonCode, 	-- InvalidReasonCode
			C.ClaimantCustomerID, 	-- ClaimantCustomerID
			C.PlanEarningsAmount, 	-- PlanEarningsAmount
			C.EarningsFrequencyModeCode, 	-- EarningsFrequencyModeCode
			C.RetirementPriorYearContributionAmount,-- RetirementPriorYearContributionAmount
			C.EmployeeAlterTaxContributionPercent,	-- EmployeeAlterTaxContributionPercent
			C.EmployeeAlterTaxOverrideCode, 	-- EmployeeAlterTaxOverrideCode
			C.PlanEliminationQuantity, 	-- PlanEliminationQuantity
			C.PlanEliminationModeCode, 	-- PlanEliminationModeCode
			C.PlanEliminationPeriodEndDate, 	-- PlanEliminationPeriodEndDate
			C.PlanDefinitionDisabilityTransitionDate,-- PlanDefinitionDisabilityTransitionDate
			C.PlanMaximumDurationQuantity, 	-- PlanMaximumDurationQuantity
			C.PlanMaximumDurationModeCode, 	-- PlanMaximumDurationModeCode
			C.PlanMaximumDurationDate, 	-- PlanMaximumDurationDate
			C.DurationBasisCode, 	-- DurationBasisCode
			C.MonthEndAdjustmentCode, 	-- MonthEndAdjustmentCode
			C.InterimPlanDurationDate, 	-- InterimPlanDurationDate
			C.PlanBasicBenefitAmount, 	-- PlanBasicBenefitAmount
			C.PlanMinimumBenefitAmount, 	-- PlanMinimumBenefitAmount
			C.PlanPensionBenefitAmount, 	-- PlanPensionBenefitAmount
			C.RiderTypeCode, 	-- RiderTypeCode
			C.UserMaximumDurationModeCode, 	-- UserMaximumDurationModeCode
			C.UserEliminationDayQuantity, 	-- UserEliminationDayQuantity
			C.UserEliminationPeriodEndDate, 	-- UserEliminationPeriodEndDate
			C.UserDefinitionDisabilityTransitionDate,-- UserDefinitionDisabilityTransitionDate
			C.UserMaximumDurationQuantity, 	-- UserMaximumDurationQuantity
			C.UserMaximumDurationDayQuantity, 	-- UserMaximumDurationDayQuantity
			C.UserMaximumDurationDate, 	-- UserMaximumDurationDate
			C.CGFSBenefitPercent, 	-- CGFSBenefitPercent
			C.WorkWeekQuantity, 	-- WorkWeekQuantity
			C.MonthlyBasisCode, 	-- MonthlyBasisCode
			C.ClaimPayFrequencyCode, 	-- ClaimPayFrequencyCode
			C.PlanDurationRemainderQuantity, 	-- PlanDurationRemainderQuantity
			C.PlanDurationRemainderModeCode, 	-- PlanDurationRemainderModeCode
			C.ExtractDate 	-- ExtractDate
		From basLTDClaimCoverage_232 C
			Inner Join #t Tmp
				On C.ClaimID = Tmp.ClaimID
				And C.ClaimantCustomerID = Tmp.ClaimantCustomerID
		Where C.mapJobId = @intJobID		

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

		/*************************************************************************
		 Move BAS data Into the DataIOClaimStatus table
		*************************************************************************/ 

		Set @varLogMsg = 'Move BAS data Into the DataIOClaimStatus_232 table'

		Insert Into	DataIOClaimStatus_232 (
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
			@intJobID,						-- mapJobID
			@intJobRunLogID,						-- mapJobRunLogID
			@intDirectionFlag,						-- mapDirectionFlag
			@intSystemID,							-- mapSystemID
			@intClientID,							-- mapClientID
			Null,									-- mapRecordType
			Null,									-- mapActionCode
			Null,									-- mapErrorCode
			Null,									-- ClientGroupID
			Null,									-- ClientKey
			Tmp.ClaimantCustomerID,					-- SubscriberID
			Tmp.ClaimantCustomerID,					-- MemberID	
			C.ClaimID, 	-- ClaimID
			C.BeginRowDate, 	-- BeginRowDate
			C.EndRowDate, 	-- EndRowDate
			C.RowCreateDate, 	-- RowCreateDate
			C.UserCreateID, 	-- UserCreateID
			C.UserUpdateID, 	-- UserUpdateID
			C.UserGroupID, 	-- UserGroupID
			C.ClaimStatusEventCode, 	-- ClaimStatusEventCode
			C.ClaimStatusTypeCode, 	-- ClaimStatusTypeCode
			C.ClaimStatusReasonCode, 	-- ClaimStatusReasonCode
			C.ClaimStatusEffectiveDate, 	-- ClaimStatusEffectiveDate
			C.ExtractDate 	-- ExtractDate
		From basClaimStatus_232 C
		Inner Join #t Tmp
			On C.ClaimID = Tmp.ClaimID
		Where C.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

		/*************************************************************************
		 Move BAS data Into the DataIOPolicyDivisiOn table
		*************************************************************************/ 

		Set @varLogMsg = 'Move BAS data Into the DataIOPolicyDivisiOn_232 table'

		Insert Into DataIOPolicyDivision_232 (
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
			PolicyDivisionKey,
			PolicyID,
			DivisionID,
			BeginRowDate,
			EndRowDate,
			DivisionEffectiveDate,
			DivisionTerminationDate,
			DivisionTerminationReportedDate,
			DivisionTerminationReasonCode,
			CompanyBlockCode,
			ServiceOfficeCode,
			SICCode,
			StatisticalLocationJurisdictionCode,
			UnumCompanyCode,
			FirstDivisionName,
			SecondDivisionName,
			DivisionName,
			DivisionBillingCityName,
			DivisionBillingJurisdictionCode,
			DivisionBillingCountryName,
			DivisionBillingPostalCode,
			DivisionTypeCode,
			DivisionBillingAdministrationCode,
			InternetBillingIdentifier,
			CollectionsCode,
			SentToCollectionsDate,
			BillsPerYear,
			PayrollBasisCode,
			DividendOptionCode,
			UnumBuyoutCode,
			IndividualDisabilityLTDPackageCode,
			IndividualDisabilityLTDSalesCode,
			ServiceUnitCode,
			CustomerServiceRequestorCode,
			ClaimOfficeCode,
			FirstInsuranceSubtypeCode,
			SecondInsuranceSubtypeCode,
			CountrySegmentCode,
			BlueCollarPercent,
			GracePeriodQuantity,
			DivisionRowSourceName,
			AuditKey)
		Select Distinct
			@intJobID,						-- mapJobID
			@intJobRunLogID,					-- mapJobRunLogID
			@intDirectionFlag,						-- mapDirectionFlag
			@intSystemID,							-- mapSystemID
			@intClientID,							-- mapClientID
			Null,									-- mapRecordType
			Null,									-- mapActionCode
			Null,									-- mapErrorCode
			Null,									-- ClientGroupID
			Null,									-- ClientKey
			P.PolicyDivisionKey,					-- PolicyDivisionKey
			P.PolicyID,								-- PolicyID
			P.DivisionID,							-- DivisionID
			P.BeginRowDate,							-- BeginRowDate
			P.EndRowDate,							-- EndRowDate
			P.DivisionEffectiveDate,				-- DivisionEffectiveDate
			P.DivisionTerminationDate,				-- DivisionTerminationDate
			P.DivisionTerminationReportedDate,		-- DivisionTerminationReportedDate
			P.DivisionTerminationReasonCode,		-- DivisionTerminationReasonCode
			P.CompanyBlockCode,						-- CompanyBlockCode
			P.ServiceOfficeCode,					-- ServiceOfficeCode
			P.SICCode,								-- SICCode
			P.StatisticalLocationJurisdictionCode,	-- StatisticalLocationJurisdictionCode
			P.UnumCompanyCode,						-- UnumCompanyCode
			P.FirstDivisionName,					-- FirstDivisionName
			P.SecondDivisionName,					-- SecondDivisionName
			P.DivisionName,							-- DivisionName
			P.DivisionBillingCityName,				-- DivisionBillingCityName
			P.DivisionBillingJurisdictionCode,		-- DivisionBillingJurisdictionCode
			P.DivisionBillingCountryName,			-- DivisionBillingCountryName
			P.DivisionBillingPostalCode,			-- DivisionBillingPostalCode
			P.DivisionTypeCode,						-- DivisionTypeCode
			P.DivisionBillingAdministrationCode,	-- DivisionBillingAdministrationCode
			P.InternetBillingIdentifier,			-- InternetBillingIdentifier
			P.CollectionsCode,						-- CollectionsCode
			P.SentToCollectionsDate,				-- SentToCollectionsDate
			P.BillsPerYear,							-- BillsPerYear
			P.PayrollBasisCode,						-- PayrollBasisCode
			P.DividendOptionCode,					-- DividendOptionCode
			P.UnumBuyoutCode,						-- UnumBuyoutCode
			P.IndividualDisabilityLTDPackageCode,	-- IndividualDisabilityLTDPackageCode
			P.IndividualDisabilityLTDSalesCode,		-- IndividualDisabilityLTDSalesCode
			P.ServiceUnitCode,						-- ServiceUnitCode
			P.CustomerServiceRequestorCode,			-- CustomerServiceRequestorCode
			P.ClaimOfficeCode,						-- ClaimOfficeCode
			P.FirstInsuranceSubtypeCode,			-- FirstInsuranceSubtypeCode
			P.SecondInsuranceSubtypeCode,			-- SecondInsuranceSubtypeCode
			P.CountrySegmentCode,					-- CountrySegmentCode
			P.BlueCollarPercent,					-- BlueCollarPercent
			P.GracePeriodQuantity,					-- GracePeriodQuantity
			P.DivisionRowSourceName,				-- DivisionRowSourceName
			P.AuditKey								-- AuditKey
		From edmPolicyDivisiOn_232 P
		Inner Join DataIOIndividualAgreement_232 IA
			On	P.PolicyID = IA.PolicyID
			And P.DivisionID = IA.DivisionID
			And P.mapJobID = IA.mapJobID
		Where P.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

		/*************************************************************************
		 Populate Member Records for Customer Care Specialist
		*************************************************************************/ 

		Set @varLogMsg = 'Populate Member Records for Customer Care Specialist' 
		 
		Insert Into	DataIOMember_232 (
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
			LoginUserName,
			NameFirst,
			NameMiddle,
			NameLast)
		Select Distinct
			@intJobID,								-- mapJobID
			@intJobRunLogID,						-- mapJobRunLogID
			@intDirectionFlag,						-- mapDirectionFlag
			@intSystemID,							-- mapSystemID
			@intClientID,							-- mapClientID
			'ME',									-- mapRecordType
			Null,									-- mapActionCode
			Null,									-- mapErrorCode
			Null,									-- ClientGroupID
			Null,									-- ClientKey
			U.CustomerID,							-- SubscriberID
			U.CustomerID,							-- MemberID
			Null,									-- MemberGUID
			0,										-- TestFlag
			U.UserID,								-- LoginUserName
			IName.FirstName,						-- NameFirst
			Null,									-- NameMiddle
			IName.LastName							-- NameLast
		From basUser_232 U
		Inner Join basIndividualName_232 IName
			On	U.CustomerID = IName.CustomerID	
			And U.mapJobID = IName.mapJobID
		Where U.mapJobID = @intJobID
			And U.UserID In (Select Distinct UserID From DataIOClaim_232 C Where C.mapJobID = @intJobID)
				 
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

		/*************************************************************************
		Move BAS data into the DataIOIndividualPlan table
		*************************************************************************/
			
		Set @varLogMsg = 'Move BAS data into the DataIOIndividualPlan_232 table'

		Insert Into DataIOIndividualPlan_232 (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			SubscriberID,
			MemberID,
			ClaimID,
			PlanID,
			BeginRowDate,
			EndRowDate,
			RowCreateDate,
			AgreementID,
			PackageID,
			ProductID,
			ProductEligibilityGroupID,
			EligibilityGroupLabelCode,
			ChoiceID,
			PlanLevelCode,
			UserCreateID,
			UserUpdateID,
			InvalidReasonCode,
			ExtractDate)
		Select Distinct
			@intJobID,							-- mapJobID
			@intJobRunLogID,					-- mapJobRunLogID
			@intDirectionFlag,					-- mapDirectionFlag
			@intSystemID,						-- mapSystemID
			@intClientID,						-- mapClientID
			Tmp.ClaimantCustomerID,				-- SubscriberID
			Tmp.ClaimantCustomerID,				-- MemberID
			I.ClaimID,							-- ClaimID
			I.PlanID,							-- PlanID
			I.BeginRowDate,						-- BeginRowDate
			I.EndRowDate,						-- EndRowDate
			I.RowCreateDate,					-- RowCreateDate
			I.AgreementID,						-- AgreementID
			I.PackageID,						-- PackageID
			I.ProductID,						-- ProductID
			I.ProductEligibilityGroupID,		-- ProductEligibilityGroupID
			I.EligibilityGroupLabelCode,		-- EligibilityGroupLabelCode
			I.ChoiceID,							-- ChoiceID
			I.PlanLevelCode,					-- PlanLevelCode
			I.UserCreateID,						-- UserCreateID
			I.UserUpdateID,						-- UserUpdateID
			I.InvalidReasonCode,				-- InvalidReasonCode
			I.ExtractDate						-- ExtractDate
		From basIndividualPlan_232 I
		Inner Join #t Tmp
			On I.ClaimID = Tmp.ClaimID
		Where I.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

		/*************************************************************************
		Move BAS data into the DataIOClaimDiagnosis table
		*************************************************************************/
		Set @varLogMsg = 'Move BAS data into the DataIOClaimDiagnosis_232 table'

		Insert Into DataIOClaimDiagnosis_232 (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			SubscriberID,
			MemberID,
			SourceClaimID,
			ClaimSourceSystemCode,
			ProductCode,
			DiagnosisSourceClaimID,
			DiagnosisSorceSystemCode,
			NavilinkClaimID,
			OriginalDiagnosisCode,
			OriginalDiagnosisTypeID,
			OriginalDiagnosisSystemCode,
			OriginalDianosisEffectiveDate,
			OriginalDiagnosisStatusCode,
			PrimaryDiagnosisCode,
			PrimaryDiagnosisTypeID,
			SecondaryDiagnosisCode,
			SecondaryDiagnosisTypeID,
			EventDiagnosisCode,
			EventDiagnosisTypeID,
			RowBeginDate,
			RowEndDate,
			AuditID)
		Select Distinct 
			@intJobID,
			@intJobRunLogID,
			@intDirectionFlag,
			@intSystemID,
			@intClientID,
			Tmp.ClaimantCustomerID,
			Tmp.ClaimantCustomerID,
			D.SourceClaimID,
			D.ClaimSourceSystemCode,
			D.ProductCode,
			D.DiagnosisSourceClaimID,
			D.DiagnosisSorceSystemCode,
			D.NavilinkClaimID,
			D.OriginalDiagnosisCode,
			D.OriginalDiagnosisTypeID,
			D.OriginalDiagnosisSystemCode,
			D.OriginalDianosisEffectiveDate,
			D.OriginalDiagnosisStatusCode,
			D.PrimaryDiagnosisCode,
			D.PrimaryDiagnosisTypeID,
			D.SecondaryDiagnosisCode,
			D.SecondaryDiagnosisTypeID,
			D.EventDiagnosisCode,
			D.EventDiagnosisTypeID,
			D.RowBeginDate,
			D.RowEndDate,
			D.AuditID
		From basClaimDiagnosis_232 D
		Inner Join #t Tmp
			On	Tmp.ClaimID = D.SourceClaimID
		Where	D.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

		Drop Table #t

	End Try

	Begin Catch
	   --Get the SP name
	   SELECT @varSPName = object_name(@@procid)

	   -- Store the Error Message in the var
	   SELECT @varMessage = ERROR_MESSAGE()

	   --This will Raise the Error with the SP Name :: Error Message Set Above
	   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	   /*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
	   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	   RAISERROR(@varMessage, 16, 1)
	End Catch

End	



go
dba.stagetodbo
go
