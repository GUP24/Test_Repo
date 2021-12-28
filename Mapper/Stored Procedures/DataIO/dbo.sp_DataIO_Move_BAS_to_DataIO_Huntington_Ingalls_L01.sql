create procedure stage.sp_DataIO_Move_BAS_to_DataIO_Huntington_Ingalls_L01
       (  
        @intClientID  int,  
        @intJobID    int,  
        @intSystemID  int,  
        @intDirectionFlag int  
       )  
  
  
AS  
  
  
/******************************************************************  
Purpose :	This Proc will populate the BAS DataIO table(s) for the
			Huntington Ingalls L01
  
Table(s):	DataIOClaimantInfo
			DataIOClaimPayment
			DataIOClaimPaymentDetail			
			DataIOIndividualPlan			
   			 
Inputs  :   mapClientID  
			mapJobID  
			mapSystemID  
			mapJobRunLogID  
			mapDirectionFlag  
    
Returns :   None  
  
Authors :	Jeremy Gannaway		02/24/2010  
  
History:	Jeremy Gannaway		04/02/2012
			-Added filtering at the mapJobID level

Notes:  
  
*******************************************************************/  
  
DECLARE @intError			int  
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)

/******************************************************************
  Get JobRunLogID
*******************************************************************/

SET  @varSPName = 'sp_DataIO_Move_BAS_to_DataIO_Huntington_Ingalls_L01'  

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue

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

DECLARE @ReportingStartDate DATETIME
DECLARE @ReportingEndDate DATETIME

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'BASPeriodWeeksAgo',
							@vcRegValue OUTPUT
							
IF (@vcRegValue IS NULL)
BEGIN
	SET @ReportingStartDate = DATEADD(dd, -1, ((DATEADD(WEEK, DATEDIFF(WEEK, 0, CURRENT_TIMESTAMP) - 1,0))))	
END
ELSE
BEGIN
	DECLARE @intTmp int
	SET @intTmp = @vcRegValue
	
	SET @ReportingStartDate = DATEADD(dd, -1, ((DATEADD(WEEK, DATEDIFF(WEEK, 0, CURRENT_TIMESTAMP) - @intTmp,0))))	
END

SET @ReportingEndDate = DATEADD(dd, 7, @ReportingStartDate)
SET @ReportingEndDate = DATEADD(ms, -2, @ReportingEndDate)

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

SELECT DISTINCT CI.ClaimantCustomerID, CI.ClaimID INTO #t
FROM basClaimantInfo CI
	INNER JOIN basClaimStatus CS
		ON CI.ClaimID = CS.ClaimID
		AND CI.mapJobID = CS.mapJobID
	INNER JOIN carOCIBASClaimStatusMapping M
		ON M.BASEventCode = CS.ClaimStatusEventCode
		AND M.BASTypeCode = CS.ClaimStatusTypeCode
		AND M.BASReasonCode = CS.ClaimStatusReasonCode	
WHERE CI.mapJobID = @intJobID
	AND CI.DisabilityBeginDate <= @ReportingEndDate
	AND M.OCICurrentStatus IN ('Open','Closed')
	AND CS.ClaimStatusEventCode NOT IN ('NT')

--SELECT DISTINCT CI.ClaimantCustomerID, CI.ClaimID INTO #t
--FROM basClaimantInfo CI
--	INNER JOIN basClaimStatus CS
--		ON CI.ClaimID = CS.ClaimID
--		AND CI.mapJobID = CS.mapJobID
--WHERE CI.mapJobID = @intJobID
--	AND CI.DisabilityBeginDate <= @ReportingEndDate
--	AND CS.ClaimStatusEventCode IN ('OP','CL')

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/*************************************************************************
 Move BAS data into the DataIOMember table
*************************************************************************/ 
  
SET  @varLogMsg = 'Move BAS data into the DataIOMember table'  
  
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

		,[TestFlag]
		,[RelationCode]
		,[SSN]
		,[NamePrefix]
		,[NameFirst]
		,[NameMiddle]
		,[NameLast]
		,[NameSuffix])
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
		,IName.CustomerID						-- [SubscriberID]
		,IName.CustomerID						-- [MemberID]
		
		,0										-- [TestFlag]
		,'E'									-- [RelationCode]
		,TaxPayer.TaxPayerID					-- [SSN]
		,IName.PrefixCode						-- [NamePrefix]
		,IName.FirstName						-- [NameFirst]
		,IName.MiddleName						-- [NameMiddle]
		,IName.LastName							-- [NameLast]
		,IName.SuffixText						-- [NameSuffix]
FROM basIndividualName IName
	INNER JOIN #t t
		ON IName.CustomerID = t.ClaimantCustomerID
	INNER JOIN basTaxPayerID TaxPayer
		ON IName.CustomerID = TaxPayer.CustomerID
		AND IName.mapJobID = TaxPayer.mapJobID
WHERE IName.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 		 
 
/*************************************************************************
 Move BAS data into the DataIOInsuredClaimInfo table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOInsuredClaimInfo table'

INSERT INTO	DataIOInsuredClaimInfo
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
		,[EmployeeCustomerID]
		,[EmployeeHireDate]
		,[RetireeIndicatorCode]
		,[EmployeeID]
		,[RowCreateDate]
		,[UserCreateID]
		,[UserUpdateID]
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
		,t.ClaimantCustomerID					-- [SubscriberID]
		,t.ClaimantCustomerID					-- [MemberID]	
		
		,I.ClaimID                          	-- [ClaimID]
		,I.BeginRowDate                     	-- [BeginRowDate]
		,I.EndRowDate                       	-- [EndRowDate]
		,I.EmployeeCustomerID               	-- [EmployeeCustomerID]
		,I.EmployeeHireDate                 	-- [EmployeeHireDate]
		,I.RetireeIndicatorCode             	-- [RetireeIndicatorCode]
		,I.EmployeeID                       	-- [EmployeeID]
		,I.RowCreateDate                    	-- [RowCreateDate]
		,I.UserCreateID                     	-- [UserCreateID]
		,I.UserUpdateID                     	-- [UserUpdateID]
		,I.ExtractDate                      	-- [ExtractDate]
FROM basInsuredClaimInfo I
	INNER JOIN #t t
		ON I.ClaimID = t.ClaimID
WHERE I.mapJobID = @intJobID
		 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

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
		,t.ClaimantCustomerID					-- [SubscriberID]
		,t.ClaimantCustomerID					-- [MemberID]
			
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
		,C.LossDate                         	-- [LossDate]
		,C.EventCauseCode                   	-- [EventCauseCode]
		,C.CatastrophicEventCode            	-- [CatastrophicEventCode]
		,C.StudentIndicatorCode             	-- [StudentIndicatorCode]
		,C.HandicappedIndicatorCode         	-- [HandicappedIndicatorCode]
		,C.ExtractDate                      	-- [ExtractDate]
FROM basClaimantInfo C
	INNER JOIN #t t
		ON C.ClaimID = t.ClaimID
WHERE C.mapJobID = @intJobID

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
		,t.ClaimantCustomerID					-- [SubscriberID]
		,t.ClaimantCustomerID					-- [MemberID]	
		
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
	INNER JOIN #t t
		ON C.ClaimID = t.ClaimID
WHERE C.mapJobID = @intJobID
		 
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
		,t.ClaimantCustomerID					-- [SubscriberID]
		,t.ClaimantCustomerID					-- [MemberID]	
		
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
	INNER JOIN #t t
		ON C.ClaimID = t.ClaimID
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
		,t.ClaimantCustomerID					-- [SubscriberID]
		,t.ClaimantCustomerID					-- [MemberID]	
		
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
	INNER JOIN #t t
		ON t.ClaimID = I.ClaimID
WHERE I.mapJobID = @intJobID

/*************************************************************************
 Move BAS data into the DataIOIndividualPlan table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOIndividualPlan table'

INSERT INTO	DataIOIndividualPlan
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
		,t.ClaimantCustomerID					-- [SubscriberID]
		,t.ClaimantCustomerID					-- [MemberID]
		
		,I.ClaimID                          	-- [ClaimID]
		,I.PlanID                           	-- [PlanID]
		,I.BeginRowDate                     	-- [BeginRowDate]
		,I.EndRowDate                       	-- [EndRowDate]
		,I.RowCreateDate                    	-- [RowCreateDate]
		,I.AgreementID                      	-- [AgreementID]
		,I.PackageID                        	-- [PackageID]
		,I.ProductID                        	-- [ProductID]
		,I.ProductEligibilityGroupID        	-- [ProductEligibilityGroupID]
		,I.EligibilityGroupLabelCode        	-- [EligibilityGroupLabelCode]
		,I.ChoiceID                         	-- [ChoiceID]
		,I.PlanLevelCode                    	-- [PlanLevelCode]
		,I.UserCreateID                     	-- [UserCreateID]
		,I.UserUpdateID                     	-- [UserUpdateID]
		,I.InvalidReasonCode                	-- [InvalidReasonCode]
		,I.ExtractDate                      	-- [ExtractDate]	
FROM basIndividualPlan I
	INNER JOIN #t t
		ON I.ClaimID = t.ClaimID 
WHERE I.mapJobID = @intJobID
	
DROP TABLE #t
	 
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
