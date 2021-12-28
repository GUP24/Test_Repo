create procedure stage.sp_DataIO_Move_BAS_to_DataIO_CVS_Minute_Clinic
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
 DataIOClaimPaymentStatus
 DataIOLTDClaimCoverage
 DataIOSTDClaimCoverage
 DataIOClaimPaymentDetail
 DataIOClaimPayment
 DataIOClaimantInfo
 DataIOClaimStatus  

Inputs  : mapClientID, mapJobID, mapSystemID, mapDirectionFlag

Returns : None

Authors : Patrick Killalea 18/June/2012

History:

Notes:

*******************************************************************/

Declare @intError   int
Declare @varMessage   varchar(2000)
Declare @varSPName   varchar(100)
Declare @varLogMsg   varchar(255)
Declare @varDWGroupID  varchar(20)
Declare @varClientGroupID varchar(20)
Declare @LastRunDate  DateTime
declare @BasRunDate datetime

Declare @intJobRunLogID  int
Declare @vcRegValue   varchar(255)

DECLARE @runDate DATETIME
DECLARE @dtePayrollBeginDate DATETIME
DECLARE @dtePayrollEndDate DATETIME

Set  @varSPName = object_name(@@procid)   

SET DATEFORMAT MDY

Begin Try


/******************************************************************
  Set Run Date
*******************************************************************/	
SET @varLogMsg = 'Set Run Date'	

EXEC	sp_mapGetDBRegValue @intClientID, 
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

select @BasRunDate = dateadd(hh,3,dateadd(ss,-1,dateadd(dd,1,dateadd(dd,-1,@runDate))))
select @dtePayrollBeginDate = DATEADD(mm,DATEDIFF(mm,0,DATEADD(mm,-1,@runDate)), 0)
select @dtePayrollEndDate = DATEADD(ms,-3,DATEADD(mm,DATEDIFF(mm,0,@runDate),0))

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

 
SELECT DISTINCT IA.ClaimantCustomerID, IA.ClaimID, CP.ClaimPaymentID INTO #t
FROM basIndividualAgreement IA
	INNER JOIN basClaim C
		ON IA.ClaimID = C.ClaimID
		AND IA.mapJobID = C.mapJobID
	INNER JOIN basClaimStatus CS
		ON IA.ClaimID = CS.ClaimID
		AND IA.mapJobID = CS.mapJobID
	INNER JOIN carOCIBASClaimStatusMapping M
		ON M.BASEventCode = CS.ClaimStatusEventCode
		AND M.BASTypeCode = CS.ClaimStatusTypeCode
		AND M.BASReasonCode = CS.ClaimStatusReasonCode	
	INNER JOIN mapJobBASPolicy P
		ON IA.PolicyID = P.basPolicyID
		AND IA.mapJobID = P.mapJobID
	Inner JOIN basClaimPayment CP
		ON IA.ClaimID = CP.ClaimID
		AND IA.mapJobID = CP.mapJobID		
		--AND CP.ClaimPaymentRecordCreateTimestamp >= @dtPayStart
	Inner Join basClaimantInfo CI
		ON CI.mapClientID = IA.mapClientID 
		and CI.mapJobID = IA.mapJobID 
		and CI.ClaimID = IA.ClaimID 
		and CI.DisabilityBeginDate >= '20070101'
WHERE IA.mapJobID = @intJobID
	AND M.OCIStatusReason NOT IN ('Marked Up In Error')
	AND C.AdminAreaCode NOT IN ('LIF')

CREATE NONCLUSTERED INDEX ix_t_ClaimantCustomerID
ON #t ([ClaimantCustomerID])

CREATE NONCLUSTERED INDEX ix_t_ClaimID
ON #t ([ClaimID])

CREATE NONCLUSTERED INDEX ix_t_ClaimantCustomerIDClaimID
ON #t  ([ClaimantCustomerID],[ClaimID])

CREATE NONCLUSTERED INDEX ix_t_ClaimIDClaimPaymentID_ClaimantCustomerID
ON #t  ([ClaimID],[ClaimPaymentID])
INCLUDE ([ClaimantCustomerID])

CREATE NONCLUSTERED INDEX ix_t_ClaimID_ClaimantCustomerID
ON #t  ([ClaimID])
INCLUDE ([ClaimantCustomerID])


/*************************************************************************
  Move BAS data Into the DataIOMember table
 *************************************************************************/
 Set  @varLogMsg = 'Move BAS data Into the DataIOMember table'
 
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
AND        
 Individual.BeginRowDate <= @BasRunDate AND Individual.EndRowDate >= @BasRunDate          
AND        
 IName.BeginRowDate <= @BasRunDate AND IName.EndRowDate >= @BasRunDate          
AND        
 IAddress.BeginRowDate <= @BasRunDate AND IAddress.EndRowDate >= @BasRunDate          
AND        
 TaxPayer.BeginRowDate <= @BasRunDate AND TaxPayer.EndRowDate >= @BasRunDate          
		 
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
	INNER JOIN #t Tmp
		ON Tmp.ClaimID = C.ClaimID
WHERE C.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
 Move BAS data into the DataIOClaimPaymentStatus table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOClaimPaymentStatus table'

INSERT INTO	DataIOClaimPaymentStatus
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
		,C.ClaimPaymentID                   	-- [ClaimPaymentID]
		,C.PaymentStatusRecordCreateTimestamp	-- [PaymentStatusRecordCreateTimestamp]
		,C.BeginRowDate                     	-- [BeginRowDate]
		,C.EndRowDate                       	-- [EndRowDate]
		,C.UserCreateID                     	-- [UserCreateID]
		,C.ClaimPaymentStatusCode           	-- [ClaimPaymentStatusCode]
		,C.SourceModuleID                   	-- [SourceModuleID]
		,C.BatchCycleDate                   	-- [BatchCycleDate]
		,C.ExtractDate                      	-- [ExtractDate]
FROM basClaimPaymentStatus C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
		AND C.ClaimPaymentID = Tmp.ClaimPaymentID
WHERE C.mapJobID = @intJobID
	



 /*************************************************************************
  Move BAS data Into the DataIOSTDClaimCoverage table
 *************************************************************************/

 Set  @varLogMsg = 'Move BAS data Into the DataIOSTDClaimCoverage table'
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
WHERE C.mapJobId = @intJobID 

 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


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
AND        
 C.BeginRowDate  <= @BasRunDate AND C.EndRowDate >= @BasRunDate   

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR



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
		,C.RoutingMethodCode                	-- [RoutingMethodCode]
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
		AND C.ClaimPaymentID = Tmp.ClaimPaymentID
WHERE C.mapJobID = @intJobID
AND        
 C.BeginRowDate  <= @BasRunDate AND C.EndRowDate >= @BasRunDate     


 /*************************************************************************
  Move BAS data into the DataIOClaimPaymentDetail table                                                             *************************************************************************/



 Set @varLogMsg = 'Move BAS data into the DataIOClaimPaymentDetail table'
 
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
		AND C.ClaimPaymentID = Tmp.ClaimPaymentID
WHERE C.mapJobID = @intJobID
		And C.ExtractDate <= @dtePayrollEndDate
	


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
AND        
 C.BeginRowDate  <= @BasRunDate AND C.EndRowDate >= @BasRunDate                      

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

DROP TABLE #t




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
