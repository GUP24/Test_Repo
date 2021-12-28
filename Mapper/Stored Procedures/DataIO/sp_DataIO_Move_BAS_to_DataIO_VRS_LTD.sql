CREATE PROCEDURE [STAGE].sp_DataIO_Move_BAS_to_DataIO_VRS_LTD 
       ( 
        @intClientID  int, 
        @intJobID    int, 
        @intSystemID  int, 
        @intDirectionFlag int 
       ) 
 
 
AS 
 
 --EXEC DBA.STAGETODBO 
/****************************************************************** 
Purpose : This Proc will populate the DataIO table(s) for the VRS 
   L01 Feed 
 
Table(s): 
 DataIOLTDClaimCoverage 
 DataIOClaimStatus 
 DataIOClaimantInfo 
 DataIOClaim 
 DataIOMember 
 CarOCIBASClaimStatusMapping 
 
 
Inputs  :   mapClientID 
   mapJobID 
   mapSystemID 
   mapJobRunLogID 
   mapDirectionFlag 
 
Returns :   None 
 
Authors : Patrick Killalea  03/27/2012 
 
History: 
 
Notes: 
 
*******************************************************************/ 
 
DECLARE @intError   int 
DECLARE @varMessage   varchar(2000) 
DECLARE @varSPName   varchar(100) 
DECLARE @varLogMsg   varchar(255) 
 
DECLARE @intJobRunLogID  int 
DECLARE @vcRegValue   varchar(255) 
DECLARE @intPayFrequency int 
DECLARE @dtPayStart   datetime 
DECLARE @dtPayEnd   datetime 
DECLARE @runDate   datetime 
 
/****************************************************************** 
  Get JobRunLogID 
*******************************************************************/ 
 
SET  @varSPName = 'sp_DataIO_Move_BAS_to_DataIO_VRS_L01' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'CurrentJobRunLogID', 
       @vcRegValue OUTPUT 
 
SET  @intJobRunLogID = @vcRegValue 
SET  @vcRegValue = NULL 
 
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
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'JobRunDate', 
       @vcRegValue OUTPUT 
 
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 
BEGIN 
 SET @runDate = CAST(GETDATE() AS DATE) 
END 
ELSE 
BEGIN 
 SET @runDate = CONVERT(date, @vcRegValue) 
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
 
SET @dtPayStart = DATEADD(dd,-(DAY(DATEADD(mm,1,@runDate))-1),DATEADD(mm,-1,@runDate)) 
SET @dtPayEnd = DATEADD(dd, -DAY(DATEADD(m,1,@runDate)), DATEADD(m,0,@runDate)) 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 1 
  GOTO ERRORHANDLER 
 END 
 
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
 Select DISTINCT 
  @intJobID,       --mapJobID 
  @intJobRunLogID,     --mapJobRunLogID 
  @intDirectionFlag,     --mapDirectionFlag 
  @intSystemID,      --mapSystemID 
  @intClientID,      --mapClientID 
  Null,        --mapRecordType 
  Null,        --mapActionCode 
  Null,        --mapErrorCode 
  Null,        --ClientGroupID 
  Null,        --ClientKey 
  C.ClaimantCustomerID,    --SubscriberID 
  C.ClaimantCustomerID,    --MemberID 
  C.ClaimID,       --ClaimID 
  C.BeginRowDate,      --BeginRowDate 
  C.EndRowDate,      --EndRowDate 
  C.RowCreateDate,     --RowCreateDate 
  C.UserCreateID,      --UserCreateID 
  C.UserUpdateID,      --UserUpdateID 
  C.ClaimantCustomerID,    --ClaimantCustomerID 
  C.UserID,       --UserID 
  C.AdminAreaCode,     --AdminAreaCode 
  C.UserGroupID,      --UserGroupID 
  C.ClaimReceiveDate,     --ClaimReceiveDate 
  C.EmployeeFormReceiveCode,   --EmployeeFormReceiveCode 
  C.EmployerFormReceiveCode,   --EmployerFormReceiveCode 
  C.MedicalInformationReceiveCode, --MedicalInformationReceiveCode 
  C.ClaimSourceSystemCode,   --ClaimSourceSystemCode 
  C.SourceSystemClaimID,    --SourceSystemClaimID 
  C.UPCEmployeePolicyCode,   --UPCEmployeePolicyCode 
  C.ClaimLitigation,     --ClaimLitigation 
  C.ClaimEditCode,     --ClaimEditCode 
  C.LastPaymentEndDate,    --LastPaymentEndDate 
  C.ClaimFileLocationCode,   --ClaimFileLocationCode 
  C.ClaimConversionDate,    --ClaimConversionDate 
  C.LeadDayQuantity,     --LeadDayQuantity 
  C.RecurrentClaimFICAComponentCode, --RecurrentClaimFICAComponentCode 
  C.ClaimPhaseCode,     --ClaimPhaseCode 
  C.CashFlowPlusIndicatorCode,  --CashFlowPlusIndicatorCode 
  C.BuyoutIndicatorCode,    --BuyoutIndicatorCode 
  C.TakeoverClaimIndicatorCode,  --TakeoverClaimIndicatorCode 
  C.ClaimInformationCompleteDate,  --ClaimInformationCompleteDate 
  C.ClaimTypeCode,     --ClaimTypeCode 
  C.ClaimPaymentFrequencyCode,  --ClaimPaymentFrequencyCode 
  C.LifeClaimedAmount,    --LifeClaimedAmount 
  C.ADDClaimantAmount,    --ADDClaimantAmount 
  C.GroupUniversalLifeIndicatorCode, --GroupUniversalLifeIndicatorCode 
  C.ReinsuranceIndicatorCode,   --ReinsuranceIndicatorCode 
  C.ExtractDate,      --ExtractDate 
  C.NavilinkIndicatorCode,   --NavilinkIndicatorCode 
  C.InsuringEntityCode,    --InsuringEntityCode 
  C.CCPPlatformIndicatorCode   --CCPPlatformIndicatorCode 
 From basClaim C 
 Where 
  C.mapJobId = @intJobID 
 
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
 
INSERT INTO DataIOClaimantInfo 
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
SELECT DISTINCT @intJobID      -- [mapJobID] 
  ,@intJobRunLogID      -- [mapJobRunLogID] 
  ,@intDirectionFlag      -- [mapDirectionFlag] 
  ,@intSystemID       -- [mapSystemID] 
  ,@intClientID       -- [mapClientID] 
  ,NULL         -- [mapRecordType] 
  ,NULL         -- [mapActionCode] 
  ,NULL         -- [mapErrorCode] 
  ,NULL         -- [ClientGroupID] 
  ,NULL         -- [ClientKey] 
  ,C.ClaimantCustomerID     -- [SubscriberID] 
  ,C.ClaimantCustomerID     -- [MemberID] 
 
  ,C.ClaimID                           -- [ClaimID] 
  ,C.BeginRowDate                      -- [BeginRowDate] 
  ,C.EndRowDate                        -- [EndRowDate] 
  ,C.UserCreateID                      -- [UserCreateID] 
  ,C.ClaimantCustomerID                -- [ClaimantCustomerID] 
  ,C.ClaimantInsuredRelationshipTypeCode -- [ClaimantInsuredRelationshipTypeCode] 
  ,C.DisabilityEventCode               -- [DisabilityEventCode] 
  ,C.OccupationRelatedCode             -- [OccupationRelatedCode] 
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
  ,C.LossDate          -- [LossDate] 
  ,C.EventCauseCode                    -- [EventCauseCode] 
  ,C.CatastrophicEventCode             -- [CatastrophicEventCode] 
  ,C.StudentIndicatorCode              -- [StudentIndicatorCode] 
  ,C.HandicappedIndicatorCode          -- [HandicappedIndicatorCode] 
  ,C.ExtractDate                       -- [ExtractDate] 
FROM basClaimantInfo C 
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
 
INSERT INTO DataIOLTDClaimCoverage 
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
SELECT DISTINCT @intJobID      -- [mapJobID] 
  ,@intJobRunLogID      -- [mapJobRunLogID] 
  ,@intDirectionFlag      -- [mapDirectionFlag] 
  ,@intSystemID       -- [mapSystemID] 
  ,@intClientID       -- [mapClientID] 
  ,NULL         -- [mapRecordType] 
  ,NULL         -- [mapActionCode] 
  ,NULL         -- [mapErrorCode] 
  ,NULL         -- [ClientGroupID] 
  ,NULL         -- [ClientKey] 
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
 
WHERE C.mapJobId = @intJobID 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 1 
  GOTO ERRORHANDLER 
 END 
 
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
 Select DISTINCT 
  @intJobID, --mapJobID 
  @intJobRunLogID,   --mapJobRunLogID 
  @intDirectionFlag,   --mapDirectionFlag 
  @intSystemID,    --mapSystemID 
  @intClientID,    --mapClientID 
  Null,      --mapRecordType 
  Null,      --mapActionCode 
  Null,      --mapErrorCode 
  Null,      --ClientGroupID 
  Null,      --ClientKey 
  I.ClaimantCustomerID,  --SubscriberID 
  I.ClaimantCustomerID,  --MemberID 
  C.ClaimID,     --ClaimID 
  C.BeginRowDate,    --BeginRowDate 
  C.EndRowDate,    --EndRowDate 
  C.RowCreateDate,   --RowCreateDate 
  C.UserCreateID,    --UserCreateID 
  C.UserUpdateID,    --UserUpdateID 
  C.UserGroupID,    --UserGroupID 
  C.ClaimStatusEventCode,  --ClaimStatusEventCode 
  C.ClaimStatusTypeCode,  --ClaimStatusTypeCode 
  C.ClaimStatusReasonCode, --ClaimStatusReasonCode 
  C.ClaimStatusEffectiveDate, --ClaimStatusEffectiveDate 
  C.ExtractDate    --ExtractDate 
 From basClaimStatus C 
 Inner Join basIndividualAgreement I 
  On C.ClaimID = I.ClaimID 
  And C.mapJobID = I.mapJobID 
 
 
 Where 
  C.mapJobId = @intJobID 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 1 
  GOTO ERRORHANDLER 
 END 
 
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
  Address3, 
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
  @intJobID,    --mapJobID 
  @intJobRunLogID,  --mapJobRunLogID 
  @intDirectionFlag,  --mapDirectionFlag 
  @intSystemID,   --mapSystemID 
  @intClientID,   --mapClientID 
  'ME',     --mapRecordType 
  Null,     --mapActionCode 
  Null,     --mapErrorCode 
  Null,     --ClientGroupID 
  Null,     --ClientKey 
  Individual.CustomerID, --SubscriberID 
  Individual.CustomerID, --MemberID 
  Null,     --MemberGUID 
  0,      --TestFlag 
  'E',     --RelationCode 
  TaxPayer.TaxPayerID, --SSN 
  Null,     --DependentOrder 
  Null,     --BeneficiaryCode 
  Null,     --VerificationFlag 
  Null,     --VerificationEffectiveDate 
  Null,     --EmploymentStatusCode 
  Null,     --EmploymentStatusEffectiveDate 
  Null,     --MemberStatusCode 
  Null,     --MemberStatusEffectiveDate 
  Null,     --ClassCode 
  Null,     --ClassEffectiveDate 
  Null,     --LocationCode 
  Null,     --LocationEffectiveDate 
  Null,     --DepartmentCode 
  Null,     --DepartmentEffectiveDate 
  Null,     --JobTitleCode 
  Null,     --JobTitleEffectiveDate 
  Null,     --OccupationCode 
  Null, --HoursWorkedPerWeek 
  Null,     --PayCycleCode 
  Null,     --PayStatusCode 
  Null,     --PayCheckFreq 
  Individual.BirthDate, --BirthDate 
  Null,     --BirthState 
  Null,     --HireDate 
  Null,     --RehireDate 
  Null,     --AdjustedHireDate 
  Null,     --TerminationDate 
  Null,     --RetirementDate 
  Null,     --LOABeginDate 
  Null,     --LOAEndDate 
  Null,     --LOAStatusCode 
  Null,     --LOAPayStatusCode 
  Null,     --LTDBeginDate 
  Null,     --LTDEndDate 
  Individual.DeathDate, --DeathDate 
  Null,     --DisabledFlag 
  Null,     --LoginUserName 
  Null,     --LoginPassword 
  Individual.GenderCode, --GenderCode 
  Null,     --MaritalStatusCode 
  IName.PrefixCode,  --NamePrefix 
  IName.FirstName,  --NameFirst 
  IName.MiddleName,  --NameMiddle 
  IName.LastName,   --NameLast 
  IName.SuffixText,  --NameSuffix 
  IAddress.FirstLineAddress, --Address1 
  IAddress.SecondLineAddress, --Address2 
  IAddress.ThirdLineAddress, --Address3 
  IAddress.CityName,  --City 
  IAddress.SecondaryJurisdictionCode, --State 
  IAddress.PostalCode, --Zip 
  IAddress.CountyCode, --County 
  Null,     --Country 
  Null,     --AddressEffectiveDate 
  Null,     --OverrideEligibilityFlag 
  Null,     --OverrideZip 
  Null,     --OverrideState 
  Null,     --HomePhone 
  Null,     --CellPhone 
  Null,     --WorkPhone 
  Null,     --WorkPhoneExt 
  Null,     --Fax 
  Null     --Email 
 From basIndividual Individual 
 Inner Join basIndividualName IName 
  On Individual.CustomerID = IName.CustomerID 
  And Individual.mapJobId = IName.mapJobId 
 Inner Join basIndividualAddress IAddress 
  On Individual.CustomerID = IAddress.CustomerID 
  And Individual.mapJobId = IAddress.mapJobId 
 Inner Join basTaxPayerID TaxPayer 
  On Individual.CustomerID = TaxPayer.CustomerID 
  And Individual.mapJobId = TaxPayer.mapJobId 
 
 Where Individual.mapJobID = @intJobID 
 
 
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
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
 
 /************************************************************************* 
  Log Error and Conclude Job Logging to mapDataProcessorMonitor 
 *************************************************************************/ 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0 
 
 
 RAISERROR(@varMessage, 16, 1) 
 
 RETURN 

go
dba.stagetodbo
go
