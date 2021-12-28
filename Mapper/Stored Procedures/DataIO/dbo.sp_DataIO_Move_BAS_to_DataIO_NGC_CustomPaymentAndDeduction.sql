create procedure stage.sp_DataIO_Move_BAS_to_DataIO_NGC_CustomPaymentAndDeduction              
       (                
        @intClientID  int,                
        @intJobID    int,                
        @intSystemID  int,                
        @intDirectionFlag int                
       )                
                
                
AS                
            
--EXEC DBA.STAGETODBO                
                
/******************************************************************                
Purpose : This Proc will populate the BAS DataIO table(s) for the              
    NGC Custom Payment and Deduction Data File              
                
Table(s): DataIOClaimantInfo              
   DataIOClaimPayment              
   DataIOClaimPaymentDetail                 
   DataIOIndividualPlan                 
                     
Inputs  :   mapClientID                
   mapJobID                
   mapSystemID                
   mapJobRunLogID                
   mapDirectionFlag                
                  
Returns :   None                
                
Authors : P Killalea 09/17/2014             
                
History:               
                
Notes:                
                
*******************************************************************/                
                
DECLARE @intError   int                
DECLARE @varMessage   varchar(2000)                
DECLARE @varSPName   varchar(100)                
DECLARE @varLogMsg   varchar(255)              
              
DECLARE @intJobRunLogID  int              
DECLARE @vcRegValue   varchar(255)            
          
DECLARE @runDate DATETIME          
DECLARE @ReportingStartDate DATETIME          
DECLARE @ReportingEndDate DATETIME            
              
/******************************************************************              
  Get JobRunLogID              
*******************************************************************/              
              
SET  @varSPName = 'sp_DataIO_Move_BAS_to_DataIO_NGC_CustomPaymentAndDeduction'                
              
EXEC sp_mapGetDBRegValue @intClientID,               
       @intJobID,               
       'CurrentJobRunLogID',              
       @vcRegValue OUTPUT              
                     
SET  @intJobRunLogID = @vcRegValue              
              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg               
              
IF @@ERROR != 0                 
 BEGIN                
  SET @intError = 1                
  GOTO ERRORHANDLER                
 END               
          
/******************************************************************                                                                                                  
  Get Reporting Period Dates                                                                                                
*******************************************************************/                                                                                   
SET @varLogMsg = 'Set Run Date'                                                                                                   
                                                                                            
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'JobRunDate', @vcRegValue OUTPUT                                                                                                  
                                                                                   
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                                                                                                  
BEGIN                                                                                                  
      SET @runDate = GetDate()                                                     
END                                                                                         
ELSE                                                                                       
BEGIN                        
      SET @runDate = CONVERT(datetime, @vcRegValue)                                                                                                  
END                                                                                                  
                                                    
SET @ReportingStartDate = DATEADD(DAY,-1,DATEADD(yy, DATEDIFF(yy,0,@runDate), 0)+ ' 23:59:59.990')                                                                
SET @ReportingEndDate = DATEADD(ms,-3,DATEADD(mm,DATEDIFF(mm,0,@runDate),0))                                  
                                                                                                                                                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg              
              
/*************************************************************************              
 Create Temp Table with ClaimIDs and ClaimantCustomerIDs              
*************************************************************************/               
              
SET @varLogMsg = 'Create Temp Table with ClaimIDs and ClaimantCustomerIDs'              
              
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
  ,[TestFlag]              
  ,[RelationCode]              
  ,[SSN]              
  ,[NamePrefix]              
  ,[NameFirst]              
  ,[NameMiddle]              
  ,[NameLast]              
  ,[NameSuffix])              
SELECT DISTINCT @intJobID      -- [mapJobID]              
  ,@intJobRunLogID      -- [mapJobRunLogID]              
  ,@intDirectionFlag      -- [mapDirectionFlag]              
  ,@intSystemID       -- [mapSystemID]              
  ,@intClientID       -- [mapClientID]              
  ,'ME'         -- [mapRecordType]              
  ,NULL         -- [mapActionCode]              
  ,NULL         -- [mapErrorCode]              
  ,NULL     -- [ClientGroupID]              
  ,NULL         -- [ClientKey]                
  ,IName.CustomerID      -- [SubscriberID]              
  ,IName.CustomerID      -- [MemberID]              
  ,0          -- [TestFlag]              
  ,'E'         -- [RelationCode]              
  ,TaxPayer.TaxPayerID     -- [SSN]              
  ,IName.PrefixCode      -- [NamePrefix]              
  ,IName.FirstName      -- [NameFirst]              
  ,IName.MiddleName      -- [NameMiddle]              
  ,IName.LastName       -- [NameLast]              
  ,IName.SuffixText      -- [NameSuffix]              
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
  C.ClaimID,    --ClaimID                                                       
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
SELECT DISTINCT @intJobID      -- [mapJobID]              
  ,@intJobRunLogID      -- [mapJobRunLogID]              
  ,@intDirectionFlag      -- [mapDirectionFlag]              
  ,@intSystemID       -- [mapSystemID]              
  ,@intClientID      -- [mapClientID]              
  ,NULL         -- [mapRecordType]              
  ,NULL         -- [mapActionCode]              
  ,NULL         -- [mapErrorCode]              
  ,NULL         -- [ClientGroupID]              
  ,NULL         -- [ClientKey]              
  ,t.ClaimantCustomerID     -- [SubscriberID]              
  ,t.ClaimantCustomerID     -- [MemberID]               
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
  ,I.ReportGroupID               -- [ReportGroupID]              
  ,I.PayGroupID                        -- [PayGroupID]              
  ,I.CCPBillControlIdentifier          -- [CCPBillControlIdentifier]              
  ,I.CCPSectionNumberIdentifier        -- [CCPSectionNumberIdentifier]              
  ,I.CCPIndividualAgreementIdentifier  -- [CCPIndividualAgreementIdentifier]              
  ,I.CCPPortabilityIndicator           -- [CCPPortabilityIndicator]              
  ,I.D_RNS                             -- [D_RNS]              
  ,I.ExtractDate                       -- [ExtractDate]              
FROM basIndividualAgreement I              
 INNER JOIN #t t              
  ON t.ClaimID = I.ClaimID              
WHERE I.mapJobID = @intJobID          
          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                
              
IF @@ERROR != 0                 
 BEGIN                
  SET @intError = 1                
  GOTO ERRORHANDLER                
 END            
             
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
  ON C.ClaimID = cl.ClaimID                                                                        
                                                             
WHERE C.mapJobID = @intJobID          
          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                
              
IF @@ERROR != 0                 
 BEGIN                
  SET @intError = 1                
  GOTO ERRORHANDLER                
 END             
           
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
           
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                
              
IF @@ERROR != 0                 
 BEGIN                
  SET @intError = 1                
  GOTO ERRORHANDLER                
 END           
         
  /*************************************************************************                      
   Move BAS data into the DataIOClaimStatus table                      
  *************************************************************************/                       
                      
  Set @varLogMsg = 'Move BAS data into the DataIOClaimStatus table'                      
                      
  Insert Into DataIOClaimStatus (      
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
  Select Distinct                      
   @intJobID,        --[mapJobID]                      
   @intJobRunLogID,      --[mapJobRunLogID]                      
   @intDirectionFlag,      --[mapDirectionFlag]                      
   @intSystemID,       --[mapSystemID]                      
   @intClientID,       --[mapClientID]                      
   NULL,         --[mapRecordType]                      
   NULL,         --[mapActionCode]                      
   NULL,         --[mapErrorCode]                      
   NULL,         --[ClientGroupID]                      
   NULL,         --[ClientKey]                      
   CL.ClaimantCustomerID,     --[SubscriberID]                      
   CL.ClaimantCustomerID,     --[MemberID]                       
   C.ClaimID,        --[ClaimID]                      
   C.BeginRowDate,       --[BeginRowDate]                      
   C.EndRowDate,       --[EndRowDate]                      
   C.RowCreateDate,      --[RowCreateDate]                      
   C.UserCreateID,       --[UserCreateID]                      
   C.UserUpdateID,       --[UserUpdateID]                      
   C.UserGroupID,       --[UserGroupID]                      
   C.ClaimStatusEventCode,     --[ClaimStatusEventCode]                      
   C.ClaimStatusTypeCode,     --[ClaimStatusTypeCode]                      
   C.ClaimStatusReasonCode,    --[ClaimStatusReasonCode]                      
   C.ClaimStatusEffectiveDate,    --[ClaimStatusEffectiveDate]                      
   C.ExtractDate       --[ExtractDate]                      
  From basClaimStatus C                      
  Inner Join basClaim CL                      
   On CL.mapJobId = C.mapJobId                      
   And C.ClaimId = Cl.ClaimId                      
  Where C.mapJobId = @intJobID                      
                      
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                      
                      
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR             
      
/*************************************************************************       
 Move BAS data Into the DataIOComponentPayee table       
*************************************************************************/       
Set @varLogMsg = 'Move BAS data Into the DataIOComponentPayee table'       
       
Insert Into DataIOComponentPayee (      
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
 PaymentTypeCode,       
 ComponentCode,       
 BeginDate,       
 SecondaryJurisdictionCode,       
 PayeeCustomerID,       
 PayeeInternalSequenceID,       
 PayeeRecordCreateTimestamp,       
 AssignorCustomerID,       
 AssignorInternalSequenceID,       
 BeginRowDate,       
 EndRowDate,       
 SecondaryJurisdictionTypeCode,       
 EndDate,       
 RowCreateDate,       
 UserCreateID,       
 UserUpdateID,       
 ComponentAmount,       
 ServiceTypeCode,       
 AdvicetoPayServiceBenefitPercent,       
 BatchProcessCode,       
 PayeeCurrentStatusCode,       
 DeleteDate,       
 ExtractDate)       
Select Distinct      
 @intJobID,       -- mapJobID,       
 @intJobRunLogID,       -- mapJobRunLogID,       
 @intDirectionFlag,       -- mapDirectionFlag,       
 @intSystemID,       -- mapSystemID,       
 @intClientID,       -- mapClientID,       
 NULL,       -- mapRecordType,       
 NULL,       -- mapActionCode,       
 NULL,       -- mapErrorCode,       
 NULL,       -- ClientGroupID,       
 NULL,       -- ClientKey,       
 Tmp.ClaimantCustomerID,       -- SubscriberID,       
 Tmp.ClaimantCustomerID,       -- MemberID,       
 C.ClaimID,       -- ClaimID,       
 C.PaymentTypeCode,       -- PaymentTypeCode,       
 C.ComponentCode,       -- ComponentCode,       
 C.BeginDate,       -- BeginDate,       
 C.SecondaryJurisdictionCode,       -- SecondaryJurisdictionCode,       
 C.PayeeCustomerID,       -- PayeeCustomerID,       
 C.PayeeInternalSequenceID,       -- PayeeInternalSequenceID,       
 C.PayeeRecordCreateTimestamp,       -- PayeeRecordCreateTimestamp,       
 C.AssignorCustomerID,       -- AssignorCustomerID,       
 C.AssignorInternalSequenceID,       -- AssignorInternalSequenceID,       
 C.BeginRowDate,       -- BeginRowDate,       
 C.EndRowDate,       -- EndRowDate,       
 C.SecondaryJurisdictionTypeCode,       -- SecondaryJurisdictionTypeCode,       
 C.EndDate,       -- EndDate,       
 C.RowCreateDate,       -- RowCreateDate,       
 C.UserCreateID,       -- UserCreateID,       
 C.UserUpdateID,       -- UserUpdateID,       
 C.ComponentAmount,       -- ComponentAmount,       
 C.ServiceTypeCode,       -- ServiceTypeCode,       
 C.AdvicetoPayServiceBenefitPercent,       -- AdvicetoPayServiceBenefitPercent,       
 C.BatchProcessCode,       -- BatchProcessCode,       
 C.PayeeCurrentStatusCode,       -- PayeeCurrentStatusCode,       
 C.DeleteDate,       -- DeleteDate,       
 C.ExtractDate       -- ExtractDate,       
From basComponentPayee C       
Inner Join #t Tmp On C.ClaimID = Tmp.ClaimID       
Where C.mapJobID = @intJobID       
       
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))      
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR      
  
/*************************************************************************    
Move BAS data Into the DataIOComponentPayeeHist table    
*************************************************************************/    
 Set @varLogMsg = 'Move BAS data Into the DataIOComponentPayeeHist table'    
    
 Insert Into DataIOComponentPayeeHst (    
  mapJobID,    
  mapJobRunLogID,    
  mapDirectionFlag,    
  mapSystemID,    
  mapClientID,    
  mapRecordType,    
  mapActionCode,    
  mapErrorCode,    
  ClaimID,    
  PaymentTypeCode,    
  ComponentCode,    
  BeginDate,    
  SecondaryJurisdictionCode,    
  BeginRowDate,    
  EndRowDate,    
  HistoryRowCreateDate,    
  SecondaryJurisdictionTypeCode,    
  EndDate,    
  RowCreateDate,    
  UserCreateID,    
  UserUpdateID,    
  ComponentAmount,    
  ServiceTypeCode,    
  AdvicetoPayServiceBenefitPercent,    
  PayeeCustomerID,    
  PayeeInternalSequenceID,    
  PayeeRecordCreateTimestamp,    
  BatchProcessCode,    
  AssignorCustomerID,    
  AssignorInternalSequenceID,    
  ExtractDate)    
 Select Distinct    
  @intJobID,      -- mapJobID    
  @intJobRunLogID,    -- mapJobRunLogID    
  @intDirectionFlag,    -- mapDirectionFlag    
  @intSystemID,     -- mapSystemID    
  @intClientID,     -- mapClientID    
  NULL,       -- mapRecordType    
  NULL,       -- mapActionCode    
  NULL,       -- mapErrorCode    
  C.ClaimID,    
  C.PaymentTypeCode,    
  C.ComponentCode,    
  C.BeginDate,    
  C.SecondaryJurisdictionCode,    
  C.BeginRowDate,    
  C.EndRowDate,    
  C.HistoryRowCreateDate,    
  C.SecondaryJurisdictionTypeCode,    
  C.EndDate,    
  C.RowCreateDate,    
  C.UserCreateID,    
  C.UserUpdateID,    
  C.ComponentAmount,    
  C.ServiceTypeCode,    
  C.AdvicetoPayServiceBenefitPercent,    
  C.PayeeCustomerID,    
  C.PayeeInternalSequenceID,    
  C.PayeeRecordCreateTimestamp,    
  C.BatchProcessCode,    
  C.AssignorCustomerID,    
  C.AssignorInternalSequenceID,    
  C.ExtractDate    
 From basComponentPayeeHst C    
 Inner join DataIOClaim Cl    
  On CL.ClaimID = C.ClaimId    
 Where    
  C.mapJobId = @intJobID    
    
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))    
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
  ON C.ClaimID = cl.ClaimID                                                                
                                                                
WHERE C.mapJobID = @intJobID           
          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                
              
IF @@ERROR != 0                 
 BEGIN                
  SET @intError = 1                
  GOTO ERRORHANDLER                
 END                                             
                      
/*************************************************************************                                                                       
 Drop temp table                                                     
*************************************************************************/                                                                    
                                                                        
SET  @varLogMsg = 'Drop temp table'           
          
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
