CREATE PROCEDURE stage.sp_DataIO_Move_BAS_to_DataIO_AOL_P03
       ( 
        @intClientID  int, 
        @intJobID    int, 
        @intSystemID  int, 
        @intDirectionFlag int 
       ) 
 
 
AS 
 
 
/****************************************************************** 
Purpose :	This Proc will populate the DataIO table(s) for the AOL P03
 
Inputs  :   mapClientID 
			mapJobID 
			mapSystemID 
			mapDirectionFlag 
 
Returns :   None 
 
Authors :	Jeremy Gannaway		08/09/2011 
 
History: 

Notes: 

DECLARE @intClientID		int
DECLARE @intJobID			int
DECLARE @intSystemID		int
DECLARE @intDirectionFlag	int

SET @intClientID		=	22021 
SET @intJobID			=	1633
SET @intSystemID		=	3
SET @intDirectionFlag	=	1

EXEC sp_DataIO_Move_BAS_to_DataIO_AOL_P03	@intClientID,
											@intJobID,
											@intSystemID,
											@intDirectionFlag

*******************************************************************/ 
 
DECLARE @intError			int 
DECLARE @varMessage			varchar(2000) 
DECLARE @varSPName			varchar(100) 
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)
DECLARE @runDate			datetime
DECLARE @lastRunDate		datetime

/******************************************************************
  Get JobRunLogID
*******************************************************************/

SET  @varSPName = 'sp_DataIO_Move_BAS_to_DataIO_AOL_P03' 

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue
SET		@vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0 
 BEGIN 
  SET @intError = 1 
  GOTO ERRORHANDLER 
 END 

/****************************************************************** 
  Get Last Run Date 
*******************************************************************/ 

/*
SET @varLogMsg = 'Get Last Run Date' 
 
EXEC sp_mapGetDBRegValue	@intClientID, 
							@intJobID, 
							'LastRunDate', 
							@vcRegValue OUTPUT 
 
IF (@vcRegValue IS NULL) 
BEGIN 
	SET @lastRunDate = '1900-01-01'	
END 
ELSE IF (ISDATE(@vcRegValue) = 0)
BEGIN
	--SET @varLogMsg = 'Error - LastRunDate Job Registry key is not a valid datetime!' 
	--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
	--RAISERROR(@varLogMsg, 16, 1) 
	--RETURN 
END
ELSE 
BEGIN 
	SET @lastRunDate = CONVERT(datetime, @vcRegValue) 
END 
 
SET @vcRegValue = NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 1 
  GOTO ERRORHANDLER 
 END 
*/

/****************************************************************** 
  Set Run Date 
*******************************************************************/ 
SET @varLogMsg = 'Set Run Date' 
 
EXEC sp_mapGetDBRegValue	@intClientID, 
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
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 1 
  GOTO ERRORHANDLER 
 END 

/*************************************************************************
 Create Temp Table with ClaimIDs and ClaimantCustomerIDs
*************************************************************************/ 

SET	@varLogMsg = 'Create Temp Table with ClaimIDs and ClaimantCustomerIDs'

SELECT DISTINCT IA.ClaimantCustomerID, IA.ClaimID, CP.ClaimPaymentID INTO #t
FROM basIndividualAgreement IA
	INNER JOIN basClaim C
		ON IA.ClaimID = C.ClaimID
		AND IA.mapJobID = C.mapJobID
	INNER JOIN basClaimStatus CS
		ON IA.ClaimID = CS.ClaimID
		AND IA.mapJobID = CS.mapJobID
	INNER JOIN basSTDClaimCoverage STD
		ON IA.ClaimID = STD.ClaimID
		AND IA.mapJobID = STD.mapJobID
	INNER JOIN carOCIBASClaimStatusMapping M
		ON M.BASEventCode = CS.ClaimStatusEventCode
		AND M.BASTypeCode = CS.ClaimStatusTypeCode
		AND M.BASReasonCode = CS.ClaimStatusReasonCode	
	INNER JOIN mapJobBASPolicy P
		ON IA.PolicyID = P.basPolicyID
		AND IA.mapJobID = P.mapJobID
	LEFT JOIN basClaimPayment CP
		ON IA.ClaimID = CP.ClaimID
		AND IA.mapJobID = CP.mapJobID	
		AND CP.PaymentTypeCode NOT IN ('RIS')	
WHERE IA.mapJobID = @intJobID	
	AND M.OCIStatusReason NOT IN ('Marked Up In Error')
	
CREATE NONCLUSTERED INDEX IDX_t ON #t (ClaimantCustomerID, ClaimID, ClaimPaymentID)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0 
 BEGIN 
  SET @intError = 1 
  GOTO ERRORHANDLER 
 END 

/*************************************************************************
 Filter FCOM, SCOM, and RCOM payments
*************************************************************************/ 
 
SET  @varLogMsg = 'Filter FCOM, SCOM, and RCOM payments' 

--Create temp table to get latest ClaimPaymentStatusCode 
SELECT ClaimID, ClaimPaymentID, MAX(PaymentStatusRecordCreateTimestamp) as MaxDate, CAST (NULL as nchar(8)) as ClaimPaymentStatusCode INTO #TmpClms 
FROM basClaimPaymentStatus 
WHERE mapJobID = @intJobID 
GROUP BY ClaimID, ClaimPaymentID 
 
CREATE INDEX Idx_TmpClms on #TmpClms (ClaimId, ClaimPaymentId) 
 
UPDATE #TmpClms 
SET ClaimPaymentStatusCode = CPS.ClaimPaymentStatusCode 
FROM basClaimPaymentStatus CPS 
	INNER JOIN #TmpClms t 
		ON CPS.ClaimID = t.ClaimID 
		AND CPS.ClaimPaymentID = t.ClaimPaymentID 
		AND CPS.PaymentStatusRecordCreateTimestamp = t.MaxDate 
WHERE CPS.mapJobID = @intJobID

DELETE t
FROM #t t
	INNER JOIN #TmpClms tc
		ON t.ClaimID = tc.ClaimID
		AND t.ClaimPaymentID = tc.ClaimPaymentID		
WHERE tc.ClaimPaymentStatusCode IN ('FCOM','RCOM','SCOM')

DROP TABLE #TmpClms

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0 
 BEGIN 
  SET @intError = 1 
  GOTO ERRORHANDLER 
 END 

/*************************************************************************
 Filter Claims With No Payments That Are Not In EP
*************************************************************************/ 
 
SET  @varLogMsg = 'Filter Claims With No Payments That Are Not In EP' 

DELETE t
FROM #t t
	INNER JOIN basSTDClaimCoverage STD
		ON t.ClaimID = STD.ClaimID
		AND STD.mapJobID = @intJobID
WHERE t.ClaimPaymentID IS NULL
	AND STD.PlanEliminationPeriodEndDate IS NULL 
	AND STD.UserEliminationPeriodEndDate IS NULL 

DELETE t
FROM #t t
	INNER JOIN basSTDClaimCoverage STD
		ON t.ClaimID = STD.ClaimID
		AND STD.mapJobID = @intJobID
WHERE t.ClaimPaymentID IS NULL
	AND DATEADD(dd, 1, STD.UserEliminationPeriodEndDate) < CONVERT(varchar, @runDate, 101)
	AND STD.UserEliminationPeriodEndDate IS NOT NULL

DELETE t
FROM #t t
	INNER JOIN basSTDClaimCoverage STD
		ON t.ClaimID = STD.ClaimID
		AND STD.mapJobID = @intJobID
WHERE t.ClaimPaymentID IS NULL
	AND DATEADD(dd, 1, STD.PlanEliminationPeriodEndDate) < CONVERT(varchar, @runDate, 101)
	AND STD.PlanEliminationPeriodEndDate IS NOT NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0 
 BEGIN 
  SET @intError = 1 
  GOTO ERRORHANDLER 
 END 

/*************************************************************************
 Move Record 8 data into the dwMapRecord8 table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the dwMapRecord8 table'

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
	TaxpayerIdentifier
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
	TaxpayerIdentifier
FROM dwMapRecord8ArchiveHistory
WHERE mapArchiveIsCurrent = 1
AND CustomerIdentifier = (	SELECT SourceExternalID
							FROM mapEmployers me
								INNER JOIN mapJobs mj
									ON me.mapEmployersID = mj.mapEmployersID
							WHERE mj.mapJobsID = @intJobID )

--Populate TaxpayerIdentifier for mapping later
--UPDATE r8
--SET TaxpayerIdentifier = Demo.TaxpayerID
--FROM dwMapRecord8 r8
--	INNER JOIN tcsIndividualInfo Demo
--		ON r8.EmployeeIdentifier = Demo.EmployeeID
--		AND r8.CustomerIdentifier = Demo.CustomerNumber
--		AND r8.mapJobID = @intJobID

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
		,REPLACE(TaxPayer.TaxpayerID, '-', '')	-- [SSN]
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
		,NULL									-- [BirthDate]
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
		,NULL									-- [DeathDate]			
		,NULL									-- [DisabledFlag]
		,NULL									-- [LoginUserName]
		,NULL									-- [LoginPassword]
		,NULL									-- [GenderCode]
		,NULL									-- [MaritalStatusCode]
		,IName.PrefixCode						-- [NamePrefix]
		,IName.FirstName						-- [NameFirst]
		,IName.MiddleName						-- [NameMiddle]
		,IName.LastName							-- [NameLast]
		,IName.SuffixText						-- [NameSuffix]
		,NULL									-- [Address1]
		,NULL									-- [Address2]
		,NULL									-- [City]
		,NULL									-- [State]
		,NULL									-- [Zip]
		,NULL									-- [County]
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
	INNER JOIN basTaxPayerID TaxPayer
		ON Tmp.ClaimantCustomerID = TaxPayer.CustomerID		
	INNER JOIN basIndividualName IName
		ON Tmp.ClaimantCustomerID = IName.CustomerID
WHERE IName.mapJobID = @intJobID
	AND TaxPayer.mapJobID = @intJobID
		 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Move BAS data into the DataIOClaim table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOClaim table' 

INSERT INTO	DataIOClaim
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
		,C.ClaimantCustomerID               	-- [ClaimantCustomerID]
		,C.UserID                           	-- [UserID]
		,C.AdminAreaCode                    	-- [AdminAreaCode]
		,C.UserGroupID                      	-- [UserGroupID]
		,C.ClaimReceiveDate                 	-- [ClaimReceiveDate]
		,C.EmployeeFormReceiveCode          	-- [EmployeeFormReceiveCode]
		,C.EmployerFormReceiveCode          	-- [EmployerFormReceiveCode]
		,C.MedicalInformationReceiveCode    	-- [MedicalInformationReceiveCode]
		,C.ClaimSourceSystemCode            	-- [ClaimSourceSystemCode]
		,C.SourceSystemClaimID              	-- [SourceSystemClaimID]
		,C.UPCEmployeePolicyCode            	-- [UPCEmployeePolicyCode]
		,C.ClaimLitigation                  	-- [ClaimLitigation]
		,C.ClaimEditCode                    	-- [ClaimEditCode]
		,C.LastPaymentEndDate               	-- [LastPaymentEndDate]
		,C.ClaimFileLocationCode            	-- [ClaimFileLocationCode]
		,C.ClaimConversionDate              	-- [ClaimConversionDate]
		,C.LeadDayQuantity                  	-- [LeadDayQuantity]
		,C.RecurrentClaimFICAComponentCode  	-- [RecurrentClaimFICAComponentCode]
		,C.ClaimPhaseCode                   	-- [ClaimPhaseCode]
		,C.CashFlowPlusIndicatorCode        	-- [CashFlowPlusIndicatorCode]
		,C.BuyoutIndicatorCode              	-- [BuyoutIndicatorCode]
		,C.TakeoverClaimIndicatorCode       	-- [TakeoverClaimIndicatorCode]
		,C.ClaimInformationCompleteDate     	-- [ClaimInformationCompleteDate]
		,C.ClaimTypeCode                    	-- [ClaimTypeCode]
		,C.ClaimPaymentFrequencyCode        	-- [ClaimPaymentFrequencyCode]
		,C.LifeClaimedAmount                	-- [LifeClaimedAmount]
		,C.ADDClaimantAmount                	-- [ADDClaimantAmount]
		,C.GroupUniversalLifeIndicatorCode  	-- [GroupUniversalLifeIndicatorCode]
		,C.ReinsuranceIndicatorCode         	-- [ReinsuranceIndicatorCode]
		,C.ExtractDate                      	-- [ExtractDate]
		,C.NavilinkIndicatorCode            	-- [NavilinkIndicatorCode]
		,C.InsuringEntityCode               	-- [InsuringEntityCode]
		,C.CCPPlatformIndicatorCode         	-- [CCPPlatformIndicatorCode]
FROM basClaim C
	INNER JOIN #t Tmp
		ON Tmp.ClaimID = C.ClaimID
WHERE C.mapJobId = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0 
 BEGIN 
  SET @intError = 1 
  GOTO ERRORHANDLER 
 END 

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

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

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
		,C.ClaimPaymentAmount       	-- [ClaimPaymentAmount]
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
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Move BAS data into the DataIOSTDClaimCoverage table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOSTDClaimCoverage table'

INSERT INTO	DataIOSTDClaimCoverage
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
		,C.InvalidReasonCode                	-- [InvalidReasonCode]
		,C.ClaimantCustomerID               	-- [ClaimantCustomerID]
		,C.PlanEarningsAmount               	-- [PlanEarningsAmount]
		,C.EarningsFrequencyModeCode        	-- [EarningsFrequencyModeCode]
		,C.EmployeeAlterTaxContributionPercent	-- [EmployeeAlterTaxContributionPercent]
		,C.EmployeeAlterTaxOverrideCode     	-- [EmployeeAlterTaxOverrideCode]
		,C.PlanEliminationQuantity          	-- [PlanEliminationQuantity]
		,C.PlanEliminationModeCode          	-- [PlanEliminationModeCode]
		,C.PlanEliminationPeriodEndDate     	-- [PlanEliminationPeriodEndDate]
		,C.DurationBasisCode                	-- [DurationBasisCode]
		,C.PlanMaximumDurationQuantity      	-- [PlanMaximumDurationQuantity]
		,C.PlanMaximumDurationModeCode      	-- [PlanMaximumDurationModeCode]
		,C.PlanMaximumDurationDate          	-- [PlanMaximumDurationDate]
		,C.PlanBasicBenefitAmount           	-- [PlanBasicBenefitAmount]
		,C.PlanMinimumBenefitAmount         	-- [PlanMinimumBenefitAmount]
		,C.UserEliminationDayQuantity       	-- [UserEliminationDayQuantity]
		,C.UserEliminationPeriodEndDate     	-- [UserEliminationPeriodEndDate]
		,C.UserMaximumDurationQuantity      	-- [UserMaximumDurationQuantity]
		,C.UserMaximumDurationModeCode      	-- [UserMaximumDurationModeCode]
		,C.UserMaximumDurationDayQuantity   	-- [UserMaximumDurationDayQuantity]
		,C.UserMaximumDurationDate          	-- [UserMaximumDurationDate]
		,C.CGFSBenefitPercent               	-- [CGFSBenefitPercent]
		,C.WorkWeekQuantity                 	-- [WorkWeekQuantity]
		,C.MonthlyBasisCode                 	-- [MonthlyBasisCode]
		,C.ClaimPayFrequencyCode            	-- [ClaimPayFrequencyCode]
		,C.ExtractDate                      	-- [ExtractDate]
FROM basSTDClaimCoverage C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
		AND C.ClaimantCustomerID = Tmp.ClaimantCustomerID
WHERE C.mapJobId = @intJobID		

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Move BAS data into the DataIOClaimantInfo table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOClaimantInfo table' 

INSERT INTO	DataIOClaimantInfo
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
		,C.BeginRowDate                     	-- [BeginRowDate]
		,C.EndRowDate                       	-- [EndRowDate]
		,C.UserCreateID                     	-- [UserCreateID]
		,C.ClaimantCustomerID               	-- [ClaimantCustomerID]
		,C.ClaimantInsuredRelationshipTypeCode	-- [ClaimantInsuredRelationshipTypeCode]
		,C.DisabilityEventCode              	-- [DisabilityEventCode]
		,C.OccupationRelatedCode            	-- [OccupationRelatedCode]
		,C.PrimaryDiagnosisCode             	-- [PrimaryDiagnosisCode]
		,C.SecondaryDiagnosisCode           	-- [SecondaryDiagnosisCode]
		,C.DisabilityBeginDate              	-- [DisabilityBeginDate]
		,C.ClaimResolutionExpectedDate      	-- [ClaimResolutionExpectedDate]
		,C.FirstTreatmentDate               	-- [FirstTreatmentDate]
		,C.FirstHospitalizationBeginDate    	-- [FirstHospitalizationBeginDate]
		,C.ActualMaternityDeliveryDate      	-- [ActualMaternityDeliveryDate]
		,C.DisabilityCertifyEndDate         	-- [DisabilityCertifyEndDate]
		,C.BASOccupationCode                	-- [BASOccupationCode]
		,C.JobTitleText                     	-- [JobTitleText]
		,C.WorkLevelCode                    	-- [WorkLevelCode]
		,C.ParttimeRTWDate                  	-- [ParttimeRTWDate]
		,C.LastWorkDate                     	-- [LastWorkDate]
		,C.FulltimeRTWDate                  	-- [FulltimeRTWDate]
		,C.LossDate                         	-- [LossDate]
		,C.EventCauseCode                   	-- [EventCauseCode]
		,C.CatastrophicEventCode            	-- [CatastrophicEventCode]
		,C.StudentIndicatorCode             	-- [StudentIndicatorCode]
		,C.HandicappedIndicatorCode         	-- [HandicappedIndicatorCode]
		,C.ExtractDate                      	-- [ExtractDate]
FROM basClaimantInfo C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
WHERE C.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/******************************************************************
  Move TCS Data to DataIOTCSDemo
*******************************************************************/

SET  @varLogMsg = 'Move TCS Data to DataIOTCSDemo' 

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
	ResidenceStateProvince, 
	PostalCode, 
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
	INNER JOIN #t Tmp
		ON T.CustomerID = Tmp.ClaimantCustomerID
WHERE I.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0 
 BEGIN 
  SET @intError = 1 
  GOTO ERRORHANDLER 
 END 

DROP TABLE #t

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
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
