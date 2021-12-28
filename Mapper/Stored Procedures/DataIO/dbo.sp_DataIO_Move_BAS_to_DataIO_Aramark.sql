create procedure stage.sp_DataIO_Move_BAS_to_DataIO_Aramark 
 ( 
 @intClientID int, 
 @intJobID int, 
 @intSystemID int, 
 @intDirectionFlag int 
 ) 
 
 
As Begin 
 
/****************************************************************** 
Purpose : This Proc will populate the DataIO table(s). 
 
Table(s):	DataIOMember 
			DataIOClaim 
			DataIOClaimantInfo 
			DataIOClaimStatus 
			DataIOComponentPayee 
			DataIOInsuredClaimInfo 
			DataIOSTDClaimCoverage 
			DataIOIndividualAgreement
			DataIOClaimPayment
			ClaimPaymentDetail
 
Inputs : mapClientID 
			mapJobID 
			mapSystemID 
			mapDirectionFlag 
 
Returns :	None 
 
Authors :	Sean Macklin 13-May-2011 
 
History:	Jeremy Gannaway		08/21/2014			QC# 195851
			-Changes made to include LastRunDate registry key
 
Notes: 
 
*******************************************************************/ 
Declare @intError			int
Declare @varMessage			varchar(2000)
Declare @varSPName			varchar(100)
Declare @varLogMsg			varchar(255)
Declare @varDWGroupID		varchar(20)
Declare @varClientGroupID	varchar(20)
Declare @RunDate			DateTime
Declare @LastRunDate		DateTime
Declare @StartDate			DateTime
Declare @EndDate			DateTime
Declare @intJobRunLogID		int
Declare @vcRegValue			varchar(255)

Set @varSPName = 'sp_DataIO_Move_BAS_to_DataIO_BAS_Aramark'

Begin Try
 
/****************************************************************** 
 Get JobRunLogID 
*******************************************************************/ 
Set @varLogMsg = 'Get JobRunLogID' 
 
Exec sp_mapGetDBRegValue @intClientID, 
						 @intJobID, 
						 'CurrentJobRunLogID', 
						 @vcRegValue OUTPUT 
 
Set @intJobRunLogID = @vcRegValue
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 

/******************************************************************
 Set Run Date
*******************************************************************/	
Set @varLogMsg = 'Set Run Date'	

Exec sp_mapGetDBRegValue @intClientID, 
						@intJobID, 
						'JobRunDate',
						@vcRegValue OUTPUT
							
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)
Begin
	Set @runDate = GetDate()
End
Else
Begin
	Set @runDate = Convert (DateTime, @vcRegValue)
End

Set @vcRegValue = Null
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
SET @varLogMsg = 'RunDate = ' + CONVERT(VARCHAR, @RunDate, 120)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

/******************************************************************
  Set Last Run Date
*******************************************************************/	
Set @varLogMsg = 'Set Last Run Date'	

Exec sp_mapGetDBRegValue @intClientID, 
						@intJobID, 
						'LastRunDate',
						@vcRegValue OUTPUT
							
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)
Begin
	Set @StartDate = @RunDate - 7
	Set @EndDate = @RunDate - 1
End
Else
Begin
	Set @LastRunDate = Convert (DateTime, @vcRegValue)
	Set @StartDate = @LastRunDate
	Set @EndDate = @RunDate - 1
End

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
Set @varLogMsg = 'Period = ' + CONVERT(VARCHAR, @StartDate, 120) + ' - ' + CONVERT(VARCHAR, @EndDate, 120)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/************************************************************************* 
 Move BAS data Into the DataIOMember table 
*************************************************************************/ 
Set @varLogMsg = 'Move BAS data Into the DataIOMember table' 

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
	@intJobID,							-- mapJobID 
	@intJobRunLogID,					-- mapJobRunLogID 
	@intDirectionFlag,					-- mapDirectionFlag 
	@intSystemID,						-- mapSystemID 
	@intClientID,						-- mapClientID 
	'ME',								-- mapRecordType 
	Null,								-- mapActionCode 
	Null,								-- mapErrorCode 
	Null,								-- ClientGroupID 
	Null,								-- ClientKey 
	Individual.CustomerID,				-- SubscriberID 
	Individual.CustomerID,				-- MemberID 
	Null,								-- MemberGUID 
	0,									-- TestFlag 
	'E',								-- RelationCode 
	TaxPayer.TaxPayerID,				-- SSN 
	Null,								-- DependentOrder 
	Null,								-- BeneficiaryCode 
	Null,								-- VerificationFlag 
	Null,								-- VerificationEffectiveDate 
	Null,								-- EmploymentStatusCode 
	Null,								-- EmploymentStatusEffectiveDate 
	Null,								-- MemberStatusCode 
	Null,								-- MemberStatusEffectiveDate 
	Null,								-- ClassCode 
	Null,								-- ClassEffectiveDate 
	Null,								-- LocationCode 
	Null,								-- LocationEffectiveDate 
	Null,								-- DepartmentCode 
	Null,								-- DepartmentEffectiveDate 
	Null,								-- JobTitleCode 
	Null,								-- JobTitleEffectiveDate 
	Null,								-- OccupationCode 
	Null,								-- HoursWorkedPerWeek 
	Null,								-- PayCycleCode 
	Null,								-- PayStatusCode 
	Null,								-- PayCheckFreq 
	Individual.BirthDate,				-- BirthDate 
	Null,								-- BirthState 
	Null,								-- HireDate 
	Null,								-- RehireDate 
	Null,								-- AdjustedHireDate 
	Null,								-- TerminationDate 
	Null,								-- RetirementDate 
	Null,								-- LOABeginDate 
	Null,								-- LOAEndDate 
	Null,								-- LOAStatusCode 
	Null,								-- LOAPayStatusCode 
	Null,								-- LTDBeginDate 
	Null,								-- LTDEndDate 
	Individual.DeathDate,				-- DeathDate 
	Null,								-- DisabledFlag 
	Null,								-- LoginUserName 
	Null,								-- LoginPassword 
	Individual.GenderCode,				-- GenderCode 
	Null,								-- MaritalStatusCode 
	IName.PrefixCode,					-- NamePrefix 
	IName.FirstName,					-- NameFirst 
	IName.MiddleName,					-- NameMiddle 
	IName.LastName,						-- NameLast 
	IName.SuffixText,					-- NameSuffix 
	IAddress.FirstLineAddress,			-- Address1 
	IAddress.SecondLineAddress,			-- Address2 
	IAddress.CityName,					-- City 
	IAddress.SecondaryJurisdictionCode,	-- State 
	IAddress.PostalCode,				-- Zip 
	IAddress.CountyCode,				-- County 
	IAddress.CountyCode,				-- Country 
	Null,								-- AddressEffectiveDate 
	Null,								-- OverrideEligibilityFlag 
	Null,								-- OverrideZip 
	Null,								-- OverrideState 
	Null,								-- HomePhone 
	Null,								-- CellPhone 
	Null,								-- WorkPhone 
	Null,								-- WorkPhoneExt 
	Null,								-- Fax 
	Null								-- Email 
From basIndividual Individual 
Inner Join basIndividualName IName
	On		Individual.CustomerID = IName.CustomerID 
		And Individual.mapJobId = IName.mapJobId 
Left Outer Join basIndividualAddress IAddress 
	On		Individual.CustomerID = IAddress.CustomerID 
		And Individual.mapJobId = IAddress.mapJobId 
Inner Join basTaxPayerID TaxPayer 
	On		Individual.CustomerID = TaxPayer.CustomerID 
		And Individual.mapJobId = TaxPayer.mapJobId 
Where 
		Individual.mapJobID = @intJobID 
	And IAddress.LocationStatusCode = 'PMN' 

Update M 
	Set	Address1 = IAddress.FirstLineAddress, 
		Address2 = IAddress.SecondLineAddress, 
		City = IAddress.CityName, 
		State = IAddress.SecondaryJurisdictionCode, 
		Zip = IAddress.PostalCode, 
		County = IAddress.CountyCode 
From DataIOMember M 
Inner Join basIndividualAddress IAddress 
	On		M.mapJobID = IAddress.mapJobID 
		And M.MemberID = IAddress.CustomerID 
Where M.mapJobID = @intJobID 
	And IAddress.LocationStatusCode = 'TMP' 
	And IAddress.BeginDate IS NOT Null 
	And ( IAddress.EndDate IS Null
		 or IsNull(IAddress.EndDate, '1900-01-01') Between @StartDate And @EndDate)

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
Select
	@intJobID,							-- mapJobID 
	@intJobRunLogID,					-- mapJobRunLogID 
	@intDirectionFlag,					-- mapDirectionFlag 
	@intSystemID,						-- mapSystemID 
	@intClientID,						-- mapClientID 
	Null,								-- mapRecordType 
	Null,								-- mapActionCode 
	Null,								-- mapErrorCode 
	Null,								-- ClientGroupID 
	Null,								-- ClientKey 
	C.ClaimantCustomerID,				-- SubscriberID 
	C.ClaimantCustomerID,				-- MemberID 
	C.ClaimID,							-- ClaimID 
	C.BeginRowDate,						-- BeginRowDate 
	C.EndRowDate,						-- EndRowDate 
	C.RowCreateDate,						-- RowCreateDate 
	C.UserCreateID,						-- UserCreateID 
	C.UserUpdateID,						-- UserUpdateID 
	C.ClaimantCustomerID,				-- ClaimantCustomerID 
	C.UserID,							-- UserID 
	C.AdminAreaCode,					-- AdminAreaCode 
	C.UserGroupID,						-- UserGroupID 
	C.ClaimReceiveDate,					-- ClaimReceiveDate 
	C.EmployeeFormReceiveCode,			-- EmployeeFormReceiveCode 
	C.EmployerFormReceiveCode,			-- EmployerFormReceiveCode 
	C.MedicalInformationReceiveCode,	-- MedicalInformationReceiveCode 
	C.ClaimSourceSystemCode,			-- ClaimSourceSystemCode 
	C.SourceSystemClaimID,				-- SourceSystemClaimID 
	C.UPCEmployeePolicyCode,			-- UPCEmployeePolicyCode 
	C.ClaimLitigation,					-- ClaimLitigation 
	C.ClaimEditCode,					-- ClaimEditCode 
	C.LastPaymentEndDate,				-- LastPaymentEndDate 
	C.ClaimFileLocationCode,			-- ClaimFileLocationCode 
	C.ClaimConversionDate,				-- ClaimConversionDate 
	C.LeadDayQuantity,					-- LeadDayQuantity 
	C.RecurrentClaimFICAComponentCode,	-- RecurrentClaimFICAComponentCode 
	C.ClaimPhaseCode,					-- ClaimPhaseCode 
	C.CashFlowPlusIndicatorCode,		-- CashFlowPlusIndicatorCode 
	C.BuyoutIndicatorCode,				-- BuyoutIndicatorCode 
	C.TakeoverClaimIndicatorCode,		-- TakeoverClaimIndicatorCode 
	C.ClaimInformationCompleteDate,		-- ClaimInformationCompleteDate 
	C.ClaimTypeCode,					-- ClaimTypeCode 
	C.ClaimPaymentFrequencyCode,		-- ClaimPaymentFrequencyCode 
	C.LifeClaimedAmount,				-- LifeClaimedAmount 
	C.ADDClaimantAmount,				-- ADDClaimantAmount 
	C.GroupUniversalLifeIndicatorCode,	-- GroupUniversalLifeIndicatorCode 
	C.ReinsuranceIndicatorCode,			-- ReinsuranceIndicatorCode 
	C.ExtractDate,						-- ExtractDate 
	C.NavilinkIndicatorCode,			-- NavilinkIndicatorCode 
	C.InsuringEntityCode,				-- InsuringEntityCode 
	C.CCPPlatformIndicatorCode			-- CCPPlatformIndicatorCode 
From basClaim C 
Where C.mapJobId = @intJobID 
 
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
	HAndicappedIndicatorCode, 
	ExtractDate) 
Select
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
	C.ClaimID,								-- ClaimID 
	C.BeginRowDate,							-- BeginRowDate 
	C.EndRowDate,							-- EndRowDate 
	C.UserCreateID,							-- UserCreateID 
	C.ClaimantCustomerID,					-- ClaimantCustomerID 
	C.ClaimantInsuredRelationshipTypeCode,	-- ClaimantInsuredRelationshipTypeCode 
	C.DisabilityEventCode,					-- DisabilityEventCode 
	C.OccupationRelatedCode,				-- OccupationRelatedCode 
	C.PrimaryDiagnosisCode,					-- PrimaryDiagnosisCode 
	C.SecondaryDiagnosisCode,				-- SecondaryDiagnosisCode 
	C.DisabilityBeginDate,					-- DisabilityBeginDate 
	C.ClaimResolutionExpectedDate,			-- ClaimResolutionExpectedDate 
	C.FirstTreatmentDate,					-- FirstTreatmentDate 
	C.FirstHospitalizationBeginDate,		-- FirstHospitalizationBeginDate 
	C.ActualMaternityDeliveryDate,			-- ActualMaternityDeliveryDate 
	C.DisabilityCertifyEndDate,				-- DisabilityCertifyEndDate 
	C.BASOccupationCode,					-- BASOccupationCode 
	C.JobTitleText,							-- JobTitleText 
	C.WorkLevelCode,						-- WorkLevelCode 
	C.ParttimeRTWDate,						-- ParttimeRTWDate 
	C.LastWorkDate,							-- LastWorkDate 
	C.FulltimeRTWDate,						-- FulltimeRTWDate 
	C.LossDate,								-- LossDate 
	C.EventCauseCode,						-- EventCauseCode 
	C.CatastrophicEventCode,				-- CatastrophicEventCode 
	C.StudentIndicatorCode,					-- StudentIndicatorCode 
	C.HAndicappedIndicatorCode,				-- HAndicappedIndicatorCode 
	C.ExtractDate							-- ExtractDate 
From basClaimantInfo C 
Where	C.mapJobId = @intJobID 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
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
Select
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
	C.ClaimID,								-- ClaimID 
	C.ClaimPaymentID,						-- ClaimPaymentID 
	C.BeginRowDate,							-- BeginRowDate 
	C.EndRowDate,							-- EndRowDate 
	C.ClaimPaymentRecordCreateTimestamp,	-- ClaimPaymentRecordCreateTimestamp 
	C.ServiceTypeCode,						-- ServiceTypeCode 
	C.PaymentTypeCode,						-- PaymentTypeCode 
	C.PaymentScheduleUserID,				-- PaymentScheduleUserID 
	C.ApproverUserID,						-- ApproverUserID 
	C.CompanyFundCode,						-- CompanyFundCode 
	C.CompanyFundBankID,					-- CompanyFundBankID 
	C.CompanyFundBankSequenceID,			-- CompanyFundBankSequenceID 
	C.ClaimPaymentTransmissionMethodCode,	-- ClaimPaymentTransmissionMethodCode 
	C.DirectDepositCode,					-- DirectDepositCode 
	C.ClaimPaymentAmount,					-- ClaimPaymentAmount 
	C.PayeeCustomerID,						-- PayeeCustomerID 
	C.PayeeInternalSequenceID,				-- PayeeInternalSequenceID 
	C.RoutingMethodCode,					-- RoutingMethodCode 
	C.ReissueCode,							-- ReissueCode 
	C.PaymentPeriodBeginDate,				-- PaymentPeriodBeginDate 
	C.PaymentPeriodEndDate,					-- PaymentPeriodEndDate 
	C.ClaimPaymentDisplayID,				-- ClaimPaymentDisplayID 
	C.PolicyFICAMatchIndicatorCode,			-- PolicyFICAMatchIndicatorCode 
	C.AlternateFundingTypeCode,				-- AlternateFundingTypeCode 
	C.CheckDate,							-- CheckDate 
	C.ExtractDate							-- ExtractDate 
From basClaimPayment C 
Inner Join basIndividualAgreement I 
	On	C.ClaimID = I.ClaimID 
	And C.mapJobID = I.mapJobID 
Where	C.mapJobId = @intJobID 
 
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
Select
	@intJobID,							-- mapJobID 
	@intJobRunLogID,					-- mapJobRunLogID 
	@intDirectionFlag,					-- mapDirectionFlag 
	@intSystemID,						-- mapSystemID 
	@intClientID,						-- mapClientID 
	Null,								-- mapRecordType 
	Null,								-- mapActionCode 
	Null,								-- mapErrorCode 
	Null,								-- ClientGroupID 
	Null,								-- ClientKey 
	I.ClaimantCustomerID,				-- SubscriberID 
	I.ClaimantCustomerID,				-- MemberID 
	C.ClaimID,							-- ClaimID 
	C.ClaimPaymentID,					-- ClaimPaymentID 
	C.BeginRowDate,						-- BeginRowDate 
	C.EndRowDate,						-- EndRowDate 
	C.ComponentCode,					-- ComponentCode 
	C.BeginDate,						-- BeginDate 
	C.SecondaryJurisdictionCode,		-- SecondaryJurisdictionCode 
	C.SecondaryJurisdictionTypeCode,	-- SecondaryJurisdictionTypeCode 
	C.EndDate,							-- EndDate 
	C.ComponentAmount,					-- ComponentAmount 
	C.AdviSetoPayServiceBenefitPercent,	-- AdviSetoPayServiceBenefitPercent 
	C.EOBTextID,						-- EOBTextID 
	C.ExtractDate						-- ExtractDate 
From basClaimPaymentDetail C 
Inner Join basIndividualAgreement I 
	On	C.ClaimID = I.ClaimID 
	And C.mapJobID = I.mapJobID 
Inner Join basClaimPayment CP
	On	C.ClaimID = CP.ClaimID 
	And C.mapJobID = CP.mapJobID 
	And C.ClaimPaymentId = CP.ClaimPaymentId 
Where 	C.mapJobId = @intJobID 
	And C.ExtractDate >= @StartDate
	And C.ExtractDate <= @EndDate
 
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
Select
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
	C.ClaimID,								-- ClaimID 
	C.PaymentTypeCode,						-- PaymentTypeCode 
	C.ComponentCode,						-- ComponentCode 
	C.BeginDate,							-- BeginDate 
	C.SecondaryJurisdictionCode,			-- SecondaryJurisdictionCode 
	C.PayeeCustomerID,						-- PayeeCustomerID 
	C.PayeeInternalSequenceID,				-- PayeeInternalSequenceID 
	C.PayeeRecordCreateTimestamp,			-- PayeeRecordCreateTimestamp 
	C.AssignorCustomerID,					-- AssignorCustomerID 
	C.AssignorInternalSequenceID,			-- AssignorInternalSequenceID 
	C.BeginRowDate,							-- BeginRowDate 
	C.EndRowDate,							-- EndRowDate 
	C.SecondaryJurisdictionTypeCode,		-- SecondaryJurisdictionTypeCode 
	C.EndDate,								-- EndDate 
	C.RowCreateDate,						-- RowCreateDate 
	C.UserCreateID,							-- UserCreateID 
	C.UserUpdateID,							-- UserUpdateID 
	C.ComponentAmount,						-- ComponentAmount 
	C.ServiceTypeCode,						-- ServiceTypeCode 
	C.AdvicetoPayServiceBenefitPercent,		-- AdvicetoPayServiceBenefitPercent 
	C.BatchProcessCode,						-- BatchProcessCode 
	C.PayeeCurrentStatusCode,				-- PayeeCurrentStatusCode 
	C.DeleteDate,							-- DeleteDate 
	C.ExtractDate							-- ExtractDate 
From basComponentPayee C 
Inner Join basIndividualAgreement I 
	On	C.ClaimID = I.ClaimID 
	And C.mapJobID = I.mapJobID 
Where	C.mapJobId = @intJobID 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
/************************************************************************* 
 Move BAS data Into the DataIOInsuredClaimInfo table 
*************************************************************************/ 
 
Set @varLogMsg = 'Move BAS data Into the DataIOInsuredClaimInfo table' 
 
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
Select
	@intJobID,				-- mapJobID 
	@intJobRunLogID,		-- mapJobRunLogID 
	@intDirectionFlag,		-- mapDirectionFlag 
	@intSystemID,			-- mapSystemID 
	@intClientID,			-- mapClientID 
	Null,					-- mapRecordType 
	Null,					-- mapActionCode 
	Null,					-- mapErrorCode 
	Null,					-- ClientGroupID 
	Null,					-- ClientKey 
	IA.ClaimantCustomerID,	-- SubscriberID 
	IA.ClaimantCustomerID,	-- MemberID 
	I.ClaimID,				-- ClaimID 
	I.BeginRowDate,			-- BeginRowDate 
	I.EndRowDate,			-- EndRowDate 
	I.EmployeeCustomerID,	-- EmployeeCustomerID 
	I.EmployeeHireDate,		-- EmployeeHireDate 
	I.RetireeIndicatorCode,	-- RetireeIndicatorCode 
	I.EmployeeID,			-- EmployeeID 
	I.RowCreateDate,		-- RowCreateDate 
	I.UserCreateID,			-- UserCreateID 
	I.UserUpdateID,			-- UserUpdateID 
	I.ExtractDate			-- ExtractDate 
From basInsuredClaimInfo I 
Inner Join basIndividualAgreement IA 
	On	I.ClaimID = IA.ClaimID 
	And I.mapJobID = IA.mapJobID 
Where	I.mapJobId = @intJobID 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
/************************************************************************* 
 Move BAS data Into the DataIOSTDClaimCoverage table 
*************************************************************************/ 
 
Set @varLogMsg = 'Move BAS data Into the DataIOSTDClaimCoverage table' 
 
Insert Into DataIOSTDClaimCoverage ( 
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
Select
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
	C.ClaimID,								-- ClaimID 
	C.BeginRowDate,							-- BeginRowDate 
	C.EndRowDate,							-- EndRowDate 
	C.RowCreateDate,						-- RowCreateDate 
	C.UserCreateID,							-- UserCreateID 
	C.UserUpdateID,							-- UserUpdateID 
	C.InvalidReasonCode,					-- InvalidReasonCode 
	C.ClaimantCustomerID,					-- ClaimantCustomerID 
	C.PlanEarningsAmount,					-- PlanEarningsAmount 
	C.EarningsFrequencyModeCode,			-- EarningsFrequencyModeCode 
	C.EmployeeAlterTaxContributionPercent,	-- EmployeeAlterTaxContributionPercent 
	C.EmployeeAlterTaxOverrideCode,			-- EmployeeAlterTaxOverrideCode 
	C.PlanEliminationQuantity,				-- PlanEliminationQuantity 
	C.PlanEliminationModeCode,				-- PlanEliminationModeCode 
	C.PlanEliminationPeriodEndDate,			-- PlanEliminationPeriodEndDate 
	C.DurationBasisCode,					-- DurationBasisCode 
	C.PlanMaximumDurationQuantity,			-- PlanMaximumDurationQuantity 
	C.PlanMaximumDurationModeCode,			-- PlanMaximumDurationModeCode 
	C.PlanMaximumDurationDate,				-- PlanMaximumDurationDate 
	C.PlanBasicBenefitAmount,				-- PlanBasicBenefitAmount 
	C.PlanMinimumBenefitAmount,				-- PlanMinimumBenefitAmount 
	C.UserEliminationDayQuantity,			-- UserEliminationDayQuantity 
	C.UserEliminationPeriodEndDate,			-- UserEliminationPeriodEndDate 
	C.UserMaximumDurationQuantity,			-- UserMaximumDurationQuantity 
	C.UserMaximumDurationModeCode,			-- UserMaximumDurationModeCode 
	C.UserMaximumDurationDayQuantity,		-- UserMaximumDurationDayQuantity 
	C.UserMaximumDurationDate,				-- UserMaximumDurationDate 
	C.CGFSBenefitPercent,					-- CGFSBenefitPercent 
	C.WorkWeekQuantity,						-- WorkWeekQuantity 
	C.MonthlyBasisCode,						-- MonthlyBasisCode 
	C.ClaimPayFrequencyCode,				-- ClaimPayFrequencyCode 
	C.ExtractDate							-- ExtractDate 
From basSTDClaimCoverage C 
Where	C.mapJobId = @intJobID 
 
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
Select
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
	I.ClaimID,								-- ClaimID 
	I.BeginRowDate,							-- BeginRowDate 
	I.EndRowDate,							-- EndRowDate 
	I.RowCreateDate,						-- RowCreateDate 
	I.AdministrationAreaCode,				-- AdministrationAreaCode 
	I.UserCreateID,							-- UserCreateID 
	I.UserUpdateID,							-- UserUpdateID 
	I.InvalidReasonCode,					-- InvalidReasonCode 
	I.ClaimantCustomerID,					-- ClaimantCustomerID 
	I.IndividualCoverageSelectionDate,		-- IndividualCoverageSelectionDate 
	I.PolicyAutomatedSystemCode,			-- PolicyAutomatedSystemCode 
	I.CoverageAutomatedSystemCode,			-- CoverageAutomatedSystemCode 
	I.IndividualCoverageEffectiveDate,		-- IndividualCoverageEffectiveDate 
	I.PolicyID,								-- PolicyID 
	I.DivisionID,							-- DivisionID 
	I.TemporaryInsuranceIndicatorCode,		-- TemporaryInsuranceIndicatorCode 
	I.AntiSelectionIndicatorCode,			-- AntiSelectionIndicatorCode 
	I.IndividualCoverageTerminationDate,	-- IndividualCoverageTerminationDate 
	I.ReportLocationCustomerID,				-- ReportLocationCustomerID 
	I.ReportLocationInternalSequenceID,		-- ReportLocationInternalSequenceID 
	I.ReportGroupID,						-- ReportGroupID 
	I.PayGroupID,							-- PayGroupID 
	I.CCPBillControlIdentifier,				-- CCPBillControlIdentifier 
	I.CCPSectionNumberIdentifier,			-- CCPSectionNumberIdentifier 
	I.CCPIndividualAgreementIdentifier,		-- CCPIndividualAgreementIdentifier 
	I.CCPPortabilityIndicator,				-- CCPPortabilityIndicator 
	I.D_RNS,								-- D_RNS 
	I.ExtractDate							-- ExtractDate 
From basIndividualAgreement I 
Where	I.mapJobId = @intJobID 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

/************************************************************************* 
 Move BAS data Into the DataIOPolicyDivision table 
*************************************************************************/ 
 
Set @varLogMsg = 'Move BAS data Into the DataIOPolicyDivision table' 
 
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
From edmPolicyDivision P 
Inner Join DataIOIndividualAgreement IA 
	On	P.PolicyID = IA.PolicyID 
	And P.DivisionID = IA.DivisionID 
	And P.mapJobID = IA.mapJobID 
Where P.mapJobID = @intJobID 
-- And '9999-12-31' BETWEEN IA.BeginRowDate And IA.EndRowDate 
-- And '9999-12-31' BETWEEN P.BeginRowDate And P.EndRowDate 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 /*************************************************************************                    
 Move BAS data into the DataIOClaimPayment table                    
*************************************************************************/                     
                    
SET  @varLogMsg = 'Move BAS data into the DataIOClaimPayment table'     
  
Insert Into DataIOTCSDemo (  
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
	EmployeeTaxpayerID)
Select Distinct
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
From tcsIndividualInfo I  
INNER JOIN basTaxPayerID T  
	On	I.mapJobID = T.mapJobID  
	And I.TaxpayerID = Replace(T.TaxpayerID, '-', '')  
Where I.mapJobID = @intJobID  
	And I.LoadRecordCreateTimestamp	= (Select Max (I2.LoadRecordCreateTimestamp) From tcsIndividualInfo I2
										Where	I.mapJobId = I2.mapJobId
											and	I.TaxPayerId = I2.TaxPayerId)
											
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

End Try 
 
Begin Catch
	--Get the SP Name 
	SELECT @varSPName = OBJECT_NAME(@@PROCID) 
 
	-- Store the Error Message in the var 
	Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
 
	--This will Raise the Error with the SP Name :: Error Message Set Above 
	Set @varMessage = @varSPName + ' :: ' + ISNull(@varMessage,'') 
 
	/************************************************************************* 
	Log Error And Conclude Job Logging to mapDataProcessorMonitor 
	*************************************************************************/ 
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0 

	RaisError(@varMessage, 16, 1) 
 
End Catch;

End 

go
dba.stagetodbo
go
