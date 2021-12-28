CREATE PROCEDURE stage.sp_DataIO_Move_BAS_to_DataIO_UNUM_STD
	   (
		@intClientID  int,
		@intJobID	int,
		@intSystemID  int,
		@intDirectionFlag int
	   )
AS Begin		

/******************************************************************
Purpose : This Proc will populate the DataIO table(s) with BAS data
   for Job Id 1596.

Table(s): DataIOMember
   DataIOMember	  
   DataIOClaimantInfo
   DataIOClaimPayment
   DataIOComponenePayee
   DataIOSTDClaimCoverage
   DataIOComponentPayeeHst

Inputs  : mapClientID
   mapJobID
   mapSystemID
   mapDirectionFlag

Returns : None

Authors : P Killalea   29/Jul/11

History :	P Killalea   21/Nov/11
					-Removed logic for lookup table on period begin and end dates. Now takes rundate -1.   
			Sean Macklin	15-May-2012
					-Store and use previous end date to allow for changes to schedule due to Stat holidays.
Notes :

*******************************************************************/

DECLARE @intError   int
DECLARE @varMessage   varchar(2000)
DECLARE @varSPName   varchar(100)
DECLARE @varLogMsg   varchar(255)
DECLARE @varDWGroupID  varchar(20)
DECLARE @varClientGroupID varchar(20)

DECLARE @intJobRunLogID  int
DECLARE @vcRegValue   varchar(255)

DECLARE @dteCurrentDate DATETIME
DECLARE @dtePayrollBeginDate DATETIME
DECLARE @dtePayrollEndDate DATETIME
DECLARE @dteRunDate DATETIME

SET  @varSPName = (SELECT object_name(@@procid))

SET DATEFORMAT MDY

BEGIN TRY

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
 SET @dteRunDate = GetDate()
END
ELSE
BEGIN
 SET @dteRunDate = CONVERT(datetime, @vcRegValue)
END

SET @vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/******************************************************************
  Get Pay Periods
*******************************************************************/

SET @varLogMsg = 'Get Pay Period Dates'
		
SET @dtePayrollEndDate = DATEADD(DAY,-1,@dteRunDate)

Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'LastRunDate', @vcRegValue Output 
If (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 
Begin
	SET @dtePayrollBeginDate = DATEADD(DAY,-13,@dteRunDate)
End
Else
Begin
	Set @dtePayrollBeginDate = CONVERT(datetime, @vcRegValue) + '23:59:59.000'
End

Set @vcRegValue = NULL 
		
SET @dtePayrollEndDate = @dtePayrollEndDate + '23:59:59.000'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
                            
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
SELECT DISTINCT @intJobID  -- [mapJobID]
 ,@intJobRunLogID  -- [mapJobRunLogID]
 ,@intDirectionFlag -- [mapDirectionFlag]
 ,@intSystemID   -- [mapSystemID]
 ,@intClientID   -- [mapClientID]
 ,'ME'	   -- [mapRecordType]
 ,NULL	   -- [mapActionCode]
 ,NULL	   -- [mapErrorCode]
 ,NULL	   -- [ClientGroupID]
 ,NULL	   -- [ClientKey]
 ,Individual.CustomerID-- [SubscriberID]
 ,Individual.CustomerID-- [MemberID]
 
 ,NULL	   -- [MemberGUID]
 ,0		-- [TestFlag]
 ,'E'	   -- [RelationCode]
 ,TaxPayer.TaxPayerID-- [SSN]
 ,NULL  -- [DependentOrder]
 ,NULL	   -- [BeneficiaryCode]
 ,NULL	   -- [VerificationFlag]
 ,NULL	   -- [VerificationEffectiveDate]
 ,NULL	   -- [EmploymentStatusCode]
 ,NULL	   -- [EmploymentStatusEffectiveDate]
 ,NULL	   -- [MemberStatusCode]
 ,NULL	   -- [MemberStatusEffectiveDate]
 ,NULL	   -- [ClassCode]
 ,NULL	   -- [ClassEffectiveDate]
 ,NULL	   -- [LocationCode]
 ,NULL	   -- [LocationEffectiveDate]
 ,NULL	   -- [DepartmentCode]
 ,NULL	 -- [DepartmentEffectiveDate]
 ,NULL	   -- [JobTitleCode]
 ,NULL	   -- [JobTitleEffectiveDate]
,NULL	   -- [OccupationCode]
 ,NULL	   -- [HoursWorkedPerWeek]
 ,NULL	   -- [PayCycleCode]
 ,NULL	   -- [PayStatusCode]
 ,NULL	   -- [PayCheckFreq]
 ,Individual.BirthDate-- [BirthDate]
 ,NULL   -- [BirthState]
 ,NULL	   -- [HireDate]
 ,NULL	   -- [RehireDate]
 ,NULL  -- [AdjustedHireDate]
 ,NULL	   -- [TerminationDate]
 ,NULL	   -- [RetirementDate]
 ,NULL	   -- [LOABeginDate]
 ,NULL	   -- [LOAEndDate]
 ,NULL	   -- [LOAStatusCode]
 ,NULL	   -- [LOAPayStatusCode]
 ,NULL	   -- [LTDBeginDate]
 ,NULL	   -- [LTDEndDate]
 ,Individual.DeathDate-- [DeathDate]
 ,NULL	   -- [DisabledFlag]
 ,NULL	   -- [LoginUserName]
 ,NULL	   -- [LoginPassword]
 ,Individual.GenderCode-- [GenderCode]
 ,NULL	   -- [MaritalStatusCode]
 ,IName.PrefixCode  -- [NamePrefix]
 ,IName.FirstName  -- [NameFirst]
 ,IName.MiddleName  -- [NameMiddle]
 ,IName.LastName   -- [NameLast]
 ,IName.SuffixText  -- [NameSuffix]
 ,IAddress.FirstLineAddress		  -- [Address1]
 ,IAddress.SecondLineAddress		  -- [Address2]
 ,IAddress.CityName -- [City]
 ,IAddress.SecondaryJurisdictionCode	  -- [State]
 ,LEFT(IAddress.PostalCode,10)		  -- [Zip]
 ,IAddress.CountyCode-- [County]
 ,NULL	   -- [Country]
 ,NULL	   -- [AddressEffectiveDate]
 ,NULL	   -- [OverrideEligibilityFlag]
 ,NULL	   -- [OverrideZip]
 ,NULL	   -- [OverrideState]
 ,NULL	   -- [HomePhone]
 ,NULL	   -- [CellPhone]
 ,NULL	   -- [WorkPhone]
 ,NULL	   -- [WorkPhoneExt]
 ,NULL	   -- [Fax]
 ,NULL	   -- [Email]
FROM basIndividual Individual
 INNER JOIN basIndividualName IName
  ON Individual.CustomerID = IName.CustomerID
  AND Individual.mapJobId = IName.mapJobId
 INNER JOIN basIndividualAddress IAddress
  ON Individual.CustomerID = IAddress.CustomerID
  AND Individual.mapJobId = IAddress.mapJobId
 INNER JOIN basTaxPayerID TaxPayer
  ON Individual.CustomerID = TaxPayer.CustomerID
  AND Individual.mapJobId = TaxPayer.mapJobId
WHERE Individual.mapJobID = @intJobID
 AND IAddress.LocationStatusCode='PMN'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
		
/*************************************************************************
 Move BAS data into the DataIOClaimPayment table
*************************************************************************/		   

SET  @varLogMsg = 'Move BAS data into the DataIOClaimPayment table'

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
SELECT DISTINCT @intJobID   -- [mapJobID]
 ,@intJobRunLogID   -- [mapJobRunLogID]
 ,@intDirectionFlag  -- [mapDirectionFlag]
 ,@intSystemID	-- [mapSystemID]
 ,@intClientID	-- [mapClientID]
 ,NULL		-- [mapRecordType]
 ,NULL		-- [mapActionCode]
 ,NULL		-- [mapErrorCode]
 ,NULL		-- [ClientGroupID]
 ,NULL		-- [ClientKey]
 ,I.ClaimantCustomerID -- [SubscriberID]
 ,I.ClaimantCustomerID -- [MemberID]
 
 ,C.ClaimID		-- [ClaimID]
 ,C.ClaimPaymentID -- [ClaimPaymentID]
 ,C.BeginRowDate   -- [BeginRowDate]
 ,C.EndRowDate	 -- [EndRowDate]
 ,C.ClaimPaymentRecordCreateTimestamp	  -- [ClaimPaymentRecordCreateTimestamp]
 ,C.ServiceTypeCode-- [ServiceTypeCode]
 ,C.PaymentTypeCode-- [PaymentTypeCode]
 ,C.PaymentScheduleUserID	  -- [PaymentScheduleUserID]
 ,C.ApproverUserID -- [ApproverUserID]
 ,C.CompanyFundCode-- [CompanyFundCode]
 ,C.CompanyFundBankID		  -- [CompanyFundBankID]
 ,C.CompanyFundBankSequenceID  -- [CompanyFundBankSequenceID]
 ,C.ClaimPaymentTransmissionMethodCode	  -- [ClaimPaymentTransmissionMethodCode]
 ,C.DirectDepositCode		  -- [DirectDepositCode]
 ,C.ClaimPaymentAmount		 -- [ClaimPaymentAmount]
 ,C.PayeeCustomerID-- [PayeeCustomerID]
 ,C.PayeeInternalSequenceID		  -- [PayeeInternalSequenceID]
 ,C.RoutingMethodCode		  -- [RoutingMethodCode]
 ,C.ReissueCode	-- [ReissueCode]
 ,C.PaymentPeriodBeginDate	 -- [PaymentPeriodBeginDate]
 ,C.PaymentPeriodEndDate  -- [PaymentPeriodEndDate]
 ,C.ClaimPaymentDisplayID	  -- [ClaimPaymentDisplayID]
 ,C.PolicyFICAMatchIndicatorCode		   -- [PolicyFICAMatchIndicatorCode]
 ,C.AlternateFundingTypeCode   -- [AlternateFundingTypeCode]
 ,C.CheckDate	 -- [CheckDate]
 ,C.ExtractDate	-- [ExtractDate]
FROM basClaimPayment C
 INNER JOIN basIndividualAgreement I
  ON C.ClaimID = I.ClaimID
  AND C.mapJobID = I.mapJobID
WHERE C.mapJobId = @intJobID
 AND C.ExtractDate BETWEEN @dtePayrollBeginDate AND @dtePayrollEndDate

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
SELECT
 @intJobID		-- [mapJobID]
 ,@intJobRunLogID -- [mapJobRunLogID]
 ,@intDirectionFlag		   -- [mapDirectionFlag]
 ,@intSystemID	-- [mapSystemID]
 ,@intClientID	-- [mapClientID]
 ,NULL-- [mapRecordType]
 ,NULL-- [mapActionCode]
 ,NULL-- [mapErrorCode]
 ,C.[ClaimID]
 ,C.[PaymentTypeCode]
 ,C.[ComponentCode]
 ,REPLACE(CONVERT(VARCHAR(10),C.BeginDate,102),'.','-')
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
WHERE C.mapJobId = @intJobID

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
SELECT  @intJobID	-- [mapJobID]
 ,@intJobRunLogID  -- [mapJobRunLogID]
 ,@intDirectionFlag-- [mapDirectionFlag]
 ,@intSystemID	 -- [mapSystemID]
 ,@intClientID	 -- [mapClientID]
 ,NULL -- [mapRecordType]
 ,NULL -- [mapActionCode]
 ,NULL -- [mapErrorCode]
 ,NULL -- [ClientGroupID]
 ,NULL -- [ClientKey]
 ,C.ClaimantCustomerID		 -- [SubscriberID]
 ,C.ClaimantCustomerID		 -- [MemberID]		
 
 ,C.ClaimID		-- [ClaimID]
 ,C.BeginRowDate   -- [BeginRowDate]
 ,C.EndRowDate	 -- [EndRowDate]
 ,C.UserCreateID   -- [UserCreateID]
 ,C.ClaimantCustomerID		 -- [ClaimantCustomerID]
 ,C.ClaimantInsuredRelationshipTypeCode	  -- [ClaimantInsuredRelationshipTypeCode]
 ,C.DisabilityEventCode		-- [DisabilityEventCode]
 ,C.OccupationRelatedCode	  -- [OccupationRelatedCode]
 ,C.PrimaryDiagnosisCode	   -- [PrimaryDiagnosisCode]
 ,C.SecondaryDiagnosisCode	 -- [SecondaryDiagnosisCode]
 ,C.DisabilityBeginDate		-- [DisabilityBeginDate]
 ,C.ClaimResolutionExpectedDate-- [ClaimResolutionExpectedDate]
 ,C.FirstTreatmentDate		 -- [FirstTreatmentDate]
 ,C.FirstHospitalizationBeginDate		  -- [FirstHospitalizationBeginDate]
 ,C.ActualMaternityDeliveryDate-- [ActualMaternityDeliveryDate]
 ,C.DisabilityCertifyEndDate   -- [DisabilityCertifyEndDate]
 ,C.BASOccupationCode	 -- [BASOccupationCode]
 ,C.JobTitleText   -- [JobTitleText]
 ,C.WorkLevelCode  -- [WorkLevelCode]
 ,C.ParttimeRTWDate-- [ParttimeRTWDate]
 ,C.LastWorkDate   -- [LastWorkDate]
 ,C.FulltimeRTWDate-- [FulltimeRTWDate]
 ,C.LossDate	   -- [LossDate]
 ,C.EventCauseCode -- [EventCauseCode]
 ,C.CatastrophicEventCode	  -- [CatastrophicEventCode]
 ,C.StudentIndicatorCode	   -- [StudentIndicatorCode]
 ,C.HandicappedIndicatorCode   -- [HandicappedIndicatorCode]
 ,C.ExtractDate	-- [ExtractDate]
FROM basClaimantInfo C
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
SELECT  @intJobID	 -- [mapJobID]
 ,@intJobRunLogID   -- [mapJobRunLogID]
 ,@intDirectionFlag -- [mapDirectionFlag]
 ,@intSystemID	  -- [mapSystemID]
 ,@intClientID	  -- [mapClientID]
 ,NULL  -- [mapRecordType]
 ,NULL  -- [mapActionCode]
 ,NULL  -- [mapErrorCode]
 ,NULL  -- [ClientGroupID]
 ,NULL  -- [ClientKey]
 ,I.ClaimantCustomerID		  -- [SubscriberID]
 ,I.ClaimantCustomerID		  -- [MemberID]
 
 ,C.ClaimID		 -- [ClaimID]
 ,C.PaymentTypeCode -- [PaymentTypeCode]
 ,C.ComponentCode   -- [ComponentCode]
 ,REPLACE(CONVERT(VARCHAR(10),C.BeginDate,102),'.','-')   -- [BeginDate]
 ,C.SecondaryJurisdictionCode   -- [SecondaryJurisdictionCode]
 ,C.PayeeCustomerID -- [PayeeCustomerID]
 ,C.PayeeInternalSequenceID	 -- [PayeeInternalSequenceID]
 ,C.PayeeRecordCreateTimestamp  -- [PayeeRecordCreateTimestamp]
 ,C.AssignorCustomerID		  -- [AssignorCustomerID]
 ,C.AssignorInternalSequenceID  -- [AssignorInternalSequenceID]
 ,C.BeginRowDate	-- [BeginRowDate]
 ,C.EndRowDate	  -- [EndRowDate]
 ,C.SecondaryJurisdictionTypeCode		   -- [SecondaryJurisdictionTypeCode]
 ,C.EndDate	 -- [EndDate]
 ,C.RowCreateDate   -- [RowCreateDate]
 ,C.UserCreateID	-- [UserCreateID]
 ,C.UserUpdateID	-- [UserUpdateID]
 ,C.ComponentAmount -- [ComponentAmount]
 ,C.ServiceTypeCode -- [ServiceTypeCode]
 ,C.AdvicetoPayServiceBenefitPercent		-- [AdvicetoPayServiceBenefitPercent]
 ,C.BatchProcessCode-- [BatchProcessCode]
 ,C.PayeeCurrentStatusCode	  -- [PayeeCurrentStatusCode]
 ,C.DeleteDate	  -- [DeleteDate]
 ,C.ExtractDate	 -- [ExtractDate]
FROM basComponentPayee C
 INNER JOIN basIndividualAgreement I
  ON C.ClaimID = I.ClaimID
  AND C.mapJobID = I.mapJobID
WHERE C.mapJobId = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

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
SELECT DISTINCT  @intJobID	   -- [mapJobID]
 ,@intJobRunLogID  -- [mapJobRunLogID]
 ,@intDirectionFlag-- [mapDirectionFlag]
 ,@intSystemID	 -- [mapSystemID]
 ,@intClientID	 -- [mapClientID]
 ,NULL -- [mapRecordType]
 ,NULL -- [mapActionCode]
 ,NULL -- [mapErrorCode]
 ,NULL -- [ClientGroupID]
 ,NULL -- [ClientKey]
 ,C.ClaimantCustomerID		 -- [SubscriberID]
 ,C.ClaimantCustomerID		 -- [MemberID]
 
 ,C.ClaimID   -- [ClaimID]
 ,C.BeginRowDate   -- [BeginRowDate]
 ,C.EndRowDate		  -- [EndRowDate]
 ,C.RowCreateDate  -- [RowCreateDate]
 ,C.UserCreateID   -- [UserCreateID]
 ,C.UserUpdateID   -- [UserUpdateID]
 ,C.InvalidReasonCode		  -- [InvalidReasonCode]
 ,C.ClaimantCustomerID		 -- [ClaimantCustomerID]
 ,C.PlanEarningsAmount		 -- [PlanEarningsAmount]
 ,C.EarningsFrequencyModeCode  -- [EarningsFrequencyModeCode]
 ,C.EmployeeAlterTaxContributionPercent	  -- [EmployeeAlterTaxContributionPercent]
 ,C.EmployeeAlterTaxOverrideCode		   -- [EmployeeAlterTaxOverrideCode]
 ,C.PlanEliminationQuantity	-- [PlanEliminationQuantity]
 ,C.PlanEliminationModeCode		   -- [PlanEliminationModeCode]
 ,C.PlanEliminationPeriodEndDate		   -- [PlanEliminationPeriodEndDate]
 ,C.DurationBasisCode		  -- [DurationBasisCode]
 ,C.PlanMaximumDurationQuantity-- [PlanMaximumDurationQuantity]
 ,C.PlanMaximumDurationModeCode-- [PlanMaximumDurationModeCode]
 ,C.PlanMaximumDurationDate	-- [PlanMaximumDurationDate]
 ,C.PlanBasicBenefitAmount	 -- [PlanBasicBenefitAmount]
 ,C.PlanMinimumBenefitAmount   -- [PlanMinimumBenefitAmount]
 ,C.UserEliminationDayQuantity -- [UserEliminationDayQuantity]
 ,C.UserEliminationPeriodEndDate		   -- [UserEliminationPeriodEndDate]
 ,C.UserMaximumDurationQuantity-- [UserMaximumDurationQuantity]
 ,C.UserMaximumDurationModeCode-- [UserMaximumDurationModeCode]
 ,C.UserMaximumDurationDayQuantity		 -- [UserMaximumDurationDayQuantity]
 ,C.UserMaximumDurationDate	-- [UserMaximumDurationDate]
 ,C.CGFSBenefitPercent		 -- [CGFSBenefitPercent]
 ,C.WorkWeekQuantity		   -- [WorkWeekQuantity]
 ,C.MonthlyBasisCode		  -- [MonthlyBasisCode]
 ,C.ClaimPayFrequencyCode	  -- [ClaimPayFrequencyCode]
 ,C.ExtractDate	-- [ExtractDate]
FROM basSTDClaimCoverage C
WHERE C.mapJobId = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
                                        
/****************************************************************** 
Set Run Date and Data Date for next run
*******************************************************************/ 
Set @varLogMsg = 'Set Run Date for next run' 

Update mapJobsRegistry
	Set Value = Convert (Char(8),DateAdd (Day,1,@dtePayrollEndDate),112)
Where	mapJobsId = @intJobId
	And	KeyValue = 'LastRunDate'

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   

END TRY

BEGIN CATCH
	  --Get the SP name
   SELECT @varSPName = object_name(@@procid)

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
