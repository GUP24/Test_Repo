create procedure stage.sp_DataIO_Move_BAS_to_DataIO_ThomsonReuters    
       (      
        @intClientID  int,      
        @intJobID    int,      
        @intSystemID  int,      
        @intDirectionFlag int      
       )      

As Begin      

/******************************************************************      
Purpose : This Proc will populate the DataIO table(s).

Table(s):
	DataIOMember
	DataIOClaim
	DataIOClaimDiagnosis
	DataIOClaimantInfo
	DataIOClaimStatus
	DataIOComponentPayee
	DataIOInsuredClaimInfo
	DataIOSTDClaimCoverage
	DataIOIndividualPlan

Inputs  :   mapClientID   
			mapJobID
			mapSystemID
			mapDirectionFlag

Returns :   None

Authors :	Sean Macklin 12-Jan-2011

History:	

			Larry Huse - 10/15/15 - QC 204562
			Added ClaimDiagnosis table.      
Notes:
      
*******************************************************************/      
      
Declare @intError			int      
Declare @varMessage			varchar(2000)      
Declare @varSPName			varchar(100)      
Declare @varLogMsg			varchar(255)    
Declare @varDWGroupID		varchar(20)    
Declare @varClientGroupID	varchar(20)    
Declare @intJobRunLogID		int      
Declare @vcRegValue			varchar(255)      

Set  @varSPName = 'sp_DataIO_Move_BAS_to_DataIO_BAS_ThomsonReuters'      

Begin Try    

	/******************************************************************      
	  Get JobRunLogID      
	*******************************************************************/      
	Set  @varLogMsg = 'Get JobRunLogID'    

	Exec sp_mapGetDBRegValue @intClientID,       
		   @intJobID,       
		   'CurrentJobRunLogID',      
		   @vcRegValue OUTPUT      
	             
	Set  @intJobRunLogID = @vcRegValue      
	      
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg       

	/*************************************************************************    
	 Move BAS data Into the DataIOMember table    
	*************************************************************************/     
	Set  @varLogMsg = 'Move BAS data Into the DataIOMember table'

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
		@intJobID,				--mapJobID
		@intJobRunLogID,		--mapJobRunLogID
		@intDirectionFlag,		--mapDirectionFlag
		@intSystemID,			--mapSystemID
		@intClientID,			--mapClientID
		'ME',					--mapRecordType
		Null,					--mapActionCode
		Null,					--mapErrorCode
		Null,					--ClientGroupID
		Null,					--ClientKey
		Individual.CustomerID,	--SubscriberID
		Individual.CustomerID,	--MemberID
		Null,					--MemberGUID
		0,						--TestFlag
		'E',					--RelationCode
		TaxPayer.TaxPayerID,	--SSN
		Null,					--DependentOrder
		Null,					--BeneficiaryCode
		Null,					--VerificationFlag
		Null,					--VerificationEffectiveDate
		Null,					--EmploymentStatusCode
		Null,					--EmploymentStatusEffectiveDate
		Null,					--MemberStatusCode
		Null,					--MemberStatusEffectiveDate
		Null,					--ClassCode
		Null,					--ClassEffectiveDate
		Null,					--LocationCode
		Null,					--LocationEffectiveDate
		Null,					--DepartmentCode
		Null,					--DepartmentEffectiveDate
		Null,					--JobTitleCode
		Null,					--JobTitleEffectiveDate
		Null,					--OccupationCode
		Null,					--HoursWorkedPerWeek
		Null,					--PayCycleCode
		Null,					--PayStatusCode
		Null,					--PayCheckFreq
		Individual.BirthDate,	--BirthDate
		Null,					--BirthState
		Null,					--HireDate
		Null,					--RehireDate
		Null,					--AdjustedHireDate
		Null,					--TerminationDate
		Null,					--RetirementDate
		Null,					--LOABeginDate
		Null,					--LOAEndDate
		Null,					--LOAStatusCode
		Null,					--LOAPayStatusCode
		Null,					--LTDBeginDate
		Null,					--LTDEndDate
		Individual.DeathDate,	--DeathDate
		Null,					--DisabledFlag
		Null,					--LoginUserName
		Null,					--LoginPassword
		Individual.GenderCode,	--GenderCode
		Null,					--MaritalStatusCode
		IName.PrefixCode,		--NamePrefix
		IName.FirstName,		--NameFirst
		IName.MiddleName,		--NameMiddle
		IName.LastName,			--NameLast
		IName.SuffixText,		--NameSuffix
		IAddress.FirstLineAddress,	--Address1
		IAddress.SecondLineAddress,	--Address2
		IAddress.CityName,		--City
		IAddress.SecondaryJurisdictionCode,	--State
		IAddress.PostalCode,	--Zip
		IAddress.CountyCode,	--County
		Null,					--Country
		Null,					--AddressEffectiveDate
		Null,					--OverrideEligibilityFlag
		Null,					--OverrideZip
		Null,					--OverrideState
		Null,					--HomePhone
		Null,					--CellPhone
		Null,					--WorkPhone
		Null,					--WorkPhoneExt
		Null,					--Fax
		Null					--Email
	From basIndividual Individual
	Inner Join basIndividualName IName    
		On Individual.CustomerID = IName.CustomerID    
		And Individual.mapJobId = IName.mapJobId    
	Left Outer Join basIndividualAddress IAddress    
		On Individual.CustomerID = IAddress.CustomerID     
		And Individual.mapJobId = IAddress.mapJobId    
	Inner Join basTaxPayerID TaxPayer    
		On Individual.CustomerID = TaxPayer.CustomerID    
		And Individual.mapJobId = TaxPayer.mapJobId    
	Where Individual.mapJobID = @intJobID    
	       
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
	  
	/*************************************************************************    
	 Move BAS data Into the DataIOIndividualAgreement table    
	*************************************************************************/     
	    
	Set  @varLogMsg = 'Move BAS data Into the DataIOIndividualAgreement table'    
	    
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
		@intJobID,								--mapJobID
		@intJobRunLogID,						--mapJobRunLogID
		@intDirectionFlag,						--mapDirectionFlag
		@intSystemID,							--mapSystemID
		@intClientID,							--mapClientID
		Null,									--mapRecordType
		Null,									--mapActionCode
		Null,									--mapErrorCode
		Null,									--ClientGroupID
		Null,									--ClientKey
		I.ClaimantCustomerID,					--SubscriberID
		I.ClaimantCustomerID,					--MemberID
		I.ClaimID,								--ClaimID
		I.BeginRowDate,							--BeginRowDate
		I.EndRowDate,							--EndRowDate
		I.RowCreateDate,						--RowCreateDate
		I.AdministrationAreaCode,				--AdministrationAreaCode
		I.UserCreateID,							--UserCreateID
		I.UserUpdateID,							--UserUpdateID
		I.InvalidReasonCode,					--InvalidReasonCode
		I.ClaimantCustomerID,					--ClaimantCustomerID
		I.IndividualCoverageSelectionDate,		--IndividualCoverageSelectionDate
		I.PolicyAutomatedSystemCode,			--PolicyAutomatedSystemCode
		I.CoverageAutomatedSystemCode,			--CoverageAutomatedSystemCode
		I.IndividualCoverageEffectiveDate,		--IndividualCoverageEffectiveDate
		I.PolicyID,								--PolicyID
		I.DivisionID,							--DivisionID
		I.TemporaryInsuranceIndicatorCode,		--TemporaryInsuranceIndicatorCode
		I.AntiSelectionIndicatorCode,			--AntiSelectionIndicatorCode
		I.IndividualCoverageTerminationDate,	--IndividualCoverageTerminationDate
		I.ReportLocationCustomerID,				--ReportLocationCustomerID
		I.ReportLocationInternalSequenceID,		--ReportLocationInternalSequenceID
		I.ReportGroupID,						--ReportGroupID
		I.PayGroupID,							--PayGroupID
		I.CCPBillControlIdentifier,				--CCPBillControlIdentifier
		I.CCPSectionNumberIdentifier,			--CCPSectionNumberIdentifier
		I.CCPIndividualAgreementIdentifier,		--CCPIndividualAgreementIdentifier
		I.CCPPortabilityIndicator,				--CCPPortabilityIndicator
		I.D_RNS,								--D_RNS
		I.ExtractDate							--ExtractDate
	From basIndividualAgreement I    
	Where    
	 I.mapJobId = @intJobID    

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
	    
	/*************************************************************************    
	 Move BAS data Into the DataIOClaim table    
	*************************************************************************/     
	    
	Set  @varLogMsg = 'Move BAS data Into the DataIOClaim table'      
	    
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
		@intJobID,							--mapJobID
		@intJobRunLogID,					--mapJobRunLogID
		@intDirectionFlag,					--mapDirectionFlag
		@intSystemID,						--mapSystemID
		@intClientID,						--mapClientID
		Null,								--mapRecordType
		Null,								--mapActionCode
		Null,								--mapErrorCode
		Null,								--ClientGroupID
		Null,								--ClientKey
		C.ClaimantCustomerID,				--SubscriberID
		C.ClaimantCustomerID,				--MemberID
		C.ClaimID,							--ClaimID
		C.BeginRowDate,						--BeginRowDate
		C.EndRowDate,						--EndRowDate
		C.RowCreateDate,					--RowCreateDate
		C.UserCreateID,						--UserCreateID
		C.UserUpdateID,						--UserUpdateID
		C.ClaimantCustomerID,				--ClaimantCustomerID
		C.UserID,							--UserID
		C.AdminAreaCode,					--AdminAreaCode
		C.UserGroupID,						--UserGroupID
		C.ClaimReceiveDate,					--ClaimReceiveDate
		C.EmployeeFormReceiveCode,			--EmployeeFormReceiveCode
		C.EmployerFormReceiveCode,			--EmployerFormReceiveCode
		C.MedicalInformationReceiveCode,	--MedicalInformationReceiveCode
		C.ClaimSourceSystemCode,			--ClaimSourceSystemCode
		C.SourceSystemClaimID,				--SourceSystemClaimID
		C.UPCEmployeePolicyCode,			--UPCEmployeePolicyCode
		C.ClaimLitigation,					--ClaimLitigation
		C.ClaimEditCode,					--ClaimEditCode
		C.LastPaymentEndDate,				--LastPaymentEndDate
		C.ClaimFileLocationCode,			--ClaimFileLocationCode
		C.ClaimConversionDate,				--ClaimConversionDate
		C.LeadDayQuantity,					--LeadDayQuantity
		C.RecurrentClaimFICAComponentCode,	--RecurrentClaimFICAComponentCode
		C.ClaimPhaseCode,					--ClaimPhaseCode
		C.CashFlowPlusIndicatorCode,		--CashFlowPlusIndicatorCode
		C.BuyoutIndicatorCode,				--BuyoutIndicatorCode
		C.TakeoverClaimIndicatorCode,		--TakeoverClaimIndicatorCode
		C.ClaimInformationCompleteDate,		--ClaimInformationCompleteDate
		C.ClaimTypeCode,					--ClaimTypeCode
		C.ClaimPaymentFrequencyCode,		--ClaimPaymentFrequencyCode
		C.LifeClaimedAmount,				--LifeClaimedAmount
		C.ADDClaimantAmount,				--ADDClaimantAmount
		C.GroupUniversalLifeIndicatorCode,	--GroupUniversalLifeIndicatorCode
		C.ReinsuranceIndicatorCode,			--ReinsuranceIndicatorCode
		C.ExtractDate,						--ExtractDate
		C.NavilinkIndicatorCode,			--NavilinkIndicatorCode
		C.InsuringEntityCode,				--InsuringEntityCode
		C.CCPPlatformIndicatorCode			--CCPPlatformIndicatorCode
	From basClaim C
	Where    
	 C.mapJobId = @intJobID    
	       
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
	  
/*************************************************************************
 Move BAS data into the DataIOClaimDiagnosis table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOClaimDiagnosis table'

INSERT INTO [dbo].[DataIOClaimDiagnosis]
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
           ,[SourceClaimID]
           ,[ClaimSourceSystemCode]
           ,[ProductCode]
           ,[DiagnosisSourceClaimID]
           ,[DiagnosisSorceSystemCode]
           ,[NavilinkClaimID]
           ,[OriginalDiagnosisCode]
           ,[OriginalDiagnosisTypeID]
           ,[OriginalDiagnosisSystemCode]
           ,[OriginalDianosisEffectiveDate]
           ,[OriginalDiagnosisStatusCode]
           ,[PrimaryDiagnosisCode]
           ,[PrimaryDiagnosisTypeID]
           ,[SecondaryDiagnosisCode]
           ,[SecondaryDiagnosisTypeID]
           ,[EventDiagnosisCode]
           ,[EventDiagnosisTypeID]
           ,[RowBeginDate]
           ,[RowEndDate]
           ,[AuditID])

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
		,C.ClaimantCustomerID					-- [SubscriberID]
		,C.ClaimantCustomerID					-- [MemberID]
		,D.SourceClaimID
		,D.ClaimSourceSystemCode
		,D.ProductCode
		,D.DiagnosisSourceClaimID
		,D.DiagnosisSorceSystemCode
		,D.NavilinkClaimID
		,D.OriginalDiagnosisCode
		,D.OriginalDiagnosisTypeID
		,D.OriginalDiagnosisSystemCode
		,D.OriginalDianosisEffectiveDate
		,D.OriginalDiagnosisStatusCode
		,D.PrimaryDiagnosisCode
		,D.PrimaryDiagnosisTypeID
		,D.SecondaryDiagnosisCode
		,D.SecondaryDiagnosisTypeID
		,D.EventDiagnosisCode
		,D.EventDiagnosisTypeID
		,D.RowBeginDate
		,D.RowEndDate
		,D.AuditID

FROM basClaimDiagnosis D
	INNER JOIN basClaim C
		ON C.ClaimID = D.SourceClaimID
			AND C.mapJobId = D.mapJobId    
WHERE D.mapJobId = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	


	/*************************************************************************    
	 Move BAS data Into the DataIOClaimantInfo table    
	*************************************************************************/     
	    
	Set  @varLogMsg = 'Move BAS data Into the DataIOClaimantInfo table'      
	    
	Insert  Into DataIOClaimantInfo (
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
	Select
		@intJobID,								--mapJobID
		@intJobRunLogID,						--mapJobRunLogID
		@intDirectionFlag,						--mapDirectionFlag
		@intSystemID,							--mapSystemID
		@intClientID,							--mapClientID
		Null,									--mapRecordType
		Null,									--mapActionCode
		Null,									--mapErrorCode
		Null,									--ClientGroupID
		Null,									--ClientKey
		C.ClaimantCustomerID,					--SubscriberID
		C.ClaimantCustomerID,					--MemberID
		C.ClaimID,								--ClaimID
		C.BeginRowDate,							--BeginRowDate
		C.EndRowDate,							--EndRowDate
		C.UserCreateID,							--UserCreateID
		C.ClaimantCustomerID,					--ClaimantCustomerID
		C.ClaimantInsuredRelationshipTypeCode,	--ClaimantInsuredRelationshipTypeCode
		C.DisabilityEventCode,					--DisabilityEventCode
		C.OccupationRelatedCode,				--OccupationRelatedCode
		C.PrimaryDiagnosisCode,					--PrimaryDiagnosisCode
		C.SecondaryDiagnosisCode,				--SecondaryDiagnosisCode
		C.DisabilityBeginDate,					--DisabilityBeginDate
		C.ClaimResolutionExpectedDate,			--ClaimResolutionExpectedDate
		C.FirstTreatmentDate,					--FirstTreatmentDate
		C.FirstHospitalizationBeginDate,		--FirstHospitalizationBeginDate
		C.ActualMaternityDeliveryDate,			--ActualMaternityDeliveryDate
		C.DisabilityCertifyEndDate,				--DisabilityCertifyEndDate
		C.BASOccupationCode,					--BASOccupationCode
		C.JobTitleText,							--JobTitleText
		C.WorkLevelCode,						--WorkLevelCode
		C.ParttimeRTWDate,						--ParttimeRTWDate
		C.LastWorkDate,							--LastWorkDate
		C.FulltimeRTWDate,						--FulltimeRTWDate
		C.LossDate,								--LossDate
		C.EventCauseCode,						--EventCauseCode
		C.CatastrophicEventCode,				--CatastrophicEventCode
		C.StudentIndicatorCode,					--StudentIndicatorCode
		C.HandicappedIndicatorCode,				--HandicappedIndicatorCode
		C.ExtractDate							--ExtractDate
	From basClaimantInfo C    
	Where C.mapJobId = @intJobID    
	       
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
	     
	/*************************************************************************    
	 Move BAS data Into the DataIOClaimStatus table    
	*************************************************************************/     
	    
	Set  @varLogMsg = 'Move BAS data Into the DataIOClaimStatus table'    
	    
	Insert  Into DataIOClaimStatus (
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
		@intJobID,					--mapJobID
		@intJobRunLogID,			--mapJobRunLogID
		@intDirectionFlag,			--mapDirectionFlag
		@intSystemID,				--mapSystemID
		@intClientID,				--mapClientID
		Null,						--mapRecordType
		Null,						--mapActionCode
		Null,						--mapErrorCode
		Null,						--ClientGroupID
		Null,						--ClientKey
		I.ClaimantCustomerID,		--SubscriberID
		I.ClaimantCustomerID,		--MemberID
		C.ClaimID,					--ClaimID
		C.BeginRowDate,				--BeginRowDate
		C.EndRowDate,				--EndRowDate
		C.RowCreateDate,			--RowCreateDate
		C.UserCreateID,				--UserCreateID
		C.UserUpdateID,				--UserUpdateID
		C.UserGroupID,				--UserGroupID
		C.ClaimStatusEventCode,		--ClaimStatusEventCode
		C.ClaimStatusTypeCode,		--ClaimStatusTypeCode
		C.ClaimStatusReasonCode,	--ClaimStatusReasonCode
		C.ClaimStatusEffectiveDate,	--ClaimStatusEffectiveDate
		C.ExtractDate				--ExtractDate
	From basClaimStatus C    
	Inner Join basIndividualAgreement I    
		On C.ClaimID = I.ClaimID    
		And C.mapJobID = I.mapJobID    
	Where    
	 C.mapJobId = @intJobID    
	       
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
	    
	/*************************************************************************    
	 Move BAS data Into the DataIOComponentPayee table    
	*************************************************************************/     
	    
	Set  @varLogMsg = 'Move BAS data Into the DataIOComponentPayee table'    
	    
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
		@intJobID,								--mapJobID
		@intJobRunLogID,						--mapJobRunLogID
		@intDirectionFlag,						--mapDirectionFlag
		@intSystemID,							--mapSystemID
		@intClientID,							--mapClientID
		Null,									--mapRecordType
		Null,									--mapActionCode
		Null,									--mapErrorCode
		Null,									--ClientGroupID
		Null,									--ClientKey
		I.ClaimantCustomerID,					--SubscriberID
		I.ClaimantCustomerID,					--MemberID
		C.ClaimID,								--ClaimID
		C.PaymentTypeCode,						--PaymentTypeCode
		C.ComponentCode,						--ComponentCode
		C.BeginDate,							--BeginDate
		C.SecondaryJurisdictionCode,			--SecondaryJurisdictionCode
		C.PayeeCustomerID,						--PayeeCustomerID
		C.PayeeInternalSequenceID,				--PayeeInternalSequenceID
		C.PayeeRecordCreateTimestamp,			--PayeeRecordCreateTimestamp
		C.AssignorCustomerID,					--AssignorCustomerID
		C.AssignorInternalSequenceID,			--AssignorInternalSequenceID
		C.BeginRowDate,							--BeginRowDate
		C.EndRowDate,							--EndRowDate
		C.SecondaryJurisdictionTypeCode,		--SecondaryJurisdictionTypeCode
		C.EndDate,								--EndDate
		C.RowCreateDate,						--RowCreateDate
		C.UserCreateID,							--UserCreateID
		C.UserUpdateID,							--UserUpdateID
		C.ComponentAmount,						--ComponentAmount
		C.ServiceTypeCode,						--ServiceTypeCode
		C.AdvicetoPayServiceBenefitPercent,		--AdvicetoPayServiceBenefitPercent
		C.BatchProcessCode,						--BatchProcessCode
		C.PayeeCurrentStatusCode,				--PayeeCurrentStatusCode
		C.DeleteDate,							--DeleteDate
		C.ExtractDate							--ExtractDate
	From basComponentPayee C    
	Inner Join basIndividualAgreement I    
		On C.ClaimID = I.ClaimID    
		And C.mapJobID = I.mapJobID    
	Where    
	 C.mapJobId = @intJobID    
	       
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
	    
	/*************************************************************************    
	 Move BAS data Into the DataIOInsuredClaimInfo table    
	*************************************************************************/     
	    
	Set  @varLogMsg = 'Move BAS data Into the DataIOInsuredClaimInfo table'    
	    
	Insert  Into DataIOInsuredClaimInfo (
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
		@intJobID,						--mapJobID
		@intJobRunLogID,				--mapJobRunLogID
		@intDirectionFlag,				--mapDirectionFlag
		@intSystemID,					--mapSystemID
		@intClientID,					--mapClientID
		Null,							--mapRecordType
		Null,							--mapActionCode
		Null,							--mapErrorCode
		Null,							--ClientGroupID
		Null,							--ClientKey
		IA.ClaimantCustomerID,			--SubscriberID
		IA.ClaimantCustomerID,			--MemberID
		I.ClaimID,						--ClaimID
		I.BeginRowDate,					--BeginRowDate
		I.EndRowDate,					--EndRowDate
		I.EmployeeCustomerID,			--EmployeeCustomerID
		I.EmployeeHireDate,				--EmployeeHireDate
		I.RetireeIndicatorCode,			--RetireeIndicatorCode
		I.EmployeeID,					--EmployeeID
		I.RowCreateDate,				--RowCreateDate
		I.UserCreateID,					--UserCreateID
		I.UserUpdateID,					--UserUpdateID
		I.ExtractDate					--ExtractDate
	From basInsuredClaimInfo I    
	Inner Join basIndividualAgreement IA    
		On I.ClaimID = IA.ClaimID    
		And I.mapJobID = IA.mapJobID    
	Where    
	 I.mapJobId = @intJobID    
	       
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
	    
	/*************************************************************************    
	 Move BAS data Into the DataIOSTDClaimCoverage table    
	*************************************************************************/     
	    
	Set  @varLogMsg = 'Move BAS data Into the DataIOSTDClaimCoverage table'    
	    
	Insert  Into DataIOSTDClaimCoverage (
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
		@intJobID,								--mapJobID
		@intJobRunLogID,						--mapJobRunLogID
		@intDirectionFlag,						--mapDirectionFlag
		@intSystemID,							--mapSystemID
		@intClientID,							--mapClientID
		Null,									--mapRecordType
		Null,									--mapActionCode
		Null,									--mapErrorCode
		Null,									--ClientGroupID
		Null,									--ClientKey
		C.ClaimantCustomerID,					--SubscriberID
		C.ClaimantCustomerID,					--MemberID
		C.ClaimID,								--ClaimID
		C.BeginRowDate,							--BeginRowDate
		C.EndRowDate,							--EndRowDate
		C.RowCreateDate,						--RowCreateDate
		C.UserCreateID,							--UserCreateID
		C.UserUpdateID,							--UserUpdateID
		C.InvalidReasonCode,					--InvalidReasonCode
		C.ClaimantCustomerID,					--ClaimantCustomerID
		C.PlanEarningsAmount,					--PlanEarningsAmount
		C.EarningsFrequencyModeCode,			--EarningsFrequencyModeCode
		C.EmployeeAlterTaxContributionPercent,	--EmployeeAlterTaxContributionPercent
		C.EmployeeAlterTaxOverrideCode,			--EmployeeAlterTaxOverrideCode
		C.PlanEliminationQuantity,				--PlanEliminationQuantity
		C.PlanEliminationModeCode,				--PlanEliminationModeCode
		C.PlanEliminationPeriodEndDate,			--PlanEliminationPeriodEndDate
		C.DurationBasisCode,					--DurationBasisCode
		C.PlanMaximumDurationQuantity,			--PlanMaximumDurationQuantity
		C.PlanMaximumDurationModeCode,			--PlanMaximumDurationModeCode
		C.PlanMaximumDurationDate,				--PlanMaximumDurationDate
		C.PlanBasicBenefitAmount,				--PlanBasicBenefitAmount
		C.PlanMinimumBenefitAmount,				--PlanMinimumBenefitAmount
		C.UserEliminationDayQuantity,			--UserEliminationDayQuantity
		C.UserEliminationPeriodEndDate,			--UserEliminationPeriodEndDate
		C.UserMaximumDurationQuantity,			--UserMaximumDurationQuantity
		C.UserMaximumDurationModeCode,			--UserMaximumDurationModeCode
		C.UserMaximumDurationDayQuantity,		--UserMaximumDurationDayQuantity
		C.UserMaximumDurationDate,				--UserMaximumDurationDate
		C.CGFSBenefitPercent,					--CGFSBenefitPercent
		C.WorkWeekQuantity,						--WorkWeekQuantity
		C.MonthlyBasisCode,						--MonthlyBasisCode
		C.ClaimPayFrequencyCode,				--ClaimPayFrequencyCode
		C.ExtractDate							--ExtractDate
	From basSTDClaimCoverage C    
	Where    
	 C.mapJobId = @intJobID    
	       
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
    
	/*************************************************************************  
	 Move BAS data into the DataIOClaimPaymentDetail table  
	*************************************************************************/   
	  
	Set @varLogMsg = 'Move BAS data into the DataIOClaimPaymentDetail table'    
	  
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
		AdvisetoPayServiceBenefitPercent,
		EOBTextID,
		ExtractDate)
	Select
		@intJobID,							--mapJobID
		@intJobRunLogID,					--mapJobRunLogID
		@intDirectionFlag,					--mapDirectionFlag
		@intSystemID,						--mapSystemID
		@intClientID,						--mapClientID
		NULL,								--mapRecordType
		NULL,								--mapActionCode
		NULL,								--mapErrorCode
		NULL,								--ClientGroupID
		NULL,								--ClientKey
		I.ClaimantCustomerID,				--SubscriberID
		I.ClaimantCustomerID,				--MemberID
		C.ClaimID,							--ClaimID
		C.ClaimPaymentID,					--ClaimPaymentID
		C.BeginRowDate,						--BeginRowDate
		C.EndRowDate,						--EndRowDate
		C.ComponentCode,					--ComponentCode
		C.BeginDate,						--BeginDate
		C.SecondaryJurisdictionCode,		--SecondaryJurisdictionCode
		C.SecondaryJurisdictionTypeCode,	--SecondaryJurisdictionTypeCode
		C.EndDate,							--EndDate
		C.ComponentAmount,					--ComponentAmount
		C.AdvisetoPayServiceBenefitPercent,	--AdvisetoPayServiceBenefitPercent
		C.EOBTextID,						--EOBTextID
		C.ExtractDate						--ExtractDate
	From basClaimPaymentDetail C
	Inner Join basIndividualAgreement I On C.ClaimID = I.ClaimID
	Where 	 C.mapJobId = @intJobID    


	/* lsh 10/5/17 - QC #207663 - Added DataIOIndividualPlan table */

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
            
        




End Try    
    
Begin Catch

	--Get the SP Name      
	SELECT @varSPName = OBJECT_NAME(@@PROCID)      
      
	-- Store the Error Message in the var      
	Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)      
         
	--This will Raise the Error with the SP Name :: Error Message Set Above      
	Set @varMessage = @varSPName + ' :: ' + ISNull(@varMessage,'')      
         
	/*************************************************************************      
	Log Error and Conclude Job Logging to mapDataProcessorMonitor      
	*************************************************************************/      
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0      

	RaisError(@varMessage, 16, 1)  
   End Catch;
End  

go
dba.stagetodbo
go
