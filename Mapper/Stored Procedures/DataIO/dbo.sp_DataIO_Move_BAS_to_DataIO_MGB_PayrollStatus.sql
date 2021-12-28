Create Procedure stage.sp_DataIO_Move_BAS_to_DataIO_MGB_PayrollStatus ( 
	@intClientID int,
	@intJobID int,
	@intSystemID int,
	@intDirectionFlag int) 

As Begin

/****************************************************************** 
Purpose : This Proc will populate the DataIO table(s) for National Oilwell LTD Feed
 
Table(s): 
		DataIOTCSDemp 
		DataIOClaim 
		DataIOClaimPayment 
		DataIOClaimPaymentDetail 
		DataIOClaimantInfo 
		DataIOComponentPayee 
		DataIOIndividualAgreement 
		DataIOMember 
 
Inputs :	mapClientID
			mapJobID
			mapSystemID
			mapDirectionFlag

Returns : None

Authors : Séamus Cunningham 1/1/2021

History:

Notes:

*******************************************************************/
Declare @intError int
Declare @varMessage varchar(2000)
Declare @varSPName varchar(100)
Declare @varLogMsg varchar(255)
Declare @varClientGroupID varchar(20)
Declare @intJobRunLogID int
Declare @vcRegValue varchar(255)
Declare @ReportingDate DateTime

Select @varSPName = object_name(@@procid) 

Set Dateformat MDY

Begin Try

	/******************************************************************
	 Set Run Date
	*******************************************************************/
	Set @varLogMsg = 'Set Run Date'

	Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'JobRunDate', @vcRegValue Output

	If (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 
	Begin 
		Set @ReportingDate = getdate()
	End 
	Else 
	Begin 
		Set @ReportingDate = CONVERT(varchar(10), @vcRegValue, 101) 
	End 
	 
	Set @vcRegValue = NULL 
	 
	Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @ReportingDate, 106)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	/******************************************************************
	 Get JobRunLogID
	*******************************************************************/
	Set @varLogMsg = 'Get JobRunLogID'

	Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'CurrentJobRunLogID', @vcRegValue Output

	Set @intJobRunLogID = @vcRegValue

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@intJobRunLogID As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	/************************************************************************* 
	 Create Temp Table with ClaimIDs And ClaimantCustomerIDs 
	*************************************************************************/ 
	Set @varLogMsg = 'Create Temp Table with ClaimIDs And ClaimantCustomerIDs'

	Select Distinct
		IA.ClaimantCustomerID,
		IA.ClaimID,
		CP.ClaimPaymentID
	Into #t
	From basIndividualAgreement IA
	Inner Join basClaim C
		On	IA.ClaimID = C.ClaimID
		And IA.mapJobID = C.mapJobID
	Inner Join basClaimStatus CS
		On	IA.ClaimID = CS.ClaimID
		And IA.mapJobID = CS.mapJobID
	Inner Join carOCIBASClaimStatusMapping M
		On	M.BASEventCode = CS.ClaimStatusEventCode
		And M.BASTypeCode = CS.ClaimStatusTypeCode
		And M.BASReasonCode = CS.ClaimStatusReasonCode
	Inner Join mapJobBASPolicy P
		On	IA.PolicyID = P.basPolicyID
		And IA.mapJobID = P.mapJobID
	Left Join basClaimPayment CP
		On	IA.ClaimID = CP.ClaimID
		And IA.mapJobID = CP.mapJobID
	Where	IA.mapJobID = @intJobID
		And C.RowCreateDate >= IsNull(P.cpHistoricalDate, '1900-01-01')
		And M.OCIStatusReasOn Not In ('Marked Up In Error')
		And C.AdminAreaCode Not In ('LIF')

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Create Nonclustered Index IDX_t On #t (ClaimantCustomerID, ClaimID, ClaimPaymentID)

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	/************************************************************************* 
	 Move BAS data Into the DataIOClaimPayment table 
	*************************************************************************/ 
	Set @varLogMsg = 'Move BAS data Into the DataIOClaimPayment table' 

	Insert Into DataIOClaimPayment (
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
		@intJobID,								-- mapJobID, 
		@intJobRunLogID,						-- mapJobRunLogID, 
		@intDirectionFlag,						-- mapDirectionFlag, 
		@intSystemID,							-- mapSystemID, 
		@intClientID,							-- mapClientID, 
		NULL,									-- mapRecordType, 
		NULL,									-- mapActionCode, 
		NULL,									-- mapErrorCode, 
		NULL,									-- ClientGroupID, 
		NULL,									-- ClientKey, 
		Tmp.ClaimantCustomerID,					-- SubscriberID, 
		Tmp.ClaimantCustomerID,					-- MemberID, 
		C.ClaimID,								-- ClaimID, 
		C.ClaimPaymentID,						-- ClaimPaymentID, 
		C.BeginRowDate,							-- BeginRowDate, 
		C.EndRowDate,							-- EndRowDate, 
		C.ClaimPaymentRecordCreateTimestamp,	--ClaimPaymentRecordCreateTimestamp, 
		C.ServiceTypeCode,						-- ServiceTypeCode, 
		C.PaymentTypeCode,						-- PaymentTypeCode, 
		C.PaymentScheduleUserID,				-- PaymentScheduleUserID, 
		C.ApproverUserID,						-- ApproverUserID, 
		C.CompanyFundCode,						-- CompanyFundCode, 
		C.CompanyFundBankID,					-- CompanyFundBankID, 
		C.CompanyFundBankSequenceID,			-- CompanyFundBankSequenceID, 
		C.ClaimPaymentTransmissionMethodCode,	-- ClaimPaymentTransmissionMethodCode, 
		C.DirectDepositCode,					-- DirectDepositCode, 
		C.ClaimPaymentAmount,					-- ClaimPaymentAmount, 
		C.PayeeCustomerID,						-- PayeeCustomerID, 
		C.PayeeInternalSequenceID,				-- PayeeInternalSequenceID, 
		C.RoutingMethodCode,					-- RoutingMethodCode, 
		C.ReissueCode,							-- ReissueCode, 
		C.PaymentPeriodBeginDate,				-- PaymentPeriodBeginDate, 
		C.PaymentPeriodEndDate,					-- PaymentPeriodEndDate, 
		C.ClaimPaymentDisplayID,				-- ClaimPaymentDisplayID, 
		C.PolicyFICAMatchIndicatorCode,			-- PolicyFICAMatchIndicatorCode, 
		C.AlternateFundingTypeCode,				-- AlternateFundingTypeCode, 
		C.CheckDate,							-- CheckDate, 
		C.ExtractDate							-- ExtractDate, 
	From basClaimPayment C 
	Inner Join #t Tmp 
		On	C.ClaimID = Tmp.ClaimID 
		And C.ClaimPaymentID = Tmp.ClaimPaymentID 
	Where C.mapJobID = @intJobID 

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

	/************************************************************************* 
	 Move BAS data Into the DataIOClaim table 
	*************************************************************************/ 
	Set @varLogMsg = 'Move BAS data Into the DataIOClaim table' 
	 
	Insert Into DataIOClaim (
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
		@intJobID,							-- mapJobID, 
		@intJobRunLogID,							-- mapJobRunLogID, 
		@intDirectionFlag,							-- mapDirectionFlag, 
		@intSystemID,							-- mapSystemID, 
		@intClientID,							-- mapClientID, 
		NULL,							-- mapRecordType, 
		NULL,							-- mapActionCode, 
		NULL,							-- mapErrorCode, 
		NULL,							-- ClientGroupID, 
		NULL,							-- ClientKey, 
		Tmp.ClaimantCustomerID,							-- SubscriberID, 
		Tmp.ClaimantCustomerID,							-- MemberID, 
		C.ClaimID,							-- ClaimID, 
		C.BeginRowDate,							-- BeginRowDate, 
		C.EndRowDate,							-- EndRowDate, 
		C.RowCreateDate,							-- RowCreateDate, 
		C.UserCreateID,							-- UserCreateID, 
		C.UserUpdateID,							-- UserUpdateID, 
		C.ClaimantCustomerID,							-- ClaimantCustomerID, 
		C.UserID,							-- UserID, 
		C.AdminAreaCode,							-- AdminAreaCode, 
		C.UserGroupID,							-- UserGroupID, 
		C.ClaimReceiveDate,							-- ClaimReceiveDate, 
		C.EmployeeFormReceiveCode,							-- EmployeeFormReceiveCode, 
		C.EmployerFormReceiveCode,							-- EmployerFormReceiveCode, 
		C.MedicalInformationReceiveCode,							-- MedicalInformationReceiveCode, 
		C.ClaimSourceSystemCode,							-- ClaimSourceSystemCode, 
		C.SourceSystemClaimID,							-- SourceSystemClaimID, 
		C.UPCEmployeePolicyCode,							-- UPCEmployeePolicyCode, 
		C.ClaimLitigatiOn,							-- ClaimLitigation, 
		C.ClaimEditCode,							-- ClaimEditCode, 
		C.LastPaymentEndDate,							-- LastPaymentEndDate, 
		C.ClaimFileLocationCode,							-- ClaimFileLocationCode, 
		C.ClaimConversionDate,							-- ClaimConversionDate, 
		C.LeadDayQuantity,							-- LeadDayQuantity, 
		C.RecurrentClaimFICAComponentCode,							-- RecurrentClaimFICAComponentCode, 
		C.ClaimPhaseCode,							-- ClaimPhaseCode, 
		C.CashFlowPlusIndicatorCode,							-- CashFlowPlusIndicatorCode, 
		C.BuyoutIndicatorCode,							-- BuyoutIndicatorCode, 
		C.TakeoverClaimIndicatorCode,							-- TakeoverClaimIndicatorCode, 
		C.ClaimInformationCompleteDate,							-- ClaimInformationCompleteDate, 
		C.ClaimTypeCode,							-- ClaimTypeCode, 
		C.ClaimPaymentFrequencyCode,							-- ClaimPaymentFrequencyCode, 
		C.LifeClaimedAmount,							-- LifeClaimedAmount, 
		C.ADDClaimantAmount,							-- ADDClaimantAmount, 
		C.GroupUniversalLifeIndicatorCode,							-- GroupUniversalLifeIndicatorCode, 
		C.ReinsuranceIndicatorCode,							-- ReinsuranceIndicatorCode, 
		C.ExtractDate,							-- ExtractDate, 
		C.NavilinkIndicatorCode,							-- NavilinkIndicatorCode, 
		C.InsuringEntityCode,							-- InsuringEntityCode, 
		C.CCPPlatformIndicatorCode							-- CCPPlatformIndicatorCode, 
	From basClaim C 
	Inner Join #t Tmp On Tmp.ClaimID = C.ClaimID 
	Where C.mapJobId = @intJobID 

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

	/************************************************************************* 
	 Move BAS data Into the DataIOClaimantInfo table 
	*************************************************************************/ 
	Set @varLogMsg = 'Move BAS data Into the DataIOClaimantInfo table' 
	 
	Insert Into DataIOClaimantInfo (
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
		@intJobID,							-- mapJobID, 
		@intJobRunLogID,							-- mapJobRunLogID, 
		@intDirectionFlag,							-- mapDirectionFlag, 
		@intSystemID,							-- mapSystemID, 
		@intClientID,							-- mapClientID, 
		NULL,							-- mapRecordType, 
		NULL,							-- mapActionCode, 
		NULL,							-- mapErrorCode, 
		NULL,							-- ClientGroupID, 
		NULL,							-- ClientKey, 
		Tmp.ClaimantCustomerID,							-- SubscriberID, 
		Tmp.ClaimantCustomerID,							-- MemberID, 
		C.ClaimID,							-- ClaimID, 
		C.BeginRowDate,							-- BeginRowDate, 
		C.EndRowDate,							-- EndRowDate, 
		C.UserCreateID,							-- UserCreateID, 
		C.ClaimantCustomerID,							-- ClaimantCustomerID, 
		C.ClaimantInsuredRelationshipTypeCode,							-- ClaimantInsuredRelationshipTypeCode, 
		C.DisabilityEventCode,							-- DisabilityEventCode, 
		C.OccupationRelatedCode,							-- OccupationRelatedCode, 
		C.PrimaryDiagnosisCode,							-- PrimaryDiagnosisCode, 
		C.SecondaryDiagnosisCode,							-- SecondaryDiagnosisCode, 
		C.DisabilityBeginDate,							-- DisabilityBeginDate, 
		C.ClaimResolutionExpectedDate,							-- ClaimResolutionExpectedDate, 
		C.FirstTreatmentDate,							-- FirstTreatmentDate, 
		C.FirstHospitalizationBeginDate,							-- FirstHospitalizationBeginDate, 
		C.ActualMaternityDeliveryDate,							-- ActualMaternityDeliveryDate, 
		C.DisabilityCertifyEndDate,							-- DisabilityCertifyEndDate, 
		C.BASOccupationCode,							-- BASOccupationCode, 
		C.JobTitleText,							-- JobTitleText, 
		C.WorkLevelCode,							-- WorkLevelCode, 
		C.ParttimeRTWDate,							-- ParttimeRTWDate, 
		C.LastWorkDate,							-- LastWorkDate, 
		C.FulltimeRTWDate,							-- FulltimeRTWDate, 
		C.LossDate,							-- LossDate, 
		C.EventCauseCode,							-- EventCauseCode, 
		C.CatastrophicEventCode,							-- CatastrophicEventCode, 
		C.StudentIndicatorCode,							-- StudentIndicatorCode, 
		C.HandicappedIndicatorCode,							-- HandicappedIndicatorCode, 
		C.ExtractDate							-- ExtractDate, 
	From basClaimantInfo C 
	Inner Join #t Tmp On C.ClaimID = Tmp.ClaimID 
	Where C.mapJobID = @intJobID 
	 
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

	/************************************************************************* 
	 Move BAS data Into the DataIOClaimPaymentDetail table 
	*************************************************************************/ 
	Set @varLogMsg = 'Move BAS data Into the DataIOClaimPaymentDetail table' 

	Insert Into DataIOClaimPaymentDetail (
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
	Select Distinct @intJobID,							-- mapJobID, 
		@intJobRunLogID,							-- mapJobRunLogID, 
		@intDirectionFlag,							-- mapDirectionFlag, 
		@intSystemID,							-- mapSystemID, 
		@intClientID,							-- mapClientID, 
		NULL,							-- mapRecordType, 
		NULL,							-- mapActionCode, 
		NULL,							-- mapErrorCode, 
		NULL,							-- ClientGroupID, 
		NULL,							-- ClientKey, 
		Tmp.ClaimantCustomerID,							-- SubscriberID, 
		Tmp.ClaimantCustomerID,							-- MemberID, 
		C.ClaimID,							-- ClaimID, 
		C.ClaimPaymentID,							-- ClaimPaymentID, 
		C.BeginRowDate,							-- BeginRowDate, 
		C.EndRowDate,							-- EndRowDate, 
		C.ComponentCode,							-- ComponentCode, 
		C.BeginDate,							-- BeginDate, 
		C.SecondaryJurisdictionCode,							-- SecondaryJurisdictionCode, 
		C.SecondaryJurisdictionTypeCode,							-- SecondaryJurisdictionTypeCode, 
		C.EndDate,							-- EndDate, 
		C.ComponentAmount,							-- ComponentAmount, 
		C.AdviSetoPayServiceBenefitPercent,							-- AdviSetoPayServiceBenefitPercent, 
		C.EOBTextID,							-- EOBTextID, 
		C.ExtractDate							-- ExtractDate, 
	From basClaimPaymentDetail C 
	Inner Join #t Tmp
		On	C.ClaimID = Tmp.ClaimID 
		And C.ClaimPaymentID = Tmp.ClaimPaymentID 
	Where C.mapJobID = @intJobID 

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

	/*************************************************************************
	 Move BAS data into the DataIOClaimPaymentStatus table
	*************************************************************************/ 
	Set @varLogMsg = 'Move BAS data into the DataIOClaimPaymentStatus table'

	Insert Into DataIOClaimPaymentStatus (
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
	SELECT DISTINCT
		@intJobID,								-- [mapJobID]
		@intJobRunLogID,						-- [mapJobRunLogID]
		@intDirectionFlag,						-- [mapDirectionFlag]
		@intSystemID,							-- [mapSystemID]
		@intClientID,							-- [mapClientID]
		NULL,									-- [mapRecordType]
		NULL,									-- [mapActionCode]
		NULL,									-- [mapErrorCode]
		NULL,									-- [ClientGroupID]
		NULL,									-- [ClientKey]
		Tmp.ClaimantCustomerID,					-- [SubscriberID]
		Tmp.ClaimantCustomerID,					-- [MemberID]	
		C.ClaimID,								-- [ClaimID]
		C.ClaimPaymentID,						-- [ClaimPaymentID]
		C.PaymentStatusRecordCreateTimestamp,	-- [PaymentStatusRecordCreateTimestamp]
		C.BeginRowDate,							-- [BeginRowDate]
		C.EndRowDate,							-- [EndRowDate]
		C.UserCreateID,							-- [UserCreateID]
		C.ClaimPaymentStatusCode,           	-- [ClaimPaymentStatusCode]
		C.SourceModuleID,                   	-- [SourceModuleID]
		C.BatchCycleDate,                   	-- [BatchCycleDate]
		C.ExtractDate	                      	-- [ExtractDate]
	From basClaimPaymentStatus C
	Inner Join #t Tmp
		On	C.ClaimID = Tmp.ClaimID
		And	C.ClaimPaymentID = Tmp.ClaimPaymentID
	Where	C.mapJobID = @intJobID
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

	/************************************************************************* 
	 Move BAS data Into the DataIOMember table 
	*************************************************************************/ 
	Insert Into DataIOMember (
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
		DepEndentOrder, 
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
		GEnderCode, 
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
		@intJobID,							-- mapJobID, 
		@intJobRunLogID,							-- mapJobRunLogID, 
		@intDirectionFlag,							-- mapDirectionFlag, 
		@intSystemID,							-- mapSystemID, 
		@intClientID,							-- mapClientID, 
		'ME',							-- mapRecordType, 
		NULL,							-- mapActionCode, 
		NULL,							-- mapErrorCode, 
		NULL,							-- ClientGroupID, 
		NULL,							-- ClientKey, 
		Individual.CustomerID,							-- SubscriberID, 
		Individual.CustomerID,							-- MemberID, 
		NULL,							-- MemberGUID, 
		0,							-- TestFlag, 
		'E',							-- RelationCode, 
		TaxPayer.TaxPayerID,							-- SSN, 
		NULL,							-- DepEndentOrder, 
		NULL,							-- BeneficiaryCode, 
		NULL,							-- VerificationFlag, 
		NULL,							-- VerificationEffectiveDate, 
		NULL,							-- EmploymentStatusCode, 
		NULL,							-- EmploymentStatusEffectiveDate, 
		NULL,							-- MemberStatusCode, 
		NULL,							-- MemberStatusEffectiveDate, 
		NULL,							-- ClassCode, 
		NULL,							-- ClassEffectiveDate, 
		NULL,							-- LocationCode, 
		NULL,							-- LocationEffectiveDate, 
		NULL,							-- DepartmentCode, 
		NULL,							-- DepartmentEffectiveDate, 
		NULL,							-- JobTitleCode, 
		NULL,							-- JobTitleEffectiveDate, 
		NULL,							-- OccupationCode, 
		NULL,							-- HoursWorkedPerWeek, 
		NULL,							-- PayCycleCode, 
		NULL,							-- PayStatusCode, 
		NULL,							-- PayCheckFreq, 
		Individual.BirthDate,							-- BirthDate, 
		NULL,							-- BirthState, 
		NULL,							-- HireDate, 
		NULL,							-- RehireDate, 
		NULL,							-- AdjustedHireDate, 
		NULL,							-- TerminationDate, 
		NULL,							-- RetirementDate, 
		NULL,							-- LOABeginDate, 
		NULL,							-- LOAEndDate, 
		NULL,							-- LOAStatusCode, 
		NULL,							-- LOAPayStatusCode, 
		NULL,							-- LTDBeginDate, 
		NULL,							-- LTDEndDate, 
		Individual.DeathDate,							-- DeathDate, 
		NULL,							-- DisabledFlag, 
		NULL,							-- LoginUserName, 
		NULL,							-- LoginPassword, 
		Individual.GEnderCode,							-- GEnderCode, 
		NULL,							-- MaritalStatusCode, 
		IName.PrefixCode,							-- NamePrefix, 
		IName.FirstName,							-- NameFirst, 
		IName.MiddleName,							-- NameMiddle, 
		IName.LastName,							-- NameLast, 
		IName.SuffixText,							-- NameSuffix, 
		IAddress.FirstLineAddress,							-- Address1, 
		IAddress.SecondLineAddress,							-- Address2, 
		IAddress.CityName,							-- City, 
		IAddress.SecondaryJurisdictionCode,							-- State, 
		IAddress.PostalCode,							-- Zip, 
		IAddress.CountyCode,							-- County, 
		NULL,							-- Country, 
		NULL,							-- AddressEffectiveDate, 
		NULL,							-- OverrideEligibilityFlag, 
		NULL,							-- OverrideZip, 
		NULL,							-- OverrideState, 
		NULL,							-- HomePhone, 
		NULL,							-- CellPhone, 
		NULL,							-- WorkPhone, 
		NULL,							-- WorkPhoneExt, 
		NULL,							-- Fax, 
		NULL							-- Email, 
	From basIndividual Individual 
	Inner Join basIndividualName IName 
		On	Individual.CustomerID = IName.CustomerID 
		And Individual.mapJobId = IName.mapJobId 
	Inner Join basIndividualAddress IAddress 
		On	Individual.CustomerID = IAddress.CustomerID 
		And Individual.mapJobId = IAddress.mapJobId 
	Inner Join basTaxPayerID TaxPayer 
		On	Individual.CustomerID = TaxPayer.CustomerID 
		And Individual.mapJobId = TaxPayer.mapJobId 
	 Where 
			Individual.mapJobID = @intJobID 
		And IAddress.LocationStatusCode='PMN' 

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

	/************************************************************************* 
	 Move BAS data Into the DataIOComponentPayee table 
	*************************************************************************/ 
	Set @varLogMsg = 'Move BAS data Into the DataIOComponentPayee table' 
	 
	Insert Into DataIOComponentPayee (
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
		PaymentTypeCode, 
		ComponentCode, 
		BeginDate, 
		SecondaryJurisdictionCode, 
		PayeeCustomerID, 
		PayeeInternalSequenceID, 
		PayeeRecordCreateTimestamp, 
		AssignorCustomerID, 
		AssignorInternalSequenceID, 
		BeginRowDate, 
		EndRowDate, 
		SecondaryJurisdictionTypeCode, 
		EndDate, 
		RowCreateDate, 
		UserCreateID, 
		UserUpdateID, 
		ComponentAmount, 
		ServiceTypeCode, 
		AdvicetoPayServiceBenefitPercent, 
		BatchProcessCode, 
		PayeeCurrentStatusCode, 
		DeleteDate, 
		ExtractDate) 
	Select Distinct
		@intJobID,							-- mapJobID, 
		@intJobRunLogID,							-- mapJobRunLogID, 
		@intDirectionFlag,							-- mapDirectionFlag, 
		@intSystemID,							-- mapSystemID, 
		@intClientID,							-- mapClientID, 
		NULL,							-- mapRecordType, 
		NULL,							-- mapActionCode, 
		NULL,							-- mapErrorCode, 
		NULL,							-- ClientGroupID, 
		NULL,							-- ClientKey, 
		Tmp.ClaimantCustomerID,							-- SubscriberID, 
		Tmp.ClaimantCustomerID,							-- MemberID, 
		C.ClaimID,							-- ClaimID, 
		C.PaymentTypeCode,							-- PaymentTypeCode, 
		C.ComponentCode,							-- ComponentCode, 
		C.BeginDate,							-- BeginDate, 
		C.SecondaryJurisdictionCode,							-- SecondaryJurisdictionCode, 
		C.PayeeCustomerID,							-- PayeeCustomerID, 
		C.PayeeInternalSequenceID,							-- PayeeInternalSequenceID, 
		C.PayeeRecordCreateTimestamp,							-- PayeeRecordCreateTimestamp, 
		C.AssignorCustomerID,							-- AssignorCustomerID, 
		C.AssignorInternalSequenceID,							-- AssignorInternalSequenceID, 
		C.BeginRowDate,							-- BeginRowDate, 
		C.EndRowDate,							-- EndRowDate, 
		C.SecondaryJurisdictionTypeCode,							-- SecondaryJurisdictionTypeCode, 
		C.EndDate,							-- EndDate, 
		C.RowCreateDate,							-- RowCreateDate, 
		C.UserCreateID,							-- UserCreateID, 
		C.UserUpdateID,							-- UserUpdateID, 
		C.ComponentAmount,							-- ComponentAmount, 
		C.ServiceTypeCode,							-- ServiceTypeCode, 
		C.AdvicetoPayServiceBenefitPercent,							-- AdvicetoPayServiceBenefitPercent, 
		C.BatchProcessCode,							-- BatchProcessCode, 
		C.PayeeCurrentStatusCode,							-- PayeeCurrentStatusCode, 
		C.DeleteDate,							-- DeleteDate, 
		C.ExtractDate							-- ExtractDate, 
	From basComponentPayee C 
	Inner Join #t Tmp On C.ClaimID = Tmp.ClaimID 
	Where C.mapJobID = @intJobID 
	 
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

	/************************************************************************* 
	 Move BAS data Into the DataIOIndividualAgreement table 
	*************************************************************************/ 
	Set @varLogMsg = 'Move BAS data Into the DataIOIndividualAgreement table' 
	 
	Insert Into DataIOIndividualAgreement (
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
		@intJobID,							-- mapJobID, 
		@intJobRunLogID,							-- mapJobRunLogID, 
		@intDirectionFlag,							-- mapDirectionFlag, 
		@intSystemID,							-- mapSystemID, 
		@intClientID,							-- mapClientID, 
		NULL,							-- mapRecordType, 
		NULL,							-- mapActionCode, 
		NULL,							-- mapErrorCode, 
		NULL,							-- ClientGroupID, 
		NULL,							-- ClientKey, 
		I.ClaimantCustomerID,							-- SubscriberID, 
		I.ClaimantCustomerID,							-- MemberID, 
		I.ClaimID,							-- ClaimID, 
		I.BeginRowDate,							-- BeginRowDate, 
		I.EndRowDate,							-- EndRowDate, 
		I.RowCreateDate,							-- RowCreateDate, 
		I.AdministrationAreaCode,							-- AdministrationAreaCode, 
		I.UserCreateID,							-- UserCreateID, 
		I.UserUpdateID,							-- UserUpdateID, 
		I.InvalidReasonCode,							-- InvalidReasonCode, 
		I.ClaimantCustomerID,							-- ClaimantCustomerID, 
		I.IndividualCoverageSelectionDate,							-- IndividualCoverageSelectionDate, 
		I.PolicyAutomatedSystemCode,							-- PolicyAutomatedSystemCode, 
		I.CoverageAutomatedSystemCode,							-- CoverageAutomatedSystemCode, 
		I.IndividualCoverageEffectiveDate,							-- IndividualCoverageEffectiveDate, 
		I.PolicyID,							-- PolicyID, 
		I.DivisionID,							-- DivisionID, 
		I.TemporaryInsuranceIndicatorCode,							-- TemporaryInsuranceIndicatorCode, 
		I.AntiSelectionIndicatorCode,							-- AntiSelectionIndicatorCode, 
		I.IndividualCoverageTerminationDate,							-- IndividualCoverageTerminationDate, 
		I.ReportLocationCustomerID,							-- ReportLocationCustomerID, 
		I.ReportLocationInternalSequenceID,							-- ReportLocationInternalSequenceID, 
		I.ReportGroupID,							-- ReportGroupID, 
		I.PayGroupID,							-- PayGroupID, 
		I.CCPBillControlIdentifier,							-- CCPBillControlIdentifier, 
		I.CCPSectionNumberIdentifier,							-- CCPSectionNumberIdentifier, 
		I.CCPIndividualAgreementIdentifier,							-- CCPIndividualAgreementIdentifier, 
		I.CCPPortabilityIndicator,							-- CCPPortabilityIndicator, 
		I.D_RNS,							-- D_RNS, 
		I.ExtractDate							-- ExtractDate, 
	From basIndividualAgreement I 
	Inner Join #t Tmp 
		On	I.ClaimID = Tmp.ClaimID 
		And I.ClaimantCustomerID = Tmp.ClaimantCustomerID 
	Where I.mapJobId = @intJobID 
		And DATEADD(dd, DATEDIFF(dd, 0, I.BeginRowDate), 0) <= @ReportingDate And I.EndRowDate >= @ReportingDate

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

	/*************************************************************************  
	 Move BAS data into the DataIOIndividualPlan table  
	*************************************************************************/   
		Set @varLogMsg = 'Move BAS data into the DataIOIndividualPlan table'  

		Insert Into DataIOIndividualPlan (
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
		Select
			@intJobID,								-- mapJobID  
			@intJobRunLogID,						-- mapJobRunLogID  
			@intDirectionFlag,						-- mapDirectionFlag  
			@intSystemID,							-- mapSystemID  
			@intClientID,							-- mapClientID  
			NULL,									-- mapRecordType  
			NULL,									-- mapActionCode  
			NULL,									-- mapErrorCode  
			NULL,									-- ClientGroupID  
			NULL,									-- ClientKey  
			IA.ClaimantCustomerID,					-- SubscriberID  
			IA.ClaimantCustomerID,					-- MemberID  
			I.ClaimID,								-- ClaimID  
			I.PlanID,								-- PlanID  
			I.BeginRowDate,							-- BeginRowDate  
			I.EndRowDate,							-- EndRowDate  
			I.RowCreateDate,						-- RowCreateDate  
			I.AgreementID,							-- AgreementID  
			I.PackageID,							-- PackageID  
			I.ProductID,							-- ProductID  
			I.ProductEligibilityGroupID,			-- ProductEligibilityGroupID  
			I.EligibilityGroupLabelCode,			-- EligibilityGroupLabelCode  
			I.ChoiceID,								-- ChoiceID  
			I.PlanLevelCode,						-- PlanLevelCode  
			I.UserCreateID,							-- UserCreateID  
			I.UserUpdateID,							-- UserUpdateID  
			I.InvalidReasonCode,					-- InvalidReasonCode  
			I.ExtractDate							-- ExtractDate   
		From basIndividualPlan I  
		Inner Join basIndividualAgreement IA  
			On	I.ClaimID = IA.ClaimID  
			And	I.mapJobID = IA.mapJobID  
		Where
			I.mapJobId = @intJobID  

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR   

		/************************************************************************* 
		 Move BAS data Into the DataIOClaimStatus table 
		*************************************************************************/ 
		Set @varLogMsg = 'Move BAS data Into the DataIOClaimStatus table' 
 
		Insert Into DataIOClaimStatus (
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
		Select
			@intJobID,					-- mapJobID 
			@intJobRunLogID,			-- mapJobRunLogID 
			@intDirectionFlag,			-- mapDirectionFlag 
			@intSystemID,				-- mapSystemID 
			@intClientID,				-- mapClientID 
			Null,						-- mapRecordType 
			Null,						-- mapActionCode 
			Null,						-- mapErrorCode 
			Null,						-- ClientGroupID 
			Null,						-- ClientKey 
			I.ClaimantCustomerID,		-- SubscriberID 
			I.ClaimantCustomerID,		-- MemberID 
			C.ClaimID,					-- ClaimID 
			C.BeginRowDate,				-- BeginRowDate 
			C.EndRowDate,				-- EndRowDate 
			C.RowCreateDate,			-- RowCreateDate 
			C.UserCreateID,				-- UserCreateID 
			C.UserUpdateID,				-- UserUpdateID 
			C.UserGroupID,				-- UserGroupID 
			C.ClaimStatusEventCode,		-- ClaimStatusEventCode 
			C.ClaimStatusTypeCode,		-- ClaimStatusTypeCode 
			C.ClaimStatusReasonCode,	-- ClaimStatusReasonCode 
			C.ClaimStatusEffectiveDate,	-- ClaimStatusEffectiveDate 
			C.ExtractDate				-- ExtractDate 
		From basClaimStatus C 
		Inner Join basIndividualAgreement I 
			On	C.ClaimID = I.ClaimID 
			And C.mapJobID = I.mapJobID 
		Where	C.mapJobId = @intJobID 
 
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR   

		/*************************************************************************
		Move BAS data into the DataIOSTDClaimCoverage table
		*************************************************************************/ 

		SET  @varLogMsg = 'Move BAS data into the DataIOSTDClaimCoverage table'

		INSERT INTO	DataIOSTDClaimCoverage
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
		SELECT DISTINCT	 @intJobID						-- [mapJobID]
				,@intJobRunLogID						-- [mapJobRunLogID]
				,@intDirectionFlag						-- [mapDirectionFlag]
				,@intSystemID							-- [mapSystemID]
				,@intClientID							-- [mapClientID]
				,NULL									-- [mapRecordType]
				,NULL									-- [mapActionCode]
				,NULL									-- [mapErrorCode]
				,NULL									-- [ClientGroupID]
				,NULL									-- [ClientKey]
				,Tmp.ClaimantCustomerID					-- [SubscriberID]
				,Tmp.ClaimantCustomerID					-- [MemberID]	
		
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
				,C.EmployeeAlterTaxContributionPercent	-- [EmployeeAlterTaxContributionPercent]
				,C.EmployeeAlterTaxOverrideCode     	-- [EmployeeAlterTaxOverrideCode]
				,C.PlanEliminationQuantity          	-- [PlanEliminationQuantity]
				,C.PlanEliminationModeCode          	-- [PlanEliminationModeCode]
				,C.PlanEliminationPeriodEndDate     	-- [PlanEliminationPeriodEndDate]
				,C.DurationBasisCode                	-- [DurationBasisCode]
				,C.PlanMaximumDurationQuantity      	-- [PlanMaximumDurationQuantity]
				,C.PlanMaximumDurationModeCode      	-- [PlanMaximumDurationModeCode]
				,C.PlanMaximumDurationDate          	-- [PlanMaximumDurationDate]
				,C.PlanBasicBenefitAmount           	-- [PlanBasicBenefitAmount]
				,C.PlanMinimumBenefitAmount         	-- [PlanMinimumBenefitAmount]
				,C.UserEliminationDayQuantity       	-- [UserEliminationDayQuantity]
				,C.UserEliminationPeriodEndDate     	-- [UserEliminationPeriodEndDate]
				,C.UserMaximumDurationQuantity      	-- [UserMaximumDurationQuantity]
				,C.UserMaximumDurationModeCode      	-- [UserMaximumDurationModeCode]
				,C.UserMaximumDurationDayQuantity   	-- [UserMaximumDurationDayQuantity]
				,C.UserMaximumDurationDate          	-- [UserMaximumDurationDate]
				,C.CGFSBenefitPercent               	-- [CGFSBenefitPercent]
				,C.WorkWeekQuantity                 	-- [WorkWeekQuantity]
				,C.MonthlyBasisCode                 	-- [MonthlyBasisCode]
				,C.ClaimPayFrequencyCode            	-- [ClaimPayFrequencyCode]
				,C.ExtractDate                      	-- [ExtractDate]
		FROM basSTDClaimCoverage C
			INNER JOIN #t Tmp
				ON C.ClaimID = Tmp.ClaimID
				AND C.ClaimantCustomerID = Tmp.ClaimantCustomerID
		WHERE C.mapJobId = @intJobID		

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************  
		 Move BAS data Into the DataIOLTDClaimCoverage table  
		*************************************************************************/   
		Set @varLogMsg = 'Move BAS data Into the DataIOLTDClaimCoverage table'

		Insert Into DataIOLTDClaimCoverage (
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
			@intJobID,											-- mapJobID
			@intJobRunLogID,									-- mapJobRunLogID
			@intDirectionFlag,									-- mapDirectionFlag
			@intSystemID,										-- mapSystemID
			@intClientID,										-- mapClientID
			Null,												-- mapRecordType
			Null,												-- mapActionCode
			Null,												-- mapErrorCode
			Null,												-- ClientGroupID
			Null,												-- ClientKey
			C.ClaimantCustomerID,								-- SubscriberID
			C.ClaimantCustomerID,								-- MemberID
			C.ClaimID,											-- ClaimID
			C.BeginRowDate,										-- BeginRowDate
			C.EndRowDate,										-- EndRowDate
			C.RowCreateDate,									-- RowCreateDate
			C.UserCreateID,										-- UserCreateID
			C.UserUpdateID,										-- UserUpdateID
			C.InvalidReasonCode,								-- InvalidReasonCode
			C.ClaimantCustomerID,								-- ClaimantCustomerID
			C.PlanEarningsAmount,								-- PlanEarningsAmount
			C.EarningsFrequencyModeCode,						-- EarningsFrequencyModeCode
			C.RetirementPriorYearContributionAmount,			-- RetirementPriorYearContributionAmount
			C.EmployeeAlterTaxContributionPercent,				-- EmployeeAlterTaxContributionPercent
			C.EmployeeAlterTaxOverrideCode,						-- EmployeeAlterTaxOverrideCode
			C.PlanEliminationQuantity,							-- PlanEliminationQuantity
			C.PlanEliminationModeCode,							-- PlanEliminationModeCode
			C.PlanEliminationPeriodEndDate,						-- PlanEliminationPeriodEndDate
			C.PlanDefinitionDisabilityTransitionDate,			-- PlanDefinitionDisabilityTransitionDate
			C.PlanMaximumDurationQuantity,						-- PlanMaximumDurationQuantity
			C.PlanMaximumDurationModeCode,						-- PlanMaximumDurationModeCode
			C.PlanMaximumDurationDate,							-- PlanMaximumDurationDate
			C.DurationBasisCode,								-- DurationBasisCode
			C.MonthEndAdjustmentCode,							-- MonthEndAdjustmentCode
			C.InterimPlanDurationDate,							-- InterimPlanDurationDate
			C.PlanBasicBenefitAmount,							-- PlanBasicBenefitAmount
			C.PlanMinimumBenefitAmount,							-- PlanMinimumBenefitAmount
			C.PlanPensionBenefitAmount,							-- PlanPensionBenefitAmount
			C.RiderTypeCode,									-- RiderTypeCode
			C.UserMaximumDurationModeCode,						-- UserMaximumDurationModeCode
			C.UserEliminationDayQuantity,						-- UserEliminationDayQuantity
			C.UserEliminationPeriodEndDate,						-- UserEliminationPeriodEndDate
			C.UserDefinitionDisabilityTransitionDate,			-- UserDefinitionDisabilityTransitionDate
			C.UserMaximumDurationQuantity,						-- UserMaximumDurationQuantity
			C.UserMaximumDurationDayQuantity,					-- UserMaximumDurationDayQuantity
			C.UserMaximumDurationDate,							-- UserMaximumDurationDate
			C.CGFSBenefitPercent,								-- CGFSBenefitPercent
			C.WorkWeekQuantity,									-- WorkWeekQuantity
			C.MonthlyBasisCode,									-- MonthlyBasisCode
			C.ClaimPayFrequencyCode,							-- ClaimPayFrequencyCode
			C.PlanDurationRemainderQuantity,					-- PlanDurationRemainderQuantity
			C.PlanDurationRemainderModeCode,					-- PlanDurationRemainderModeCode
			C.ExtractDate										-- ExtractDate
		From basLTDClaimCoverage C
		Where C.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		 Move BAS data into the DataIOPolicyDivision table
		*************************************************************************/
		Set @varLogMsg = 'Move BAS data into the DataIOPolicyDivision table'

		Insert Into DataIOPolicyDivision (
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
				@intJobID,																-- mapJobID
				@intJobRunLogID,														-- mapJobRunLogID
				@intDirectionFlag,														-- mapDirectionFlag
				@intSystemID,															-- mapSystemID
				@intClientID,															-- mapClientID
				NULL,																	-- mapRecordType
				NULL,																	-- mapActionCode
				NULL,																	-- mapErrorCode
				NULL,																	-- ClientGroupID
				NULL,																	-- ClientKey
				P.PolicyDivisionKey,													-- PolicyDivisionKey
				P.PolicyID,																-- PolicyID
				P.DivisionID,															-- DivisionID
				P.BeginRowDate,															-- BeginRowDate
				P.EndRowDate,															-- EndRowDate
				P.DivisionEffectiveDate,												-- DivisionEffectiveDate
				P.DivisionTerminationDate,												-- DivisionTerminationDate
				P.DivisionTerminationReportedDate,										-- DivisionTerminationReportedDate
				P.DivisionTerminationReasonCode,										-- DivisionTerminationReasonCode
				P.CompanyBlockCode,														-- CompanyBlockCode
				P.ServiceOfficeCode,													-- ServiceOfficeCode
				P.SICCode,																-- SICCode
				P.StatisticalLocationJurisdictionCode,									-- StatisticalLocationJurisdictionCode
				P.UnumCompanyCode,														-- UnumCompanyCode
				P.FirstDivisionName,													-- FirstDivisionName
				P.SecondDivisionName,													-- SecondDivisionName
				P.DivisionName,															-- DivisionName
				P.DivisionBillingCityName,												-- DivisionBillingCityName
				P.DivisionBillingJurisdictionCode,										-- DivisionBillingJurisdictionCode
				P.DivisionBillingCountryName,											-- DivisionBillingCountryName
				P.DivisionBillingPostalCode,											-- DivisionBillingPostalCode
				P.DivisionTypeCode,														-- DivisionTypeCode
				P.DivisionBillingAdministrationCode,									-- DivisionBillingAdministrationCode
				P.InternetBillingIdentifier,											-- InternetBillingIdentifier
				P.CollectionsCode,														-- CollectionsCode
				P.SentToCollectionsDate,												-- SentToCollectionsDate
				P.BillsPerYear,															-- BillsPerYear
				P.PayrollBasisCode,														-- PayrollBasisCode
				P.DividendOptionCode,													-- DividendOptionCode
				P.UnumBuyoutCode,														-- UnumBuyoutCode
				P.IndividualDisabilityLTDPackageCode,									-- IndividualDisabilityLTDPackageCode
				P.IndividualDisabilityLTDSalesCode,										-- IndividualDisabilityLTDSalesCode
				P.ServiceUnitCode,														-- ServiceUnitCode
				P.CustomerServiceRequestorCode,											-- CustomerServiceRequestorCode
				P.ClaimOfficeCode,														-- ClaimOfficeCode
				P.FirstInsuranceSubtypeCode,											-- FirstInsuranceSubtypeCode
				P.SecondInsuranceSubtypeCode,											-- SecondInsuranceSubtypeCode
				P.CountrySegmentCode,													-- CountrySegmentCode
				P.BlueCollarPercent,													-- BlueCollarPercent
				P.GracePeriodQuantity,													-- GracePeriodQuantity
				P.DivisionRowSourceName,												-- DivisionRowSourceName
				P.AuditKey																-- AuditKey
		From edmPolicyDivision P
		Inner Join DataIOIndividualAgreement IA
			On	P.PolicyID = IA.PolicyID
			And	P.DivisionID = IA.DivisionID
			And	P.mapJobID = IA.mapJobID
		Where	P.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		 Move BAS data into the DataIOInsuredClaimInfo table
		*************************************************************************/ 
		Set @varLogMsg = 'Move BAS data into the DataIOInsuredClaimInfo table'

		Insert Into DataIOInsuredClaimInfo (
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
				@intJobID,								-- [mapJobID]
				@intJobRunLogID,						-- [mapJobRunLogID]
				@intDirectionFlag,						-- [mapDirectionFlag]
				@intSystemID,							-- [mapSystemID]
				@intClientID,							-- [mapClientID]
				NULL,									-- [mapRecordType]
				NULL,									-- [mapActionCode]
				NULL,									-- [mapErrorCode]
				NULL,									-- [ClientGroupID]
				NULL,									-- [ClientKey]
				Tmp.ClaimantCustomerID,					-- [SubscriberID]
				Tmp.ClaimantCustomerID,					-- [MemberID]	
				I.ClaimID,                          	-- [ClaimID]
				I.BeginRowDate,                     	-- [BeginRowDate]
				I.EndRowDate,				          	-- [EndRowDate]
				I.EmployeeCustomerID	,              	-- [EmployeeCustomerID]
				I.EmployeeHireDate,				       	-- [EmployeeHireDate]
				I.RetireeIndicatorCode,             	-- [RetireeIndicatorCode]
				I.EmployeeID,						   	-- [EmployeeID]
				I.RowCreateDate,                    	-- [RowCreateDate]
				I.UserCreateID,                     	-- [UserCreateID]
				I.UserUpdateID,                     	-- [UserUpdateID]
				I.ExtractDate					     	-- [ExtractDate]
		From basInsuredClaimInfo I
		Inner Join #t Tmp
			On	I.ClaimID = Tmp.ClaimID		
		Where	I.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

	/************************************************************************* 
	Move Record 8 data into the dwMapRecord8 table 
	*************************************************************************/ 
	Declare @CustomerIdentifier Int

	Set @varLogMsg = 'Move BAS data into the dwMapRecord8 table' 

	Select @CustomerIdentifier = SourceExternalID
	From mapEmployers me
	Inner Join mapJobs mj
		On me.mapEmployersID = mj.mapEmployersID
	Where mj.mapJobsID = @intJobID
	 
	Insert Into dwMapRecord8 (
		mapDataChangeDate, 
		mapJobID, 
		mapJobRunLogID, 
		mapDirectionFlag, 
		mapSystemID, 
		mapClientID, 
		mapRecordType, 
		mapActionCode, 
		mapErrorCode, 
		CustomerIdentifier, 
		EmployeeIdentifier, 
		CompanyCode, 
		RowBeginDate, 
		RowBeginTime, 
		AccountingCode, 
		AccountingDescriptionText, 
		AverageMICPEarningsAmount, 
		BillingPropertyIdentifier, 
		ChoiceCode, 
		CommissionIndicator, 
		ComponentCode, 
		CostCenterCode, 
		DepartmentCode, 
		DepartmentLocationText, 
		DivisionIdentifier, 
		DivisionName, 
		EmployeeTypeCode, 
		EthnicGroupCode, 
		FullTimePartTimeCode, 
		FunctionalAreaDescriptionText, 
		GradeCode, 
		GrossBenefitAmount, 
		HighestEducationLevelCode, 
		HumanResourcesGeographicLocationCode, 
		HumanResourcesRepName, 
		LastIncreaseDate, 
		LobIdentifier, 
		LocationCode, 
		ManagerElectronicAddressText, 
		ManagerIdentifier, 
		ManagerName, 
		ManagerPhoneNumberText, 
		NetPayableAmount, 
		OccupationCode, 
		OrganizationGroupIdentifier, 
		PayFrequencyCode, 
		PayGroupIdentifier, 
		PhoneNumberText, 
		PayrollEmployeeIdentifier, 
		PlanCode, 
		PositionEntryCode, 
		ProfessionalExperienceDate, 
		SectorCode, 
		SubscriberIdentifier, 
		SupervisorIdentifier, 
		TaxLocationDescriptionText, 
		TerminationCode, 
		TerminationDescriptionText, 
		WagePeriodIdentifier, 
		WageRate, 
		WalkerFunctionalAreaAddress, 
		WBSCode, 
		WorkersCompensationLocationCode, 
		DepartmentDescriptionText, 
		DivisionCode, 
		JobCode, 
		JobDescriptionText, 
		WarehouseActionCode, 
		WarehouseCurrentRowIndicator, 
		WarehouseLoadTimestamp, 
		AccidentStateCode, 
		CaseNumberIdentifier, 
		DiagnosisConditionDescriptionText, 
		ElectronicAddressText, 
		FacilityCode, 
		FaxNumberText, 
		FirstOfficeVisitDate, 
		HomePhoneNumberText, 
		LastHireDate, 
		LastWorkedDate, 
		LeaveStartDate, 
		MedicalCategoryDescriptionText, 
		MiddleInitialName, 
		NextTreatmentDate, 
		ProviderCityName, 
		ProviderFaxNumberText, 
		ProviderFirstGivenName, 
		ProviderLastName, 
		ProviderMiddleInitialName, 
		ProviderPhoneNumberText, 
		ProviderPostalCode, 
		ProviderStateCode, 
		SupervisorName, 
		SupervisorPhoneNumberText, 
		TaxpayerIdentifier, 
		TaxpayerTypeCode, 
		WorkPhoneNumberText, 
		WorkedHoursQuantity, 
		AnnualSalaryAmount, 
		CityName, 
		EmployeeAdjustedHireDate, 
		EmployeeBirthDate, 
		EmployeeGEnderCode, 
		EmployeeOriginalHireDate, 
		EmployeeStatusCode, 
		FirstGivenName, 
		FirstLineAddress, 
		LastName, 
		LastPayIncreaseDate, 
		MaritalStatusCode, 
		MedicalPlanCode, 
		OriginalBenefitDate, 
		PayRate, 
		PostalCode, 
		ProcessLevelCode, 
		SalaryClassIdentifier, 
		SecondLineAddress, 
		StateCode, 
		STDPlanCode, 
		STDStartDate, 
		WorkStateCode, 
		FICATaxableIdentifier, 
		FullTimeEquivalentQuantity, 
		HighCompensationIndicator) 
	Select mapDataChangeDate, 
		@intJobID, 
		mapJobRunLogID, 
		1, 
		mapSystemID, 
		mapClientID, 
		mapRecordType, 
		NULL, 
		NULL, 
		CustomerIdentifier, 
		EmployeeIdentifier, 
		CompanyCode, 
		RowBeginDate, 
		RowBeginTime, 
		AccountingCode, 
		AccountingDescriptionText, 
		AverageMICPEarningsAmount, 
		BillingPropertyIdentifier, 
		ChoiceCode, 
		CommissionIndicator, 
		ComponentCode, 
		CostCenterCode, 
		DepartmentCode, 
		DepartmentLocationText, 
		DivisionIdentifier, 
		DivisionName, 
		EmployeeTypeCode, 
		EthnicGroupCode, 
		FullTimePartTimeCode, 
		FunctionalAreaDescriptionText, 
		GradeCode, 
		GrossBenefitAmount, 
		HighestEducationLevelCode, 
		HumanResourcesGeographicLocationCode, 
		HumanResourcesRepName, 
		LastIncreaseDate, 
		LobIdentifier, 
		LocationCode, 
		ManagerElectronicAddressText, 
		ManagerIdentifier, 
		ManagerName, 
		ManagerPhoneNumberText, 
		NetPayableAmount, 
		OccupationCode, 
		OrganizationGroupIdentifier, 
		PayFrequencyCode, 
		PayGroupIdentifier, 
		PhoneNumberText, 
		PayrollEmployeeIdentifier, 
		PlanCode, 
		PositionEntryCode, 
		ProfessionalExperienceDate, 
		SectorCode, 
		SubscriberIdentifier, 
		SupervisorIdentifier, 
		TaxLocationDescriptionText, 
		TerminationCode, 
		TerminationDescriptionText, 
		WagePeriodIdentifier, 
		WageRate, 
		WalkerFunctionalAreaAddress, 
		WBSCode, 
		WorkersCompensationLocationCode, 
		DepartmentDescriptionText, 
		DivisionCode, 
		JobCode, 
		JobDescriptionText, 
		WarehouseActionCode, 
		WarehouseCurrentRowIndicator, 
		WarehouseLoadTimestamp, 
		AccidentStateCode, 
		CaseNumberIdentifier, 
		DiagnosisConditionDescriptionText, 
		ElectronicAddressText, 
		FacilityCode, 
		FaxNumberText, 
		FirstOfficeVisitDate, 
		HomePhoneNumberText, 
		LastHireDate, 
		LastWorkedDate, 
		LeaveStartDate, 
		MedicalCategoryDescriptionText, 
		MiddleInitialName, 
		NextTreatmentDate, 
		ProviderCityName, 
		ProviderFaxNumberText, 
		ProviderFirstGivenName, 
		ProviderLastName, 
		ProviderMiddleInitialName, 
		ProviderPhoneNumberText, 
		ProviderPostalCode, 
		ProviderStateCode, 
		SupervisorName, 
		SupervisorPhoneNumberText, 
		TaxpayerIdentifier, 
		TaxpayerTypeCode, 
		WorkPhoneNumberText, 
		WorkedHoursQuantity, 
		AnnualSalaryAmount, 
		CityName, 
		EmployeeAdjustedHireDate, 
		EmployeeBirthDate, 
		EmployeeGEnderCode, 
		EmployeeOriginalHireDate, 
		EmployeeStatusCode, 
		FirstGivenName, 
		FirstLineAddress, 
		LastName, 
		LastPayIncreaseDate, 
		MaritalStatusCode, 
		MedicalPlanCode, 
		OriginalBenefitDate, 
		PayRate, 
		PostalCode, 
		ProcessLevelCode, 
		SalaryClassIdentifier, 
		SecondLineAddress, 
		StateCode, 
		STDPlanCode, 
		STDStartDate, 
		WorkStateCode, 
		FICATaxableIdentifier, 
		FullTimeEquivalentQuantity, 
		HighCompensationIndicator 
	From dwMapRecord8ArchiveHistory R8
	Where R8.mapArchiveIsCurrent = 1 
		And R8.CustomerIdentifier = @CustomerIdentifier
		And R8.mapDataChangeDate = (Select Top 1 R.mapDataChangeDate From dwMapRecord8ArchiveHistory R
									Where R.mapArchiveIsCurrent = 1 
										And R.CustomerIdentifier = @CustomerIdentifier
										And R.TaxpayerIdentifier = R8.TaxpayerIdentifier
										and r.EmployeeIdentifier = R8.EmployeeIdentifier
									Order By R.mapDataChangeDate Desc)

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	



	End Try

	Begin Catch

		--Get the SP name 
		Select @varSPName = object_name(@@procid) 

		-- Store the Error Message In the var 
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 

		--This will Raise the Error with the SP Name :: Error Message Set Above 
		Set @varMessage = @varSPName + ' :: ' + IsNull(@varMessage,'') 

		/************************************************************************* 
		Log Error And Conclude Job Logging to mapDataProcessorMonitor 
		*************************************************************************/ 
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0 
		RAISERROR(@varMessage, 16, 1) 

	End Catch
End
Go
DBA.StageToDBO
GO
