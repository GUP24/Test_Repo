CREATE PROCEDURE [stage].[sp_dsVolDm_Copy_From_VolDm_VB]
(
	@intClientID	int,
	@intJobID		int,
	@intJobRunLogID	int,
	@intDataSetID	int
)

AS

/*************************************************************************
Purpose :	This Procedure will handle copying test data sets from the 
			dsVolDm tables into the volDm tables for the following tables:
			 
			 -volDmPolicyCurrent
			 -volDmCaseCustomizationChange

Inputs	:	@intClientID	- mapEmployersID  
			@intJobID		- mapJobsID  
			@intJobRunLogID	- mapJobLoadLogID  
			@intDataSetID	- mapDataSetID which is used to identify the 
							  test data set to be copied

Returns	:	None

Authors	:	Jeremy Gannaway		QC# 189419		03/04/2014

History	:	Richard W Collins	QC# 189419		03/12/2014
		Added Where clause to both inserts from #tmpChange to filter out 
		mapErrorCode if it is not NULL

**************************************************************************
DECLARE @intClientID		int = 30000
DECLARE @intJobID			int = 2310
DECLARE @intJobRunLogID		int = 1
DECLARE @intDataSetID		int = 0

EXEC sp_dsVolDm_Copy_From_VolDm_VB 
	@intClientID, @intJobID, @intJobRunLogID, @intDataSetID
*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varLogMsg	varchar(255)
DECLARE @vcRegValue varchar(255)
DECLARE	@varSPName	varchar(50) = 'sp_dsVolDm_Copy_From_VolDm_VB'

BEGIN TRY

/******************************************************************  
   Clear volDm Tables
*******************************************************************/ 
SET @varLogMsg = 'Clear volDm Tables'

DELETE FROM volDmCaseCustomizationChange WHERE mapJobID = @intJobID
DELETE FROM volDmPolicyCurrent WHERE mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************  
   dsVolDmCaseCustomizationChange Copy
*******************************************************************/  
SET @varLogMsg = 'dsVolDmCaseCustomizationChange Copy'

SELECT *, ROW_NUMBER() OVER (ORDER BY SourcePolicyID) as recordId
INTO #tmpChange
FROM dsVolDmCaseCustomizationChange
WHERE mapDataSetID = @intDataSetID
	
UPDATE t
SET mapJobID = @intJobID,
	mapClientID = @intClientID,
	mapJobRunLogID = @intJobRunLogID,
	SourceGroupID = Grps.GroupID
FROM #tmpChange t
	INNER JOIN
	(
		SELECT GroupID, ROW_NUMBER() OVER (ORDER BY GroupID) as rowNum, COUNT(GroupID) OVER() as cnt
		FROM mapJobVBGroup
		WHERE mapJobID = @intJobID
			AND Active = 1
	) Grps
		ON t.recordId % cnt = rowNum - 1

INSERT INTO volDmCaseCustomizationChange
(
	 mapClientID
	,mapJobID
	,mapJobRunLogID
	,SourcePolicyID
	,ChangeTypeCode
	,TaxPayerID
	,EmployerAssignedEmployeeID
	,OwnerName
	,InsuredName
	,BillPremiumAmount
	,MonthlyPremiumAmount
	,AnnualPremiumAmount
	,BillFrequencyCode
	,BusinessLineCode
	,SourceProductID
	,PolicyChangeCode
	,AssigningSourceSystemCode
	,PolicyStatusCode
	,OriginalPolicyIssueDate
	,OriginalPolicyEffectiveDate
	,SourceGroupID
	,SourceDivisionID
	,BillDivisionSectionCode
	,PolicyRelationshipCode
	,PolicyBenefitAmount
	,ChilderTermRiderIndicator
	,ChilderTermBenefitAmount
	,SpouseIndicator
	,SpouseBenefitAmount
	,OwnerFirstLineAddress
	,OwnerSecondLineAddress
	,OwnerThirdLineAddress
	,OwnerCityName
	,OwnerJurisdictionCode
	,OwnerPostalCode
	,PremiumCollectionCode
	,InsuredBirthDate
	,InsuredGenderCode
	,OriginalSourcePolicyID
	,OriginalAssigningSourceSystemCode
	,OriginalSourceGroupID
	,OriginalSourceDivisionID
	,ConversionIndicator
	,SourceProductShortName
	,SubProductCode
	,AlternameSubProductCode
)
SELECT 
	 mapClientID
	,mapJobID
	,mapJobRunLogID
	,SourcePolicyID
	,ChangeTypeCode
	,TaxPayerID
	,EmployerAssignedEmployeeID
	,OwnerName
	,InsuredName
	,BillPremiumAmount
	,MonthlyPremiumAmount
	,AnnualPremiumAmount
	,BillFrequencyCode
	,BusinessLineCode
	,SourceProductID
	,PolicyChangeCode
	,AssigningSourceSystemCode
	,PolicyStatusCode
	,OriginalPolicyIssueDate
	,OriginalPolicyEffectiveDate
	,SourceGroupID
	,SourceDivisionID
	,BillDivisionSectionCode
	,PolicyRelationshipCode
	,PolicyBenefitAmount
	,ChilderTermRiderIndicator
	,ChilderTermBenefitAmount
	,SpouseIndicator
	,SpouseBenefitAmount
	,OwnerFirstLineAddress
	,OwnerSecondLineAddress
	,OwnerThirdLineAddress
	,OwnerCityName
	,OwnerJurisdictionCode
	,OwnerPostalCode
	,PremiumCollectionCode
	,InsuredBirthDate
	,InsuredGenderCode
	,OriginalSourcePolicyID
	,OriginalAssigningSourceSystemCode
	,OriginalSourceGroupID
	,OriginalSourceDivisionID
	,ConversionIndicator
	,SourceProductShortName
	,SubProductCode
	,AlternameSubProductCode
FROM #tmpChange
WHERE mapErrorCode IS NULL

DROP TABLE #tmpChange

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************  
   dsVolDmPolicyCurrent Copy
*******************************************************************/  
SET @varLogMsg = 'dsVolDmPolicyCurrent Copy'

SELECT *, ROW_NUMBER() OVER (ORDER BY SourcePolicyID) as recordId
INTO #tmpPolicy
FROM dsVolDmPolicyCurrent
WHERE mapDataSetID = @intDataSetID

UPDATE t
SET mapJobID = @intJobID,
	mapClientID = @intClientID,
	mapJobRunLogID = @intJobRunLogID,
	SourceGroupID = Grps.GroupID
FROM #tmpPolicy t
	INNER JOIN
	(
		SELECT GroupID, ROW_NUMBER() OVER (ORDER BY GroupID) as rowNum, COUNT(GroupID) OVER() as cnt
		FROM mapJobVBGroup
		WHERE mapJobID = @intJobID
			AND Active = 1
	) Grps
		ON t.recordId % cnt = rowNum - 1

INSERT INTO volDmPolicyCurrent
(
	 mapClientID
	,mapJobID
	,mapJobRunLogID
	,SourcePolicyID
	,AssigningSourceSystemCode
	,SourceGroupID
	,SourceDivisionID
	,BusinessLineCode
	,EnrollmentTypeCode
	,SaleTypeCode
	,FirstPremiumPaidDate
	,PremiumPaidToDate
	,PolicyApplicationSignedDate
	,OriginalPolicyIssueDate
	,OriginalPolicyEffectiveDate
	,ReinstatementDate
	,TerminationEffectiveDate
	,TerminationReasonCode
	,PolicyStatusEffectiveDate
	,PolicyStatusGroupingCode
	,PolicyStatusCode
	,AnnualPremiumAmount
	,CumulativeGrossPaymentAmount
	,PolicyBenefitAmount
	,PolicyFeeAmount
	,PayrollDeductionSuspenseAmount
	,BillPremiumAmount
	,BillFrequencyCode
	,PremiumModeCode
	,TaxPayerID
	,InsuredName
	,InsuredFirstLineAddress
	,InsuredSecondLineAddress
	,InsuredThirdLineAddress
	,InsuredCityName
	,InsuredJurisdictionCode
	,InsuredPostalCode
	,InsuredGenderCode
	,InsuredBirthDate
	,OwnerName
	,OwnerFirstLineAddress
	,OwnerSecondLineAddress
	,OwnerThirdLineAddress
	,OwnerCityName
	,OwnerJurisdictionCode
	,OwnerPostalCode
	,RiderIndicator
	,ReinsuranceIndicator
	,ReplacementPolicyIndicator
	,PolicyTypeCode
	,PolicyRelationshipCode
	,GeneralLedgerCompanyCode
	,UnderwritingIssueCode
	,OriginalInsuredIssueAge
	,OriginalIssueJurisdictionCode
	,PremiumCollectionCode
	,UnderwritingRiskClassCode
	,TobaccoUseCode
	,SourceProductID
	,SourceProductShortName
	,SubProductCode
	,AlternameSubProductCode
	,IdemnityModeCode
	,ProductPhaseCode
	,GeneralLedgerProductCode
	,IncreasedChangeMonthCode
	,RemainingIncreaseOptionQuantity
	,AccidentEliminationPeriodDurationQuantity
	,AccidentEliminationPeriodModeCode
	,SicknessEliminationPeriodDurationQuantity
	,SicknessEliminationPeriodModeCode
	,AccidentBenefitPeriodDurationQuantity
	,AccidentBenefitPeriodModeCode
	,SicknessBenefitPeriodDurationQuantity
	,SicknessBenefitPeriodModeCode
	,BillDivisionSectionCode
	,EmployerAssignedEmployeeID
	,BusinessProcessSoldTypeCode
	,ReportDate
	,AuditID
	,OriginalSourcePolicyID
	,OriginalAssigningSourceSystemCode
	,OriginalSourceGroupID
	,OriginalSourceDivisionID
	,PrimaryKeyConversionDate
	,EligibleClassText
	,PortabilityIndicator
	,EmployerPaidIndicator
)
SELECT
	 mapClientID
	,mapJobID
	,mapJobRunLogID
	,SourcePolicyID
	,AssigningSourceSystemCode
	,SourceGroupID
	,SourceDivisionID
	,BusinessLineCode
	,EnrollmentTypeCode
	,SaleTypeCode
	,FirstPremiumPaidDate
	,PremiumPaidToDate
	,PolicyApplicationSignedDate
	,OriginalPolicyIssueDate
	,OriginalPolicyEffectiveDate
	,ReinstatementDate
	,TerminationEffectiveDate
	,TerminationReasonCode
	,PolicyStatusEffectiveDate
	,PolicyStatusGroupingCode
	,PolicyStatusCode
	,AnnualPremiumAmount
	,CumulativeGrossPaymentAmount
	,PolicyBenefitAmount
	,PolicyFeeAmount
	,PayrollDeductionSuspenseAmount
	,BillPremiumAmount
	,BillFrequencyCode
	,PremiumModeCode
	,TaxPayerID
	,InsuredName
	,InsuredFirstLineAddress
	,InsuredSecondLineAddress
	,InsuredThirdLineAddress
	,InsuredCityName
	,InsuredJurisdictionCode
	,InsuredPostalCode
	,InsuredGenderCode
	,InsuredBirthDate
	,OwnerName
	,OwnerFirstLineAddress
	,OwnerSecondLineAddress
	,OwnerThirdLineAddress
	,OwnerCityName
	,OwnerJurisdictionCode
	,OwnerPostalCode
	,RiderIndicator
	,ReinsuranceIndicator
	,ReplacementPolicyIndicator
	,PolicyTypeCode
	,PolicyRelationshipCode
	,GeneralLedgerCompanyCode
	,UnderwritingIssueCode
	,OriginalInsuredIssueAge
	,OriginalIssueJurisdictionCode
	,PremiumCollectionCode
	,UnderwritingRiskClassCode
	,TobaccoUseCode
	,SourceProductID
	,SourceProductShortName
	,SubProductCode
	,AlternameSubProductCode
	,IdemnityModeCode
	,ProductPhaseCode
	,GeneralLedgerProductCode
	,IncreasedChangeMonthCode
	,RemainingIncreaseOptionQuantity
	,AccidentEliminationPeriodDurationQuantity
	,AccidentEliminationPeriodModeCode
	,SicknessEliminationPeriodDurationQuantity
	,SicknessEliminationPeriodModeCode
	,AccidentBenefitPeriodDurationQuantity
	,AccidentBenefitPeriodModeCode
	,SicknessBenefitPeriodDurationQuantity
	,SicknessBenefitPeriodModeCode
	,BillDivisionSectionCode
	,EmployerAssignedEmployeeID
	,BusinessProcessSoldTypeCode
	,ReportDate
	,AuditID
	,OriginalSourcePolicyID
	,OriginalAssigningSourceSystemCode
	,OriginalSourceGroupID
	,OriginalSourceDivisionID
	,PrimaryKeyConversionDate
	,EligibleClassText
	,PortabilityIndicator
	,EmployerPaidIndicator
FROM #tmpPolicy
WHERE mapErrorCode IS NULL

DROP TABLE #tmpPolicy

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

END TRY
BEGIN CATCH

	--Get the SP Name from the SysObjects Table
	SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;

GO

EXEC DBA.StageToDBO

GO
