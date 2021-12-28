--if exists (select * from sysobjects where id = object_id(N'[dbo].[RollOver_BulkMove_MoveConfig]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
--drop procedure [dbo].[RollOver_BulkMove_MoveConfig]
--GO


/******************************************************************
Purpose :	This Proc will update the following tables for AE:
				Products

Authors	:	Bobby Viall			06/04/2007

Modification History:  
  
	02/13/2008		Bobby Viall		TD #8284	Removed AuditLogonID = -177 or -178
	03/27/2009		Bobby Viall		TD #8980	Added new columns for Products, Options, & OptionsCoverageLevels

*******************************************************************/

-- EXEC dba.StageToDBO


CREATE PROCEDURE STAGE.RollOver_BulkMove_MoveConfig (
    @EmployersID int, 
    @PlanStartDate smalldatetime,
    @bError bit OUTPUT
)

AS 

	/**
		DECLARE 
    		@EmployersID int, 
    		@PlanStartDate smalldatetime
    		@bError bit
    		
    	SET @EmployersID = xx
    	SET @PlanStartDate = '2006-01-01'
    	
	**/
	
    DECLARE @return int, 
    		@varSPName varchar(70),
    		@varMessage varchar(150),
    		@varErrorLogMsg varchar(150),
    		@UpdateNumber money,
    		@AEDataChangeDate smalldatetime

	SET NOCOUNT ON
	
	SET @bError = 0
    --PRINT	'- Move Config -'
    
    /*** Products ***/
    /*** For each Product for this Employer, do the additional Products tables - 
        ProductsNotes; AgeEmpProductCarrier; DependencyProducts; 
        Options & all Options tables ***/
        
	SET @AEDataChangeDate = GetDate()
	SET @varErrorLogMsg = 'Update Products to NextYearProducts'

    UPDATE Products 
	SET eeProductTypeID					= NYP.eeProductTypeID,
		ProductName						= NYP.ProductName, 
		ProductLongName					= NYP.ProductLongName, 
		ProductOrder					= NYP.ProductOrder, 
		MaxProdVolumeCombinedID			= NYP.MaxProdVolumeCombinedID,
		GuaranteedIssue					= NYP.GuaranteedIssue,
		GuaranteedIssueSalMultiple		= NYP.GuaranteedIssueSalMultiple, 
		MaximumVolume					= NYP.MaximumVolume,
		MinimumVolume					= NYP.MinimumVolume,
		MaxVolSalMultiple				= NYP.MaxVolSalMultiple, 
		SalaryTypesID					= NYP.SalaryTypesID,
		RoundingSalaryRuleID			= NYP.RoundingSalaryRuleID,
		RoundingVolumeRuleID			= NYP.RoundingVolumeRuleID,
		RoundingCostRuleID				= NYP.RoundingCostRuleID,
		NewHireMaxVolume				= NYP.NewHireMaxVolume, 
		NewHireMaxVolSalMultiple		= NYP.NewHireMaxVolSalMultiple, 
		NewHireGI						= NYP.NewHireGI, 
		NewHireGISalMultiple			= NYP.NewHireGISalMultiple, 
		EOIProcessFlag					= NYP.EOIProcessFlag,
		EOIStepLimitProcessFlag			= NYP.EOIStepLimitProcessFlag, 
		ProductView						= NYP.ProductView,
		Prorate							= NYP.Prorate,
		COBRA_Flag						= NYP.COBRA_Flag,
		DependentFlag					= NYP.DependentFlag,
		BeneficiaryFlag					= NYP.BeneficiaryFlag,
		ShowVolumeFlag					= NYP.ShowVolumeFlag,
		ShowDuplicateCovAmtFlag			= NYP.ShowDuplicateCovAmtFlag, 
		ViewCostFlag					= NYP.ViewCostFlag,
		BenForceFlag					= NYP.BenForceFlag, 
		TaxBasis						= NYP.TaxBasis,
		IsAutomatic						= NYP.IsAutomatic,
		DependentCheckFlag				= NYP.DependentCheckFlag,
		ApplyMaxSalaryFlag				= NYP.ApplyMaxSalaryFlag, 
		MaxSalary						= NYP.MaxSalary,
		BaseDateForCostAgeCalculationID = 
			(CASE NYP.BaseDateForCostAgeCalculationID
				WHEN 5 THEN 9
				WHEN 14 THEN 13
				WHEN 16 THEN 15
				ELSE NYP.BaseDateForCostAgeCalculationID
			END),
		BaseDateForProductAvailibilityID = 
			(CASE NYP.BaseDateForProductAvailibilityID 
				WHEN 5 THEN 9
				WHEN 14 THEN 13
				WHEN 16 THEN 15
				ELSE NYP.BaseDateForProductAvailibilityID
			END),
		ProductAvailibilityYears		= NYP.ProductAvailibilityYears,
		ProductStartAppFlag				= NYP.ProductStartAppFlag,
		ProductStartDate				= NYP.ProductStartDate,
		ProductTerminationAppFlag		= NYP.ProductTerminationAppFlag,
		ProductTerminationDate			= NYP.ProductTerminationDate,
		TaxSelectionFlag				= NYP.TaxSelectionFlag, 
		GrandFatherProductFlag			= NYP.GrandFatherProductFlag, 
		ProductCampusTypeFlag			= NYP.ProductCampusTypeFlag, 
		BeneficiaryEmployeeFlag			= NYP.BeneficiaryEmployeeFlag, 
		ProductPlanStartDate			= NYP.ProductPlanStartDate, 
		ProductPlanEndDate				= NYP.ProductPlanEndDate, 
		ConfirmationPageFlag			= NYP.ConfirmationPageFlag, 
		SalaryEligibilityFlag			= NYP.SalaryEligibilityFlag, 
		SalaryMinCheckFlag				= NYP.SalaryMinCheckFlag, 
		SalaryEligibilityMinAmount		= NYP.SalaryEligibilityMinAmount, 
		SalaryEligibilityMinProcessFlag = NYP.SalaryEligibilityMinProcessFlag, 
		SalarymaxCheckFlag				= NYP.SalaryMaxCheckFlag, 
		SalaryEligibilityMaxAmount		= NYP.SalaryEligibilityMaxAmount, 
		SalaryEligibilityMaxProcessFlag = NYP.SalaryEligibilityMaxProcessFlag, 
		HireDateUseFlag					= NYP.HireDateUseFlag, 
		SalaryCorridor					= NYP.SalaryCorridor, 
		GeneralPurposeFlag				= NYP.GeneralPurposeFlag, 
		GeneralPurposeDate				= NYP.GeneralPurposeDate, 
		GeneralPurposeID				= NYP.GeneralPurposeID, 
		GeneralPurposeString			= NYP.GeneralPurposeString, 
		EmployerKey						= NYP.EmployerKey,
		EarnCreditsFlag					= NYP.EarnCreditsFlag,
		AllocateCreditsFlag				= NYP.AllocateCreditsFlag,
		ExcessCreditsFlag				= NYP.ExcessCreditsFlag,
		CreditsEarnedByFlag				= NYP.CreditsEarnedByFlag,
		AgeReductionTimingFlag			= NYP.AgeReductionTimingFlag,
		RoundingReducedVolumeRuleID		= NYP.RoundingReducedVolumeRuleID,
		VolumeReductionFlag				= NYP.VolumeReductionFlag, 
		FrozenCostFlag					= NYP.FrozenCostFlag,
		PremiumProcessingOrder			= NYP.PremiumProcessingOrder,
		ETSProductName					= NYP.ETSProductName,
		FastAppProductType				= NYP.FastAppProductType,
		FastAppUsedFlag					= NYP.FastAppUsedFlag,
		AmountEntryType					= NYP.AmountEntryType,
		ShowEmployerContributionFlag	= NYP.ShowEmployerContributionFlag,
		AuditLogonID					= NYP.AuditLogonID,
		DataChangeDate					= @AEDataChangeDate
	FROM NextYearProducts NYP
	INNER JOIN Products CYP
		ON	NYP.ProductsID				= CYP.ProductsID
		AND NYP.EmployersID				= CYP.EmployersID
		AND NYP.EmployersID				= @EmployersID
		AND NYP.ProductPlanStartDate	= @PlanStartDate
			
	
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END			
	
	
	SET @varErrorLogMsg = 'Insert NextYearProducts into Products'
	
	INSERT INTO Products 
		(ProductsID, eeProductTypeID, EmployersID, ProductName, ProductLongName, ProductOrder, 
		MaxProdVolumeCombinedID, GuaranteedIssue, GuaranteedIssueSalMultiple, MaximumVolume, MinimumVolume, 
		MaxVolSalMultiple, SalaryTypesID, RoundingSalaryRuleID, RoundingVolumeRuleID, RoundingCostRuleID,
		NewHireMaxVolume, newHireMaxVolSalMultiple, NewHireGI, NewHireGISalMultiple, EOIProcessFlag, EOIStepLimitProcessFlag, 
		ProductView, Prorate, COBRA_Flag, DependentFlag, BeneficiaryFlag, ShowVolumeFlag, ShowDuplicateCovAmtFlag, 
		ViewCostFlag, BenForceFlag, TaxBasis, IsAutomatic, DependentCheckFlag, ApplyMaxSalaryFlag, MaxSalary, 
		BaseDateForCostAgeCalculationID, BaseDateForProductAvailibilityID, ProductAvailibilityYears, ProductStartAppFlag, 
		ProductStartDate, ProductTerminationAppFlag, ProductTerminationDate, TaxSelectionFlag, GrandFatherProductFlag, 
		ProductCampusTypeFlag, BeneficiaryEmployeeFlag, ProductPlanStartDate, ProductPlanEndDate, ConfirmationPageFlag, 
		SalaryEligibilityFlag, SalaryMinCheckFlag, SalaryEligibilityMinAmount, SalaryEligibilityMinProcessFlag, 
		SalaryMaxCheckFlag, SalaryEligibilityMaxAmount, SalaryEligibilityMaxProcessFlag, HireDateUseFlag, SalaryCorridor, 
		GeneralPurposeFlag, GeneralPurposeDate, GeneralPurposeID, GeneralPurposeString, 
		EmployerKey, DataChangeDate, AuditLogonID, EarnCreditsFlag, AllocateCreditsFlag,
		ExcessCreditsFlag, CreditsEarnedByFlag, AgeReductionTimingFlag, RoundingReducedVolumeRuleID,
		VolumeReductionFlag, FrozenCostFlag, PremiumProcessingOrder,ETSProductName,
		FastAppProductType, FastAppUsedFlag, AmountEntryType, ShowEmployerContributionFlag
		)
	SELECT ProductsID, eeProductTypeID, EmployersID, ProductName, ProductLongName, ProductOrder, 
		MaxProdVolumeCombinedID, GuaranteedIssue, GuaranteedIssueSalMultiple, MaximumVolume, MinimumVolume, 
		MaxVolSalMultiple, SalaryTypesID, RoundingSalaryRuleID, RoundingVolumeRuleID, RoundingCostRuleID,
		NewHireMaxVolume, newHireMaxVolSalMultiple, NewHireGI, NewHireGISalMultiple, EOIProcessFlag, EOIStepLimitProcessFlag, 
		ProductView, Prorate, COBRA_Flag, DependentFlag, BeneficiaryFlag, ShowVolumeFlag, ShowDuplicateCovAmtFlag, 
		ViewCostFlag, BenForceFlag, TaxBasis, IsAutomatic, DependentCheckFlag, ApplyMaxSalaryFlag, MaxSalary, 
		(CASE BaseDateForCostAgeCalculationID 
			WHEN 5 THEN 9
			WHEN 14 THEN 13
			WHEN 16 THEN 15
			WHEN 18 then 17
			ELSE BaseDateForCostAgeCalculationID 
		END),
		(CASE BaseDateForProductAvailibilityID 
			WHEN 5 THEN 9
			WHEN 14 THEN 13
			WHEN 16 THEN 15
			WHEN 18 THEN 17
			ELSE BaseDateForProductAvailibilityID
		END),
		ProductAvailibilityYears, ProductStartAppFlag, 
		ProductStartDate, ProductTerminationAppFlag, ProductTerminationDate, TaxSelectionFlag, GrandFatherProductFlag, 
		ProductCampusTypeFlag, BeneficiaryEmployeeFlag, ProductPlanStartDate, ProductPlanEndDate, ConfirmationPageFlag, 
		SalaryEligibilityFlag, SalaryMinCheckFlag, SalaryEligibilityMinAmount, SalaryEligibilityMinProcessFlag, 
		SalaryMaxCheckFlag, SalaryEligibilityMaxAmount, SalaryEligibilityMaxProcessFlag, HireDateUseFlag, SalaryCorridor, 
		GeneralPurposeFlag, GeneralPurposeDate, GeneralPurposeID, GeneralPurposeString, 
		EmployerKey, @AEDataChangeDate, AuditLogonID, EarnCreditsFlag, AllocateCreditsFlag,
		ExcessCreditsFlag, CreditsEarnedByFlag, AgeReductionTimingFlag, RoundingReducedVolumeRuleID,
		VolumeReductionFlag, FrozenCostFlag, PremiumProcessingOrder,ETSProductName,
		FastAppProductType, FastAppUsedFlag, AmountEntryType, ShowEmployerContributionFlag
	FROM	NextYearProducts
	WHERE	EmployersID = @EmployersID
		AND ProductPlanStartDate = @PlanStartDate
		AND ProductsID NOT IN (
			SELECT	ProductsID 
			FROM	Products
			WHERE	EmployersID = @EmployersID)
			
			
	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END	
		
		
	/*** Update History ***/	
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_GetSetMaxDual'	
	EXEC 	RollOver_BulkMove_GetSetMaxDual @UpdateNumber OUTPUT
	
	INSERT INTO ProductsHistory 
		SELECT	*,@UpdateNumber, GetDate() 
		FROM	Products
		WHERE	EmployersID		= @EmployersID
			AND DataChangeDate	= @AEDataChangeDate
			--AND AuditLogonID	= -178

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END		
		


	/*** Products Additional Tables ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_ProductsAdditionalTables'	
	-- PRINT	'EXECUTE RollOver_BulkMove_ProductsAdditionalTables'
	EXEC 	@return = RollOver_BulkMove_ProductsAdditionalTables @EmployersID, @PlanStartDate, 0

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END



	/*** Formulas And Costs ***/
	SET 	@varErrorLogMsg = 'Execute RollOver_BulkMove_FormulasAndCosts'	
	-- PRINT	'EXECUTE RollOver_BulkMove_FormulasAndCosts'
	EXEC 	@return = RollOver_BulkMove_FormulasAndCosts @EmployersID, @PlanStartDate, 0

	IF @@ERROR != 0 
		BEGIN
			SET @bError = 1
			GOTO ERRORHANDLER
		END


PRINT	'Step 4/6 Complete'

RETURN (@bError)


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = @varErrorLogMsg
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: Error at ' + ISNULL(@varMessage,'')
	PRINT (@varMessage)

	RETURN (@bError)
	

GO
