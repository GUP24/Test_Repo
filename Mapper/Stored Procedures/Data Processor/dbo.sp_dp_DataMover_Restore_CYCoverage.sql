CREATE PROCEDURE stage.sp_dp_DataMover_Restore_CYCoverage
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@varProductBAFFCode	as varchar(10)
								)


AS
/******************************************************************
Purpose :	This Procedure will move data from the CYPersonCoverageCampus table
			into the PersonCoverageCampus and PersonCoverage50 tables.
			This also restores associated camProducts & camOptions from CY tables


Inputs  :   EmployersID
			JobID
			ProductsID
		
Returns :   None

Authors	:	Richard W Collins		11/20/2007	TD #2370 (BAEDI) and ITG #67960

History	:	
			
			
Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int
DECLARE		@intProductsID		int


exec 		sp_dp_DataMover_Restore_CYCoverage	@intEmployersID, @intJobsID, @intNextYearMode
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE	@varReturn 				varchar(255)
DECLARE @varJobKeyValue			varchar(255)
DECLARE @intProductsID			int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE @intProductsID		int
	
	SET 	@intEmployersID 	= xx
	SET 	@intJobsID 			= xxx
	SET 	@intProductsID		= x
*/

SET NOCOUNT ON

/****************************************
	Replace NY Product with CY Product
*****************************************/

DELETE
FROM	camProducts
WHERE	EmployerKey = @varProductBAFFCode

INSERT INTO [camProducts]
 (
	[ProductsID],
	[eeProductTypeID],
	[EmployersID],
	[ProductName],
	[ProductLongName],
	[ProductOrder],
	[MaxProdVolumeCombinedID],
	[GuaranteedIssue],
	[GuaranteedIssueSalMultiple],
	[MaximumVolume],
	[MinimumVolume],
	[MaxVolSalMultiple],
	[SalaryTypesID],
	[RoundingSalaryRuleID],
	[RoundingVolumeRuleID],
	[RoundingCostRuleID],
	[NewHireMaxVolume],
	[NewHireMaxVolSalMultiple],
	[NewHireGI],
	[NewHireGISalMultiple],
	[EOIProcessFlag],
	[EOIStepLimitProcessFlag],
	[ProductView],
	[Prorate],
	[COBRA_Flag],
	[DependentFlag],
	[BeneficiaryFlag],
	[ShowVolumeFlag],
	[ShowDuplicateCovAmtFlag],
	[ViewCostFlag],
	[TaxBasis],
	[IsAutomatic],
	[DependentCheckFlag],
	[ApplyMaxSalaryFlag],
	[MaxSalary],
	[BaseDateForCostAgeCalculationID],
	[BaseDateForProductAvailibilityID],
	[ProductAvailibilityYears],
	[ProductStartAppFlag],
	[ProductStartDate],
	[ProductTerminationAppFlag],
	[ProductTerminationDate],
	[TaxSelectionFlag],
	[GrandFatherProductFlag],
	[ProductCampusTypeFlag],
	[BeneficiaryEmployeeFlag],
	[ProductPlanStartDate],
	[ProductPlanEndDate],
	[ConfirmationPageFlag],
	[SalaryEligibilityFlag],
	[SalaryMinCheckFlag],
	[SalaryEligibilityMinAmount],
	[SalaryEligibilityMinProcessFlag],
	[SalaryMaxCheckFlag],
	[SalaryEligibilityMaxAmount],
	[SalaryEligibilityMaxProcessFlag],
	[HireDateUseFlag],
	[SalaryCorridor],
	[GeneralPurposeFlag],
	[GeneralPurposeDate],
	[GeneralPurposeID],
	[GeneralPurposeString],
	[EmployerKey],
	[DataChangeDate],
	[AuditLogonID]
	)
SELECT 	
	PROD.[ProductsID],
	PROD.[eeProductTypeID],
	PROD.[EmployersID],
	PROD.[ProductName],
	PROD.[ProductLongName],
	PROD.[ProductOrder],
	PROD.[MaxProdVolumeCombinedID],
	PROD.[GuaranteedIssue],
	PROD.[GuaranteedIssueSalMultiple],
	PROD.[MaximumVolume],
	PROD.[MinimumVolume],
	PROD.[MaxVolSalMultiple],
	PROD.[SalaryTypesID],
	PROD.[RoundingSalaryRuleID],
	PROD.[RoundingVolumeRuleID],
	PROD.[RoundingCostRuleID],
	PROD.[NewHireMaxVolume],
	PROD.[NewHireMaxVolSalMultiple],
	PROD.[NewHireGI],
	PROD.[NewHireGISalMultiple],
	PROD.[EOIProcessFlag],
	PROD.[EOIStepLimitProcessFlag],
	PROD.[ProductView],
	PROD.[Prorate],
	PROD.[COBRA_Flag],
	PROD.[DependentFlag],
	PROD.[BeneficiaryFlag],
	PROD.[ShowVolumeFlag],
	PROD.[ShowDuplicateCovAmtFlag],
	PROD.[ViewCostFlag],
	PROD.[TaxBasis],
	PROD.[IsAutomatic],
	PROD.[DependentCheckFlag],
	PROD.[ApplyMaxSalaryFlag],
	PROD.[MaxSalary],
	PROD.[BaseDateForCostAgeCalculationID],
	PROD.[BaseDateForProductAvailibilityID],
	PROD.[ProductAvailibilityYears],
	PROD.[ProductStartAppFlag],
	PROD.[ProductStartDate],
	PROD.[ProductTerminationAppFlag],
	PROD.[ProductTerminationDate],
	PROD.[TaxSelectionFlag],
	PROD.[GrandFatherProductFlag],
	PROD.[ProductCampusTypeFlag],
	PROD.[BeneficiaryEmployeeFlag],
	PROD.[ProductPlanStartDate],
	PROD.[ProductPlanEndDate],
	PROD.[ConfirmationPageFlag],
	PROD.[SalaryEligibilityFlag],
	PROD.[SalaryMinCheckFlag],
	PROD.[SalaryEligibilityMinAmount],
	PROD.[SalaryEligibilityMinProcessFlag],
	PROD.[SalaryMaxCheckFlag],
	PROD.[SalaryEligibilityMaxAmount],
	PROD.[SalaryEligibilityMaxProcessFlag],
	PROD.[HireDateUseFlag],
	PROD.[SalaryCorridor],
	PROD.[GeneralPurposeFlag],
	PROD.[GeneralPurposeDate],
	PROD.[GeneralPurposeID],
	PROD.[GeneralPurposeString],
	PROD.[EmployerKey],
	PROD.[DataChangeDate],
	PROD.[AuditLogonID]
FROM camCYProducts PROD			
WHERE PROD.EmployerKey = @varProductBAFFCode
			

/****************************************
	Get ProductsID for CY Product
*****************************************/
			
SELECT	@intProductsID	= ProductsID
FROM 	camProducts PROD			
WHERE 	PROD.[EmployerKey] = @varProductBAFFCode


/****************************************
	Replace NY Options with CY Options
*****************************************/

DELETE
FROM camOptions
WHERE ProductsID = @intProductsID

INSERT INTO [camOptions] 
	(
	[OptionsID],
	[ProductsID],
	[EmployersID],
	[OptionName],
	[OptionDisplayOrder],
	[OptionProcessOrder],
	[CarriersID],
	[HomeZipEligibiltyType],
	[WorkZipEligibilityType],
	[LocationZipEligibilityType],
	[DependencyProductFlag],
	[LockInMonths],
	[LockOutMonths],
	[SalaryMultiple],
	[FlatAmount],
	[EOI_Step_Limit],
	[MaximumStep],
	[OptOutFlag],
	[GrandFatherOptionFlag],
	[PCP1Flag],
	[PCP2Flag],
	[CarrierLink],
	[CarrierLinkDescription],
	[PhysicianFindLink],
	[EmployerKey],
	[SalaryFreezeFlag],
	[CreditCostFlag],
	[AgeReduceRuleID],
	[CostAgeReduceRuleID],
	[SegmentedCoverageAmountRuleID],
	[SegmentedCoverageAmountFlag],
	[StudentAge],
	[NonStudentAge],
	[OptionStartAppFlag],
	[OptionStartDate],
	[OptionTerminationAppFlag],
	[OptionTerminationDate],
	[PolicyNumber],
	[GroupNumber],
	[SalaryEligibilityFlag],
	[SalaryMinCheckFlag],
	[SalaryEligibilityMinAmount],
	[SalaryEligibilityMinProcessFlag],
	[SalaryMaxCheckFlag],
	[SalaryEligibilityMaxAmount],
	[SalaryEligibilityMaxProcessFlag],
	[GeneralPurposeFlag],
	[GeneralPurposeDate],
	[GeneralPurposeID],
	[GeneralPurposeString],
	[DataChangeDate],
	[AuditLogonID]
	)
SELECT	
	OPT.[OptionsID],
	OPT.[ProductsID],
	OPT.[EmployersID],
	OPT.[OptionName],
	OPT.[OptionDisplayOrder],
	OPT.[OptionProcessOrder],
	OPT.[CarriersID],
	OPT.[HomeZipEligibiltyType],
	OPT.[WorkZipEligibilityType],
	OPT.[LocationZipEligibilityType],
	OPT.[DependencyProductFlag],
	OPT.[LockInMonths],
	OPT.[LockOutMonths],
	OPT.[SalaryMultiple],
	OPT.[FlatAmount],
	OPT.[EOI_Step_Limit],
	OPT.[MaximumStep],
	OPT.[OptOutFlag],
	OPT.[GrandFatherOptionFlag],
	OPT.[PCP1Flag],
	OPT.[PCP2Flag],
	OPT.[CarrierLink],
	OPT.[CarrierLinkDescription],
	OPT.[PhysicianFindLink],
	OPT.[EmployerKey],
	OPT.[SalaryFreezeFlag],
	OPT.[CreditCostFlag],
	OPT.[AgeReduceRuleID],
	OPT.[CostAgeReduceRuleID],
	OPT.[SegmentedCoverageAmountRuleID],
	OPT.[SegmentedCoverageAmountFlag],
	OPT.[StudentAge],
	OPT.[NonStudentAge],
	OPT.[OptionStartAppFlag],
	OPT.[OptionStartDate],
	OPT.[OptionTerminationAppFlag],
	OPT.[OptionTerminationDate],
	OPT.[PolicyNumber],
	OPT.[GroupNumber],
	OPT.[SalaryEligibilityFlag],
	OPT.[SalaryMinCheckFlag],
	OPT.[SalaryEligibilityMinAmount],
	OPT.[SalaryEligibilityMinProcessFlag],
	OPT.[SalaryMaxCheckFlag],
	OPT.[SalaryEligibilityMaxAmount],
	OPT.[SalaryEligibilityMaxProcessFlag],
	OPT.[GeneralPurposeFlag],
	OPT.[GeneralPurposeDate],
	OPT.[GeneralPurposeID],
	OPT.[GeneralPurposeString],
	OPT.[DataChangeDate],
	OPT.[AuditLogonID]

FROM camCYOptions OPT			


/****************************************
	Replace NY Coverage with CY Consolidated Coverage
*****************************************/

DELETE
FROM 	PersonCoverageCampus
WHERE 	mapJobsID = @intJobsID
AND		ProductsID = @intProductsID		

INSERT 	INTO PersonCoverageCampus
(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[PersonsCoverageID],
	[CampusPersonsCoverageID],
	[PersonsID],
	[CampusPersonsID],
	[ProductsID],
	[OptionsID],
	[EmployersID],
	[eeCoverageLevelsID],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[TerminationAssignmentDate],
	[ProductStartDate],
	[CarrierStartDate],
	[CarrierTerminationDate],
	[ProdOptCovTerminationDate],
	[CoverageCostChangeDate],
	[PseudoSSN],
	[eeElectionTypeID],
	[eeEventID],
	[EventDate],
	[PCPName1],
	[PCPName2],
	[EstPCP1Patient],
	[EstPCP2Patient],
	[AssignmentDate],
	[PayPeriodCostPre],
	[PayPeriodCostPost],
	[GoalAmount],
	[MonthlyCostPre],
	[MonthlyCostPost],
	[MonthlyPremium],
	[Volume],
	[EmployerKey],
	[Rate],
	[RatePer],
	[TaxFlag],
	[BillingCode],
	[ReasonID],
	[ReasonText],
	[PriorCoverageMonth],
	[ConfirmationFlag],
	[ConfirmationDateTime],
	[DataChangeDate],
	[AuditLogonID],
	[ChangeFlag],
	[Credits],
	[OriginalVolume],
	[VolumeAge],
	[PaidThroughDate]
)	
SELECT 	 
	PC.[mapEmployersID], 												 -- [mapEmployersID]
	PC.[mapJobsID], 													 -- [mapJobsID]
	PC.[mapFileLoadLogID],											 -- [mapFileLoadLogID]
	PC.[PersonsCoverageID],                                            -- [PersonsCoverageID]
	PC.[CampusPersonsCoverageID],                                      -- [CampusPersonsCoverageID]
	PC.[PersonsID],                                                    -- [PersonsID]
	PC.[CampusPersonsID],                                              -- [CampusPersonsID]
	PC.[ProductsID],                                                   -- [ProductsID]
	PC.[OptionsID],                                                    -- [OptionsID]
	PC.[EmployersID],                                                  -- [EmployersID]
	PC.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
	PC.[CoverageBeginDate],                                            -- [CoverageBeginDate]
	PC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
	PC.[CoverageEndDate],                                              -- [CoverageEndDate]
	PC.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
	PC.[ProductStartDate],                                             -- [ProductStartDate]
	PC.[CarrierStartDate],                                             -- [CarrierStartDate]
	PC.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
	PC.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
	PC.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
	PC.[PseudoSSN],                                                    -- [PseudoSSN]
	PC.[eeElectionTypeID],                                             -- [eeElectionTypeID]
	PC.[eeEventID],                                                    -- [eeEventID]
	PC.[EventDate],                                                    -- [EventDate]
	PC.[PCPName1],                                                     -- [PCPName1]
	PC.[PCPName2],                                                     -- [PCPName2]
	PC.[EstPCP1Patient],                                               -- [EstPCP1Patient]
	PC.[EstPCP2Patient],                                               -- [EstPCP2Patient]
	PC.[AssignmentDate],                                               -- [AssignmentDate]
	PC.[PayPeriodCostPre],                                      -- [PayPeriodCostPre]
	PC.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
	PC.[GoalAmount],                                                   -- [GoalAmount]
	PC.[MonthlyCostPre],                                               -- [MonthlyCostPre]
	PC.[MonthlyCostPost],                                              -- [MonthlyCostPost]
	PC.[MonthlyPremium],                                               -- [MonthlyPremium]
	PC.[Volume],                                                       -- [Volume]
	PC.[EmployerKey],                                                  -- [EmployerKey]
	PC.[Rate],                                                         -- [Rate]
	PC.[RatePer],                                                      -- [RatePer]
	PC.[TaxFlag],                                                      -- [TaxFlag]
	PC.[BillingCode],                                                  -- [BillingCode]
	PC.[ReasonID],                                                     -- [ReasonID]
	PC.[ReasonText],                                                   -- [ReasonText]
	PC.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
	PC.[ConfirmationFlag],                                             -- [ConfirmationFlag]
	PC.[ConfirmationDateTime],                                         -- [ConfirmationDateTime]
	PC.[DataChangeDate],                                               -- [DataChangeDate]
	PC.[AuditLogonID],                                                 -- [AuditLogonID]
	PC.[ChangeFlag],                                                   -- [ChangeFlag]
	PC.[Credits],                                                      -- [Credits]
	PC.[OriginalVolume],                                               -- [OriginalVolume]
	PC.[VolumeAge],                                                    -- [VolumeAge]
	PC.[PaidThroughDate]                                               -- [PaidThroughDate]

FROM CYPersonCoverageCampus PC
WHERE PC.[mapJobsID] = @intJobsID
AND	  PC.[ProductsID] = @intProductsID
		



/************************************************************
		PersonCoverage50 
************************************************************/

DELETE
FROM 	PersonCoverage50
WHERE 	mapJobsID = @intJobsID
AND		ProductsID = @intProductsID		


INSERT	INTO PersonCoverage50
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsCoverageID],
		[CampusPersonsCoverageID],
		[PersonsID],
		[CampusPersonsID],
		[ProductsID],
		[OptionsID],
		[EmployersID],
		[eeCoverageLevelsID],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[TerminationAssignmentDate],
		[ProductStartDate],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate],
		[CoverageCostChangeDate],
		[PseudoSSN],
		[eeElectionTypeID],
		[eeEventID],
		[EventDate],
		[PCPName1],
		[PCPName2],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[PayPeriodCostPre],
		[PayPeriodCostPost],
		[GoalAmount],
		[MonthlyCostPre],
		[MonthlyCostPost],
		[MonthlyPremium],
		[Volume],
		[EmployerKey],
		[Rate],
		[RatePer],
		[TaxFlag],
		[BillingCode],
		[ReasonID],
		[ReasonText],
		[PriorCoverageMonth],
		[ConfirmationFlag],
		[ConfirmationDateTime],
		[DataChangeDate],
		[AuditLogonID],
		[ChangeFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				P.[PersonsCoverageID],                                            -- [PersonsCoverageID]
				P.[CampusPersonsCoverageID],                                      -- [CampusPersonsCoverageID]
				P.[PersonsID],                             -- [PersonsID]
				P.[CampusPersonsID],                                              -- [CampusPersonsID]
				P.[ProductsID],                                                   -- [ProductsID]
				P.[OptionsID],                                                    -- [OptionsID]
				P.[EmployersID],                                                  -- [EmployersID]
				P.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
				P.[CoverageBeginDate],                                            -- [CoverageBeginDate]
				P.[CoverageChangeDate],                                           -- [CoverageChangeDate]
				P.[CoverageEndDate],                                              -- [CoverageEndDate]
				P.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
				P.[ProductStartDate],                                             -- [ProductStartDate]
				P.[CarrierStartDate],                                             -- [CarrierStartDate]
				P.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
				P.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
				P.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
				P.[PseudoSSN],                                                    -- [PseudoSSN]
				P.[eeElectionTypeID],                                             -- [eeElectionTypeID]
				P.[eeEventID],                                                    -- [eeEventID]
				P.[EventDate],                                                    -- [EventDate]
				P.[PCPName1],                                                     -- [PCPName1]
				P.[PCPName2],                                                     -- [PCPName2]
				P.[EstPCP1Patient],                                               -- [EstPCP1Patient]
				P.[EstPCP2Patient],                                               -- [EstPCP2Patient]
				P.[AssignmentDate],                                               -- [AssignmentDate]
				P.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
				P.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
				P.[GoalAmount],                                                   -- [GoalAmount]
				P.[MonthlyCostPre],                                               -- [MonthlyCostPre]
				P.[MonthlyCostPost],                                              -- [MonthlyCostPost]
				P.[MonthlyPremium],                                               -- [MonthlyPremium]
				P.[Volume],                                                       -- [Volume]
				P.[EmployerKey],                                                  -- [EmployerKey]
				P.[Rate],                                                         -- [Rate]
				P.[RatePer],                                                      -- [RatePer]
				P.[TaxFlag],                                                      -- [TaxFlag]
				P.[BillingCode],                                                  -- [BillingCode]
				P.[ReasonID],                                                     -- [ReasonID]
				P.[ReasonText],                                                   -- [ReasonText]
				P.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
				P.[ConfirmationFlag],                                             -- [ConfirmationFlag]
				P.[ConfirmationDateTime],                                         -- [ConfirmationDateTime]
				P.[DataChangeDate],                                               -- [DataChangeDate]
				P.[AuditLogonID],                                                 -- [AuditLogonID]
				P.[ChangeFlag]                                                   -- [ChangeFlag]
		FROM 	PersonCoverageCampus AS P 
		WHERE 	mapJobsID = @intJobsID
		AND		P.ProductsID = @intProductsID
		)




IF @@ERROR != 0 
BEGIN
	GOTO ERRORHANDLER
END	
	
	
RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 'Error updating PersonCoverageCampus'

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
