create procedure stage.sp_DataIO_Move_BAS_to_DataIO_Adient_P01    
(      
 @intClientID  int,      
 @intJobID    int,      
 @intSystemID  int,      
 @intDirectionFlag int      
)    
      
AS      
      
/******************************************************************      
Purpose : This Proc will populate the BAS DataIO table(s) for the    
   JCI P01    
      
Table(s):  
 DataIOMember  
 DataIOClaimPayment  
 DataIOClaimPaymentDetail  
 DataIOInsuredClaimInfo  
 DataIOIndividualAgreement  
 dwMapRecord8  
           
Inputs  :   mapClientID      
   mapJobID      
   mapSystemID      
   mapJobRunLogID      
   mapDirectionFlag      
        
Returns :   None      
      
Authors : Larry Huse 2/12/2020      
      
History : 
     
Notes:      
      
*******************************************************************/      
      
DECLARE @intError   int      
DECLARE @varMessage   varchar(2000)      
DECLARE @varSPName   varchar(100)      
DECLARE @varLogMsg   varchar(255)    
    
DECLARE @intJobRunLogID  int    
DECLARE @vcRegValue   varchar(255)    
    
DECLARE @dtRunDate    datetime    
DECLARE @ReportingEndDate  datetime    
DECLARE @ReportingStartDate  datetime    
DECLARE @PayPeriodEndDate  datetime    
    
/******************************************************************    
  Get JobRunLogID    
*******************************************************************/    
    
SET  @varSPName = object_name(@@PROCID)      
    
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
  Set Run Date    
*******************************************************************/    
SET @varLogMsg = 'Set Run Date'    
    
EXEC sp_mapGetDBRegValue @intClientID,    
    @intJobID,    
    'JobRunDate',    
    @vcRegValue OUTPUT    
    
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)    
BEGIN    
 SET @dtRunDate = GETDATE()    
END    
ELSE    
BEGIN    
 SET @dtRunDate = CONVERT(DATETIME, @vcRegValue)    
END    
    
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @dtRunDate, 120)    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
    
IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
  GOTO ERRORHANDLER      
 END     
    
/******************************************************************    
  Set Reporting Period Dates    
*******************************************************************/    
SET @varLogMsg = 'Set Reporting Period Dates'    
      
SET @ReportingEndDate = CONVERT(DATETIME, CONVERT(DATE, @dtRunDate)) + '23:59:59.997'    
SET @ReportingEndDate = DATEADD(DAY, -1, @ReportingEndDate)    

 SET @ReportingStartDate = DATEADD(DAY,-7, CONVERT(DATE, @dtRunDate))    
    
--EXEC sp_mapGetDBRegValue @intClientID,     
--  @intJobID,     
--  'LastRunDate',     
--  @vcRegValue Output     
      
--IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)     
--BEGIN    
-- SET @ReportingStartDate = DATEADD(DAY,-7, CONVERT(DATE, @dtRunDate))    
--END    
--ELSE    
--BEGIN    
-- SET @ReportingStartDate = CONVERT(DATE, @vcRegValue)    
--END    
    
--If current rundate is Monday, then use prior Saturday    
--Else use next Saturday    
SET @PayPeriodEndDate =      
 CASE     
  WHEN DATENAME(WEEKDAY, @dtRunDate) = 'Monday'     
  THEN DATEADD(DAY, 5, (DATEADD(WEEK, DATEDIFF(WEEK, 0, @dtRunDate) - 1,0)))    
  ELSE DATEADD(WEEK, 1, DATEADD(DAY, 5, (DATEADD(WEEK, DATEDIFF(WEEK, 0, @dtRunDate) - 1,0))))    
 END    
    
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @ReportingStartDate, 120) + ' - ' + CONVERT(VARCHAR, @ReportingEndDate, 120)    
    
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
    
SELECT DISTINCT CI.ClaimantCustomerID, C.ClaimID, C.ClaimPaymentID INTO #t    
FROM basClaimPayment C    
 INNER JOIN basClaimantInfo CI    
  ON C.ClaimID = CI.ClaimID    
  AND C.mapJobID = CI.mapJobID    
WHERE C.mapJobID = @intJobID    
 AND C.ExtractDate >= @ReportingStartDate    
 AND C.ExtractDate <= @ReportingEndDate    
 AND NOT (C.ClaimPaymentAmount = 0)    
 AND NOT (C.ClaimPaymentAmount IS NULL)    
     
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
    
IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
  GOTO ERRORHANDLER      
 END     
     
/*************************************************************************    
 Move BAS data into the DataIOMember Table    
*************************************************************************/     
    
SET @varLogMsg = 'Move BAS data into the DataIOMember table'      
    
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
      
  ,[SSN])    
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
      
  ,C.TaxPayerID       -- [SSN]    
FROM basTaxPayerID C    
 INNER JOIN #t t    
  ON C.CustomerID = t.ClaimantCustomerID    
WHERE C.mapJobID = @intJobID    
    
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
  ,t.ClaimantCustomerID     -- [SubscriberID]    
  ,t.ClaimantCustomerID     -- [MemberID]     
      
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
 INNER JOIN #t t    
  ON C.ClaimID = t.ClaimID    
  AND C.ClaimPaymentID = t.ClaimPaymentID    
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
    
SET  @varLogMsg = 'Move BAS data into the DataIOClaimPaymentDetail table'      
    
INSERT INTO DataIOClaimPaymentDetail    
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
      
  ,C.ClaimID                           -- [ClaimID]    
  ,C.ClaimPaymentID                    -- [ClaimPaymentID]    
  ,C.BeginRowDate                      -- [BeginRowDate]    
  ,C.EndRowDate                        -- [EndRowDate]    
  ,C.ComponentCode                     -- [ComponentCode]    
  ,C.BeginDate                         -- [BeginDate]    
  ,C.SecondaryJurisdictionCode         -- [SecondaryJurisdictionCode]    
  ,C.SecondaryJurisdictionTypeCode     -- [SecondaryJurisdictionTypeCode]    
  ,C.EndDate                           -- [EndDate]    
  ,C.ComponentAmount                   -- [ComponentAmount]    
  ,C.AdvisetoPayServiceBenefitPercent  -- [AdvisetoPayServiceBenefitPercent]    
  ,C.EOBTextID                         -- [EOBTextID]    
  ,C.ExtractDate                       -- [ExtractDate]    
FROM basClaimPaymentDetail C    
 INNER JOIN #t t    
  ON C.ClaimID = t.ClaimID    
  AND C.ClaimPaymentID = t.ClaimPaymentID    
WHERE C.mapJobID = @intJobID    
     
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
    
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END    
    
/*************************************************************************       
 Move BAS data Into the DataIOInsuredClaimInfo table       
*************************************************************************/       
       
Set @varLogMsg = 'Move BAS data Into the DataIOInsuredClaimInfo table'       
       
Insert Into DataIOInsuredClaimInfo     
   (mapJobID,      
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
 @intJobID,    -- mapJobID       
 @intJobRunLogID,  -- mapJobRunLogID       
 @intDirectionFlag,  -- mapDirectionFlag       
 @intSystemID,   -- mapSystemID       
 @intClientID,   -- mapClientID       
 Null,     -- mapRecordType       
 Null,     -- mapActionCode       
 Null,     -- mapErrorCode       
 Null,     -- ClientGroupID       
 Null,     -- ClientKey       
 T.ClaimantCustomerID, -- SubscriberID       
 T.ClaimantCustomerID, -- MemberID       
 I.ClaimID,  -- ClaimID       
 I.BeginRowDate,   -- BeginRowDate       
 I.EndRowDate,   -- EndRowDate       
 I.EmployeeCustomerID, -- EmployeeCustomerID       
 I.EmployeeHireDate,  -- EmployeeHireDate       
 I.RetireeIndicatorCode, -- RetireeIndicatorCode       
 I.EmployeeID,   -- EmployeeID       
 I.RowCreateDate,  -- RowCreateDate       
 I.UserCreateID,   -- UserCreateID       
 I.UserUpdateID,   -- UserUpdateID       
 I.ExtractDate   -- ExtractDate       
From basInsuredClaimInfo I       
 INNER JOIN #t t    
  ON I.ClaimID = t.ClaimID     
Where I.mapJobId = @intJobID       
    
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
 I.ClaimantCustomerID,       -- SubscriberID,     
 I.ClaimantCustomerID,       -- MemberID,     
 I.ClaimID,       -- ClaimID,     
 I.BeginRowDate,       -- BeginRowDate,     
 I.EndRowDate,       -- EndRowDate,     
 I.RowCreateDate,       -- RowCreateDate,     
 I.AdministrationAreaCode,       -- AdministrationAreaCode,     
 I.UserCreateID,       -- UserCreateID,     
 I.UserUpdateID,       -- UserUpdateID,     
 I.InvalidReasonCode,       -- InvalidReasonCode,     
 I.ClaimantCustomerID,       -- ClaimantCustomerID,     
 I.IndividualCoverageSelectionDate,       -- IndividualCoverageSelectionDate,     
 I.PolicyAutomatedSystemCode,       -- PolicyAutomatedSystemCode,     
 I.CoverageAutomatedSystemCode,       -- CoverageAutomatedSystemCode,     
 I.IndividualCoverageEffectiveDate,       -- IndividualCoverageEffectiveDate,     
 I.PolicyID,       -- PolicyID,     
 I.DivisionID,       -- DivisionID,     
 I.TemporaryInsuranceIndicatorCode,       -- TemporaryInsuranceIndicatorCode,     
 I.AntiSelectionIndicatorCode,       -- AntiSelectionIndicatorCode,     
 I.IndividualCoverageTerminationDate,       -- IndividualCoverageTerminationDate,     
 I.ReportLocationCustomerID,       -- ReportLocationCustomerID,     
 I.ReportLocationInternalSequenceID,       -- ReportLocationInternalSequenceID,     
 I.ReportGroupID,       -- ReportGroupID,     
 I.PayGroupID,       -- PayGroupID,     
 I.CCPBillControlIdentifier,       -- CCPBillControlIdentifier,     
 I.CCPSectionNumberIdentifier,       -- CCPSectionNumberIdentifier,     
 I.CCPIndividualAgreementIdentifier,       -- CCPIndividualAgreementIdentifier,     
 I.CCPPortabilityIndicator,       -- CCPPortabilityIndicator,     
 I.D_RNS,       -- D_RNS,     
 I.ExtractDate       -- ExtractDate,     
From basIndividualAgreement I     
Inner Join #t Tmp     
 On I.ClaimID = Tmp.ClaimID     
 And I.ClaimantCustomerID = Tmp.ClaimantCustomerID     
Where I.mapJobId = @intJobID     
    
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))    
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
     
 /*************************************************************************     
  Move Record 8 data into the dwMapRecord8 table     
 *************************************************************************/     
      
 Set @varLogMsg = 'Move BAS data into the dwMapRecord8 table'     
      
 Insert Into dwMapRecord8 (     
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
  TaxpayerIdentifier)    
 Select Distinct    
  AH.mapDataChangeDate,     
  @intJobID,     
  AH.mapJobRunLogID,     
  1,     
  AH.mapSystemID,     
  AH.mapClientID,     
  AH.mapRecordType,     
  NULL,     
  NULL,     
  AH.CustomerNumber,     
  AH.EmployeeId,     
  AH.EmployeeTaxpayerId    
 From ArchiveDataIOTCSDemoHistory AH     
 Where AH.mapArchiveIsCurrent = 1     
  And AH.mapClientID = (Select mapEmployersId From mapJobs mj Where mj.mapJobsID = @intJobID)    
    
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))    
    
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
    

 
 /************************************************************************* 
 Move BAS data into the DataIOTCSDemo table 
*************************************************************************/ 
 
SET  @varLogMsg = 'Move BAS data into the DataIOTCSDemo table' 
 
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
FROM tcsIndividualInfo I 
 INNER JOIN basTaxPayerID T 
  ON I.mapJobID = T.mapJobID 
  AND I.TaxpayerID = REPLACE(T.TaxpayerID, '-', '') 
WHERE I.mapJobID = @intJobID 
AND I.WarehouseActionCode <> 'D' 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))    
  
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 


DROP TABLE #t    
      
    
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
