CREATE PROCEDURE stage.sp_DataIO_Move_BAS_to_DataIO_NGC_Integrated_STD_LTD
(
	@intClientID		int,
	@intJobID			int,
	@intSystemID		int,
	@intDirectionFlag	int
)

AS

/******************************************************************
Purpose :	This Proc will populate the DataIO table(s) for the 
			NGC Integrated STD/LTD Report

Table(s):	DataIOClaim
			DataIOClaimantInfo
			DataIOClaimPayment
			DataIOClaimPaymentDetail
			DataIOClaimPaymentStatus
			DataIOClaimStatus
			DataIOMember
			DataIOIndividualAgreement			
			DataIOInsuredClaimInfo			
			DataIOLTDClaimCoverage
			DataIOSTDClaimCoverage
			DataIOPolicyDivision
   			
Inputs  :   mapClientID
			mapJobID
			mapSystemID
			mapDirectionFlag

Returns :   None

Authors :	Jeremy Gannaway			11/14/2014		QC# 198298

History	: 

			Larry Huse 2/22/16 - QC # 205127

Notes	:

DECLARE @intClientID int
DECLARE @intJobID int
DECLARE @intSystemID int
DECLARE @intDirectionFlag int

SET @intClientID = 20023
SET @intJobID = 3703
SET @intSystemID = 0
SET @intDirectionFlag = 1

EXEC sp_DataIO_Move_BAS_to_DataIO_NGC_Integrated_STD_LTD	@intClientID,
															@intJobID,
															@intSystemID,
															@intDirectionFlag

*******************************************************************/

DECLARE @intError				int
DECLARE @varMessage				varchar(2000)
DECLARE @varSPName				varchar(100)
DECLARE @varLogMsg				varchar(255)

DECLARE	@intJobRunLogID			int
DECLARE @intArchiveLoadLogID	int
DECLARE	@vcRegValue				varchar(255)

DECLARE @dtRunDate				datetime
DECLARE @dtReportBeginDate		datetime
DECLARE @dtReportEndDate		datetime

SET @varSPName = 'sp_DataIO_Move_BAS_to_DataIO_NGC_Integrated_STD_LTD'

BEGIN TRY

/******************************************************************
  Get JobRunLogID
*******************************************************************/

SET @varLogMsg = 'Get JobRunLogID'

EXEC	sp_mapGetDBRegValue @intClientID,
							@intJobID,
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Get RestoreArchiveFromLoadLogID
*******************************************************************/

SET @varLogMsg = 'Get RestoreArchiveFromLoadLogID'

EXEC	sp_mapGetDBRegValue @intClientID,
							@intJobID,
							'RestoreArchiveFromLoadLogID',
							@vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISNUMERIC(@vcRegValue) = 0)
BEGIN
	SET @intArchiveLoadLogID = -1
END
ELSE
BEGIN
	SET	@intArchiveLoadLogID	= @vcRegValue
END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
	Restore Archive Data 

	This is done for performance reasons as it will filter the selection
	criteria significantly
*************************************************************************/
SET	@varLogMsg = 'Clear ArchiveDataIOGenericBAS'

DELETE FROM ArchiveDataIOGenericBAS 
WHERE mapJobId = @intJobID 
	AND mapDirectionFlag=0

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

IF (@intArchiveLoadLogID > 0)
BEGIN
	SET	@varLogMsg = 'Populate ArchiveDataIOGenericBAS'

	INSERT INTO ArchiveDataIOGenericBAS 
	SELECT * FROM ArchiveDataIOGenericBASHistory 
	WHERE mapArchiveBeginLogID <= @intArchiveLoadLogID 
		AND mapArchiveEndLogID >= @intArchiveLoadLogID 
		AND mapDirectionFlag = 0
		AND mapRecordType IN ('STD','LTD')
		AND mapJobId = @intJobID

	SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
END

/******************************************************************
  Get Run Date
*******************************************************************/
SET @varLogMsg = 'Get Run Date'

EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'JobRunDate',
							@vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
	SET @dtRunDate = GETDATE()
END
ELSE
BEGIN
	SET @dtRunDate = CONVERT(datetime, @vcRegValue)
END

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @dtRunDate, 120)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Get Report Period Dates
*******************************************************************/
SET @varLogMsg = 'Get Report Period Dates'

SET @dtReportEndDate = CONVERT(DATETIME, CONVERT(DATE, @dtRunDate)) + '23:59:59.997'
SET @dtReportEndDate = DATEADD(DAY, -1, @dtReportEndDate)

EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'LastRunDate', @vcRegValue Output

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
	SET @dtReportBeginDate = DATEADD(DAY,-7, CONVERT(DATE, @dtRunDate))
END
ELSE
BEGIN
	SET @dtReportBeginDate = CONVERT(DATE, @vcRegValue)
END

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @dtReportBeginDate, 120) + ' - ' + CONVERT(VARCHAR, @dtReportEndDate, 120)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
 Create Temp Table with ClaimIDs
*************************************************************************/

/* lsh 2/22/16 - QC # 205127 - Created temporary tables and inserting the appropriate data into each
							before inserting into the #clms table.  This should improve the join
							performance.
*/

create table #clms
(
	ClaimID int
)

create table #OpenClaims
(
	ClaimID int
)

create table #ClosedClaims
(
	ClaimID int
)

create table #ArchivedClaims
(
	ClaimID int
)

SET	@varLogMsg = 'Create Temp Table with Open ClaimIDs'

insert into #OpenClaims
SELECT distinct CS.ClaimID
FROM basClaimStatus CS
	INNER JOIN carOCIBASClaimStatusMapping M
		ON M.BASEventCode = CS.ClaimStatusEventCode
		AND M.BASTypeCode = CS.ClaimStatusTypeCode
		AND M.BASReasonCode = CS.ClaimStatusReasonCode	
WHERE CS.mapJobID = @intJobID
	AND M.OCICurrentStatus = 'Open'

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

SET	@varLogMsg = 'Create Temp Table with Archived ClaimIDs'

insert into #ArchivedClaims
select distinct KeyField1
from dbo.ArchiveDataIOGenericBAS
where mapErrorCode is not null
and mapJobID = @intJobID

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'

create index ix_ArchivedClaims_ClaimID on #ArchivedClaims (ClaimID)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

SET	@varLogMsg = 'Create Temp Table with Closed ClaimIDs'

insert into #ClosedClaims
SELECT distinct CS.ClaimID
FROM basClaimStatus CS
	INNER JOIN carOCIBASClaimStatusMapping M
		ON M.BASEventCode = CS.ClaimStatusEventCode
		AND M.BASTypeCode = CS.ClaimStatusTypeCode
		AND M.BASReasonCode = CS.ClaimStatusReasonCode	
WHERE CS.mapJobID = @intJobID
	AND M.OCICurrentStatus = 'Closed'
	and not exists (select *
					from #ArchivedClaims
					where #ArchivedClaims.ClaimID = CS.ClaimID)

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


SET	@varLogMsg = 'Create Temp Table with ClaimIDs'

insert into #clms
select ClaimID
from #OpenClaims

union

select ClaimID
from #ClosedClaims


/* LSH 2/22/16 - Original Query */

--SELECT * INTO #clms
--FROM
--(
--	SELECT CS.ClaimID
--	FROM basClaimStatus CS
--		INNER JOIN carOCIBASClaimStatusMapping M
--			ON M.BASEventCode = CS.ClaimStatusEventCode
--			AND M.BASTypeCode = CS.ClaimStatusTypeCode
--			AND M.BASReasonCode = CS.ClaimStatusReasonCode	
--	WHERE CS.mapJobID = @intJobID
--		AND M.OCICurrentStatus = 'Open'

--	UNION

--	SELECT CS.ClaimID
--	FROM basClaimStatus CS
--		INNER JOIN carOCIBASClaimStatusMapping M
--			ON M.BASEventCode = CS.ClaimStatusEventCode
--			AND M.BASTypeCode = CS.ClaimStatusTypeCode
--			AND M.BASReasonCode = CS.ClaimStatusReasonCode	
--	WHERE CS.mapJobID = @intJobID
--		AND M.OCICurrentStatus = 'Closed'
--		AND	NOT EXISTS (SELECT 1
--						FROM ArchiveDataIOGenericBAS
--						WHERE mapJobID = @intJobID
--							AND KeyField1 = CS.ClaimID
--							AND mapErrorCode IS NOT NULL)
--) x

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
 Create Temp Table with ClaimIDs and ClaimantCustomerIDs
*************************************************************************/

SET	@varLogMsg = 'Create Temp Table with Latest Payment Information'


/* lsh 2/22/16 - QC # 205127 - Created #LatestPayment temporary table and inserting the data into
it before that data is needed in the #t table insert.
*/

create table #LatestPayment
(
	ClaimID		int ,
	ClaimPaymentID int,
	rn int
)

insert into #LatestPayment
SELECT CP.ClaimID
,CP.ClaimPaymentID
,ROW_NUMBER() OVER(PARTITION BY CP.ClaimID 
					ORDER BY ClaimPaymentRecordCreateTimestamp DESC, 
							CP.ClaimPaymentID DESC) as rn
FROM basClaimPayment CP
WHERE CP.mapJobID = @intJobID

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'

create index ix_LatestPayment_ClaimIDrn on #LatestPayment (ClaimID, rn)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

SET	@varLogMsg = 'Create Temp Table with ClaimIDs and ClaimantCustomerIDs'


SELECT DISTINCT IA.ClaimantCustomerID, IA.ClaimID, #LatestPayment.ClaimPaymentID INTO #t
FROM basIndividualAgreement IA
	INNER JOIN mapJobBASPolicy P
		ON IA.PolicyID = P.basPolicyID
		AND IA.mapJobID = P.mapJobID
	inner join #clms
		on #clms.ClaimID = IA.ClaimID
	LEFT JOIN #LatestPayment
		on IA.ClaimID = #LatestPayment.ClaimID
			and #LatestPayment.rn = 1
WHERE IA.mapJobID = @intJobID

/* lsh 2/22/16 - Original Query */

--SELECT DISTINCT IA.ClaimantCustomerID, IA.ClaimID, LatestPayment.ClaimPaymentID INTO #t
--FROM basIndividualAgreement IA
--	INNER JOIN mapJobBASPolicy P
--		ON IA.PolicyID = P.basPolicyID
--		AND IA.mapJobID = P.mapJobID
--	LEFT JOIN
--	(	
--		SELECT 
--			 CP.ClaimID
--			,CP.ClaimPaymentID
--			,ROW_NUMBER() OVER(PARTITION BY CP.ClaimID ORDER BY ClaimPaymentRecordCreateTimestamp DESC, CP.ClaimPaymentID DESC) as rn
--		FROM basClaimPayment CP
--		WHERE CP.mapJobID = @intJobID
--			--AND NOT EXISTS (SELECT 1 
--			--				FROM basClaimPaymentStatus CPS 
--			--				WHERE CPS.mapJobID = CP.mapJobID
--			--					AND CPS.ClaimID = CP.ClaimID
--			--					AND CPS.ClaimPaymentID = CP.ClaimPaymentID
--			--					AND CPS.ClaimPaymentStatusCode IN ('FCOM','SCOM','RCOM'))
--	) LatestPayment
--		ON IA.ClaimID = LatestPayment.ClaimID
--		AND LatestPayment.rn = 1
--WHERE IA.mapJobID = @intJobID
--	AND EXISTS (SELECT 1 FROM #clms WHERE ClaimID = IA.ClaimID)


SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'

CREATE NONCLUSTERED INDEX IDX_t ON #t (ClaimantCustomerID, ClaimID, ClaimPaymentID)
create index ix_t_ClaimantCustomerID on #t (ClaimantCustomerID)
create index ix_t_ClaimID on #t (ClaimID)
create index ix_t_ClaimIDClaimPaymentID on #t (ClaimID, ClaimPaymentID)
create index ix_t_ClaimantCustomerIDClaimID on #t (ClaimantCustomerID, ClaimID)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
 Move BAS data into the DataIOMember table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOMember table'

INSERT INTO	DataIOMember
(
	 [mapJobID]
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
	,[Email]
)
SELECT DISTINCT @intJobID					-- [mapJobID]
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
	,TaxPayer.TaxPayerID					-- [SSN]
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
	,Individual.BirthDate					-- [BirthDate]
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
	,Individual.DeathDate					-- [DeathDate]			
	,NULL									-- [DisabledFlag]
	,NULL									-- [LoginUserName]
	,NULL									-- [LoginPassword]
	,Individual.GenderCode					-- [GenderCode]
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
	INNER JOIN basIndividual Individual
		ON Tmp.ClaimantCustomerID = Individual.CustomerID
	INNER JOIN basTaxPayerID TaxPayer
		ON Tmp.ClaimantCustomerID = TaxPayer.CustomerID		
	INNER JOIN basIndividualName IName
		ON Tmp.ClaimantCustomerID = IName.CustomerID
WHERE Individual.mapJobID = @intJobID
	AND IName.mapJobID = @intJobID
	AND TaxPayer.mapJobID = @intJobID

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
 Move BAS data into the DataIOClaim table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOClaim table'

INSERT INTO	DataIOClaim
(
	 [mapJobID]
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
	,[CCPPlatformIndicatorCode]
)
SELECT DISTINCT	 @intJobID					-- [mapJobID]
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

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
 Move BAS data into the DataIOClaimantInfo table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOClaimantInfo table'

INSERT INTO	DataIOClaimantInfo
(
	 [mapJobID]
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
	,[ExtractDate]
)
SELECT DISTINCT @intJobID					-- [mapJobID]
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
	,C.OccupationRelatedCode    	-- [OccupationRelatedCode]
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

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
 Move BAS data into the DataIOClaimPayment table
*************************************************************************/

SET @varLogMsg = 'Move BAS data into the DataIOClaimPayment table'

INSERT INTO	DataIOClaimPayment
(
	 [mapJobID]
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
	,[ExtractDate]
)
SELECT DISTINCT @intJobID					-- [mapJobID]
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
FROM basClaimPayment C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
		AND C.ClaimPaymentID = Tmp.ClaimPaymentID
WHERE C.mapJobID = @intJobID

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
 Move BAS data into the DataIOClaimPaymentDetail table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOClaimPaymentDetail table'

INSERT INTO	DataIOClaimPaymentDetail
(
	 [mapJobID]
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
SELECT DISTINCT @intJobID					-- [mapJobID]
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

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
 Move BAS data into the DataIOClaimPaymentStatus table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOClaimPaymentStatus table'

INSERT INTO	DataIOClaimPaymentStatus
(
	 [mapJobID]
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
	,[ExtractDate]
)
SELECT DISTINCT	 @intJobID					-- [mapJobID]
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
	,C.PaymentStatusRecordCreateTimestamp	-- [PaymentStatusRecordCreateTimestamp]
	,C.BeginRowDate                     	-- [BeginRowDate]
	,C.EndRowDate                       	-- [EndRowDate]
	,C.UserCreateID                     	-- [UserCreateID]
	,C.ClaimPaymentStatusCode           	-- [ClaimPaymentStatusCode]
	,C.SourceModuleID                   	-- [SourceModuleID]
	,C.BatchCycleDate                   	-- [BatchCycleDate]
	,C.ExtractDate                      	-- [ExtractDate]
FROM basClaimPaymentStatus C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
		AND C.ClaimPaymentID = Tmp.ClaimPaymentID
WHERE C.mapJobID = @intJobID
	
SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/*************************************************************************
 Move BAS data into the DataIOClaimStatus table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOClaimStatus table'

INSERT INTO	DataIOClaimStatus
(
	 [mapJobID]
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
SELECT DISTINCT	 @intJobID					-- [mapJobID]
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

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
 Move BAS data into the DataIOIndividualAgreement table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOIndividualAgreement table'

INSERT INTO	DataIOIndividualAgreement
(
	 [mapJobID]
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
	,[ExtractDate]
)
SELECT DISTINCT	 @intJobID					-- [mapJobID]
	,@intJobRunLogID						-- [mapJobRunLogID]
	,@intDirectionFlag						-- [mapDirectionFlag]
	,@intSystemID							-- [mapSystemID]
	,@intClientID							-- [mapClientID]
	,NULL									-- [mapRecordType]
	,NULL									-- [mapActionCode]
	,NULL									-- [mapErrorCode]
	,NULL									-- [ClientGroupID]
	,NULL									-- [ClientKey]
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
FROM basIndividualAgreement I
	INNER JOIN #t Tmp
		ON I.ClaimID = Tmp.ClaimID
		AND I.ClaimantCustomerID = Tmp.ClaimantCustomerID
WHERE I.mapJobId = @intJobID

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
 Move BAS data into the DataIOInsuredClaimInfo table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOInsuredClaimInfo table'

INSERT INTO	DataIOInsuredClaimInfo
(
	 [mapJobID]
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
SELECT DISTINCT	 @intJobID					-- [mapJobID]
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
FROM basInsuredClaimInfo I
	INNER JOIN #t Tmp
		ON I.ClaimID = Tmp.ClaimID		
WHERE I.mapJobId = @intJobID	

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
 Move BAS data into the DataIOLTDClaimCoverage table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOLTDClaimCoverage table'

INSERT INTO	DataIOLTDClaimCoverage
(
	 [mapJobID]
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
	,[ExtractDate]
)
SELECT DISTINCT	@intJobID					-- [mapJobID]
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
FROM basLTDClaimCoverage C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
		AND C.ClaimantCustomerID = Tmp.ClaimantCustomerID
WHERE C.mapJobId = @intJobID

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
 Move BAS data into the DataIOSTDClaimCoverage table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOSTDClaimCoverage table'

INSERT INTO	DataIOSTDClaimCoverage
(
	 [mapJobID]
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
	,[ExtractDate]
)
SELECT DISTINCT	 @intJobID					-- [mapJobID]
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

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
 Move BAS data into the DataIOPolicyDivision table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOPolicyDivision table'

INSERT INTO DataIOPolicyDivision
(
	 [mapJobID]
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
SELECT DISTINCT	 @intJobID					-- [mapJobID]
	,@intJobRunLogID						-- [mapJobRunLogID]
	,@intDirectionFlag						-- [mapDirectionFlag]
	,@intSystemID							-- [mapSystemID]
	,@intClientID							-- [mapClientID]
	,NULL									-- [mapRecordType]
	,NULL									-- [mapActionCode]
	,NULL									-- [mapErrorCode]
	,NULL									-- [ClientGroupID]
	,NULL									-- [ClientKey]
		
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
FROM edmPolicyDivision P
WHERE P.mapJobID = @intJobID

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
 Populate Member Records for Customer Care Specialist
*************************************************************************/

SET  @varLogMsg = 'Populate Member Records for Customer Care Specialist'

INSERT INTO	DataIOMember
(
	 [mapJobID]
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
	,[NameLast]
)
SELECT DISTINCT @intJobID					-- [mapJobID]
	,@intJobRunLogID						-- [mapJobRunLogID]
	,@intDirectionFlag						-- [mapDirectionFlag]
	,@intSystemID							-- [mapSystemID]
	,@intClientID							-- [mapClientID]
	,'ME'									-- [mapRecordType]
	,NULL									-- [mapActionCode]
	,NULL									-- [mapErrorCode]
	,NULL									-- [ClientGroupID]
	,NULL									-- [ClientKey]
	,U.CustomerID							-- [SubscriberID]
	,U.CustomerID							-- [MemberID]
		
	,NULL									-- [MemberGUID]
	,0										-- [TestFlag]
	,U.UserID								-- [LoginUserName]
	,IName.FirstName						-- [NameFirst]
	,NULL									-- [NameMiddle]
	,IName.LastName							-- [NameLast]
FROM basUser U
	INNER JOIN basIndividualName IName
		ON U.CustomerID = IName.CustomerID	
		AND U.mapJobID = IName.mapJobID
WHERE U.mapJobID = @intJobID
	AND EXISTS (SELECT 1
				FROM DataIOClaim C
				WHERE C.mapJobID = @intJobID
					AND C.UserID = U.UserID)

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

DROP TABLE #t
DROP TABLE #clms

RETURN

END TRY
BEGIN CATCH
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ERROR_MESSAGE()

	/*************************************************************************
	 Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	RAISERROR(@varMessage, 16, 1)
END CATCH;

go
dba.stagetodbo
go
