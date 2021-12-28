CREATE PROCEDURE stage.sp_DataIO_Move_BAS_to_DataIO_Standard_Truven_CP_ICD10_232
(
	@intClientID  int,
	@intJobID    int,
	@intSystemID  int,
	@intDirectionFlag int
)


AS


/******************************************************************
Purpose :	This Proc will populate the DataIO table(s) for Standard
		Truven Claims & Payments feeds with updated ICD10 codes

Table(s):	DataIOMember
		DataIOClaim
		DataIOClaimDiagnosis
		DataIOClaimPayment
		DataIOClaimantInfo
		DataIOClaimPaymentDetail
		DataIOIndividualAgreement
		DataIOIndividualPlan
		DataIOInsuredClaimInfo
		DataIOSTDClaimCoverage
		DataIOClaimStatus
		DataIOPolicyDivision		
		DataIOClaimStatus -- NEW
   			
Inputs  :   mapClientID
	    mapJobID
	    mapSystemID
	    mapJobRunLogID
	    mapDirectionFlag

Returns :   None

Authors :   Richard W Collins       QC# 204598             10/19/2015

History: 


Notes:

*******************************************************************/

DECLARE @intError			int
DECLARE @varMessage			varchar(2000)
DECLARE @varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)
DECLARE @runDate			datetime
DECLARE @varParamList                   varchar(255)
DECLARE @intPayFrequency                int
DECLARE @dtPayEnd   datetime 
DECLARE @dtPayStart   datetime 
DECLARE @intTestMode  as INT
DECLARE @intAuditMode as INT
DECLARE @intTrackChanges as INT


SET @varSPName = object_name(@@procid)

/******************************************************************
  Get JobRunLogID
*******************************************************************/

SET @varLogMsg = 'Get JobRunLogID'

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

/******************************************************************
  Get CPPaymentsFrequency Registry Value
*******************************************************************/

SET @varLogMsg = 'Get CPPaymentsFrequency Registry Value'

EXEC sp_mapGetDBRegValue	@intClientID,
				@intJobID,
				'CPPaymentsFrequency',
				@vcRegValue OUTPUT

IF (ISNUMERIC(@vcRegValue) = 1)
BEGIN
	SET @intPayFrequency = CONVERT(int, @vcRegValue)

	IF (@intPayFrequency = 3)		--Weekly
	BEGIN
		SET @dtPayStart = DATEADD(WEEK, DATEDIFF(WEEK, 0, @runDate) - 1,0)
		SET @dtPayEnd = DATEADD(WEEK, DATEDIFF(WEEK, 0, @runDate),0)
		SET @dtPayEnd = DATEADD(ms, -2, @dtPayEnd)
	END
	ELSE IF (@intPayFrequency = 5)		--Monthly
	BEGIN
		SET @dtPayStart = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate) - 1,0)
		SET @dtPayEnd = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate),0)
		SET @dtPayEnd = DATEADD(ms, -2, @dtPayEnd)
	END
	ELSE IF (@intPayFrequency = 7)	--Quarterly
	BEGIN
		SET @dtPayStart = DATEADD(QUARTER, DATEDIFF(QUARTER, 0, @runDate) - 1,0)
		SET @dtPayEnd = DATEADD(QUARTER, DATEDIFF(QUARTER, 0, @runDate),0)
		SET @dtPayEnd = DATEADD(ms, -2, @dtPayEnd)
	END
	ELSE IF (@intPayFrequency = 10) --Semi Annual
	BEGIN
		SET @dtPayStart = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate) - 6,0)
		SET @dtPayEnd = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate),0)
		SET @dtPayEnd = DATEADD(ms, -2, @dtPayEnd)
	END
	ELSE
	BEGIN
		SET @varLogMsg = 'Error - Expecting 5,7, or 10 as the value for the CPPaymentsFrequency Job Registry Key'
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		RAISERROR(@varLogMsg, 16, 1)
		RETURN
	END
END
ELSE
BEGIN
	SET @varLogMsg = 'Error - Expecting numeric value for the CPPaymentsFrequency Job Registry Key'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	RAISERROR(@varLogMsg, 16, 1)
	RETURN
END

SET @vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END


SELECT 
        @intTestMode = TestMode, 
        @intAuditMode = AuditMode,
        @intTrackChanges = OutboundChangesOnly
FROM mapJobsPrefs
WHERE mapJobsID = @intJobID

/************************************************************************* 
 Claim Selection Jog Logic Stored Procedure Execution
 -- Populate basJobClaimSelection 
*************************************************************************/ 
SET @varLogMsg = 'Claim Selection Job Logic' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'sp_BATL_ClaimLogic', 
       @vcRegValue OUTPUT 
 
IF(@vcRegValue IS NOT NULL) 
 BEGIN 
  SET @varParamList = ' ' + CAST(@intClientID as varchar) + ', ' + CAST(@intJobID as varchar) + ', ' + CAST(@intSystemID as varchar) + ', ' + CAST(@intJobRunLogID as varchar) 
       + ', ' + CAST(@intTestMode as varchar) + ', ' + CAST(@intAuditMode as varchar) + ', ' + CAST(@intTrackChanges as varchar) 
 
  SET  @varLogMsg = 'Parameter list for sp_BATL_ClaimLogic :' + @varParamList 
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
  SET @varLogMsg = 'sp_BATL_ClaimLogic' 
  --EXEC sp_br_ExecuteJobLogic  @intClientID, @intJobID, 'sp_BATL_ClaimLogic', @varParamList, @intError OUTPUT 
 
 
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 END 



/*************************************************************************
 Create Temp Table with ClaimIDs and ClaimantCustomerIDs from basJobClaimSelection
*************************************************************************/

SET	@varLogMsg = 'Create Temp Table with ClaimIDs and ClaimantCustomerIDs from basJobClaimSelection'

create table #t
(
	ClaimantCustomerID int,
	ClaimID int ,
	ClaimPaymentID int
)

insert into #t
SELECT DISTINCT IA.ClaimantCustomerID, IA.ClaimID, CP.ClaimPaymentID 
FROM basIndividualAgreement_232 IA
	INNER JOIN basClaim_232 C
		ON IA.ClaimID = C.ClaimID
		AND IA.mapJobID = C.mapJobID
	INNER JOIN basClaimantInfo_232 CLI
		ON IA.ClaimID = CLI.ClaimID
		AND IA.mapJobID = CLI.mapJobID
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
	LEFT JOIN basClaimPayment_232 CP
		ON IA.ClaimID = CP.ClaimID
		AND IA.mapJobID = CP.mapJobID		
		AND CP.ClaimPaymentRecordCreateTimestamp >= ISNULL(P.cpHistoricalDate, '1900-01-01')
WHERE IA.mapJobID = @intJobID
	AND CLI.DisabilityBeginDate >= ISNULL(P.cpHistoricalDate, '1900-01-01')
	AND M.OCIStatusReason NOT IN ('Marked Up In Error')
	
	
CREATE CLUSTERED INDEX IDX_ClaimID ON #t (ClaimID)
CREATE NONCLUSTERED INDEX IDX_ClaimIDClaimantCustomerID ON #t (ClaimID, ClaimantCustomerID)
CREATE NONCLUSTERED INDEX IDX_ClaimIDClaimPaymentID ON #t (ClaimID, ClaimPaymentID)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END


/*************************************************************************
Create #DataIOMember table for subsequent insert into DataIOMember
*************************************************************************/

CREATE TABLE #DataIOMember(
	[SubscriberID] [varchar](50) NOT NULL,
	[MemberID] [varchar](50) NOT NULL,
	[SSN] [varchar](11) NULL,
	[BirthDate] [datetime] NULL,
	[DeathDate] [datetime] NULL,
	[GenderCode] [varchar](50) NULL,
	[NamePrefix] [varchar](10) NULL,
	[NameFirst] [varchar](50) NULL,
	[NameMiddle] [varchar](50) NULL,
	[NameLast] [varchar](50) NULL,
	[NameSuffix] [varchar](10) NULL,
	[Address1] [varchar](50) NULL,
	[Address2] [varchar](50) NULL,
	[City] [varchar](50) NULL,
	[State] [varchar](50) NULL,
	[Zip] [varchar](25) NULL,
	[County] [varchar](50) NULL,
) 

/*************************************************************************
Populate #DataIOMember table for subsequent insert into DataIOMember
*************************************************************************/

insert into #DataIOMember
		([SubscriberID]
		,[MemberID]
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
		,[County]
)

SELECT DISTINCT Tmp.ClaimantCustomerID					-- [SubscriberID]
		,Tmp.ClaimantCustomerID					-- [MemberID]
		,TaxPayer.TaxPayerID					-- [SSN]
		,Individual.BirthDate					-- [BirthDate]
		,Individual.DeathDate					-- [DeathDate]			
		,Individual.GenderCode					-- [GenderCode]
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
FROM #t Tmp
	INNER JOIN basIndividual_232 Individual
		ON Tmp.ClaimantCustomerID = Individual.CustomerID
	INNER JOIN basTaxPayerID_232 TaxPayer
		ON Tmp.ClaimantCustomerID = TaxPayer.CustomerID		
	INNER JOIN basIndividualName_232 IName
		ON Tmp.ClaimantCustomerID = IName.CustomerID
	LEFT JOIN basIndividualAddress_232 IAddress
		ON Tmp.ClaimantCustomerID = IAddress.CustomerID		
WHERE IAddress.LocationStatusCode = 'PMN'
	AND Individual.mapJobID = @intJobID
	AND IName.mapJobID = @intJobID
	AND IAddress.mapJobID = @intJobID
	AND TaxPayer.mapJobID = @intJobID

create nonclustered index ix_DataIOMember on #DataIOMember (MemberID)

-- Use Temporary Address When
-- 1. BeginDate is not blank and EndDate is blank
-- OR
-- 2. BeginDate is not blank and EndDate is within the reporting period
UPDATE M
SET Address1 = IAddress.FirstLineAddress,
	Address2 = IAddress.SecondLineAddress,
	City = IAddress.CityName,
	State = IAddress.SecondaryJurisdictionCode,
	Zip = IAddress.PostalCode,
	County = IAddress.CountyCode
FROM #DataIOMember M
	INNER JOIN basIndividualAddress_232 IAddress
		ON IAddress.mapJobID = @intJobID
		AND M.MemberID = IAddress.CustomerID
WHERE IAddress.LocationStatusCode = 'TMP'
	AND IAddress.BeginDate IS NOT NULL
	AND ((IAddress.EndDate IS NULL)
			OR
		 (ISNULL(IAddress.EndDate, '1900-01-01') BETWEEN @dtPayStart AND @dtPayEnd))	


/*************************************************************************
 Move BAS data into the DataIOMember table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOMember_232 table'

INSERT INTO	DataIOMember_232
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[SubscriberID]
		,[MemberID]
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
SELECT DISTINCT @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,'ME'									-- [mapRecordType]
		,M.SubscriberID							-- [SubscriberID]
		,M.MemberID								-- [MemberID]
		,0										-- [TestFlag]
		,'E'									-- [RelationCode]
		,M.SSN									-- [SSN]
		,M.BirthDate							-- [BirthDate]
		,M.DeathDate							-- [DeathDate]			
		,M.GenderCode							-- [GenderCode]
		,M.NamePrefix							-- [NamePrefix]
		,M.NameFirst							-- [NameFirst]
		,M.NameMiddle							-- [NameMiddle]
		,M.NameLast								-- [NameLast]
		,M.NameSuffix							-- [NameSuffix]
		,M.Address1								-- [Address1]
		,M.Address2								-- [Address2]
		,M.City									-- [City]
		,M.State								-- [State]
		,M.Zip									-- [Zip]
		,M.County								-- [County]
FROM #DataIOMember M



--INSERT INTO	DataIOMember
--		([mapJobID]
--		,[mapJobRunLogID]
--		,[mapDirectionFlag]
--		,[mapSystemID]
--		,[mapClientID]
--		,[mapRecordType]
--		,[mapActionCode]
--		,[mapErrorCode]
--		,[ClientGroupID]
--		,[ClientKey]
--		,[SubscriberID]
--		,[MemberID]
--		,[MemberGUID]
--		,[TestFlag]
--		,[RelationCode]
--		,[SSN]
--		,[DependentOrder]
--		,[BeneficiaryCode]
--		,[VerificationFlag]
--		,[VerificationEffectiveDate]
--		,[EmploymentStatusCode]
--		,[EmploymentStatusEffectiveDate]
--		,[MemberStatusCode]
--		,[MemberStatusEffectiveDate]
--		,[ClassCode]
--		,[ClassEffectiveDate]
--		,[LocationCode]
--		,[LocationEffectiveDate]
--		,[DepartmentCode]
--		,[DepartmentEffectiveDate]
--		,[JobTitleCode]
--		,[JobTitleEffectiveDate]
--		,[OccupationCode]
--		,[HoursWorkedPerWeek]
--		,[PayCycleCode]
--		,[PayStatusCode]
--		,[PayCheckFreq]
--		,[BirthDate]
--		,[BirthState]
--		,[HireDate]
--		,[RehireDate]
--		,[AdjustedHireDate]
--		,[TerminationDate]
--		,[RetirementDate]
--		,[LOABeginDate]
--		,[LOAEndDate]
--		,[LOAStatusCode]
--		,[LOAPayStatusCode]
--		,[LTDBeginDate]
--		,[LTDEndDate]
--		,[DeathDate]
--		,[DisabledFlag]
--		,[LoginUserName]
--		,[LoginPassword]
--		,[GenderCode]
--		,[MaritalStatusCode]
--		,[NamePrefix]
--		,[NameFirst]
--		,[NameMiddle]
--		,[NameLast]
--		,[NameSuffix]
--		,[Address1]
--		,[Address2]
--		,[City]
--		,[State]
--		,[Zip]
--		,[County]
--		,[Country]
--		,[AddressEffectiveDate]
--		,[OverrideEligibilityFlag]
--		,[OverrideZip]
--		,[OverrideState]
--		,[HomePhone]
--		,[CellPhone]
--		,[WorkPhone]
--		,[WorkPhoneExt]
--		,[Fax]
--		,[Email])
--SELECT DISTINCT @intJobID						-- [mapJobID]
--		,@intJobRunLogID						-- [mapJobRunLogID]
--		,@intDirectionFlag						-- [mapDirectionFlag]
--		,@intSystemID							-- [mapSystemID]
--		,@intClientID							-- [mapClientID]
--		,'ME'									-- [mapRecordType]
--		,NULL									-- [mapActionCode]
--		,NULL									-- [mapErrorCode]
--		,NULL									-- [ClientGroupID]
--		,NULL									-- [ClientKey]
--		,Tmp.ClaimantCustomerID					-- [SubscriberID]
--		,Tmp.ClaimantCustomerID					-- [MemberID]
		
--		,NULL									-- [MemberGUID]
--		,0										-- [TestFlag]
--		,'E'									-- [RelationCode]
--		,TaxPayer.TaxPayerID					-- [SSN]
--		,NULL									-- [DependentOrder]
--		,NULL									-- [BeneficiaryCode]
--		,NULL									-- [VerificationFlag]
--		,NULL									-- [VerificationEffectiveDate]
--		,NULL									-- [EmploymentStatusCode]
--		,NULL									-- [EmploymentStatusEffectiveDate]
--		,NULL									-- [MemberStatusCode]
--		,NULL									-- [MemberStatusEffectiveDate]
--		,NULL									-- [ClassCode]
--		,NULL									-- [ClassEffectiveDate]
--		,NULL									-- [LocationCode]
--		,NULL									-- [LocationEffectiveDate]
--		,NULL									-- [DepartmentCode]
--		,NULL									-- [DepartmentEffectiveDate]
--		,NULL									-- [JobTitleCode]
--		,NULL									-- [JobTitleEffectiveDate]
--		,NULL									-- [OccupationCode]
--		,NULL									-- [HoursWorkedPerWeek]
--		,NULL									-- [PayCycleCode]
--		,NULL									-- [PayStatusCode]
--		,NULL									-- [PayCheckFreq]
--		,Individual.BirthDate					-- [BirthDate]
--		,NULL									-- [BirthState]
--		,NULL									-- [HireDate]
--		,NULL									-- [RehireDate]
--		,NULL									-- [AdjustedHireDate]
--		,NULL									-- [TerminationDate]			
--		,NULL									-- [RetirementDate]			
--		,NULL									-- [LOABeginDate]
--		,NULL									-- [LOAEndDate]
--		,NULL									-- [LOAStatusCode]
--		,NULL									-- [LOAPayStatusCode]
--		,NULL									-- [LTDBeginDate]
--		,NULL									-- [LTDEndDate]
--		,Individual.DeathDate					-- [DeathDate]			
--		,NULL									-- [DisabledFlag]
--		,NULL									-- [LoginUserName]
--		,NULL									-- [LoginPassword]
--		,Individual.GenderCode					-- [GenderCode]
--		,NULL									-- [MaritalStatusCode]
--		,IName.PrefixCode						-- [NamePrefix]
--		,IName.FirstName						-- [NameFirst]
--		,IName.MiddleName						-- [NameMiddle]
--		,IName.LastName							-- [NameLast]
--		,IName.SuffixText						-- [NameSuffix]
--		,IAddress.FirstLineAddress				-- [Address1]
--		,IAddress.SecondLineAddress				-- [Address2]
--		,IAddress.CityName						-- [City]
--		,IAddress.SecondaryJurisdictionCode		-- [State]
--		,IAddress.PostalCode					-- [Zip]
--		,IAddress.CountyCode					-- [County]
--		,NULL									-- [Country]
--		,NULL									-- [AddressEffectiveDate]
--		,NULL									-- [OverrideEligibilityFlag]
--		,NULL									-- [OverrideZip]
--		,NULL									-- [OverrideState]
--		,NULL									-- [HomePhone]
--		,NULL									-- [CellPhone]
--		,NULL									-- [WorkPhone]
--		,NULL									-- [WorkPhoneExt]
--		,NULL									-- [Fax]
--		,NULL									-- [Email]
--FROM #t Tmp
--	INNER JOIN basIndividual Individual
--		ON Tmp.ClaimantCustomerID = Individual.CustomerID
--	INNER JOIN basTaxPayerID TaxPayer
--		ON Tmp.ClaimantCustomerID = TaxPayer.CustomerID		
--	INNER JOIN basIndividualName IName
--		ON Tmp.ClaimantCustomerID = IName.CustomerID
--	LEFT JOIN basIndividualAddress IAddress
--		ON Tmp.ClaimantCustomerID = IAddress.CustomerID		
--WHERE IAddress.LocationStatusCode = 'PMN'
--	AND Individual.mapJobID = @intJobID
--	AND IName.mapJobID = @intJobID
--	AND IAddress.mapJobID = @intJobID
--	AND TaxPayer.mapJobID = @intJobID

---- Use Temporary Address When
---- 1. BeginDate is not blank and EndDate is blank
---- OR
---- 2. BeginDate is not blank and EndDate is within the reporting period
--UPDATE M
--SET Address1 = IAddress.FirstLineAddress,
--	Address2 = IAddress.SecondLineAddress,
--	City = IAddress.CityName,
--	State = IAddress.SecondaryJurisdictionCode,
--	Zip = IAddress.PostalCode,
--	County = IAddress.CountyCode
--FROM DataIOMember M
--	INNER JOIN basIndividualAddress IAddress
--		ON M.mapJobID = IAddress.mapJobID
--		AND M.MemberID = IAddress.CustomerID
--WHERE M.mapJobID = @intJobID
--	AND IAddress.LocationStatusCode = 'TMP'
--	AND IAddress.BeginDate IS NOT NULL
--	AND ((IAddress.EndDate IS NULL)
--			OR
--		 (ISNULL(IAddress.EndDate, '1900-01-01') BETWEEN @dtPayStart AND @dtPayEnd))	
		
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

INSERT INTO	DataIOClaim_232
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		--,[mapRecordType]
		--,[mapActionCode]
		--,[mapErrorCode]
		--,[ClientGroupID]
		--,[ClientKey]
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
		--,NULL									-- [mapRecordType]
		--,NULL									-- [mapActionCode]
		--,NULL									-- [mapErrorCode]
		--,NULL									-- [ClientGroupID]
		--,NULL									-- [ClientKey]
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
FROM basClaim_232 C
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
 Move BAS data into the DataIOClaimPayment table
*************************************************************************/

SET @varLogMsg = 'Move BAS data into the DataIOClaimPayment_232 table'

INSERT INTO	DataIOClaimPayment_232
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		--,[mapRecordType]
		--,[mapActionCode]
		--,[mapErrorCode]
		--,[ClientGroupID]
		--,[ClientKey]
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
		--,NULL									-- [mapRecordType]
		--,NULL									-- [mapActionCode]
		--,NULL									-- [mapErrorCode]
		--,NULL									-- [ClientGroupID]
		--,NULL									-- [ClientKey]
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
FROM basClaimPayment_232 C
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
 Move BAS data into the DataIOClaimantInfo table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOClaimantInfo_232 table'

INSERT INTO	DataIOClaimantInfo_232
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		--,[mapRecordType]
		--,[mapActionCode]
		--,[mapErrorCode]
		--,[ClientGroupID]
		--,[ClientKey]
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
		--,NULL									-- [mapRecordType]
		--,NULL									-- [mapActionCode]
		--,NULL									-- [mapErrorCode]
		--,NULL									-- [ClientGroupID]
		--,NULL									-- [ClientKey]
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
FROM basClaimantInfo_232 C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
WHERE C.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
		
/*************************************************************************
 Move BAS data into the DataIOClaimPaymentDetail table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOClaimPaymentDetail_232 table'

INSERT INTO	DataIOClaimPaymentDetail_232
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		--,[mapRecordType]
		--,[mapActionCode]
		--,[mapErrorCode]
		--,[ClientGroupID]
		--,[ClientKey]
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
		--,NULL									-- [mapRecordType]
		--,NULL									-- [mapActionCode]
		--,NULL									-- [mapErrorCode]
		--,NULL									-- [ClientGroupID]
		--,NULL									-- [ClientKey]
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
FROM basClaimPaymentDetail_232 C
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
 Move BAS data into the DataIOClaimPaymentStatus table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOClaimPaymentStatus_232 table'

INSERT INTO	DataIOClaimPaymentStatus_232
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		--,[mapRecordType]
		--,[mapActionCode]
		--,[mapErrorCode]
		--,[ClientGroupID]
		--,[ClientKey]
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
		--,NULL									-- [mapRecordType]
		--,NULL									-- [mapActionCode]
		--,NULL									-- [mapErrorCode]
		--,NULL									-- [ClientGroupID]
		--,NULL									-- [ClientKey]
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
FROM basClaimPaymentStatus_232 C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
		AND C.ClaimPaymentID = Tmp.ClaimPaymentID
WHERE C.mapJobID = @intJobID
	
/*************************************************************************
 Move BAS data into the DataIOIndividualAgreement table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOIndividualAgreement_232 table'

INSERT INTO	DataIOIndividualAgreement_232
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		--,[mapRecordType]
		--,[mapActionCode]
		--,[mapErrorCode]
		--,[ClientGroupID]
		--,[ClientKey]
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
SELECT DISTINCT	 @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		--,NULL									-- [mapRecordType]
		--,NULL									-- [mapActionCode]
		--,NULL									-- [mapErrorCode]
		--,NULL									-- [ClientGroupID]
		--,NULL									-- [ClientKey]
		,I.ClaimantCustomerID					-- [SubscriberID]
		,I.ClaimantCustomerID					-- [MemberID]	
		,I.ClaimID                          	-- [ClaimID]
		,I.BeginRowDate                     	-- [BeginRowDate]
		,I.EndRowDate                       	-- [EndRowDate]
		,I.RowCreateDate                    	-- [RowCreateDate]
		,I.AdministrationAreaCode           	-- [AdministrationAreaCode]
		,I.UserCreateID                     	-- [UserCreateID]
		,I.UserUpdateID                     	-- [UserUpdateID]
		,I.InvalidReasonCode                	-- [InvalidReasonCode]
		,I.ClaimantCustomerID               	-- [ClaimantCustomerID]
		,I.IndividualCoverageSelectionDate  	-- [IndividualCoverageSelectionDate]
		,I.PolicyAutomatedSystemCode        	-- [PolicyAutomatedSystemCode]
		,I.CoverageAutomatedSystemCode      	-- [CoverageAutomatedSystemCode]
		,I.IndividualCoverageEffectiveDate  	-- [IndividualCoverageEffectiveDate]
		,I.PolicyID                         	-- [PolicyID]
		,I.DivisionID                       	-- [DivisionID]
		,I.TemporaryInsuranceIndicatorCode  	-- [TemporaryInsuranceIndicatorCode]
		,I.AntiSelectionIndicatorCode       	-- [AntiSelectionIndicatorCode]
		,I.IndividualCoverageTerminationDate	-- [IndividualCoverageTerminationDate]
		,I.ReportLocationCustomerID         	-- [ReportLocationCustomerID]
		,I.ReportLocationInternalSequenceID 	-- [ReportLocationInternalSequenceID]
		,I.ReportGroupID                    	-- [ReportGroupID]
		,I.PayGroupID                       	-- [PayGroupID]
		,I.CCPBillControlIdentifier         	-- [CCPBillControlIdentifier]
		,I.CCPSectionNumberIdentifier       	-- [CCPSectionNumberIdentifier]
		,I.CCPIndividualAgreementIdentifier 	-- [CCPIndividualAgreementIdentifier]
		,I.CCPPortabilityIndicator          	-- [CCPPortabilityIndicator]
		,I.D_RNS                            	-- [D_RNS]
		,I.ExtractDate                      	-- [ExtractDate]
FROM basIndividualAgreement_232 I
	INNER JOIN #t Tmp
		ON I.ClaimID = Tmp.ClaimID
		AND I.ClaimantCustomerID = Tmp.ClaimantCustomerID
WHERE I.mapJobId = @intJobID
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/*************************************************************************
 Move BAS data into the DataIOIndividualPlan table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOIndividualPlan_232 table'

INSERT INTO	DataIOIndividualPlan_232
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		--,[mapRecordType]
		--,[mapActionCode]
		--,[mapErrorCode]
		--,[ClientGroupID]
		--,[ClientKey]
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
SELECT DISTINCT	 @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		--,NULL									-- [mapRecordType]
		--,NULL									-- [mapActionCode]
		--,NULL									-- [mapErrorCode]
		--,NULL									-- [ClientGroupID]
		--,NULL									-- [ClientKey]
		,Tmp.ClaimantCustomerID					-- [SubscriberID]
		,Tmp.ClaimantCustomerID					-- [MemberID]	
		,I.ClaimID								-- [ClaimID]
		,I.PlanID								-- [PlanID]
		,I.BeginRowDate							-- [BeginRowDate]
		,I.EndRowDate							-- [EndRowDate]
		,I.RowCreateDate						-- [RowCreateDate]
		,I.AgreementID							-- [AgreementID]
		,I.PackageID							-- [PackageID]
		,I.ProductID							-- [ProductID]
		,I.ProductEligibilityGroupID			-- [ProductEligibilityGroupID]
		,I.EligibilityGroupLabelCode			-- [EligibilityGroupLabelCode]
		,I.ChoiceID								-- [ChoiceID]
		,I.PlanLevelCode						-- [PlanLevelCode]
		,I.UserCreateID							-- [UserCreateID]
		,I.UserUpdateID							-- [UserUpdateID]
		,I.InvalidReasonCode					-- [InvalidReasonCode]
		,I.ExtractDate							-- [ExtractDate]
FROM basIndividualPlan_232 I
INNER JOIN #t Tmp
		ON I.ClaimID = Tmp.ClaimID
WHERE I.mapJobId = @intJobID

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

INSERT INTO	DataIOInsuredClaimInfo_232
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		--,[mapRecordType]
		--,[mapActionCode]
		--,[mapErrorCode]
		--,[ClientGroupID]
		--,[ClientKey]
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
		--,NULL									-- [mapRecordType]
		--,NULL									-- [mapActionCode]
		--,NULL									-- [mapErrorCode]
		--,NULL									-- [ClientGroupID]
		--,NULL									-- [ClientKey]
		,Tmp.ClaimantCustomerID					-- [SubscriberID]
		,Tmp.ClaimantCustomerID					-- [MemberID]	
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
WHERE I.mapJobId = @intJobID	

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

INSERT INTO	DataIOSTDClaimCoverage_232
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		--,[mapRecordType]
		--,[mapActionCode]
		--,[mapErrorCode]
		--,[ClientGroupID]
		--,[ClientKey]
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
		--,NULL									-- [mapRecordType]
		--,NULL									-- [mapActionCode]
		--,NULL									-- [mapErrorCode]
		--,NULL									-- [ClientGroupID]
		--,NULL									-- [ClientKey]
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
		,C.UserMaximumDurationQuantity  	-- [UserMaximumDurationQuantity]
		,C.UserMaximumDurationModeCode      	-- [UserMaximumDurationModeCode]
		,C.UserMaximumDurationDayQuantity   	-- [UserMaximumDurationDayQuantity]
		,C.UserMaximumDurationDate          	-- [UserMaximumDurationDate]
		,C.CGFSBenefitPercent               	-- [CGFSBenefitPercent]
		,C.WorkWeekQuantity                 	-- [WorkWeekQuantity]
		,C.MonthlyBasisCode                 	-- [MonthlyBasisCode]
		,C.ClaimPayFrequencyCode            	-- [ClaimPayFrequencyCode]
		,C.ExtractDate                      	-- [ExtractDate]
FROM basSTDClaimCoverage_232 C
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
 Move BAS data into the DataIOLTDClaimCoverage table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOLTDClaimCoverage_232 table'

INSERT INTO	DataIOLTDClaimCoverage_232
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		--,[mapRecordType]
		--,[mapActionCode]
		--,[mapErrorCode]
		--,[ClientGroupID]
		--,[ClientKey]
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
		--,NULL									-- [mapRecordType]
		--,NULL									-- [mapActionCode]
		--,NULL									-- [mapErrorCode]
		--,NULL									-- [ClientGroupID]
		--,NULL									-- [ClientKey]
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
FROM basLTDClaimCoverage_232 C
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
 Move BAS data into the DataIOClaimStatus table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOClaimStatus_232 table'

INSERT INTO	DataIOClaimStatus_232
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		--,[mapRecordType]
		--,[mapActionCode]
		--,[mapErrorCode]
		--,[ClientGroupID]
		--,[ClientKey]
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
		--,NULL									-- [mapRecordType]
		--,NULL									-- [mapActionCode]
		--,NULL									-- [mapErrorCode]
		--,NULL									-- [ClientGroupID]
		--,NULL									-- [ClientKey]
		,Tmp.ClaimantCustomerID					-- [SubscriberID]
		,Tmp.ClaimantCustomerID					-- [MemberID]	
		,C.ClaimID                          	-- [ClaimID]
		,C.BeginRowDate                     	-- [BeginRowDate]
		,C.EndRowDate                       	-- [EndRowDate]
		,C.RowCreateDate                    	-- [RowCreateDate]
		,C.UserCreateID                     	-- [UserCreateID]
		,C.UserUpdateID                     	-- [UserUpdateID]
		,C.UserGroupID             	-- [UserGroupID]
		,C.ClaimStatusEventCode             	-- [ClaimStatusEventCode]
		,C.ClaimStatusTypeCode              	-- [ClaimStatusTypeCode]
		,C.ClaimStatusReasonCode            	-- [ClaimStatusReasonCode]
		,C.ClaimStatusEffectiveDate         	-- [ClaimStatusEffectiveDate]
		,C.ExtractDate                      	-- [ExtractDate]
FROM basClaimStatus_232 C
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
 Move BAS data into the DataIOPolicyDivision table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOPolicyDivision_232 table'

INSERT INTO DataIOPolicyDivision_232
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		--,[mapRecordType]
		--,[mapActionCode]
		--,[mapErrorCode]
		--,[ClientGroupID]
		--,[ClientKey]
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
SELECT DISTINCT	 @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		--,NULL									-- [mapRecordType]
		--,NULL									-- [mapActionCode]
		--,NULL									-- [mapErrorCode]
		--,NULL									-- [ClientGroupID]
		--,NULL									-- [ClientKey]
		,P.PolicyDivisionKey					-- [PolicyDivisionKey]
		,P.PolicyID								-- [PolicyID]
		,P.DivisionID							-- [DivisionID]
		,P.BeginRowDate							-- [BeginRowDate]
		,P.EndRowDate							-- [EndRowDate]
		,P.DivisionEffectiveDate				-- [DivisionEffectiveDate]
		,P.DivisionTerminationDate				-- [DivisionTerminationDate]
		,P.DivisionTerminationReportedDate		-- [DivisionTerminationReportedDate]
		,P.DivisionTerminationReasonCode		-- [DivisionTerminationReasonCode]
		,P.CompanyBlockCode						-- [CompanyBlockCode]
		,P.ServiceOfficeCode					-- [ServiceOfficeCode]
		,P.SICCode								-- [SICCode]
		,P.StatisticalLocationJurisdictionCode	-- [StatisticalLocationJurisdictionCode]
		,P.UnumCompanyCode						-- [UnumCompanyCode]
		,P.FirstDivisionName					-- [FirstDivisionName]
		,P.SecondDivisionName					-- [SecondDivisionName]
		,P.DivisionName							-- [DivisionName]
		,P.DivisionBillingCityName				-- [DivisionBillingCityName]
		,P.DivisionBillingJurisdictionCode		-- [DivisionBillingJurisdictionCode]
		,P.DivisionBillingCountryName			-- [DivisionBillingCountryName]
		,P.DivisionBillingPostalCode			-- [DivisionBillingPostalCode]
		,P.DivisionTypeCode						-- [DivisionTypeCode]
		,P.DivisionBillingAdministrationCode	-- [DivisionBillingAdministrationCode]
		,P.InternetBillingIdentifier			-- [InternetBillingIdentifier]
		,P.CollectionsCode						-- [CollectionsCode]
		,P.SentToCollectionsDate				-- [SentToCollectionsDate]
		,P.BillsPerYear							-- [BillsPerYear]
		,P.PayrollBasisCode						-- [PayrollBasisCode]
		,P.DividendOptionCode					-- [DividendOptionCode]
		,P.UnumBuyoutCode						-- [UnumBuyoutCode]
		,P.IndividualDisabilityLTDPackageCode	-- [IndividualDisabilityLTDPackageCode]
		,P.IndividualDisabilityLTDSalesCode		-- [IndividualDisabilityLTDSalesCode]
		,P.ServiceUnitCode						-- [ServiceUnitCode]
		,P.CustomerServiceRequestorCode			-- [CustomerServiceRequestorCode]
		,P.ClaimOfficeCode						-- [ClaimOfficeCode]
		,P.FirstInsuranceSubtypeCode			-- [FirstInsuranceSubtypeCode]
		,P.SecondInsuranceSubtypeCode			-- [SecondInsuranceSubtypeCode]
		,P.CountrySegmentCode					-- [CountrySegmentCode]
		,P.BlueCollarPercent					-- [BlueCollarPercent]
		,P.GracePeriodQuantity					-- [GracePeriodQuantity]
		,P.DivisionRowSourceName				-- [DivisionRowSourceName]
		,P.AuditKey								-- [AuditKey]
FROM edmPolicyDivision_232 P
	INNER JOIN DataIOIndividualAgreement_232 IA
		ON P.PolicyID = IA.PolicyID
		AND P.DivisionID = IA.DivisionID
		AND P.mapJobID = IA.mapJobID
WHERE P.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


 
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
           --,[mapRecordType] 
           --,[mapActionCode] 
           --,[mapErrorCode] 
           --,[ClientGroupID] 
           --,[ClientKey] 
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
 
SELECT DISTINCT  @intJobID      -- [mapJobID] 
  ,@intJobRunLogID      -- [mapJobRunLogID] 
  ,@intDirectionFlag      -- [mapDirectionFlag] 
  ,@intSystemID       -- [mapSystemID] 
  ,@intClientID       -- [mapClientID] 
  --,NULL         -- [mapRecordType] 
  --,NULL         -- [mapActionCode] 
  --,NULL         -- [mapErrorCode] 
  --,NULL         -- [ClientGroupID] 
  --,NULL         -- [ClientKey] 
  ,Tmp.ClaimantCustomerID     -- [SubscriberID] 
  ,Tmp.ClaimantCustomerID     -- [MemberID] 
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


 
 
DROP TABLE #t 
 

 


/*************************************************************************
 Populate Member Records for Customer Care Specialist
*************************************************************************/

SET  @varLogMsg = 'Populate Member Records for Customer Care Specialist'

INSERT INTO	DataIOMember_232
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		--,[mapActionCode]
		--,[mapErrorCode]
		--,[ClientGroupID]
		--,[ClientKey]
		,[SubscriberID]
		,[MemberID]
		,[MemberGUID]
		,[TestFlag]
		,[LoginUserName]
		,[NameFirst]
		,[NameMiddle]
		,[NameLast])
SELECT DISTINCT @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,'ME'									-- [mapRecordType]
		--,NULL									-- [mapActionCode]
		--,NULL									-- [mapErrorCode]
		--,NULL									-- [ClientGroupID]
		--,NULL									-- [ClientKey]
		,U.CustomerID							-- [SubscriberID]
		,U.CustomerID							-- [MemberID]
		
		,NULL									-- [MemberGUID]
		,0										-- [TestFlag]
		,U.UserID								-- [LoginUserName]
		,IName.FirstName						-- [NameFirst]
		,NULL									-- [NameMiddle]
		,IName.LastName							-- [NameLast]
FROM basUser_232 U
	INNER JOIN basIndividualName_232 IName
		ON U.CustomerID = IName.CustomerID	
		AND U.mapJobID = IName.mapJobID
WHERE U.mapJobID = @intJobID
	AND U.UserID IN (SELECT DISTINCT UserID
					 FROM DataIOClaim_232 C
					 WHERE C.mapJobID = @intJobID)
		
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
