CREATE PROCEDURE stage.sp_DataIO_Move_BAS_to_DataIO_HSHS 
       ( 
        @intClientID  int, 
        @intJobID    int, 
        @intSystemID  int, 
        @intDirectionFlag int 
       ) 
 
 
AS 
 
 
/****************************************************************** 
Purpose : This Proc will populate the DataIO table(s) for HSHS STD/FML Feed (Job# 1635). 
 
Table(s): 
 
 
 DataIOClaim 
 DataIOClaimPaymentDetail 
 DataIOClaimantInfo 
 DataIOInsuredClaimInfo 
 DataIOClaimStatus 
 DataIOIndividualAgreement 
 DataIOMember 
 
 
Returns :   None 
 
Authors :  G Finn   09/14/2011 
 
History: 
 
Notes: 
 
*******************************************************************/ 
 
DECLARE @intError   int 
DECLARE @varMessage   varchar(2000) 
DECLARE @varSPName   varchar(100) 
DECLARE @varLogMsg   varchar(255) 
 
DECLARE @varClientGroupID varchar(20) 
 
DECLARE @intJobRunLogID  int 
DECLARE @vcRegValue   varchar(255) 
 
 
DECLARE @dtePayrollBeginDate DATETIME 
DECLARE @dtePayrollEndDate DATETIME 
DECLARE @dteRunDate DATETIME 
 
SET  @varSPName = 'sp_DataIO_Move_BAS_to_DataIO_HSHS' 
 
SET DATEFORMAT MDY 
 
BEGIN TRY 
 
 
 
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
 SET @dteRunDate = CONVERT(varchar(10), GetDate(), 101) 
END 
ELSE 
BEGIN 
 SET @dteRunDate = CONVERT(varchar(10), @vcRegValue, 101) 
END 
 
SET @vcRegValue = NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
 
 
SET @varLogMsg = 'Get Prior Pay Period Dates' 
 
SET @dtePayrollEndDate = DATEADD(day,-1,@dteRunDate) 
SET @dtePayrollEndDate = @dtePayrollEndDate + '23:59:59.000' 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
/****************************************************************** 
  Get JobRunLogID 
*******************************************************************/ 
 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'CurrentJobRunLogID', 
       @vcRegValue OUTPUT 
 
SET  @intJobRunLogID = @vcRegValue 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
 
 
 
 
/************************************************************************* 
 Create Temp Table with ClaimIDs and ClaimantCustomerIDs 
*************************************************************************/ 
 
SET @varLogMsg = 'Create Temp Table with ClaimIDs and ClaimantCustomerIDs' 
 
SELECT DISTINCT 
 IA.ClaimantCustomerID, IA.ClaimID INTO #t 
FROM 
 basIndividualAgreement IA 
INNER JOIN basClaimantInfo C ON IA.ClaimID = C.ClaimID AND IA.mapJobID = C.mapJobID 
INNER JOIN basClaimStatus CS ON C.ClaimID = CS.ClaimID AND C.mapJobID = CS.mapJobID 
INNER JOIN carOCIBASClaimStatusMapping M ON M.BASEventCode = CS.ClaimStatusEventCode AND M.BASTypeCode = CS.ClaimStatusTypeCode AND M.BASReasonCode = CS.ClaimStatusReasonCode 
 
WHERE 
 IA.mapJobID = @intJobID 
AND 
 C.LastWorkDate <=@dtePayrollEndDate 
AND 
 M.OCIStatusReason <> 'Marked Up In Error' 
 
 
CREATE NONCLUSTERED INDEX IDX_t ON #t (ClaimantCustomerID, ClaimID) 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
 
 
 
 
/************************************************************************* 
 Move BAS data into the DataIOClaim table 
*************************************************************************/ 
 
SET  @varLogMsg = 'Move BAS data into the DataIOClaim table' 
 
INSERT INTO DataIOClaim 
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
SELECT DISTINCT 
   @intJobID        -- [mapJobID] 
  ,@intJobRunLogID      -- [mapJobRunLogID] 
  ,@intDirectionFlag      -- [mapDirectionFlag] 
  ,@intSystemID       -- [mapSystemID] 
  ,@intClientID       -- [mapClientID] 
  ,NULL         -- [mapRecordType] 
  ,NULL         -- [mapActionCode] 
  ,NULL         -- [mapErrorCode] 
  ,NULL         -- [ClientGroupID] 
  ,NULL         -- [ClientKey] 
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
  ,C.AdminAreaCode      -- [AdminAreaCode] 
  ,C.UserGroupID                       -- [UserGroupID] 
  ,C.ClaimReceiveDate                  -- [ClaimReceiveDate] 
  ,C.EmployeeFormReceiveCode           -- [EmployeeFormReceiveCode] 
  ,C.EmployerFormReceiveCode           -- [EmployerFormReceiveCode] 
  ,C.MedicalInformationReceiveCode     -- [MedicalInformationReceiveCode] 
  ,C.ClaimSourceSystemCode             -- [ClaimSourceSystemCode] 
  ,C.SourceSystemClaimID               -- [SourceSystemClaimID] 
  ,C.UPCEmployeePolicyCode             -- [UPCEmployeePolicyCode] 
  ,C.ClaimLitigation                   -- [ClaimLitigation] 
  ,C.ClaimEditCode                     -- [ClaimEditCode] 
  ,C.LastPaymentEndDate                -- [LastPaymentEndDate] 
  ,C.ClaimFileLocationCode             -- [ClaimFileLocationCode] 
  ,C.ClaimConversionDate             -- [ClaimConversionDate] 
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
FROM 
 basClaim C 
INNER JOIN 
 #t Tmp ON Tmp.ClaimID = C.ClaimID 
WHERE 
 C.mapJobId = @intJobID 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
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
SELECT DISTINCT 
  @intJobID        -- [mapJobID] 
 ,@intJobRunLogID      -- [mapJobRunLogID] 
 ,@intDirectionFlag      -- [mapDirectionFlag] 
 ,@intSystemID       -- [mapSystemID] 
 ,@intClientID       -- [mapClientID] 
 ,NULL         -- [mapRecordType] 
 ,NULL         -- [mapActionCode] 
 ,NULL         -- [mapErrorCode] 
 ,NULL         -- [ClientGroupID] 
 ,NULL         -- [ClientKey] 
 ,Tmp.ClaimantCustomerID     -- [SubscriberID] 
 ,Tmp.ClaimantCustomerID     -- [MemberID] 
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
 ,C.LossDate                          -- [LossDate] 
 ,C.EventCauseCode                    -- [EventCauseCode] 
 ,C.CatastrophicEventCode             -- [CatastrophicEventCode] 
 ,C.StudentIndicatorCode              -- [StudentIndicatorCode] 
 ,C.HandicappedIndicatorCode          -- [HandicappedIndicatorCode] 
 ,C.ExtractDate                       -- [ExtractDate] 
FROM 
 basClaimantInfo C 
INNER JOIN 
 #t Tmp  ON C.ClaimID = Tmp.ClaimID 
WHERE 
 C.mapJobID = @intJobID 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
 
/************************************************************************* 
 Move BAS data into the DataIOMember table 
*************************************************************************/ 
 
INSERT INTO DataIOMember 
  ( 
   [mapJobID] 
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
  ,[RelationCode] 
  ,[SSN] 
  ,[DependentOrder] 
  ,[BeneficiaryCode] 
  ,[VerificationFlag] 
  ,[VerificationEffectiveDate] 
  ,[EmploymentStatusCode] 
  ,[EmploymentStatusEffectiveDate] 
  ,[MemberStatusCode] 
  ,[MemberStatusEffectiveDate] 
  ,[ClassCode] 
  ,[ClassEffectiveDate] 
  ,[LocationCode] 
  ,[LocationEffectiveDate] 
  ,[DepartmentCode] 
  ,[DepartmentEffectiveDate] 
  ,[JobTitleCode] 
  ,[JobTitleEffectiveDate] 
  ,[OccupationCode] 
  ,[HoursWorkedPerWeek] 
  ,[PayCycleCode] 
  ,[PayStatusCode] 
  ,[PayCheckFreq] 
  ,[BirthDate] 
  ,[BirthState] 
  ,[HireDate] 
  ,[RehireDate] 
  ,[AdjustedHireDate] 
  ,[TerminationDate] 
  ,[RetirementDate] 
  ,[LOABeginDate] 
  ,[LOAEndDate] 
  ,[LOAStatusCode] 
  ,[LOAPayStatusCode] 
  ,[LTDBeginDate] 
  ,[LTDEndDate] 
  ,[DeathDate] 
  ,[DisabledFlag] 
  ,[LoginUserName] 
  ,[LoginPassword] 
  ,[GenderCode] 
  ,[MaritalStatusCode] 
  ,[NamePrefix] 
  ,[NameFirst] 
  ,[NameMiddle] 
  ,[NameLast] 
  ,[NameSuffix] 
  ,[Address1] 
  ,[Address2] 
  ,[City] 
  ,[State] 
  ,[Zip] 
  ,[County] 
  ,[Country] 
  ,[AddressEffectiveDate] 
  ,[OverrideEligibilityFlag] 
  ,[OverrideZip] 
  ,[OverrideState] 
  ,[HomePhone] 
  ,[CellPhone] 
  ,[WorkPhone] 
  ,[WorkPhoneExt] 
  ,[Fax] 
  ,[Email] 
  ) 
SELECT DISTINCT 
  @intJobID        -- [mapJobID] 
 ,@intJobRunLogID      -- [mapJobRunLogID] 
 ,@intDirectionFlag      -- [mapDirectionFlag] 
 ,@intSystemID       -- [mapSystemID] 
 ,@intClientID       -- [mapClientID] 
 ,'ME'         -- [mapRecordType] 
 ,NULL    -- [mapActionCode] 
 ,NULL         -- [mapErrorCode] 
 ,NULL         -- [ClientGroupID] 
 ,NULL         -- [ClientKey] 
 ,Individual.CustomerID     -- [SubscriberID] 
 ,Individual.CustomerID     -- [MemberID] 
 
 ,NULL         -- [MemberGUID] 
 ,0          -- [TestFlag] 
 ,'E'         -- [RelationCode] 
 ,TaxPayer.TaxPayerID     -- [SSN] 
 ,NULL         -- [DependentOrder] 
 ,NULL         -- [BeneficiaryCode] 
 ,NULL         -- [VerificationFlag] 
 ,NULL         -- [VerificationEffectiveDate] 
 ,NULL         -- [EmploymentStatusCode] 
 ,NULL         -- [EmploymentStatusEffectiveDate] 
 ,NULL       -- [MemberStatusCode] 
 ,NULL         -- [MemberStatusEffectiveDate] 
 ,NULL         -- [ClassCode] 
 ,NULL         -- [ClassEffectiveDate] 
 ,NULL         -- [LocationCode] 
 ,NULL         -- [LocationEffectiveDate] 
 ,NULL         -- [DepartmentCode] 
 ,NULL         -- [DepartmentEffectiveDate] 
 ,NULL         -- [JobTitleCode] 
 ,NULL         -- [JobTitleEffectiveDate] 
 ,NULL         -- [OccupationCode] 
 ,NULL         -- [HoursWorkedPerWeek] 
 ,NULL         -- [PayCycleCode] 
 ,NULL         -- [PayStatusCode] 
 ,NULL         -- [PayCheckFreq] 
 ,Individual.BirthDate     -- [BirthDate] 
 ,NULL    -- [BirthState] 
 ,NULL         -- [HireDate] 
 ,NULL         -- [RehireDate] 
 ,NULL         -- [AdjustedHireDate] 
 ,NULL         -- [TerminationDate] 
 ,NULL         -- [RetirementDate] 
 ,NULL         -- [LOABeginDate] 
 ,NULL         -- [LOAEndDate] 
 ,NULL         -- [LOAStatusCode] 
 ,NULL         -- [LOAPayStatusCode] 
 ,NULL         -- [LTDBeginDate] 
 ,NULL         -- [LTDEndDate] 
 ,Individual.DeathDate     -- [DeathDate] 
 ,NULL         -- [DisabledFlag] 
 ,NULL         -- [LoginUserName] 
 ,NULL         -- [LoginPassword] 
 ,Individual.GenderCode     -- [GenderCode] 
 ,NULL         -- [MaritalStatusCode] 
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
 ,IAddress.CountyCode -- [County] 
 ,NULL         -- [Country] 
 ,NULL         -- [AddressEffectiveDate] 
 ,NULL         -- [OverrideEligibilityFlag] 
 ,NULL         -- [OverrideZip] 
 ,NULL         -- [OverrideState] 
 ,NULL         -- [HomePhone] 
 ,NULL         -- [CellPhone] 
 ,NULL         -- [WorkPhone] 
 ,NULL         -- [WorkPhoneExt] 
 ,NULL         -- [Fax] 
 ,NULL        -- [Email] 
FROM basIndividual Individual 
 INNER JOIN basIndividualName IName 
  ON Individual.CustomerID = IName.CustomerID 
  AND Individual.mapJobId = IName.mapJobId 
 INNER JOIN basIndividualAddress IAddress 
  ON Individual.CustomerID = IAddress.CustomerID 
  AND Individual.mapJobId = IAddress.mapJobId 
 INNER JOIN basTaxPayerID TaxPayer 
  ON Individual.CustomerID = TaxPayer.CustomerID 
  AND Individual.mapJobId = TaxPayer.mapJobId 
 
WHERE 
 Individual.mapJobID = @intJobID 
AND 
IAddress.LocationStatusCode='PMN' 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
 
 
/************************************************************************* 
 Move BAS data into the DataIOIndividualAgreement table 
*************************************************************************/ 
 
SET  @varLogMsg = 'Move BAS data into the DataIOIndividualAgreement table' 
 
INSERT INTO DataIOIndividualAgreement 
( 
 [mapJobID] 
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
 ,[ExtractDate] 
) 
SELECT DISTINCT 
   @intJobID        -- [mapJobID] 
  ,@intJobRunLogID      -- [mapJobRunLogID] 
  ,@intDirectionFlag      -- [mapDirectionFlag] 
  ,@intSystemID       -- [mapSystemID] 
  ,@intClientID       -- [mapClientID] 
  ,NULL         -- [mapRecordType] 
  ,NULL         -- [mapActionCode] 
  ,NULL         -- [mapErrorCode] 
  ,NULL         -- [ClientGroupID] 
  ,NULL         -- [ClientKey] 
  ,I.ClaimantCustomerID     -- [SubscriberID] 
  ,I.ClaimantCustomerID     -- [MemberID] 
  ,I.ClaimID                           -- [ClaimID] 
  ,I.BeginRowDate                      -- [BeginRowDate] 
  ,I.EndRowDate                        -- [EndRowDate] 
  ,I.RowCreateDate                     -- [RowCreateDate] 
  ,I.AdministrationAreaCode            -- [AdministrationAreaCode] 
  ,I.UserCreateID                      -- [UserCreateID] 
  ,I.UserUpdateID                      -- [UserUpdateID] 
  ,I.InvalidReasonCode                 -- [InvalidReasonCode] 
  ,I.ClaimantCustomerID   -- [ClaimantCustomerID] 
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
WHERE 
 I.mapJobId = @intJobID 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
 
 /************************************************************************* 
  Move BAS data Into the DataIOClaimStatus table 
 *************************************************************************/ 
 
 Set  @varLogMsg = 'Move BAS data Into the DataIOClaimStatus table' 
 
INSERT INTO DataIOClaimStatus 
( 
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
 ExtractDate 
) 
SELECT DISTINCT 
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
 Tmp.ClaimantCustomerID,  --SubscriberID 
 Tmp.ClaimantCustomerID,  --MemberID 
 C.ClaimID,     --ClaimID 
 C.BeginRowDate,    --BeginRowDate 
 C.EndRowDate,    --EndRowDate 
 C.RowCreateDate,   --RowCreateDate 
 C.UserCreateID,    --UserCreateID 
 C.UserUpdateID,   --UserUpdateID 
 C.UserGroupID,    --UserGroupID 
 C.ClaimStatusEventCode,  --ClaimStatusEventCode 
 C.ClaimStatusTypeCode,  --ClaimStatusTypeCode 
 C.ClaimStatusReasonCode, --ClaimStatusReasonCode 
 C.ClaimStatusEffectiveDate, --ClaimStatusEffectiveDate 
 C.ExtractDate    --ExtractDate 
FROM 
 basClaimStatus C 
INNER JOIN #t Tmp 
ON C.ClaimID = Tmp.ClaimID 
WHERE 
 C.mapJobID = @intJobID 
 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
/************************************************************************* 
 Move BAS data into the DataIOInsuredClaimInfo table 
*************************************************************************/ 
 
SET  @varLogMsg = 'Move BAS data into the DataIOInsuredClaimInfo table' 
 
INSERT INTO DataIOInsuredClaimInfo 
( 
 [mapJobID] 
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
 SELECT  @intJobID        -- [mapJobID] 
 ,@intJobRunLogID      -- [mapJobRunLogID] 
 ,@intDirectionFlag      -- [mapDirectionFlag] 
 ,@intSystemID       -- [mapSystemID] 
 ,@intClientID       -- [mapClientID] 
 ,NULL         -- [mapRecordType] 
 ,NULL         -- [mapActionCode] 
 ,NULL         -- [mapErrorCode] 
 ,NULL         -- [ClientGroupID] 
 ,NULL         -- [ClientKey] 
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
FROM 
 basInsuredClaimInfo I 
 INNER JOIN #t Tmp 
  ON I.ClaimID = Tmp.ClaimID 
WHERE 
 I.mapJobID = @intJobID 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
END TRY 
 
BEGIN CATCH 
 
 
      --Get the SP Name 
   SELECT @varSPName = OBJECT_NAME(@@PROCID) 
 
   -- Store the Error Message in the var 
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar) 
 
   --This will Raise the Error with the SP Name :: Error Message Set Above 
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
 
   /************************************************************************* 
    Log Error and Conclude Job Logging to mapDataProcessorMonitor 
   *************************************************************************/ 
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0 
 
 
   RAISERROR(@varMessage, 16, 1) 
 
   END CATCH; 

go
dba.stagetodbo
go
