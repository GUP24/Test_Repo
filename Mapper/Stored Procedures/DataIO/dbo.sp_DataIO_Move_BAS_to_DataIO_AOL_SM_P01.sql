create procedure stage.sp_DataIO_Move_BAS_to_DataIO_AOL_SM_P01                      
       (                          
        @intClientID  int,                          
        @intJobID    int,                          
        @intSystemID  int,                          
        @intDirectionFlag int                          
       )                          
                          
                          
AS                          
                          
                          
/******************************************************************                          
Purpose : This Proc will populate the DataIO table(s) for the AOL P01(Semi Monthly Report)                       
                          
Inputs  :                        
                            
Returns :   None                          
                          
Authors :  G FINN 03/21/2012                          
                          
History:                            
                        
Notes:                          
                        
DECLARE @intClientID  int                        
DECLARE @intJobID   int                        
DECLARE @intSystemID  int                        
DECLARE @intDirectionFlag int                        
                        
SET @intClientID  = 22021                         
SET @intJobID   = 2003                     
SET @intSystemID  = 3                        
SET @intDirectionFlag = 1                        
                        
EXEC sp_DataIO_Move_BAS_to_DataIO_AOL_SM_P01 @intClientID, @intJobID,@intSystemID,@intDirectionFlag                        
                        
*******************************************************************/                          
                          
DECLARE @intError   int                          
DECLARE @varMessage   varchar(2000)                          
DECLARE @varSPName   varchar(100)                          
DECLARE @varLogMsg   varchar(255)                        
                        
DECLARE @intJobRunLogID  int                        
DECLARE @vcRegValue   varchar(255)                        
                      
                      
DECLARE @dteCurrentRunDate   datetime                        
                      
DECLARE @dteReportingPeriodStart   datetime                        
DECLARE @dteReportingPeriodEnd   datetime                        
                      
                      
                      
                      
                      
/******************************************************************                        
  Get JobRunLogID                        
*******************************************************************/                        
                        
SET  @varSPName = 'sp_DataIO_Move_BAS_to_DataIO_AOL_SM_P01'                          
                      
BEGIN TRY     
                      
SET @varLogMsg = 'Get JobRunLogID'                           
                        
EXEC sp_mapGetDBRegValue @intClientID,                         
       @intJobID,                         
       'CurrentJobRunLogID',                        
       @vcRegValue OUTPUT                        
                               
SET  @intJobRunLogID = @vcRegValue                        
SET  @vcRegValue = NULL                        
                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         
                        
                      
                      
/******************************************************************                          
 Get Run Date                          
*******************************************************************/                           
SET @varLogMsg = 'Get Run Date'                           
                       
EXEC sp_mapGetDBRegValue @intClientID,                           
       @intJobID,                           
       'JobRunDate',           
       @vcRegValue OUTPUT                          
                                 
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                          
BEGIN                          
 SET @dteCurrentRunDate = GetDate()                          
END                          
ELSE                          
BEGIN                          
 SET @dteCurrentRunDate = CONVERT(datetime, @vcRegValue)                          
END                          
                          
SET @vcRegValue = NULL                          
                          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                           
                          
                       
                       
                       
                       
/******************************************************************                  
 Determine the reporting Period                       
*******************************************************************/                           
SET @varLogMsg = 'Determine the Reporting Period '                           
                        
                   
SELECT               
@dteReportingPeriodEnd = PayPeriodEndDate,@dteReportingPeriodStart = PayPeriodBeginDate              
FROM               
carAOLPayrollCalendar                
WHERE RunDate=@dteCurrentRunDate AND mapJobsFrequencyCodeID=6             
            
                      
SET @varLogMsg =  @varLogMsg + ' :'  +  CAST(@dteReportingPeriodStart AS VARCHAR) + '-' +   CAST(@dteReportingPeriodEnd AS VARCHAR)                      
                       
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                        
                       
                       
                       
                       
/*************************************************************************                        
 Create Temp Table for Claims                   
*************************************************************************/                         
                        
SET @varLogMsg = 'Create Temp Table for Claims'                        
                        
SELECT DISTINCT IA.ClaimantCustomerID, IA.ClaimID INTO #t                        
FROM basIndividualAgreement IA                        
 INNER JOIN basClaim C                      
  ON IA.ClaimID = C.ClaimID                        
  AND IA.mapJobID = C.mapJobID                        
 INNER JOIN basClaimStatus CS                        
  ON IA.ClaimID = CS.ClaimID                        
  AND IA.mapJobID = CS.mapJobID                       
  AND CS.BeginRowDate =(SELECT MAX(BeginRowDate) FROM basClaimStatus WHERE ClaimId=CS.ClaimID AND mapJobId =   C.mapJobID)    
 INNER JOIN basClaimantInfo CI                      
  ON  IA.ClaimID = CI.ClaimID                        
  AND IA.mapJobID = CI.mapJobID    
 INNER JOIN carOCIBASClaimStatusMapping M                        
  ON M.BASEventCode = CS.ClaimStatusEventCode                        
  AND M.BASTypeCode = CS.ClaimStatusTypeCode                        
  AND M.BASReasonCode = CS.ClaimStatusReasonCode                         
 INNER JOIN mapJobBASPolicy P                        
  ON IA.PolicyID = P.basPolicyID                        
  AND IA.mapJobID = P.mapJobID                        
                   
WHERE IA.mapJobID = @intJobID                         
 AND M.OCIStatusReason NOT IN ('Marked Up In Error')                        
                         
                      
                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                          
                        
       
                        
                      
CREATE NONCLUSTERED INDEX IDX_t ON #t (ClaimantCustomerID, ClaimID)                        
                      
                        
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
  ,Tmp.ClaimantCustomerID     -- [SubscriberID]                        
  ,Tmp.ClaimantCustomerID     -- [MemberID]                        
                          
  ,NULL         -- [MemberGUID]            
  ,0          -- [TestFlag]                        
  ,'E'         -- [RelationCode]                        
  ,REPLACE(TaxPayer.TaxpayerID, '-', '') -- [SSN]                        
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
  ,NULL         -- [BirthDate]                        
  ,NULL         -- [BirthState]                        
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
  ,NULL         -- [DeathDate]                           
  ,NULL         -- [DisabledFlag]                        
  ,NULL         -- [LoginUserName]                        
  ,NULL         -- [LoginPassword]                        
  ,NULL         -- [GenderCode]                        
  ,NULL         -- [MaritalStatusCode]                        
  ,IName.PrefixCode      -- [NamePrefix]                        
  ,IName.FirstName      -- [NameFirst]                        
  ,IName.MiddleName      -- [NameMiddle]                        
  ,IName.LastName       -- [NameLast]                        
  ,IName.SuffixText      -- [NameSuffix]                        
  ,NULL         -- [Address1]                        
  ,NULL         -- [Address2]                        
  ,NULL         -- [City]                        
  ,NULL         -- [State]                        
  ,NULL         -- [Zip]                        
  ,NULL         -- [County]                        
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
  ,NULL         -- [Email]                        
FROM #t Tmp                        
 INNER JOIN basTaxPayerID TaxPayer                        
  ON Tmp.ClaimantCustomerID = TaxPayer.CustomerID                          
 INNER JOIN basIndividualName IName                        
  ON Tmp.ClaimantCustomerID = IName.CustomerID                        
WHERE IName.mapJobID = @intJobID                        
 AND TaxPayer.mapJobID = @intJobID                        
                           
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                         
                        
                      
                        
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
SELECT DISTINCT  @intJobID      -- [mapJobID]                        
  ,@intJobRunLogID      -- [mapJobRunLogID]                        
  ,@intDirectionFlag      -- [mapDirectionFlag]                        
  ,@intSystemID       -- [mapSystemID]                        
  ,@intClientID       -- [mapClientID]                        
  ,NULL         -- [mapRecordType]                        
  ,NULL         -- [mapActionCode]                        
  ,NULL       -- [mapErrorCode]                        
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
WHERE C.mapJobId = @intJobID                        
                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         
                        
                       
                        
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
  ,Tmp.ClaimantCustomerID   -- [SubscriberID]                        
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
 INNER JOIN basClaimPaymentStatus CPS                        
  ON CPS.ClaimID = C.ClaimID                        
  AND CPS.ClaimPaymentID = C.ClaimPaymentID                       
  AND CPS.mapJobID = C.mapJobID                         
  AND CPS.ClaimPaymentStatusCode NOT IN ('FCOM','RCOM','SCOM')                      
WHERE C.mapJobID = @intJobID       
AND C.PaymentTypeCode NOT IN ('RIS')        
                    
                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         
                        
                      
   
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
  ,C.MonthlyBasisCode          -- [MonthlyBasisCode]                        
  ,C.ClaimPayFrequencyCode             -- [ClaimPayFrequencyCode]                        
  ,C.ExtractDate                       -- [ExtractDate]                        
FROM basSTDClaimCoverage C                        
 INNER JOIN #t Tmp                        
  ON C.ClaimID = Tmp.ClaimID                        
  AND C.ClaimantCustomerID = Tmp.ClaimantCustomerID                        
WHERE C.mapJobId = @intJobID                          
                        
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
  ,TMP.ClaimantCustomerID     -- [SubscriberID]                                                          
  ,TMP.ClaimantCustomerID     -- [MemberID]                                                          
                    
  ,C.ClaimID                           -- [ClaimID]                                                          
  ,C.PaymentTypeCode  -- [PaymentTypeCode]                                      
  ,C.ComponentCode                     -- [ComponentCode]                                                          
  ,C.BeginDate                         -- [BeginDate]                                                            
  ,C.SecondaryJurisdictionCode -- [SecondaryJurisdictionCode]                                                          
  ,C.PayeeCustomerID -- [PayeeCustomerID]                                                          
  ,C.PayeeInternalSequenceID           -- [PayeeInternalSequenceID]                                                          
  ,C.PayeeRecordCreateTimestamp        -- [PayeeRecordCreateTimestamp]                                                          
  ,C.AssignorCustomerID                -- [AssignorCustomerID]                                                          
  ,C.AssignorInternalSequenceID        -- [AssignorInternalSequenceID]                                                          
  ,C.BeginRowDate         -- [BeginRowDate]                                                          
  ,C.EndRowDate                        -- [EndRowDate]                        
  ,C.SecondaryJurisdictionTypeCode     -- [SecondaryJurisdictionTypeCode]                                                          
  ,C.EndDate        -- [EndDate]                                                          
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
  ON Tmp.ClaimID = C.ClaimID                                                
WHERE C.mapJobID = @intJobID                                            
                                                            
                      
                      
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
  ,C.CatastrophicEventCode        -- [CatastrophicEventCode]                                                          
  ,C.StudentIndicatorCode              -- [StudentIndicatorCode]                                                          
  ,C.HandicappedIndicatorCode          -- [HandicappedIndicatorCode]                                                          
  ,C.ExtractDate                       -- [ExtractDate]                                                          
FROM basClaimantInfo C                                                         
INNER JOIN #t Tmp                                              
  ON Tmp.ClaimID = C.ClaimID                                                  
WHERE C.mapJobID = @intJobID                                            
                                            
                                                  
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
  ,Tmp.ClaimantCustomerID     -- [SubscriberID]                      
  ,Tmp.ClaimantCustomerID     -- [MemberID]                      
                        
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
  ,I.UserUpdateID                 -- [UserUpdateID]                      
  ,I.InvalidReasonCode                 -- [InvalidReasonCode]                      
  ,I.ExtractDate                       -- [ExtractDate]                       
FROM basIndividualPlan I                      
 INNER JOIN #t Tmp                                 
  ON Tmp.ClaimID = I.ClaimID                                                  
WHERE I.mapJobID = @intJobID                                            
                                            
                      
                      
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
  ON Tmp.ClaimID = C.ClaimID                                                  
                                        
WHERE                         
 C.mapJobID = @intJobID                                                       
                                                  
                       
                      
                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                           
                    
                      
                      
DROP TABLE #t                        
                        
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
