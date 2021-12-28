create procedure stage.sp_DataIO_Move_BAS_to_DataIO_MaineHealth_P01
(
	@intClientID		int,
	@intJobID			int,
	@intSystemID		int,
	@intDirectionFlag	int
)

AS

/******************************************************************
Purpose :	This Proc will populate the DataIO table(s) for the 
			Maine Health P01

Table(s):	DataIOClaim
			DataIOClaimDiagnosis
			DataIOClaimantInfo
			DataIOClaimPaymentDetail
			DataIOClaimStatus
			DataIOMember
			DataIOIndividualAgreement			
			DataIOInsuredClaimInfo
			DataIOSTDClaimCoverage		
	
   			
Inputs  :   mapClientID
			mapJobID
			mapSystemID
			mapJobRunLogID
			mapDirectionFlag

Returns :   None

Authors :	Jeremy Gannaway		10/18/2013

History:    Jeremy Gannaway		02/25/2014	QC# 189996 
			-Removed code that was filtering "Marked up in Error" claims

			Larry Huse 10/5/15 QC #204465
			-Added DataIOClaimDiagnosis table.

Notes:

*******************************************************************/

DECLARE @intError			int
DECLARE @varMessage			varchar(2000)
DECLARE @varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)
DECLARE @intPayFrequency	int
DECLARE @dtPayStart			datetime
DECLARE @dtPayEnd			datetime
DECLARE @runDate			datetime
declare @BasRunDate datetime

BEGIN TRY

/******************************************************************
  Get JobRunLogID
*******************************************************************/

SET  @varSPName = 'sp_DataIO_Move_BAS_to_DataIO_MaineHealth_P01'

EXEC	sp_mapGetDBRegValue @intClientID,
							@intJobID,
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue
SET		@vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	


/******************************************************************                        
  Set Run Date                        
*******************************************************************/                         
Set @varLogMsg = 'Set Run Date'                         
                        
Exec sp_mapGetDBRegValue @intClientID,                         
      @intJobID,                         
      'JobRunDate',                        
      @vcRegValue OUTPUT                        
                               
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)                        
Begin                        
 Set @runDate = convert(datetime,Convert (VarChar(8),GetDate(),112))                        
End                        
Else                        
Begin                        
 Set @runDate = Cast (@vcRegValue As DateTime)
End                        
                        
Set @vcRegValue = NULL                        
                         
Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@RunDate,101)
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      

select @BasRunDate = Convert (DateTime, convert(varchar(20),dateadd(dd,-1,@runDate),112))      

select @BasRunDate = dateadd(hh,3,dateadd(ss,-1,dateadd(dd,1,@BasRunDate)))



/*************************************************************************
 Create Temp Table with ClaimIDs and ClaimantCustomerIDs
*************************************************************************/

SET	@varLogMsg = 'Create Temp Table with ClaimIDs and ClaimantCustomerIDs'

SELECT DISTINCT IA.ClaimantCustomerID, IA.ClaimID INTO #t
FROM basIndividualAgreement IA
	INNER JOIN basClaimStatus CS
		ON IA.ClaimID = CS.ClaimID
		AND IA.mapJobID = CS.mapJobID
	INNER JOIN carOCIBASClaimStatusMapping M
		ON M.BASEventCode = CS.ClaimStatusEventCode
		AND M.BASTypeCode = CS.ClaimStatusTypeCode
		AND M.BASReasonCode = CS.ClaimStatusReasonCode	
	INNER JOIN mapJobBASPolicy P
		ON IA.PolicyID = P.basPolicyID
		AND IA.mapJobID = P.mapJobID
WHERE IA.mapJobID = @intJobID
	
CREATE NONCLUSTERED INDEX IDX_t ON #t (ClaimantCustomerID, ClaimID)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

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
			and Individual.mapJobID = @intJobID
			and DATEADD(dd, DATEDIFF(dd, 0, Individual.BeginRowDate), 0) <= @BasRunDate
			and Individual.EndRowDate >= @BasRunDate
	INNER JOIN basTaxPayerID TaxPayer
		ON Tmp.ClaimantCustomerID = TaxPayer.CustomerID		
			AND TaxPayer.mapJobID = @intJobID
	INNER JOIN basIndividualName IName
		ON Tmp.ClaimantCustomerID = IName.CustomerID
			AND IName.mapJobID = @intJobID
		
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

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


/*************************************************************************
 Move BAS data into the DataIOClaimDiagnosis table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOClaimDiagnosis table'

INSERT INTO [dbo].[DataIOClaimDiagnosis]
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

FROM basClaimDiagnosis D
	INNER JOIN #t Tmp
		ON Tmp.ClaimID = D.SourceClaimID
WHERE D.mapJobId = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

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
WHERE C.mapJobID = @intJobID
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

/*************************************************************************
 Move BAS data into the DataIOIndividualAgreement table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOIndividualAgreement table'

INSERT INTO	DataIOIndividualAgreement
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
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

/*************************************************************************
 Move BAS data into the DataIOInsuredClaimInfo table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOInsuredClaimInfo table'

INSERT INTO	DataIOInsuredClaimInfo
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

--Update blank BAS EmployeeIDs with TCS EmployeeIDs
UPDATE ICI
SET EmployeeID = I.EmployeeID
FROM DataIOInsuredClaimInfo ICI
	INNER JOIN basTaxPayerID T
		ON ICI.mapJobID = T.mapJobId
		AND ICI.MemberID = T.CustomerID
	INNER JOIN 
	(		
		SELECT TaxPayerID, EmployeeID, ROW_NUMBER() OVER (PARTITION BY TaxPayerID ORDER BY LoadRecordCreateTimestamp DESC) as rn
		FROM tcsIndividualInfo
		WHERE mapJobID = @intJobID
	) I	
		ON I.TaxpayerID = REPLACE(T.TaxpayerID, '-', '')
WHERE ICI.mapJobID = @intJobID  
	AND ISNULL(ICI.EmployeeID,'') = ''
	AND rn = 1

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	
		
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

DROP TABLE #t

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

/*************************************************************************
 Populate Member Records for Customer Care Specialist
*************************************************************************/

SET  @varLogMsg = 'Populate Member Records for Customer Care Specialist'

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
	AND U.UserID IN (SELECT DISTINCT UserID
					 FROM DataIOClaim C
					 WHERE C.mapJobID = @intJobID)
		
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	
	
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