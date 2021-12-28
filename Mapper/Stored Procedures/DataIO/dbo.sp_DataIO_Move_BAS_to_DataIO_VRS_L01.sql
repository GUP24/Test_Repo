CREATE PROCEDURE stage.sp_DataIO_Move_BAS_to_DataIO_VRS_L01
       ( 
        @intClientID  int, 
        @intJobID    int, 
        @intSystemID  int, 
        @intDirectionFlag int 
       ) 
 
 
AS 
 
 
/****************************************************************** 
Purpose :	This Proc will populate the DataIO table(s) for the VRS
			L01 Feed
 
Inputs  :   mapClientID 
			mapJobID 
			mapSystemID 
			mapJobRunLogID 
			mapDirectionFlag 
 
Returns :   None 
 
Authors :	Jeremy Gannaway		06/15/2011 
 
History: 
 
Notes: 
 
*******************************************************************/ 
 
DECLARE @intError			int 
DECLARE @varMessage			varchar(2000) 
DECLARE @varSPName			varchar(100) 
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)
DECLARE @intPayFrequency	int
DECLARE @dtPayStart			datetime 
DECLARE @dtPayEnd			datetime 
DECLARE @runDate			datetime 

/******************************************************************
  Get JobRunLogID
*******************************************************************/

SET  @varSPName = 'sp_DataIO_Move_BAS_to_DataIO_VRS_L01' 

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue
SET		@vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0 
 BEGIN 
  SET @intError = 1 
  GOTO ERRORHANDLER 
 END 

/****************************************************************** 
  Set Run Date 
*******************************************************************/ 
SET @varLogMsg = 'Set Run Date' 
 
EXEC sp_mapGetDBRegValue	@intClientID, 
							@intJobID, 
							'JobRunDate', 
							@vcRegValue OUTPUT 
 
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 
BEGIN 
	SET @runDate = GetDate() 
END 
ELSE 
BEGIN 
	SET @runDate = CONVERT(datetime, @vcRegValue) 
END 
 
SET @vcRegValue = NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 1 
  GOTO ERRORHANDLER 
 END 

/******************************************************************
  Get Reporting Period Dates
*******************************************************************/
	
SET @varLogMsg = 'Get Reporting Period Dates'	

SET @vcRegValue = NULL

SET @dtPayStart = DATEADD(dd, -1, ((DATEADD(WEEK, DATEDIFF(WEEK, 0, @runDate) - 1,0))))	
SET @dtPayEnd = DATEADD(dd, 7, @dtPayStart) 
SET @dtPayEnd = DATEADD(ms, -2, @dtPayEnd) 

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0 
 BEGIN 
  SET @intError = 1 
  GOTO ERRORHANDLER 
 END 
 
/*************************************************************************
 Create Temp Table with ClaimIDs and ClaimantCustomerIDs
*************************************************************************/ 

SET	@varLogMsg = 'Create Temp Table with ClaimIDs and ClaimantCustomerIDs'

SELECT DISTINCT IA.ClaimantCustomerID, IA.ClaimID INTO #t
FROM basIndividualAgreement IA
	INNER JOIN basClaimStatus CS
		ON IA.ClaimID = CS.ClaimID
		AND IA.mapJobID = CS.mapJobID
	LEFT JOIN basClaimantInfo CI
		ON IA.ClaimID = CI.ClaimID
		AND IA.mapJobID = CI.mapJobID
--	INNER JOIN carOCIBASClaimStatusMapping M
--		ON M.BASEventCode = CS.ClaimStatusEventCode
--		AND M.BASTypeCode = CS.ClaimStatusTypeCode
--		AND M.BASReasonCode = CS.ClaimStatusReasonCode	
WHERE IA.mapJobID = @intJobID	
	AND ISNULL(CI.DisabilityBeginDate, CONVERT(DATETIME, '1900-01-01')) <= @dtPayEnd
	AND IA.PolicyID IN (N'00588628',N'00588629',N'00588629',N'00588630',N'00588631',
						N'00588632',N'00588633',N'00588634',N'00588642',N'00588643',
						N'00588644',N'00588645',N'00588646',N'00588647',N'00588648',
						N'00588690',N'00588692')
--	AND M.OCIStatusReason NOT IN ('Marked Up In Error')
--	AND C.AdminAreaCode NOT IN ('LIF')
	
CREATE NONCLUSTERED INDEX IDX_t ON #t (ClaimantCustomerID, ClaimID)
			
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0 
 BEGIN 
  SET @intError = 1 
  GOTO ERRORHANDLER 
 END 
 
/*************************************************************************
 Move BAS data into the DataIOClaim table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOClaim table' 

INSERT INTO	DataIOClaim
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
		,[CCPPlatformIndicatorCode])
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
		,C.ClaimantCustomerID               	-- [ClaimantCustomerID]
		,C.UserID                           	-- [UserID]
		,C.AdminAreaCode                    	-- [AdminAreaCode]
		,C.UserGroupID                      	-- [UserGroupID]
		,C.ClaimReceiveDate                 	-- [ClaimReceiveDate]
		,C.EmployeeFormReceiveCode          	-- [EmployeeFormReceiveCode]
		,C.EmployerFormReceiveCode          	-- [EmployerFormReceiveCode]
		,C.MedicalInformationReceiveCode    	-- [MedicalInformationReceiveCode]
		,C.ClaimSourceSystemCode            	-- [ClaimSourceSystemCode]
		,C.SourceSystemClaimID              	-- [SourceSystemClaimID]
		,C.UPCEmployeePolicyCode            	-- [UPCEmployeePolicyCode]
		,C.ClaimLitigation                  	-- [ClaimLitigation]
		,C.ClaimEditCode                    	-- [ClaimEditCode]
		,C.LastPaymentEndDate               	-- [LastPaymentEndDate]
		,C.ClaimFileLocationCode            	-- [ClaimFileLocationCode]
		,C.ClaimConversionDate              	-- [ClaimConversionDate]
		,C.LeadDayQuantity                  	-- [LeadDayQuantity]
		,C.RecurrentClaimFICAComponentCode  	-- [RecurrentClaimFICAComponentCode]
		,C.ClaimPhaseCode                   	-- [ClaimPhaseCode]
		,C.CashFlowPlusIndicatorCode        	-- [CashFlowPlusIndicatorCode]
		,C.BuyoutIndicatorCode              	-- [BuyoutIndicatorCode]
		,C.TakeoverClaimIndicatorCode       	-- [TakeoverClaimIndicatorCode]
		,C.ClaimInformationCompleteDate     	-- [ClaimInformationCompleteDate]
		,C.ClaimTypeCode                    	-- [ClaimTypeCode]
		,C.ClaimPaymentFrequencyCode        	-- [ClaimPaymentFrequencyCode]
		,C.LifeClaimedAmount                	-- [LifeClaimedAmount]
		,C.ADDClaimantAmount                	-- [ADDClaimantAmount]
		,C.GroupUniversalLifeIndicatorCode  	-- [GroupUniversalLifeIndicatorCode]
		,C.ReinsuranceIndicatorCode         	-- [ReinsuranceIndicatorCode]
		,C.ExtractDate                      	-- [ExtractDate]
		,C.NavilinkIndicatorCode            	-- [NavilinkIndicatorCode]
		,C.InsuringEntityCode               	-- [InsuringEntityCode]
		,C.CCPPlatformIndicatorCode         	-- [CCPPlatformIndicatorCode]
FROM basClaim C
	INNER JOIN #t Tmp
		ON Tmp.ClaimID = C.ClaimID
WHERE C.mapJobId = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0 
 BEGIN 
  SET @intError = 1 
  GOTO ERRORHANDLER 
 END 

/*************************************************************************
 Move BAS data into the DataIOClaimPayment table
*************************************************************************/ 

SET @varLogMsg = 'Move BAS data into the DataIOClaimPayment table' 

INSERT INTO	DataIOClaimPayment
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
SELECT DISTINCT @intJobID						-- [mapJobID]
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
		,C.ClaimPaymentID                   	-- [ClaimPaymentID]
		,C.BeginRowDate                     	-- [BeginRowDate]
		,C.EndRowDate                       	-- [EndRowDate]
		,C.ClaimPaymentRecordCreateTimestamp	-- [ClaimPaymentRecordCreateTimestamp]
		,C.ServiceTypeCode                  	-- [ServiceTypeCode]
		,C.PaymentTypeCode                  	-- [PaymentTypeCode]
		,C.PaymentScheduleUserID            	-- [PaymentScheduleUserID]
		,C.ApproverUserID                   	-- [ApproverUserID]
		,C.CompanyFundCode                  	-- [CompanyFundCode]
		,C.CompanyFundBankID                	-- [CompanyFundBankID]
		,C.CompanyFundBankSequenceID        	-- [CompanyFundBankSequenceID]
		,C.ClaimPaymentTransmissionMethodCode	-- [ClaimPaymentTransmissionMethodCode]
		,C.DirectDepositCode                	-- [DirectDepositCode]
		,C.ClaimPaymentAmount               	-- [ClaimPaymentAmount]
		,C.PayeeCustomerID                  	-- [PayeeCustomerID]
		,C.PayeeInternalSequenceID          	-- [PayeeInternalSequenceID]
		,C.RoutingMethodCode  	-- [RoutingMethodCode]
		,C.ReissueCode                      	-- [ReissueCode]
		,C.PaymentPeriodBeginDate           	-- [PaymentPeriodBeginDate]
		,C.PaymentPeriodEndDate             	-- [PaymentPeriodEndDate]
		,C.ClaimPaymentDisplayID            	-- [ClaimPaymentDisplayID]
		,C.PolicyFICAMatchIndicatorCode     	-- [PolicyFICAMatchIndicatorCode]
		,C.AlternateFundingTypeCode         	-- [AlternateFundingTypeCode]
		,C.CheckDate                        	-- [CheckDate]
		,C.ExtractDate                      	-- [ExtractDate]
FROM basClaimPayment C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
WHERE C.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0 
 BEGIN 
  SET @intError = 1 
  GOTO ERRORHANDLER 
 END 

/*************************************************************************
 Move BAS data into the DataIOClaimantInfo table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOClaimantInfo table' 

INSERT INTO	DataIOClaimantInfo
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
		,[ExtractDate])
SELECT DISTINCT @intJobID						-- [mapJobID]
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
		,C.UserCreateID                     	-- [UserCreateID]
		,C.ClaimantCustomerID               	-- [ClaimantCustomerID]
		,C.ClaimantInsuredRelationshipTypeCode	-- [ClaimantInsuredRelationshipTypeCode]
		,C.DisabilityEventCode              	-- [DisabilityEventCode]
		,C.OccupationRelatedCode            	-- [OccupationRelatedCode]
		,C.PrimaryDiagnosisCode             	-- [PrimaryDiagnosisCode]
		,C.SecondaryDiagnosisCode           	-- [SecondaryDiagnosisCode]
		,C.DisabilityBeginDate              	-- [DisabilityBeginDate]
		,C.ClaimResolutionExpectedDate      	-- [ClaimResolutionExpectedDate]
		,C.FirstTreatmentDate               	-- [FirstTreatmentDate]
		,C.FirstHospitalizationBeginDate    	-- [FirstHospitalizationBeginDate]
		,C.ActualMaternityDeliveryDate      	-- [ActualMaternityDeliveryDate]
		,C.DisabilityCertifyEndDate         	-- [DisabilityCertifyEndDate]
		,C.BASOccupationCode                	-- [BASOccupationCode]
		,C.JobTitleText                     	-- [JobTitleText]
		,C.WorkLevelCode                    	-- [WorkLevelCode]
		,C.ParttimeRTWDate                  	-- [ParttimeRTWDate]
		,C.LastWorkDate                     	-- [LastWorkDate]
		,C.FulltimeRTWDate                  	-- [FulltimeRTWDate]
		,C.LossDate         	-- [LossDate]
		,C.EventCauseCode                   	-- [EventCauseCode]
		,C.CatastrophicEventCode            	-- [CatastrophicEventCode]
		,C.StudentIndicatorCode             	-- [StudentIndicatorCode]
		,C.HandicappedIndicatorCode         	-- [HandicappedIndicatorCode]
		,C.ExtractDate                      	-- [ExtractDate]
FROM basClaimantInfo C
WHERE C.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
		
/*************************************************************************
 Move BAS data into the DataIOClaimPaymentDetail table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOClaimPaymentDetail table' 

INSERT INTO	DataIOClaimPaymentDetail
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
SELECT DISTINCT @intJobID						-- [mapJobID]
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
		,C.ClaimPaymentID                   	-- [ClaimPaymentID]
		,C.BeginRowDate                     	-- [BeginRowDate]
		,C.EndRowDate                       	-- [EndRowDate]
		,C.ComponentCode                    	-- [ComponentCode]
		,C.BeginDate                        	-- [BeginDate]
		,C.SecondaryJurisdictionCode        	-- [SecondaryJurisdictionCode]
		,C.SecondaryJurisdictionTypeCode    	-- [SecondaryJurisdictionTypeCode]
		,C.EndDate                          	-- [EndDate]
		,C.ComponentAmount                  	-- [ComponentAmount]
		,C.AdvisetoPayServiceBenefitPercent 	-- [AdvisetoPayServiceBenefitPercent]
		,C.EOBTextID                        	-- [EOBTextID]
		,C.ExtractDate                      	-- [ExtractDate]
FROM basClaimPaymentDetail C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
WHERE C.mapJobID = @intJobID
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Move BAS data into the DataIOIndividualAgreement table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOIndividualAgreement table' 

INSERT INTO	DataIOIndividualAgreement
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
		,I.ClaimantCustomerID					-- [SubscriberID]
		,I.ClaimantCustomerID					-- [MemberID]	
		
		,I.ClaimID                          	-- [ClaimID]
		,I.BeginRowDate                     	-- [BeginRowDate]
		,I.EndRowDate                       	-- [EndRowDate]
		,I.RowCreateDate                    	-- [RowCreateDate]
		,I.AdministrationAreaCode           	-- [AdministrationAreaCode]
		,I.UserCreateID                     	-- [UserCreateID]
		,I.UserUpdateID                     	-- [UserUpdateID]
		,I.InvalidReasonCode                	-- [InvalidReasonCode]
		,I.ClaimantCustomerID               	-- [ClaimantCustomerID]
		,I.IndividualCoverageSelectionDate  	-- [IndividualCoverageSelectionDate]
		,I.PolicyAutomatedSystemCode        	-- [PolicyAutomatedSystemCode]
		,I.CoverageAutomatedSystemCode      	-- [CoverageAutomatedSystemCode]
		,I.IndividualCoverageEffectiveDate  	-- [IndividualCoverageEffectiveDate]
		,I.PolicyID                         	-- [PolicyID]
		,I.DivisionID                       	-- [DivisionID]
		,I.TemporaryInsuranceIndicatorCode  	-- [TemporaryInsuranceIndicatorCode]
		,I.AntiSelectionIndicatorCode       	-- [AntiSelectionIndicatorCode]
		,I.IndividualCoverageTerminationDate	-- [IndividualCoverageTerminationDate]
		,I.ReportLocationCustomerID         	-- [ReportLocationCustomerID]
		,I.ReportLocationInternalSequenceID 	-- [ReportLocationInternalSequenceID]
		,I.ReportGroupID                    	-- [ReportGroupID]
		,I.PayGroupID                       	-- [PayGroupID]
		,I.CCPBillControlIdentifier         	-- [CCPBillControlIdentifier]
		,I.CCPSectionNumberIdentifier       	-- [CCPSectionNumberIdentifier]
		,I.CCPIndividualAgreementIdentifier 	-- [CCPIndividualAgreementIdentifier]
		,I.CCPPortabilityIndicator          	-- [CCPPortabilityIndicator]
		,I.D_RNS                            	-- [D_RNS]
		,I.ExtractDate                      	-- [ExtractDate]
FROM basIndividualAgreement I
	INNER JOIN #t Tmp
		ON I.ClaimID = Tmp.ClaimID
		AND I.ClaimantCustomerID = Tmp.ClaimantCustomerID
WHERE I.mapJobId = @intJobID
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
		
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
		,CI.ClaimantCustomerID					-- [SubscriberID]
		,CI.ClaimantCustomerID					-- [MemberID]	
		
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
	INNER JOIN basClaimantInfo CI
		ON C.mapJobID = CI.mapJobID
		AND C.ClaimantCustomerID = CI.ClaimantCustomerID
WHERE C.mapJobId = @intJobID		

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Move BAS data into the DataIOLTDClaimCoverage table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOLTDClaimCoverage table'

INSERT INTO	DataIOLTDClaimCoverage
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
FROM basLTDClaimCoverage C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
		AND C.ClaimantCustomerID = Tmp.ClaimantCustomerID
WHERE C.mapJobId = @intJobID		

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
		 
/*************************************************************************
 Move BAS data into the DataIOClaimStatus table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOClaimStatus table'

INSERT INTO	DataIOClaimStatus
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
		,[UserGroupID]
		,[ClaimStatusEventCode]
		,[ClaimStatusTypeCode]
		,[ClaimStatusReasonCode]
		,[ClaimStatusEffectiveDate]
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
		,C.UserGroupID                      	-- [UserGroupID]
		,C.ClaimStatusEventCode             	-- [ClaimStatusEventCode]
		,C.ClaimStatusTypeCode              	-- [ClaimStatusTypeCode]
		,C.ClaimStatusReasonCode            	-- [ClaimStatusReasonCode]
		,C.ClaimStatusEffectiveDate         	-- [ClaimStatusEffectiveDate]
		,C.ExtractDate                      	-- [ExtractDate]
FROM basClaimStatus C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
WHERE C.mapJobId = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Move BAS data into the DataIOOverpayment table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOOverpayment table' 

INSERT INTO DataIOOverpayment
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		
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
SELECT DISTINCT @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,NULL									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		
		,O.ClaimID								-- [ClaimID]
		,O.BeginRowDate							-- [BeginRowDate]
		,O.EndRowDate							-- [EndRowDate]
		,O.OverpaymentRecordCreateTimestamp		-- [OverpaymentRecordCreateTimestamp]
		,O.UserCreateID							-- [UserCreateID]
		,O.UserUpdateID							-- [UserUpdateID]
		,O.OverpaymentTotalAmount				-- [OverpaymentTotalAmount]
		,O.OverpaymentCurrentBalanceAmount		-- [OverpaymentCurrentBalanceAmount]
		,O.OverpaymentReasonCode				-- [OverpaymentReasonCode]
		,O.OverpaymentReceiptMethodCode			-- [OverpaymentReceiptMethodCode]
		,O.OverpaymentReceiptExpectedAmount		-- [OverpaymentReceiptExpectedAmount]
		,O.NonPaymentPeriodBeginDate			-- [NonPaymentPeriodBeginDate]
		,O.NonPaymentPeriodEndDate				-- [NonPaymentPeriodEndDate]
		,O.CustomerID							-- [CustomerID]
		,O.InternalSequenceID					-- [InternalSequenceID]
		,O.OverpaymentCustomerTypeCode			-- [OverpaymentCustomerTypeCode]
		,O.NonPaymentPeriodCreateCode			-- [NonPaymentPeriodCreateCode]
		,O.ExtractDate							-- [ExtractDate]
FROM basOverpayment O
	INNER JOIN #t Tmp
		ON O.ClaimID = Tmp.ClaimID
WHERE O.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Move BAS data into the DataIOOverpaymentReceipt table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOOverpaymentReceipt table' 

INSERT INTO DataIOOverpaymentReceipt
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		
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
SELECT DISTINCT @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,NULL									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		
		,O.ClaimID								-- [ClaimID]
		,O.OverpaymentRecordCreateTimestamp		-- [OverpaymentRecordCreateTimestamp]
		,O.BeginRowDate							-- [BeginRowDate]
		,O.EndRowDate							-- [EndRowDate]
		,O.ReceiptRecordCreateTimestamp			-- [ReceiptRecordCreateTimestamp]
		,O.UserCreateID							-- [UserCreateID]
		,O.UserUpdateID							-- [UserUpdateID]
		,O.InvalidReasonCode					-- [InvalidReasonCode]
		,O.SourceModuleID						-- [SourceModuleID]
		,O.OverpaymentReceiptTypeCode			-- [OverpaymentReceiptTypeCode]
		,O.ClaimPaymentID						-- [ClaimPaymentID]
		,O.OverpaymentReceiptDate				-- [OverpaymentReceiptDate]
		,O.OverpaymentReceiptAmount				-- [OverpaymentReceiptAmount]
		,O.BatchCycleDate						-- [BatchCycleDate]
		,O.RefundCheckID						-- [RefundCheckID]
		,O.ExtractDate						-- [ExtractDate]
FROM basOverpaymentReceipt O
	INNER JOIN #t Tmp
		ON O.ClaimID = Tmp.ClaimID
WHERE O.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Populate Member Records for EEID
*************************************************************************/ 

SET  @varLogMsg = 'Populate Member Records for EEID' 
 
INSERT INTO	DataIOMember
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
		
		,[MemberGUID])
SELECT DISTINCT @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,'ME'									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,NULL									-- [ClientGroupID]
		,NULL									-- [ClientKey]
		,T.CustomerID							-- [SubscriberID]
		,T.CustomerID							-- [MemberID]
		
		,V.EEID									-- [MemberGUID]
FROM carVRSEmployeeMap V
	INNER JOIN basTaxPayerID T
		ON T.mapJobID = @intJobID
		AND REPLACE(T.TaxpayerID, '-', '') = V.SSN
	INNER JOIN #t Tmp
		ON T.CustomerID = Tmp.ClaimantCustomerID
		 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

DROP TABLE #t

/*************************************************************************
 Populate Member Records for Customer Care Specialist
*************************************************************************/ 

SET  @varLogMsg = 'Populate Member Records for Customer Care Specialist' 
 
INSERT INTO	DataIOMember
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
		,[MemberGUID]
		,[TestFlag]
		,[LoginUserName]
		,[NameFirst]
		,[NameMiddle]
		,[NameLast])
SELECT DISTINCT @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,'ME'									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,NULL									-- [ClientGroupID]
		,NULL									-- [ClientKey]
		,U.CustomerID							-- [SubscriberID]
		,U.CustomerID							-- [MemberID]
		
		,NULL									-- [MemberGUID]
		,0										-- [TestFlag]
		,U.UserID								-- [LoginUserName]
		,IName.FirstName						-- [NameFirst]
		,NULL									-- [NameMiddle]
		,IName.LastName							-- [NameLast]
FROM basUser U
	INNER JOIN basIndividualName IName
		ON U.CustomerID = IName.CustomerID	
		AND U.mapJobID = IName.mapJobID
	INNER JOIN DataIOClaim C
		ON U.mapJobID = C.mapJobID
		AND U.UserID = C.UserID
WHERE U.mapJobID = @intJobID
		 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

RETURN 
 
ERRORHANDLER: 
 	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
