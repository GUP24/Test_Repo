CREATE PROCEDURE [STAGE].[tranf_cra_cp_Create] 
       ( 
   @map_client_id INT, 
        @map_job_id  INT 
       ,@map_queue_id  INT =0 
       ,@debug  BIT  =0 
       ) 
 
AS 
 
 
 
/****************************************************** 
Procedure         : tranf_cra_cp_Create 
 
Purpose           : This SP will populate the standard Transform Tables associated with the partular job/interface type 
 
Input parameters  : @map_client_id,@map_job_id ,@map_queue_id, @debug 
 
Output parameters : None 
 
Return code       : None 
 
Dependencies      : None 
 
Revision history  : 
 
Date       Author    Reference   Change Description 
03/01/13	G FINN   QC#			Initial version 
 
*******************************************************/ 
 
 
DECLARE @sp_name   VARCHAR(100) 
DECLARE @log_Message   VARCHAR(255) 
DECLARE @error_message   VARCHAR(1000) 
DECLARE @reg_value   VARCHAR(255) 
DECLARE @pay_frequency INT 
DECLARE @pay_start_date   DATETIME 
DECLARE @pay_end_date   DATETIME 
DECLARE @run_date   DATETIME 
 
BEGIN TRY 
 
 
SELECT @sp_name = OBJECT_NAME(@@PROCID) 
 
/****************************************************************** 
  Set Run Date 
*******************************************************************/ 
SET @log_Message = 'Get Run Date' 
 
EXEC sp_mapGetDBRegValue @map_client_id, 
       @map_job_id , 
       'JobRunDate', 
       @reg_value OUTPUT 
 
IF (@reg_value IS NULL OR ISDATE(@reg_value) = 0) 
BEGIN 
 SET @run_date = GetDate() 
END 
ELSE 
BEGIN 
 SET @run_date = CONVERT(datetime, @reg_value) 
END 
 
SET @reg_value = NULL 
 
EXEC sp_dp_LogDataProcessorState @map_job_id , @map_queue_id, 0, @sp_name, @log_Message 
 
 
/****************************************************************** 
  Get CPPaymentsFrequency Registry Value 
*******************************************************************/ 
 
SET @log_Message = 'Get CPPaymentsFrequency Registry Value' 
 
EXEC sp_mapGetDBRegValue @map_client_id, 
       @map_job_id , 
       'CPPaymentsFrequency', 
       @reg_value OUTPUT 
 
IF (ISNUMERIC(@reg_value) = 1) 
BEGIN 
 SET @pay_frequency = CONVERT(int, @reg_value) 
 
 IF (@pay_frequency = 5)  --Monthly 
 BEGIN 
  SET @pay_start_date = DATEADD(MONTH, DATEDIFF(MONTH, 0, @run_date) - 1,0) 
  SET @pay_end_date = DATEADD(MONTH, DATEDIFF(MONTH, 0, @run_date),0) 
  SET @pay_end_date = DATEADD(ms, -2, @pay_end_date) 
 END 
 ELSE IF (@pay_frequency = 7) --Quarterly 
 BEGIN 
  SET @pay_start_date = DATEADD(QUARTER, DATEDIFF(QUARTER, 0, @run_date) - 1,0) 
  SET @pay_end_date = DATEADD(QUARTER, DATEDIFF(QUARTER, 0, @run_date),0) 
  SET @pay_end_date = DATEADD(ms, -2, @pay_end_date) 
 END 
 ELSE IF (@pay_frequency = 10) --Semi Annual 
 BEGIN 
  SET @pay_start_date = DATEADD(MONTH, DATEDIFF(MONTH, 0, @run_date) - 6,0) 
  SET @pay_end_date = DATEADD(MONTH, DATEDIFF(MONTH, 0, @run_date),0) 
  SET @pay_end_date = DATEADD(ms, -2, @pay_end_date) 
 END 
 ELSE 
 BEGIN 
  SET @log_Message = 'Error - Expecting 5,7, or 10 as the value for the CPPaymentsFrequency Job Registry Key' 
  EXEC sp_dp_LogDataProcessorState @map_job_id , @map_queue_id, 0, @sp_name, @log_Message 
  RAISERROR(@log_Message, 16, 1) 
  RETURN 
 END 
END 
ELSE 
BEGIN 
 SET @log_Message = 'Error - Expecting numeric value for the CPPaymentsFrequency Job Registry Key' 
 EXEC sp_dp_LogDataProcessorState @map_job_id , @map_queue_id, 0, @sp_name, @log_Message 
 RAISERROR(@log_Message, 16, 1) 
 RETURN 
END 
 
SET @reg_value = NULL 
 
EXEC sp_dp_LogDataProcessorState @map_job_id , @map_queue_id, 0, @sp_name, @log_Message 
 
 
/************************************************************************* 
 Create Temp Table with ClaimIDs and ClaimantCustomerIDs 
*************************************************************************/ 
 
SET @log_Message = 'Create Temp Table with ClaimIDs and ClaimantCustomerIDs' 
 
SELECT DISTINCT IA.ClaimantCustomerID, IA.ClaimID, CP.ClaimPaymentID INTO #t 
FROM basIndividualAgreement IA 
 INNER JOIN basClaim C 
  ON IA.ClaimID = C.ClaimID 
  AND IA.mapJobID = C.mapJobID 
 INNER JOIN basClaimStatus CS 
  ON IA.ClaimID = CS.ClaimID 
  AND IA.mapJobID  = CS.mapJobID 
 INNER JOIN carOCIBASClaimStatusMapping M 
  ON M.BASEventCode = CS.ClaimStatusEventCode 
  AND M.BASTypeCode = CS.ClaimStatusTypeCode 
  AND M.BASReasonCode = CS.ClaimStatusReasonCode 
 INNER JOIN mapJobBASPolicy P 
  ON IA.PolicyID = P.basPolicyID 
  AND IA.mapJobID  = P.mapJobID 
 LEFT JOIN basClaimPayment CP 
  ON IA.ClaimID = CP.ClaimID 
  AND IA.mapJobID  = CP.mapJobID 
  AND CP.ClaimPaymentRecordCreateTimestamp >= ISNULL(P.cpHistoricalDate, '1900-01-01') 
WHERE IA.mapJobID  = @map_job_id 
 AND C.RowCreateDate >= ISNULL(P.cpHistoricalDate, '1900-01-01') 
 AND M.OCIStatusReason NOT IN ('Marked Up In Error') 
 AND C.AdminAreaCode NOT IN ('LIF') 
 
CREATE NONCLUSTERED INDEX IDX_t ON #t (ClaimantCustomerID, ClaimID, ClaimPaymentID) 
 
EXEC sp_dp_LogDataProcessorState @map_job_id , @map_queue_id, 0, @sp_name, @log_Message 
 
 
/************************************************************************* 
 Move BAS data into the transf_cra_cp_member table 
*************************************************************************/ 
 
SET  @log_Message = 'Move BAS data into the transf_cra_cp_member table' 
 
INSERT INTO transf_cra_cp_member 
( 
  [map_job_id] 
 ,[map_queue_id] 
 ,[subscriber_id] 
 ,[member_id] 
 ,[ssn] 
 ,[birth_date] 
 ,[death_date] 
 ,[gender_code] 
 ,[name_prefix] 
 ,[name_first] 
 ,[name_middle] 
 ,[name_last] 
 ,[name_suffix] 
 ,[address1] 
 ,[address2] 
 ,[City] 
 ,[State] 
 ,[Zip] 
 ,[County] 
) 
SELECT DISTINCT 
   @map_job_id       -- [map_job_id ] 
  ,@map_queue_id      -- [map_queue_id] 
  ,Tmp.ClaimantCustomerID     -- [SubscriberID] 
  ,Tmp.ClaimantCustomerID     -- [MemberID] 
  ,TaxPayer.TaxPayerID     -- [SSN] 
  ,Individual.BirthDate     -- [BirthDate] 
  ,Individual.DeathDate     -- [DeathDate] 
  ,Individual.GenderCode     -- [GenderCode] 
   ,IName.PrefixCode      -- [NamePrefix] 
  ,IName.FirstName      -- [NameFirst] 
  ,IName.MiddleName      -- [NameMiddle] 
  ,IName.LastName       -- [NameLast] 
  ,IName.SuffixText      -- [NameSuffix] 
  ,IAddress.FirstLineAddress    -- [Address1] 
  ,IAddress.SecondLineAddress    -- [Address2] 
  ,IAddress.CityName      -- [City] 
  ,IAddress.SecondaryJurisdictionCode  -- [State] 
  ,IAddress.PostalCode     -- [Zip] 
  ,IAddress.CountyCode     -- [County] 
 
FROM #t Tmp 
 INNER JOIN basIndividual Individual 
  ON Tmp.ClaimantCustomerID = Individual.CustomerID 
 INNER JOIN basTaxPayerID TaxPayer 
  ON Tmp.ClaimantCustomerID = TaxPayer.CustomerID 
 INNER JOIN basIndividualName IName 
  ON Tmp.ClaimantCustomerID = IName.CustomerID 
 LEFT JOIN basIndividualAddress IAddress 
  ON Tmp.ClaimantCustomerID = IAddress.CustomerID 
WHERE IAddress.LocationStatusCode = 'PMN' 
 AND Individual.mapJobID  = @map_job_id 
 AND IName.mapJobID  = @map_job_id 
 AND IAddress.mapJobID  = @map_job_id 
 AND TaxPayer.mapJobID  = @map_job_id 
 
-- Use Temporary Address When 
-- 1. BeginDate is not blank and EndDate is blank 
-- OR 
-- 2. BeginDate is not blank and EndDate is within the reporting period 
UPDATE M 
SET Address1 = IAddress.FirstLineAddress, 
 Address2 = IAddress.SecondLineAddress, 
 City = IAddress.CityName, 
 State = IAddress.SecondaryJurisdictionCode, 
 Zip = IAddress.PostalCode, 
 County = IAddress.CountyCode 
FROM transf_cra_cp_member M 
 INNER JOIN basIndividualAddress IAddress 
  ON M.map_job_id   = IAddress.mapJobID 
  AND M.member_id = IAddress.CustomerID 
WHERE M.map_job_id   = @map_job_id 
 AND IAddress.LocationStatusCode = 'TMP' 
 AND IAddress.BeginDate IS NOT NULL 
 AND ((IAddress.EndDate IS NULL) 
   OR 
   (ISNULL(IAddress.EndDate, '1900-01-01') BETWEEN @pay_start_date AND @pay_end_date)) 
 
EXEC sp_dp_LogDataProcessorState @map_job_id , @map_queue_id, 0, @sp_name, @log_Message, 1, -1, @@ERROR 
 
 
/************************************************************************* 
 Move BAS data into the transf_cra_cp_claim table 
*************************************************************************/ 
 
SET  @log_Message = 'Move BAS data into the transf_cra_cp_claim table' 
 
INSERT INTO transf_cra_cp_claim 
  ([map_job_id] 
  ,[map_queue_id] 
  ,[subscriber_id] 
  ,[member_id] 
  ,[claim_id] 
  ,[begin_row_date] 
  ,[end_row_date] 
  ,[row_create_date] 
  ,[user_create_id] 
  ,[user_update_id] 
  ,[claimant_customer_id] 
  ,[user_id] 
  ,[admin_area_code] 
  ,[user_group_id] 
  ,[claim_receive_date] 
  ,[employee_form_receive_code] 
  ,[employer_form_receive_code] 
  ,[medical_information_receive_code] 
  ,[claim_source_system_code] 
  ,[source_system_claim_id] 
  ,[upc_employee_policy_code] 
  ,[claim_litigation] 
  ,[claim_edit_code] 
  ,[last_payment_end_date] 
  ,[claim_file_location_code] 
  ,[claim_conversion_date] 
  ,[lead_day_quantity] 
  ,[recurrent_claim_fica_component_code] 
  ,[claim_phase_code] 
  ,[cash_flow_plus_indicator_code] 
  ,[buyout_indicator_code] 
  ,[takeover_claim_indicator_code] 
  ,[claim_information_complete_date] 
  ,[claim_type_code] 
  ,[claim_payment_frequency_code] 
  ,[life_claimed_amount] 
  ,[add_claimant_amount] 
  ,[group_universal_life_indicator_code] 
  ,[reinsurance_indicator_code] 
  ,[extract_date] 
  ,[navilink_indicator_code] 
  ,[insuring_entity_code] 
  ,[ccp_platform_indicator_code]) 
SELECT DISTINCT 
   @map_job_id       -- [map_job_id ] 
  ,@map_queue_id      -- [map_queue_id] 
  ,Tmp.ClaimantCustomerID     -- [SubscriberID] 
  ,Tmp.ClaimantCustomerID     -- [MemberID] 
 
  ,C.ClaimID                           -- [ClaimID] 
  ,C.BeginRowDate                      -- [BeginRowDate] 
  ,C.EndRowDate                        -- [EndRowDate] 
  ,C.RowCreateDate                     -- [RowCreateDate] 
  ,C.UserCreateID                      -- [UserCreateID] 
  ,C.UserUpdateID                      -- [UserUpdateID] 
  ,C.ClaimantCustomerID                -- [ClaimantCustomerID] 
  ,C.UserID                            -- [UserID] 
  ,C.AdminAreaCode                     -- [AdminAreaCode] 
  ,C.UserGroupID                       -- [UserGroupID] 
  ,C.ClaimReceiveDate                  -- [ClaimReceiveDate] 
  ,C.EmployeeFormReceiveCode           -- [EmployeeFormReceiveCode] 
  ,C.EmployerFormReceiveCode           -- [EmployerFormReceiveCode] 
  ,C.MedicalInformationReceiveCode     -- [MedicalInformationReceiveCode] 
  ,C.ClaimSourceSystemCode             -- [ClaimSourceSystemCode] 
  ,C.SourceSystemClaimID   -- [SourceSystemClaimID] 
  ,C.UPCEmployeePolicyCode             -- [UPCEmployeePolicyCode] 
  ,C.ClaimLitigation                   -- [ClaimLitigation] 
  ,C.ClaimEditCode                     -- [ClaimEditCode] 
  ,C.LastPaymentEndDate                -- [LastPaymentEndDate] 
  ,C.ClaimFileLocationCode             -- [ClaimFileLocationCode] 
  ,C.ClaimConversionDate               -- [ClaimConversionDate] 
  ,C.LeadDayQuantity                   -- [LeadDayQuantity] 
  ,C.RecurrentClaimFICAComponentCode   -- [RecurrentClaimFICAComponentCode] 
  ,C.ClaimPhaseCode                    -- [ClaimPhaseCode] 
  ,C.CashFlowPlusIndicatorCode         -- [CashFlowPlusIndicatorCode] 
  ,C.BuyoutIndicatorCode               -- [BuyoutIndicatorCode] 
  ,C.TakeoverClaimIndicatorCode        -- [TakeoverClaimIndicatorCode] 
  ,C.ClaimInformationCompleteDate      -- [ClaimInformationCompleteDate] 
  ,C.ClaimTypeCode                     -- [ClaimTypeCode] 
  ,C.ClaimPaymentFrequencyCode         -- [ClaimPaymentFrequencyCode] 
  ,C.LifeClaimedAmount                 -- [LifeClaimedAmount] 
  ,C.ADDClaimantAmount                 -- [ADDClaimantAmount] 
  ,C.GroupUniversalLifeIndicatorCode   -- [GroupUniversalLifeIndicatorCode] 
  ,C.ReinsuranceIndicatorCode          -- [ReinsuranceIndicatorCode] 
  ,C.ExtractDate                       -- [ExtractDate] 
  ,C.NavilinkIndicatorCode             -- [NavilinkIndicatorCode] 
  ,C.InsuringEntityCode                -- [InsuringEntityCode] 
  ,C.CCPPlatformIndicatorCode          -- [CCPPlatformIndicatorCode] 
FROM basClaim C 
 INNER JOIN #t Tmp 
  ON Tmp.ClaimID = C.ClaimID 
WHERE C.mapJobID  = @map_job_id 
 
EXEC sp_dp_LogDataProcessorState @map_job_id , @map_queue_id, 0, @sp_name, @log_Message 
 
 
 
/************************************************************************* 
 Move BAS data into the transf_cra_cp_claim_payment table 
*************************************************************************/ 
 
SET @log_Message = 'Move BAS data into the transf_cra_cp_claim_payment table' 
 
INSERT INTO transf_cra_cp_claim_payment 
  ([map_job_id] 
  ,[map_queue_id] 
  ,[subscriber_id] 
  ,[member_id] 
  ,[claim_id] 
  ,[claim_payment_id] 
  ,[begin_row_date] 
  ,[end_row_date] 
  ,[claim_payment_record_create_timestamp] 
  ,[service_type_code] 
  ,[payment_type_code] 
  ,[payment_schedule_User_id] 
  ,[approver_user_id] 
  ,[company_fund_code] 
  ,[company_fund_bank_id] 
  ,[company_fund_bank_sequence_id] 
  ,[claim_payment_transmission_method_code] 
  ,[direct_deposit_code] 
  ,[claim_payment_amount] 
  ,[payee_customer_id] 
  ,[payee_internal_sequence_id] 
  ,[routing_method_code] 
  ,[reissue_code] 
  ,[payment_period_begin_date] 
  ,[payment_period_end_date] 
  ,[claim_payment_display_id] 
  ,[policy_fica_match_indicator_code] 
  ,[alternate_funding_type_code] 
  ,[check_date] 
  ,[extract_date]) 
SELECT DISTINCT 
   @map_job_id       -- [map_job_id ] 
  ,@map_queue_id      -- [map_queue_id] 
  ,Tmp.ClaimantCustomerID     -- [SubscriberID] 
  ,Tmp.ClaimantCustomerID     -- [MemberID] 
 
  ,C.ClaimID                           -- [ClaimID] 
  ,C.ClaimPaymentID                    -- [ClaimPaymentID] 
  ,C.BeginRowDate                      -- [BeginRowDate] 
  ,C.EndRowDate                        -- [EndRowDate] 
  ,C.ClaimPaymentRecordCreateTimestamp -- [ClaimPaymentRecordCreateTimestamp] 
  ,C.ServiceTypeCode                   -- [ServiceTypeCode] 
  ,C.PaymentTypeCode                   -- [PaymentTypeCode] 
  ,C.PaymentScheduleUserID             -- [PaymentScheduleUserID] 
  ,C.ApproverUserID                    -- [ApproverUserID] 
  ,C.CompanyFundCode                   -- [CompanyFundCode] 
  ,C.CompanyFundBankID                 -- [CompanyFundBankID] 
  ,C.CompanyFundBankSequenceID         -- [CompanyFundBankSequenceID] 
  ,C.ClaimPaymentTransmissionMethodCode -- [ClaimPaymentTransmissionMethodCode] 
  ,C.DirectDepositCode                 -- [DirectDepositCode] 
  ,C.ClaimPaymentAmount                -- [ClaimPaymentAmount] 
  ,C.PayeeCustomerID                   -- [PayeeCustomerID] 
  ,C.PayeeInternalSequenceID           -- [PayeeInternalSequenceID] 
  ,C.RoutingMethodCode                 -- [RoutingMethodCode] 
  ,C.ReissueCode                       -- [ReissueCode] 
  ,C.PaymentPeriodBeginDate            -- [PaymentPeriodBeginDate] 
  ,C.PaymentPeriodEndDate              -- [PaymentPeriodEndDate] 
  ,C.ClaimPaymentDisplayID             -- [ClaimPaymentDisplayID] 
  ,C.PolicyFICAMatchIndicatorCode      -- [PolicyFICAMatchIndicatorCode] 
  ,C.AlternateFundingTypeCode          -- [AlternateFundingTypeCode] 
  ,C.CheckDate                         -- [CheckDate] 
  ,C.ExtractDate                       -- [ExtractDate] 
FROM basClaimPayment C 
 INNER JOIN #t Tmp 
  ON C.ClaimID = Tmp.ClaimID 
  AND C.ClaimPaymentID = Tmp.ClaimPaymentID 
WHERE C.mapjobid  = @map_job_id 
 
EXEC sp_dp_LogDataProcessorState @map_job_id , @map_queue_id, 0, @sp_name, @log_Message 
 
 
 
/************************************************************************* 
 Move BAS data into the transf_cra_cp_claimant_info table 
*************************************************************************/ 
 
SET  @log_Message = 'Move BAS data into the transf_cra_cp_claimant_info table' 
 
INSERT INTO transf_cra_cp_claimant_info 
  ([map_job_id] 
  ,[map_queue_id] 
  ,[subscriber_id] 
  ,[member_id] 
  ,[claim_id] 
  ,[begin_row_date] 
  ,[end_row_date] 
  ,[user_create_id] 
  ,[claimant_customer_id] 
  ,[claimant_insured_relationship_type_code] 
  ,[disability_event_code] 
  ,[occupation_related_code] 
  ,[primary_diagnosis_code] 
  ,[secondary_diagnosis_code] 
  ,[disability_begin_date] 
  ,[claim_resolution_expected_date] 
  ,[first_treatment_date] 
  ,[first_hospitalization_begin_date] 
  ,[actual_maternity_delivery_date] 
  ,[disability_certify_end_date] 
  ,[bas_occupation_code] 
  ,[job_Title_text] 
  ,[work_Level_code] 
  ,[part_time_rtw_date] 
  ,[last_work_date] 
  ,[full_time_rtw_date] 
  ,[loss_date] 
  ,[event_cause_code] 
  ,[catastrophic_event_code] 
  ,[student_indicator_code] 
  ,[handicapped_indicator_code] 
  ,[extract_date]) 
SELECT DISTINCT 
   @map_job_id       -- [map_job_id ] 
  ,@map_queue_id      -- [map_queue_id] 
  ,Tmp.ClaimantCustomerID     -- [SubscriberID] 
  ,Tmp.ClaimantCustomerID     -- [MemberID] 
 
  ,C.ClaimID                           -- [ClaimID] 
  ,C.BeginRowDate                      -- [BeginRowDate] 
,C.EndRowDate                        -- [EndRowDate] 
  ,C.UserCreateID                      -- [UserCreateID] 
  ,C.ClaimantCustomerID                -- [ClaimantCustomerID] 
  ,C.ClaimantInsuredRelationshipTypeCode -- [ClaimantInsuredRelationshipTypeCode] 
  ,C.DisabilityEventCode               -- [DisabilityEventCode] 
  ,C.OccupationRelatedCode -- [OccupationRelatedCode] 
  ,C.PrimaryDiagnosisCode              -- [PrimaryDiagnosisCode] 
  ,C.SecondaryDiagnosisCode            -- [SecondaryDiagnosisCode] 
  ,C.DisabilityBeginDate               -- [DisabilityBeginDate] 
  ,C.ClaimResolutionExpectedDate       -- [ClaimResolutionExpectedDate] 
  ,C.FirstTreatmentDate                -- [FirstTreatmentDate] 
  ,C.FirstHospitalizationBeginDate     -- [FirstHospitalizationBeginDate] 
  ,C.ActualMaternityDeliveryDate       -- [ActualMaternityDeliveryDate] 
  ,C.DisabilityCertifyEndDate          -- [DisabilityCertifyEndDate] 
  ,C.BASOccupationCode                 -- [BASOccupationCode] 
  ,C.JobTitleText                      -- [JobTitleText] 
  ,C.WorkLevelCode                     -- [WorkLevelCode] 
  ,C.ParttimeRTWDate                   -- [ParttimeRTWDate] 
  ,C.LastWorkDate                      -- [LastWorkDate] 
  ,C.FulltimeRTWDate                   -- [FulltimeRTWDate] 
  ,C.LossDate                          -- [LossDate] 
  ,C.EventCauseCode                    -- [EventCauseCode] 
  ,C.CatastrophicEventCode             -- [CatastrophicEventCode] 
  ,C.StudentIndicatorCode              -- [StudentIndicatorCode] 
  ,C.HandicappedIndicatorCode          -- [HandicappedIndicatorCode] 
  ,C.ExtractDate                       -- [ExtractDate] 
FROM basClaimantInfo C 
 INNER JOIN #t Tmp 
  ON C.ClaimID = Tmp.ClaimID 
WHERE C.map_job_id  = @map_job_id 
 
EXEC sp_dp_LogDataProcessorState @map_job_id , @map_queue_id, 0, @sp_name, @log_Message, 1, -1, @@ERROR 
 
 
 
/************************************************************************* 
 Move BAS data into the transf_cra_cp_claimPaymentDetail table 
*************************************************************************/ 
 
SET  @log_Message = 'Move BAS data into the transf_cra_cp_claimPaymentDetail table' 
 
INSERT INTO transf_cra_cp_claim_payment_detail 
  ([map_job_id] 
  ,[map_queue_id] 
  ,[subscriber_id] 
  ,[member_id] 
  ,[claim_id] 
  ,[claim_payment_id] 
  ,[begin_row_date] 
  ,[end_row_date] 
  ,[component_code] 
  ,[begin_date] 
  ,[secondary_jurisdiction_code] 
  ,[secondary_jurisdiction_type_code] 
  ,[end_date] 
  ,[component_amount] 
  ,[advise_to_pay_service_benefit_percent] 
  ,[eob_text_id] 
  ,[extract_date]) 
SELECT DISTINCT 
   @map_job_id       -- [map_job_id ] 
  ,@map_queue_id      -- [map_queue_id] 
  ,Tmp.ClaimantCustomerID     -- [SubscriberID] 
  ,Tmp.ClaimantCustomerID     -- [MemberID] 
 
  ,C.ClaimID                           -- [ClaimID] 
  ,C.ClaimPaymentID                    -- [ClaimPaymentID] 
  ,C.BeginRowDate                      -- [BeginRowDate] 
  ,C.EndRowDate                        -- [EndRowDate] 
  ,C.ComponentCode                     -- [ComponentCode] 
  ,C.BeginDate                         -- [BeginDate] 
  ,C.SecondaryJurisdictionCode         -- [SecondaryJurisdictionCode] 
  ,C.SecondaryJurisdictionTypeCode     -- [SecondaryJurisdictionTypeCode] 
  ,C.EndDate                           -- [EndDate] 
  ,C.ComponentAmount                   -- [ComponentAmount] 
  ,C.AdvisetoPayServiceBenefitPercent  -- [AdvisetoPayServiceBenefitPercent] 
  ,C.EOBTextID                         -- [EOBTextID] 
  ,C.ExtractDate                       -- [ExtractDate] 
FROM basClaimPaymentDetail C 
 INNER JOIN #t Tmp 
  ON C.ClaimID = Tmp.ClaimID 
  AND C.ClaimPaymentID = Tmp.ClaimPaymentID 
WHERE C.mapjobid  = @map_job_id 
 
EXEC sp_dp_LogDataProcessorState @map_job_id , @map_queue_id, 0, @sp_name, @log_Message, 1, -1, @@ERROR 
 
 
/************************************************************************* 
 Move BAS data into the transf_cra_cp_claimPaymentStatus table 
*************************************************************************/ 
 
SET  @log_Message = 'Move BAS data into the transf_cra_cp_claimPaymentStatus table' 
 
INSERT INTO transf_cra_cp_claim_payment_status 
  ([map_job_id] 
  ,[map_queue_id] 
  ,[subscriber_id] 
  ,[member_id]
  ,[claim_id] 
  ,[claim_payment_id] 
  ,[payment_status_record_create_timestamp] 
  ,[begin_row_date] 
  ,[end_row_date] 
  ,[user_create_id] 
  ,[claim_payment_status_code] 
  ,[source_module_id] 
  ,[batch_cycle_date] 
  ,[extract_date]) 
SELECT DISTINCT 
  @map_job_id       -- [map_job_id ] 
  ,@map_queue_id      -- [map_queue_id] 
  ,Tmp.ClaimantCustomerID     -- [SubscriberID] 
  ,Tmp.ClaimantCustomerID     -- [MemberID] 
 
  ,C.ClaimID                           -- [ClaimID] 
  ,C.ClaimPaymentID                    -- [ClaimPaymentID] 
  ,C.PaymentStatusRecordCreateTimestamp -- [PaymentStatusRecordCreateTimestamp] 
  ,C.BeginRowDate                      -- [BeginRowDate] 
  ,C.EndRowDate                        -- [EndRowDate] 
  ,C.UserCreateID                      -- [UserCreateID] 
  ,C.ClaimPaymentStatusCode            -- [ClaimPaymentStatusCode] 
  ,C.SourceModuleID                    -- [SourceModuleID] 
  ,C.BatchCycleDate                    -- [BatchCycleDate] 
  ,C.ExtractDate                       -- [ExtractDate] 
FROM basClaimPaymentStatus C 
 INNER JOIN #t Tmp 
  ON C.ClaimID = Tmp.ClaimID 
  AND C.ClaimPaymentID = Tmp.ClaimPaymentID 
WHERE C.mapjobid  = @map_job_id 
 
/************************************************************************* 
 Move BAS data into the transf_cra_cp_individual_agreement table 
*************************************************************************/ 
 
SET  @log_Message = 'Move BAS data into the transf_cra_cp_individual_agreement table' 
 
INSERT INTO transf_cra_cp_individual_agreement 
  ([map_job_id] 
  ,[map_queue_id] 
  ,[subscriber_id] 
  ,[member_id] 
  ,[claim_id] 
  ,[begin_row_date] 
  ,[end_row_date] 
  ,[row_create_date] 
  ,[administration_area_code] 
  ,[user_create_id] 
  ,[user_update_id] 
  ,[invalid_reason_code] 
  ,[claimant_customer_id] 
  ,[individual_coverage_selection_date] 
  ,[policy_automated_system_code] 
  ,[coverage_automated_system_code] 
  ,[individual_coverage_effective_date] 
  ,[policy_id] 
  ,[division_id] 
  ,[temporary_insurance_indicator_code] 
  ,[anti_selection_Indicator_code] 
  ,[individual_coverage_termination_date] 
  ,[report_location_customer_id] 
  ,[report_location_internal_sequence_id] 
  ,[report_group_id] 
  ,[pay_group_id] 
  ,[ccp_bill_control_identifier] 
  ,[ccp_section_mumber_identifier] 
  ,[ccp_individual_agreement_identifier] 
  ,[ccp_portability_indicator] 
  ,[d_rns] 
  ,[extract_date]) 
SELECT DISTINCT 
@map_job_id       -- [map_job_id ] 
  ,@map_queue_id      -- [map_queue_id]
   ,I.ClaimantCustomerID     -- [MemberID] 
  ,I.ClaimantCustomerID     -- [MemberID] 
 
  ,I.ClaimID   -- [ClaimID] 
  ,I.BeginRowDate                      -- [BeginRowDate] 
  ,I.EndRowDate                        -- [EndRowDate] 
  ,I.RowCreateDate                     -- [RowCreateDate] 
  ,I.AdministrationAreaCode            -- [AdministrationAreaCode] 
  ,I.UserCreateID                      -- [UserCreateID] 
  ,I.UserUpdateID                      -- [UserUpdateID] 
  ,I.InvalidReasonCode                 -- [InvalidReasonCode] 
  ,I.ClaimantCustomerID                -- [ClaimantCustomerID] 
  ,I.IndividualCoverageSelectionDate   -- [IndividualCoverageSelectionDate] 
  ,I.PolicyAutomatedSystemCode         -- [PolicyAutomatedSystemCode] 
  ,I.CoverageAutomatedSystemCode       -- [CoverageAutomatedSystemCode] 
  ,I.IndividualCoverageEffectiveDate   -- [IndividualCoverageEffectiveDate] 
  ,I.PolicyID                          -- [PolicyID] 
  ,I.DivisionID                        -- [DivisionID] 
  ,I.TemporaryInsuranceIndicatorCode   -- [TemporaryInsuranceIndicatorCode] 
  ,I.AntiSelectionIndicatorCode        -- [AntiSelectionIndicatorCode] 
  ,I.IndividualCoverageTerminationDate -- [IndividualCoverageTerminationDate] 
  ,I.ReportLocationCustomerID          -- [ReportLocationCustomerID] 
  ,I.ReportLocationInternalSequenceID  -- [ReportLocationInternalSequenceID] 
  ,I.ReportGroupID                     -- [ReportGroupID] 
  ,I.PayGroupID                        -- [PayGroupID] 
  ,I.CCPBillControlIdentifier          -- [CCPBillControlIdentifier] 
  ,I.CCPSectionNumberIdentifier        -- [CCPSectionNumberIdentifier] 
  ,I.CCPIndividualAgreementIdentifier  -- [CCPIndividualAgreementIdentifier] 
  ,I.CCPPortabilityIndicator           -- [CCPPortabilityIndicator] 
  ,I.D_RNS                             -- [D_RNS] 
  ,I.ExtractDate                       -- [ExtractDate] 
FROM basIndividualAgreement I 
 INNER JOIN #t Tmp 
  ON I.ClaimID = Tmp.ClaimID 
  AND I.ClaimantCustomerID = Tmp.ClaimantCustomerID 
WHERE I.mapjobid  = @map_job_id 
 
EXEC sp_dp_LogDataProcessorState @map_job_id , @map_queue_id, 0, @sp_name, @log_Message, 1, -1, @@ERROR 
 
 
 
 
/************************************************************************* 
 Move BAS data into the transf_cra_cp_individual_plan table 
*************************************************************************/ 
 
SET  @log_Message = 'Move BAS data into the transf_cra_cp_individual_plan table' 
 
INSERT INTO transf_cra_cp_individual_plan 
  ([map_job_id] 
  ,[map_queue_id] 
  ,[subscriber_id] 
  ,[member_id] 
  ,[claim_id] 
  ,[plan_id] 
  ,[begin_row_date] 
  ,[end_row_date] 
  ,[row_create_date] 
  ,[agreement_id] 
  ,[package_id] 
  ,[product_id] 
  ,[product_eligibility_group_id] 
  ,[eligibility_group_label_code] 
  ,[choice_id] 
  ,[plan_level_code] 
  ,[user_create_id] 
  ,[user_update_id] 
  ,[invalid_reason_code] 
  ,[extract_date]) 
SELECT DISTINCT 
   @map_job_id       -- [map_job_id ] 
  ,@map_queue_id      -- [map_queue_id] 
  ,Tmp.ClaimantCustomerID     -- [SubscriberID] 
  ,Tmp.ClaimantCustomerID     -- [MemberID] 
 
  ,I.ClaimID        -- [ClaimID] 
  ,I.PlanID        -- [PlanID] 
  ,I.BeginRowDate       -- [BeginRowDate] 
  ,I.EndRowDate       -- [EndRowDate] 
  ,I.RowCreateDate      -- [RowCreateDate] 
  ,I.AgreementID       -- [AgreementID] 
  ,I.PackageID       -- [PackageID] 
  ,I.ProductID       -- [ProductID] 
  ,I.ProductEligibilityGroupID   -- [ProductEligibilityGroupID] 
  ,I.EligibilityGroupLabelCode   -- [EligibilityGroupLabelCode] 
  ,I.ChoiceID        -- [ChoiceID] 
  ,I.PlanLevelCode      -- [PlanLevelCode] 
  ,I.UserCreateID       -- [UserCreateID] 
  ,I.UserUpdateID       -- [UserUpdateID] 
  ,I.InvalidReasonCode     -- [InvalidReasonCode] 
  ,I.ExtractDate       -- [ExtractDate] 
FROM basIndividualPlan I 
INNER JOIN #t Tmp 
  ON I.ClaimID = Tmp.ClaimID 
WHERE I.mapjobid  = @map_job_id 
 
EXEC sp_dp_LogDataProcessorState @map_job_id , @map_queue_id, 0, @sp_name, @log_Message, 1, -1, @@ERROR 
 
 
/************************************************************************* 
 Move BAS data into the transf_cra_cp_insured_claim_info table 
*************************************************************************/ 
 
SET  @log_Message = 'Move BAS data into the transf_cra_cp_insured_claim_info table' 
 
INSERT INTO transf_cra_cp_insured_claim_info 
  ([map_job_id] 
  ,[map_queue_id] 
  ,[subscriber_id] 
  ,[member_id] 
  ,[claim_id] 
  ,[begin_row_date] 
  ,[end_row_date] 
  ,[employee_customer_id] 
  ,[employee_hire_date] 
  ,[retiree_indicator_code] 
  ,[employee_id] 
  ,[row_create_date] 
  ,[user_create_id] 
  ,[user_update_id] 
  ,[extract_date]) 
SELECT DISTINCT 
   @map_job_id       -- [map_job_id ] 
  ,@map_queue_id      -- [map_queue_id] 
  ,Tmp.ClaimantCustomerID     -- [SubscriberID] 
  ,Tmp.ClaimantCustomerID     -- [MemberID] 
 
  ,I.ClaimID                           -- [ClaimID] 
  ,I.BeginRowDate                      -- [BeginRowDate] 
  ,I.EndRowDate                        -- [EndRowDate] 
  ,I.EmployeeCustomerID                -- [EmployeeCustomerID] 
  ,I.EmployeeHireDate                  -- [EmployeeHireDate] 
  ,I.RetireeIndicatorCode              -- [RetireeIndicatorCode] 
  ,I.EmployeeID                        -- [EmployeeID] 
  ,I.RowCreateDate                     -- [RowCreateDate] 
  ,I.UserCreateID                      -- [UserCreateID] 
  ,I.UserUpdateID                      -- [UserUpdateID] 
  ,I.ExtractDate                       -- [ExtractDate] 
FROM basInsuredClaimInfo I 
 INNER JOIN #t Tmp 
  ON I.ClaimID = Tmp.ClaimID 
WHERE I.mapjobid  = @map_job_id 
 
EXEC sp_dp_LogDataProcessorState @map_job_id , @map_queue_id, 0, @sp_name, @log_Message, 1, -1, @@ERROR 
 
 
 
/************************************************************************* 
 Move BAS data into the transf_cra_cp_claim_std table 
*************************************************************************/ 
 
SET  @log_Message = 'Move BAS data into the transf_cra_cp_claim_std table' 
 
INSERT INTO transf_cra_cp_claim_std 
  ([map_job_id] 
  ,[map_queue_id] 
   ,[subscriber_id] 
  ,[member_id] 
  ,[Claim_ID] 
  ,[begin_row_date] 
  ,[end_row_date] 
  ,[row_create_date] 
  ,[user_create_id] 
  ,[user_update_id] 
  ,[invalid_reason_code] 
  ,[claimant_customer_id] 
  ,[plan_earnings_amount] 
  ,[earnings_frequency_mode_code] 
  ,[employee_alter_tax_contribution_percent] 
  ,[employee_alter_tax_override_code] 
  ,[plan_elimination_quantity] 
  ,[plan_elimination_mode_code] 
  ,[plan_elimination_period_end_date] 
  ,[duration_basis_code] 
  ,[plan_maximum_duration_quantity] 
  ,[plan_maximum_duration_mode_code] 
  ,[plan_maximum_durationdate] 
  ,[plan_basic_benefit_amount] 
  ,[plan_minimum_benefit_amount] 
  ,[user_elimination_day_quantity] 
  ,[user_elimination_period_end_date] 
  ,[user_maximum_duration_quantity] 
  ,[user_maximum_duration_mode_code] 
  ,[user_maximum_duration_day_quantity] 
  ,[user_maximum_duration_date] 
  ,[cgfs_benefit_percent] 
  ,[work_week_quantity] 
  ,[monthly_basis_code] 
  ,[claim_pay_frequency_code] 
  ,[extract_date]) 
SELECT DISTINCT 
   @map_job_id       -- [map_job_id ] 
  ,@map_queue_id      -- [map_queue_id] 
  ,Tmp.ClaimantCustomerID     -- [SubscriberID] 
  ,Tmp.ClaimantCustomerID     -- [MemberID] 
 
  ,C.ClaimID                           -- [ClaimID] 
  ,C.BeginRowDate                      -- [BeginRowDate] 
  ,C.EndRowDate                        -- [EndRowDate] 
  ,C.RowCreateDate                     -- [RowCreateDate] 
  ,C.UserCreateID                      -- [UserCreateID] 
  ,C.UserUpdateID                      -- [UserUpdateID] 
  ,C.InvalidReasonCode                 -- [InvalidReasonCode] 
  ,C.ClaimantCustomerID                -- [ClaimantCustomerID] 
  ,C.PlanEarningsAmount                -- [PlanEarningsAmount] 
  ,C.EarningsFrequencyModeCode         -- [EarningsFrequencyModeCode] 
  ,C.EmployeeAlterTaxContributionPercent -- [EmployeeAlterTaxContributionPercent] 
  ,C.EmployeeAlterTaxOverrideCode      -- [EmployeeAlterTaxOverrideCode] 
  ,C.PlanEliminationQuantity           -- [PlanEliminationQuantity] 
  ,C.PlanEliminationModeCode           -- [PlanEliminationModeCode] 
  ,C.PlanEliminationPeriodEndDate      -- [PlanEliminationPeriodEndDate] 
  ,C.DurationBasisCode                 -- [DurationBasisCode] 
  ,C.PlanMaximumDurationQuantity       -- [PlanMaximumDurationQuantity] 
  ,C.PlanMaximumDurationModeCode       -- [PlanMaximumDurationModeCode] 
  ,C.PlanMaximumDurationDate           -- [PlanMaximumDurationDate] 
  ,C.PlanBasicBenefitAmount            -- [PlanBasicBenefitAmount] 
  ,C.PlanMinimumBenefitAmount          -- [PlanMinimumBenefitAmount] 
  ,C.UserEliminationDayQuantity        -- [UserEliminationDayQuantity] 
  ,C.UserEliminationPeriodEndDate      -- [UserEliminationPeriodEndDate] 
  ,C.UserMaximumDurationQuantity       -- [UserMaximumDurationQuantity] 
  ,C.UserMaximumDurationModeCode       -- [UserMaximumDurationModeCode] 
  ,C.UserMaximumDurationDayQuantity    -- [UserMaximumDurationDayQuantity] 
  ,C.UserMaximumDurationDate           -- [UserMaximumDurationDate] 
  ,C.CGFSBenefitPercent                -- [CGFSBenefitPercent] 
  ,C.WorkWeekQuantity                  -- [WorkWeekQuantity] 
  ,C.MonthlyBasisCode                  -- [MonthlyBasisCode] 
  ,C.ClaimPayFrequencyCode             -- [ClaimPayFrequencyCode] 
  ,C.ExtractDate                       -- [ExtractDate] 
FROM basSTDClaimCoverage C 
 INNER JOIN #t Tmp 
  ON C.ClaimID = Tmp.ClaimID 
  AND C.ClaimantCustomerID = Tmp.ClaimantCustomerID 
WHERE C.mapjobid  = @map_job_id 
 
EXEC sp_dp_LogDataProcessorState @map_job_id , @map_queue_id, 0, @sp_name, @log_Message, 1, -1, @@ERROR 
 
 
/************************************************************************* 
 Move BAS data into the transf_cra_cp_claim_ltd table 
*************************************************************************/ 
 
SET  @log_Message = 'Move BAS data into the transf_cra_cp_claim_ltd table' 
 
INSERT INTO transf_cra_cp_claim_ltd 
  ([map_job_id] 
  ,[map_queue_id] 
  ,[subscriber_id] 
  ,[member_id] 
  ,[Claim_ID] 
  ,[begin_row_date] 
  ,[end_row_date] 
  ,[row_create_date] 
  ,[user_create_id] 
  ,[user_update_id] 
  ,[invalid_reason_code] 
  ,[claimant_customer_id] 
  ,[plan_earnings_amount] 
  ,[earnings_frequency_mode_code] 
  ,[retirement_prior_year_contribution_amount] 
  ,[employee_alter_tax_contribution_percent] 
  ,[employee_alter_tax_override_code] 
  ,[plan_elimination_quantity] 
  ,[plan_elimination_mode_code] 
  ,[plan_elimination_period_end_date] 
  ,[plan_definition_disability_transition_date] 
  ,[plan_maximum_duration_quantity] 
  ,[user_maximum_duration_mode_code] 
  ,[plan_maximum_duration_date] 
  ,[duration_basis_code] 
  ,[month_end_adjustment_code] 
  ,[interim_plan_duration_date] 
  ,[plan_basic_benefit_amount] 
  ,[plan_minimum_benefit_amount] 
  ,[plan_pension_benefit_amount] 
  ,[rider_type_code] 
  ,[user_maximum_duration_mode_code] 
  ,[user_elimination_day_quantity] 
  ,[user_elimination_period_end_date] 
  ,[user_definition_disability_transition_date] 
  ,[user_maximum_duration_quantity] 
  ,[user_maximum_duration_day_quantity] 
  ,[user_maximum_duration_date] 
  ,[cgfs_benefit_percent] 
  ,[work_week_quantity] 
  ,[monthly_basis_code] 
  ,[claim_pay_frequency_code] 
  ,[plan_duration_remainder_quantity] 
  ,[plan_duration_remainder_mode_code] 
  ,[extract_date]) 
SELECT DISTINCT 
@map_job_id       -- [map_job_id ] 
  ,@map_queue_id      -- [map_queue_id] 
  ,C.ClaimantCustomerID     -- [SubscriberID] 
  ,C.ClaimantCustomerID     -- [MemberID] 
 
  ,C.ClaimID                           -- [ClaimID] 
  ,C.BeginRowDate                      -- [BeginRowDate] 
  ,C.EndRowDate                        -- [EndRowDate] 
  ,C.RowCreateDate                     -- [RowCreateDate] 
  ,C.UserCreateID                      -- [UserCreateID] 
  ,C.UserUpdateID                      -- [UserUpdateID] 
  ,C.InvalidReasonCode                 -- [InvalidReasonCode] 
  ,C.ClaimantCustomerID                -- [ClaimantCustomerID] 
  ,C.PlanEarningsAmount                -- [PlanEarningsAmount] 
  ,C.EarningsFrequencyModeCode         -- [EarningsFrequencyModeCode] 
  ,C.RetirementPriorYearContributionAmount-- [RetirementPriorYearContributionAmount] 
  ,C.EmployeeAlterTaxContributionPercent -- [EmployeeAlterTaxContributionPercent] 
  ,C.EmployeeAlterTaxOverrideCode      -- [EmployeeAlterTaxOverrideCode] 
  ,C.PlanEliminationQuantity           -- [PlanEliminationQuantity] 
  ,C.PlanEliminationModeCode           -- [PlanEliminationModeCode] 
  ,C.PlanEliminationPeriodEndDate      -- [PlanEliminationPeriodEndDate] 
  ,C.PlanDefinitionDisabilityTransitionDate-- [PlanDefinitionDisabilityTransitionDate] 
  ,C.PlanMaximumDurationQuantity       -- [PlanMaximumDurationQuantity] 
  ,C.PlanMaximumDurationModeCode       -- [PlanMaximumDurationModeCode] 
  ,C.PlanMaximumDurationDate           -- [PlanMaximumDurationDate] 
  ,C.DurationBasisCode                 -- [DurationBasisCode] 
  ,C.MonthEndAdjustmentCode            -- [MonthEndAdjustmentCode] 
  ,C.InterimPlanDurationDate           -- [InterimPlanDurationDate] 
  ,C.PlanBasicBenefitAmount            -- [PlanBasicBenefitAmount] 
  ,C.PlanMinimumBenefitAmount          -- [PlanMinimumBenefitAmount] 
  ,C.PlanPensionBenefitAmount          -- [PlanPensionBenefitAmount] 
  ,C.RiderTypeCode                     -- [RiderTypeCode] 
  ,C.UserMaximumDurationModeCode       -- [UserMaximumDurationModeCode] 
  ,C.UserEliminationDayQuantity        -- [UserEliminationDayQuantity] 
  ,C.UserEliminationPeriodEndDate      -- [UserEliminationPeriodEndDate] 
  ,C.UserDefinitionDisabilityTransitionDate-- [UserDefinitionDisabilityTransitionDate] 
  ,C.UserMaximumDurationQuantity       -- [UserMaximumDurationQuantity] 
  ,C.UserMaximumDurationDayQuantity    -- [UserMaximumDurationDayQuantity] 
  ,C.UserMaximumDurationDate           -- [UserMaximumDurationDate] 
  ,C.CGFSBenefitPercent                -- [CGFSBenefitPercent] 
  ,C.WorkWeekQuantity                  -- [WorkWeekQuantity] 
  ,C.MonthlyBasisCode                  -- [MonthlyBasisCode] 
  ,C.ClaimPayFrequencyCode             -- [ClaimPayFrequencyCode] 
  ,C.PlanDurationRemainderQuantity     -- [PlanDurationRemainderQuantity] 
  ,C.PlanDurationRemainderModeCode     -- [PlanDurationRemainderModeCode] 
  ,C.ExtractDate                       -- [ExtractDate] 
FROM basLTDClaimCoverage C 
 INNER JOIN #t Tmp 
  ON C.ClaimID = Tmp.ClaimID 
  AND C.ClaimantCustomerID = Tmp.ClaimantCustomerID 
WHERE C.mapjobid  = @map_job_id 
 
EXEC sp_dp_LogDataProcessorState @map_job_id , @map_queue_id, 0, @sp_name, @log_Message, 1, -1, @@ERROR 
 
 
 
/************************************************************************* 
 Move BAS data into the transf_cra_cp_claim_status table 
*************************************************************************/ 
 
SET  @log_Message = 'Move BAS data into the transf_cra_cp_claim_status table' 
 
INSERT INTO transf_cra_cp_claim_status 
  (
   [map_job_id] 
  ,[map_queue_id] 
  ,[subscriber_id] 
  ,[member_id] 
  ,[Claim_ID] 
  ,[begin_row_date] 
  ,[end_row_date] 
  ,[row_create_date] 
  ,[user_create_id] 
  ,[user_update_id] 
  ,[user_group_id] 
  ,[claim_status_event_code] 
  ,[claim_status_type_code] 
  ,[claim_status_reason_code] 
  ,[claim_status_effective_date] 
  ,[extract_date]) 
SELECT DISTINCT 
  @map_job_id       -- [map_job_id ] 
  ,@map_queue_id      -- [map_queue_id] 
 
  ,Tmp.ClaimantCustomerID     -- [SubscriberID] 
  ,Tmp.ClaimantCustomerID     -- [MemberID] 
 
  ,C.ClaimID                           -- [ClaimID] 
  ,C.BeginRowDate                      -- [BeginRowDate] 
  ,C.EndRowDate                        -- [EndRowDate] 
  ,C.RowCreateDate                     -- [RowCreateDate] 
  ,C.UserCreateID                      -- [UserCreateID] 
  ,C.UserUpdateID                      -- [UserUpdateID] 
  ,C.UserGroupID                       -- [UserGroupID] 
  ,C.ClaimStatusEventCode              -- [ClaimStatusEventCode] 
  ,C.ClaimStatusTypeCode               -- [ClaimStatusTypeCode] 
  ,C.ClaimStatusReasonCode             -- [ClaimStatusReasonCode] 
  ,C.ClaimStatusEffectiveDate          -- [ClaimStatusEffectiveDate] 
  ,C.ExtractDate                       -- [ExtractDate] 
FROM basClaimStatus C 
 INNER JOIN #t Tmp 
  ON C.ClaimID = Tmp.ClaimID 
WHERE C.mapjobid  = @map_job_id 
 
DROP TABLE #t 
 
EXEC sp_dp_LogDataProcessorState @map_job_id , @map_queue_id, 0, @sp_name, @log_Message, 1, -1, @@ERROR 
 
 
 
/************************************************************************* 
 Move BAS data into the transf_cra_cp_policy_division table 
*************************************************************************/ 
 
SET  @log_Message = 'Move BAS data into the transf_cra_cp_policy_division table' 
 
INSERT INTO transf_cra_cp_policy_division 
   ([map_job_id] 
  ,[map_queue_id] 
 
  ,[policy_division_key] 
  ,[policy_id] 
  ,[division_id] 
  ,[begin_row_date] 
  ,[end_row_date] 
  ,[division_effective_date] 
  ,[division_termination_date] 
  ,[division_termination_reported_date] 
  ,[division_termination_reason_code] 
  ,[company_block_code] 
  ,[service_office_code] 
  ,[sic_code] 
  ,[statistical_location_jurisdiction_code] 
  ,[unum_company_code] 
  ,[first_division_name] 
  ,[second_division_name] 
  ,[division_name] 
  ,[division_billing_city_name] 
  ,[division_billing_jurisdiction_code] 
  ,[division_billing_country_name] 
  ,[division_billing_postal_code] 
  ,[division_type_code] 
  ,[division_billing_administration_code] 
  ,[internet_billing_identifier] 
  ,[collections_code] 
  ,[sentto_collections_date] 
  ,[bills_per_year] 
  ,[payroll_basis_code] 
  ,[dividend_option_code] 
  ,[unum_buyout_code] 
  ,[individual_disability_ltd_package_code] 
  ,[individual_disability_ltd_sales_code] 
  ,[service_unit_code] 
  ,[customer_service_requestor_code] 
  ,[claim_office_code] 
  ,[first_insurance_subtype_code] 
  ,[second_insurance_subtype_code] 
  ,[country_segment_code] 
  ,[blue_collar_percent] 
  ,[grace_period_quantity] 
  ,[division_row_source_name] 
  ,[audit_key] 
) 
SELECT DISTINCT 
@map_job_id       -- [map_job_id ] 
  ,@map_queue_id      -- [map_queue_id] 
   ,P.PolicyDivisionKey     -- [PolicyDivisionKey] 
  ,P.PolicyID        -- [PolicyID] 
  ,P.DivisionID       -- [DivisionID] 
  ,P.BeginRowDate       -- [BeginRowDate] 
  ,P.EndRowDate       -- [EndRowDate] 
  ,P.DivisionEffectiveDate    -- [DivisionEffectiveDate] 
  ,P.DivisionTerminationDate    -- [DivisionTerminationDate] 
  ,P.DivisionTerminationReportedDate  -- [DivisionTerminationReportedDate] 
  ,P.DivisionTerminationReasonCode  -- [DivisionTerminationReasonCode] 
  ,P.CompanyBlockCode      -- [CompanyBlockCode] 
  ,P.ServiceOfficeCode     -- [ServiceOfficeCode] 
  ,P.SICCode        -- [SICCode] 
  ,P.StatisticalLocationJurisdictionCode -- [StatisticalLocationJurisdictionCode] 
  ,P.UnumCompanyCode      -- [UnumCompanyCode] 
  ,P.FirstDivisionName     -- [FirstDivisionName] 
  ,P.SecondDivisionName     -- [SecondDivisionName] 
  ,P.DivisionName       -- [DivisionName] 
  ,P.DivisionBillingCityName    -- [DivisionBillingCityName] 
  ,P.DivisionBillingJurisdictionCode  -- [DivisionBillingJurisdictionCode] 
  ,P.DivisionBillingCountryName   -- [DivisionBillingCountryName] 
  ,P.DivisionBillingPostalCode   -- [DivisionBillingPostalCode] 
  ,P.DivisionTypeCode      -- [DivisionTypeCode] 
  ,P.DivisionBillingAdministrationCode -- [DivisionBillingAdministrationCode] 
  ,P.InternetBillingIdentifier   -- [InternetBillingIdentifier] 
  ,P.CollectionsCode      -- [CollectionsCode] 
  ,P.SentToCollectionsDate    -- [SentToCollectionsDate] 
  ,P.BillsPerYear       -- [BillsPerYear] 
  ,P.PayrollBasisCode      -- [PayrollBasisCode] 
  ,P.DividendOptionCode     -- [DividendOptionCode] 
  ,P.UnumBuyoutCode      -- [UnumBuyoutCode] 
  ,P.IndividualDisabilityLTDPackageCode -- [IndividualDisabilityLTDPackageCode] 
  ,P.IndividualDisabilityLTDSalesCode  -- [IndividualDisabilityLTDSalesCode] 
  ,P.ServiceUnitCode      -- [ServiceUnitCode] 
  ,P.CustomerServiceRequestorCode   -- [CustomerServiceRequestorCode] 
  ,P.ClaimOfficeCode      -- [ClaimOfficeCode] 
  ,P.FirstInsuranceSubtypeCode   -- [FirstInsuranceSubtypeCode] 
  ,P.SecondInsuranceSubtypeCode   -- [SecondInsuranceSubtypeCode] 
  ,P.CountrySegmentCode     -- [CountrySegmentCode] 
  ,P.BlueCollarPercent     -- [BlueCollarPercent] 
  ,P.GracePeriodQuantity     -- [GracePeriodQuantity] 
  ,P.DivisionRowSourceName    -- [DivisionRowSourceName] 
  ,P.AuditKey        -- [AuditKey] 
FROM edmPolicyDivision P 
 INNER JOIN transf_cra_cp_individual_agreement IA 
  ON P.PolicyID = IA.policy_id 
  AND P.DivisionID = IA.division_id 
  AND P.mapjobid  = IA.map_job_id 
WHERE P.mapjobid  = @map_job_id 
 
EXEC sp_dp_LogDataProcessorState @map_job_id , @map_queue_id, 0, @sp_name, @log_Message, 1, -1, @@ERROR 
 
 
/************************************************************************* 
 Populate Member Records for Customer Care Specialist 
*************************************************************************/ 
 
SET  @log_Message = 'Populate Member Records for Customer Care Specialist' 
 
INSERT INTO transf_cra_cp_member 
  ([map_job_id] 
  ,[map_queue_id] 
  ,[subscriber_id] 
  ,[member_id] 
  ,[member_guid] 
  ,[test_flag] 
  ,[login_username] 
  ,[name_first] 
  ,[name_middle] 
  ,[name_last]) 
SELECT DISTINCT 
   @map_job_id       -- [map_job_id ] 
  ,@map_queue_id      -- [map_queue_id] 
  ,U.CustomerID       -- [SubscriberID] 
  ,U.CustomerID       -- [MemberID] 
 
  ,NULL         -- [MemberGUID] 
  ,0          -- [TestFlag] 
  ,U.UserID        -- [LoginUserName] 
  ,IName.FirstName      -- [NameFirst] 
  ,NULL         -- [NameMiddle] 
  ,IName.LastName       -- [NameLast] 
FROM basUser U 
 INNER JOIN basIndividualName IName 
  ON U.CustomerID = IName.CustomerID 
  AND U.mapJobID  = IName.mapJobID 
WHERE U.mapJobID  = @map_job_id 
 AND U.UserID IN (SELECT DISTINCT UserID 
      FROM transf_cra_cp_claim C 
      WHERE C.map_job_id  = @map_job_id ) 
 
EXEC sp_dp_LogDataProcessorState @map_job_id , @map_queue_id, 0, @sp_name, @log_Message, 1, -1, @@ERROR 
 
 
END TRY 
 
BEGIN CATCH 
 SET @error_message = @sp_name + ' :: ' + ERROR_MESSAGE() 
 EXEC sp_dp_LogDataProcessorState @map_job_id , @map_queue_id, 0, 'Error', @error_message, 0, 0 
 RAISERROR(@error_message, 16, 1) 
 
 END CATCH 

go
dba.stagetodbo
go
