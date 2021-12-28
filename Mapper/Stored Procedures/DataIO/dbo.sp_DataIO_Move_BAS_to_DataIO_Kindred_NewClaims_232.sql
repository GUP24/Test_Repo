Create Procedure stage.sp_DataIO_Move_BAS_to_DataIO_Kindred_NewClaims_232                                                 
       (                                                    
        @intClientID  int,                                                    
        @intJobID    int,                                                    
        @intSystemID  int,                                                    
        @intDirectionFlag int                                                    
       )                                                    
                                              
As Begin                                                    
                                              
/******************************************************************                                                    
Purpose : This Proc will populate the DataIO table(s) for the Kindred New SI-STD Claims Feed                                             
                                              
Table(s):                                              
 DataIOMember                                             
 DataIOClaim                                              
 DataIOClaimantInfo                                              
 DataIOClaimPaymentStatus                                            
 DataIOClaimPayment                                            
 DataIOClaimStatus    
 DataIOIndividualAgreement
                        
                                             
Inputs  : mapClientID, mapJobID, mapSystemID, mapDirectionFlag                                              
                                              
Returns : None                                              
                                              
Authors : Richard W Collins  02-June-2014                                          
          QC #192679
          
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
                                               
Declare @intJobRunLogID  int                                                    
Declare @vcRegValue   varchar(255)                                   
                                
DECLARE @runDate DATETIME                                     
DECLARE @dtePayrollBeginDate DATETIME                                                        
DECLARE @dtePayrollEndDate DATETIME                                                    
                                              
Set @varSPName = object_name(@@procid)                                                   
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
  Set Run Date  
*******************************************************************/  
SET @varLogMsg = 'Set Run Date'  
  
EXEC sp_mapGetDBRegValue      @intClientID,  
                              @intJobID,  
                             'JobRunDate',  
                              @vcRegValue OUTPUT  
  
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)  
BEGIN  
 SET @runDate = GETDATE()  
END  
ELSE  
BEGIN  
 SET @runDate = CONVERT(datetime, @vcRegValue)  
END  
  
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @runDate, 120)  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
/******************************************************************  
  Get Data Date  
*******************************************************************/  
SET @varLogMsg = 'Get Prior Weekly Pay Period Dates'  
  
SET @dtePayrollEndDate = CONVERT(DATETIME, CONVERT(DATE, @runDate)) + '23:59:59.997'  
SET @dtePayrollEndDate = DATEADD(DAY, -1, @dtePayrollEndDate)  
 SET @dtePayrollBeginDate = DATEADD(DAY,-7, CONVERT(DATE, @runDate))  
  
--EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'LastRunDate', @vcRegValue Output  
  
--IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)  
--BEGIN  
-- SET @dtePayrollBeginDate = DATEADD(DAY,-7, CONVERT(DATE, @runDate))  
--END  
--ELSE  
--BEGIN  
-- SET @dtePayrollBeginDate = CONVERT(DATE, @vcRegValue)
--END  
  
--SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @dtePayrollBeginDate, 120) + ' - ' + CONVERT(VARCHAR, @dtePayrollEndDate, 120)  
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
                              
/*************************************************************************                                        
  Move BAS data Into a temporary table                                                  
*************************************************************************/         
                                 
SET   @varLogMsg = 'Create #Table w/Claims Date Range ' + CONVERT(varchar,@dtePayrollBeginDate,101) + ' to ' + CONVERT(varchar,@dtePayrollEndDate,101)
                                                        
SELECT DISTINCT CP.ClaimID, CP.ClaimPaymentID, IA.ClaimantCustomerID                               
                                  
INTO #t                                  
                                  
FROM basClaimPayment_232 CP                        
  INNER JOIN BASClaimPaymentStatus_232 PS                                                        
   ON   CP.ClaimID = PS.ClaimID                                           
   AND  CP.ClaimPaymentID = PS.ClaimPaymentID                                          
   AND  CP.mapJobID = PS.mapJobID            
  INNER JOIN basIndividualAgreement_232 IA
   ON   IA.ClaimID = CP.ClaimID
   AND  IA.mapJobID = CP.mapJobID 

WHERE CP.mapJobID = @intJobID                                  
AND CP.ClaimPaymentAmount > 0   
AND CP.ExtractDate between @dtePayrollBeginDate and @dtePayrollEndDate
AND CP.PaymentTypeCode != 'RIS'
AND PS.ClaimPaymentStatusCode NOT IN ('FCOM','SCOM','RCOM')

                             
Set @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount)  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
/*************************************************************************                                                  
  Move BAS data Into the DataIOMember table                                                  
 *************************************************************************/                                                   
 Set  @varLogMsg = 'Move BAS data Into the DataIOMember_232 table'                                              
                                              
 Insert Into DataIOMember_232 (                                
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
 From basIndividual_232 Individual                                              
 Inner Join basIndividualName_232 IName                                                  
  On Individual.CustomerID = IName.CustomerID                                                  
  And Individual.mapJobId = IName.mapJobId                                                  
 Inner Join basIndividualAddress_232 IAddress                                       
  On Individual.CustomerID = IAddress.CustomerID                                                   
  And Individual.mapJobId = IAddress.mapJobId                                                  
 Inner Join basTaxPayerID_232 TaxPayer                                                  
  On Individual.CustomerID = TaxPayer.CustomerID                                                  
  And Individual.mapJobId = TaxPayer.mapJobId                                       
                                                  
 Where Individual.mapJobID = @intJobID                                                  
                                
Set @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount)  
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                   
                                                 
                                
 /*************************************************************************                                                  
  Move BAS data Into the DataIOClaim table                                               
 *************************************************************************/                                                   
                                                   
 Set  @varLogMsg = 'Move BAS data Into the DataIOClaim_232 table'                                                    
                                                   
 Insert Into DataIOClaim_232 (                                                  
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
 From basClaim_232 C                                  
 Inner Join #t tempTable                                
  On C.ClaimID = tempTable.ClaimID                                              
 Where                                                  
  C.mapJobId = @intJobID                                                  
                                                      
 Set @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount)  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                   
                                                 
 /*************************************************************************                                                  
  Move BAS data Into the DataIOClaimantInfo table                                                  
 *************************************************************************/                                                   
                                             
 Set  @varLogMsg = 'Move BAS data Into the DataIOClaimantInfo_232 table'                                                    
                                                   
 Insert  Into DataIOClaimantInfo_232 (                                              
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
 From basClaimantInfo_232 C                                       
 Inner Join #t tempTable                                
  On C.ClaimID = tempTable.ClaimID                                             
 Where C.mapJobId = @intJobID                                                  
                                                      
 Set @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount)  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                   
                               
                                                 
/*************************************************************************                                            
 Move BAS data into the DataIOClaimPaymentStatus table                                            
*************************************************************************/                                        
                                            
SET  @varLogMsg = 'Move BAS data into the DataIOClaimPaymentStatus table'                                            
                                            
INSERT INTO DataIOClaimPaymentStatus_232                                            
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
FROM basClaimPaymentStatus_232 C                                            
 INNER JOIN basClaim_232 cl                                            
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
                                            
SET @varLogMsg = 'Move BAS data into the DataIOClaimPayment_232 table'                                              
                                            
INSERT INTO DataIOClaimPayment_232                                            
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
FROM basClaimPayment_232 C                                            
 INNER JOIN basClaim_232 cl                                            
  ON C.mapJobID = cl.mapJobID  
  AND C.ClaimID = cl.ClaimID                                  
 Inner Join #t tempTable                                
  On C.ClaimID = tempTable.ClaimID                                  
 AND C.ClaimPaymentID = tempTable.ClaimPaymentID                                  
                                           
WHERE C.mapJobID = @intJobID                                             
              
Set @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount)  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                                                       

 /*************************************************************************                                                  
  Move BAS data Into the DataIOClaimStatus table                                                  
 *************************************************************************/                                                   
                                                   
 Set  @varLogMsg = 'Move BAS data Into the DataIOClaimStatus_232 table'                                                  
                                    
 Insert  Into DataIOClaimStatus_232 (                                              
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
 From basClaimStatus_232 C                                                  
 Inner Join basIndividualAgreement_232 I                                                  
  On C.ClaimID = I.ClaimID                           
  And C.mapJobID = I.mapJobID                                 
 Inner Join #t tempTable                                
  On C.ClaimID = tempTable.ClaimID                                  
                                              
 Where                                                  
  C.mapJobId = @intJobID                                                  
                                                      
 Set @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount)  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                                                       

/*************************************************************************
 Move BAS data into the DataIOInsuredClaimInfo table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOInsuredClaimInfo_232 table'

INSERT INTO	DataIOInsuredClaimInfo_232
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
FROM basInsuredClaimInfo_232 I
	INNER JOIN #t Tmp
		ON I.ClaimID = Tmp.ClaimID	
	INNER JOIN basClaim_232 C
		ON C.ClaimID = I.ClaimID
		AND C.mapJobID = @intJobID
WHERE I.mapJobId = @intJobID	

Set @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount)  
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
FROM basIndividualAgreement_232 I  
 INNER JOIN #t Tmp  
  ON I.ClaimID = Tmp.ClaimID  
  AND I.ClaimantCustomerID = Tmp.ClaimantCustomerID  
WHERE I.mapJobId = @intJobID  
   
Set @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @@RowCount)  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR   
  

 /*************************************************************************                                            
  Move BAS data into the DataIOClaimPaymentDetail table                                                
 *************************************************************************/                                                 
   /*                                              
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
 Inner Join #t tempTable                                
  On C.ClaimID = tempTable.ClaimID                                  
 AND C.ClaimPaymentID = tempTable.ClaimPaymentID                                  
 WHERE C.mapJobID = @intJobID                               
   */
   
--/******************************************************************   
--Set Run Date and Data Date for next run  
--*******************************************************************/   
--Set @varLogMsg = 'Set Run Date for next run'   
  
--Update mapJobsRegistry  
-- Set Value = Convert (Char(8),DateAdd (Day,1,@dtePayrollEndDate),112)  
--Where mapJobsId = @intJobId  
-- And KeyValue = 'LastRunDate'  
  
--Set @varLogMsg = @varLogMsg + ' - ' + Convert (Char(8),DateAdd (Day,1,@dtePayrollEndDate),112)  
--Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
   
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

GO

EXEC dba.StageToDBO
 
GO