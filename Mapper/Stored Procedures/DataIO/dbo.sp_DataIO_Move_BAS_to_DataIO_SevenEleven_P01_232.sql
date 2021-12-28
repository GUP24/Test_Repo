create procedure stage.sp_DataIO_Move_BAS_to_DataIO_SevenEleven_P01_232    
       (      
        @intClientID  int,      
        @intJobID    int,      
        @intSystemID  int,      
        @intDirectionFlag int      
       )      
      
      
AS      
      
      
/******************************************************************      
Purpose : This Proc will populate the DataIO table(s) for the    
   SevenEleven P01    
        
Table(s): DataIOClaim    
   DataIOSTDClaimCoverage    
   DataIOClaimantInfo    
   DataIOClaimStatus          
   DataIOMember     
   DataIOInsuredClaimInfo      
           
Inputs  :   mapClientID      
   mapJobID      
   mapSystemID      
   mapJobRunLogID      
   mapDirectionFlag      
        
Returns :   None      
      
Authors : Jeremy Gannaway   02/11/2010      
      
History:  P Killalea 02/23/2015  
   Added table basIndividualPlan    
      
Notes:      
      
*******************************************************************/      
      
DECLARE @intError   int      
DECLARE @varMessage   varchar(2000)      
DECLARE @varSPName   varchar(100)      
DECLARE @varLogMsg   varchar(255)    
    
DECLARE @intJobRunLogID  int    
DECLARE @vcRegValue   varchar(255)    
DECLARE @PayPeriodEndDate datetime    
    
    SET  @varSPName = object_name(@@procid)   
    
/******************************************************************    
  Get JobRunLogID    
*******************************************************************/    
    
SET @varLogMsg = 'Get JobRunLogID'    
    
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
  Get BASPeriodEndOffset    
*******************************************************************/    
    
SET @varLogMsg = 'Get BASPeriodEndOffset'    
SET @vcRegValue = NULL    
    
EXEC sp_mapGetDBRegValue @intClientID,     
       @intJobID,     
       'BASPeriodEndOffset',    
       @vcRegValue OUTPUT    
    
IF (ISNUMERIC(@vcRegValue) = 1)    
BEGIN    
 SET @PayPeriodEndDate = DATEADD(dd, CONVERT(INT, @vcRegValue), CURRENT_TIMESTAMP)    
END     
ELSE    
BEGIN    
 SET @PayPeriodEndDate = CURRENT_TIMESTAMP    
END          
    
--SET @PayPeriodEndDate = CONVERT(DATETIME, CONVERT(VARCHAR(10), @PayPeriodEndDate, 120))    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
    
IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
  GOTO ERRORHANDLER      
 END     
    
     
/*************************************************************************    
 Create Temp Table with ClaimIDs and ClaimantCustomerIDs    
*************************************************************************/     
    
SET @varLogMsg = 'Create Temp Table with ClaimIDs and ClaimantCustomerIDs'    
    
SELECT DISTINCT CI.ClaimantCustomerID, C.ClaimID INTO #t    
FROM basClaim_232 C    
 INNER JOIN basClaimStatus_232 CS    
  ON C.ClaimID = CS.ClaimID    
  AND C.mapJobID = CS.mapJobID    
 INNER JOIN basClaimantInfo_232 CI    
  ON C.ClaimID = CI.ClaimID    
  AND C.mapJobID = CI.mapJobID    
 INNER JOIN carOCIBASClaimStatusMapping M    
  ON M.BASEventCode = CS.ClaimStatusEventCode    
  AND M.BASTypeCode = CS.ClaimStatusTypeCode    
  AND M.BASReasonCode = CS.ClaimStatusReasonCode     
WHERE C.mapJobID = @intJobID    
 AND (CI.DisabilityCertifyEndDate IS NULL    
   OR    
   DATEDIFF(dd, CI.DisabilityCertifyEndDate, @PayPeriodEndDate) <= 180)    
 AND CS.ClaimStatusEventCode NOT IN ('NT')    
 AND CS.ClaimStatusTypeCode NOT IN ('DECPEN','DENIAL')    
 AND M.OCIStatusReason NOT IN ('Marked Up In Error')    
 AND @PayPeriodEndDate BETWEEN C.BeginRowDate AND C.EndRowDate    
 AND @PayPeriodEndDate BETWEEN CS.BeginRowDate AND CS.EndRowDate    
 AND @PayPeriodEndDate BETWEEN CI.BeginRowDate AND CI.EndRowDate    
     
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
    
IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
  GOTO ERRORHANDLER      
 END      
     
/*************************************************************************    
 Move BAS data into the DataIOMember table    
*************************************************************************/     
      
SET  @varLogMsg = 'Move BAS data into the DataIOMember_232 table'      
      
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
  ,[BirthDate]    
  ,[DeathDate]    
  ,[GenderCode]    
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
  ,[County])    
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
  ,TaxPayer.TaxPayerID     -- [SSN]    
  ,Individual.BirthDate     -- [BirthDate]    
  ,Individual.DeathDate     -- [DeathDate]       
  ,Individual.GenderCode     -- [GenderCode]    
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
FROM #t Tmp    
 INNER JOIN basTaxPayerID_232 TaxPayer    
  ON Tmp.ClaimantCustomerID = TaxPayer.CustomerID    
 INNER JOIN basIndividual_232 Individual    
  ON Tmp.ClaimantCustomerID = Individual.CustomerID      
 INNER JOIN basIndividualName_232 IName    
  ON Tmp.ClaimantCustomerID = IName.CustomerID     
 INNER JOIN basIndividualAddress_232 IAddress    
  ON Tmp.ClaimantCustomerID = IAddress.CustomerID     
WHERE IAddress.LocationStatusCode = 'PMN'    
 AND Individual.mapJobID = @intJobID    
 AND IName.mapJobID = @intJobID    
 AND IAddress.mapJobID = @intJobID    
 AND TaxPayer.mapJobID = @intJobID    
 AND @PayPeriodEndDate BETWEEN Individual.BeginRowDate AND Individual.EndRowDate    
 AND @PayPeriodEndDate BETWEEN IName.BeginRowDate AND IName.EndRowDate    
 AND @PayPeriodEndDate BETWEEN IAddress.BeginRowDate AND IAddress.EndRowDate    
 AND @PayPeriodEndDate BETWEEN TaxPayer.BeginRowDate AND TaxPayer.EndRowDate    
/*    
 AND Individual.EndRowDate IN (     
     (SELECT MAX(EndRowDate)    
      FROM basIndividual     
      WHERE mapJobID = @intJobID    
      AND CustomerID = Individual.CustomerID))   
 AND IName.EndRowDate IN (     
     (SELECT MAX(EndRowDate)    
      FROM basIndividualName    
      WHERE mapJobID = @intJobID    
      AND CustomerID = IName.CustomerID))    
 AND IAddress.EndRowDate IN (     
     (SELECT MAX(EndRowDate)    
      FROM basIndividualAddress    
      WHERE mapJobID = @intJobID    
      AND CustomerID = IAddress.CustomerID))    
 AND TaxPayer.EndRowDate IN (     
     (SELECT MAX(EndRowDate)    
      FROM basTaxPayerID    
      WHERE mapJobID = @intJobID    
      AND CustomerID = TaxPayer.CustomerID))    
*/          
     
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
    
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END    
    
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
  ,C.ExtractDate       -- [ExtractDate]    
  ,C.NavilinkIndicatorCode             -- [NavilinkIndicatorCode]    
  ,C.InsuringEntityCode                -- [InsuringEntityCode]    
  ,C.CCPPlatformIndicatorCode          -- [CCPPlatformIndicatorCode]    
FROM basClaim_232 C    
 INNER JOIN #t Tmp    
  ON Tmp.ClaimID = C.ClaimID    
WHERE C.mapJobId = @intJobID    
 AND @PayPeriodEndDate BETWEEN C.BeginRowDate AND C.EndRowDate    
     
/*    
 AND C.EndRowDate IN (     
     (SELECT MAX(EndRowDate)    
      FROM basClaim    
      WHERE mapJobID = @intJobID    
      AND ClaimID = C.ClaimID))     
*/          
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
    
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END    
     
/*************************************************************************    
 Move BAS data into the DataIOClaimStatus table    
*************************************************************************/     
    
SET  @varLogMsg = 'Move BAS data into the DataIOClaimStatus_232 table'    
    
INSERT INTO DataIOClaimStatus_232    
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
  ,C.UserGroupID                       -- [UserGroupID]    
  ,C.ClaimStatusEventCode              -- [ClaimStatusEventCode]    
  ,C.ClaimStatusTypeCode               -- [ClaimStatusTypeCode]    
  ,C.ClaimStatusReasonCode             -- [ClaimStatusReasonCode]    
  ,C.ClaimStatusEffectiveDate          -- [ClaimStatusEffectiveDate]    
  ,C.ExtractDate                       -- [ExtractDate]    
FROM basClaimStatus_232 C    
 INNER JOIN #t Tmp    
  ON C.ClaimID = Tmp.ClaimID    
WHERE C.mapJobId = @intJobID    
 AND @PayPeriodEndDate BETWEEN C.BeginRowDate AND C.EndRowDate    
     
/*    
 AND C.EndRowDate IN (     
     (SELECT MAX(EndRowDate)    
      FROM basClaimStatus    
      WHERE mapJobID = @intJobID    
      AND ClaimID = C.ClaimID))     
*/    
    
--Mark ReOpen Statuses          
UPDATE CS    
SET mapActionCode = 'R'    
FROM DataIOClaimStatus_232 CS    
 INNER JOIN basClaimStatus_232 C    
  ON CS.ClaimID = C.ClaimID    
  AND CS.mapJobID = C.mapJobID    
WHERE CS.mapJobID = @intJobID    
 AND C.ClaimStatusEventCode IN ('OP')    
 AND C.ClaimStatusTypeCode IN ('PAYINP')    
 AND C.ClaimStatusReasonCode IN ('REOPNI','LIABAC')    
 AND C.ExtractDate > DATEADD(dd, -4, @PayPeriodEndDate)    
 AND C.RowCreateDate >= (     
     (SELECT MAX(EndRowDate)    
      FROM basClaimStatus_232    
      WHERE mapJobID = @intJobID    
      AND ClaimID = C.ClaimID    
      AND ClaimStatusEventCode IN ('CL')))     
          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
    
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END    
    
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
 AND @PayPeriodEndDate BETWEEN C.BeginRowDate AND C.EndRowDate    
     
/*    
 AND C.EndRowDate IN (     
     (SELECT MAX(EndRowDate)    
      FROM basClaimantInfo    
      WHERE mapJobID = @intJobID    
      AND ClaimID = C.ClaimID))    
*/    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
    
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END    
    
/*************************************************************************    
 Move BAS data into the DataIOInsuredClaimInfo table    
*************************************************************************/     
    
SET  @varLogMsg = 'Move BAS data into the DataIOInsuredClaimInfo_232 table'    
    
INSERT INTO DataIOInsuredClaimInfo_232    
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
FROM basInsuredClaimInfo_232 I    
 INNER JOIN #t Tmp    
  ON I.ClaimID = Tmp.ClaimID      
WHERE I.mapJobId = @intJobID    
 AND @PayPeriodEndDate BETWEEN I.BeginRowDate AND I.EndRowDate    
     
/*    
 AND I.EndRowDate IN (     
     (SELECT MAX(EndRowDate)    
      FROM basInsuredClaimInfo    
      WHERE mapJobID = @intJobID    
      AND ClaimID = I.ClaimID))    
*/    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
    
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END    
     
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
  ,C.MonthlyBasisCode                  -- [MonthlyBasisCode]    
  ,C.ClaimPayFrequencyCode             -- [ClaimPayFrequencyCode]    
  ,C.ExtractDate                       -- [ExtractDate]    
FROM basSTDClaimCoverage_232 C    
 INNER JOIN #t Tmp    
  ON C.ClaimID = Tmp.ClaimID    
WHERE C.mapJobId = @intJobID     
 AND @PayPeriodEndDate BETWEEN C.BeginRowDate AND C.EndRowDate    
   
/*************************************************************************    
 Move BAS data into the DataIOIndividualPlan table    
*************************************************************************/     
    
SET  @varLogMsg = 'Move BAS data into the DataIOIndividualPlan_232 table'    
    
INSERT INTO DataIOIndividualPlan_232    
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
  ,t.ClaimantCustomerID     -- [SubscriberID]    
  ,t.ClaimantCustomerID     -- [MemberID]    
      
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
  ,I.PlanLevelCode           -- [PlanLevelCode]    
  ,I.UserCreateID                      -- [UserCreateID]    
  ,I.UserUpdateID                      -- [UserUpdateID]    
  ,I.InvalidReasonCode                 -- [InvalidReasonCode]    
  ,I.ExtractDate                       -- [ExtractDate]     
FROM basIndividualPlan_232 I    
 INNER JOIN #t t    
  ON I.ClaimID = t.ClaimID     
WHERE I.mapJobID = @intJobID     
     
/*     
AND C.EndRowDate IN (     
     (SELECT MAX(EndRowDate)    
      FROM basSTDClaimCoverage    
      WHERE mapJobID = @intJobID    
      AND ClaimID = C.ClaimID))    
*/    
    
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
