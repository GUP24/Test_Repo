CREATE PROCEDURE [stage].[sp_dsDataIO_Copy_From_DataIO_VB]
(
	@intClientID	int,
	@intJobID		int,
	@intJobRunLogID	int,
	@intDataSetID	int
)

AS

/*************************************************************************
Purpose :	This Procedure will handle copying test data sets from the 
			dsDataIO tables into the DataIO tables for the following tables:
			 
			 -DataIOPolicyCurrent
			 -DataIOCaseCustomizationChange

Inputs	:	@intClientID	- mapEmployersID  
			@intJobID		- mapJobsID  
			@intJobRunLogID	- mapJobLoadLogID  
			@intDataSetID	- mapDataSetID which is used to identify the 
							  test data set to be copied

Returns	:	None

Authors	:	Jeremy Gannaway		QC# 189419		02/27/2014

History	:	

**************************************************************************
DECLARE @intClientID		int = 30000
DECLARE @intJobID			int = 2310
DECLARE @intJobRunLogID		int = 1
DECLARE @intDataSetID		int = 0

EXEC sp_dsDataIO_Copy_From_DataIO_VB 
	@intClientID, @intJobID, @intJobRunLogID, @intDataSetID
*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varLogMsg	varchar(255)
DECLARE @vcRegValue varchar(255)
DECLARE	@varSPName	varchar(50) = 'sp_dsDataIO_Copy_From_DataIO_VB'

BEGIN TRY

/******************************************************************  
   dsDataIOCaseCustomizationChange Copy
*******************************************************************/  
SET @varLogMsg = 'dsDataIOCaseCustomizationChange Copy'

SELECT * INTO #tmpChange
FROM dsDataIOCaseCustomizationChange
WHERE mapDataSetID = @intDataSetID
	AND mapErrorCode IS NULL
	
UPDATE t
SET mapJobID = @intJobID,
	mapClientID = @intClientID,
	mapJobRunLogID = @intJobRunLogID,
	mapDataChangeDate = GETDATE(),
	SourceGroupID = Grps.GroupID
FROM #tmpChange t
	INNER JOIN
	(
		SELECT GroupID, ROW_NUMBER() OVER (ORDER BY GroupID) as rowNum, COUNT(GroupID) OVER() as cnt
		FROM mapJobVBGroup
		WHERE mapJobID = @intJobID
			AND Active = 1
	) Grps
		ON t.mapRecordID % cnt = rowNum - 1

INSERT INTO DataIOCaseCustomizationChange
(
	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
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
	,OwnerFirstName
	,OwnerLastName
	,InsuredFirstName
	,InsuredLastName
	,EmployeeID
	,ProductID
	,ChangeCode_PolicyLevel
	,ChangeCode_SSNLevel
	,ChangeCode_SSNProductLevel
	,BillPremiumAmount_SSNLevel
	,MonthlyPremiumAmount_SSNLevel
	,AnnualPremiumAmount_SSNLevel
	,GroupIdentifier_SSNLevel
	,DivisionSectionNumber_SSNLevel
	,BillPremiumAmount_SSNProductLevel
	,MonthlyPremiumAmount_SSNProductLevel
	,AnnualPremiumAmount_SSNProductLevel
	,GroupIdentifier_SSNProductLevel
	,DivisionSectionNumber_SSNProductLevel
	,PolicyBenefitAmount_SSNLevel
	,PolicyBenefitAmount_SSNProductLevel
)
SELECT 
	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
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
	,OwnerFirstName
	,OwnerLastName
	,InsuredFirstName
	,InsuredLastName
	,EmployeeID
	,ProductID
	,ChangeCode_PolicyLevel
	,ChangeCode_SSNLevel
	,ChangeCode_SSNProductLevel
	,BillPremiumAmount_SSNLevel
	,MonthlyPremiumAmount_SSNLevel
	,AnnualPremiumAmount_SSNLevel
	,GroupIdentifier_SSNLevel
	,DivisionSectionNumber_SSNLevel
	,BillPremiumAmount_SSNProductLevel
	,MonthlyPremiumAmount_SSNProductLevel
	,AnnualPremiumAmount_SSNProductLevel
	,GroupIdentifier_SSNProductLevel
	,DivisionSectionNumber_SSNProductLevel
	,PolicyBenefitAmount_SSNLevel
	,PolicyBenefitAmount_SSNProductLevel
FROM #tmpChange

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************  
   dsDataIOCaseCustomizationChange Move To DataIOPolicyCurrent
   -For BenefitFocus V01s only
*******************************************************************/  
IF ((SELECT mapInterfaceTypeID FROM mapJobs WHERE mapJobsID = @intJobID) = 150)
BEGIN	
	SET @varLogMsg = 'dsDataIOCaseCustomizationChange Move To DataIOPolicyCurrent'

	INSERT INTO DataIOPolicyCurrent (
		 mapJobID
		,mapJobRunLogID
		,mapDirectionFlag
		,mapSystemID
		,mapClientID
		,mapRecordType
		,mapActionCode
		,mapErrorCode
		,SourcePolicyID
		,AssigningSourceSystemCode
		,SourceGroupID
		,SourceDivisionID
		,BusinessLineCode
		,OriginalPolicyIssueDate
		,OriginalPolicyEffectiveDate
		,PolicyStatusCode
		,AnnualPremiumAmount
		,PolicyBenefitAmount
		,BillPremiumAmount
		,BillFrequencyCode
		,TaxPayerID
		,InsuredName
		,InsuredGenderCode
		,InsuredBirthDate
		,OwnerName
		,OwnerFirstLineAddress
		,OwnerSecondLineAddress
		,OwnerThirdLineAddress
		,OwnerCityName
		,OwnerJurisdictionCode
		,OwnerPostalCode
		,PolicyRelationshipCode
		,PremiumCollectionCode
		,SourceProductID
		,BillDivisionSectionCode
		,EmployerAssignedEmployeeID
		,OriginalSourcePolicyID
		,OriginalAssigningSourceSystemCode
		,OriginalSourceGroupID
		,OriginalSourceDivisionID
		,AlternameSubProductCode
		,SubProductCode
		,PolicyTypeCode
		,TerminationEffectiveDate)
	SELECT
		 @intJobID					-- [mapJobID]
		,@intJobRunLogID			-- [mapJobRunLogID]
		,mapDirectionFlag			-- [mapDirectionFlag]
		,mapSystemID				-- [mapSystemID]
		,@intClientID				-- [mapClientID]
		,'Chng'						-- [mapRecordType]
		,NULL						-- [mapActionCode]
		,NULL						-- [mapErrorCode]
		,SourcePolicyID
		,AssigningSourceSystemCode
		,SourceGroupID
		,SourceDivisionID
		,BusinessLineCode
		,OriginalPolicyIssueDate
		,OriginalPolicyEffectiveDate
		,PolicyStatusCode
		,AnnualPremiumAmount
		,PolicyBenefitAmount
		,BillPremiumAmount
		,BillFrequencyCode
		,TaxPayerID
		,InsuredName
		,InsuredGenderCode
		,InsuredBirthDate
		,OwnerName
		,OwnerFirstLineAddress
		,OwnerSecondLineAddress
		,OwnerThirdLineAddress
		,OwnerCityName
		,OwnerJurisdictionCode
		,OwnerPostalCode
		,PolicyRelationshipCode
		,PremiumCollectionCode
		,SourceProductID
		,BillDivisionSectionCode
		,EmployerAssignedEmployeeID
		,OriginalSourcePolicyID
		,OriginalAssigningSourceSystemCode
		,OriginalSourceGroupID
		,OriginalSourceDivisionID
		,AlternameSubProductCode
		,SubProductCode
		,Left (BusinessLineCode,1)
		,getdate()
	FROM #tmpChange
	WHERE PolicyChangeCode IN ('T','D','W')

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
END

DROP TABLE #tmpChange

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************  
   dsDataIOPolicyCurrent Copy
*******************************************************************/  
SET @varLogMsg = 'dsDataIOPolicyCurrent Copy'

SELECT * INTO #tmpPolicy
FROM dsDataIOPolicyCurrent
WHERE mapDataSetID = @intDataSetID
	AND mapErrorCode IS NULL

UPDATE t
SET mapJobID = @intJobID,
	mapClientID = @intClientID,
	mapJobRunLogID = @intJobRunLogID,
	mapDataChangeDate = GETDATE(),
	SourceGroupID = Grps.GroupID
FROM #tmpPolicy t
	INNER JOIN
	(
		SELECT GroupID, ROW_NUMBER() OVER (ORDER BY GroupID) as rowNum, COUNT(GroupID) OVER() as cnt
		FROM mapJobVBGroup
		WHERE mapJobID = @intJobID
			AND Active = 1
	) Grps
		ON t.mapRecordID % cnt = rowNum - 1

--Set mapRecordType for BenefitFocus V01s
IF ((SELECT mapInterfaceTypeID FROM mapJobs WHERE mapJobsID = @intJobID) = 150)
BEGIN
	UPDATE #tmpPolicy
	SET mapRecordType = 'Curr'
END

INSERT INTO DataIOPolicyCurrent
(
	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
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
	,OwnerFirstName
	,OwnerLastName
	,InsuredFirstName
	,InsuredLastName
	,EmployeeID
	,ProductID
	,BillPremiumAmount_SSNLevel
	,AnnualPremiumAmount_SSNLevel
	,GroupIdentifier_SSNLevel
	,DivisionSectionNumber_SSNLevel
	,BillPremiumAmount_SSNProductLevel
	,AnnualPremiumAmount_SSNProductLevel
	,GroupIdentifier_SSNProductLevel
	,DivisionSectionNumber_SSNProductLevel
	,PolicyBenefitAmount_SSNLevel
	,PolicyBenefitAmount_SSNProductLevel
)
SELECT
	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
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
	,OwnerFirstName
	,OwnerLastName
	,InsuredFirstName
	,InsuredLastName
	,EmployeeID
	,ProductID
	,BillPremiumAmount_SSNLevel
	,AnnualPremiumAmount_SSNLevel
	,GroupIdentifier_SSNLevel
	,DivisionSectionNumber_SSNLevel
	,BillPremiumAmount_SSNProductLevel
	,AnnualPremiumAmount_SSNProductLevel
	,GroupIdentifier_SSNProductLevel
	,DivisionSectionNumber_SSNProductLevel
	,PolicyBenefitAmount_SSNLevel
	,PolicyBenefitAmount_SSNProductLevel
FROM #tmpPolicy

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
