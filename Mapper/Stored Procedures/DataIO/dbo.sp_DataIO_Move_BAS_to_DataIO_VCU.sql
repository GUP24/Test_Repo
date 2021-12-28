create procedure stage.sp_DataIO_Move_BAS_to_DataIO_VCU
       (
        @intClientID  int,
        @intJobID    int,
        @intSystemID  int,
        @intDirectionFlag int
       )


AS


/******************************************************************
Purpose : This Proc will populate the DataIO table(s) for VCU STD/FML Feed (Job# 2032).

Table(s):

 DataIOClaim
 DataIOClaimPaymentDetail
 DataIOClaimantInfo
 DataIOInsuredClaimInfo
 DataIOClaimStatus
 DataIOIndividualAgreement
 DataIOMember
 DataIOLTDClaimCoverage
 DataIOSTDClaimCoverage
 DataIOIndividualPlan
 dwMapRecord8

Returns :   None

Authors :  P Killalea   12/April/2012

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

SET @dtePayrollEndDate = DATEADD(day,-2,@dteRunDate)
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
  ,C.UserGroupID       -- [UserGroupID]
  ,C.ClaimReceiveDate                  -- [ClaimReceiveDate]
  ,C.EmployeeFormReceiveCode           -- [EmployeeFormReceiveCode]
  ,C.EmployerFormReceiveCode           -- [EmployerFormReceiveCode]
  ,C.MedicalInformationReceiveCode     -- [MedicalInformationReceiveCode]
  ,C.ClaimSourceSystemCode             -- [ClaimSourceSystemCode]
  ,C.SourceSystemClaimID               -- [SourceSystemClaimID]
  ,C.UPCEmployeePolicyCode             -- [UPCEmployeePolicyCode]
  ,C.ClaimLitigation       -- [ClaimLitigation]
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
  ,C.ExtractDate            -- [ExtractDate]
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
 ,C.LossDate       -- [LossDate]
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
 ,NULL      -- [MemberStatusCode]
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
 ,IAddress.BeginDate         -- [AddressEffectiveDate]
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
 Populate Member Records for Customer Care Specialist
*************************************************************************/

SET  @varLogMsg = 'Populate Member Records for Customer Care Specialist'

INSERT INTO DataIOMember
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
SELECT DISTINCT @intJobID      -- [mapJobID]
  ,@intJobRunLogID      -- [mapJobRunLogID]
  ,@intDirectionFlag      -- [mapDirectionFlag]
  ,@intSystemID       -- [mapSystemID]
  ,@intClientID       -- [mapClientID]
  ,'ME'         -- [mapRecordType]
  ,NULL         -- [mapActionCode]
  ,NULL         -- [mapErrorCode]
  ,NULL         -- [ClientGroupID]
  ,NULL         -- [ClientKey]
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
  AND U.mapJobID = IName.mapJobID
WHERE U.mapJobID = @intJobID
 AND U.UserID IN (SELECT DISTINCT UserID
      FROM DataIOClaim C
      WHERE C.mapJobID = @intJobID)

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
  ,I.CoverageAutomatedSystemCode     -- [CoverageAutomatedSystemCode]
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
  ,I.D_RNS                         -- [D_RNS]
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
SELECT  @intJobID        -- [mapJobID]
  ,@intJobRunLogID      -- [mapJobRunLogID]
  ,@intDirectionFlag      -- [mapDirectionFlag]
  ,@intSystemID       -- [mapSystemID]
  ,@intClientID       -- [mapClientID]
  ,NULL         -- [mapRecordType]
  ,NULL        -- [mapActionCode]
  ,NULL         -- [mapErrorCode]
  ,NULL         -- [ClientGroupID]
  ,NULL         -- [ClientKey]
  ,TMP.ClaimantCustomerID     -- [SubscriberID]
  ,TMP.ClaimantCustomerID     -- [MemberID]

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
  ON Tmp.ClaimID = C.ClaimID
WHERE
 C.mapJobId = @intJobID


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR




/*************************************************************************
 Move BAS data into the DataIOSTDClaimCoverage table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOSTDClaimCoverage table'

INSERT INTO DataIOSTDClaimCoverage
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
SELECT DISTINCT  @intJobID    -- [mapJobID]
  ,@intJobRunLogID      -- [mapJobRunLogID]
  ,@intDirectionFlag      -- [mapDirectionFlag]
  ,@intSystemID       -- [mapSystemID]
  ,@intClientID       -- [mapClientID]
  ,NULL         -- [mapRecordType]
  ,NULL  -- [mapActionCode]
  ,NULL         -- [mapErrorCode]
  ,NULL         -- [ClientGroupID]
  ,NULL         -- [ClientKey]
  ,TMP.ClaimantCustomerID     -- [SubscriberID]
  ,TMP.ClaimantCustomerID     -- [MemberID]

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
  ON Tmp.ClaimID = C.ClaimID
WHERE C.mapJobId = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR



/*************************************************************************
 Move BAS data into the DataIOIndividualPlan table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOIndividualPlan table'

INSERT INTO DataIOIndividualPlan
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
  ,T.ClaimantCustomerID     -- [SubscriberID]
  ,T.ClaimantCustomerID     -- [MemberID]

  ,I.ClaimID                           -- [ClaimID]
  ,I.PlanID                            -- [PlanID]
  ,I.BeginRowDate                      -- [BeginRowDate]
  ,I.EndRowDate                        -- [EndRowDate]
  ,I.RowCreateDate                     -- [RowCreateDate]
  ,I.AgreementID  -- [AgreementID]
  ,I.PackageID                         -- [PackageID]
  ,I.ProductID                         -- [ProductID]
  ,I.ProductEligibilityGroupID         -- [ProductEligibilityGroupID]
  ,I.EligibilityGroupLabelCode         -- [EligibilityGroupLabelCode]
  ,I.ChoiceID                          -- [ChoiceID]
  ,I.PlanLevelCode                     -- [PlanLevelCode]
  ,I.UserCreateID                      -- [UserCreateID]
  ,I.UserUpdateID                      -- [UserUpdateID]
  ,I.InvalidReasonCode                 -- [InvalidReasonCode]
  ,I.ExtractDate                       -- [ExtractDate]
FROM basIndividualPlan I
 INNER JOIN #t T
  ON I.ClaimID = T.ClaimID
WHERE I.mapJobID = @intJobID


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
 Move BAS data into the DataIOComponentPayeeHist table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOComponentPayeeHist table'

INSERT INTO [DataIOComponentPayeeHst]
 ([mapJobID]
 ,[mapJobRunLogID]
 ,[mapDirectionFlag]
 ,[mapSystemID]
 ,[mapClientID]
 ,[mapRecordType]
 ,[mapActionCode]
 ,[mapErrorCode]
 ,[ClaimID]
 ,[PaymentTypeCode]
 ,[ComponentCode]
 ,[BeginDate]
 ,[SecondaryJurisdictionCode]
 ,[BeginRowDate]
 ,[EndRowDate]
 ,[HistoryRowCreateDate]
 ,[SecondaryJurisdictionTypeCode]
 ,[EndDate]
 ,[RowCreateDate]
 ,[UserCreateID]
 ,[UserUpdateID]
 ,[ComponentAmount]
 ,[ServiceTypeCode]
 ,[AdvicetoPayServiceBenefitPercent]
 ,[PayeeCustomerID]
 ,[PayeeInternalSequenceID]
 ,[PayeeRecordCreateTimestamp]
 ,[BatchProcessCode]
 ,[AssignorCustomerID]
 ,[AssignorInternalSequenceID]
 ,[ExtractDate])
SELECT
 @intJobID                                -- [mapJobID]
 ,@intJobRunLogID                         -- [mapJobRunLogID]
 ,@intDirectionFlag                       -- [mapDirectionFlag]
 ,@intSystemID                            -- [mapSystemID]
 ,@intClientID                            -- [mapClientID]
 ,NULL                                    -- [mapRecordType]
 ,NULL                                    -- [mapActionCode]
 ,NULL                                    -- [mapErrorCode]
 ,C.[ClaimID]
 ,C.[PaymentTypeCode]
 ,C.[ComponentCode]
 ,REPLACE(CONVERT(VARCHAR(10),C.BeginDate,102),'.','-')
 ,C.[SecondaryJurisdictionCode]
 ,C.[BeginRowDate]
 ,C.[EndRowDate]
 ,C.[HistoryRowCreateDate]
 ,C.[SecondaryJurisdictionTypeCode]
 ,C.[EndDate]
 ,C.[RowCreateDate]
 ,C.[UserCreateID]
 ,C.[UserUpdateID]
 ,C.[ComponentAmount]
 ,C.[ServiceTypeCode]
 ,C.[AdvicetoPayServiceBenefitPercent]
 ,C.[PayeeCustomerID]
 ,C.[PayeeInternalSequenceID]
 ,C.[PayeeRecordCreateTimestamp]
 ,C.[BatchProcessCode]
 ,C.[AssignorCustomerID]
 ,C.[AssignorInternalSequenceID]
 ,C.[ExtractDate]
FROM [basComponentPayeeHst] C
WHERE C.mapJobId = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR



/*************************************************************************
 Move BAS data into the DataIOClaimPaymentStatus table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOClaimPaymentStatus table'

INSERT INTO DataIOClaimPaymentStatus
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
  ,[PaymentStatusRecordCreateTimestamp]
  ,[BeginRowDate]
  ,[EndRowDate]
  ,[UserCreateID]
  ,[ClaimPaymentStatusCode]
  ,[SourceModuleID]
  ,[BatchCycleDate]
  ,[ExtractDate])
SELECT DISTINCT  @intJobID      -- [mapJobID]
  ,@intJobRunLogID      -- [mapJobRunLogID]
  ,@intDirectionFlag      -- [mapDirectionFlag]
  ,@intSystemID       -- [mapSystemID]
  ,@intClientID       -- [mapClientID]
  ,NULL         -- [mapRecordType]
  ,NULL         -- [mapActionCode]
  ,NULL      -- [mapErrorCode]
  ,NULL         -- [ClientGroupID]
  ,NULL     -- [ClientKey]
  ,cl.ClaimantCustomerID     -- [SubscriberID]
  ,cl.ClaimantCustomerID     -- [MemberID]
  ,C.ClaimID                           -- [ClaimID]
  ,C.ClaimPaymentID                    -- [ClaimPaymentID]
  ,C.PaymentStatusRecordCreateTimestamp -- [PaymentStatusRecordCreateTimestamp]
  ,C.BeginRowDate                      -- [BeginRowDate]
  ,C.EndRowDate             -- [EndRowDate]
  ,C.UserCreateID                      -- [UserCreateID]
  ,C.ClaimPaymentStatusCode            -- [ClaimPaymentStatusCode]
  ,C.SourceModuleID                    -- [SourceModuleID]
  ,C.BatchCycleDate                    -- [BatchCycleDate]
  ,C.ExtractDate                       -- [ExtractDate]
FROM basClaimPaymentStatus C
 INNER JOIN basClaim cl
  ON C.ClaimID = cl.ClaimID
WHERE C.mapJobID = @intJobID


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
 Move BAS data into the DataIOClaimPayment table
*************************************************************************/

SET @varLogMsg = 'Move BAS data into the DataIOClaimPayment table'

INSERT INTO DataIOClaimPayment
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
  ,cl.ClaimantCustomerID      -- [SubscriberID]
  ,cl.ClaimantCustomerID      -- [MemberID]
  ,C.ClaimID         -- [ClaimID]
  ,C.ClaimPaymentID                    -- [ClaimPaymentID]
  ,C.BeginRowDate                      -- [BeginRowDate]
  ,C.EndRowDate                        -- [EndRowDate]
  ,C.ClaimPaymentRecordCreateTimestamp -- [ClaimPaymentRecordCreateTimestamp]
  ,C.ServiceTypeCode                   -- [ServiceTypeCode]
  ,C.PaymentTypeCode                   -- [PaymentTypeCode]
  ,C.PaymentScheduleUserID             -- [PaymentScheduleUserID]
  ,C.ApproverUserID                    -- [ApproverUserID]
  ,C.CompanyFundCode                   -- [CompanyFundCode]
  ,C.CompanyFundBankID   -- [CompanyFundBankID]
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
  ,C.ClaimPaymentDisplayID    -- [ClaimPaymentDisplayID]
  ,C.PolicyFICAMatchIndicatorCode      -- [PolicyFICAMatchIndicatorCode]
  ,C.AlternateFundingTypeCode          -- [AlternateFundingTypeCode]
  ,C.CheckDate                         -- [CheckDate]
  ,C.ExtractDate        -- [ExtractDate]
FROM basClaimPayment C
 INNER JOIN basClaim cl
  ON C.ClaimID = cl.ClaimID

WHERE C.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
 Move Record 8 data into the dwMapRecord8 table
*************************************************************************/


SET  @varLogMsg = 'Move Record 8 into the dwMapRecord8 table'

INSERT INTO dwMapRecord8 (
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
 LocationCode,
 PayFrequencyCode,
 WageRate,
 JobCode,
 StateCode,
 FirstGivenName,
 LastName,
 DepartmentCode,
 TaxpayerIdentifier,
 WorkedHoursQuantity
)
SELECT mapDataChangeDate,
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
 LocationCode,
 PayFrequencyCode,
 WageRate,
 JobCode,
 StateCode,
 FirstGivenName,
 LastName,
 DepartmentCode,
 TaxpayerIdentifier,
 WorkedHoursQuantity
FROM dwMapRecord8ArchiveHistory
WHERE mapArchiveIsCurrent = 1
AND CustomerIdentifier = ( SELECT SourceExternalID
       FROM mapEmployers me
        INNER JOIN mapJobs mj
         ON me.mapEmployersID = mj.mapEmployersID
       WHERE mj.mapJobsID = @intJobID )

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
