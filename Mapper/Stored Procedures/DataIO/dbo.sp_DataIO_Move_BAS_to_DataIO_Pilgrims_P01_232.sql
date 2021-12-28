create procedure stage.sp_DataIO_Move_BAS_to_DataIO_Pilgrims_P01_232 (
	@intClientID		int,
	@intJobID			int,
	@intSystemID		int,
	@intDirectionFlag	int)

As

/******************************************************************
Purpose :	This Proc will populate the DataIO table(s) for the 
			Pilgrims P01

Table(s):	DataIOClaim
			DataIOClaimDiagnosis
			DataIOClaimantInfo
			DataIOClaimPaymentDetail
			DataIOClaimStatus
			DataIOMember
			DataIOIndividualAgreement			
			DataIOInsuredClaimInfo
			DataIOSTDClaimCoverage		
	
   			
Inputs  :   mapClientID
			mapJobID
			mapSystemID
			mapJobRunLogID
			mapDirectionFlag

Returns :   None

Authors :	Sean Macklin	22-Nov-2013

History:	

			Larry Huse 2/8/16 - QC 205044 - Added DataIOClaimDiagnosis table.
Notes:

*******************************************************************/
Begin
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

	Begin Try

		/******************************************************************
		  Get JobRunLogID
		*******************************************************************/

		 SET  @varSPName = object_name(@@procid)   

		Exec	sp_mapGetDBRegValue @intClientID,
									@intJobID,
									'CurrentJobRunLogID',
									@vcRegValue OUTPUT
									
		Set		@intJobRunLogID	= @vcRegValue
		Set		@vcRegValue = NULL

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		/*************************************************************************
		 Create Temp Table with ClaimIDs And ClaimantCustomerIDs
		*************************************************************************/

		Set	@varLogMsg = 'Create Temp Table with ClaimIDs And ClaimantCustomerIDs'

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
			And M.OCIStatusReason <> 'Marked Up In Error'	
			
		Create NonClustered Index IDX_t On #t (ClaimantCustomerID, ClaimID)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		 Move BAS data Into the DataIOMember table
		*************************************************************************/

		Set  @varLogMsg = 'Move BAS data Into the DataIOMember_232 table'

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
			NULL,									-- mapActionCode
			NULL,									-- mapErrorCode
			NULL,									-- ClientGroupID
			NULL,									-- ClientKey
			Tmp.ClaimantCustomerID,					-- SubscriberID
			Tmp.ClaimantCustomerID,					-- MemberID
			NULL,									-- MemberGUID
			0,										-- TestFlag
			'E',									-- RelationCode
			TaxPayer.TaxPayerID,					-- SSN
			NULL,									-- DependentOrder
			NULL,									-- BeneficiaryCode
			NULL,									-- VerificationFlag
			NULL,									-- VerificationEffectiveDate
			NULL,									-- EmploymentStatusCode
			NULL,									-- EmploymentStatusEffectiveDate
			NULL,									-- MemberStatusCode
			NULL,									-- MemberStatusEffectiveDate
			NULL,									-- ClassCode
			NULL,									-- ClassEffectiveDate
			NULL,									-- LocationCode
			NULL,									-- LocationEffectiveDate
			NULL,									-- DepartmentCode
			NULL,									-- DepartmentEffectiveDate
			NULL,									-- JobTitleCode
			NULL,									-- JobTitleEffectiveDate
			NULL,									-- OccupationCode
			NULL,									-- HoursWorkedPerWeek
			NULL,									-- PayCycleCode
			NULL,									-- PayStatusCode
			NULL,									-- PayCheckFreq
			Individual.BirthDate,					-- BirthDate
			NULL,									-- BirthState
			NULL,									-- HireDate
			NULL,									-- RehireDate
			NULL,									-- AdjustedHireDate
			NULL,									-- TerminationDate			
			NULL,									-- RetirementDate			
			NULL,									-- LOABeginDate
			NULL,									-- LOAEndDate
			NULL,									-- LOAStatusCode
			NULL,									-- LOAPayStatusCode
			NULL,									-- LTDBeginDate
			NULL,									-- LTDEndDate
			Individual.DeathDate,					-- DeathDate			
			NULL,									-- DisabledFlag
			NULL,									-- LoginUserName
			NULL,									-- LoginPassword
			Individual.GenderCode,					-- GenderCode
			NULL,									-- MaritalStatusCode
			IName.PrefixCode,						-- NamePrefix
			IName.FirstName,						-- NameFirst
			IName.MiddleName,						-- NameMiddle
			IName.LastName,							-- NameLast
			IName.SuffixText,						-- NameSuffix
			NULL,									-- Address1
			NULL,									-- Address2
			NULL,									-- City
			NULL,									-- State
			NULL,									-- Zip
			NULL,									-- County
			NULL,									-- Country
			NULL,									-- AddressEffectiveDate
			NULL,									-- OverrideEligibilityFlag
			NULL,									-- OverrideZip
			NULL,									-- OverrideState
			NULL,									-- HomePhone
			NULL,									-- CellPhone
			NULL,									-- WorkPhone
			NULL,									-- WorkPhoneExt
			NULL,									-- Fax
			NULL									-- Email
		From #t Tmp
		Inner Join basIndividual_232 Individual
			On Tmp.ClaimantCustomerID = Individual.CustomerID
		Inner Join basTaxPayerID_232 TaxPayer
			On Tmp.ClaimantCustomerID = TaxPayer.CustomerID		
		Inner Join basIndividualName_232 IName
			On Tmp.ClaimantCustomerID = IName.CustomerID
		Where	Individual.mapJobID = @intJobID
			And IName.mapJobID = @intJobID
			And TaxPayer.mapJobID = @intJobID
				
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

		/*************************************************************************
		 Move BAS data Into the DataIOClaim table
		*************************************************************************/

		Set  @varLogMsg = 'Move BAS data Into the DataIOClaim_232 table'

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
			NULL,									-- mapRecordType
			NULL,									-- mapActionCode
			NULL,									-- mapErrorCode
			NULL,									-- ClientGroupID
			NULL,									-- ClientKey
			Tmp.ClaimantCustomerID,					-- SubscriberID
			Tmp.ClaimantCustomerID,					-- MemberID
			C.ClaimID,								-- ClaimID
			C.BeginRowDate,							-- BeginRowDate
			C.EndRowDate,							-- EndRowDate
			C.RowCreateDate,						-- RowCreateDate
			C.UserCreateID,							-- UserCreateID
			C.UserUpdateID,							-- UserUpdateID
			C.ClaimantCustomerID,					-- ClaimantCustomerID
			C.UserID,								-- UserID
			C.AdminAreaCode,						-- AdminAreaCode
			C.UserGroupID,							-- UserGroupID
			C.ClaimReceiveDate,						-- ClaimReceiveDate
			C.EmployeeFormReceiveCode,				-- EmployeeFormReceiveCode
			C.EmployerFormReceiveCode,				-- EmployerFormReceiveCode
			C.MedicalInformationReceiveCode,		-- MedicalInformationReceiveCode
			C.ClaimSourceSystemCode,				-- ClaimSourceSystemCode
			C.SourceSystemClaimID,					-- SourceSystemClaimID
			C.UPCEmployeePolicyCode,				-- UPCEmployeePolicyCode
			C.ClaimLitigation,						-- ClaimLitigation
			C.ClaimEditCode,						-- ClaimEditCode
			C.LastPaymentEndDate,					-- LastPaymentEndDate
			C.ClaimFileLocationCode,				-- ClaimFileLocationCode
			C.ClaimConversionDate,					-- ClaimConversionDate
			C.LeadDayQuantity,						-- LeadDayQuantity
			C.RecurrentClaimFICAComponentCode,		-- RecurrentClaimFICAComponentCode
			C.ClaimPhaseCode,						-- ClaimPhaseCode
			C.CashFlowPlusIndicatorCode,			-- CashFlowPlusIndicatorCode
			C.BuyoutIndicatorCode,					-- BuyoutIndicatorCode
			C.TakeoverClaimIndicatorCode,			-- TakeoverClaimIndicatorCode
			C.ClaimInformationCompleteDate,			-- ClaimInformationCompleteDate
			C.ClaimTypeCode,						-- ClaimTypeCode
			C.ClaimPaymentFrequencyCode,			-- ClaimPaymentFrequencyCode
			C.LifeClaimedAmount,					-- LifeClaimedAmount
			C.ADDClaimantAmount,					-- ADDClaimantAmount
			C.GroupUniversalLifeIndicatorCode,		-- GroupUniversalLifeIndicatorCode
			C.ReinsuranceIndicatorCode,				-- ReinsuranceIndicatorCode
			C.ExtractDate,							-- ExtractDate
			C.NavilinkIndicatorCode,				-- NavilinkIndicatorCode
			C.InsuringEntityCode,					-- InsuringEntityCode
			C.CCPPlatformIndicatorCode				-- CCPPlatformIndicatorCode
		From basClaim_232 C
		Inner Join #t Tmp
			On Tmp.ClaimID = C.ClaimID
		Where C.mapJobId = @intJobID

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
			HAndicappedIndicatorCode,
			ExtractDate)
		Select Distinct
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
			Tmp.ClaimantCustomerID,					-- SubscriberID
			Tmp.ClaimantCustomerID,					-- MemberID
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
			C.ParttimeRTWDate,				  		-- ParttimeRTWDate
			C.LastWorkDate,					 		-- LastWorkDate
			C.FulltimeRTWDate,				  		-- FulltimeRTWDate
			C.LossDate,						 		-- LossDate
			C.EventCauseCode,				   		-- EventCauseCode
			C.CatastrophicEventCode,				-- CatastrophicEventCode
			C.StudentIndicatorCode,			 		-- StudentIndicatorCode
			C.HAndicappedIndicatorCode,		 		-- HAndicappedIndicatorCode
			C.ExtractDate						  	-- ExtractDate
		From basClaimantInfo_232 C
		Inner Join #t Tmp
			On C.ClaimID = Tmp.ClaimID
		Where C.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	
				
		/*************************************************************************
		 Move BAS data Into the DataIOClaimPaymentDetail table
		*************************************************************************/

		Set  @varLogMsg = 'Move BAS data Into the DataIOClaimPaymentDetail_232 table'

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
			NULL,									-- mapRecordType
			NULL,									-- mapActionCode
			NULL,									-- mapErrorCode
			NULL,									-- ClientGroupID
			NULL,									-- ClientKey
			Tmp.ClaimantCustomerID,					-- SubscriberID
			Tmp.ClaimantCustomerID,					-- MemberID	
			C.ClaimID,						  		-- ClaimID
			C.ClaimPaymentID,				   		-- ClaimPaymentID
			C.BeginRowDate,					 		-- BeginRowDate
			C.EndRowDate,					   		-- EndRowDate
			C.ComponentCode,						-- ComponentCode
			C.BeginDate,							-- BeginDate
			C.SecondaryJurisdictionCode,			-- SecondaryJurisdictionCode
			C.SecondaryJurisdictionTypeCode,		-- SecondaryJurisdictionTypeCode
			C.EndDate,						  		-- EndDate
			C.ComponentAmount,						-- ComponentAmount
			C.AdviSetoPayServiceBenefitPercent,		-- AdviSetoPayServiceBenefitPercent
			C.EOBTextID,							-- EOBTextID
			C.ExtractDate						  	-- ExtractDate
		From basClaimPaymentDetail_232 C
		Inner Join #t Tmp
			On C.ClaimID = Tmp.ClaimID
		Where C.mapJobID = @intJobID
			
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

		/*************************************************************************
		 Move BAS data Into the DataIOIndividualAgreement table
		*************************************************************************/

		Set  @varLogMsg = 'Move BAS data Into the DataIOIndividualAgreement_232 table'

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
			NULL,									-- mapRecordType
			NULL,									-- mapActionCode
			NULL,									-- mapErrorCode
			NULL,									-- ClientGroupID
			NULL,									-- ClientKey
			I.ClaimantCustomerID,					-- SubscriberID
			I.ClaimantCustomerID,					-- MemberID	
			I.ClaimID,						  		-- ClaimID
			I.BeginRowDate,					 		-- BeginRowDate
			I.EndRowDate,					   		-- EndRowDate
			I.RowCreateDate,						-- RowCreateDate
			I.AdministrationAreaCode,		   		-- AdministrationAreaCode
			I.UserCreateID,					 		-- UserCreateID
			I.UserUpdateID,					 		-- UserUpdateID
			I.InvalidReasonCode,					-- InvalidReasonCode
			I.ClaimantCustomerID,			   		-- ClaimantCustomerID
			I.IndividualCoverageSelectionDate,  	-- IndividualCoverageSelectionDate
			I.PolicyAutomatedSystemCode,			-- PolicyAutomatedSystemCode
			I.CoverageAutomatedSystemCode,			-- CoverageAutomatedSystemCode
			I.IndividualCoverageEffectiveDate,  	-- IndividualCoverageEffectiveDate
			I.PolicyID,						 		-- PolicyID
			I.DivisionID,					   		-- DivisionID
			I.TemporaryInsuranceIndicatorCode,  	-- TemporaryInsuranceIndicatorCode
			I.AntiSelectionIndicatorCode,	   		-- AntiSelectionIndicatorCode
			I.IndividualCoverageTerminationDate,	-- IndividualCoverageTerminationDate
			I.ReportLocationCustomerID,		 		-- ReportLocationCustomerID
			I.ReportLocationInternalSequenceID, 	-- ReportLocationInternalSequenceID
			I.ReportGroupID,						-- ReportGroupID
			I.PayGroupID,					   		-- PayGroupID
			I.CCPBillControlIdentifier,		 		-- CCPBillControlIdentifier
			I.CCPSectionNumberIdentifier,	   		-- CCPSectionNumberIdentifier
			I.CCPIndividualAgreementIdentifier, 	-- CCPIndividualAgreementIdentifier
			I.CCPPortabilityIndicator,		  		-- CCPPortabilityIndicator
			I.D_RNS,								-- D_RNS
			I.ExtractDate						 	-- ExtractDate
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

		Set  @varLogMsg = 'Move BAS data Into the DataIOInsuredClaimInfo_232 table'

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
			NULL,									-- mapRecordType
			NULL,									-- mapActionCode
			NULL,									-- mapErrorCode
			NULL,									-- ClientGroupID
			NULL,									-- ClientKey
			Tmp.ClaimantCustomerID,					-- SubscriberID
			Tmp.ClaimantCustomerID,					-- MemberID	
			I.ClaimID,						  		-- ClaimID
			I.BeginRowDate,					 		-- BeginRowDate
			I.EndRowDate,					   		-- EndRowDate
			I.EmployeeCustomerID,			   		-- EmployeeCustomerID
			I.EmployeeHireDate,				 		-- EmployeeHireDate
			I.RetireeIndicatorCode,			 		-- RetireeIndicatorCode
			I.EmployeeID,					   		-- EmployeeID
			I.RowCreateDate,						-- RowCreateDate
			I.UserCreateID,					 		-- UserCreateID
			I.UserUpdateID,					 		-- UserUpdateID
			I.ExtractDate						  	-- ExtractDate
		From basInsuredClaimInfo_232 I
		Inner Join #t Tmp
			On I.ClaimID = Tmp.ClaimID		
		Where I.mapJobId = @intJobID	

		--Update blank BAS EmployeeIDs with TCS EmployeeIDs
		Update ICI
		Set EmployeeID = I.EmployeeID
		From DataIOInsuredClaimInfo_232 ICI
		Inner Join basTaxPayerID_232 T
			On	ICI.mapJobID = T.mapJobId
			And ICI.MemberID = T.CustomerID
		Inner Join (
				Select TaxPayerID, EmployeeID, Row_Number() Over (Partition By TaxPayerID Order By LoadRecordCreateTimestamp Desc) As rn
				From tcsIndividualInfo_232
				Where mapJobID = @intJobID) I	
			On I.TaxpayerID = Replace (T.TaxpayerID, '-', '')
		Where	ICI.mapJobID = @intJobID  
			And IsNull(ICI.EmployeeID,'') = ''
			And rn = 1

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	
				
		/*************************************************************************
		 Move BAS data Into the DataIOSTDClaimCoverage table
		*************************************************************************/

		Set  @varLogMsg = 'Move BAS data Into the DataIOSTDClaimCoverage_232 table'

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
			Tmp.ClaimantCustomerID,					-- SubscriberID
			Tmp.ClaimantCustomerID,					-- MemberID	
			C.ClaimID,						  		-- ClaimID
			C.BeginRowDate,					 		-- BeginRowDate
			C.EndRowDate,					   		-- EndRowDate
			C.RowCreateDate,						-- RowCreateDate
			C.UserCreateID,					 		-- UserCreateID
			C.UserUpdateID,					 		-- UserUpdateID
			C.InvalidReasonCode,					-- InvalidReasonCode
			C.ClaimantCustomerID,			   		-- ClaimantCustomerID
			C.PlanEarningsAmount,			   		-- PlanEarningsAmount
			C.EarningsFrequencyModeCode,			-- EarningsFrequencyModeCode
			C.EmployeeAlterTaxContributionPercent,	-- EmployeeAlterTaxContributionPercent
			C.EmployeeAlterTaxOverrideCode,	 		-- EmployeeAlterTaxOverrideCode
			C.PlanEliminationQuantity,		  		-- PlanEliminationQuantity
			C.PlanEliminationModeCode,		  		-- PlanEliminationModeCode
			C.PlanEliminationPeriodEndDate,	 		-- PlanEliminationPeriodEndDate
			C.DurationBasisCode,					-- DurationBasisCode
			C.PlanMaximumDurationQuantity,	  		-- PlanMaximumDurationQuantity
			C.PlanMaximumDurationModeCode,	  		-- PlanMaximumDurationModeCode
			C.PlanMaximumDurationDate,		  		-- PlanMaximumDurationDate
			C.PlanBasicBenefitAmount,		   		-- PlanBasicBenefitAmount
			C.PlanMinimumBenefitAmount,		 		-- PlanMinimumBenefitAmount
			C.UserEliminationDayQuantity,	   		-- UserEliminationDayQuantity
			C.UserEliminationPeriodEndDate,	 		-- UserEliminationPeriodEndDate
			C.UserMaximumDurationQuantity,	  		-- UserMaximumDurationQuantity
			C.UserMaximumDurationModeCode,	  		-- UserMaximumDurationModeCode
			C.UserMaximumDurationDayQuantity,   	-- UserMaximumDurationDayQuantity
			C.UserMaximumDurationDate,		  		-- UserMaximumDurationDate
			C.CGFSBenefitPercent,			   		-- CGFSBenefitPercent
			C.WorkWeekQuantity,				 		-- WorkWeekQuantity
			C.MonthlyBasisCode,				 		-- MonthlyBasisCode
			C.ClaimPayFrequencyCode,				-- ClaimPayFrequencyCode
			C.ExtractDate						  	-- ExtractDate
		From basSTDClaimCoverage_232 C
		Inner Join #t Tmp
			On	C.ClaimID = Tmp.ClaimID
			And C.ClaimantCustomerID = Tmp.ClaimantCustomerID
		Where C.mapJobId = @intJobID		

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

		/*************************************************************************
		 Move BAS data Into the DataIOClaimStatus table
		*************************************************************************/

		Set  @varLogMsg = 'Move BAS data Into the DataIOClaimStatus_232 table'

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
			Tmp.ClaimantCustomerID,					-- SubscriberID
			Tmp.ClaimantCustomerID,					-- MemberID	
			C.ClaimID,						  		-- ClaimID
			C.BeginRowDate,					 		-- BeginRowDate
			C.EndRowDate,					   		-- EndRowDate
			C.RowCreateDate,						-- RowCreateDate
			C.UserCreateID,					 		-- UserCreateID
			C.UserUpdateID,					 		-- UserUpdateID
			C.UserGroupID,					  		-- UserGroupID
			C.ClaimStatusEventCode,			 		-- ClaimStatusEventCode
			C.ClaimStatusTypeCode,			  		-- ClaimStatusTypeCode
			C.ClaimStatusReasonCode,				-- ClaimStatusReasonCode
			C.ClaimStatusEffectiveDate,			 	-- ClaimStatusEffectiveDate
			C.ExtractDate						  	-- ExtractDate
		From basClaimStatus_232 C
		Inner Join #t Tmp
			On C.ClaimID = Tmp.ClaimID
		Where C.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	


		/*************************************************************************  
		 Move BAS data into the DataIOClaimDiagnosis table  
		*************************************************************************/  
  
		SET  @varLogMsg = 'Move BAS data into the DataIOClaimDiagnosis_232 table'  
  
		INSERT INTO [dbo].[DataIOClaimDiagnosis_232]  
				   ([mapJobID]  
				   ,[mapJobRunLogID]  
				   ,[mapDirectionFlag]  
				   ,[mapSystemID]  
				   ,[mapClientID]  
				   --,[mapRecordType]  
				   --,[mapActionCode]  
				   --,[mapErrorCode]  
				   --,[ClientGroupID]  
				   --,[ClientKey]  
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
  
		SELECT DISTINCT  @intJobID      -- [mapJobID]  
		  ,@intJobRunLogID      -- [mapJobRunLogID]  
		  ,@intDirectionFlag      -- [mapDirectionFlag]  
		  ,@intSystemID       -- [mapSystemID]  
		  ,@intClientID       -- [mapClientID]  
		  --,NULL         -- [mapRecordType]  
		  --,NULL         -- [mapActionCode]  
		  --,NULL         -- [mapErrorCode]  
		  --,NULL         -- [ClientGroupID]  
		  --,NULL         -- [ClientKey]  
		  ,Tmp.ClaimantCustomerID     -- [SubscriberID]  
		  ,Tmp.ClaimantCustomerID     -- [MemberID]  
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
  
		FROM basClaimDiagnosis_232 D  
		 INNER JOIN #t Tmp  
		  ON Tmp.ClaimID = D.SourceClaimID  
		WHERE D.mapJobId = @intJobID  
  
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   


		/*************************************************************************  
		 Move BAS data Into the DataIOIndividualPlan table  
		*************************************************************************/   

		Set @varLogMsg = 'Move BAS data Into the DataIOIndividualPlan_232 table'  

		Insert Into DataIOIndividualPlan_232 (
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
			Tmp.ClaimantCustomerID,					-- SubscriberID
			Tmp.ClaimantCustomerID,					-- MemberID	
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
		From basIndividualPlan_232 I  
		Inner Join #t Tmp
			On I.ClaimID = Tmp.ClaimID
		Where
			I.mapJobId = @intJobID  
			 
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR   

		/*************************************************************************
		 Move BAS data Into the DataIOPolicyDivision table
		*************************************************************************/ 

		Set  @varLogMsg = 'Move BAS data Into the DataIOPolicyDivision_232 table'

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
			@intJobRunLogID,						-- mapJobRunLogID
			@intDirectionFlag,						-- mapDirectionFlag
			@intSystemID,							-- mapSystemID
			@intClientID,							-- mapClientID
			NULL,									-- mapRecordType
			NULL,									-- mapActionCode
			NULL,									-- mapErrorCode
			NULL,									-- ClientGroupID
			NULL,									-- ClientKey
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
		From edmPolicyDivision_232 P
		Inner Join DataIOIndividualAgreement_232 IA
			On	P.PolicyID = IA.PolicyID
			And P.DivisionID = IA.DivisionID
			And P.mapJobID = IA.mapJobID
		Where P.mapJobID = @intJobID

		Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

		/*************************************************************************
		 Populate Member Records for Customer Care Specialist
		*************************************************************************/

		Set  @varLogMsg = 'Populate Member Records for Customer Care Specialist'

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
			@intJobID,						-- mapJobID
			@intJobRunLogID,						-- mapJobRunLogID
			@intDirectionFlag,						-- mapDirectionFlag
			@intSystemID,							-- mapSystemID
			@intClientID,							-- mapClientID
			'ME',									-- mapRecordType
			NULL,									-- mapActionCode
			NULL,									-- mapErrorCode
			NULL,									-- ClientGroupID
			NULL,									-- ClientKey
			U.CustomerID,							-- SubscriberID
			U.CustomerID,							-- MemberID
			NULL,									-- MemberGUID
			0,										-- TestFlag
			U.UserID,								-- LoginUserName
			IName.FirstName,						-- NameFirst
			NULL,									-- NameMiddle
			IName.LastName							-- NameLast
		From basUser_232 U
		Inner Join basIndividualName_232 IName
			On	U.CustomerID = IName.CustomerID	
			And U.mapJobID = IName.mapJobID
		Where
				U.mapJobID = @intJobID
			And U.UserID In (Select Distinct UserID From DataIOClaim_232 C Where C.mapJobID = @intJobID)
				
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

		Drop Table #t
			
		Return

	End Try

	Begin Catch
		--Get the SP Name
		SELECT @varSPName = OBJECT_NAME(@@PROCID)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ERROR_MESSAGE()

		/*************************************************************************
		 Log Error And Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

		RaisError(@varMessage, 16, 1)
	End Catch
End

go
dba.stagetodbo
go
