CREATE PROCEDURE stage.sp_DataIO_Move_BAS_to_DataIO_CVS_STD_232 
       ( 
        @intClientID  int, 
        @intJobID    int, 
        @intSystemID  int, 
        @intDirectionFlag int 
       ) 
 
 
AS Begin
 
 
/****************************************************************** 
Purpose : This Proc will populate the DataIO table(s) for Costco_AbleTo_STD Job 5169. 
 
Table(s): 
 
 DataIOTCSDemp 
 DataIOClaim 
 --DataIOClaimPayment 
 DataIOClaimPhoneNumbers 
 --DataIOClaimPaymentDetail 
 DataIOClaimantInfo 
 DataIOInsuredClaimInfo 
 DataIOComponentPayee 
 DataIOIndividualAgreement 
 DataIOSTDClaimCoverage 
 DataIOMember 
 DataIOClaimStatus
 DataIOIndividualPlan
 --DataIOClaimPaymentStatus
 DataIOComponentPayeeHist
DataIOClaimDiagnosis 

Includes logic to Populate Member Records for Customer Care Specialist in DataIOMember table. 
 
Inputs  :   mapClientID 
   mapJobID 
   mapSystemID 
   mapDirectionFlag 
 
Returns :   None 
 
Authors :  Larry Huse - 5/30/17 - QC #207455
 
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
 
DECLARE @runDate DATETIME 
declare @BasRunDate datetime
 
SET  @varSPName = object_name(@@procid) 
 
SET DATEFORMAT MDY 
 
begin try 
 
 
 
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
	Set @runDate = Convert (DateTime, convert(varchar(20),getdate(),112))      
END
ELSE
BEGIN
	SET @runDate = CONVERT(datetime, @vcRegValue)
END

SET @vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	


Select @BasRunDate = dateadd(dd,-1,@runDate)

 
 select @BasRunDate = dateadd(hh,3,dateadd(ss,-1,dateadd(dd,1,@BasRunDate)))

/****************************************************************** 
  Get JobRunLogID 
*******************************************************************/ 
 
 SET @varLogMsg = 'Set JobRunLogID'	

 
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
 
SELECT DISTINCT IA.ClaimantCustomerID, IA.ClaimID INTO #t 
FROM basIndividualAgreement_232 IA 
 INNER JOIN basClaim_232 C 
  ON IA.ClaimID = C.ClaimID 
  AND IA.mapJobID = C.mapJobID 
 INNER JOIN basClaimStatus_232 CS 
  ON IA.ClaimID = CS.ClaimID 
  AND IA.mapJobID = CS.mapJobID 
 INNER JOIN carOCIBASClaimStatusMapping M 
  ON M.BASEventCode = CS.ClaimStatusEventCode 
  AND M.BASTypeCode = CS.ClaimStatusTypeCode 
  AND M.BASReasonCode = CS.ClaimStatusReasonCode 
 INNER JOIN mapJobBASPolicy P 
  ON IA.PolicyID = P.basPolicyID 
  AND IA.mapJobID = P.mapJobID 



WHERE IA.mapJobID = @intJobID 
 AND C.RowCreateDate >= ISNULL(P.cpHistoricalDate, '1900-01-01') 
 AND M.OCIStatusReason NOT IN ('Marked Up In Error') 
 AND C.AdminAreaCode NOT IN ('LIF') 
 
 
CREATE NONCLUSTERED INDEX IDX_t ON #t (ClaimantCustomerID, ClaimID) 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
 /************************************************************************* 
 Move BAS data into the DataIOTCSDemo table 
*************************************************************************/ 
 
SET  @varLogMsg = 'Move BAS data into the DataIOTCSDemo_232 table' 
 
 
select REPLACE(T.TaxpayerID, '-', '') as TaxPayerID
into #BasTaxPayerID
from basTaxPayerID_232 T 
where T.mapJobID = @intJobID

create index ix_TaxPayerID on #BasTaxPayerID (TaxPayerID)


INSERT INTO DataIOTCSDemo_232 ( 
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
 ResidenceStateProvince,            PostalCode, 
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
FROM tcsIndividualInfo_232 I 
 INNER JOIN #BasTaxPayerID T 
  ON I.TaxpayerID = T.TaxpayerID
WHERE I.mapJobID = @intJobID 
AND I.WarehouseActionCode <> 'D' 
 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
 
/************************************************************************* 
 Move BAS data into the DataIOClaim table 
*************************************************************************/ 
 
SET  @varLogMsg = 'Move BAS data into the DataIOClaim_232 table' 
 
INSERT INTO DataIOClaim_232 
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
SELECT DISTINCT  @intJobID        -- [mapJobID] 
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
  ,C.AdminAreaCode                     -- [AdminAreaCode] 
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
FROM basClaim_232 C 
 INNER JOIN #t Tmp 
  ON Tmp.ClaimID = C.ClaimID 
WHERE C.mapJobId = @intJobID 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
/************************************************************************* 
 Move BAS data into the DataIOClaimantInfo table 
*************************************************************************/ 
 
SET  @varLogMsg = 'Move BAS data into the DataIOClaimantInfo_232 table' 
 
INSERT INTO DataIOClaimantInfo_232 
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
FROM basClaimantInfo_232 C 
INNER JOIN #t Tmp 
  ON C.ClaimID = Tmp.ClaimID 
WHERE C.mapJobID = @intJobID 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
/************************************************************************* 
 Move BAS data Into the DataIOInsuredClaimInfo table 
*************************************************************************/ 
 
Set @varLogMsg = 'Move BAS data Into the DataIOInsuredClaimInfo_232 table' 
 
Insert Into DataIOInsuredClaimInfo_232 (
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
Select
	@intJobID,				-- mapJobID 
	@intJobRunLogID,		-- mapJobRunLogID 
	@intDirectionFlag,		-- mapDirectionFlag 
	@intSystemID,			-- mapSystemID 
	@intClientID,			-- mapClientID 
	Null,					-- mapRecordType 
	Null,					-- mapActionCode 
	Null,					-- mapErrorCode 
	Null,					-- ClientGroupID 
	Null,					-- ClientKey 
	IA.ClaimantCustomerID,	-- SubscriberID 
	IA.ClaimantCustomerID,	-- MemberID 
	I.ClaimID,				-- ClaimID 
	I.BeginRowDate,			-- BeginRowDate 
	I.EndRowDate,			-- EndRowDate 
	I.EmployeeCustomerID,	-- EmployeeCustomerID 
	I.EmployeeHireDate,		-- EmployeeHireDate 
	I.RetireeIndicatorCode,	-- RetireeIndicatorCode 
	I.EmployeeID,			-- EmployeeID 
	I.RowCreateDate,		-- RowCreateDate 
	I.UserCreateID,			-- UserCreateID 
	I.UserUpdateID,			-- UserUpdateID 
	I.ExtractDate			-- ExtractDate 
From basInsuredClaimInfo_232 I 
Inner Join basIndividualAgreement_232 IA 
	On	I.ClaimID = IA.ClaimID 
	And I.mapJobID = IA.mapJobID 
Where	I.mapJobId = @intJobID 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
 
 
/************************************************************************* 
 Move BAS data into the DataIOMember table 
*************************************************************************/ 

Set @varLogMsg = 'Move BAS data Into the DataIOMember_232 table' 

 
INSERT INTO DataIOMember_232 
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
SELECT DISTINCT @intJobID        -- [mapJobID] 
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
  ,NULL         -- [MemberStatusCode] 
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
  ,IAddress.CountyCode     -- [County] 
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
FROM basIndividual_232 Individual 
 INNER JOIN basIndividualName_232 IName 
  ON Individual.CustomerID = IName.CustomerID 
  AND Individual.mapJobId = IName.mapJobId 
 INNER JOIN basIndividualAddress_232 IAddress 
  ON Individual.CustomerID = IAddress.CustomerID 
  AND Individual.mapJobId = IAddress.mapJobId 
 INNER JOIN basTaxPayerID_232 TaxPayer 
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
 
SET  @varLogMsg = 'Move BAS data into the DataIOIndividualAgreement_232 table' 
 
INSERT INTO DataIOIndividualAgreement_232 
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
FROM basIndividualAgreement_232 I 
INNER JOIN #t Tmp 
  ON I.ClaimID = Tmp.ClaimID 
  AND I.ClaimantCustomerID = Tmp.ClaimantCustomerID 
WHERE I.mapJobId = @intJobID 
   and I.BeginRowDate   <= @BasRunDate
  and i.EndRowDate >= @BasRunDate 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
/************************************************************************* 
 Move BAS data Into the DataIOClaimStatus table 
*************************************************************************/ 
 
Set @varLogMsg = 'Move BAS data Into the DataIOClaimStatus_232 table' 
 
Insert Into DataIOClaimStatus_232 (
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
Select
	@intJobID,					-- mapJobID 
	@intJobRunLogID,			-- mapJobRunLogID 
	@intDirectionFlag,			-- mapDirectionFlag 
	@intSystemID,				-- mapSystemID 
	@intClientID,				-- mapClientID 
	Null,						-- mapRecordType 
	Null,						-- mapActionCode 
	Null,						-- mapErrorCode 
	Null,						-- ClientGroupID 
	Null,						-- ClientKey 
	I.ClaimantCustomerID,		-- SubscriberID 
	I.ClaimantCustomerID,		-- MemberID 
	C.ClaimID,					-- ClaimID 
	C.BeginRowDate,				-- BeginRowDate 
	C.EndRowDate,				-- EndRowDate 
	C.RowCreateDate,			-- RowCreateDate 
	C.UserCreateID,				-- UserCreateID 
	C.UserUpdateID,				-- UserUpdateID 
	C.UserGroupID,				-- UserGroupID 
	C.ClaimStatusEventCode,		-- ClaimStatusEventCode 
	C.ClaimStatusTypeCode,		-- ClaimStatusTypeCode 
	C.ClaimStatusReasonCode,	-- ClaimStatusReasonCode 
	C.ClaimStatusEffectiveDate,	-- ClaimStatusEffectiveDate 
	C.ExtractDate				-- ExtractDate 
From basClaimStatus_232 C 
Inner Join basIndividualAgreement_232 I 
	On	C.ClaimID = I.ClaimID 
	And C.mapJobID = I.mapJobID 
Where	C.mapJobId = @intJobID 
 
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
           ,[mapRecordType]
           ,[mapActionCode]
           ,[mapErrorCode]
           ,[ClientGroupID]
           ,[ClientKey]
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
 Populate Member Records for Customer Care Specialist
*************************************************************************/ 

Set @varLogMsg = 'Populate Member Records for Customer Care Specialist' 
 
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
	@intJobID,								-- mapJobID
	@intJobRunLogID,						-- mapJobRunLogID
	@intDirectionFlag,						-- mapDirectionFlag
	@intSystemID,							-- mapSystemID
	@intClientID,							-- mapClientID
	'ME',									-- mapRecordType
	Null,									-- mapActionCode
	Null,									-- mapErrorCode
	Null,									-- ClientGroupID
	Null,									-- ClientKey
	U.CustomerID,							-- SubscriberID
	U.CustomerID,							-- MemberID
	Null,									-- MemberGUID
	0,										-- TestFlag
	U.UserID,								-- LoginUserName
	IName.FirstName,						-- NameFirst
	Null,									-- NameMiddle
	IName.LastName							-- NameLast
From basUser_232 U
Inner Join basIndividualName_232 IName
	On	U.CustomerID = IName.CustomerID	
	And U.mapJobID = IName.mapJobID
Where U.mapJobID = @intJobID
	And U.UserID In (Select Distinct UserID From DataIOClaim_232 C Where C.mapJobID = @intJobID)
		 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

/************************************************************************* 
 Move BAS data into the DataIOSTDClaimCoverage table 
*************************************************************************/ 
 
SET  @varLogMsg = 'Move BAS data into the DataIOSTDClaimCoverage_232 table' 
 
INSERT INTO DataIOSTDClaimCoverage_232 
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
FROM basSTDClaimCoverage_232 C 
INNER JOIN #t Tmp 
  ON C.ClaimID = Tmp.ClaimID 
  AND C.ClaimantCustomerID = Tmp.ClaimantCustomerID 
WHERE C.mapJobId = @intJobID 
 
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
End

go
dba.stagetodbo
go
