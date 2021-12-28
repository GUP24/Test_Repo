create procedure [dbo].[sp_DataIO_Move_BAS_to_DataIO_MGM_Waiver] (                    
 @intClientID  int,                    
 @intJobID   int,                    
 @intSystemID  int,                    
 @intDirectionFlag int)                    
                    
As                    
                    
/******************************************************************                    
Purpose : This Proc will populate the DataIO table(s) for the                     
  MGM Waiver File                    
                    
Table(s): DataIOClaim                    
--   DataIOClaimantInfo                    
   DataIOClaimPayment                    
   DataIOClaimPaymentDetail                    
   DataIOClaimPaymentStatus                    
--   DataIOClaimStatus                    
   DataIOMember                    
   DataIOlTDClaimCoverage                    
                 
-- Populate Member Records for Customer Care Specialist                
                    
                    
Inputs  :   mapClientID                    
   mapJobID                    
   mapSystemID                    
   mapJobRunLogID                    
   mapDirectionFlag                    
                    
Returns :   None                    
                    
Authors : Seamus Cunningham 22-Sept-2014                    
                    
History: QC# 196526 Initial                    
                    
Notes:                    
                    
*******************************************************************/                    
Begin                    
 Declare @intError   int                    
 Declare @varMessage   varchar(2000)                    
 Declare @varSPName   varchar(100)                    
 Declare @varLogMsg   varchar(255)                    
                    
 Declare @intJobRunLogID  int                    
 Declare @vcRegValue   varchar(255)                    
 Declare @intPayFrequency int                    
       
       
 Declare @RunDate DateTime       
 Declare @PeriodStartDate DateTime        
 Declare @PeriodEndDate DateTime                 
                    
 Begin Try                    
                    
  /******************************************************************                    
    Get JobRunLogID                    
  *******************************************************************/                    
                    
  Set @varSPName = 'sp_DataIO_Move_BAS_to_DataIO_MGM_Waiver'                    
                    
  Exec sp_mapGetDBRegValue @intClientID,                    
         @intJobID,                    
         'CurrentJobRunLogID',                    
         @vcRegValue OUTPUT                    
                             
  Set  @intJobRunLogID = @vcRegValue                    
  Set  @vcRegValue = NULL                    
                    
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                     
                    
/******************************************************************                  
 Set Run Date, Pay Period Begin Date & Pay Period End Dates                  
 *******************************************************************/                  
  Set @varLogMsg = 'Set Run Date, Pay Period Begin Date & Pay Period End Dates'                  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                  
                  
  Exec sp_mapGetDBRegValue @intClientID,                  
   @intJobID,                  
   'JobRunDate',                  
   @vcRegValue OUTPUT                  
                  
  If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)                  
  Begin                  
   Set @runDate = GetDate()                  
  End                  
  Else                  
  Begin                  
   Set @runDate = Convert (DateTime, @vcRegValue)                  
  End                  
                  
  Set @PeriodStartDate = DATEADD(mm, DATEDIFF(m,0,@RunDate) - 1,0)                  
  Set @PeriodEndDate = DATEADD(s,-1,DATEADD(mm, DATEDIFF(m,0,@RunDate),0))                  
      
  Set @varLogMsg = 'RunDate: ' + CONVERT(VARCHAR(10),@runDate,110) +               
       ', StartDate: ' + CONVERT(VARCHAR(10),@PeriodStartDate,110) +               
       ', EndDate: ' + CONVERT(VARCHAR(10),@PeriodEndDate,110)             
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                 
        
          
/****************************************************************************************************************        
Create Temp Table with Current Claim Status      
****************************************************************************************************************/        
  Set @varLogMsg = 'Build temp table for Current Claim Status .'                    
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg         
        
 Select Distinct *         
 Into #MGM_Waiver_CurrentClaimStatus        
 From         
(Select         
 ClaimId,      
 mapJobID,        
 ClaimStatusEventCode,         
 ClaimStatusTypeCode,        
 ClaimStatusReasonCode,        
 ClaimStatusEffectiveDate,        
 ExtractDate,            
Row_Number () Over (Partition By ClaimId Order By ExtractDate Desc , EndRowDate Desc ) As Latest         
 From basClaimStatus       
 Where mapJobID = @intJobID      
 AND Convert (VarChar,ExtractDate,112) <= @PeriodEndDate      
 AND NOT (ClaimStatusEventCode = 'CL' and ClaimStatusTypeCode = 'ADVPAY'      
  AND Convert (VarChar,ClaimStatusEffectiveDate,112) >= @PeriodEndDate)      
        
) As CS Where       
CS.Latest = 1       
AND (      
 (ClaimStatusEventCode = 'OP')         
OR         
 (ClaimStatusEventCode = 'CL' and ClaimStatusTypeCode <> 'ADVPAY'        
  AND Convert (VarChar,ExtractDate,112) <= @PeriodEndDate        
  AND Convert (VarChar,ExtractDate,112) >= @PeriodStartDate)        
OR         
 (ClaimStatusEventCode = 'CL' and ClaimStatusTypeCode = 'ADVPAY'        
  AND Convert (VarChar,ClaimStatusEffectiveDate,112) <= @PeriodEndDate        
  AND Convert (VarChar,ClaimStatusEffectiveDate,112) >= @PeriodStartDate)          
 )        
        
 ALTER TABLE #MGM_Waiver_CurrentClaimStatus ALTER COLUMN ClaimID INT NOT NULL;        
 ALTER TABLE #MGM_Waiver_CurrentClaimStatus ADD PRIMARY KEY (ClaimID)        
        
  Set @varLogMsg = 'Temp table for Current Claim Status created.'                   
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg        
                    
  /*************************************************************************                    
   Create Temp Table with ClaimIDs And ClaimantCustomerIDs                    
  *************************************************************************/                    
                    
  Set @varLogMsg = 'Create Temp Table with ClaimIDs And ClaimantCustomerIDs'                    
                    
  Select Distinct                    
   IA.ClaimantCustomerID,                    
   IA.ClaimID                    
  Into #t                    
  From basIndividualAgreement IA                    
  Inner Join #MGM_Waiver_CurrentClaimStatus CS                    
   On IA.ClaimID = CS.ClaimID                    
   And IA.mapJobID = CS.mapJobID                    
  Inner Join carOCIBASClaimStatusMapping M                    
   On M.BASEventCode = CS.ClaimStatusEventCode                    
   And M.BASTypeCode = CS.ClaimStatusTypeCode                    
   And M.BASReasonCode = CS.ClaimStatusReasonCode                     
  Inner Join mapJobBASPolicy P                    
   On IA.PolicyID = P.basPolicyID                    
   And IA.mapJobID = P.mapJobID                    
  Where IA.mapJobID = @intJobID                    
   And M.OCIStatusReason <> 'Marked Up In Error'                     
                       
  Create NonClustered Index IDX_t On #t (ClaimantCustomerID, ClaimID)                    
                    
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                    
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                    
                    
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
  Select Distinct                     
   @intJobID,        -- mapJobID                    
   @intJobRunLogID,      -- mapJobRunLogID                    
   @intDirectionFlag,      -- mapDirectionFlag                    
   @intSystemID,       -- mapSystemID                    
   @intClientID,       -- mapClientID                    
   NULL,         -- mapRecordType                    
   NULL,         -- mapActionCode                    
   NULL,         -- mapErrorCode                    
   NULL,         -- ClientGroupID                    
   NULL,         -- ClientKey                    
   Tmp.ClaimantCustomerID,     -- SubscriberID                    
   Tmp.ClaimantCustomerID,     -- MemberID                    
   C.ClaimID,        -- ClaimID                    
   C.BeginRowDate,       -- BeginRowDate                    
   C.EndRowDate,       -- EndRowDate                    
   C.RowCreateDate,      -- RowCreateDate                    
   C.UserCreateID,       -- UserCreateID                    
   C.UserUpdateID,       -- UserUpdateID                    
   C.ClaimantCustomerID,     -- ClaimantCustomerID                    
   C.UserID,        -- UserID                    
   C.AdminAreaCode,      -- AdminAreaCode                    
   C.UserGroupID,       -- UserGroupID                    
   C.ClaimReceiveDate,      -- ClaimReceiveDate                    
   C.EmployeeFormReceiveCode,    -- EmployeeFormReceiveCode                    
   C.EmployerFormReceiveCode,    -- EmployerFormReceiveCode                    
   C.MedicalInformationReceiveCode,  -- MedicalInformationReceiveCode                    
   C.ClaimSourceSystemCode,    -- ClaimSourceSystemCode                    
   C.SourceSystemClaimID,     -- SourceSystemClaimID                    
   C.UPCEmployeePolicyCode,    -- UPCEmployeePolicyCode                    
   C.ClaimLitigation,      -- ClaimLitigation                    
   C.ClaimEditCode,      -- ClaimEditCode                    
   C.LastPaymentEndDate,     -- LastPaymentEndDate                    
   C.ClaimFileLocationCode,    -- ClaimFileLocationCode                    
   C.ClaimConversionDate,     -- ClaimConversionDate                    
   C.LeadDayQuantity,      -- LeadDayQuantity                    
   C.RecurrentClaimFICAComponentCode,  -- RecurrentClaimFICAComponentCode           
   C.ClaimPhaseCode,      -- ClaimPhaseCode                    
   C.CashFlowPlusIndicatorCode,   -- CashFlowPlusIndicatorCode                    
   C.BuyoutIndicatorCode,     -- BuyoutIndicatorCode                    
   C.TakeoverClaimIndicatorCode,   -- TakeoverClaimIndicatorCode                    
   C.ClaimInformationCompleteDate,   -- ClaimInformationCompleteDate                    
   C.ClaimTypeCode,      -- ClaimTypeCode                    
   C.ClaimPaymentFrequencyCode,   -- ClaimPaymentFrequencyCode                    
  C.LifeClaimedAmount,     -- LifeClaimedAmount                    
   C.ADDClaimantAmount,     -- ADDClaimantAmount                    
   C.GroupUniversalLifeIndicatorCode,  -- GroupUniversalLifeIndicatorCode                    
   C.ReinsuranceIndicatorCode,    -- ReinsuranceIndicatorCode                    
   C.ExtractDate,       -- ExtractDate                    
   C.NavilinkIndicatorCode,    -- NavilinkIndicatorCode                    
   C.InsuringEntityCode,     -- InsuringEntityCode                    
   C.CCPPlatformIndicatorCode    -- CCPPlatformIndicatorCode                    
  From basClaim C                    
  Inner Join #t Tmp                    
   On Tmp.ClaimID = C.ClaimID                    
  Where C.mapJobId = @intJobID                    
                    
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                    
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                     
                    
  /*************************************************************************                    
  Move BAS data Into the DataIOClaimPayment table                    
  *************************************************************************/                    
  Set @varLogMsg = 'Move BAS data Into the DataIOClaimPayment table'                    
                    
  Insert Into DataIOClaimPayment (                    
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
   ClaimPaymentRecordCreateTimestamp,                    
   ServiceTypeCode,                    
   PaymentTypeCode,                    
   PaymentScheduleUserID,                    
   ApproverUserID,                    
   CompanyFundCode,                    
   CompanyFundBankID,                    
   CompanyFundBankSequenceID,                    
   ClaimPaymentTransmissionMethodCode,                    
   DirectDepositCode,                    
   ClaimPaymentAmount,                    
   PayeeCustomerID,                    
   PayeeInternalSequenceID,                    
   RoutingMethodCode,                    
   ReissueCode,                    
   PaymentPeriodBeginDate,                    
   PaymentPeriodEndDate,                    
   ClaimPaymentDisplayID,                    
   PolicyFICAMatchIndicatorCode,                    
   AlternateFundingTypeCode,                    
   CheckDate,                    
   ExtractDate)                    
  Select                    
   @intJobID, -- mapJobID                    
   @intJobRunLogID, -- mapJobRunLogID                    
   @intDirectionFlag, -- mapDirectionFlag                    
   @intSystemID, -- mapSystemID                    
   @intClientID, -- mapClientID                    
   Null, -- mapRecordType                    
   Null, -- mapActionCode                    
   Null, -- mapErrorCode                    
   Null, -- ClientGroupID                    
   Null, -- ClientKey                    
   Tmp.ClaimantCustomerID, -- SubscriberID                    
   Tmp.ClaimantCustomerID, -- MemberID                    
   C.ClaimID, -- ClaimID                    
   C.ClaimPaymentID, -- ClaimPaymentID                    
   C.BeginRowDate, -- BeginRowDate                    
   C.EndRowDate, -- EndRowDate                    
   C.ClaimPaymentRecordCreateTimestamp, -- ClaimPaymentRecordCreateTimestamp                    
   C.ServiceTypeCode, -- ServiceTypeCode                    
   C.PaymentTypeCode, -- PaymentTypeCode                    
   C.PaymentScheduleUserID, -- PaymentScheduleUserID                    
   C.ApproverUserID, -- ApproverUserID                    
   C.CompanyFundCode, -- CompanyFundCode                    
   C.CompanyFundBankID, -- CompanyFundBankID                    
   C.CompanyFundBankSequenceID, -- CompanyFundBankSequenceID                    
   C.ClaimPaymentTransmissionMethodCode, -- ClaimPaymentTransmissionMethodCode                    
   C.DirectDepositCode, -- DirectDepositCode                    
   C.ClaimPaymentAmount, -- ClaimPaymentAmount                    
   C.PayeeCustomerID, -- PayeeCustomerID                    
   C.PayeeInternalSequenceID, -- PayeeInternalSequenceID                    
   C.RoutingMethodCode, -- RoutingMethodCode                    
   C.ReissueCode, -- ReissueCode                    
   C.PaymentPeriodBeginDate, -- PaymentPeriodBeginDate                    
   C.PaymentPeriodEndDate, -- PaymentPeriodEndDate                    
   C.ClaimPaymentDisplayID, -- ClaimPaymentDisplayID                    
   C.PolicyFICAMatchIndicatorCode, -- PolicyFICAMatchIndicatorCode                    
   C.AlternateFundingTypeCode, -- AlternateFundingTypeCode                    
   C.CheckDate, -- CheckDate                    
   C.ExtractDate -- ExtractDate                    
  From basClaimPayment C                    
  Inner Join #t Tmp                    
   On Tmp.ClaimID = C.ClaimID                    
  Where C.mapJobId = @intJobID                    
                    
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                    
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                    
                    
  /*************************************************************************                    
   Move BAS data Into the DataIOClaimPaymentDetail table                    
  *************************************************************************/                    
  Set  @varLogMsg = 'Move BAS data Into the DataIOClaimPaymentDetail table'                    
                    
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
   MemberID,         ClaimID,                    
   ClaimPaymentID,                    
   BeginRowDate,                    
   EndRowDate,                    
   ComponentCode,                    
   BeginDate,                    
   SecondaryJurisdictionCode,                    
   SecondaryJurisdictionTypeCode,                    
   EndDate,                    
   ComponentAmount,                    
   AdviSetoPayServiceBenefitPercent,                    
   EOBTextID,                    
   ExtractDate)                    
  Select Distinct                    
   @intJobID,        -- mapJobID                    
   @intJobRunLogID,      -- mapJobRunLogID              
   @intDirectionFlag,      -- mapDirectionFlag                    
   @intSystemID,       -- mapSystemID                    
   @intClientID,       -- mapClientID                    
   NULL,         -- mapRecordType                    
   NULL,         -- mapActionCode                    
   NULL,         -- mapErrorCode                    
   NULL,         -- ClientGroupID                    
   NULL,         -- ClientKey                    
   Tmp.ClaimantCustomerID,     -- SubscriberID                    
   Tmp.ClaimantCustomerID,     -- MemberID                     
   C.ClaimID,          -- ClaimID                    
   C.ClaimPaymentID,         -- ClaimPaymentID                    
   C.BeginRowDate,        -- BeginRowDate                    
   C.EndRowDate,          -- EndRowDate                    
   C.ComponentCode,      -- ComponentCode              
   C.BeginDate,       -- BeginDate                    
   C.SecondaryJurisdictionCode,   -- SecondaryJurisdictionCode                    
   C.SecondaryJurisdictionTypeCode,  -- SecondaryJurisdictionTypeCode                    
   C.EndDate,          -- EndDate                    
   C.ComponentAmount,      -- ComponentAmount                    
   C.AdviSetoPayServiceBenefitPercent,  -- AdviSetoPayServiceBenefitPercent                    
   C.EOBTextID,       -- EOBTextID                    
   C.ExtractDate         -- ExtractDate                    
  From basClaimPaymentDetail C                    
  Inner Join #t Tmp                    
   On C.ClaimID = Tmp.ClaimID                    
  Where C.mapJobID = @intJobID                    
                       
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                    
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                     
                    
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
   @intJobID,        -- mapJobID                    
   @intJobRunLogID,      -- mapJobRunLogID                    
   @intDirectionFlag,      -- mapDirectionFlag                    
   @intSystemID,       -- mapSystemID                    
   @intClientID,       -- mapClientID                    
   'ME',         -- mapRecordType                    
   NULL,         -- mapActionCode              
   NULL,         -- mapErrorCode                    
   NULL,         -- ClientGroupID                    
   NULL,         -- ClientKey                    
   Tmp.ClaimantCustomerID,     -- SubscriberID                    
   Tmp.ClaimantCustomerID,     -- MemberID                    
   NULL,         -- MemberGUID                    
   0,          -- TestFlag                    
   'E',         -- RelationCode                    
   TaxPayer.TaxPayerID,     -- SSN                    
   NULL,         -- DependentOrder  
   NULL,         -- BeneficiaryCode                    
   NULL,         -- VerificationFlag                    
   NULL,         -- VerificationEffectiveDate                    
   NULL,         -- EmploymentStatusCode                    
   NULL,         -- EmploymentStatusEffectiveDate                    
   NULL,         -- MemberStatusCode                    
   NULL,         -- MemberStatusEffectiveDate                    
   NULL,         -- ClassCode                    
   NULL,         -- ClassEffectiveDate               
   NULL,         -- LocationCode                    
   NULL,         -- LocationEffectiveDate                    
   NULL,         -- DepartmentCode                    
   NULL,         -- DepartmentEffectiveDate                    
   NULL,         -- JobTitleCode                    
   NULL,         -- JobTitleEffectiveDate                    
   NULL,         -- OccupationCode                    
   NULL,         -- HoursWorkedPerWeek                    
   NULL,         -- PayCycleCode                    
   NULL,         -- PayStatusCode                    
NULL,         -- PayCheckFreq                    
   Individual.BirthDate,     -- BirthDate                    
   NULL,         -- BirthState                    
   NULL,         -- HireDate                    
   NULL,         -- RehireDate                    
   NULL,         -- AdjustedHireDate                    
   NULL,         -- TerminationDate                       
   NULL,         -- RetirementDate                       
   NULL,         -- LOABeginDate                    
   NULL,         -- LOAEndDate                    
   NULL,         -- LOAStatusCode                    
   NULL,  -- LOAPayStatusCode                    
   NULL,         -- LTDBeginDate                    
   NULL,         -- LTDEndDate                    
   Individual.DeathDate,     -- DeathDate                       
   NULL,         -- DisabledFlag                    
   NULL,         -- LoginUserName                    
   NULL,         -- LoginPassword                    
   Individual.GenderCode,     -- GenderCode                    
   NULL,         -- MaritalStatusCode                    
   IName.PrefixCode,      -- NamePrefix                    
   IName.FirstName,      -- NameFirst                    
   IName.MiddleName,      -- NameMiddle                    
   IName.LastName,       -- NameLast                    
   IName.SuffixText,      -- NameSuffix                    
   IAddress.FirstLineAddress,   -- [Address1]              
   IAddress.SecondLineAddress,   -- [Address2]              
   IAddress.CityName,     -- [City]              
   IAddress.SecondaryJurisdictionCode, -- [State]              
   IAddress.PostalCode,     -- [Zip]              
   IAddress.CountyCode,     -- [County]                   
   NULL,         -- Country                    
   NULL,         -- AddressEffectiveDate                    
   NULL,         -- OverrideEligibilityFlag                    
   NULL,         -- OverrideZip                    
   NULL,         -- OverrideState                    
   NULL,         -- HomePhone                    
   NULL,         -- CellPhone                    
   NULL,         -- WorkPhone                    
   NULL,         -- WorkPhoneExt                    
   NULL,         -- Fax                    
   NULL         -- Email                    
  From #t Tmp                    
  Inner Join basIndividual Individual                    
   On Tmp.ClaimantCustomerID = Individual.CustomerID              
  Inner Join basTaxPayerID TaxPayer                    
   On Tmp.ClaimantCustomerID = TaxPayer.CustomerID                      
  Inner Join basIndividualName IName                    
   On Tmp.ClaimantCustomerID = IName.CustomerID               
  LEFT JOIN (Select *, Row_Number () Over (Partition By CustomerID Order By BeginDate Desc, RowCreateDate Desc ) As Latest         
    From  basIndividualAddress IA Where IA.mapJobID = @intJobID ) IAddress              
   On Tmp.ClaimantCustomerID = IAddress.CustomerID                   
   And IAddress.Latest =1         
  Where Individual.mapJobID = @intJobID                    
   And IName.mapJobID = @intJobID                    
   And TaxPayer.mapJobID = @intJobID                    
                        
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                    
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                     
                    
  /*************************************************************************                    
   Move BAS data Into the DataIOIndividualAgreement table                    
  *************************************************************************/                    
  Set  @varLogMsg = 'Move BAS data Into the DataIOIndividualAgreement table'                    
                    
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
  Select Distinct                    
   @intJobID,        -- mapJobID                    
   @intJobRunLogID,      -- mapJobRunLogID                    
   @intDirectionFlag,      -- mapDirectionFlag                    
   @intSystemID,       -- mapSystemID                    
   @intClientID,       -- mapClientID                    
   NULL,         -- mapRecordType                    
   NULL,         -- mapActionCode                    
   NULL,         -- mapErrorCode                    
   NULL,         -- ClientGroupID                    
   NULL,         -- ClientKey                    
   I.ClaimantCustomerID,     -- SubscriberID                    
   I.ClaimantCustomerID,     -- MemberID                     
   I.ClaimID,          -- ClaimID                    
   I.BeginRowDate,        -- BeginRowDate                    
   I.EndRowDate,          -- EndRowDate                    
   I.RowCreateDate,      -- RowCreateDate                    
   I.AdministrationAreaCode,       -- AdministrationAreaCode                    
   I.UserCreateID,        -- UserCreateID                    
   I.UserUpdateID,        -- UserUpdateID                    
   I.InvalidReasonCode,     -- InvalidReasonCode                    
   I.ClaimantCustomerID,        -- ClaimantCustomerID                    
   I.IndividualCoverageSelectionDate,   -- IndividualCoverageSelectionDate                    
   I.PolicyAutomatedSystemCode,   -- PolicyAutomatedSystemCode                    
   I.CoverageAutomatedSystemCode,   -- CoverageAutomatedSystemCode                    
   I.IndividualCoverageEffectiveDate,   -- IndividualCoverageEffectiveDate                    
   I.PolicyID,         -- PolicyID                    
   I.DivisionID,          -- DivisionID                    
   I.TemporaryInsuranceIndicatorCode,   -- TemporaryInsuranceIndicatorCode                       
   I.AntiSelectionIndicatorCode,      -- AntiSelectionIndicatorCode                    
   I.IndividualCoverageTerminationDate, -- IndividualCoverageTerminationDate                    
   I.ReportLocationCustomerID,     -- ReportLocationCustomerID                    
   I.ReportLocationInternalSequenceID,  -- ReportLocationInternalSequenceID                    
   I.ReportGroupID,      -- ReportGroupID                    
   I.PayGroupID,          -- PayGroupID                    
   I.CCPBillControlIdentifier,     -- CCPBillControlIdentifier                    
   I.CCPSectionNumberIdentifier,      -- CCPSectionNumberIdentifier         
   I.CCPIndividualAgreementIdentifier,  -- CCPIndividualAgreementIdentifier                    
   I.CCPPortabilityIndicator,      -- CCPPortabilityIndicator                    
   I.D_RNS,        -- D_RNS                    
   I.ExtractDate        -- ExtractDate                    
  From basIndividualAgreement I                    
  Inner Join #t Tmp                    
   On I.ClaimID = Tmp.ClaimID                    
   And I.ClaimantCustomerID = Tmp.ClaimantCustomerID                    
  Where I.mapJobId = @intJobID                    
                       
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                    
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                     
                    
  /*************************************************************************           
  Move BAS data Into the DataIOClaimPaymentStatus table                    
  *************************************************************************/                    
  Set @varLogMsg = 'Move BAS data Into the DataIOClaimPaymentStatus table'                    
                    
  Insert Into DataIOClaimPaymentStatus (                    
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
   PaymentStatusRecordCreateTimestamp,                    
   BeginRowDate,                    
   EndRowDate,                    
   UserCreateID,                    
   ClaimPaymentStatusCode,                    
   SourceModuleID,                    
   BatchCycleDate,                    
   ExtractDate)                    
  Select Distinct                    
   @intJobID, -- mapJobID                    
   @intJobRunLogID, -- mapJobRunLogID                    
   @intDirectionFlag, -- mapDirectionFlag                    
   @intSystemID, -- mapSystemID                    
   @intClientID, -- mapClientID                    
   Null, -- mapRecordType                    
   Null, -- mapActionCode                    
   Null, -- mapErrorCode                    
   Null, -- ClientGroupID                    
   Null, -- ClientKey                    
   Tmp.ClaimantCustomerID, -- SubscriberID                    
   Tmp.ClaimantCustomerID, -- MemberID                    
   C.ClaimID, -- ClaimID                    
   C.ClaimPaymentID, -- ClaimPaymentID                    
   C.PaymentStatusRecordCreateTimestamp, -- PaymentStatusRecordCreateTimestamp                    
   C.BeginRowDate, -- BeginRowDate                    
   C.EndRowDate, -- EndRowDate                    
   C.UserCreateID, -- UserCreateID                    
   C.ClaimPaymentStatusCode, -- ClaimPaymentStatusCode                    
   C.SourceModuleID, -- SourceModuleID                    
   C.BatchCycleDate, -- BatchCycleDate                    
   C.ExtractDate -- ExtractDate                    
  From basClaimPaymentStatus C                    
  Inner Join #t Tmp                    
   On C.ClaimID = Tmp.ClaimID                    
  Where C.mapJobID = @intJobID                    
                    
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                    
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                    
                    
  /*************************************************************************                                                
   Move BAS data into the DataIOClaimantInfo table                                                                
  *************************************************************************/                                                                 
                    
  Set @varLogMsg = 'Move BAS data into the DataIOClaimantInfo table'                    
                    
  Insert Into DataIOClaimantInfo (                    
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
  Select Distinct                    
   @intJobID,         --[mapJobID]                    
   @intJobRunLogID,       --[mapJobRunLogID]                    
   @intDirectionFlag,       --[mapDirectionFlag]                    
   @intSystemID,        --[mapSystemID]                    
   @intClientID,        --[mapClientID]                    
   NULL,          --[mapRecordType]                    
   NULL,          --[mapActionCode]                    
   NULL,          --[mapErrorCode]                    
   NULL,          --[ClientGroupID]                    
   NULL,          --[ClientKey]                    
   C.ClaimantCustomerID,      --[SubscriberID]                    
   C.ClaimantCustomerID,      --[MemberID]                    
   C.ClaimID,         --[ClaimID]                    
   C.BeginRowDate,        --[BeginRowDate]                    
   C.EndRowDate,        --[EndRowDate]                    
   C.UserCreateID,        --[UserCreateID]                    
   C.ClaimantCustomerID,      --[ClaimantCustomerID]                    
   C.ClaimantInsuredRelationshipTypeCode,  --[ClaimantInsuredRelationshipTypeCode]                    
   C.DisabilityEventCode,      --[DisabilityEventCode]                    
   C.OccupationRelatedCode,     --[OccupationRelatedCode]                    
   C.PrimaryDiagnosisCode,      --[PrimaryDiagnosisCode]                    
   C.SecondaryDiagnosisCode,     --[SecondaryDiagnosisCode]                    
   C.DisabilityBeginDate,      --[DisabilityBeginDate]                    
   C.ClaimResolutionExpectedDate,    --[ClaimResolutionExpectedDate]                    
   C.FirstTreatmentDate,      --[FirstTreatmentDate]                    
   C.FirstHospitalizationBeginDate,   --[FirstHospitalizationBeginDate]                    
   C.ActualMaternityDeliveryDate,    --[ActualMaternityDeliveryDate]                    
   C.DisabilityCertifyEndDate,     --[DisabilityCertifyEndDate]                    
   C.BASOccupationCode,      --[BASOccupationCode]                    
   C.JobTitleText,        --[JobTitleText]                    
   C.WorkLevelCode,  --[WorkLevelCode]                    
   C.ParttimeRTWDate,       --[ParttimeRTWDate]                    
   C.LastWorkDate,        --[LastWorkDate]                    
   C.FulltimeRTWDate,       --[FulltimeRTWDate]                    
   C.LossDate,         --[LossDate]                    
   C.EventCauseCode,       --[EventCauseCode]                    
   C.CatastrophicEventCode,     --[CatastrophicEventCode]                    
   C.StudentIndicatorCode,      --[StudentIndicatorCode]                    
   C.HandicappedIndicatorCode,     --[HandicappedIndicatorCode]                       
   C.ExtractDate        --[ExtractDate]                    
  From basClaimantInfo C        
   Inner Join #t Tmp                    
   On Tmp.ClaimID = C.ClaimID                                                                
  Where C.mapJobID = @intJobID                                                  
                    
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                    
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                    
                    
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
                     
  Inner Join #t Tmp                    
   On Tmp.ClaimID = C.ClaimID       
                      
  Inner Join basClaim CL                    
   On CL.mapJobId = C.mapJobId                    
   And C.ClaimId = Cl.ClaimId                    
  Where C.mapJobId = @intJobID                    
                    
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                    
                    
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                    
                    
 /*************************************************************************    
 Move BAS data into the DataIOPolicyDivision table    
*************************************************************************/    
    
SET  @varLogMsg = 'Move BAS data into the DataIOPolicyDivision table'    
    
INSERT INTO DataIOPolicyDivision    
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
    
  ,[PolicyDivisionKey]    
  ,[PolicyID]    
  ,[DivisionID]    
  ,[BeginRowDate]    
  ,[EndRowDate]    
  ,[DivisionEffectiveDate]    
  ,[DivisionTerminationDate]    
  ,[DivisionTerminationReportedDate]    
  ,[DivisionTerminationReasonCode]    
  ,[CompanyBlockCode]    
  ,[ServiceOfficeCode]    
  ,[SICCode]    
  ,[StatisticalLocationJurisdictionCode]    
  ,[UnumCompanyCode]    
  ,[FirstDivisionName]    
  ,[SecondDivisionName]    
  ,[DivisionName]    
  ,[DivisionBillingCityName]    
  ,[DivisionBillingJurisdictionCode]    
  ,[DivisionBillingCountryName]    
  ,[DivisionBillingPostalCode]    
  ,[DivisionTypeCode]    
  ,[DivisionBillingAdministrationCode]    
  ,[InternetBillingIdentifier]    
  ,[CollectionsCode]    
  ,[SentToCollectionsDate]    
  ,[BillsPerYear]    
  ,[PayrollBasisCode]    
  ,[DividendOptionCode]    
  ,[UnumBuyoutCode]    
  ,[IndividualDisabilityLTDPackageCode]    
  ,[IndividualDisabilityLTDSalesCode]    
  ,[ServiceUnitCode]    
  ,[CustomerServiceRequestorCode]    
  ,[ClaimOfficeCode]    
  ,[FirstInsuranceSubtypeCode]    
  ,[SecondInsuranceSubtypeCode]    
  ,[CountrySegmentCode]    
  ,[BlueCollarPercent]    
  ,[GracePeriodQuantity]    
  ,[DivisionRowSourceName]    
  ,[AuditKey]    
)    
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
      
  ,P.PolicyDivisionKey     -- [PolicyDivisionKey]    
  ,P.PolicyID        -- [PolicyID]    
  ,P.DivisionID       -- [DivisionID]    
  ,P.BeginRowDate       -- [BeginRowDate]    
  ,P.EndRowDate       -- [EndRowDate]    
  ,P.DivisionEffectiveDate    -- [DivisionEffectiveDate]    
  ,P.DivisionTerminationDate    -- [DivisionTerminationDate]    
  ,P.DivisionTerminationReportedDate  -- [DivisionTerminationReportedDate]    
  ,P.DivisionTerminationReasonCode  -- [DivisionTerminationReasonCode]    
  ,P.CompanyBlockCode      -- [CompanyBlockCode]    
  ,P.ServiceOfficeCode     -- [ServiceOfficeCode]    
  ,P.SICCode        -- [SICCode]    
  ,P.StatisticalLocationJurisdictionCode -- [StatisticalLocationJurisdictionCode]    
  ,P.UnumCompanyCode      -- [UnumCompanyCode]    
  ,P.FirstDivisionName     -- [FirstDivisionName]    
  ,P.SecondDivisionName     -- [SecondDivisionName]    
  ,P.DivisionName       -- [DivisionName]    
  ,P.DivisionBillingCityName    -- [DivisionBillingCityName]    
  ,P.DivisionBillingJurisdictionCode  -- [DivisionBillingJurisdictionCode]    
  ,P.DivisionBillingCountryName   -- [DivisionBillingCountryName]    
  ,P.DivisionBillingPostalCode   -- [DivisionBillingPostalCode]    
  ,P.DivisionTypeCode      -- [DivisionTypeCode]    
  ,P.DivisionBillingAdministrationCode -- [DivisionBillingAdministrationCode]    
  ,P.InternetBillingIdentifier   -- [InternetBillingIdentifier]    
  ,P.CollectionsCode      -- [CollectionsCode]    
  ,P.SentToCollectionsDate    -- [SentToCollectionsDate]    
  ,P.BillsPerYear       -- [BillsPerYear]    
  ,P.PayrollBasisCode      -- [PayrollBasisCode]    
  ,P.DividendOptionCode     -- [DividendOptionCode]    
  ,P.UnumBuyoutCode      -- [UnumBuyoutCode]    
  ,P.IndividualDisabilityLTDPackageCode -- [IndividualDisabilityLTDPackageCode]    
  ,P.IndividualDisabilityLTDSalesCode  -- [IndividualDisabilityLTDSalesCode]    
  ,P.ServiceUnitCode      -- [ServiceUnitCode]    
  ,P.CustomerServiceRequestorCode   -- [CustomerServiceRequestorCode]    
  ,P.ClaimOfficeCode      -- [ClaimOfficeCode]    
  ,P.FirstInsuranceSubtypeCode   -- [FirstInsuranceSubtypeCode]    
  ,P.SecondInsuranceSubtypeCode   -- [SecondInsuranceSubtypeCode]    
  ,P.CountrySegmentCode     -- [CountrySegmentCode]    
  ,P.BlueCollarPercent     -- [BlueCollarPercent]    
  ,P.GracePeriodQuantity     -- [GracePeriodQuantity]    
  ,P.DivisionRowSourceName    -- [DivisionRowSourceName]    
  ,P.AuditKey        -- [AuditKey]    
FROM edmPolicyDivision P    
 INNER JOIN DataIOIndividualAgreement IA    
  ON P.PolicyID = IA.PolicyID    
  AND P.DivisionID = IA.DivisionID    
  AND P.mapJobID = IA.mapJobID    
WHERE P.mapJobID = @intJobID    
    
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
                     
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                 
                  
  /*************************************************************************                      
   Move BAS data Into the DataIOLTDClaimCoverage table                      
  *************************************************************************/                       
                      
  Set @varLogMsg = 'Move BAS data Into the DataIOLTDClaimCoverage table'                    
                    
  Insert Into DataIOLTDClaimCoverage (                    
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
   RetirementPriorYearContributionAmount,                    
   EmployeeAlterTaxContributionPercent,                    
   EmployeeAlterTaxOverrideCode,                    
   PlanEliminationQuantity,                    
   PlanEliminationModeCode,                    
   PlanEliminationPeriodEndDate,                    
   PlanDefinitionDisabilityTransitionDate,                    
   PlanMaximumDurationQuantity,                    
   PlanMaximumDurationModeCode,                    
   PlanMaximumDurationDate,                    
   DurationBasisCode,                    
   MonthEndAdjustmentCode,                    
   InterimPlanDurationDate,                    
   PlanBasicBenefitAmount,                    
   PlanMinimumBenefitAmount,                    
   PlanPensionBenefitAmount,                    
   RiderTypeCode,                    
   UserMaximumDurationModeCode,                    
   UserEliminationDayQuantity,                    
   UserEliminationPeriodEndDate,                    
   UserDefinitionDisabilityTransitionDate,                    
   UserMaximumDurationQuantity,                    
   UserMaximumDurationDayQuantity,                 
   UserMaximumDurationDate,                    
   CGFSBenefitPercent,                    
   WorkWeekQuantity,                    
   MonthlyBasisCode,                    
   ClaimPayFrequencyCode,                    
   PlanDurationRemainderQuantity,                    
   PlanDurationRemainderModeCode,                    
   ExtractDate)                    
  Select Distinct                    
   @intJobID,           -- mapJobID                    
   @intJobRunLogID,     -- mapJobRunLogID                    
   @intDirectionFlag,         -- mapDirectionFlag                    
   @intSystemID,          -- mapSystemID                    
   @intClientID,          -- mapClientID                    
   Null,            -- mapRecordType                    
   Null,            -- mapActionCode                    
   Null,            -- mapErrorCode                    
   Null,            -- ClientGroupID                    
   Null,            -- ClientKey                    
   C.ClaimantCustomerID,        -- SubscriberID                    
   C.ClaimantCustomerID,        -- MemberID                    
   C.ClaimID,           -- ClaimID                    
   C.BeginRowDate,          -- BeginRowDate                    
   C.EndRowDate,          -- EndRowDate                    
   C.RowCreateDate,         -- RowCreateDate                    
   C.UserCreateID,          -- UserCreateID                    
   C.UserUpdateID,          -- UserUpdateID                    
   C.InvalidReasonCode,        -- InvalidReasonCode                    
   C.ClaimantCustomerID,        -- ClaimantCustomerID                    
   C.PlanEarningsAmount,        -- PlanEarningsAmount                    
   C.EarningsFrequencyModeCode,      -- EarningsFrequencyModeCode                    
   C.RetirementPriorYearContributionAmount,   -- RetirementPriorYearContributionAmount                    
   C.EmployeeAlterTaxContributionPercent,    -- EmployeeAlterTaxContributionPercent                    
   C.EmployeeAlterTaxOverrideCode,      -- EmployeeAlterTaxOverrideCode                    
   C.PlanEliminationQuantity,       -- PlanEliminationQuantity                    
   C.PlanEliminationModeCode,       -- PlanEliminationModeCode                    
   C.PlanEliminationPeriodEndDate,      -- PlanEliminationPeriodEndDate                
   C.PlanDefinitionDisabilityTransitionDate,   -- PlanDefinitionDisabilityTransitionDate                    
   C.PlanMaximumDurationQuantity,      -- PlanMaximumDurationQuantity                    
   C.PlanMaximumDurationModeCode,      -- PlanMaximumDurationModeCode                    
   C.PlanMaximumDurationDate,       -- PlanMaximumDurationDate                    
   C.DurationBasisCode,        -- DurationBasisCode                    
   C.MonthEndAdjustmentCode,       -- MonthEndAdjustmentCode                    
   C.InterimPlanDurationDate,       -- InterimPlanDurationDate                    
   C.PlanBasicBenefitAmount,       -- PlanBasicBenefitAmount                    
   C.PlanMinimumBenefitAmount,       -- PlanMinimumBenefitAmount                    
   C.PlanPensionBenefitAmount,       -- PlanPensionBenefitAmount                    
   C.RiderTypeCode,         -- RiderTypeCode                    
   C.UserMaximumDurationModeCode,      -- UserMaximumDurationModeCode                    
   C.UserEliminationDayQuantity,      -- UserEliminationDayQuantity                    
   C.UserEliminationPeriodEndDate,      -- UserEliminationPeriodEndDate                    
   C.UserDefinitionDisabilityTransitionDate,   -- UserDefinitionDisabilityTransitionDate                    
   C.UserMaximumDurationQuantity,      -- UserMaximumDurationQuantity                    
   C.UserMaximumDurationDayQuantity,     -- UserMaximumDurationDayQuantity                    
   C.UserMaximumDurationDate,       -- UserMaximumDurationDate                    
   C.CGFSBenefitPercent,        -- CGFSBenefitPercent                    
   C.WorkWeekQuantity,         -- WorkWeekQuantity                    
   C.MonthlyBasisCode,         -- MonthlyBasisCode                    
   C.ClaimPayFrequencyCode,       -- ClaimPayFrequencyCode                    
   C.PlanDurationRemainderQuantity,     -- PlanDurationRemainderQuantity                    
   C.PlanDurationRemainderModeCode,     -- PlanDurationRemainderModeCode                    
   C.ExtractDate          -- ExtractDate                    
  From basLTDClaimCoverage C        
         
   Inner Join #t Tmp                    
   On Tmp.ClaimID = C.ClaimID       
                     
  Where C.mapJobId = @intJobID                    
                    
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                    
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                    
                    
  Drop Table #t                    
                       
  Return                    
                    
 End Try                    
                    
 Begin Catch                    
  --Get the SP Name                    
  SELECT @varSPName = OBJECT_NAME(@@PROCID)                    
                    
  --This will Raise the Error with the SP Name :: Error Message Set Above                    
  Set @varMessage = @varSPName + ' :: ' + ERROR_MESSAGE()                    
                    
  /*************************************************************************                    
   Log Error And Conclude Job Logging to mapDataProcessorMonitor                    
  *************************************************************************/                    
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                    
                    
  RaisError(@varMessage, 16, 1)                    
 End Catch                    
End 

go
dba.stagetodbo
go
