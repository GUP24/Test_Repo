create procedure stage.sp_DataIO_Move_BASFML_To_DataIO
       (
        @intClientID  int,
        @intJobID    int,
        @intSystemID  int,
        @intDirectionFlag int
       )

As Begin

/******************************************************************
Purpose : This Proc will populate the DataIO table(s) with BAS/FML data



Inputs  :
 mapClientID
 mapJobID
 mapSystemID
 mapDirectionFlag

Returns :   None

Authors :   G Finn 01/Jan/2013

History:
            lsh 4/21/16 - Incident # 129935
 Notes:

*******************************************************************/

Declare @intError   int
Declare @varMessage   varchar(2000)
Declare @varSPName   varchar(100)
Declare @varLogMsg   varchar(255)
Declare @varDWGroupID  varchar(20)
Declare @varClientGroupID varchar(20)

Declare @intJobRunLogID  int
Declare @vcRegValue   varchar(255)

DECLARE @dteRunDate DATETIME
DECLARE @dteCurrentDate DATETIME


Set  @varSPName = 'sp_DataIO_Move_BASFML_To_DataIO'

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
 SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)
END
ELSE
BEGIN
 SET @dteRunDate = CONVERT(datetime, @vcRegValue)
END


SET @vcRegValue = NULL
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg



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
 Create Temp Table with ClaimIDs and ClaimantCustomerIDs
*************************************************************************/

SET @varLogMsg = 'Create Temp Table with ClaimIDs and ClaimantCustomerIDs'

SELECT DISTINCT IA.ClaimantCustomerID, IA.ClaimID INTO #t
FROM basIndividualAgreement IA
 INNER JOIN basClaim C
  ON IA.ClaimID = C.ClaimID
  AND IA.mapJobID = C.mapJobID
 INNER JOIN basClaimStatus CS
  ON IA.ClaimID = CS.ClaimID
  AND IA.mapJobID = CS.mapJobID
  AND CS.BeginRowDate = (SELECT MAX(BeginRowDate) From basClaimStatus WHERE ClaimID =CS.ClaimID AND mapJobID=CS.mapJobID)
 INNER JOIN carOCIBASClaimStatusMapping M
  ON M.BASEventCode = CS.ClaimStatusEventCode
  AND M.BASTypeCode = CS.ClaimStatusTypeCode
  AND M.BASReasonCode = CS.ClaimStatusReasonCode
 INNER JOIN mapJobBASPolicy P
  ON IA.PolicyID = P.basPolicyID
  AND IA.mapJobID = P.mapJobID
WHERE IA.mapJobID = @intJobID
 AND M.OCIStatusReason NOT IN ('Marked Up In Error')

 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg











/*************************************************************************
 Move BAS data into the DataIOTCSDemo table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOTCSDemo table'

-- lsh 4/21/16 - Incident # 129935 - Replaced sub-select query to get most recent loadrecordcreatetimestamp
-- with temporary table to store that information by taxpayerid.

create table #TaxPayerMostRecentLoadRecordCreateTimeStamps
(
	TaxPayerID nchar(20) ,
	MaxLoadrecordcreatetimestamp datetime
)

insert into #TaxPayerMostRecentLoadRecordCreateTimeStamps
select TaxpayerID ,
	max(LoadRecordCreateTimestamp) as MaxLoadrecordcreatetimestamp
FROM tcsIndividualInfo
WHERE mapJobID = @intJobID
group by TaxpayerID


INSERT INTO DataIOTCSDemo (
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
 EmployeeTaxpayerID
) SELECT DISTINCT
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
FROM tcsIndividualInfo I
 INNER JOIN basTaxPayerID T
  ON I.mapJobID = T.mapJobID
  AND I.TaxpayerID = REPLACE(T.TaxpayerID, '-', '')
  inner join #TaxPayerMostRecentLoadRecordCreateTimeStamps
	on I.TaxpayerID = #TaxPayerMostRecentLoadRecordCreateTimeStamps.TaxPayerID
		and I.LoadRecordCreateTimestamp = #TaxPayerMostRecentLoadRecordCreateTimeStamps.MaxLoadrecordcreatetimestamp
WHERE I.mapJobID = @intJobID

-- lsh 4/21/16 - Incident # 129935 - Commented out following line because added inner join to #TaxPayerMostRecentLoadRecordCreateTimeStamps above.
--This will ensure no duplicates as it takes the most recent record
--and loadrecordcreatetimestamp = (select max(loadrecordcreatetimestamp)  FROM tcsIndividualInfo WHERE mapJobID = @intJobID and  TaxpayerID=I.TaxpayerID)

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
 Select DISTINCT
  @intJobID,        --mapJobID
  @intJobRunLogID,      --mapJobRunLogID
  @intDirectionFlag,      --mapDirectionFlag
  @intSystemID,       --mapSystemID
  @intClientID,       --mapClientID
  Null,         --mapRecordType
  Null,         --mapActionCode
  Null,         --mapErrorCode
  Null,         --ClientGroupID
  Null,         --ClientKey
  I.ClaimantCustomerID,     --SubscriberID
  I.ClaimantCustomerID,     --MemberID
  I.ClaimID,        --ClaimID
  I.BeginRowDate,       --BeginRowDate
  I.EndRowDate,  --EndRowDate
  I.RowCreateDate,      --RowCreateDate
  I.AdministrationAreaCode,    --AdministrationAreaCode
  I.UserCreateID,       --UserCreateID
  I.UserUpdateID,       --UserUpdateID
  I.InvalidReasonCode,     --InvalidReasonCode
  I.ClaimantCustomerID,     --ClaimantCustomerID
  I.IndividualCoverageSelectionDate,  --IndividualCoverageSelectionDate
  I.PolicyAutomatedSystemCode,   --PolicyAutomatedSystemCode
  I.CoverageAutomatedSystemCode,   --CoverageAutomatedSystemCode
  I.IndividualCoverageEffectiveDate,  --IndividualCoverageEffectiveDate
  I.PolicyID,        --PolicyID
  I.DivisionID,       --DivisionID
  I.TemporaryInsuranceIndicatorCode,  --TemporaryInsuranceIndicatorCode
  I.AntiSelectionIndicatorCode,   --AntiSelectionIndicatorCode
  I.IndividualCoverageTerminationDate, --IndividualCoverageTerminationDate
  I.ReportLocationCustomerID,    --ReportLocationCustomerID
  I.ReportLocationInternalSequenceID,  --ReportLocationInternalSequenceID
  I.ReportGroupID,      --ReportGroupID
  I.PayGroupID,       --PayGroupID
  I.CCPBillControlIdentifier,    --CCPBillControlIdentifier
  I.CCPSectionNumberIdentifier,   --CCPSectionNumberIdentifier
  I.CCPIndividualAgreementIdentifier,  --CCPIndividualAgreementIdentifier
  I.CCPPortabilityIndicator,    --CCPPortabilityIndicator
  I.D_RNS, --D_RNS
  I.ExtractDate       --ExtractDate
 From basIndividualAgreement I
 INNER JOIN #t Tmp
  ON Tmp.ClaimID = I.ClaimID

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
 INNER JOIN #t Tmp
  ON Tmp.ClaimID = C.ClaimID

 Where
  C.mapJobId = @intJobID

 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
 Move BAS data into the DataIOComponentPayee table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOComponentPayee table'

INSERT INTO DataIOComponentPayee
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
  ,[PaymentTypeCode]
  ,[ComponentCode]
  ,[BeginDate]
  ,[SecondaryJurisdictionCode]
  ,[PayeeCustomerID]
  ,[PayeeInternalSequenceID]
  ,[PayeeRecordCreateTimestamp]
  ,[AssignorCustomerID]
  ,[AssignorInternalSequenceID]
  ,[BeginRowDate]
  ,[EndRowDate]
  ,[SecondaryJurisdictionTypeCode]
  ,[EndDate]
  ,[RowCreateDate]
  ,[UserCreateID]
  ,[UserUpdateID]
  ,[ComponentAmount]
  ,[ServiceTypeCode]
  ,[AdvicetoPayServiceBenefitPercent]
  ,[BatchProcessCode]
  ,[PayeeCurrentStatusCode]
  ,[DeleteDate]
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
  ,I.ClaimantCustomerID     -- [SubscriberID]
  ,I.ClaimantCustomerID     -- [MemberID]

  ,C.ClaimID                           -- [ClaimID]
  ,C.PaymentTypeCode                   -- [PaymentTypeCode]
  ,C.ComponentCode                     -- [ComponentCode]
  ,REPLACE(CONVERT(VARCHAR(10),C.BeginDate,102),'.','-')
  --,C.BeginDate                         -- [BeginDate]
  ,C.SecondaryJurisdictionCode         -- [SecondaryJurisdictionCode]
  ,C.PayeeCustomerID                   -- [PayeeCustomerID]
  ,C.PayeeInternalSequenceID           -- [PayeeInternalSequenceID]
  ,C.PayeeRecordCreateTimestamp        -- [PayeeRecordCreateTimestamp]
  ,C.AssignorCustomerID                -- [AssignorCustomerID]
  ,C.AssignorInternalSequenceID        -- [AssignorInternalSequenceID]
  ,C.BeginRowDate                      -- [BeginRowDate]
  ,C.EndRowDate                        -- [EndRowDate]
  ,C.SecondaryJurisdictionTypeCode     -- [SecondaryJurisdictionTypeCode]
  ,C.EndDate     -- [EndDate]
  ,C.RowCreateDate              -- [RowCreateDate]
  ,C.UserCreateID                      -- [UserCreateID]
  ,C.UserUpdateID                      -- [UserUpdateID]
  ,C.ComponentAmount                   -- [ComponentAmount]
  ,C.ServiceTypeCode                   -- [ServiceTypeCode]
  ,C.AdvicetoPayServiceBenefitPercent  -- [AdvicetoPayServiceBenefitPercent]
  ,C.BatchProcessCode                  -- [BatchProcessCode]
  ,C.PayeeCurrentStatusCode            -- [PayeeCurrentStatusCode]
  ,C.DeleteDate                        -- [DeleteDate]
  ,C.ExtractDate                       -- [ExtractDate]
FROM basComponentPayee C
 INNER JOIN basIndividualAgreement I
 ON C.ClaimID = I.ClaimID
 AND C.mapJobID = I.mapJobID
 INNER JOIN #t Tmp
  ON Tmp.ClaimID = I.ClaimID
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
SELECT DISTINCT @intJobID        -- [mapJobID]
  ,@intJobRunLogID      -- [mapJobRunLogID]
  ,@intDirectionFlag      -- [mapDirectionFlag]
  ,@intSystemID       -- [mapSystemID]
  ,@intClientID       -- [mapClientID]
  ,NULL         -- [mapRecordType]
  ,NULL         -- [mapActionCode]
  ,NULL         -- [mapErrorCode]
  ,NULL         -- [ClientGroupID]
  ,NULL         -- [ClientKey]
  ,C.ClaimantCustomerID     --SubscriberID
  ,C.ClaimantCustomerID     --MemberID

  ,C.ClaimID                           -- [ClaimID]
  ,C.BeginRowDate                      -- [BeginRowDate]
  ,C.EndRowDate                        -- [EndRowDate]
  ,C.UserCreateID                      -- [UserCreateID]
  ,C.ClaimantCustomerID               -- [ClaimantCustomerID]
  ,C.ClaimantInsuredRelationshipTypeCode -- [ClaimantInsuredRelationshipTypeCode]
  ,C.DisabilityEventCode               -- [DisabilityEventCode]
  ,C.OccupationRelatedCode             -- [OccupationRelatedCode]
  ,C.PrimaryDiagnosisCode              -- [PrimaryDiagnosisCode]
  ,C.SecondaryDiagnosisCode            -- [SecondaryDiagnosisCode]
  ,C.DisabilityBeginDate    -- [DisabilityBeginDate]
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
  ON Tmp.ClaimID = C.ClaimID
WHERE C.mapJobID = @intJobID

 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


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
  ,@intSystemID   -- [mapSystemID]
  ,@intClientID       -- [mapClientID]
  ,NULL         -- [mapRecordType]
  ,NULL         -- [mapActionCode]
  ,NULL         -- [mapErrorCode]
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
  INNER JOIN #t Tmp
  ON Tmp.ClaimID = C.ClaimID

WHERE C.mapJobID = @intJobID

 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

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
  ,C.ClaimPaymentDisplayID             -- [ClaimPaymentDisplayID]
  ,C.PolicyFICAMatchIndicatorCode      -- [PolicyFICAMatchIndicatorCode]
  ,C.AlternateFundingTypeCode          -- [AlternateFundingTypeCode]
  ,C.CheckDate                         -- [CheckDate]
  ,C.ExtractDate        -- [ExtractDate]
FROM basClaimPayment C
 INNER JOIN basClaim cl
  ON C.ClaimID = cl.ClaimID
  INNER JOIN #t Tmp
  ON Tmp.ClaimID = C.ClaimID

WHERE C.mapJobID = @intJobID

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
  INNER JOIN #t Tmp
  ON Tmp.ClaimID = C.ClaimID

 Where
  C.mapJobId = @intJobID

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
 Select DISTINCT
  @intJobID,        --mapJobID
  @intJobRunLogID,      --mapJobRunLogID
  @intDirectionFlag,      --mapDirectionFlag
  @intSystemID,       --mapSystemID
  @intClientID,       --mapClientID
  Null,         --mapRecordType
  Null,         --mapActionCode
  Null,         --mapErrorCode
  Null,         --ClientGroupID
  Null,         --ClientKey
  C.ClaimantCustomerID,     --SubscriberID
  C.ClaimantCustomerID,     --MemberID
  C.ClaimID,        --ClaimID
  C.BeginRowDate,       --BeginRowDate
  C.EndRowDate,       --EndRowDate
  C.RowCreateDate,    --RowCreateDate
  C.UserCreateID,   --UserCreateID
  C.UserUpdateID,       --UserUpdateID
  C.InvalidReasonCode,     --InvalidReasonCode
  C.ClaimantCustomerID,     --ClaimantCustomerID
  C.PlanEarningsAmount,     --PlanEarningsAmount
  C.EarningsFrequencyModeCode,   --EarningsFrequencyModeCode
  C.EmployeeAlterTaxContributionPercent, --EmployeeAlterTaxContributionPercent
  C.EmployeeAlterTaxOverrideCode,   --EmployeeAlterTaxOverrideCode
  C.PlanEliminationQuantity,    --PlanEliminationQuantity
  C.PlanEliminationModeCode,    --PlanEliminationModeCode
  C.PlanEliminationPeriodEndDate,   --PlanEliminationPeriodEndDate
  C.DurationBasisCode,     --DurationBasisCode
  C.PlanMaximumDurationQuantity,   --PlanMaximumDurationQuantity
  C.PlanMaximumDurationModeCode,   --PlanMaximumDurationModeCode
  C.PlanMaximumDurationDate,    --PlanMaximumDurationDate
  C.PlanBasicBenefitAmount,    --PlanBasicBenefitAmount
  C.PlanMinimumBenefitAmount,    --PlanMinimumBenefitAmount
  C.UserEliminationDayQuantity,   --UserEliminationDayQuantity
  C.UserEliminationPeriodEndDate,   --UserEliminationPeriodEndDate
  C.UserMaximumDurationQuantity,   --UserMaximumDurationQuantity
  C.UserMaximumDurationModeCode,   --UserMaximumDurationModeCode
  C.UserMaximumDurationDayQuantity,  --UserMaximumDurationDayQuantity
  C.UserMaximumDurationDate,    --UserMaximumDurationDate
  C.CGFSBenefitPercent,     --CGFSBenefitPercent
  C.WorkWeekQuantity,      --WorkWeekQuantity
  C.MonthlyBasisCode,      --MonthlyBasisCode
  C.ClaimPayFrequencyCode,    --ClaimPayFrequencyCode
  C.ExtractDate       --ExtractDate
 From basSTDClaimCoverage C
 INNER JOIN #t Tmp
  ON Tmp.ClaimID = C.ClaimID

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
 Select DISTINCT
  @intJobID,      --mapJobID
  @intJobRunLogID,  --mapJobRunLogID
  @intDirectionFlag,     --mapDirectionFlag
  @intSystemID,      --mapSystemID
  @intClientID,      --mapClientID
  NULL,        --mapRecordType
  NULL,       --mapActionCode
  NULL,        --mapErrorCode
  NULL,        --ClientGroupID
  NULL,        --ClientKey
  I.ClaimantCustomerID,    --SubscriberID
  I.ClaimantCustomerID,    --MemberID
  C.ClaimID,       --ClaimID
  C.ClaimPaymentID,     --ClaimPaymentID
  C.BeginRowDate,      --BeginRowDate
  C.EndRowDate,      --EndRowDate
  C.ComponentCode,     --ComponentCode
  C.BeginDate,      --BeginDate
  C.SecondaryJurisdictionCode,  --SecondaryJurisdictionCode
  C.SecondaryJurisdictionTypeCode, --SecondaryJurisdictionTypeCode
  C.EndDate,       --EndDate
  C.ComponentAmount,     --ComponentAmount
  C.AdvisetoPayServiceBenefitPercent, --AdvisetoPayServiceBenefitPercent
  C.EOBTextID,      --EOBTextID
  C.ExtractDate      --ExtractDate
 From basClaimPaymentDetail C
 Inner Join basIndividualAgreement I
 On C.ClaimID = I.ClaimID
  AND C.mapJobId = I.mapJobID
  INNER JOIN #t Tmp
  ON Tmp.ClaimID = C.ClaimID

 WHERE C.mapJobID = @intJobID


 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR






/*************************************************************************
 Move FML data into the DataIOFMLEvent table
*************************************************************************/

SET  @varLogMsg = 'Move FML data into the DataIOFMLEvent table'

INSERT INTO
 DataIOFMLEvent
(
  [mapJobID]
 ,[mapJobRunLogID]
 ,[mapDirectionFlag]
 ,[mapSystemID]
 ,[mapClientID]
 ,[mapRecordType]
 ,[mapActionCode]
 ,[mapErrorCode]
 ,[EmployeePartyID]
 ,[EventID]
 ,[BeginDate]
 ,[EndDate]
 ,[ProjectedEndDate]
 ,[RequestDate]
 ,[LastWorkDate]
 ,[RTWDate]
 ,[RTWDateTypeCode]
 ,[HoursLast12MonthsQuantity]
 ,[OpenLeaveIndicatorCode]
 ,[ClosedReasonCode]
 ,[EmployerApprovedLeaveIndicatorCode]
 ,[ChronicConditionIndicatorCode]
 ,[SicknessAccidentIndicatorCode]
 ,[STDNotificationDate]
 ,[ReasonForLeaveID]
 ,[ReasonForLeaveDetailedID]
 ,[ServiceAgreementID]
 ,[LeaveApproverName]
 ,[LeaveInitiatorName]
 ,[IntakeCompleteTimestamp]
 ,[CreateUserID]
 ,[UpdateUserID]
 ,[CreateDate]
 ,[UpdateDate]

)
SELECT
 @intJobID
 ,@intJobRunLogID
 ,@intDirectionFlag
 ,@intSystemID
 ,@intClientID
 ,NULL
 ,NULL
 ,NULL
 ,EV.[FMLEmployee_PartyID]
 ,EV.[EventID]
 ,EV.[BeginDate]
 ,EV.[EndDate]
 ,EV.[ProjectedEndDate]
 ,EV.[RequestDate]
 ,EV.[LastWorkDate]
 ,EV.[RTWDate]
 ,EV.[RTWDateTypeCode]
 ,EV.[HoursLast12MonthsQuantity]
 ,EV.[OpenLeaveIndicatorCode]
 ,EV.[ClosedReasonCode]
 ,EV.[EmployerApprovedLeaveIndicatorCode]
 ,EV.[ChronicConditionIndicatorCode]
 ,EV.[SicknessAccidentIndicatorCode]
 ,EV.[STDNotificationDate]
 ,EV.[FMLRefReasonForLeave_ID]
 ,EV.[FMLRefReasonForLeaveDescription_ID]
 ,EV.[ServiceAgreementID]
 ,EV.[LeaveApproverName]
 ,EV.[LeaveInitiatorName]
 ,EV.[IntakeCompleteTimestamp]
 ,EV.[CreateUserID]
 ,EV.[UpdateUserID]
 ,EV.[CreateDate]
 ,EV.[UpdateDate]
FROM
 [FMLEvent] EV
WHERE
 EV.mapJobID = @intJobID
AND
 EV.mapJobRunDate=@dteRunDate


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR






/*************************************************************************
 Move FML data into the DataIOFMLEventSTDClaim table
*************************************************************************/

SET  @varLogMsg = 'Move FML data into the DataIOFMLEventSTDClaim table'

INSERT INTO
 DataIOFMLEventSTDClaim
(
  [mapJobID]
 ,[mapJobRunLogID]
 ,[mapDirectionFlag]
 ,[mapSystemID]
 ,[mapClientID]
 ,[mapRecordType]
 ,[mapActionCode]
 ,[mapErrorCode]
 ,[EventID]
 ,[ClaimID]
 ,[ClaimSystemCode]
 ,[CreateDate]
 ,[UpdateDate]

)
SELECT
  @intJobID
 ,@intJobRunLogID
 ,@intDirectionFlag
 ,@intSystemID
 ,@intClientID
 ,NULL
 ,NULL
 ,NULL
 ,EVSTD.[FMLEvent_EventID]
 ,EVSTD.[ClaimID]
 ,EVSTD.[ClaimSystemCode]
 ,EVSTD.[CreateDate]
 ,EVSTD.[UpdateDate]
FROM
 FMLEventSTDClaim EVSTD
WHERE
 EVSTD.mapJobID = @intJobID
AND
 EVSTD.mapJobRunDate=@dteRunDate


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR



/*************************************************************************
 Move FML data into the DataIOFMLLeave table
*************************************************************************/

SET  @varLogMsg = 'Move FML data into the DataIOFMLLeave table'

INSERT INTO
 DataIOFMLLeave
(
  [mapJobID]
 ,[mapJobRunLogID]
 ,[mapDirectionFlag]
 ,[mapSystemID]
 ,[mapClientID]
 ,[mapRecordType]
 ,[mapActionCode]
 ,[mapErrorCode]
 ,[PeriodID]
 ,[PhaseID]
 ,[ClassificationID]
 ,[WorkScheduleID]
 ,[EventID]
 ,[BeginDate]
 ,[EndDate]
 ,[RequestDate]
 ,[PeriodTypeCode]
 ,[CancelledIndicatorCode]
 ,[HoursPerWeekScheduledOffQuantity]
 ,[CreateDate]
 ,[UpdateDate]
)
SELECT
  @intJobID
 ,@intJobRunLogID
 ,@intDirectionFlag
 ,@intSystemID
 ,@intClientID
 ,NULL
 ,NULL
 ,NULL
 ,EP.[PeriodID]
 ,EP.[PhaseID]
 ,EP.FMLRefLeavePeriodClassification_ClassificationID
 ,EP.[WorkScheduleID]
 ,EP.[FMLEvent_EventID]
 ,EP.[BeginDate]
 ,EP.[EndDate]
 ,EP.[RequestDate]
 ,EP.[PeriodTypeCode]
 ,EP.[CancelledIndicatorCode]
 ,EP.[HoursPerWeekScheduledOffQuantity]
 ,EP.[CreateDate]
 ,EP.[UpdateDate]
FROM
 [FMLEventLeavePeriod] EP
WHERE
 EP.mapJobID = @intJobID
AND
 EP.mapJobRunDate=@dteRunDate




EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR





/*************************************************************************
 Move FML data into the DataIOFMLEventProtectionEligibility table
*************************************************************************/

SET  @varLogMsg = 'Move FML data into the DataIOFMLEventProtectionEligibility table'

INSERT INTO
 DataIOFMLEventProtectionEligibility
(
  [mapJobID]
 ,[mapJobRunLogID]
 ,[mapDirectionFlag]
 ,[mapSystemID]
 ,[mapClientID]
 ,[mapRecordType]
 ,[mapActionCode]
 ,[mapErrorCode]
 ,[EventID]
 ,[EligibilityReasonCode]
 ,[EligibilityReasonOtherText]
 ,[EligibilityIndicatorCode]
 ,[SituationID]
 ,[ProtectionTypeID]
 ,[CreateDate]
 ,[UpdateDate]
)
SELECT
  @intJobID
 ,@intJobRunLogID
 ,@intDirectionFlag
 ,@intSystemID
 ,@intClientID
 ,NULL
 ,NULL
 ,NULL
 ,EPE.[FMLEvent_EventID]
 ,EPE.[EligibilityReasonCode]
 ,EPE.[EligibilityReasonOtherText]
 ,EPE.[EligibilityIndicatorCode]
 ,EPE.[SituationID]
 ,EPE.[ProtectionTypeID]
 ,EPE.[CreateDate]
 ,EPE.[UpdateDate]
FROM
 FMLEventProtectionEligibility    EPE
WHERE
 EPE.mapJobID = @intJobID
AND
 EPE.mapJobRunDate=@dteRunDate



EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR






/*************************************************************************
 Move FML data into the DataIOFMLEventWorkSchedule table
*************************************************************************/

SET  @varLogMsg = 'Move FML data into the DataIOFMLEventWorkSchedule table'

INSERT INTO
 DataIOFMLEventWorkSchedule
(
  [mapJobID]
 ,[mapJobRunLogID]
 ,[mapDirectionFlag]
 ,[mapSystemID]
 ,[mapClientID]
 ,[mapRecordType]
 ,[mapActionCode]
 ,[mapErrorCode]
 ,[WorkScheduleID]
 ,[EventID]
 ,[BeginDate]
 ,[EndDate]
 ,[AverageDaysWorkedPerWeekQuantity]
 ,[AverageHoursWorkedPerWeekQuantity]
 ,[MondayScheduledWorkdayIndicator]
 ,[TuesdayScheduledWorkdayIndicator]
 ,[WednesdayScheduledWorkdayIndicator]
 ,[ThursdayScheduledWorkdayIndicator]
 ,[FridayScheduledWorkdayIndicator]
 ,[SaturdayScheduledWorkdayIndicator]
 ,[SundayScheduledWorkdayIndicator]
 ,[WorkScheduleVariesIndicatorCode]
 ,[CreateDate]
 ,[UpdateDate]
)
SELECT
  @intJobID
 ,@intJobRunLogID
 ,@intDirectionFlag
 ,@intSystemID
 ,@intClientID
 ,NULL
 ,NULL
 ,NULL
 ,EWS.[WorkScheduleID]
 ,EWS.[FMLEvent_EventID]
 ,EWS.[BeginDate]
 ,EWS.[EndDate]
 ,EWS.[AverageDaysWorkedPerWeekQuantity]
 ,EWS.[AverageHoursWorkedPerWeekQuantity]
 ,EWS.[MondayScheduledWorkdayIndicator]
 ,EWS.[TuesdayScheduledWorkdayIndicator]
 ,EWS.[WednesdayScheduledWorkdayIndicator]
 ,EWS.[ThursdayScheduledWorkdayIndicator]
 ,EWS.[FridayScheduledWorkdayIndicator]
 ,EWS.[SaturdayScheduledWorkdayIndicator]
 ,EWS.[SundayScheduledWorkdayIndicator]
 ,EWS.[WorkScheduleVariesIndicatorCode]
 ,EWS.[CreateDate]
 ,EWS.[UpdateDate]
FROM
 FMLEventWorkSchedule    EWS
WHERE
 EWS.mapJobID = @intJobID
AND
 EWS.mapJobRunDate=@dteRunDate



EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR





/*************************************************************************
 Move FML data into the DataIOFMLLeaveProtectionStatus table
*************************************************************************/

SET  @varLogMsg = 'Move FML data into the DataIOFMLLeaveProtectionStatus table'

INSERT INTO
 DataIOFMLLeaveProtectionStatus
(
  [mapJobID]
 ,[mapJobRunLogID]
 ,[mapDirectionFlag]
 ,[mapSystemID]
 ,[mapClientID]
 ,[mapRecordType]
 ,[mapActionCode]
 ,[mapErrorCode]
 ,[EventID]
 ,[PeriodID]
 ,[ProtectionTypeID]
 ,[ProtectionStatusID]
 ,[ProtectionStatusDescription]
 ,[ProtectionStatusReasonID]
 ,[DaysProtectionAvailable]
 ,[HoursProtectionAvailable]
 ,[MinutesProtectionAvailable]
 ,[WeeksProtectionAvailable]
 ,[DaysProtectionTaken]
 ,[HoursProtectionTaken]
 ,[MinutesProtectionTaken]
 ,[WeeksProtectionTaken]
 ,[CreateDate]
 ,[UpdateDate]
)
SELECT
  @intJobID
 ,@intJobRunLogID
 ,@intDirectionFlag
 ,@intSystemID
 ,@intClientID
 ,NULL
 ,NULL
 ,NULL
 ,EPPS.[FMLEvent_EventID]
 ,EPPS.[FMLEventLeavePeriod_PeriodID]
 ,EPPS.[ProtectionTypeID]
 ,EPPS.[ProtectionStatusID]
 ,EPPS.[ProtectionStatusDescription]
 ,EPPS.[FLMRefProtectionStatusReason_ID]
 ,EPPS.[DaysProtectionAvailable]
 ,EPPS.[HoursProtectionAvailable]
 ,EPPS.[MinutesProtectionAvailable]
 ,EPPS.[WeeksProtectionAvailable]
 ,EPPS.[DaysProtectionTaken]
 ,EPPS.[HoursProtectionTaken]
 ,EPPS.[MinutesProtectionTaken]
 ,EPPS.[WeeksProtectionTaken]
 ,EPPS.[CreateDate]
 ,EPPS.[UpdateDate]
FROM
 FMLEventLeavePeriodProtectionStatus EPPS
WHERE
 EPPS.mapJobID = @intJobID
AND
 EPPS.mapJobRunDate=@dteRunDate


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR



/*************************************************************************
 Move FML data into the DataIOFMLLeaveIntermittentAbsence table
*************************************************************************/

SET  @varLogMsg = 'Move FML data into the DataIOFMLLeaveIntermittentAbsence table'

INSERT INTO
 DataIOFMLLeaveIntermittentAbsence
(
  [mapJobID]
 ,[mapJobRunLogID]
 ,[mapDirectionFlag]
 ,[mapSystemID]
 ,[mapClientID]
 ,[mapRecordType]
 ,[mapActionCode]
 ,[mapErrorCode]
 ,[IntermittentAbsenceID]
 ,[EventID]
 ,[PeriodID]
 ,[BeginDate]
 ,[EndDate]
 ,[ReportDate]
 ,[HoursAbsentQuantity]
 ,[CreateDate]
 ,[UpdateDate]

)
SELECT
  @intJobID
 ,@intJobRunLogID
 ,@intDirectionFlag
 ,@intSystemID
 ,@intClientID
 ,NULL
 ,NULL
 ,NULL
 ,EPIM.[IntermittentAbsenceID]
 ,EPIM.[FMLEvent_EventID]
 ,EPIM.[FMLEventLeavePeriod_PeriodID]
 ,EPIM.[BeginDate]
 ,EPIM.[EndDate]
 ,EPIM.[ReportDate]
 ,EPIM.[HoursAbsentQuantity]
 ,EPIM.[CreateDate]
 ,EPIM.[UpdateDate]
FROM
 FMLEventLeavePeriodIntermittentAbsence EPIM
WHERE
 EPIM.mapJobID = @intJobID
AND
 EPIM.mapJobRunDate=@dteRunDate



EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR




/*************************************************************************
 Move FML data into the DataIOFMLRefProtectionStatusReason table
*************************************************************************/

SET  @varLogMsg = 'Move FML data into the DataIOFMLRefProtectionStatusReason table'

INSERT INTO
DataIOFMLRefProtectionStatusReason
(
  [mapJobID]
 ,[mapJobRunLogID]
 ,[mapDirectionFlag]
 ,[mapSystemID]
 ,[mapClientID]
 ,[mapRecordType]
 ,[mapActionCode]
 ,[mapErrorCode]
 ,[ID]
 ,[StatusID]
 ,[ShortDescription]
 ,[LongDescription]
 ,[CreateDate]
 ,[UpdateDate]
)
SELECT
  @intJobID
 ,@intJobRunLogID
 ,@intDirectionFlag
 ,@intSystemID
 ,@intClientID
 ,NULL
 ,NULL
 ,NULL
 ,REFPS.[ID]
 ,REFPS.[StatusID]
 ,REFPS.[ShortDescription]
 ,REFPS.[LongDescription]
 ,REFPS.[CreateDate]
 ,REFPS.[UpdateDate]

FROM
 FMLRefProtectionStatusReason REFPS
WHERE
 REFPS.mapJobID = @intJobID
AND
 REFPS.mapJobRunDate=@dteRunDate



EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR




/*************************************************************************
 Move FML data into the DataIOFMLRefReasonForLeave table
*************************************************************************/

SET  @varLogMsg = 'Move FML data into the DataIOFMLRefReasonForLeave table'

INSERT INTO
 DataIOFMLRefReasonForLeave
(
 [mapJobID]
,[mapJobRunLogID]
,[mapDirectionFlag]
,[mapSystemID]
,[mapClientID]
,[mapRecordType]
,[mapActionCode]
,[mapErrorCode]
,[ID]
,[CategoryID]
,[CategoryDescription]
,[ShortDescription]
,[LongDescription]
,[ReportDescription]
,[LeavePhaseRequired]
,[CreateDate]
,[UpdateDate]

)

SELECT
 @intJobID
 ,@intJobRunLogID
 ,@intDirectionFlag
 ,@intSystemID
 ,@intClientID
 ,NULL
 ,NULL
 ,NULL
 ,REFRL.[ID]
 ,REFRL.[CategoryID]
 ,REFRL.[CategoryDescription]
 ,REFRL.[ShortDescription]
 ,REFRL.[LongDescription]
 ,REFRL.[ReportDescription]
 ,REFRL.[LeavePhaseRequired]
 ,REFRL.[CreateDate]
 ,REFRL.[UpdateDate]

FROM
 FMLRefReasonForLeave REFRL
WHERE
 REFRL.mapJobID = @intJobID
AND
 REFRL.mapJobRunDate=@dteRunDate



EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR





/*************************************************************************
 Move FML data into the DataIOFMLRefReasonForLeaveDetailed table
*************************************************************************/

SET  @varLogMsg = 'Move FML data into the DataIOFMLRefReasonForLeaveDetailed table'

INSERT INTO
 DataIOFMLRefReasonForLeaveDetailed
(
 [mapJobID]
 ,[mapJobRunLogID]
 ,[mapDirectionFlag]
 ,[mapSystemID]
 ,[mapClientID]
 ,[mapRecordType]
 ,[mapActionCode]
 ,[mapErrorCode]
 ,[ID]
 ,[ReasonForLeaveID]
 ,[ShortDescription]
 ,[LongDescription]
 ,[CreateDate]
 ,[UpdateDate]


)

SELECT
  @intJobID
 ,@intJobRunLogID
 ,@intDirectionFlag
 ,@intSystemID
 ,@intClientID
 ,NULL
 ,NULL
 ,NULL
 ,REFRLD.[ID]
 ,REFRLD.[FMLRefReasonForLeave_ID]
 ,REFRLD.[ShortDescription]
 ,REFRLD.[LongDescription]
 ,REFRLD.[CreateDate]
 ,REFRLD.[UpdateDate]
FROM
 FMLRefReasonForLeaveDetailed REFRLD
WHERE
 REFRLD.mapJobID = @intJobID
AND
 REFRLD.mapJobRunDate=@dteRunDate


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
 Move FML data into the DataIOFMLRefLeavePeriodClassification table
*************************************************************************/

SET  @varLogMsg = 'Move FML data into the DataIOFMLRefLeavePeriodClassification table'

INSERT INTO
 DataIOFMLRefLeaveClassification
(
  [mapJobID]
 ,[mapJobRunLogID]
 ,[mapDirectionFlag]
 ,[mapSystemID]
 ,[mapClientID]
 ,[mapRecordType]
 ,[mapActionCode]
 ,[mapErrorCode]
 ,[ClassificationID]
 ,[ShortDescription]
 ,[LongDescription]
 ,[FMLACoverageIndicatorCode]
 ,[OtherCoverageIndicatorCode]
 ,[STDCoverageIndicatorCode]
 ,[StatusProtectionsIndicatorCode]
 ,[WorkersCompensationIndicatorCode]
 ,[MaintainedByMethodCode]
 ,[ActiveIndicatorCode]
 ,[CreateRecordUserId]
 ,[UpdateRecordUserId]
 ,[CreateDate]
 ,[UpdateDate]


)

SELECT
  @intJobID
 ,@intJobRunLogID
 ,@intDirectionFlag
 ,@intSystemID
 ,@intClientID
 ,NULL
 ,NULL
 ,NULL
 ,REFCLS.[ClassificationID]
 ,REFCLS.[ShortDescription]
 ,REFCLS.[LongDescription]
 ,REFCLS.[FMLACoverageIndicatorCode]
 ,REFCLS.[OtherCoverageIndicatorCode]
 ,REFCLS.[STDCoverageIndicatorCode]
 ,REFCLS.[StatusProtectionsIndicatorCode]
 ,REFCLS.[WorkersCompensationIndicatorCode]
 ,REFCLS.[MaintainedByMethodCode]
 ,REFCLS.[ActiveIndicatorCode]
 ,REFCLS.[CreateRecordUserId]
 ,REFCLS.[UpdateRecordUserId]
 ,REFCLS.[CreateDate]
 ,REFCLS.[UpdateDate]
FROM
 FMLRefLeavePeriodClassification  REFCLS
WHERE
 REFCLS.mapJobID = @intJobID
AND
 REFCLS.mapJobRunDate=@dteRunDate


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
 Move FML data into the DataIOFMLEmployee table
*************************************************************************/

SET  @varLogMsg = 'Move FML data into the DataIOFMLEmployee table'

INSERT INTO
 DataIOFMLEmployee
(
[mapJobID]
,[mapJobRunLogID]
,[mapDirectionFlag]
,[mapSystemID]
,[mapClientID]
,[mapRecordType]
,[mapActionCode]
,[mapErrorCode]
,[PartyID]
,[EmployerPartyId]
,[Prefix]
,[Suffix]
,[LastName]
,[FirstName]
,[MiddleName]
,[Gender]
,[DateOfBirth]
,[MaritalStatus]
,[TaxPayerID]
,[TaxPayerIDType]
,[PartyIDLocationCode]
,[EmployeeID]
,[JobTitle]
,[OriginalHireDate]
,[HireDate]
,[STDCoverageBeginDate]
,[EconomicHardshipIndicatorCode]
,[SpouseEmployedBySameEmployerIndicator]
,[KeyEmployeeIndicator]
,[ReportGroupId]
,[EarningsTypeCode]
,[WeekEarningsAmount]
,[CreateDate]
,[UpdateDate]


)

SELECT  DISTINCT
 @intJobID
 ,@intJobRunLogID
 ,@intDirectionFlag
 ,@intSystemID
 ,@intClientID
 ,NULL
 ,NULL
 ,NULL
 ,IND.[PartyID]
 ,IND.[EmployerPartyId]
 ,IND.[Prefix]
 ,IND.[Suffix]
 ,IND.[LastName]
 ,IND.[FirstName]
 ,IND.[MiddleName]
 ,IND.[Gender]
 ,IND.[DateOfBirth]
 ,IND.[MaritalStatus]
 ,TX.TaxPayerID
 ,TX.TaxPayerIDType
 ,EMP.[PartyIDLocationCode]
 ,EMP.[EmployeeID]
 ,EMP.[JobTitle]
 ,EMP.[OriginalHireDate]
 ,EMP.[HireDate]
 ,EMP.[STDCoverageBeginDate]
 ,EMP.[EconomicHardshipIndicatorCode]
 ,EMP.[SpouseEmployedBySameEmployerIndicator]
 ,EMP.[KeyEmployeeIndicator]
 ,EMP.[ReportGroupId]
 ,EMP.[EarningsTypeCode]
 ,EMP.[WeekEarningsAmount]
 ,IND.[CreateDate]
 ,IND.[UpdateDate]
FROM
 FMLEmployeeIndividual IND
LEFT JOIN
 FMLEmployeeTaxPayer TX ON IND.PartyID = TX.PartyId AND IND.mapJobID=TX.mapJobID  AND TX.mapJobRunDate=@dteRunDate  AND IND.EmployerPartyId=TX.EmployerPartyId
LEFT JOIN
 FMLEmployeeEmploymentInfo EMP ON IND.PartyID = EMP.PartyId AND IND.mapJobID=EMP.mapJobID  AND EMP.mapJobRunDate=@dteRunDate   AND IND.EmployerPartyId=EMP.EmployerPartyId
WHERE
 IND.mapJobID = @intJobID   AND   IND.mapJobRunDate=@dteRunDate



EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR




/*************************************************************************
 Move FML data into the DataIOFMLActionHistory table
*************************************************************************/

SET  @varLogMsg = 'Move FML data into the DataIOFMLActionHistory table'

INSERT INTO
 DataIOFMLActionHistory
(
  [mapJobID]
 ,[mapJobRunLogID]
 ,[mapDirectionFlag]
 ,[mapSystemID]
 ,[mapClientID]
 ,[mapRecordType]
 ,[mapActionCode]
 ,[mapErrorCode]
 ,[ActionID]
 ,[LeaveActionID]
 ,[EventID]
 ,[PeriodID]
 ,[MediaID]
 ,[UserID]
 ,[EffectiveDate]
 ,[GeneratedMethodCode]
 ,[CreateDate]
 ,[UpdateDate]
)
SELECT
  @intJobID
 ,@intJobRunLogID
 ,@intDirectionFlag
 ,@intSystemID
 ,@intClientID
 ,NULL
 ,NULL
 ,NULL
 ,ACTHST.[ActionID]
 ,ACTHST.[LeaveActionID]
 ,ACTHST.[FMLEvent_EventID]
 ,ACTHST.[FMLEventPeriod_PeriodID]
 ,ACTHST.[MediaID]
 ,ACTHST.[UserID]
 ,ACTHST.[EffectiveDate]
 ,ACTHST.[GeneratedMethodCode]
 ,ACTHST.[CreateDate]
 ,ACTHST.[UpdateDate]


FROM
 FMLActionHistory ACTHST
WHERE
 ACTHST.mapJobID = @intJobID
AND
 ACTHST.mapJobRunDate=@dteRunDate



EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR



 /* *************************************************************************
  Move FML data into the DataIOFMLEmployeeAddress table
*************************************************************************/

SET  @varLogMsg = 'Move FML data into the DataIOFMLEmployeeAddress table'

INSERT INTO
 DataIOFMLEmployeeAddress
(
[mapJobID]
,[mapJobRunLogID]
,[mapDirectionFlag]
,[mapSystemID]
,[mapClientID]
,[mapRecordType]
,[mapActionCode]
,[mapErrorCode]
,[PartyID]
,[EmployerPartyId]
,[AddressSequenceID]
,[RevisionID]
,[AddressType]
,[AddressBeginDate]
,[AddressEndDate]
,[AddressLine1]
,[AddressLine2]
,[AddressLine3]
,[City]
,[Country]
,[PostalCode]
,[SecondaryJurisdictionCode]
,[SecondaryJurisdictionCodeType]
,[DefaultIndicatorCode]
,[CreateDate]
,[UpdateDate]


)

SELECT  DISTINCT
 @intJobID
 ,@intJobRunLogID
 ,@intDirectionFlag
 ,@intSystemID
 ,@intClientID
 ,NULL
 ,NULL
 ,NULL
 ,AD.[PartyID]
 ,AD.[EmployerPartyId]
 ,AD.[AddressSequenceID]
 ,AD.[RevisionID]
 ,AD.[AddressType]
 ,AD.[BeginDate]
 ,AD.[EndDate]
 ,AD.[AddressLine1]
 ,AD.[AddressLine2]
 ,AD.[AddressLine3]
 ,AD.[City]
 ,AD.[Country]
 ,AD.[PostalCode]
 ,AD.[SecondaryJurisdictionCode]
 ,AD.[SecondaryJurisdictionCodeType]
 ,AD.[DefaultIndicatorCode]
 ,AD.[CreateDate]
 ,AD.[UpdateDate]
FROM
 FMLEmployeeAddress AD
WHERE
 AD.mapJobID = @intJobID  AND AD.mapJobRunDate=@dteRunDate



EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR




/**************************************************************************
  Update the Leave Status based on the Protection Status
*************************************************************************/

SET  @varLogMsg = ' Update the Leave Status based on the Protection Status '


 UPDATE DataIOFMLLeave
 SET CurrentStatus = Latest.OCIStatus
 FROM DataIOFMLLeave LV
INNER JOIN (
 SELECT   LPS.EventID AS Eventid, LPS.PeriodID AS PERIOD,OCIStatus AS OCIStatus, row_number() OVER (PARTITION BY LPS.EventID, LPS.PeriodID ORDER BY [Priority]) AS Priority
     FROM DataIOFMLLeaveProtectionStatus LPS
     INNER JOIN [FMLOCIRefLeaveStatus] REF ON REF.[FMLLeaveProtectionStatusID] = LPS.ProtectionStatusID
     WHERE LPS.mapJobID    = @intJobID
       ) AS Latest

          ON Latest.Priority=1 AND LATEST.EventId=LV.EventId and Latest.PERIOD=LV.PeriodId

   WHERE LV.mapJobid=@intJobID


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR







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
