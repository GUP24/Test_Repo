create procedure stage.sp_DataIO_Move_BAS_to_DataIO_IBC_Payroll
       (
        @intClientID  int,
        @intJobID    int,
        @intSystemID  int,
        @intDirectionFlag int
       )

As Begin

/******************************************************************
Purpose : This Proc will populate the DataIO table(s) for the IBC Payroll Feed

Table(s):
 DataIOMember
 DataIOClaim
 DataIOClaimantInfo
 DataIOClaimPayment
 DataIOClaimPaymentDetail
 DataIOClaimPaymentStatus
 DataIOClaimStatus
 DataIOIndividualAgreement
 DataIOIndividualPlan

Inputs  : mapClientID, mapJobID, mapSystemID, mapDirectionFlag

Returns : None

Authors : Richard W Collins  11-Nov-2014
          QC #198005

History:

Notes:

*******************************************************************/

Declare @intError   int
Declare @varMessage   varchar(2000)
Declare @varSPName   varchar(100)
Declare @varLogMsg   varchar(255)

DECLARE @intArchiveLoadLogID   int

Declare @intJobRunLogID  int
Declare @vcRegValue   varchar(255)

DECLARE @runDate DATETIME
DECLARE @dtePayrollBeginDate DATETIME
DECLARE @dtePayrollEndDate DATETIME

DECLARE @intDaysInJobPeriod as int = 7
DECLARE @bitUpdateLastRunDate as bit = 0

Set  @varSPName = 'sp_DataIO_Move_BAS_to_DataIO_IBC_Payroll'

SET DATEFORMAT MDY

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




/******************************************************************
  Get RestoreArchiveFromLoadLogID
*******************************************************************/

SET @varLogMsg = 'Get RestoreArchiveFromLoadLogID'

EXEC sp_mapGetDBRegValue @intClientID,
       @intJobID,
       'RestoreArchiveFromLoadLogID',
       @vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISNUMERIC(@vcRegValue) = 0)
BEGIN
 SET @intArchiveLoadLogID = -1
END
ELSE
BEGIN
 SET @intArchiveLoadLogID = @vcRegValue
END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
 Restore Archive Data

 This is done for performance reasons as it will filter the selection
 criteria significantly
*************************************************************************/
IF (@intArchiveLoadLogID > 0)
BEGIN
 SET @varLogMsg = 'Clear ArchiveDataIOGenericBAS'

 DELETE FROM ArchiveDataIOGenericBAS
 WHERE mapJobId = @intJobID
  AND mapDirectionFlag=0

 SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

 SET @varLogMsg = 'Populate ArchiveDataIOGenericBAS'

 INSERT INTO ArchiveDataIOGenericBAS
 SELECT * FROM ArchiveDataIOGenericBASHistory
 WHERE mapArchiveBeginLogID <= @intArchiveLoadLogID
  AND mapArchiveEndLogID >= @intArchiveLoadLogID
  AND mapDirectionFlag = 0
  AND mapRecordType IN ('D')
  AND mapJobId = @intJobID

 SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
END




/******************************************************************
  Get Job Run Date,
*******************************************************************/
EXEC sp_Util_BAS_PayPeriodDates @intClientID,
                                @intJobID,
                                @intDaysInJobPeriod,  --# of days in period
                                @bitUpdateLastRunDate,
                                @runDate OUTPUT,
                                @dtePayrollBeginDate OUTPUT,
                                @dtePayrollEndDate OUTPUT



SET @varLogMsg = 'Set Run Date'

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @runDate, 120)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Log Pay dates
*******************************************************************/
SET @varLogMsg = 'Get Prior Weekly Pay Period Dates'

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @dtePayrollBeginDate, 120) + ' - ' + CONVERT(VARCHAR, @dtePayrollEndDate, 120)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
  Move BAS data Into a temporary table
*************************************************************************/

SET   @varLogMsg = 'Create #Table w/Claims Date Range ' + CONVERT(varchar,@dtePayrollBeginDate,101) + ' to ' + CONVERT(varchar,@dtePayrollEndDate,101)


SELECT * INTO #clms
FROM
(
 SELECT CS.ClaimID
 FROM basClaimStatus CS
  INNER JOIN carOCIBASClaimStatusMapping M
   ON M.BASEventCode = CS.ClaimStatusEventCode
   AND M.BASTypeCode = CS.ClaimStatusTypeCode
   AND M.BASReasonCode = CS.ClaimStatusReasonCode
 WHERE CS.mapJobID = @intJobID
  AND M.OCICurrentStatus = 'Open'

 UNION

 SELECT CS.ClaimID
 FROM basClaimStatus CS
  INNER JOIN carOCIBASClaimStatusMapping M
   ON M.BASEventCode = CS.ClaimStatusEventCode
   AND M.BASTypeCode = CS.ClaimStatusTypeCode
   AND M.BASReasonCode = CS.ClaimStatusReasonCode
 WHERE CS.mapJobID = @intJobID
  AND M.OCICurrentStatus = 'Closed'
  AND NOT EXISTS (SELECT 1
      FROM ArchiveDataIOGenericBAS
      WHERE mapJobID = @intJobID
       AND KeyField2 = CS.ClaimID
       AND mapErrorCode IS NOT NULL)
) a


SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/*************************************************************************
 Create Temp Table with ClaimIDs and ClaimantCustomerIDs
*************************************************************************/

SET @varLogMsg = 'Create Temp Table with ClaimIDs and ClaimantCustomerIDs'

SELECT DISTINCT IA.ClaimantCustomerID, IA.ClaimID, LatestPayment.ClaimPaymentID INTO #t
FROM basIndividualAgreement IA
 INNER JOIN mapJobBASPolicy P
  ON IA.PolicyID = P.basPolicyID
  AND IA.mapJobID = P.mapJobID
 LEFT JOIN
 (
  SELECT
    CP.ClaimID
   ,CP.ClaimPaymentID
   ,ROW_NUMBER() OVER(PARTITION BY CP.ClaimID ORDER BY CP.ExtractDate DESC, CP.ClaimPaymentID DESC) as rn
  FROM basClaimPayment CP
  WHERE CP.mapJobID = @intJobID
  AND CP.ExtractDate Between @dtePayrollBeginDate AND @dtePayrollEndDate
 ) LatestPayment
  ON IA.ClaimID = LatestPayment.ClaimID
  AND LatestPayment.rn = 1

WHERE IA.mapJobID = @intJobID
 AND EXISTS (SELECT 1 FROM #clms WHERE ClaimID = IA.ClaimID)

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'



CREATE NONCLUSTERED INDEX IDX_t ON #t (ClaimantCustomerID, ClaimID, ClaimPaymentID)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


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
		,[Email])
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
		,Tmp.ClaimantCustomerID					-- [SubscriberID]
		,Tmp.ClaimantCustomerID					-- [MemberID]
		
		,NULL									-- [MemberGUID]
		,0										-- [TestFlag]
		,'E'									-- [RelationCode]
		,TaxPayer.TaxPayerID					-- [SSN]
		,NULL									-- [DependentOrder]
		,NULL									-- [BeneficiaryCode]
		,NULL									-- [VerificationFlag]
		,NULL									-- [VerificationEffectiveDate]
		,NULL									-- [EmploymentStatusCode]
		,NULL									-- [EmploymentStatusEffectiveDate]
		,NULL									-- [MemberStatusCode]
		,NULL									-- [MemberStatusEffectiveDate]
		,NULL									-- [ClassCode]
		,NULL									-- [ClassEffectiveDate]
		,NULL									-- [LocationCode]
		,NULL									-- [LocationEffectiveDate]
		,NULL									-- [DepartmentCode]
		,NULL									-- [DepartmentEffectiveDate]
		,NULL									-- [JobTitleCode]
		,NULL									-- [JobTitleEffectiveDate]
		,NULL									-- [OccupationCode]
		,NULL									-- [HoursWorkedPerWeek]
		,NULL									-- [PayCycleCode]
		,NULL									-- [PayStatusCode]
		,NULL									-- [PayCheckFreq]
		,Individual.BirthDate					-- [BirthDate]
		,NULL									-- [BirthState]
		,NULL									-- [HireDate]
		,NULL									-- [RehireDate]
		,NULL									-- [AdjustedHireDate]
		,NULL									-- [TerminationDate]			
		,NULL									-- [RetirementDate]			
		,NULL									-- [LOABeginDate]
		,NULL									-- [LOAEndDate]
		,NULL									-- [LOAStatusCode]
		,NULL									-- [LOAPayStatusCode]
		,NULL									-- [LTDBeginDate]
		,NULL									-- [LTDEndDate]
		,Individual.DeathDate					-- [DeathDate]			
		,NULL									-- [DisabledFlag]
		,NULL									-- [LoginUserName]
		,NULL									-- [LoginPassword]
		,Individual.GenderCode					-- [GenderCode]
		,NULL									-- [MaritalStatusCode]
		,IName.PrefixCode						-- [NamePrefix]
		,IName.FirstName						-- [NameFirst]
		,IName.MiddleName						-- [NameMiddle]
		,IName.LastName							-- [NameLast]
		,IName.SuffixText						-- [NameSuffix]
		,IAddress.FirstLineAddress				-- [Address1]
		,IAddress.SecondLineAddress				-- [Address2]
		,IAddress.CityName						-- [City]
		,IAddress.SecondaryJurisdictionCode		-- [State]
		,IAddress.PostalCode					-- [Zip]
		,IAddress.CountyCode					-- [County]
		,NULL									-- [Country]
		,NULL									-- [AddressEffectiveDate]
		,NULL									-- [OverrideEligibilityFlag]
		,NULL									-- [OverrideZip]
		,NULL									-- [OverrideState]
		,NULL									-- [HomePhone]
		,NULL									-- [CellPhone]
		,NULL									-- [WorkPhone]
		,NULL									-- [WorkPhoneExt]
		,NULL									-- [Fax]
		,NULL									-- [Email]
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
	AND Individual.mapJobID = @intJobID
	AND IName.mapJobID = @intJobID
	AND IAddress.mapJobID = @intJobID
	AND TaxPayer.mapJobID = @intJobID


Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR



SET  @varLogMsg = 'Move BAS data into the DataIOMember table TEMP Addresses'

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
FROM DataIOMember M
	INNER JOIN basIndividualAddress IAddress
		ON M.mapJobID = IAddress.mapJobID
		AND M.MemberID = IAddress.CustomerID
WHERE M.mapJobID = @intJobID
	AND IAddress.LocationStatusCode = 'TMP'
	AND IAddress.BeginDate IS NOT NULL
	AND ((IAddress.EndDate IS NULL)
			OR
		 (ISNULL(IAddress.EndDate, '1900-01-01') BETWEEN @dtePayrollBeginDate AND @dtePayrollEndDate))
		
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
 Inner Join #t tempTable
  On C.ClaimID = tempTable.ClaimID
 Where
  C.mapJobId = @intJobID

 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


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
 Select DISTINCT
  @intJobID,        --mapJobID
  @intJobRunLogID, --mapJobRunLogID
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
  C.UserCreateID,       --UserCreateID
  C.ClaimantCustomerID,     --ClaimantCustomerID
  C.ClaimantInsuredRelationshipTypeCode, --ClaimantInsuredRelationshipTypeCode
  C.DisabilityEventCode,     --DisabilityEventCode
  C.OccupationRelatedCode,    --OccupationRelatedCode
  C.PrimaryDiagnosisCode,     --PrimaryDiagnosisCode
  C.SecondaryDiagnosisCode,    --SecondaryDiagnosisCode
  C.DisabilityBeginDate,     --DisabilityBeginDate
  C.ClaimResolutionExpectedDate,   --ClaimResolutionExpectedDate
  C.FirstTreatmentDate,     --FirstTreatmentDate
  C.FirstHospitalizationBeginDate,  --FirstHospitalizationBeginDate
  C.ActualMaternityDeliveryDate,   --ActualMaternityDeliveryDate
  C.DisabilityCertifyEndDate,    --DisabilityCertifyEndDate
  C.BASOccupationCode,     --BASOccupationCode
  C.JobTitleText,       --JobTitleText
  C.WorkLevelCode,      --WorkLevelCode
  C.ParttimeRTWDate,      --ParttimeRTWDate
  C.LastWorkDate,       --LastWorkDate
  C.FulltimeRTWDate,      --FulltimeRTWDate
  C.LossDate,        --LossDate
  C.EventCauseCode,      --EventCauseCode
  C.CatastrophicEventCode,    --CatastrophicEventCode
  C.StudentIndicatorCode,     --StudentIndicatorCode
  C.HandicappedIndicatorCode,    --HandicappedIndicatorCode
  C.ExtractDate       --ExtractDate
 From basClaimantInfo C
 Inner Join #t tempTable
  On C.ClaimID = tempTable.ClaimID
 Where C.mapJobId = @intJobID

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
  ,@intSystemID       -- [mapSystemID]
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
  ON C.mapJobID = cl.mapJobID
  AND C.ClaimID = cl.ClaimID
 Inner Join #t tempTable
  On C.ClaimID = tempTable.ClaimID
 AND C.ClaimPaymentID = tempTable.ClaimPaymentID
WHERE C.mapJobID = @intJobID
AND
(C.BatchCycleDate between @dtePayrollBeginDate  and @dtePayrollEndDate  )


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
  ,C.CompanyFundCode         -- [CompanyFundCode]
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
  ,C.ExtractDate        -- [ExtractDate]
FROM basClaimPayment C
 INNER JOIN basClaim cl
  ON C.mapJobID = cl.mapJobID
  AND C.ClaimID = cl.ClaimID
 Inner Join #t tempTable
  On C.ClaimID = tempTable.ClaimID
 AND C.ClaimPaymentID = tempTable.ClaimPaymentID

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
  @intJobID,     --mapJobID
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
 Inner Join #t tempTable
  On C.ClaimID = tempTable.ClaimID

 Where
  C.mapJobId = @intJobID

 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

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
		,C.ClaimantCustomerID					-- [SubscriberID]
		,C.ClaimantCustomerID					-- [MemberID]	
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
	INNER JOIN #t Tmp
		ON I.ClaimID = Tmp.ClaimID	
	INNER JOIN basClaim C
		ON C.ClaimID = I.ClaimID
		AND C.mapJobID = @intJobID
WHERE I.mapJobId = @intJobID	

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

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
SELECT DISTINCT  @intJobID             -- [mapJobID]
  ,@intJobRunLogID                     -- [mapJobRunLogID]
  ,@intDirectionFlag                   -- [mapDirectionFlag]
  ,@intSystemID                        -- [mapSystemID]
  ,@intClientID                        -- [mapClientID]
  ,NULL                                -- [mapRecordType]
  ,NULL                                -- [mapActionCode]
  ,NULL                                -- [mapErrorCode]
  ,NULL                                -- [ClientGroupID]
  ,NULL                                -- [ClientKey]
  ,TMP.ClaimantCustomerID              -- [SubscriberID]
  ,TMP.ClaimantCustomerID              -- [MemberID]

  ,C.ClaimID                           -- [ClaimID]
  ,C.PaymentTypeCode                   -- [PaymentTypeCode]
  ,C.ComponentCode                     -- [ComponentCode]
  ,C.BeginDate                         -- [BeginDate]
  ,C.SecondaryJurisdictionCode         -- [SecondaryJurisdictionCode]
  ,C.PayeeCustomerID                   -- [PayeeCustomerID]
  ,C.PayeeInternalSequenceID           -- [PayeeInternalSequenceID]
  ,C.PayeeRecordCreateTimestamp        -- [PayeeRecordCreateTimestamp]
  ,C.AssignorCustomerID                -- [AssignorCustomerID]
  ,C.AssignorInternalSequenceID        -- [AssignorInternalSequenceID]
  ,C.BeginRowDate                      -- [BeginRowDate]
  ,C.EndRowDate                        -- [EndRowDate]
  ,C.SecondaryJurisdictionTypeCode     -- [SecondaryJurisdictionTypeCode]
  ,C.EndDate                           -- [EndDate]
  ,C.RowCreateDate                     -- [RowCreateDate]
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
  INNER JOIN #t Tmp
    ON C.ClaimID = Tmp.ClaimID
WHERE C.mapJobId = @intJobID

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
SELECT DISTINCT
    @intJobID              -- [mapJobID]
   ,@intJobRunLogID        -- [mapJobRunLogID]
   ,@intDirectionFlag      -- [mapDirectionFlag]
   ,@intSystemID           -- [mapSystemID]
   ,@intClientID           -- [mapClientID]
   ,NULL                   -- [mapRecordType]
   ,NULL                   -- [mapActionCode]
   ,NULL                   -- [mapErrorCode]
   ,C.[ClaimID]
   ,C.[PaymentTypeCode]
   ,C.[ComponentCode]
   ,C.[BeginDate]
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
  INNER JOIN #t Tmp
    ON C.ClaimID = Tmp.ClaimID
WHERE C.mapJobId = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
 Move BAS data into the DataIOIndividualAgreement table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOIndividualAgreement table'

INSERT INTO DataIOIndividualAgreement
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
SELECT DISTINCT  @intJobID      -- [mapJobID]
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
WHERE I.mapJobId = @intJobID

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
  ,IA.ClaimantCustomerID     -- [SubscriberID]
  ,IA.ClaimantCustomerID     -- [MemberID]

  ,I.ClaimID                           -- [ClaimID]
  ,I.PlanID                            -- [PlanID]
  ,I.BeginRowDate                      -- [BeginRowDate]
  ,I.EndRowDate                        -- [EndRowDate]
  ,I.RowCreateDate                     -- [RowCreateDate]
  ,I.AgreementID                       -- [AgreementID]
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
 INNER JOIN basIndividualAgreement IA
  ON I.ClaimID = IA.ClaimID
  AND I.mapJobID = IA.mapJobID
WHERE
 I.mapJobId = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR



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
  @intJobID,       --mapJobID
  @intJobRunLogID,     --mapJobRunLogID
  @intDirectionFlag,     --mapDirectionFlag
  @intSystemID,      --mapSystemID
  @intClientID,      --mapClientID
  NULL,        --mapRecordType
  NULL,        --mapActionCode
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
 WHERE C.mapJobID = @intJobID
 -- We are only using ClaimPaymentDetail records to get Non-Payable Begin and End dates
 -- in Job Logic
 AND C.ComponentCode = 'NPP'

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
WHERE U.mapJobID = @intJobID
	AND U.UserID IN (SELECT DISTINCT UserID
					 FROM DataIOClaim C
					 WHERE C.mapJobID = @intJobID)
		
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

 /*************************************************************************
 Move BAS data Into the dwMapRecord8 table
*************************************************************************/

Set  @varLogMsg = 'Move BAS data Into the dwMapRecord8 table'

;WITH Record8Data AS
(
	SELECT *, ROW_NUMBER() OVER (PARTITION BY TaxpayerIdentifier ORDER BY mapDataChangeDate DESC) as LatestRecordOrder
	FROM dwMapRecord8ArchiveHistory
	WHERE mapArchiveIsCurrent = 1
		AND CustomerIdentifier = (SELECT SourceExternalID
									FROM mapEmployers
									WHERE mapEmployersID = @intClientID)
)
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
 RowBeginDate,
 RowBeginTime,
 AccountingCode,
 AccountingDescriptionText,
 AverageMICPEarningsAmount,
 BillingPropertyIdentifier,
 ChoiceCode,
 CommissionIndicator,
 ComponentCode,
 CostCenterCode,
 DepartmentCode,
 DepartmentLocationText,
 DivisionIdentifier,
 DivisionName,
 EmployeeTypeCode,
 EthnicGroupCode,
 FullTimePartTimeCode,
 FunctionalAreaDescriptionText,
 GradeCode,
 GrossBenefitAmount,
 HighestEducationLevelCode,
 HumanResourcesGeographicLocationCode,
 HumanResourcesRepName,
 LastIncreaseDate,
 LobIdentifier,
 LocationCode,
 ManagerElectronicAddressText,
 ManagerIdentifier,
 ManagerName,
 ManagerPhoneNumberText,
 NetPayableAmount,
 OccupationCode,
 OrganizationGroupIdentifier,
 PayFrequencyCode,
 PayGroupIdentifier,
 PhoneNumberText,
 PayrollEmployeeIdentifier,
 PlanCode,
 PositionEntryCode,
 ProfessionalExperienceDate,
 SectorCode,
 SubscriberIdentifier,
 SupervisorIdentifier,
 TaxLocationDescriptionText,
 TerminationCode,
 TerminationDescriptionText,
 WagePeriodIdentifier,
 WageRate,
 WalkerFunctionalAreaAddress,
 WBSCode,
 WorkersCompensationLocationCode,
 DepartmentDescriptionText,
 DivisionCode,
 JobCode,
 JobDescriptionText,
 WarehouseActionCode,
 WarehouseCurrentRowIndicator,
 WarehouseLoadTimestamp,
 AccidentStateCode,
 CaseNumberIdentifier,
 DiagnosisConditionDescriptionText,
 ElectronicAddressText,
 FacilityCode,
 FaxNumberText,
 FirstOfficeVisitDate,
 HomePhoneNumberText,
 LastHireDate,
 LastWorkedDate,
 LeaveStartDate,
 MedicalCategoryDescriptionText,
 MiddleInitialName,
 NextTreatmentDate,
 ProviderCityName,
 ProviderFaxNumberText,
 ProviderFirstGivenName,
 ProviderLastName,
 ProviderMiddleInitialName,
 ProviderPhoneNumberText,
 ProviderPostalCode,
 ProviderStateCode,
 SupervisorName,
 SupervisorPhoneNumberText,
 TaxpayerIdentifier,
 TaxpayerTypeCode,
 WorkPhoneNumberText,
 WorkedHoursQuantity,
 AnnualSalaryAmount,
 CityName,
 EmployeeAdjustedHireDate,
 EmployeeBirthDate,
 EmployeeGenderCode,
 EmployeeOriginalHireDate,
 EmployeeStatusCode,
 FirstGivenName,
 FirstLineAddress,
 LastName,
 LastPayIncreaseDate,
 MaritalStatusCode,
 MedicalPlanCode,
 OriginalBenefitDate,
 PayRate,
 PostalCode,
 ProcessLevelCode,
 SalaryClassIdentifier,
 SecondLineAddress,
 StateCode,
 STDPlanCode,
 STDStartDate,
 WorkStateCode,
 FICATaxableIdentifier,
 FullTimeEquivalentQuantity,
 HighCompensationIndicator,
 FTE
)
SELECT DISTINCT
 GetDate(),
 @intJobID,
 @intJobRunLogID,
 @intDirectionFlag,
 @intSystemID,
 @intClientID,
 mapRecordType,
 NULL,
 NULL,
 CustomerIdentifier,
 EmployeeIdentifier,
 CompanyCode,
 RowBeginDate,
 RowBeginTime,
 AccountingCode,
 AccountingDescriptionText,
 AverageMICPEarningsAmount,
 BillingPropertyIdentifier,
 ChoiceCode,
 CommissionIndicator,
 ComponentCode,
 CostCenterCode,
 DepartmentCode,
 DepartmentLocationText,
 DivisionIdentifier,
 DivisionName,
 EmployeeTypeCode,
 EthnicGroupCode,
 FullTimePartTimeCode,
 FunctionalAreaDescriptionText,
 GradeCode,
 GrossBenefitAmount,
 HighestEducationLevelCode,
 HumanResourcesGeographicLocationCode,
 HumanResourcesRepName,
 LastIncreaseDate,
 LobIdentifier,
 LocationCode,
 ManagerElectronicAddressText,
 ManagerIdentifier,
 ManagerName,
 ManagerPhoneNumberText,
 NetPayableAmount,
 OccupationCode,
 OrganizationGroupIdentifier,
 PayFrequencyCode,
 PayGroupIdentifier,
 PhoneNumberText,
 PayrollEmployeeIdentifier,
 PlanCode,
 PositionEntryCode,
 ProfessionalExperienceDate,
 SectorCode,
 SubscriberIdentifier,
 SupervisorIdentifier,
 TaxLocationDescriptionText,
 TerminationCode,
 TerminationDescriptionText,
 WagePeriodIdentifier,
 WageRate,
 WalkerFunctionalAreaAddress,
 WBSCode,
 WorkersCompensationLocationCode,
 DepartmentDescriptionText,
 DivisionCode,
 JobCode,
 JobDescriptionText,
 WarehouseActionCode,
 WarehouseCurrentRowIndicator,
 WarehouseLoadTimestamp,
 AccidentStateCode,
 CaseNumberIdentifier,
 DiagnosisConditionDescriptionText,
 ElectronicAddressText,
 FacilityCode,
 FaxNumberText,
 FirstOfficeVisitDate,
 HomePhoneNumberText,
 LastHireDate,
 LastWorkedDate,
 LeaveStartDate,
 MedicalCategoryDescriptionText,
 MiddleInitialName,
 NextTreatmentDate,
 ProviderCityName,
 ProviderFaxNumberText,
 ProviderFirstGivenName,
 ProviderLastName,
 ProviderMiddleInitialName,
 ProviderPhoneNumberText,
 ProviderPostalCode,
 ProviderStateCode,
 SupervisorName,
 SupervisorPhoneNumberText,
 TaxpayerIdentifier,
 TaxpayerTypeCode,
 WorkPhoneNumberText,
 WorkedHoursQuantity,
 AnnualSalaryAmount,
 CityName,
 EmployeeAdjustedHireDate,
 EmployeeBirthDate,
 EmployeeGenderCode,
 EmployeeOriginalHireDate,
 EmployeeStatusCode,
 FirstGivenName,
 FirstLineAddress,
 LastName,
 LastPayIncreaseDate,
 MaritalStatusCode,
 MedicalPlanCode,
 OriginalBenefitDate,
 PayRate,
 PostalCode,
 ProcessLevelCode,
 SalaryClassIdentifier,
 SecondLineAddress,
 StateCode,
 STDPlanCode,
 STDStartDate,
 WorkStateCode,
 FICATaxableIdentifier,
 FullTimeEquivalentQuantity,
 HighCompensationIndicator,
 FTE
FROM Record8Data

								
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
